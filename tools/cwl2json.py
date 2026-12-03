#!/usr/bin/env python3
"""Convert a CWL document from YAML to JSON (CWL in JSON is valid CWL), optionally merging
extra root-level Schema.org annotations, so it can be used as a bblock example snippet
(the jq transform only reads JSON). Requires ruamel.yaml.

  python3 tools/cwl2json.py app.cwl [extra.yaml] > _sources/cwl-app-package/examples/app.json
"""
import json
import sys

from ruamel.yaml import YAML

yaml = YAML(typ="safe", pure=True)

doc = yaml.load(open(sys.argv[1]))
if len(sys.argv) > 2:
    doc.update(yaml.load(open(sys.argv[2])))
json.dump(doc, sys.stdout, indent=2, ensure_ascii=False)
sys.stdout.write("\n")
