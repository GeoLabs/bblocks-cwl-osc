# EarthCODE: CWL Application Package -> Open Science Catalogue (OGC Building Blocks)

| Block | Identifier | Depends on |
| --- | --- | --- |
| CWL Application Package with Schema.org metadata | `geolabs.earthcode.cwl-app-package` | `ogc.cwl.v1_2_1.CWLGraphItem` (each `$graph` item); transform output profile `geolabs.earthcode.osc-workflow-record` |
| Open Science Catalogue workflow record | `geolabs.earthcode.osc-workflow-record` | profile of `ogc.api.records.v1.schemas.recordGeoJSON`; `license` refs the OSC validator `license.json` |

The `cwl-to-osc-workflow` **jq** transform (`_sources/cwl-app-package/transforms/cwl-to-osc-workflow.jq`)
reproduces Terradue [transpiler-mate](https://github.com/Terradue/transpiler-mate) (`ogcrecord`) followed by
[osc-client](https://github.com/Terradue/osc-client) (`workflow`), deterministically. Mapping table and gaps:
`_sources/cwl-app-package/description.md`.

Reference Python tools reproduced / checked by these blocks:
[osc-metadata-client](https://github.com/Terradue/osc-metadata-client) ([docs](https://terradue.github.io/osc-metadata-client/)),
[cwl2ogcrecords](https://github.com/Transpiler-Mate/cwl2ogcrecords) ([docs](https://transpiler-mate.github.io/cwl2ogcrecords/))
and [eoap-validator](https://github.com/eoap/eoap-validator).

## Use it without the postprocessor

```bash
# CWL in YAML -> JSON (CWL JSON is valid CWL)
python3 -c 'import sys,yaml,json; json.dump(yaml.safe_load(open(sys.argv[1])), sys.stdout)' app-package.cwl > app.json
# plain: project from s:isPartOf, CWL URL from s:downloadUrl
jq -f _sources/cwl-app-package/transforms/cwl-to-osc-workflow.jq app.json > record.json
# or with osc-client-like options
jq '{cwl: ., osc: {id: "my-process", project: {id: "my-project", name: "My Project"},
     source: "https://example.org/app-package.cwl",
     ogcApiProcessesEndpoint: "https://zoo.example.org/ogc-api"}}' app.json \
  | jq -f _sources/cwl-app-package/transforms/cwl-to-osc-workflow.jq > record.json
```

## CWL validation with eoap-validator (build-time plugin)

`bblocks-config.yaml` declares a validator plugin (`plugins/bblocks-eoap-validator/`) that runs
[eoap-validator](https://github.com/eoap/eoap-validator) (`eoap-package` + `metadata` profiles) on every example
or test resource that is a CWL document (JSON or YAML with a top-level `cwlVersion`). Results appear in the
**Plugin** section of the validation report; EOAP errors fail the example, `needs-review` findings are warnings.

## Examples

| Block | Example | Checked by |
| --- | --- | --- |
| `cwl-app-package` | EOAP pattern-1 (`examples/pattern-1-osc.json`) | schema, eoap-validator, transform -> OSC profile |
| `cwl-app-package` | ILIAD oil spill + MEDSLIK pipeline (`examples/medslik-157.json`) | schema, eoap-validator, transform -> OSC profile |
| `osc-workflow-record` | jq output for pattern-1, OSC repository `delta-nbr` record, **osc-metadata-client output for medslik-157** | OSC profile |

To add another Application Package, convert it to JSON (CWL JSON is valid CWL), optionally merging the
Schema.org annotations that replace osc-metadata-client CLI options (`s:isPartOf`, `s:downloadUrl`):

```bash
python3 tools/cwl2json.py app.cwl extra.yaml > _sources/cwl-app-package/examples/app.json   # needs ruamel.yaml
```

## Build the register

```bash
docker run --rm --workdir /workspace -v "$(pwd):/workspace" \
  ghcr.io/opengeospatial/bblocks-postprocess --clean true --base-url http://localhost:9090/register/
```
