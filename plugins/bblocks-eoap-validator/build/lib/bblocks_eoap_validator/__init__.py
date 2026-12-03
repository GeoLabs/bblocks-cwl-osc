"""bblocks-postprocess validator plugin wrapping eoap-validator.

Runs https://github.com/eoap/eoap-validator (CWL validation + EOAP package rules + Transpiler-Mate
metadata checks) on every example snippet / test resource that is a CWL document, whatever its
serialization (CWL JSON is valid CWL, so the JSON snippets used as input of the jq transform are
validated as-is). JSON/YAML resources without a top-level ``cwlVersion`` (e.g. OSC records, transform
outputs) are skipped.

Mapping of eoap-validator findings to bblocks report entries:
  - status ``failed`` / ``blocked`` with severity ``error``, or an operational failure -> error
  - ``needs-review`` and other non-passing findings                                 -> warning (not an error)
  - ``passed`` findings are summarised in a single line.
"""
from __future__ import annotations

import json
from collections import Counter
from pathlib import Path

PROFILES = ("eoap-package", "metadata")


def _load(path: Path):
    text = path.read_text(encoding="utf-8")
    try:
        return json.loads(text)
    except ValueError:
        from ruamel.yaml import YAML

        return YAML(typ="safe", pure=True).load(text)


class EoapValidator:
    mime_types = ["application/json", "application/x-yaml", "application/cwl", "application/cwl+yaml"]
    file_extensions = [".cwl"]

    def validate(self, meta):
        path = Path(meta.input_path)
        try:
            doc = _load(path)
        except Exception:  # not parseable: leave it to the built-in validators
            return None
        if not isinstance(doc, dict) or "cwlVersion" not in doc:
            return None

        from loguru import logger  # eoap-validator/cwl-loader log at DEBUG level on stderr

        logger.remove()
        logger.add(lambda m: None, level="WARNING")
        from eoap_validator import validate

        report = validate(str(path), profiles=PROFILES).to_dict()
        name = meta.display_filename
        entries = []
        for f in report.get("findings", []):
            status, severity = f.get("status"), f.get("severity")
            if status in ("passed", "not-applicable"):
                continue
            loc = f.get("location") or {}
            where = loc.get("path") or ""
            if loc.get("line"):
                where = f"{where} (line {loc['line']})".strip()
            entries.append({
                "message": f"[eoap-validator {f.get('profile')}/{f.get('rule_id')}] {status}"
                           f"{' at ' + where if where else ''}: {f.get('message')}",
                "is_error": status in ("failed", "blocked") and severity == "error",
                "payload": {k: f.get(k) for k in ("rule_id", "profile", "status", "severity", "suggestion")},
            })

        counts = report.get("counts", {})
        failed = report.get("operational_failure") or report.get("exit_code", 0) != 0
        statuses = Counter(e["payload"]["status"] for e in entries)
        entries.insert(0, {
            "message": f"eoap-validator {report.get('validator_version')} on {name} "
                       f"(entrypoint '{report.get('entrypoint')}', profiles {', '.join(PROFILES)}): "
                       + ", ".join(f"{k}={v}" for k, v in counts.items())
                       + (" -> FAILED" if failed else " -> OK"),
            "is_error": bool(failed),
            "payload": {"counts": counts, "exit_code": report.get("exit_code"),
                        "tool_versions": report.get("tool_versions"), "non_passing": dict(statuses)},
        })
        return entries
