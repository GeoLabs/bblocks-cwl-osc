## Open Science Catalogue workflow record

A workflow in the ESA EarthCODE Open Science Catalogue (OSC) is stored as
`workflows/{id}/record.json`, an OGC API - Records GeoJSON record. This block profiles
`ogc.api.records.v1.schemas.recordGeoJSON` with the rules enforced by the OSC validator
(`ESA-EarthCODE/open-science-catalog-validation`):

| Rule | Source |
|------|--------|
| `properties.osc:project` required (non-empty string, must match an existing `projects/{id}` folder - not checkable by JSON Schema) | `workflows/children.json`, `osc.json` |
| `properties.type` = `workflow` | `records.json` enum (`dataset`, `service`, `process`, `workflow`, `experiment`) |
| `created` / `updated` in UTC (`Z` or `+00:00`) | `osc.json` |
| `themes`: at least one, each `{scheme, concepts[{id}]}`; the OSC scheme is `https://github.com/stac-extensions/osc#theme` | `themes.json` |
| `contacts[].name` required | `contacts.json` |
| `license` from a closed list (SPDX identifiers + `proprietary`, `various`, ...) - compound values such as `Apache-2.0: MIT` are rejected | `license.json` |
| link `rel`/`type` combinations (root/parent/child/related = `application/json`, web related = `text/html`, `via` restricted list) | `catalog.json#/definitions/links_root_parent_child_2related_via_other` |

Additions not enforced by the OSC validator but produced by osc-client and kept as constraints when present:
`osc:type` = `workflow`, `osc:status` in `planned|ongoing|completed`.

Not checked here (manual steps of the OSC contribution process): the `child` link in
`workflows/catalog.json`, the reverse `related` link in the project `collection.json` and in the theme catalog,
uniqueness of the workflow id. The OSC documentation also requires at least one OSC theme, although the
validator schema only enforces `minItems: 1` when `themes` is present.
