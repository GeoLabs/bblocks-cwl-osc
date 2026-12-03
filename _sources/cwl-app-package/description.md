## CWL Application Package with Schema.org metadata

An OGC EO Application Package (OGC 20-089) is a CWL document whose `$graph` contains at least one
`Workflow` (the process exposed through OGC API - Processes Part 2, e.g. by ZOO-Project-DRU) and the
`CommandLineTool`s it runs. Terradue's [transpiler-mate](https://github.com/Terradue/transpiler-mate)
reads Schema.org `SoftwareApplication` metadata placed **at the root** of the document (prefix declared
in `$namespaces`, the whole document is JSON-LD-compacted with `$namespaces` as `expandContext`), and
[osc-client](https://github.com/Terradue/osc-client) (`osc-metadata-client ... workflow`) turns the
resulting OGC API Record into an Open Science Catalogue workflow record.

Each `$graph` item reuses `ogc.cwl.v1_2_1.CWLGraphItem`. The root `ogc.cwl.v1_2_1.CWL` block is not
reused because its `$graph` form allows a single item only.

### Transform `cwl-to-osc-workflow` (jq)

| CWL / Schema.org (root) | OSC record | Origin |
|---|---|---|
| main `Workflow` `id` (or `osc.id` in the wrapper) | `id` | osc-client `--id` overrides transpiler-mate's `urn:uuid:` |
| - | `type: Feature`, `conformsTo: [.../ogcapi-records-1/1.0/req/record-core]` | transpiler-mate model defaults |
| - | `geometry: MultiPoint [[-180,-90,180,90]]` | osc-client `load_record_geojson` |
| `s:name` | `properties.title` | transpiler-mate |
| `s:description` | `properties.description` | transpiler-mate |
| `s:dateCreated` | `properties.created`, `created` of help/application links | transpiler-mate / osc-client |
| `s:dateModified`, else `s:dateCreated` | `properties.updated` | **deviation**: transpiler-mate uses "now" |
| `s:keywords` plain strings | `properties.keywords` | transpiler-mate |
| `s:keywords` `s:DefinedTerm` in GCMD Science Keywords (`s:termCode` = UUID) | `properties.themes[{scheme: GCMD, concepts}]` | transpiler-mate (**approximated**, see below) |
| `s:keywords` `s:DefinedTerm` with `s:inDefinedTermSet` = `https://github.com/stac-extensions/osc#theme` | OSC theme + `related` link `../../themes/{id}/catalog.json` | **[EXT]** GeoLabs, follows existing OSC records |
| other `s:DefinedTerm`s | dropped | transpiler-mate |
| `s:author` (`s:Person` or `s:Role` wrapping `s:author`) | `properties.contacts[]`: `name` = "familyName, givenName", `identifier`, `organization` = first affiliation name, `position` = `s:roleName`, `emails[].value` | transpiler-mate |
| `s:license` (`s:CreativeWork`/URL, single or list) | `properties.license` = identifiers joined with `": "` | transpiler-mate |
| `s:softwareHelp` | `links[] rel=via, hreflang=en` | transpiler-mate |
| - | `version: "1"`, `language`/`languages`/`resourceLanguages` = en-US (with `alternate`), `formats: [{CWL, application/cwl}]` | transpiler-mate + osc-client |
| `s:isPartOf` (`s:ResearchProject`: `s:identifier`, `s:name`) or `osc.project` | `osc:project`, link `related ../../projects/{id}/collection.json` | osc-client `--project-id/--project-name` (**[EXT]** Schema.org source) |
| - | links `root ../../catalog.json`, `parent ../catalog.json` | osc-client |
| `osc.source`, else `s:downloadUrl`, else `{id}.cwl` | link `rel=application`, `type=application/cwl` | osc-client (CWL URL argument) |
| - | link `application-platform` → cwltool docs | osc-client |
| `osc.ogcApiProcessesEndpoint` | link `via {endpoint}/processes/{id}` | osc-client (omitted when not given) |
| `osc.geobrowserEndpoint` | link `alternate {endpoint}/processes/{id}` | osc-client (omitted when not given) |
| `s:codeRepository` | link `rel=vcs`, `vcs:type: git` | **[EXT]**, follows existing OSC records |
| - | `osc:type: workflow`, `type: workflow`, `osc:status` (`osc.status`, default `completed`) | osc-client |

### Known gaps vs. transpiler-mate / osc-client

- **GCMD themes**: transpiler-mate looks the UUID up in a bundled GCMD index and emits one concept per
  hierarchy level (`EARTH SCIENCE`, `ATMOSPHERE`, ...); jq has no access to the index, so a single concept
  (`s:name`, else `s:termCode`) is emitted.
- **Determinism**: transpiler-mate's `urn:uuid:` id and `updated = now()` are replaced by the workflow id and
  `s:dateModified`/`s:dateCreated`.
- **Datetime formatting**: dates are rendered `YYYY-MM-DDT00:00:00Z`, identical to osc-metadata-client 0.8.0
  (checked on the `medslik-157` example).
- **License resolution**: transpiler-mate resolves licenses against an SPDX index; here the SPDX id is taken from
  `s:identifier`, else parsed from an `spdx.org/licenses/...` URL, else the URL/name is kept.
- **Multiple licenses** produce `"A: B"`, exactly like transpiler-mate, which the OSC license list rejects.
- **Contacts**: `position` is not a property of the OSC contacts schema (it uses `positionName`/`roles`);
  kept for fidelity. Persons without family/given names fall back to `s:name`. osc-metadata-client 0.8.0 writes
  the string `"identifier": "None"` for persons without `s:identifier`; the transform omits it.
- Parent `workflows/catalog.json` update and the reverse links in the project/theme catalogs are not produced
  (osc-client does not write them for workflows either).
- **Provenance**: workflow records carry no provenance in osc-client; provenance (`osc-prov:*` properties:
  `generatedBy`, `startedAtTime`, `endedAtTime`, `describedByWorkflow`, ...) belongs to experiment/product
  records produced from job executions, which are out of scope for this transform.

### Verification against the Python toolchain

The `medslik-157` example (ILIAD oil spill + MEDSLIK pipeline) is checked end to end at build time:

1. JSON Schema of this block (each `$graph` item against `ogc.cwl.v1_2_1.CWLGraphItem`);
2. **eoap-validator** (`eoap-package` + `metadata` profiles), through the `bblocks_eoap_validator` validator
   plugin declared in `bblocks-config.yaml` (source in `plugins/bblocks-eoap-validator/`). The plugin runs on any
   JSON/YAML snippet or test resource with a top-level `cwlVersion`; EOAP `failed`/`blocked` errors fail the
   example, `needs-review` findings are reported as warnings;
3. the `cwl-to-osc-workflow` transform, whose output is validated against `geolabs.earthcode.osc-workflow-record`.

The record produced by `osc-metadata-client` (transpiler-mate + `cwl2ogcrecords`) for the same input is an example
of `geolabs.earthcode.osc-workflow-record`, so both conversion paths are validated against the same profile.
