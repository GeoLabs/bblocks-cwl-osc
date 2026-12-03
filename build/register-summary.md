# EarthCODE CWL Application Package -> Open Science Catalogue building blocks

CWL Application Packages annotated with Schema.org, and a jq transform producing ESA Open Science
Catalogue workflow records (mapping of Terradue transpiler-mate + osc-client).


## Building Blocks

### `geolabs.earthcode.osc-workflow-record` — Open Science Catalogue workflow record

**Type:** schema

ESA EarthCODE Open Science Catalogue workflow record (`workflows/{id}/record.json`): an OGC API - Records GeoJSON record profiled with the rules of the OSC validator and the `osc:*` properties written by Terradue osc-client.

### `geolabs.earthcode.cwl-app-package` — CWL Application Package with Schema.org metadata (OSC-ready)

**Type:** schema

OGC EO Application Package (CWL `$graph` with a `Workflow`) annotated with root-level Schema.org `SoftwareApplication` metadata, as consumed by Terradue transpiler-mate / osc-client. Ships a jq transform producing an ESA Open Science Catalogue workflow record.

