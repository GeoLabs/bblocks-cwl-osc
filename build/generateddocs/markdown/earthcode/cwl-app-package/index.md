
# CWL Application Package with Schema.org metadata (OSC-ready) (Schema)

`geolabs.earthcode.cwl-app-package` *v0.1*

OGC EO Application Package (CWL `$graph` with a `Workflow`) annotated with root-level Schema.org `SoftwareApplication` metadata, as consumed by Terradue transpiler-mate / osc-client. Ships a jq transform producing an ESA Open Science Catalogue workflow record.

[*Status*](http://www.opengis.net/def/status): Under development

## Description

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

## Examples

### EOAP pattern-1 (water bodies detection), enriched for the Open Science Catalogue
The public [EOAP pattern-1](https://github.com/eoap/application-package-patterns/blob/main/cwl-workflow/pattern-1.cwl)
Application Package (Workflow + CommandLineTool in `$graph`, Schema.org metadata at the root),
with three Schema.org additions used by the transform instead of osc-client CLI options:

- `s:isPartOf` (`s:ResearchProject`) → `osc:project` and the `related` project link;
- a `s:DefinedTerm` keyword in the OSC theme scheme (`https://github.com/stac-extensions/osc#theme`) → OSC `themes`;
- `s:downloadUrl` → `application` link to the CWL document.

The JSON snippet is run through the `cwl-to-osc-workflow` transform; the output is validated
against `geolabs.earthcode.osc-workflow-record`.

#### json
```json
{
  "cwlVersion": "v1.2",
  "$namespaces": {
    "s": "https://schema.org/"
  },
  "s:softwareVersion": "2.0.0",
  "s:applicationCategory": "Earth Observation application package",
  "s:keywords": [
    "CWL",
    "Workflow",
    "Earth Observation",
    {
      "@type": "s:DefinedTerm",
      "s:name": "Land",
      "s:termCode": "land",
      "s:inDefinedTermSet": "https://github.com/stac-extensions/osc#theme"
    }
  ],
  "s:thumbnail": {
    "@type": "s:ImageObject",
    "s:contentUrl": "https://s3.waw3-2.cloudferro.com/swift/v1/stac-png/S2_L2A.jpg",
    "s:caption": "Water bodies detected based on the NDWI and otsu threshold",
    "s:encodingFormat": "image/jpeg",
    "s:height": "360",
    "s:width": "640"
  },
  "s:license": {
    "@type": "s:CreativeWork",
    "s:identifier": "Apache-2.0",
    "s:name": "Apache License 2.0",
    "s:url": "https://spdx.org/licenses/Apache-2.0.html"
  },
  "s:softwareHelp": [
    {
      "@type": "s:CreativeWork",
      "s:name": "User Manual",
      "s:url": "https://eoap.github.io/application-package-patterns/pattern-1/"
    }
  ],
  "s:author": [
    {
      "@type": "s:Role",
      "s:roleName": "Project administration",
      "s:startDate": "2025-01-01",
      "s:additionalType": "https://credit.niso.org/contributor-roles/project-administration/",
      "s:author": {
        "@type": "s:Person",
        "s:givenName": "Lois",
        "s:familyName": "Lane",
        "s:email": "lois.lane@meoga.com",
        "s:identifier": "https://orcid.org/0000-9999-0000-9999",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "Make Earth Observation Great Again",
          "s:email": "info@meoga.com",
          "s:identifier": "https://ror.org/9999cx000"
        }
      }
    },
    {
      "@type": "s:Role",
      "s:roleName": "Supervision",
      "s:startDate": "2025-01-01",
      "s:additionalType": "https://credit.niso.org/contributor-roles/supervision/",
      "s:author": {
        "@type": "s:Person",
        "s:givenName": "Clark",
        "s:familyName": "Kent",
        "s:email": "clark.kent@meoga.com",
        "s:identifier": "https://orcid.org/9999-0000-9999-0000",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "Make Earth Observation Great Again",
          "s:email": "info@meoga.com",
          "s:identifier": "https://ror.org/9999cx000"
        }
      }
    }
  ],
  "$graph": [
    {
      "class": "Workflow",
      "id": "pattern-1",
      "label": "Water bodies detection based on NDWI and the otsu threshold",
      "doc": "Water bodies detection based on NDWI and otsu threshold applied to a single Landsat-8/9 acquisition",
      "requirements": {
        "InlineJavascriptRequirement": {},
        "SchemaDefRequirement": {
          "types": [
            {
              "name": "https://raw.githubusercontent.com/eoap/schemas/main/string_format.yaml#URI",
              "type": "record",
              "fields": [
                {
                  "name": "value",
                  "type": "string"
                }
              ]
            },
            {
              "name": "#BBox",
              "type": "record",
              "fields": [
                {
                  "name": "bbox",
                  "type": {
                    "type": "array",
                    "items": "double"
                  }
                },
                {
                  "name": "crs",
                  "type": "string"
                }
              ]
            },
            {
              "name": "#SpectralBand",
              "type": "enum",
              "symbols": [
                "red",
                "green",
                "blue",
                "nir",
                "nir08",
                "swir16",
                "swir22"
              ]
            },
            {
              "name": "#CRS",
              "type": "enum",
              "symbols": [
                "4326",
                "3857",
                "32610",
                "32611",
                "native"
              ]
            },
            {
              "name": "#VegetationIndex",
              "type": "enum",
              "symbols": [
                "ndvi",
                "ndwi",
                "none"
              ]
            }
          ]
        }
      },
      "inputs": {
        "aoi": {
          "label": "area of interest",
          "doc": "area of interest as a bounding box",
          "type": "#BBox",
          "default": {
            "bbox": [
              -118.985,
              38.432,
              -118.183,
              38.938
            ],
            "crs": "CRS84"
          }
        },
        "epsg": {
          "label": "EPSG code",
          "doc": "EPSG code",
          "type": "#CRS",
          "default": "4326"
        },
        "bands": {
          "label": "bands used for the NDWI",
          "doc": "bands used for the NDWI",
          "type": "#SpectralBand[]",
          "default": [
            "green",
            "nir08"
          ]
        },
        "item": {
          "doc": "Landsat-8/9 acquisition reference",
          "label": "Landsat-8/9 acquisition reference",
          "type": "Directory"
        }
      },
      "outputs": [
        {
          "id": "water_bodies",
          "label": "Water bodies detected",
          "doc": "Water bodies detected based on the NDWI and otsu threshold",
          "outputSource": [
            "step/stac-catalog"
          ],
          "type": "Directory"
        }
      ],
      "steps": {
        "step": {
          "run": "#clt",
          "label": "Water bodies detection",
          "doc": "Water bodies detection based on NDWI and otsu threshold applied to a single Landsat-8/9 acquisition",
          "in": {
            "item": "item",
            "aoi": "aoi",
            "epsg": "epsg",
            "band": "bands"
          },
          "out": [
            "stac-catalog"
          ]
        }
      }
    },
    {
      "class": "CommandLineTool",
      "id": "clt",
      "requirements": {
        "InlineJavascriptRequirement": {},
        "EnvVarRequirement": {
          "envDef": {
            "PATH": "/app/envs/runner/bin"
          }
        },
        "ResourceRequirement": {
          "coresMin": 1,
          "ramMin": 2048,
          "coresMax": 1,
          "ramMax": 2048
        },
        "SchemaDefRequirement": {
          "types": [
            {
              "name": "https://raw.githubusercontent.com/eoap/schemas/main/string_format.yaml#URI",
              "type": "record",
              "fields": [
                {
                  "name": "value",
                  "type": "string"
                }
              ]
            },
            {
              "name": "#BBox",
              "type": "record",
              "fields": [
                {
                  "name": "bbox",
                  "type": {
                    "type": "array",
                    "items": "double"
                  }
                },
                {
                  "name": "crs",
                  "type": "string"
                }
              ]
            },
            {
              "name": "#SpectralBand",
              "type": "enum",
              "symbols": [
                "red",
                "green",
                "blue",
                "nir",
                "nir08",
                "swir16",
                "swir22"
              ]
            },
            {
              "name": "#CRS",
              "type": "enum",
              "symbols": [
                "4326",
                "3857",
                "32610",
                "32611",
                "native"
              ]
            },
            {
              "name": "#VegetationIndex",
              "type": "enum",
              "symbols": [
                "ndvi",
                "ndwi",
                "none"
              ]
            }
          ]
        }
      },
      "hints": {
        "DockerRequirement": {
          "dockerPull": "ghcr.io/eoap/application-package-patterns/runner@sha256:e9650bd0a6c5fc25ee5e52fcfa5cad8e77bb75582ce3a628ee43dfd5f3155ab0"
        }
      },
      "baseCommand": [
        "runner"
      ],
      "arguments": [
        "pattern-1"
      ],
      "inputs": {
        "item": {
          "type": "Directory",
          "inputBinding": {
            "prefix": "--input-item"
          },
          "label": "item",
          "doc": "item."
        },
        "aoi": {
          "type": "#BBox",
          "inputBinding": {
            "prefix": "--aoi",
            "valueFrom": "$(self.bbox.join(\",\"))"
          },
          "label": "aoi",
          "doc": "aoi."
        },
        "epsg": {
          "type": "#CRS",
          "inputBinding": {
            "prefix": "--epsg",
            "valueFrom": "$(self === \"native\" ? self : \"EPSG:\" + self)"
          },
          "label": "epsg",
          "doc": "epsg."
        },
        "band": {
          "type": [
            {
              "type": "array",
              "items": "#SpectralBand",
              "inputBinding": {
                "prefix": "--band"
              }
            }
          ],
          "label": "band",
          "doc": "band."
        }
      },
      "outputs": {
        "stac-catalog": {
          "outputBinding": {
            "glob": "."
          },
          "type": "Directory",
          "label": "stac-catalog",
          "doc": "stac catalog."
        }
      },
      "label": "clt",
      "doc": "application-package-patterns: clt."
    }
  ],
  "s:codeRepository": "https://github.com/eoap/application-package-patterns",
  "@type": "s:SoftwareApplication",
  "s:name": "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold",
  "s:description": "* one input parameter of type `Directory`\n* one output parameter of type `Directory`\n\n  This scenario typically takes one input, applies an algorithm and produces a result\n\nImplementation: delineate water bodies using NDWI and Otsu automatic threshold taking as input a Landsat-8/9 acquisition\n",
  "s:dateCreated": "2025-01-01",
  "s:operatingSystem": [
    "Linux",
    "macOS",
    "macOS Server"
  ],
  "s:softwareRequirements": [
    "https://cwltool.readthedocs.io/en/latest/",
    "https://www.python.org/"
  ],
  "s:publisher": {
    "@type": "s:Organization",
    "s:name": "Make Earth Observation Great Again",
    "s:email": "info@meoga.com",
    "s:identifier": "https://ror.org/9999cx000"
  },
  "s:contributor": [
    {
      "@type": "s:Role",
      "s:roleName": "Software",
      "s:startDate": "2025-01-01",
      "s:additionalType": "https://credit.niso.org/contributor-roles/software/",
      "s:contributor": {
        "@type": "s:Person",
        "s:givenName": "Lex",
        "s:familyName": "Luthor",
        "s:email": "lex.luthor@meoga.com",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "Make Earth Observation Great Again",
          "s:email": "info@meoga.com",
          "s:identifier": "https://ror.org/9999cx000"
        }
      }
    }
  ],
  "s:isPartOf": {
    "@type": "s:ResearchProject",
    "s:identifier": "earthcode-tutorial-examples",
    "s:name": "EarthCODE Tutorial Workshops"
  },
  "s:downloadUrl": "https://raw.githubusercontent.com/eoap/application-package-patterns/main/cwl-workflow/pattern-1.cwl"
}
```

#### jsonld
```jsonld
{
  "@context": [
    {
      "s": "https://schema.org/",
      "cwl": "https://w3id.org/cwl/cwl#"
    },
    "https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/cwl-app-package/context.jsonld"
  ],
  "cwlVersion": "v1.2",
  "$namespaces": {
    "s": "https://schema.org/"
  },
  "s:softwareVersion": "2.0.0",
  "s:applicationCategory": "Earth Observation application package",
  "s:keywords": [
    "CWL",
    "Workflow",
    "Earth Observation",
    {
      "@type": "s:DefinedTerm",
      "s:name": "Land",
      "s:termCode": "land",
      "s:inDefinedTermSet": "https://github.com/stac-extensions/osc#theme"
    }
  ],
  "s:thumbnail": {
    "@type": "s:ImageObject",
    "s:contentUrl": "https://s3.waw3-2.cloudferro.com/swift/v1/stac-png/S2_L2A.jpg",
    "s:caption": "Water bodies detected based on the NDWI and otsu threshold",
    "s:encodingFormat": "image/jpeg",
    "s:height": "360",
    "s:width": "640"
  },
  "s:license": {
    "@type": "s:CreativeWork",
    "s:identifier": "Apache-2.0",
    "s:name": "Apache License 2.0",
    "s:url": "https://spdx.org/licenses/Apache-2.0.html"
  },
  "s:softwareHelp": [
    {
      "@type": "s:CreativeWork",
      "s:name": "User Manual",
      "s:url": "https://eoap.github.io/application-package-patterns/pattern-1/"
    }
  ],
  "s:author": [
    {
      "@type": "s:Role",
      "s:roleName": "Project administration",
      "s:startDate": "2025-01-01",
      "s:additionalType": "https://credit.niso.org/contributor-roles/project-administration/",
      "s:author": {
        "@type": "s:Person",
        "s:givenName": "Lois",
        "s:familyName": "Lane",
        "s:email": "lois.lane@meoga.com",
        "s:identifier": "https://orcid.org/0000-9999-0000-9999",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "Make Earth Observation Great Again",
          "s:email": "info@meoga.com",
          "s:identifier": "https://ror.org/9999cx000"
        }
      }
    },
    {
      "@type": "s:Role",
      "s:roleName": "Supervision",
      "s:startDate": "2025-01-01",
      "s:additionalType": "https://credit.niso.org/contributor-roles/supervision/",
      "s:author": {
        "@type": "s:Person",
        "s:givenName": "Clark",
        "s:familyName": "Kent",
        "s:email": "clark.kent@meoga.com",
        "s:identifier": "https://orcid.org/9999-0000-9999-0000",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "Make Earth Observation Great Again",
          "s:email": "info@meoga.com",
          "s:identifier": "https://ror.org/9999cx000"
        }
      }
    }
  ],
  "$graph": [
    {
      "class": "Workflow",
      "id": "pattern-1",
      "label": "Water bodies detection based on NDWI and the otsu threshold",
      "doc": "Water bodies detection based on NDWI and otsu threshold applied to a single Landsat-8/9 acquisition",
      "requirements": {
        "InlineJavascriptRequirement": {},
        "SchemaDefRequirement": {
          "types": [
            {
              "name": "https://raw.githubusercontent.com/eoap/schemas/main/string_format.yaml#URI",
              "type": "record",
              "fields": [
                {
                  "name": "value",
                  "type": "string"
                }
              ]
            },
            {
              "name": "#BBox",
              "type": "record",
              "fields": [
                {
                  "name": "bbox",
                  "type": {
                    "type": "array",
                    "items": "double"
                  }
                },
                {
                  "name": "crs",
                  "type": "string"
                }
              ]
            },
            {
              "name": "#SpectralBand",
              "type": "enum",
              "symbols": [
                "red",
                "green",
                "blue",
                "nir",
                "nir08",
                "swir16",
                "swir22"
              ]
            },
            {
              "name": "#CRS",
              "type": "enum",
              "symbols": [
                "4326",
                "3857",
                "32610",
                "32611",
                "native"
              ]
            },
            {
              "name": "#VegetationIndex",
              "type": "enum",
              "symbols": [
                "ndvi",
                "ndwi",
                "none"
              ]
            }
          ]
        }
      },
      "inputs": {
        "aoi": {
          "label": "area of interest",
          "doc": "area of interest as a bounding box",
          "type": "#BBox",
          "default": {
            "bbox": [
              -118.985,
              38.432,
              -118.183,
              38.938
            ],
            "crs": "CRS84"
          }
        },
        "epsg": {
          "label": "EPSG code",
          "doc": "EPSG code",
          "type": "#CRS",
          "default": "4326"
        },
        "bands": {
          "label": "bands used for the NDWI",
          "doc": "bands used for the NDWI",
          "type": "#SpectralBand[]",
          "default": [
            "green",
            "nir08"
          ]
        },
        "item": {
          "doc": "Landsat-8/9 acquisition reference",
          "label": "Landsat-8/9 acquisition reference",
          "type": "Directory"
        }
      },
      "outputs": [
        {
          "id": "water_bodies",
          "label": "Water bodies detected",
          "doc": "Water bodies detected based on the NDWI and otsu threshold",
          "outputSource": [
            "step/stac-catalog"
          ],
          "type": "Directory"
        }
      ],
      "steps": {
        "step": {
          "run": "#clt",
          "label": "Water bodies detection",
          "doc": "Water bodies detection based on NDWI and otsu threshold applied to a single Landsat-8/9 acquisition",
          "in": {
            "item": "item",
            "aoi": "aoi",
            "epsg": "epsg",
            "band": "bands"
          },
          "out": [
            "stac-catalog"
          ]
        }
      }
    },
    {
      "class": "CommandLineTool",
      "id": "clt",
      "requirements": {
        "InlineJavascriptRequirement": {},
        "EnvVarRequirement": {
          "envDef": {
            "PATH": "/app/envs/runner/bin"
          }
        },
        "ResourceRequirement": {
          "coresMin": 1,
          "ramMin": 2048,
          "coresMax": 1,
          "ramMax": 2048
        },
        "SchemaDefRequirement": {
          "types": [
            {
              "name": "https://raw.githubusercontent.com/eoap/schemas/main/string_format.yaml#URI",
              "type": "record",
              "fields": [
                {
                  "name": "value",
                  "type": "string"
                }
              ]
            },
            {
              "name": "#BBox",
              "type": "record",
              "fields": [
                {
                  "name": "bbox",
                  "type": {
                    "type": "array",
                    "items": "double"
                  }
                },
                {
                  "name": "crs",
                  "type": "string"
                }
              ]
            },
            {
              "name": "#SpectralBand",
              "type": "enum",
              "symbols": [
                "red",
                "green",
                "blue",
                "nir",
                "nir08",
                "swir16",
                "swir22"
              ]
            },
            {
              "name": "#CRS",
              "type": "enum",
              "symbols": [
                "4326",
                "3857",
                "32610",
                "32611",
                "native"
              ]
            },
            {
              "name": "#VegetationIndex",
              "type": "enum",
              "symbols": [
                "ndvi",
                "ndwi",
                "none"
              ]
            }
          ]
        }
      },
      "hints": {
        "DockerRequirement": {
          "dockerPull": "ghcr.io/eoap/application-package-patterns/runner@sha256:e9650bd0a6c5fc25ee5e52fcfa5cad8e77bb75582ce3a628ee43dfd5f3155ab0"
        }
      },
      "baseCommand": [
        "runner"
      ],
      "arguments": [
        "pattern-1"
      ],
      "inputs": {
        "item": {
          "type": "Directory",
          "inputBinding": {
            "prefix": "--input-item"
          },
          "label": "item",
          "doc": "item."
        },
        "aoi": {
          "type": "#BBox",
          "inputBinding": {
            "prefix": "--aoi",
            "valueFrom": "$(self.bbox.join(\",\"))"
          },
          "label": "aoi",
          "doc": "aoi."
        },
        "epsg": {
          "type": "#CRS",
          "inputBinding": {
            "prefix": "--epsg",
            "valueFrom": "$(self === \"native\" ? self : \"EPSG:\" + self)"
          },
          "label": "epsg",
          "doc": "epsg."
        },
        "band": {
          "type": [
            {
              "type": "array",
              "items": "#SpectralBand",
              "inputBinding": {
                "prefix": "--band"
              }
            }
          ],
          "label": "band",
          "doc": "band."
        }
      },
      "outputs": {
        "stac-catalog": {
          "outputBinding": {
            "glob": "."
          },
          "type": "Directory",
          "label": "stac-catalog",
          "doc": "stac catalog."
        }
      },
      "label": "clt",
      "doc": "application-package-patterns: clt."
    }
  ],
  "s:codeRepository": "https://github.com/eoap/application-package-patterns",
  "@type": "s:SoftwareApplication",
  "s:name": "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold",
  "s:description": "* one input parameter of type `Directory`\n* one output parameter of type `Directory`\n\n  This scenario typically takes one input, applies an algorithm and produces a result\n\nImplementation: delineate water bodies using NDWI and Otsu automatic threshold taking as input a Landsat-8/9 acquisition\n",
  "s:dateCreated": "2025-01-01",
  "s:operatingSystem": [
    "Linux",
    "macOS",
    "macOS Server"
  ],
  "s:softwareRequirements": [
    "https://cwltool.readthedocs.io/en/latest/",
    "https://www.python.org/"
  ],
  "s:publisher": {
    "@type": "s:Organization",
    "s:name": "Make Earth Observation Great Again",
    "s:email": "info@meoga.com",
    "s:identifier": "https://ror.org/9999cx000"
  },
  "s:contributor": [
    {
      "@type": "s:Role",
      "s:roleName": "Software",
      "s:startDate": "2025-01-01",
      "s:additionalType": "https://credit.niso.org/contributor-roles/software/",
      "s:contributor": {
        "@type": "s:Person",
        "s:givenName": "Lex",
        "s:familyName": "Luthor",
        "s:email": "lex.luthor@meoga.com",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "Make Earth Observation Great Again",
          "s:email": "info@meoga.com",
          "s:identifier": "https://ror.org/9999cx000"
        }
      }
    }
  ],
  "s:isPartOf": {
    "@type": "s:ResearchProject",
    "s:identifier": "earthcode-tutorial-examples",
    "s:name": "EarthCODE Tutorial Workshops"
  },
  "s:downloadUrl": "https://raw.githubusercontent.com/eoap/application-package-patterns/main/cwl-workflow/pattern-1.cwl"
}
```

#### ttl
```ttl
@prefix cwl: <https://w3id.org/cwl/cwl#> .
@prefix ns1: <https://w3id.org/cwl/cwl#CommandLineBinding/> .
@prefix ns2: <https://w3id.org/cwl/cwl#SchemaDefRequirement/> .
@prefix ns3: <https://w3id.org/cwl/cwl#ResourceRequirement/> .
@prefix ns4: <https://w3id.org/cwl/cwl#CommandOutputBinding/> .
@prefix ns5: <https://w3id.org/cwl/cwl#EnvVarRequirement/> .
@prefix ns6: <https://w3id.org/cwl/cwl#DockerRequirement/> .
@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .
@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
@prefix s: <https://schema.org/> .
@prefix sld: <https://w3id.org/cwl/salad#> .
@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .

<file:///github/workspace/band> rdfs:label "band" ;
    rdfs:comment "band." ;
    sld:type [ cwl:inputBinding [ ns1:prefix "--band" ] ;
            sld:type <file:///github/workspace/array> ] .

<file:///github/workspace/bands> rdfs:label "bands used for the NDWI" ;
    rdfs:comment "bands used for the NDWI" ;
    sld:default "green",
        "nir08" ;
    sld:type <file:///github/workspace/#SpectralBand[]> .

<file:///github/workspace/bbox> sld:type [ sld:items xsd:double ;
            sld:type <file:///github/workspace/array> ],
        [ sld:items xsd:double ;
            sld:type <file:///github/workspace/array> ] .

<file:///github/workspace/clt> a cwl:CommandLineTool ;
    rdfs:label "clt" ;
    rdfs:comment "application-package-patterns: clt." ;
    cwl:arguments ( "pattern-1" ) ;
    cwl:baseCommand ( "runner" ) ;
    cwl:hints [ a cwl:DockerRequirement ;
            ns6:dockerPull "ghcr.io/eoap/application-package-patterns/runner@sha256:e9650bd0a6c5fc25ee5e52fcfa5cad8e77bb75582ce3a628ee43dfd5f3155ab0" ] ;
    cwl:inputs <file:///github/workspace/aoi>,
        <file:///github/workspace/band>,
        <file:///github/workspace/epsg>,
        <file:///github/workspace/item> ;
    cwl:outputs <file:///github/workspace/stac-catalog> ;
    cwl:requirements [ a cwl:EnvVarRequirement ;
            ns5:envDef "/app/envs/runner/bin" ],
        [ a cwl:InlineJavascriptRequirement ],
        [ a cwl:ResourceRequirement ;
            ns3:coresMax 1 ;
            ns3:coresMin 1 ;
            ns3:ramMax 2048 ;
            ns3:ramMin 2048 ],
        [ a cwl:SchemaDefRequirement ;
            ns2:types <file:///github/workspace/#BBox>,
                <file:///github/workspace/#CRS>,
                <file:///github/workspace/#SpectralBand>,
                <file:///github/workspace/#VegetationIndex>,
                <https://raw.githubusercontent.com/eoap/schemas/main/string_format.yaml#URI> ] .

<file:///github/workspace/crs> sld:type xsd:string .

<file:///github/workspace/pattern-1> a cwl:Workflow ;
    rdfs:label "Water bodies detection based on NDWI and the otsu threshold" ;
    rdfs:comment "Water bodies detection based on NDWI and otsu threshold applied to a single Landsat-8/9 acquisition" ;
    cwl:inputs <file:///github/workspace/aoi>,
        <file:///github/workspace/bands>,
        <file:///github/workspace/epsg>,
        <file:///github/workspace/item> ;
    cwl:outputs <file:///github/workspace/water_bodies> ;
    cwl:requirements [ a cwl:InlineJavascriptRequirement ],
        [ a cwl:SchemaDefRequirement ;
            ns2:types <file:///github/workspace/#BBox>,
                <file:///github/workspace/#CRS>,
                <file:///github/workspace/#SpectralBand>,
                <file:///github/workspace/#VegetationIndex>,
                <https://raw.githubusercontent.com/eoap/schemas/main/string_format.yaml#URI> ] .

<file:///github/workspace/stac-catalog> rdfs:label "stac-catalog" ;
    rdfs:comment "stac catalog." ;
    cwl:outputBinding [ ns4:glob "." ] ;
    sld:type cwl:Directory .

<file:///github/workspace/value> sld:type xsd:string .

<file:///github/workspace/water_bodies> rdfs:label "Water bodies detected" ;
    rdfs:comment "Water bodies detected based on the NDWI and otsu threshold" ;
    sld:type cwl:Directory .

<file:///github/workspace/#SpectralBand> sld:type <file:///github/workspace/enum> .

<file:///github/workspace/#VegetationIndex> sld:type <file:///github/workspace/enum> .

<file:///github/workspace/aoi> rdfs:label "aoi",
        "area of interest" ;
    rdfs:comment "aoi.",
        "area of interest as a bounding box" ;
    cwl:inputBinding [ ns1:prefix "--aoi" ;
            cwl:valueFrom "$(self.bbox.join(\",\"))" ] ;
    sld:default [ ] ;
    sld:type <file:///github/workspace/#BBox> .

<file:///github/workspace/epsg> rdfs:label "EPSG code",
        "epsg" ;
    rdfs:comment "EPSG code",
        "epsg." ;
    cwl:inputBinding [ ns1:prefix "--epsg" ;
            cwl:valueFrom "$(self === \"native\" ? self : \"EPSG:\" + self)" ] ;
    sld:default "4326" ;
    sld:type <file:///github/workspace/#CRS> .

<file:///github/workspace/item> rdfs:label "Landsat-8/9 acquisition reference",
        "item" ;
    rdfs:comment "Landsat-8/9 acquisition reference",
        "item." ;
    cwl:inputBinding [ ns1:prefix "--input-item" ] ;
    sld:type cwl:Directory .

<https://raw.githubusercontent.com/eoap/schemas/main/string_format.yaml#URI> sld:fields <file:///github/workspace/value> ;
    sld:type <file:///github/workspace/record> .

<file:///github/workspace/#BBox> sld:fields <file:///github/workspace/bbox>,
        <file:///github/workspace/crs> ;
    sld:type <file:///github/workspace/record> .

<file:///github/workspace/#CRS> sld:type <file:///github/workspace/enum> .

[] a s:SoftwareApplication ;
    s:applicationCategory "Earth Observation application package" ;
    s:author [ a s:Role ;
            s:additionalType <https://credit.niso.org/contributor-roles/project-administration/> ;
            s:author [ a s:Person ;
                    s:affiliation [ a s:Organization ;
                            s:email "info@meoga.com" ;
                            s:identifier "https://ror.org/9999cx000" ;
                            s:name "Make Earth Observation Great Again" ] ;
                    s:email "lois.lane@meoga.com" ;
                    s:familyName "Lane" ;
                    s:givenName "Lois" ;
                    s:identifier "https://orcid.org/0000-9999-0000-9999" ] ;
            s:roleName "Project administration" ;
            s:startDate "2025-01-01" ],
        [ a s:Role ;
            s:additionalType <https://credit.niso.org/contributor-roles/supervision/> ;
            s:author [ a s:Person ;
                    s:affiliation [ a s:Organization ;
                            s:email "info@meoga.com" ;
                            s:identifier "https://ror.org/9999cx000" ;
                            s:name "Make Earth Observation Great Again" ] ;
                    s:email "clark.kent@meoga.com" ;
                    s:familyName "Kent" ;
                    s:givenName "Clark" ;
                    s:identifier "https://orcid.org/9999-0000-9999-0000" ] ;
            s:roleName "Supervision" ;
            s:startDate "2025-01-01" ] ;
    s:codeRepository <https://github.com/eoap/application-package-patterns> ;
    s:contributor [ a s:Role ;
            s:additionalType <https://credit.niso.org/contributor-roles/software/> ;
            s:contributor [ a s:Person ;
                    s:affiliation [ a s:Organization ;
                            s:email "info@meoga.com" ;
                            s:identifier "https://ror.org/9999cx000" ;
                            s:name "Make Earth Observation Great Again" ] ;
                    s:email "lex.luthor@meoga.com" ;
                    s:familyName "Luthor" ;
                    s:givenName "Lex" ] ;
            s:roleName "Software" ;
            s:startDate "2025-01-01" ] ;
    s:dateCreated "2025-01-01" ;
    s:description """* one input parameter of type `Directory`
* one output parameter of type `Directory`

  This scenario typically takes one input, applies an algorithm and produces a result

Implementation: delineate water bodies using NDWI and Otsu automatic threshold taking as input a Landsat-8/9 acquisition
""" ;
    s:downloadUrl <https://raw.githubusercontent.com/eoap/application-package-patterns/main/cwl-workflow/pattern-1.cwl> ;
    s:hasPart <file:///github/workspace/clt>,
        <file:///github/workspace/pattern-1> ;
    s:isPartOf [ a s:ResearchProject ;
            s:identifier "earthcode-tutorial-examples" ;
            s:name "EarthCODE Tutorial Workshops" ] ;
    s:keywords [ a s:DefinedTerm ;
            s:inDefinedTermSet <https://github.com/stac-extensions/osc#theme> ;
            s:name "Land" ;
            s:termCode "land" ],
        "CWL",
        "Earth Observation",
        "Workflow" ;
    s:license [ a s:CreativeWork ;
            s:identifier "Apache-2.0" ;
            s:name "Apache License 2.0" ;
            s:url <https://spdx.org/licenses/Apache-2.0.html> ] ;
    s:name "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold" ;
    s:operatingSystem "Linux",
        "macOS",
        "macOS Server" ;
    s:publisher [ a s:Organization ;
            s:email "info@meoga.com" ;
            s:identifier "https://ror.org/9999cx000" ;
            s:name "Make Earth Observation Great Again" ] ;
    s:softwareHelp [ a s:CreativeWork ;
            s:name "User Manual" ;
            s:url <https://eoap.github.io/application-package-patterns/pattern-1/> ] ;
    s:softwareRequirements "https://cwltool.readthedocs.io/en/latest/",
        "https://www.python.org/" ;
    s:softwareVersion "2.0.0" ;
    s:thumbnail [ a s:ImageObject ;
            s:caption "Water bodies detected based on the NDWI and otsu threshold" ;
            s:contentUrl "https://s3.waw3-2.cloudferro.com/swift/v1/stac-png/S2_L2A.jpg" ;
            s:encodingFormat "image/jpeg" ;
            s:height "360" ;
            s:width "640" ] ;
    cwl:cwlVersion "v1.2" .


```


### ILIAD oil spill detection + MEDSLIK pipeline (medslik_157), validated with eoap-validator
A real-world, multi-step Application Package (`oilspill_pipeline_medslik_157`: data search,
preprocessing, object detection, segmentation, MEDSLIK drift simulation, NetCDF metadata and STAC
conversion), derived from the [ILIAD oil spill application packages](https://github.com/iliad-meeo/Iliad_oilspills_application_packages).

This example reproduces, and makes verifiable, the conversion chain run locally with the Python tools:

1. `eoap-validator 'medslik_157.cwl' --profile eoap-package --profile metadata`
   -> here run automatically by the `bblocks_eoap_validator` validator plugin (see `plugins/` in the repository);
2. `osc-metadata-client ... workflow` (transpiler-mate + `cwl2ogcrecords`)
   -> here reproduced by the `cwl-to-osc-workflow` jq transform, whose output is validated against
   `geolabs.earthcode.osc-workflow-record`. The record produced by `osc-metadata-client` itself is an example
   of that block.

The snippet is the CWL in JSON form (valid CWL, required by the jq transform), generated with
`python3 tools/cwl2json.py medslik_157.cwl extra.yaml`, where `extra.yaml` adds the two Schema.org
annotations standing for the osc-metadata-client CLI options:
`s:isPartOf` (OSC project, `--project-id/--project-name`) and `s:downloadUrl` (CWL source URL).

#### json
```json
{
  "$namespaces": {
    "s": "https://schema.org/"
  },
  "@type": "s:SoftwareApplication",
  "s:name": "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5",
  "s:description": "Sentinel-1 Oil Spill Object Detection Pipeline using Deep Learning tecniques",
  "s:dateCreated": "2024-12-01",
  "s:license": {
    "@type": "s:CreativeWork",
    "s:identifier": "MIT",
    "s:name": "MIT License",
    "s:url": "https://spdx.org/licenses/MIT.html"
  },
  "s:keywords": [
    "oil spill",
    "SAR",
    "deep learning",
    "object detection",
    "Sentinel-1"
  ],
  "s:softwareVersion": "1.0.0",
  "s:softwareHelp": [
    {
      "@type": "s:CreativeWork",
      "s:name": "Help",
      "s:url": "https://inesctec.pt"
    }
  ],
  "s:publisher": {
    "@type": "s:Organization",
    "s:name": "INESCTEC"
  },
  "s:author": [
    {
      "@type": "s:Role",
      "s:roleName": "Project administration",
      "s:additionalType": "https://credit.niso.org/contributor-roles/project-administration/",
      "s:author": {
        "@type": "s:Person",
        "s:givenName": "Sabrina",
        "s:familyName": "Outmani",
        "s:email": "outmani@meeo.it",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "MEEO SRL",
          "s:identifier": "https://ror.org/04s5n7912"
        }
      }
    },
    {
      "@type": "s:Role",
      "s:roleName": "Project administration",
      "s:additionalType": "https://credit.niso.org/contributor-roles/project-administration/",
      "s:author": {
        "@type": "s:Person",
        "s:givenName": "Noemi",
        "s:familyName": "Fazzini",
        "s:email": "fazzini@meeo.it",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "MEEO SRL",
          "s:identifier": "https://ror.org/04s5n7912"
        }
      }
    }
  ],
  "s:programmingLanguage": "python",
  "s:producer": {
    "@type": "s:Organization",
    "s:name": "MEEO SRL",
    "s:url": "https://meeo.it/",
    "s:address": {
      "@type": "s:PostalAddress",
      "s:addressCountry": "IT"
    }
  },
  "s:sourceOrganization": [
    {
      "@type": "s:Organization",
      "s:name": "MEEO SRL",
      "s:url": "https://meeo.it/",
      "s:address": {
        "@type": "s:PostalAddress",
        "s:addressCountry": "IT"
      }
    },
    {
      "@type": "s:Organization",
      "s:name": "FORTH",
      "s:url": "https://www.forth.gr/",
      "s:address": {
        "@type": "s:PostalAddress",
        "s:addressCountry": "GR"
      }
    },
    {
      "@type": "s:Organization",
      "s:name": "INESCTEC",
      "s:url": "https://inesctec.pt",
      "s:address": {
        "@type": "s:PostalAddress",
        "s:addressCountry": "PT"
      }
    }
  ],
  "s:temporalCoverage": "2014-01-01T00:00:00Z/",
  "s:spatialCoverage": {
    "@type": "s:GeoShape",
    "s:box": "-90 -180 90 180"
  },
  "s:citation": "",
  "cwlVersion": "v1.2",
  "$graph": [
    {
      "class": "Workflow",
      "id": "oilspill_pipeline_medslik_157",
      "label": "Oil Spill Detection and Analysis Pipeline 1-2-3-5",
      "doc": "Oil Spill Detection and Analysis Pipeline 1-2-3-5, Medslik forecasting",
      "inputs": {
        "use_case_directory": {
          "label": "Use case directory",
          "doc": "Path to directory as a string where to find input files and where to store outputs",
          "type": "string"
        },
        "bbox": {
          "label": "Bounding box",
          "doc": "Bounding box for image search",
          "type": "string?"
        },
        "start_date": {
          "label": "Start date",
          "doc": "Start date for data search",
          "type": "string?"
        },
        "time_interval": {
          "label": "Time interval",
          "doc": "Time interval (n of days) for data search",
          "type": "int?"
        },
        "end_date": {
          "label": "End date",
          "doc": "End date for data search",
          "type": "string?"
        },
        "verbose": {
          "label": "Verbose",
          "doc": "Enable verbose logging",
          "type": "boolean?"
        },
        "debug": {
          "label": "Debug",
          "doc": "Enable debug mode",
          "type": "boolean?"
        },
        "asf_username": {
          "label": "ASF Username",
          "doc": "Username for accessing ASF service",
          "type": "string"
        },
        "asf_password": {
          "label": "ASF Password",
          "doc": "Password for accessing ASF service",
          "type": "string"
        },
        "cont_slick": {
          "label": "Continuous slick",
          "doc": "Continuous slick option",
          "type": "string",
          "default": "NO"
        },
        "sat": {
          "label": "Satellite",
          "doc": "Satellite option",
          "type": "string",
          "default": "NO"
        },
        "use_high_res": {
          "label": "Use high resolution",
          "doc": "Use high resolution option",
          "type": "string",
          "default": "NO"
        },
        "min_lon": {
          "label": "Minimum longitude",
          "doc": "Minimum longitude of the geographic area to process.",
          "type": "float?",
          "default": 24.069118741783797
        },
        "max_lon": {
          "label": "Maximum longitude",
          "doc": "Maximum longitude of the geographic area to process.",
          "type": "float?",
          "default": 24.990341065648366
        },
        "min_lat": {
          "label": "Minimum latitude",
          "doc": "Minimum latitude of the geographic area to process.",
          "type": "float?",
          "default": 35.09663196120557
        },
        "max_lat": {
          "label": "Maximum latitude",
          "doc": "Maximum latitude of the geographic area to process.",
          "type": "float?",
          "default": 35.990635331961315
        },
        "lat_point": {
          "label": "Latitude point",
          "doc": "Latitude of the spill location.",
          "type": "float?",
          "default": 35.496
        },
        "lon_point": {
          "label": "Longitude point",
          "doc": "Longitude of the spill location.",
          "type": "float?",
          "default": -15.7433
        },
        "date_spill": {
          "label": "Date of spill",
          "doc": "Date and time when the spill occurred.",
          "type": "string?",
          "default": "2024-11-07T06:22:00Z"
        },
        "spill_dur": {
          "label": "Spill duration",
          "doc": "Duration of the spill",
          "type": "string"
        },
        "spill_res": {
          "label": "Spill resolution",
          "doc": "Resolution of the spill",
          "type": "string"
        },
        "spill_tons": {
          "label": "Spill tons",
          "doc": "Amount of spill in tons",
          "type": "float",
          "default": 1.4
        },
        "username": {
          "label": "Username",
          "doc": "Username for accessing the service",
          "type": "string"
        },
        "password": {
          "label": "Password",
          "doc": "Password for accessing the service",
          "type": "string"
        },
        "ftp_server": {
          "label": "FTP Server",
          "doc": "FTP server for uploading results",
          "type": "string"
        },
        "ftp_user": {
          "label": "FTP User",
          "doc": "FTP user for uploading results",
          "type": "string"
        },
        "ftp_password": {
          "label": "FTP Password",
          "doc": "FTP password for uploading results",
          "type": "string"
        },
        "remote_dir": {
          "label": "Remote Directory",
          "doc": "Remote directory for FTP upload",
          "type": "string"
        },
        "cds_token": {
          "label": "CDS Token",
          "doc": "Token for accessing the CDS service",
          "type": "string?"
        }
      },
      "steps": {
        "step_data_search": {
          "in": {
            "bbox": "bbox",
            "use_case_directory": "use_case_directory",
            "start_date": "start_date",
            "time_interval": "time_interval",
            "end_date": "end_date",
            "verbose": "verbose",
            "debug": "debug",
            "asf_username": "asf_username",
            "asf_password": "asf_password"
          },
          "run": "#datasearch_tool",
          "out": [
            "results",
            "sentinel_list"
          ]
        },
        "step_preprocessing": {
          "in": {
            "use_case_directory": "step_data_search/results",
            "sentinel_list": "step_data_search/sentinel_list",
            "verbose": "verbose",
            "debug": "debug"
          },
          "run": "#preprocessing_tool",
          "out": [
            "results",
            "db_list"
          ]
        },
        "step_object_detection": {
          "in": {
            "use_case_directory": "step_preprocessing/results",
            "db_list": "step_preprocessing/db_list",
            "verbose": "verbose",
            "debug": "debug"
          },
          "run": "#object_detection_tool",
          "out": [
            "results",
            "png_output_path",
            "csv_output_path"
          ]
        },
        "step_segmentation": {
          "in": {
            "use_case_directory": "step_object_detection/results",
            "sentinel_list": "step_data_search/sentinel_list",
            "png_output_path": "step_object_detection/png_output_path",
            "csv_output_path": "step_object_detection/csv_output_path",
            "verbose": "verbose",
            "debug": "debug"
          },
          "run": "#segmentation_tool",
          "out": [
            "results"
          ]
        },
        "step_medslik": {
          "in": {
            "use_case_directory": "step_segmentation/results",
            "cont_slick": "cont_slick",
            "sat": "sat",
            "use_high_res": "use_high_res",
            "min_lon": "min_lon",
            "max_lon": "max_lon",
            "min_lat": "min_lat",
            "max_lat": "max_lat",
            "lat_point": "lat_point",
            "lon_point": "lon_point",
            "date_spill": "date_spill",
            "spill_dur": "spill_dur",
            "spill_res": "spill_res",
            "spill_tons": "spill_tons",
            "username": "username",
            "password": "password",
            "ftp_server": "ftp_server",
            "ftp_password": "ftp_password",
            "ftp_user": "ftp_user",
            "remote_dir": "remote_dir",
            "cds_token": "cds_token",
            "results": "step_segmentation/results"
          },
          "run": "#medslik_tool",
          "out": [
            "results"
          ]
        },
        "step_netcdf_metadata": {
          "in": {
            "medslik_result": "step_medslik/results"
          },
          "run": "#netcdf_metadata_medslik",
          "out": [
            "metadata"
          ]
        },
        "step_2stac": {
          "in": {
            "medslik_result": "step_medslik/results",
            "metadata": "step_netcdf_metadata/metadata"
          },
          "run": "#2stac2_medslik_pipeline",
          "out": [
            "stac_result"
          ]
        }
      },
      "outputs": {
        "pipeline_output": {
          "label": "Pipeline output",
          "doc": "STAC catalog and related outputs generated by the pipeline.",
          "type": "Directory",
          "outputSource": "step_2stac/stac_result"
        }
      }
    },
    {
      "class": "CommandLineTool",
      "id": "datasearch_tool",
      "baseCommand": [
        "/srv/miniconda3/envs/oilspill001/bin/python",
        "-m",
        "oilspill001.main"
      ],
      "arguments": [
        {
          "valueFrom": "$(inputs.bbox)",
          "prefix": "--bbox"
        },
        "--use-case-directory",
        {
          "valueFrom": "$(inputs.use_case_directory)"
        },
        "--start-date",
        {
          "valueFrom": "$(inputs.start_date)"
        },
        {
          "valueFrom": "$(inputs.time_interval)",
          "prefix": "--time-interval"
        },
        {
          "valueFrom": "${ return inputs.end_date ? '--end-date ' + inputs.end_date : '' }\n"
        },
        {
          "valueFrom": "${ return inputs.verbose ? '--verbose' : '' }\n"
        },
        {
          "valueFrom": "${ return inputs.debug ? '--debug' : '' }\n"
        },
        "--asf-username",
        {
          "valueFrom": "$(inputs.asf_username)"
        },
        "--asf-password",
        {
          "valueFrom": "$(inputs.asf_password)"
        }
      ],
      "inputs": {
        "bbox": {
          "type": "string?",
          "doc": "Bounding box for image search",
          "s:name": "Bounding Box",
          "s:description": "Optional bounding box to restrict the image search."
        },
        "use_case_directory": {
          "type": "string",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "start_date": {
          "type": "string?",
          "doc": "Start date for data search",
          "s:name": "Start Date",
          "s:description": "The start date to search for data."
        },
        "time_interval": {
          "type": "int?",
          "doc": "Time interval (n of days) for data search",
          "s:name": "Time Interval",
          "s:description": "Number of days for the data search interval."
        },
        "end_date": {
          "type": "string?",
          "doc": "End date for data search",
          "s:name": "End Date",
          "s:description": "The end date for data search (optional)."
        },
        "verbose": {
          "type": "boolean?",
          "doc": "Enable verbose logging",
          "s:name": "Verbose Logging",
          "s:description": "Flag to enable verbose logging."
        },
        "debug": {
          "type": "boolean?",
          "doc": "Enable debug mode",
          "s:name": "Debug Mode",
          "s:description": "Flag to enable debug mode for additional logging."
        },
        "asf_username": {
          "type": "string",
          "doc": "Username for ASF",
          "s:name": "ASF Username",
          "s:description": "Username for the ASF platform authentication."
        },
        "asf_password": {
          "type": "string",
          "doc": "Password for ASF",
          "s:name": "ASF Password",
          "s:description": "Password for the ASF platform authentication."
        }
      },
      "outputs": {
        "results": {
          "type": "Directory",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory)"
          }
        },
        "sentinel_list": {
          "type": "File",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory)/raw_sentinel/sentinel_paths.txt"
          }
        }
      },
      "requirements": [
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/meeo-oilspill001:1.0.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 1,
          "ramMin": 512,
          "ramMax": 1024
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        },
        {
          "class": "InlineJavascriptRequirement"
        }
      ],
      "s:name": "Sentinel-1 Oil Spill Detection Data Search",
      "s:description": "ASF search for SAR images from Sentinel-1",
      "s:keywords": [
        "oil spill",
        "SAR",
        "Sentinel-1",
        "ASF"
      ],
      "s:programmingLanguage": "python",
      "s:softwareVersion": "1.0.0",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "MEEO SRL",
          "s:url": "https://meeo.it/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "IT"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:name": "Sabrina Outmani",
          "s:email": "outmani@meeo.it"
        },
        {
          "class": "s:Person",
          "s:name": "Noemi Fazzini",
          "s:email": "fazzini@meeo.it"
        }
      ],
      "s:dateCreated": "2024-12-01",
      "s:temporalCoverage": "2014-01-01T00:00:00Z/",
      "s:spatialCoverage": {
        "class": "s:GeoShape",
        "s:box": "-90 -180 90 180"
      },
      "s:codeRepository": null,
      "s:license": "https://opensource.org/licenses/MIT",
      "s:citation": ""
    },
    {
      "class": "CommandLineTool",
      "id": "preprocessing_tool",
      "baseCommand": [
        "/srv/miniconda3/envs/oilspill002/bin/python",
        "-m",
        "oilspill002.main"
      ],
      "arguments": [
        "--use-case-directory",
        {
          "valueFrom": "$(inputs.use_case_directory.path)"
        },
        "--sentinel-list",
        {
          "valueFrom": "$(inputs.sentinel_list.path)"
        },
        {
          "valueFrom": "${ return inputs.verbose ? '--verbose' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.debug ? '--debug' : ''; }\n",
          "shellQuote": false
        }
      ],
      "inputs": {
        "use_case_directory": {
          "type": "Directory",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "sentinel_list": {
          "type": "File",
          "doc": ".txt file containing sentinel data paths (output from application package 1) - sentinel_paths.txt",
          "s:name": "Sentinel list file",
          "s:description": "Text file containing sentinel data paths (output from application package 1) - sentinel_paths.txt"
        },
        "verbose": {
          "type": "boolean?",
          "doc": "Enable verbose logging",
          "s:name": "Verbose Logging",
          "s:description": "Flag to enable verbose logging."
        },
        "debug": {
          "type": "boolean?",
          "doc": "Enable debug mode",
          "s:name": "Debug Mode",
          "s:description": "Flag to enable debug mode for additional logging."
        }
      },
      "outputs": {
        "results": {
          "type": "Directory",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)"
          }
        },
        "db_list": {
          "type": "File",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)/intermediate_dir/db_paths.txt"
          }
        }
      },
      "requirements": [
        {
          "class": "InitialWorkDirRequirement",
          "listing": [
            {
              "entryname": "$(inputs.use_case_directory.basename)",
              "entry": "$(inputs.use_case_directory)",
              "writable": true
            }
          ]
        },
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/meeo-oilspill002:1.0.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 2,
          "ramMin": 2048,
          "ramMax": 4096
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        },
        {
          "class": "InlineJavascriptRequirement"
        }
      ],
      "s:name": "Sentinel-1 Oil Spill Detection Pipeline Preprocessing Tool",
      "s:description": "Pre-processing of SAR images from Sentinel-1",
      "s:keywords": [
        "oil spill",
        "SAR",
        "Sentinel-1",
        "snappy"
      ],
      "s:programmingLanguage": "python",
      "s:softwareVersion": "1.0.0",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "MEEO SRL",
          "s:url": "https://meeo.it/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "IT"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:email": "outmani@meeo.it",
          "s:name": "Sabrina Outmani"
        },
        {
          "class": "s:Person",
          "s:email": "fazzini@meeo.it",
          "s:name": "Noemi Fazzini"
        }
      ],
      "s:dateCreated": "2024-12-01",
      "s:temporalCoverage": "2014-01-01T00:00:00Z/",
      "s:spatialCoverage": {
        "class": "s:GeoShape",
        "s:box": "-90 -180 90 180"
      },
      "s:license": "https://opensource.org/licenses/MIT",
      "s:citation": ""
    },
    {
      "class": "CommandLineTool",
      "id": "object_detection_tool",
      "baseCommand": [
        "/srv/miniconda3/envs/oilspill003/bin/python",
        "-m",
        "oilspill003.main"
      ],
      "arguments": [
        "--use-case-directory",
        {
          "valueFrom": "$(inputs.use_case_directory.path)"
        },
        "--db-list",
        {
          "valueFrom": "$(inputs.db_list.path)"
        },
        {
          "valueFrom": "${ return inputs.range ? '--range' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.verbose ? '--verbose' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.debug ? '--debug' : ''; }\n",
          "shellQuote": false
        }
      ],
      "inputs": {
        "use_case_directory": {
          "type": "Directory",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "db_list": {
          "type": "File",
          "doc": ".txt file containing paths of preprocessed sentinel-1 images (output from application package 2) - db_paths.txt",
          "s:name": "Db list file",
          "s:description": ".txt file containing paths of preprocessed sentinel-1 images (output from application package 2) - db_paths.txt"
        },
        "range": {
          "type": "string?",
          "doc": "optional range 0-100 for image contrast enhancement",
          "s:name": "Range",
          "s:description": "optional range 0-100 for image contrast enhancement"
        },
        "verbose": {
          "type": "boolean?",
          "doc": "Enable verbose logging",
          "s:name": "Verbose Logging",
          "s:description": "Flag to enable verbose logging."
        },
        "debug": {
          "type": "boolean?",
          "doc": "Enable debug mode",
          "s:name": "Debug Mode",
          "s:description": "Flag to enable debug mode for additional logging."
        }
      },
      "outputs": {
        "results": {
          "type": "Directory",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)"
          }
        },
        "png_output_path": {
          "type": "File",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)/intermediate_dir/png_paths.txt"
          }
        },
        "csv_output_path": {
          "type": "File",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)/intermediate_dir/csv_paths.txt"
          }
        }
      },
      "requirements": [
        {
          "class": "InitialWorkDirRequirement",
          "listing": [
            {
              "entryname": "$(inputs.use_case_directory.basename)",
              "entry": "$(inputs.use_case_directory)",
              "writable": true
            }
          ]
        },
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/meeo-oilspill003:2.0.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 4,
          "ramMin": 4096,
          "ramMax": 8192
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        },
        {
          "class": "InlineJavascriptRequirement"
        }
      ],
      "s:name": "Sentinel-1 Oil Spill Object Detection Pipeline",
      "s:description": "Deep learning model designed for detecting oil spill signals globally from pre-processedSAR images from Sentinel-1.",
      "s:keywords": [
        "oil spill",
        "SAR",
        "Sentinel-1",
        "deep learning",
        "object detection"
      ],
      "s:programmingLanguage": "python",
      "s:softwareVersion": "1.0.0",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "MEEO SRL",
          "s:url": "https://meeo.it/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "IT"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:email": "outmani@meeo.it",
          "s:name": "Sabrina Outmani"
        },
        {
          "class": "s:Person",
          "s:email": "fazzini@meeo.it",
          "s:name": "Noemi Fazzini"
        }
      ],
      "s:dateCreated": "2024-12-01",
      "s:temporalCoverage": "2014-01-01T00:00:00Z/",
      "s:spatialCoverage": {
        "class": "s:GeoShape",
        "s:box": "-90 -180 90 180"
      },
      "s:license": "https://opensource.org/licenses/MIT",
      "s:citation": ""
    },
    {
      "class": "CommandLineTool",
      "id": "segmentation_tool",
      "baseCommand": [
        "/srv/miniconda3/envs/oilspill005/bin/python",
        "-m",
        "oilspill005.main"
      ],
      "arguments": [
        "--use-case-directory",
        {
          "valueFrom": "$(inputs.use_case_directory.path)"
        },
        "--sentinel-list",
        {
          "valueFrom": "$(inputs.sentinel_list.path)"
        },
        "--png-output-path",
        {
          "valueFrom": "$(inputs.png_output_path.path)"
        },
        "--csv-output-path",
        {
          "valueFrom": "$(inputs.csv_output_path.path)"
        },
        {
          "valueFrom": "${ return inputs.delete ? '--delete' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.verbose ? '--verbose' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.debug ? '--debug' : ''; }\n",
          "shellQuote": false
        }
      ],
      "inputs": {
        "use_case_directory": {
          "type": "Directory",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "sentinel_list": {
          "type": "File",
          "doc": ".txt file containing sentinel data paths (output from application package 1) - sentinel_paths.txt",
          "s:name": "Sentinel list file",
          "s:description": "Text file containing sentinel data paths (output from application package 1) - sentinel_paths.txt"
        },
        "png_output_path": {
          "type": "File",
          "doc": ".txt file containing png data paths (output from application package 3) - png_paths.txt",
          "s:name": "Png list file",
          "s:description": "Text file containing sentinel data paths (output from application package 3) - png_paths.txt"
        },
        "csv_output_path": {
          "type": "File",
          "doc": ".txt file containing csv data paths (output from application package 3) - csv_paths.txt",
          "s:name": "Csv list file",
          "s:description": "Text file containing sentinel data paths (output from application package 3) - csv_paths.txt"
        },
        "delete": {
          "type": "int?",
          "doc": "Enable deletion of generated auxiliary files",
          "s:name": null,
          "s:description": "Enable deletion of generated auxiliary files"
        },
        "verbose": {
          "type": "boolean?",
          "doc": "Enable verbose logging",
          "s:name": "Verbose Logging",
          "s:description": "Flag to enable verbose logging."
        },
        "debug": {
          "type": "boolean?",
          "doc": "Enable debug mode",
          "s:name": "Debug Mode",
          "s:description": "Flag to enable debug mode for additional logging."
        }
      },
      "outputs": {
        "results": {
          "type": "Directory",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)"
          }
        }
      },
      "requirements": [
        {
          "class": "InitialWorkDirRequirement",
          "listing": [
            {
              "entryname": "$(inputs.use_case_directory.basename)",
              "entry": "$(inputs.use_case_directory)",
              "writable": true
            }
          ]
        },
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/meeo-oilspill005:2.0.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 4,
          "ramMin": 2048,
          "ramMax": 8192
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        },
        {
          "class": "InlineJavascriptRequirement"
        }
      ],
      "s:name": "Sentinel-1 Oil Spill Detection and Segmentation Pipeline",
      "s:description": "Deep learning model for detection and segmentation oil spills in Sentinel-1 SAR images.",
      "s:keywords": [
        "oil spill",
        "SAR",
        "Sentinel-1",
        "deep learning",
        "segmentation"
      ],
      "s:programmingLanguage": "python",
      "s:softwareVersion": "1.0.0",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "MEEO SRL",
          "s:url": "https://meeo.it/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "IT"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:email": "outmani@meeo.it",
          "s:name": "Sabrina Outmani"
        },
        {
          "class": "s:Person",
          "s:email": "fazzini@meeo.it",
          "s:name": "Noemi Fazzini"
        }
      ],
      "s:dateCreated": "2024-12-01",
      "s:temporalCoverage": "2014-01-01T00:00:00Z/",
      "s:spatialCoverage": {
        "class": "s:GeoShape",
        "s:box": "-90 -180 90 180"
      },
      "s:license": "https://opensource.org/licenses/MIT",
      "s:citation": ""
    },
    {
      "class": "CommandLineTool",
      "id": "medslik_tool",
      "baseCommand": [
        "/opt/miniconda3/envs/application/bin/python",
        "/opt/MEDSLIK/RUN_medslik.py"
      ],
      "arguments": [
        "--use_case_directory",
        {
          "valueFrom": "$(inputs.use_case_directory.path)"
        },
        "--cont_slick",
        "$(inputs.cont_slick)",
        "--sat",
        "$(inputs.sat)",
        "--use_high_res",
        "$(inputs.use_high_res)",
        "--min_lon",
        "$(inputs.min_lon)",
        "--max_lon",
        "$(inputs.max_lon)",
        "--min_lat",
        "$(inputs.min_lat)",
        "--max_lat",
        "$(inputs.max_lat)",
        "--lat_point",
        "$(inputs.lat_point)",
        "--lon_point",
        "$(inputs.lon_point)",
        "--date_spill",
        "$(inputs.date_spill)",
        "--spill_dur",
        "$(inputs.spill_dur)",
        "--spill_res",
        "$(inputs.spill_res)",
        "--spill_tons",
        "$(inputs.spill_tons)",
        "--username",
        "$(inputs.username)",
        "--password",
        "$(inputs.password)",
        "--ftp_server",
        "$(inputs.ftp_server)",
        "--ftp_user",
        "$(inputs.ftp_user)",
        "--ftp_password",
        "$(inputs.ftp_password)",
        "--remote_dir",
        "$(inputs.remote_dir)",
        "--cds_token",
        "$(inputs.cds_token)"
      ],
      "inputs": {
        "use_case_directory": {
          "type": "Directory",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "cont_slick": {
          "type": "string",
          "default": "NO"
        },
        "sat": {
          "type": "string",
          "default": "NO"
        },
        "use_high_res": {
          "type": "string",
          "default": "NO"
        },
        "min_lon": {
          "type": "float?",
          "default": 24.069118741783797
        },
        "max_lon": {
          "type": "float?",
          "default": 24.990341065648366
        },
        "min_lat": {
          "type": "float?",
          "default": 35.09663196120557
        },
        "max_lat": {
          "type": "float?",
          "default": 35.990635331961315
        },
        "lat_point": {
          "type": "float?",
          "default": 35.496
        },
        "lon_point": {
          "type": "float?",
          "default": -15.7433
        },
        "date_spill": {
          "type": "string?",
          "default": "2024-11-07T06:22:00Z"
        },
        "spill_dur": {
          "type": "string"
        },
        "spill_res": {
          "type": "string"
        },
        "spill_tons": {
          "type": "float",
          "default": 1.4
        },
        "username": {
          "type": "string"
        },
        "password": {
          "type": "string"
        },
        "ftp_server": {
          "type": "string"
        },
        "ftp_user": {
          "type": "string"
        },
        "ftp_password": {
          "type": "string"
        },
        "remote_dir": {
          "type": "string"
        },
        "cds_token": {
          "type": "string?"
        },
        "results": {
          "type": "Directory",
          "inputBinding": {
            "position": 1
          }
        }
      },
      "outputs": {
        "results": {
          "outputBinding": {
            "glob": "$(runtime.outdir)/OUT/"
          },
          "type": "Directory",
          "doc": "NetCDF output file with the Medslik simulation results"
        }
      },
      "requirements": [
        {
          "class": "InlineJavascriptRequirement"
        },
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/forth-medslik-1.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 2,
          "ramMin": 2048,
          "ramMax": 4096
        },
        {
          "class": "EnvVarRequirement",
          "envDef": {
            "PATH": "/opt/miniconda3/envs/application/bin:/opt/conda/bin:/opt/conda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
          }
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        }
      ],
      "s:name": "medslik",
      "s:softwareVersion": "0.1.0",
      "s:description": "medslik",
      "s:keywords": [
        "medslik",
        "oil spill"
      ],
      "s:programmingLanguage": "python",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:email": "antonisparasyris@iacm.forth.gr",
          "s:name": "Antonios Parasyris"
        }
      ],
      "s:mantainer": [
        {
          "class": "s:Person",
          "s:email": "vasmeth@iacm.forth.gr",
          "s:name": "Vassiliki Metheniti"
        }
      ],
      "s:contributor": [
        {
          "class": "s:Person",
          "s:name": "Miguel Correia",
          "s:email": "miguel.r.correia@inesctec.pt"
        }
      ],
      "s:codeRepository": null,
      "s:dateCreated": "2025-01-27T16:00:00Z"
    },
    {
      "class": "CommandLineTool",
      "id": "netcdf_metadata_medslik",
      "baseCommand": "python",
      "arguments": [
        "/opt/parse.py",
        "--netcdf_file",
        {
          "valueFrom": "${\n  // Find the first .nc file in the input directory (recursively if needed)\n  function findNetcdfFile(dir) {\n    console.log(\"Searching for NetCDF file in:\", dir);\n    if (dir.class === 'File' && dir.basename.endsWith('.nc')) return dir.path;\n    if (dir.class === 'Directory' && dir.listing) {\n      for (const f of dir.listing) {\n        const found = findNetcdfFile(f);\n        if (found) return found;\n      }\n    }\n    return null;\n  }\n  const ncPath = findNetcdfFile(inputs.medslik_result);\n  if (!ncPath) throw new Error('No NetCDF file found in directory');\n  return ncPath;\n}\n"
        },
        "--extra_props",
        {
          "valueFrom": "$(runtime.outdir + '/extra_props.json')"
        }
      ],
      "inputs": {
        "medslik_result": {
          "type": "Directory",
          "loadListing": "deep_listing"
        }
      },
      "outputs": {
        "metadata": {
          "outputBinding": {
            "glob": "./metadata.json"
          },
          "type": "File"
        }
      },
      "requirements": {
        "MultipleInputFeatureRequirement": {},
        "ResourceRequirement": {
          "coresMin": 1,
          "coresMax": 1,
          "ramMin": 512,
          "ramMax": 1024
        },
        "InlineJavascriptRequirement": {},
        "DockerRequirement": {
          "dockerPull": "iliad-repository.inesctec.pt/netcdf-metadata:0.1.0"
        },
        "InitialWorkDirRequirement": {
          "listing": "${\n  return [{\n    \"class\": \"File\",\n    \"basename\": \"extra_props.json\",\n    \"contents\": JSON.stringify({\n      \"description\": \"Medslik simulation NetCDF file\",\n      \"keywords\": [\"metadata\", \"medslik\", \"netcdf\"],\n    })}];\n}\n"
        }
      },
      "s:name": "netcdf_metadata",
      "s:softwareVersion": "0.1.0",
      "s:description": "Extract metadata from NetCDF file",
      "s:keywords": [
        "netcdf",
        "metadata"
      ],
      "s:programmingLanguage": "python",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "INESCTEC",
        "s:url": "https://inesctec.pt",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "PT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:name": "Miguel Correia",
          "s:email": "miguel.r.correia@inesctec.pt"
        }
      ],
      "s:codeRepository": "https://pipe-drive.inesctec.pt/application-packages/tools/netcdf-metadata/netcdf_metadata_medslik_pipeline_0_1_0.cwl",
      "s:dateCreated": "2025-06-08T22:08:27Z"
    },
    {
      "class": "CommandLineTool",
      "id": "2stac2_medslik_pipeline",
      "baseCommand": "python",
      "arguments": [
        "/opt/2stac2.py",
        "--file",
        {
          "valueFrom": "${\n  function findNetcdfFile(dir) {\n    if (dir.class === 'File' && dir.basename.endsWith('.nc')) return dir.path;\n    if (dir.class === 'Directory' && dir.listing) {\n      for (const f of dir.listing) {\n        const found = findNetcdfFile(f);\n        if (found) return found;\n      }\n    }\n    return null;\n  }\n  const ncPath = findNetcdfFile(inputs.medslik_result);\n  if (!ncPath) throw new Error('No NetCDF file found in directory');\n  return ncPath;\n}\n"
        },
        "--metadata",
        {
          "valueFrom": "$(runtime.outdir + '/multiple_metadata.json')"
        }
      ],
      "inputs": {
        "medslik_result": {
          "doc": "Medslik simulation result",
          "type": "Directory",
          "loadListing": "deep_listing"
        },
        "metadata": {
          "doc": "metadata file description",
          "type": "File",
          "loadContents": true
        }
      },
      "outputs": {
        "stac_result": {
          "label": "STAC result",
          "outputBinding": {
            "glob": "stac_result"
          },
          "type": "Directory",
          "doc": "STAC output"
        }
      },
      "requirements": {
        "EnvVarRequirement": {
          "envDef": {
            "PATH": "/opt/conda/envs/application/bin:/opt/conda/condabin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
          }
        },
        "ResourceRequirement": {
          "coresMin": 1,
          "coresMax": 1,
          "ramMin": 512,
          "ramMax": 1024
        },
        "InlineJavascriptRequirement": {},
        "DockerRequirement": {
          "dockerPull": "iliad-repository.inesctec.pt/2stac2:0.2.0"
        },
        "InplaceUpdateRequirement": {
          "inplaceUpdate": true
        },
        "InitialWorkDirRequirement": {
          "listing": "${\n  const content = JSON.parse(inputs.metadata.contents);\n  const metadata = [{...JSON.parse(inputs.metadata.contents), filename: 'spill_properties.nc'}];\n  return [{\"class\": \"File\", \"basename\": \"multiple_metadata.json\", \"contents\": JSON.stringify(metadata) }];\n}\n"
        }
      },
      "s:name": "2stac2_medslik_pipeline",
      "s:softwareVersion": "0.2.0",
      "s:description": "2stac2 tool to transform Medslik result into a STAC",
      "s:keywords": [
        "stac",
        "metadata"
      ],
      "s:programmingLanguage": "python",
      "s:sourceOrganization": {
        "class": "s:Organization",
        "s:name": "INESCTEC",
        "s:url": "https://inesctec.pt",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "PT"
        }
      },
      "s:author": {
        "class": "s:Person",
        "s:name": "Miguel Correia",
        "s:email": "miguel.r.correia@inesctec.pt"
      },
      "s:codeRepository": "https://pipe-drive.inesctec.pt/application-packages/tools/2stac2/2stac2_medslik_pipeline_0_2_0.cwl",
      "s:dateCreated": "2025-06-08T23:17:18Z"
    }
  ],
  "s:isPartOf": {
    "@type": "s:ResearchProject",
    "s:identifier": "eh26-proj-apkg-osc",
    "s:name": "EH26 Application Package to OSC"
  },
  "s:downloadUrl": "https://raw.githubusercontent.com/GeoLabs/bblocks-cwl-osc/master/_sources/cwl-app-package/examples/medslik-157.json"
}

```

#### jsonld
```jsonld
{
  "@context": [
    {
      "s": "https://schema.org/",
      "cwl": "https://w3id.org/cwl/cwl#"
    },
    "https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/cwl-app-package/context.jsonld"
  ],
  "$namespaces": {
    "s": "https://schema.org/"
  },
  "@type": "s:SoftwareApplication",
  "s:name": "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5",
  "s:description": "Sentinel-1 Oil Spill Object Detection Pipeline using Deep Learning tecniques",
  "s:dateCreated": "2024-12-01",
  "s:license": {
    "@type": "s:CreativeWork",
    "s:identifier": "MIT",
    "s:name": "MIT License",
    "s:url": "https://spdx.org/licenses/MIT.html"
  },
  "s:keywords": [
    "oil spill",
    "SAR",
    "deep learning",
    "object detection",
    "Sentinel-1"
  ],
  "s:softwareVersion": "1.0.0",
  "s:softwareHelp": [
    {
      "@type": "s:CreativeWork",
      "s:name": "Help",
      "s:url": "https://inesctec.pt"
    }
  ],
  "s:publisher": {
    "@type": "s:Organization",
    "s:name": "INESCTEC"
  },
  "s:author": [
    {
      "@type": "s:Role",
      "s:roleName": "Project administration",
      "s:additionalType": "https://credit.niso.org/contributor-roles/project-administration/",
      "s:author": {
        "@type": "s:Person",
        "s:givenName": "Sabrina",
        "s:familyName": "Outmani",
        "s:email": "outmani@meeo.it",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "MEEO SRL",
          "s:identifier": "https://ror.org/04s5n7912"
        }
      }
    },
    {
      "@type": "s:Role",
      "s:roleName": "Project administration",
      "s:additionalType": "https://credit.niso.org/contributor-roles/project-administration/",
      "s:author": {
        "@type": "s:Person",
        "s:givenName": "Noemi",
        "s:familyName": "Fazzini",
        "s:email": "fazzini@meeo.it",
        "s:affiliation": {
          "@type": "s:Organization",
          "s:name": "MEEO SRL",
          "s:identifier": "https://ror.org/04s5n7912"
        }
      }
    }
  ],
  "s:programmingLanguage": "python",
  "s:producer": {
    "@type": "s:Organization",
    "s:name": "MEEO SRL",
    "s:url": "https://meeo.it/",
    "s:address": {
      "@type": "s:PostalAddress",
      "s:addressCountry": "IT"
    }
  },
  "s:sourceOrganization": [
    {
      "@type": "s:Organization",
      "s:name": "MEEO SRL",
      "s:url": "https://meeo.it/",
      "s:address": {
        "@type": "s:PostalAddress",
        "s:addressCountry": "IT"
      }
    },
    {
      "@type": "s:Organization",
      "s:name": "FORTH",
      "s:url": "https://www.forth.gr/",
      "s:address": {
        "@type": "s:PostalAddress",
        "s:addressCountry": "GR"
      }
    },
    {
      "@type": "s:Organization",
      "s:name": "INESCTEC",
      "s:url": "https://inesctec.pt",
      "s:address": {
        "@type": "s:PostalAddress",
        "s:addressCountry": "PT"
      }
    }
  ],
  "s:temporalCoverage": "2014-01-01T00:00:00Z/",
  "s:spatialCoverage": {
    "@type": "s:GeoShape",
    "s:box": "-90 -180 90 180"
  },
  "s:citation": "",
  "cwlVersion": "v1.2",
  "$graph": [
    {
      "class": "Workflow",
      "id": "oilspill_pipeline_medslik_157",
      "label": "Oil Spill Detection and Analysis Pipeline 1-2-3-5",
      "doc": "Oil Spill Detection and Analysis Pipeline 1-2-3-5, Medslik forecasting",
      "inputs": {
        "use_case_directory": {
          "label": "Use case directory",
          "doc": "Path to directory as a string where to find input files and where to store outputs",
          "type": "string"
        },
        "bbox": {
          "label": "Bounding box",
          "doc": "Bounding box for image search",
          "type": "string?"
        },
        "start_date": {
          "label": "Start date",
          "doc": "Start date for data search",
          "type": "string?"
        },
        "time_interval": {
          "label": "Time interval",
          "doc": "Time interval (n of days) for data search",
          "type": "int?"
        },
        "end_date": {
          "label": "End date",
          "doc": "End date for data search",
          "type": "string?"
        },
        "verbose": {
          "label": "Verbose",
          "doc": "Enable verbose logging",
          "type": "boolean?"
        },
        "debug": {
          "label": "Debug",
          "doc": "Enable debug mode",
          "type": "boolean?"
        },
        "asf_username": {
          "label": "ASF Username",
          "doc": "Username for accessing ASF service",
          "type": "string"
        },
        "asf_password": {
          "label": "ASF Password",
          "doc": "Password for accessing ASF service",
          "type": "string"
        },
        "cont_slick": {
          "label": "Continuous slick",
          "doc": "Continuous slick option",
          "type": "string",
          "default": "NO"
        },
        "sat": {
          "label": "Satellite",
          "doc": "Satellite option",
          "type": "string",
          "default": "NO"
        },
        "use_high_res": {
          "label": "Use high resolution",
          "doc": "Use high resolution option",
          "type": "string",
          "default": "NO"
        },
        "min_lon": {
          "label": "Minimum longitude",
          "doc": "Minimum longitude of the geographic area to process.",
          "type": "float?",
          "default": 24.069118741783797
        },
        "max_lon": {
          "label": "Maximum longitude",
          "doc": "Maximum longitude of the geographic area to process.",
          "type": "float?",
          "default": 24.990341065648366
        },
        "min_lat": {
          "label": "Minimum latitude",
          "doc": "Minimum latitude of the geographic area to process.",
          "type": "float?",
          "default": 35.09663196120557
        },
        "max_lat": {
          "label": "Maximum latitude",
          "doc": "Maximum latitude of the geographic area to process.",
          "type": "float?",
          "default": 35.990635331961315
        },
        "lat_point": {
          "label": "Latitude point",
          "doc": "Latitude of the spill location.",
          "type": "float?",
          "default": 35.496
        },
        "lon_point": {
          "label": "Longitude point",
          "doc": "Longitude of the spill location.",
          "type": "float?",
          "default": -15.7433
        },
        "date_spill": {
          "label": "Date of spill",
          "doc": "Date and time when the spill occurred.",
          "type": "string?",
          "default": "2024-11-07T06:22:00Z"
        },
        "spill_dur": {
          "label": "Spill duration",
          "doc": "Duration of the spill",
          "type": "string"
        },
        "spill_res": {
          "label": "Spill resolution",
          "doc": "Resolution of the spill",
          "type": "string"
        },
        "spill_tons": {
          "label": "Spill tons",
          "doc": "Amount of spill in tons",
          "type": "float",
          "default": 1.4
        },
        "username": {
          "label": "Username",
          "doc": "Username for accessing the service",
          "type": "string"
        },
        "password": {
          "label": "Password",
          "doc": "Password for accessing the service",
          "type": "string"
        },
        "ftp_server": {
          "label": "FTP Server",
          "doc": "FTP server for uploading results",
          "type": "string"
        },
        "ftp_user": {
          "label": "FTP User",
          "doc": "FTP user for uploading results",
          "type": "string"
        },
        "ftp_password": {
          "label": "FTP Password",
          "doc": "FTP password for uploading results",
          "type": "string"
        },
        "remote_dir": {
          "label": "Remote Directory",
          "doc": "Remote directory for FTP upload",
          "type": "string"
        },
        "cds_token": {
          "label": "CDS Token",
          "doc": "Token for accessing the CDS service",
          "type": "string?"
        }
      },
      "steps": {
        "step_data_search": {
          "in": {
            "bbox": "bbox",
            "use_case_directory": "use_case_directory",
            "start_date": "start_date",
            "time_interval": "time_interval",
            "end_date": "end_date",
            "verbose": "verbose",
            "debug": "debug",
            "asf_username": "asf_username",
            "asf_password": "asf_password"
          },
          "run": "#datasearch_tool",
          "out": [
            "results",
            "sentinel_list"
          ]
        },
        "step_preprocessing": {
          "in": {
            "use_case_directory": "step_data_search/results",
            "sentinel_list": "step_data_search/sentinel_list",
            "verbose": "verbose",
            "debug": "debug"
          },
          "run": "#preprocessing_tool",
          "out": [
            "results",
            "db_list"
          ]
        },
        "step_object_detection": {
          "in": {
            "use_case_directory": "step_preprocessing/results",
            "db_list": "step_preprocessing/db_list",
            "verbose": "verbose",
            "debug": "debug"
          },
          "run": "#object_detection_tool",
          "out": [
            "results",
            "png_output_path",
            "csv_output_path"
          ]
        },
        "step_segmentation": {
          "in": {
            "use_case_directory": "step_object_detection/results",
            "sentinel_list": "step_data_search/sentinel_list",
            "png_output_path": "step_object_detection/png_output_path",
            "csv_output_path": "step_object_detection/csv_output_path",
            "verbose": "verbose",
            "debug": "debug"
          },
          "run": "#segmentation_tool",
          "out": [
            "results"
          ]
        },
        "step_medslik": {
          "in": {
            "use_case_directory": "step_segmentation/results",
            "cont_slick": "cont_slick",
            "sat": "sat",
            "use_high_res": "use_high_res",
            "min_lon": "min_lon",
            "max_lon": "max_lon",
            "min_lat": "min_lat",
            "max_lat": "max_lat",
            "lat_point": "lat_point",
            "lon_point": "lon_point",
            "date_spill": "date_spill",
            "spill_dur": "spill_dur",
            "spill_res": "spill_res",
            "spill_tons": "spill_tons",
            "username": "username",
            "password": "password",
            "ftp_server": "ftp_server",
            "ftp_password": "ftp_password",
            "ftp_user": "ftp_user",
            "remote_dir": "remote_dir",
            "cds_token": "cds_token",
            "results": "step_segmentation/results"
          },
          "run": "#medslik_tool",
          "out": [
            "results"
          ]
        },
        "step_netcdf_metadata": {
          "in": {
            "medslik_result": "step_medslik/results"
          },
          "run": "#netcdf_metadata_medslik",
          "out": [
            "metadata"
          ]
        },
        "step_2stac": {
          "in": {
            "medslik_result": "step_medslik/results",
            "metadata": "step_netcdf_metadata/metadata"
          },
          "run": "#2stac2_medslik_pipeline",
          "out": [
            "stac_result"
          ]
        }
      },
      "outputs": {
        "pipeline_output": {
          "label": "Pipeline output",
          "doc": "STAC catalog and related outputs generated by the pipeline.",
          "type": "Directory",
          "outputSource": "step_2stac/stac_result"
        }
      }
    },
    {
      "class": "CommandLineTool",
      "id": "datasearch_tool",
      "baseCommand": [
        "/srv/miniconda3/envs/oilspill001/bin/python",
        "-m",
        "oilspill001.main"
      ],
      "arguments": [
        {
          "valueFrom": "$(inputs.bbox)",
          "prefix": "--bbox"
        },
        "--use-case-directory",
        {
          "valueFrom": "$(inputs.use_case_directory)"
        },
        "--start-date",
        {
          "valueFrom": "$(inputs.start_date)"
        },
        {
          "valueFrom": "$(inputs.time_interval)",
          "prefix": "--time-interval"
        },
        {
          "valueFrom": "${ return inputs.end_date ? '--end-date ' + inputs.end_date : '' }\n"
        },
        {
          "valueFrom": "${ return inputs.verbose ? '--verbose' : '' }\n"
        },
        {
          "valueFrom": "${ return inputs.debug ? '--debug' : '' }\n"
        },
        "--asf-username",
        {
          "valueFrom": "$(inputs.asf_username)"
        },
        "--asf-password",
        {
          "valueFrom": "$(inputs.asf_password)"
        }
      ],
      "inputs": {
        "bbox": {
          "type": "string?",
          "doc": "Bounding box for image search",
          "s:name": "Bounding Box",
          "s:description": "Optional bounding box to restrict the image search."
        },
        "use_case_directory": {
          "type": "string",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "start_date": {
          "type": "string?",
          "doc": "Start date for data search",
          "s:name": "Start Date",
          "s:description": "The start date to search for data."
        },
        "time_interval": {
          "type": "int?",
          "doc": "Time interval (n of days) for data search",
          "s:name": "Time Interval",
          "s:description": "Number of days for the data search interval."
        },
        "end_date": {
          "type": "string?",
          "doc": "End date for data search",
          "s:name": "End Date",
          "s:description": "The end date for data search (optional)."
        },
        "verbose": {
          "type": "boolean?",
          "doc": "Enable verbose logging",
          "s:name": "Verbose Logging",
          "s:description": "Flag to enable verbose logging."
        },
        "debug": {
          "type": "boolean?",
          "doc": "Enable debug mode",
          "s:name": "Debug Mode",
          "s:description": "Flag to enable debug mode for additional logging."
        },
        "asf_username": {
          "type": "string",
          "doc": "Username for ASF",
          "s:name": "ASF Username",
          "s:description": "Username for the ASF platform authentication."
        },
        "asf_password": {
          "type": "string",
          "doc": "Password for ASF",
          "s:name": "ASF Password",
          "s:description": "Password for the ASF platform authentication."
        }
      },
      "outputs": {
        "results": {
          "type": "Directory",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory)"
          }
        },
        "sentinel_list": {
          "type": "File",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory)/raw_sentinel/sentinel_paths.txt"
          }
        }
      },
      "requirements": [
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/meeo-oilspill001:1.0.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 1,
          "ramMin": 512,
          "ramMax": 1024
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        },
        {
          "class": "InlineJavascriptRequirement"
        }
      ],
      "s:name": "Sentinel-1 Oil Spill Detection Data Search",
      "s:description": "ASF search for SAR images from Sentinel-1",
      "s:keywords": [
        "oil spill",
        "SAR",
        "Sentinel-1",
        "ASF"
      ],
      "s:programmingLanguage": "python",
      "s:softwareVersion": "1.0.0",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "MEEO SRL",
          "s:url": "https://meeo.it/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "IT"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:name": "Sabrina Outmani",
          "s:email": "outmani@meeo.it"
        },
        {
          "class": "s:Person",
          "s:name": "Noemi Fazzini",
          "s:email": "fazzini@meeo.it"
        }
      ],
      "s:dateCreated": "2024-12-01",
      "s:temporalCoverage": "2014-01-01T00:00:00Z/",
      "s:spatialCoverage": {
        "class": "s:GeoShape",
        "s:box": "-90 -180 90 180"
      },
      "s:codeRepository": null,
      "s:license": "https://opensource.org/licenses/MIT",
      "s:citation": ""
    },
    {
      "class": "CommandLineTool",
      "id": "preprocessing_tool",
      "baseCommand": [
        "/srv/miniconda3/envs/oilspill002/bin/python",
        "-m",
        "oilspill002.main"
      ],
      "arguments": [
        "--use-case-directory",
        {
          "valueFrom": "$(inputs.use_case_directory.path)"
        },
        "--sentinel-list",
        {
          "valueFrom": "$(inputs.sentinel_list.path)"
        },
        {
          "valueFrom": "${ return inputs.verbose ? '--verbose' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.debug ? '--debug' : ''; }\n",
          "shellQuote": false
        }
      ],
      "inputs": {
        "use_case_directory": {
          "type": "Directory",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "sentinel_list": {
          "type": "File",
          "doc": ".txt file containing sentinel data paths (output from application package 1) - sentinel_paths.txt",
          "s:name": "Sentinel list file",
          "s:description": "Text file containing sentinel data paths (output from application package 1) - sentinel_paths.txt"
        },
        "verbose": {
          "type": "boolean?",
          "doc": "Enable verbose logging",
          "s:name": "Verbose Logging",
          "s:description": "Flag to enable verbose logging."
        },
        "debug": {
          "type": "boolean?",
          "doc": "Enable debug mode",
          "s:name": "Debug Mode",
          "s:description": "Flag to enable debug mode for additional logging."
        }
      },
      "outputs": {
        "results": {
          "type": "Directory",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)"
          }
        },
        "db_list": {
          "type": "File",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)/intermediate_dir/db_paths.txt"
          }
        }
      },
      "requirements": [
        {
          "class": "InitialWorkDirRequirement",
          "listing": [
            {
              "entryname": "$(inputs.use_case_directory.basename)",
              "entry": "$(inputs.use_case_directory)",
              "writable": true
            }
          ]
        },
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/meeo-oilspill002:1.0.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 2,
          "ramMin": 2048,
          "ramMax": 4096
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        },
        {
          "class": "InlineJavascriptRequirement"
        }
      ],
      "s:name": "Sentinel-1 Oil Spill Detection Pipeline Preprocessing Tool",
      "s:description": "Pre-processing of SAR images from Sentinel-1",
      "s:keywords": [
        "oil spill",
        "SAR",
        "Sentinel-1",
        "snappy"
      ],
      "s:programmingLanguage": "python",
      "s:softwareVersion": "1.0.0",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "MEEO SRL",
          "s:url": "https://meeo.it/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "IT"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:email": "outmani@meeo.it",
          "s:name": "Sabrina Outmani"
        },
        {
          "class": "s:Person",
          "s:email": "fazzini@meeo.it",
          "s:name": "Noemi Fazzini"
        }
      ],
      "s:dateCreated": "2024-12-01",
      "s:temporalCoverage": "2014-01-01T00:00:00Z/",
      "s:spatialCoverage": {
        "class": "s:GeoShape",
        "s:box": "-90 -180 90 180"
      },
      "s:license": "https://opensource.org/licenses/MIT",
      "s:citation": ""
    },
    {
      "class": "CommandLineTool",
      "id": "object_detection_tool",
      "baseCommand": [
        "/srv/miniconda3/envs/oilspill003/bin/python",
        "-m",
        "oilspill003.main"
      ],
      "arguments": [
        "--use-case-directory",
        {
          "valueFrom": "$(inputs.use_case_directory.path)"
        },
        "--db-list",
        {
          "valueFrom": "$(inputs.db_list.path)"
        },
        {
          "valueFrom": "${ return inputs.range ? '--range' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.verbose ? '--verbose' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.debug ? '--debug' : ''; }\n",
          "shellQuote": false
        }
      ],
      "inputs": {
        "use_case_directory": {
          "type": "Directory",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "db_list": {
          "type": "File",
          "doc": ".txt file containing paths of preprocessed sentinel-1 images (output from application package 2) - db_paths.txt",
          "s:name": "Db list file",
          "s:description": ".txt file containing paths of preprocessed sentinel-1 images (output from application package 2) - db_paths.txt"
        },
        "range": {
          "type": "string?",
          "doc": "optional range 0-100 for image contrast enhancement",
          "s:name": "Range",
          "s:description": "optional range 0-100 for image contrast enhancement"
        },
        "verbose": {
          "type": "boolean?",
          "doc": "Enable verbose logging",
          "s:name": "Verbose Logging",
          "s:description": "Flag to enable verbose logging."
        },
        "debug": {
          "type": "boolean?",
          "doc": "Enable debug mode",
          "s:name": "Debug Mode",
          "s:description": "Flag to enable debug mode for additional logging."
        }
      },
      "outputs": {
        "results": {
          "type": "Directory",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)"
          }
        },
        "png_output_path": {
          "type": "File",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)/intermediate_dir/png_paths.txt"
          }
        },
        "csv_output_path": {
          "type": "File",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)/intermediate_dir/csv_paths.txt"
          }
        }
      },
      "requirements": [
        {
          "class": "InitialWorkDirRequirement",
          "listing": [
            {
              "entryname": "$(inputs.use_case_directory.basename)",
              "entry": "$(inputs.use_case_directory)",
              "writable": true
            }
          ]
        },
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/meeo-oilspill003:2.0.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 4,
          "ramMin": 4096,
          "ramMax": 8192
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        },
        {
          "class": "InlineJavascriptRequirement"
        }
      ],
      "s:name": "Sentinel-1 Oil Spill Object Detection Pipeline",
      "s:description": "Deep learning model designed for detecting oil spill signals globally from pre-processedSAR images from Sentinel-1.",
      "s:keywords": [
        "oil spill",
        "SAR",
        "Sentinel-1",
        "deep learning",
        "object detection"
      ],
      "s:programmingLanguage": "python",
      "s:softwareVersion": "1.0.0",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "MEEO SRL",
          "s:url": "https://meeo.it/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "IT"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:email": "outmani@meeo.it",
          "s:name": "Sabrina Outmani"
        },
        {
          "class": "s:Person",
          "s:email": "fazzini@meeo.it",
          "s:name": "Noemi Fazzini"
        }
      ],
      "s:dateCreated": "2024-12-01",
      "s:temporalCoverage": "2014-01-01T00:00:00Z/",
      "s:spatialCoverage": {
        "class": "s:GeoShape",
        "s:box": "-90 -180 90 180"
      },
      "s:license": "https://opensource.org/licenses/MIT",
      "s:citation": ""
    },
    {
      "class": "CommandLineTool",
      "id": "segmentation_tool",
      "baseCommand": [
        "/srv/miniconda3/envs/oilspill005/bin/python",
        "-m",
        "oilspill005.main"
      ],
      "arguments": [
        "--use-case-directory",
        {
          "valueFrom": "$(inputs.use_case_directory.path)"
        },
        "--sentinel-list",
        {
          "valueFrom": "$(inputs.sentinel_list.path)"
        },
        "--png-output-path",
        {
          "valueFrom": "$(inputs.png_output_path.path)"
        },
        "--csv-output-path",
        {
          "valueFrom": "$(inputs.csv_output_path.path)"
        },
        {
          "valueFrom": "${ return inputs.delete ? '--delete' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.verbose ? '--verbose' : ''; }\n",
          "shellQuote": false
        },
        {
          "valueFrom": "${ return inputs.debug ? '--debug' : ''; }\n",
          "shellQuote": false
        }
      ],
      "inputs": {
        "use_case_directory": {
          "type": "Directory",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "sentinel_list": {
          "type": "File",
          "doc": ".txt file containing sentinel data paths (output from application package 1) - sentinel_paths.txt",
          "s:name": "Sentinel list file",
          "s:description": "Text file containing sentinel data paths (output from application package 1) - sentinel_paths.txt"
        },
        "png_output_path": {
          "type": "File",
          "doc": ".txt file containing png data paths (output from application package 3) - png_paths.txt",
          "s:name": "Png list file",
          "s:description": "Text file containing sentinel data paths (output from application package 3) - png_paths.txt"
        },
        "csv_output_path": {
          "type": "File",
          "doc": ".txt file containing csv data paths (output from application package 3) - csv_paths.txt",
          "s:name": "Csv list file",
          "s:description": "Text file containing sentinel data paths (output from application package 3) - csv_paths.txt"
        },
        "delete": {
          "type": "int?",
          "doc": "Enable deletion of generated auxiliary files",
          "s:name": null,
          "s:description": "Enable deletion of generated auxiliary files"
        },
        "verbose": {
          "type": "boolean?",
          "doc": "Enable verbose logging",
          "s:name": "Verbose Logging",
          "s:description": "Flag to enable verbose logging."
        },
        "debug": {
          "type": "boolean?",
          "doc": "Enable debug mode",
          "s:name": "Debug Mode",
          "s:description": "Flag to enable debug mode for additional logging."
        }
      },
      "outputs": {
        "results": {
          "type": "Directory",
          "outputBinding": {
            "glob": "$(inputs.use_case_directory.path)"
          }
        }
      },
      "requirements": [
        {
          "class": "InitialWorkDirRequirement",
          "listing": [
            {
              "entryname": "$(inputs.use_case_directory.basename)",
              "entry": "$(inputs.use_case_directory)",
              "writable": true
            }
          ]
        },
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/meeo-oilspill005:2.0.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 4,
          "ramMin": 2048,
          "ramMax": 8192
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        },
        {
          "class": "InlineJavascriptRequirement"
        }
      ],
      "s:name": "Sentinel-1 Oil Spill Detection and Segmentation Pipeline",
      "s:description": "Deep learning model for detection and segmentation oil spills in Sentinel-1 SAR images.",
      "s:keywords": [
        "oil spill",
        "SAR",
        "Sentinel-1",
        "deep learning",
        "segmentation"
      ],
      "s:programmingLanguage": "python",
      "s:softwareVersion": "1.0.0",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "MEEO SRL",
          "s:url": "https://meeo.it/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "IT"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        },
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:email": "outmani@meeo.it",
          "s:name": "Sabrina Outmani"
        },
        {
          "class": "s:Person",
          "s:email": "fazzini@meeo.it",
          "s:name": "Noemi Fazzini"
        }
      ],
      "s:dateCreated": "2024-12-01",
      "s:temporalCoverage": "2014-01-01T00:00:00Z/",
      "s:spatialCoverage": {
        "class": "s:GeoShape",
        "s:box": "-90 -180 90 180"
      },
      "s:license": "https://opensource.org/licenses/MIT",
      "s:citation": ""
    },
    {
      "class": "CommandLineTool",
      "id": "medslik_tool",
      "baseCommand": [
        "/opt/miniconda3/envs/application/bin/python",
        "/opt/MEDSLIK/RUN_medslik.py"
      ],
      "arguments": [
        "--use_case_directory",
        {
          "valueFrom": "$(inputs.use_case_directory.path)"
        },
        "--cont_slick",
        "$(inputs.cont_slick)",
        "--sat",
        "$(inputs.sat)",
        "--use_high_res",
        "$(inputs.use_high_res)",
        "--min_lon",
        "$(inputs.min_lon)",
        "--max_lon",
        "$(inputs.max_lon)",
        "--min_lat",
        "$(inputs.min_lat)",
        "--max_lat",
        "$(inputs.max_lat)",
        "--lat_point",
        "$(inputs.lat_point)",
        "--lon_point",
        "$(inputs.lon_point)",
        "--date_spill",
        "$(inputs.date_spill)",
        "--spill_dur",
        "$(inputs.spill_dur)",
        "--spill_res",
        "$(inputs.spill_res)",
        "--spill_tons",
        "$(inputs.spill_tons)",
        "--username",
        "$(inputs.username)",
        "--password",
        "$(inputs.password)",
        "--ftp_server",
        "$(inputs.ftp_server)",
        "--ftp_user",
        "$(inputs.ftp_user)",
        "--ftp_password",
        "$(inputs.ftp_password)",
        "--remote_dir",
        "$(inputs.remote_dir)",
        "--cds_token",
        "$(inputs.cds_token)"
      ],
      "inputs": {
        "use_case_directory": {
          "type": "Directory",
          "doc": "Directory where to find input files and store outputs",
          "s:name": "Use Case Directory",
          "s:description": "Directory to store input and output files."
        },
        "cont_slick": {
          "type": "string",
          "default": "NO"
        },
        "sat": {
          "type": "string",
          "default": "NO"
        },
        "use_high_res": {
          "type": "string",
          "default": "NO"
        },
        "min_lon": {
          "type": "float?",
          "default": 24.069118741783797
        },
        "max_lon": {
          "type": "float?",
          "default": 24.990341065648366
        },
        "min_lat": {
          "type": "float?",
          "default": 35.09663196120557
        },
        "max_lat": {
          "type": "float?",
          "default": 35.990635331961315
        },
        "lat_point": {
          "type": "float?",
          "default": 35.496
        },
        "lon_point": {
          "type": "float?",
          "default": -15.7433
        },
        "date_spill": {
          "type": "string?",
          "default": "2024-11-07T06:22:00Z"
        },
        "spill_dur": {
          "type": "string"
        },
        "spill_res": {
          "type": "string"
        },
        "spill_tons": {
          "type": "float",
          "default": 1.4
        },
        "username": {
          "type": "string"
        },
        "password": {
          "type": "string"
        },
        "ftp_server": {
          "type": "string"
        },
        "ftp_user": {
          "type": "string"
        },
        "ftp_password": {
          "type": "string"
        },
        "remote_dir": {
          "type": "string"
        },
        "cds_token": {
          "type": "string?"
        },
        "results": {
          "type": "Directory",
          "inputBinding": {
            "position": 1
          }
        }
      },
      "outputs": {
        "results": {
          "outputBinding": {
            "glob": "$(runtime.outdir)/OUT/"
          },
          "type": "Directory",
          "doc": "NetCDF output file with the Medslik simulation results"
        }
      },
      "requirements": [
        {
          "class": "InlineJavascriptRequirement"
        },
        {
          "class": "DockerRequirement",
          "dockerPull": "iliad-repository.inesctec.pt/forth-medslik-1.0"
        },
        {
          "class": "ResourceRequirement",
          "coresMin": 1,
          "coresMax": 2,
          "ramMin": 2048,
          "ramMax": 4096
        },
        {
          "class": "EnvVarRequirement",
          "envDef": {
            "PATH": "/opt/miniconda3/envs/application/bin:/opt/conda/bin:/opt/conda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
          }
        },
        {
          "class": "NetworkAccess",
          "networkAccess": true
        }
      ],
      "s:name": "medslik",
      "s:softwareVersion": "0.1.0",
      "s:description": "medslik",
      "s:keywords": [
        "medslik",
        "oil spill"
      ],
      "s:programmingLanguage": "python",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "MEEO SRL",
        "s:url": "https://meeo.it/",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "IT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "FORTH",
          "s:url": "https://www.forth.gr/",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "GR"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:email": "antonisparasyris@iacm.forth.gr",
          "s:name": "Antonios Parasyris"
        }
      ],
      "s:mantainer": [
        {
          "class": "s:Person",
          "s:email": "vasmeth@iacm.forth.gr",
          "s:name": "Vassiliki Metheniti"
        }
      ],
      "s:contributor": [
        {
          "class": "s:Person",
          "s:name": "Miguel Correia",
          "s:email": "miguel.r.correia@inesctec.pt"
        }
      ],
      "s:codeRepository": null,
      "s:dateCreated": "2025-01-27T16:00:00Z"
    },
    {
      "class": "CommandLineTool",
      "id": "netcdf_metadata_medslik",
      "baseCommand": "python",
      "arguments": [
        "/opt/parse.py",
        "--netcdf_file",
        {
          "valueFrom": "${\n  // Find the first .nc file in the input directory (recursively if needed)\n  function findNetcdfFile(dir) {\n    console.log(\"Searching for NetCDF file in:\", dir);\n    if (dir.class === 'File' && dir.basename.endsWith('.nc')) return dir.path;\n    if (dir.class === 'Directory' && dir.listing) {\n      for (const f of dir.listing) {\n        const found = findNetcdfFile(f);\n        if (found) return found;\n      }\n    }\n    return null;\n  }\n  const ncPath = findNetcdfFile(inputs.medslik_result);\n  if (!ncPath) throw new Error('No NetCDF file found in directory');\n  return ncPath;\n}\n"
        },
        "--extra_props",
        {
          "valueFrom": "$(runtime.outdir + '/extra_props.json')"
        }
      ],
      "inputs": {
        "medslik_result": {
          "type": "Directory",
          "loadListing": "deep_listing"
        }
      },
      "outputs": {
        "metadata": {
          "outputBinding": {
            "glob": "./metadata.json"
          },
          "type": "File"
        }
      },
      "requirements": {
        "MultipleInputFeatureRequirement": {},
        "ResourceRequirement": {
          "coresMin": 1,
          "coresMax": 1,
          "ramMin": 512,
          "ramMax": 1024
        },
        "InlineJavascriptRequirement": {},
        "DockerRequirement": {
          "dockerPull": "iliad-repository.inesctec.pt/netcdf-metadata:0.1.0"
        },
        "InitialWorkDirRequirement": {
          "listing": "${\n  return [{\n    \"class\": \"File\",\n    \"basename\": \"extra_props.json\",\n    \"contents\": JSON.stringify({\n      \"description\": \"Medslik simulation NetCDF file\",\n      \"keywords\": [\"metadata\", \"medslik\", \"netcdf\"],\n    })}];\n}\n"
        }
      },
      "s:name": "netcdf_metadata",
      "s:softwareVersion": "0.1.0",
      "s:description": "Extract metadata from NetCDF file",
      "s:keywords": [
        "netcdf",
        "metadata"
      ],
      "s:programmingLanguage": "python",
      "s:producer": {
        "class": "s:Organization",
        "s:name": "INESCTEC",
        "s:url": "https://inesctec.pt",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "PT"
        }
      },
      "s:sourceOrganization": [
        {
          "class": "s:Organization",
          "s:name": "INESCTEC",
          "s:url": "https://inesctec.pt",
          "s:address": {
            "class": "s:PostalAddress",
            "s:addressCountry": "PT"
          }
        }
      ],
      "s:author": [
        {
          "class": "s:Person",
          "s:name": "Miguel Correia",
          "s:email": "miguel.r.correia@inesctec.pt"
        }
      ],
      "s:codeRepository": "https://pipe-drive.inesctec.pt/application-packages/tools/netcdf-metadata/netcdf_metadata_medslik_pipeline_0_1_0.cwl",
      "s:dateCreated": "2025-06-08T22:08:27Z"
    },
    {
      "class": "CommandLineTool",
      "id": "2stac2_medslik_pipeline",
      "baseCommand": "python",
      "arguments": [
        "/opt/2stac2.py",
        "--file",
        {
          "valueFrom": "${\n  function findNetcdfFile(dir) {\n    if (dir.class === 'File' && dir.basename.endsWith('.nc')) return dir.path;\n    if (dir.class === 'Directory' && dir.listing) {\n      for (const f of dir.listing) {\n        const found = findNetcdfFile(f);\n        if (found) return found;\n      }\n    }\n    return null;\n  }\n  const ncPath = findNetcdfFile(inputs.medslik_result);\n  if (!ncPath) throw new Error('No NetCDF file found in directory');\n  return ncPath;\n}\n"
        },
        "--metadata",
        {
          "valueFrom": "$(runtime.outdir + '/multiple_metadata.json')"
        }
      ],
      "inputs": {
        "medslik_result": {
          "doc": "Medslik simulation result",
          "type": "Directory",
          "loadListing": "deep_listing"
        },
        "metadata": {
          "doc": "metadata file description",
          "type": "File",
          "loadContents": true
        }
      },
      "outputs": {
        "stac_result": {
          "label": "STAC result",
          "outputBinding": {
            "glob": "stac_result"
          },
          "type": "Directory",
          "doc": "STAC output"
        }
      },
      "requirements": {
        "EnvVarRequirement": {
          "envDef": {
            "PATH": "/opt/conda/envs/application/bin:/opt/conda/condabin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
          }
        },
        "ResourceRequirement": {
          "coresMin": 1,
          "coresMax": 1,
          "ramMin": 512,
          "ramMax": 1024
        },
        "InlineJavascriptRequirement": {},
        "DockerRequirement": {
          "dockerPull": "iliad-repository.inesctec.pt/2stac2:0.2.0"
        },
        "InplaceUpdateRequirement": {
          "inplaceUpdate": true
        },
        "InitialWorkDirRequirement": {
          "listing": "${\n  const content = JSON.parse(inputs.metadata.contents);\n  const metadata = [{...JSON.parse(inputs.metadata.contents), filename: 'spill_properties.nc'}];\n  return [{\"class\": \"File\", \"basename\": \"multiple_metadata.json\", \"contents\": JSON.stringify(metadata) }];\n}\n"
        }
      },
      "s:name": "2stac2_medslik_pipeline",
      "s:softwareVersion": "0.2.0",
      "s:description": "2stac2 tool to transform Medslik result into a STAC",
      "s:keywords": [
        "stac",
        "metadata"
      ],
      "s:programmingLanguage": "python",
      "s:sourceOrganization": {
        "class": "s:Organization",
        "s:name": "INESCTEC",
        "s:url": "https://inesctec.pt",
        "s:address": {
          "class": "s:PostalAddress",
          "s:addressCountry": "PT"
        }
      },
      "s:author": {
        "class": "s:Person",
        "s:name": "Miguel Correia",
        "s:email": "miguel.r.correia@inesctec.pt"
      },
      "s:codeRepository": "https://pipe-drive.inesctec.pt/application-packages/tools/2stac2/2stac2_medslik_pipeline_0_2_0.cwl",
      "s:dateCreated": "2025-06-08T23:17:18Z"
    }
  ],
  "s:isPartOf": {
    "@type": "s:ResearchProject",
    "s:identifier": "eh26-proj-apkg-osc",
    "s:name": "EH26 Application Package to OSC"
  },
  "s:downloadUrl": "https://raw.githubusercontent.com/GeoLabs/bblocks-cwl-osc/master/_sources/cwl-app-package/examples/medslik-157.json"
}
```

#### ttl
```ttl
@prefix cwl: <https://w3id.org/cwl/cwl#> .
@prefix ns1: <https://w3id.org/cwl/cwl#Dirent/> .
@prefix ns2: <https://w3id.org/cwl/cwl#CommandOutputBinding/> .
@prefix ns3: <https://w3id.org/cwl/cwl#ResourceRequirement/> .
@prefix ns4: <https://w3id.org/cwl/cwl#NetworkAccess/> .
@prefix ns5: <https://w3id.org/cwl/cwl#DockerRequirement/> .
@prefix ns6: <https://w3id.org/cwl/cwl#CommandLineBinding/> .
@prefix ns7: <https://w3id.org/cwl/cwl#InplaceUpdateRequirement/> .
@prefix ns8: <https://w3id.org/cwl/cwl#EnvVarRequirement/> .
@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .
@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
@prefix s: <https://schema.org/> .
@prefix sld: <https://w3id.org/cwl/salad#> .
@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .

<file:///github/workspace/2stac2_medslik_pipeline> a cwl:CommandLineTool ;
    s:author [ a s:Person ;
            s:email "miguel.r.correia@inesctec.pt" ;
            s:name "Miguel Correia" ] ;
    s:codeRepository <https://pipe-drive.inesctec.pt/application-packages/tools/2stac2/2stac2_medslik_pipeline_0_2_0.cwl> ;
    s:dateCreated "2025-06-08T23:17:18Z" ;
    s:description "2stac2 tool to transform Medslik result into a STAC" ;
    s:keywords "metadata",
        "stac" ;
    s:name "2stac2_medslik_pipeline" ;
    s:programmingLanguage "python" ;
    s:softwareVersion "0.2.0" ;
    s:sourceOrganization [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "PT" ] ;
            s:name "INESCTEC" ;
            s:url <https://inesctec.pt> ] ;
    cwl:arguments ( "/opt/2stac2.py" "--file" [ cwl:valueFrom """${
  function findNetcdfFile(dir) {
    if (dir.class === 'File' && dir.basename.endsWith('.nc')) return dir.path;
    if (dir.class === 'Directory' && dir.listing) {
      for (const f of dir.listing) {
        const found = findNetcdfFile(f);
        if (found) return found;
      }
    }
    return null;
  }
  const ncPath = findNetcdfFile(inputs.medslik_result);
  if (!ncPath) throw new Error('No NetCDF file found in directory');
  return ncPath;
}
""" ] "--metadata" [ cwl:valueFrom "$(runtime.outdir + '/multiple_metadata.json')" ] ) ;
    cwl:baseCommand ( "python" ) ;
    cwl:inputs <file:///github/workspace/medslik_result>,
        <file:///github/workspace/metadata> ;
    cwl:outputs <file:///github/workspace/stac_result> ;
    cwl:requirements [ a cwl:DockerRequirement ;
            ns5:dockerPull "iliad-repository.inesctec.pt/2stac2:0.2.0" ],
        [ a cwl:InplaceUpdateRequirement ;
            ns7:inplaceUpdate true ],
        [ a cwl:InitialWorkDirRequirement ;
            cwl:listing """${
  const content = JSON.parse(inputs.metadata.contents);
  const metadata = [{...JSON.parse(inputs.metadata.contents), filename: 'spill_properties.nc'}];
  return [{"class": "File", "basename": "multiple_metadata.json", "contents": JSON.stringify(metadata) }];
}
""" ],
        [ a cwl:ResourceRequirement ;
            ns3:coresMax 1 ;
            ns3:coresMin 1 ;
            ns3:ramMax 1024 ;
            ns3:ramMin 512 ],
        [ a cwl:InlineJavascriptRequirement ],
        [ a cwl:EnvVarRequirement ;
            ns8:envDef "/opt/conda/envs/application/bin:/opt/conda/condabin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" ] .

<file:///github/workspace/datasearch_tool> a cwl:CommandLineTool ;
    s:author [ a s:Person ;
            s:email "outmani@meeo.it" ;
            s:name "Sabrina Outmani" ],
        [ a s:Person ;
            s:email "fazzini@meeo.it" ;
            s:name "Noemi Fazzini" ] ;
    s:citation "" ;
    s:dateCreated "2024-12-01" ;
    s:description "ASF search for SAR images from Sentinel-1" ;
    s:keywords "ASF",
        "SAR",
        "Sentinel-1",
        "oil spill" ;
    s:license "https://opensource.org/licenses/MIT" ;
    s:name "Sentinel-1 Oil Spill Detection Data Search" ;
    s:producer [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ] ;
    s:programmingLanguage "python" ;
    s:softwareVersion "1.0.0" ;
    s:sourceOrganization [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "PT" ] ;
            s:name "INESCTEC" ;
            s:url <https://inesctec.pt> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "GR" ] ;
            s:name "FORTH" ;
            s:url <https://www.forth.gr/> ] ;
    s:spatialCoverage [ a s:GeoShape ;
            s:box "-90 -180 90 180" ] ;
    s:temporalCoverage "2014-01-01T00:00:00Z/" ;
    cwl:arguments ( [ ns6:prefix "--bbox" ;
                cwl:valueFrom "$(inputs.bbox)" ] "--use-case-directory" [ cwl:valueFrom "$(inputs.use_case_directory)" ] "--start-date" [ cwl:valueFrom "$(inputs.start_date)" ] [ ns6:prefix "--time-interval" ;
                cwl:valueFrom "$(inputs.time_interval)" ] [ cwl:valueFrom """${ return inputs.end_date ? '--end-date ' + inputs.end_date : '' }
""" ] [ cwl:valueFrom """${ return inputs.verbose ? '--verbose' : '' }
""" ] [ cwl:valueFrom """${ return inputs.debug ? '--debug' : '' }
""" ] "--asf-username" [ cwl:valueFrom "$(inputs.asf_username)" ] "--asf-password" [ cwl:valueFrom "$(inputs.asf_password)" ] ) ;
    cwl:baseCommand ( "/srv/miniconda3/envs/oilspill001/bin/python" "-m" "oilspill001.main" ) ;
    cwl:inputs <file:///github/workspace/asf_password>,
        <file:///github/workspace/asf_username>,
        <file:///github/workspace/bbox>,
        <file:///github/workspace/debug>,
        <file:///github/workspace/end_date>,
        <file:///github/workspace/start_date>,
        <file:///github/workspace/time_interval>,
        <file:///github/workspace/use_case_directory>,
        <file:///github/workspace/verbose> ;
    cwl:outputs <file:///github/workspace/results>,
        <file:///github/workspace/sentinel_list> ;
    cwl:requirements [ a cwl:ResourceRequirement ;
            ns3:coresMax 1 ;
            ns3:coresMin 1 ;
            ns3:ramMax 1024 ;
            ns3:ramMin 512 ],
        [ a cwl:InlineJavascriptRequirement ],
        [ a cwl:DockerRequirement ;
            ns5:dockerPull "iliad-repository.inesctec.pt/meeo-oilspill001:1.0.0" ],
        [ a cwl:NetworkAccess ;
            ns4:networkAccess true ] .

<file:///github/workspace/delete> rdfs:comment "Enable deletion of generated auxiliary files" ;
    s:description "Enable deletion of generated auxiliary files" ;
    sld:type <file:///github/workspace/int> .

<file:///github/workspace/medslik_tool> a cwl:CommandLineTool ;
    s:author [ a s:Person ;
            s:email "antonisparasyris@iacm.forth.gr" ;
            s:name "Antonios Parasyris" ] ;
    s:contributor [ a s:Person ;
            s:email "miguel.r.correia@inesctec.pt" ;
            s:name "Miguel Correia" ] ;
    s:dateCreated "2025-01-27T16:00:00Z" ;
    s:description "medslik" ;
    s:keywords "medslik",
        "oil spill" ;
    s:mantainer [ a s:Person ;
            s:email "vasmeth@iacm.forth.gr" ;
            s:name "Vassiliki Metheniti" ] ;
    s:name "medslik" ;
    s:producer [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ] ;
    s:programmingLanguage "python" ;
    s:softwareVersion "0.1.0" ;
    s:sourceOrganization [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "GR" ] ;
            s:name "FORTH" ;
            s:url <https://www.forth.gr/> ] ;
    cwl:arguments ( "--use_case_directory" [ cwl:valueFrom "$(inputs.use_case_directory.path)" ] "--cont_slick" "$(inputs.cont_slick)" "--sat" "$(inputs.sat)" "--use_high_res" "$(inputs.use_high_res)" "--min_lon" "$(inputs.min_lon)" "--max_lon" "$(inputs.max_lon)" "--min_lat" "$(inputs.min_lat)" "--max_lat" "$(inputs.max_lat)" "--lat_point" "$(inputs.lat_point)" "--lon_point" "$(inputs.lon_point)" "--date_spill" "$(inputs.date_spill)" "--spill_dur" "$(inputs.spill_dur)" "--spill_res" "$(inputs.spill_res)" "--spill_tons" "$(inputs.spill_tons)" "--username" "$(inputs.username)" "--password" "$(inputs.password)" "--ftp_server" "$(inputs.ftp_server)" "--ftp_user" "$(inputs.ftp_user)" "--ftp_password" "$(inputs.ftp_password)" "--remote_dir" "$(inputs.remote_dir)" "--cds_token" "$(inputs.cds_token)" ) ;
    cwl:baseCommand ( "/opt/miniconda3/envs/application/bin/python" "/opt/MEDSLIK/RUN_medslik.py" ) ;
    cwl:inputs <file:///github/workspace/cds_token>,
        <file:///github/workspace/cont_slick>,
        <file:///github/workspace/date_spill>,
        <file:///github/workspace/ftp_password>,
        <file:///github/workspace/ftp_server>,
        <file:///github/workspace/ftp_user>,
        <file:///github/workspace/lat_point>,
        <file:///github/workspace/lon_point>,
        <file:///github/workspace/max_lat>,
        <file:///github/workspace/max_lon>,
        <file:///github/workspace/min_lat>,
        <file:///github/workspace/min_lon>,
        <file:///github/workspace/password>,
        <file:///github/workspace/remote_dir>,
        <file:///github/workspace/results>,
        <file:///github/workspace/sat>,
        <file:///github/workspace/spill_dur>,
        <file:///github/workspace/spill_res>,
        <file:///github/workspace/spill_tons>,
        <file:///github/workspace/use_case_directory>,
        <file:///github/workspace/use_high_res>,
        <file:///github/workspace/username> ;
    cwl:outputs <file:///github/workspace/results> ;
    cwl:requirements [ a cwl:InlineJavascriptRequirement ],
        [ a cwl:DockerRequirement ;
            ns5:dockerPull "iliad-repository.inesctec.pt/forth-medslik-1.0" ],
        [ a cwl:EnvVarRequirement ;
            ns8:envDef "/opt/miniconda3/envs/application/bin:/opt/conda/bin:/opt/conda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" ],
        [ a cwl:NetworkAccess ;
            ns4:networkAccess true ],
        [ a cwl:ResourceRequirement ;
            ns3:coresMax 2 ;
            ns3:coresMin 1 ;
            ns3:ramMax 4096 ;
            ns3:ramMin 2048 ] .

<file:///github/workspace/netcdf_metadata_medslik> a cwl:CommandLineTool ;
    s:author [ a s:Person ;
            s:email "miguel.r.correia@inesctec.pt" ;
            s:name "Miguel Correia" ] ;
    s:codeRepository <https://pipe-drive.inesctec.pt/application-packages/tools/netcdf-metadata/netcdf_metadata_medslik_pipeline_0_1_0.cwl> ;
    s:dateCreated "2025-06-08T22:08:27Z" ;
    s:description "Extract metadata from NetCDF file" ;
    s:keywords "metadata",
        "netcdf" ;
    s:name "netcdf_metadata" ;
    s:producer [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "PT" ] ;
            s:name "INESCTEC" ;
            s:url <https://inesctec.pt> ] ;
    s:programmingLanguage "python" ;
    s:softwareVersion "0.1.0" ;
    s:sourceOrganization [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "PT" ] ;
            s:name "INESCTEC" ;
            s:url <https://inesctec.pt> ] ;
    cwl:arguments ( "/opt/parse.py" "--netcdf_file" [ cwl:valueFrom """${
  // Find the first .nc file in the input directory (recursively if needed)
  function findNetcdfFile(dir) {
    console.log("Searching for NetCDF file in:", dir);
    if (dir.class === 'File' && dir.basename.endsWith('.nc')) return dir.path;
    if (dir.class === 'Directory' && dir.listing) {
      for (const f of dir.listing) {
        const found = findNetcdfFile(f);
        if (found) return found;
      }
    }
    return null;
  }
  const ncPath = findNetcdfFile(inputs.medslik_result);
  if (!ncPath) throw new Error('No NetCDF file found in directory');
  return ncPath;
}
""" ] "--extra_props" [ cwl:valueFrom "$(runtime.outdir + '/extra_props.json')" ] ) ;
    cwl:baseCommand ( "python" ) ;
    cwl:inputs <file:///github/workspace/medslik_result> ;
    cwl:outputs <file:///github/workspace/metadata> ;
    cwl:requirements [ a cwl:ResourceRequirement ;
            ns3:coresMax 1 ;
            ns3:coresMin 1 ;
            ns3:ramMax 1024 ;
            ns3:ramMin 512 ],
        [ a cwl:InitialWorkDirRequirement ;
            cwl:listing """${
  return [{
    "class": "File",
    "basename": "extra_props.json",
    "contents": JSON.stringify({
      "description": "Medslik simulation NetCDF file",
      "keywords": ["metadata", "medslik", "netcdf"],
    })}];
}
""" ],
        [ a cwl:MultipleInputFeatureRequirement ],
        [ a cwl:DockerRequirement ;
            ns5:dockerPull "iliad-repository.inesctec.pt/netcdf-metadata:0.1.0" ],
        [ a cwl:InlineJavascriptRequirement ] .

<file:///github/workspace/object_detection_tool> a cwl:CommandLineTool ;
    s:author [ a s:Person ;
            s:email "outmani@meeo.it" ;
            s:name "Sabrina Outmani" ],
        [ a s:Person ;
            s:email "fazzini@meeo.it" ;
            s:name "Noemi Fazzini" ] ;
    s:citation "" ;
    s:dateCreated "2024-12-01" ;
    s:description "Deep learning model designed for detecting oil spill signals globally from pre-processedSAR images from Sentinel-1." ;
    s:keywords "SAR",
        "Sentinel-1",
        "deep learning",
        "object detection",
        "oil spill" ;
    s:license "https://opensource.org/licenses/MIT" ;
    s:name "Sentinel-1 Oil Spill Object Detection Pipeline" ;
    s:producer [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ] ;
    s:programmingLanguage "python" ;
    s:softwareVersion "1.0.0" ;
    s:sourceOrganization [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "GR" ] ;
            s:name "FORTH" ;
            s:url <https://www.forth.gr/> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "PT" ] ;
            s:name "INESCTEC" ;
            s:url <https://inesctec.pt> ] ;
    s:spatialCoverage [ a s:GeoShape ;
            s:box "-90 -180 90 180" ] ;
    s:temporalCoverage "2014-01-01T00:00:00Z/" ;
    cwl:arguments ( "--use-case-directory" [ cwl:valueFrom "$(inputs.use_case_directory.path)" ] "--db-list" [ cwl:valueFrom "$(inputs.db_list.path)" ] [ ns6:shellQuote false ;
                cwl:valueFrom """${ return inputs.range ? '--range' : ''; }
""" ] [ ns6:shellQuote false ;
                cwl:valueFrom """${ return inputs.verbose ? '--verbose' : ''; }
""" ] [ ns6:shellQuote false ;
                cwl:valueFrom """${ return inputs.debug ? '--debug' : ''; }
""" ] ) ;
    cwl:baseCommand ( "/srv/miniconda3/envs/oilspill003/bin/python" "-m" "oilspill003.main" ) ;
    cwl:inputs <file:///github/workspace/db_list>,
        <file:///github/workspace/debug>,
        <file:///github/workspace/range>,
        <file:///github/workspace/use_case_directory>,
        <file:///github/workspace/verbose> ;
    cwl:outputs <file:///github/workspace/csv_output_path>,
        <file:///github/workspace/png_output_path>,
        <file:///github/workspace/results> ;
    cwl:requirements [ a cwl:DockerRequirement ;
            ns5:dockerPull "iliad-repository.inesctec.pt/meeo-oilspill003:2.0.0" ],
        [ a cwl:InlineJavascriptRequirement ],
        [ a cwl:InitialWorkDirRequirement ;
            cwl:listing [ ns1:writable true ] ],
        [ a cwl:NetworkAccess ;
            ns4:networkAccess true ],
        [ a cwl:ResourceRequirement ;
            ns3:coresMax 4 ;
            ns3:coresMin 1 ;
            ns3:ramMax 8192 ;
            ns3:ramMin 4096 ] .

<file:///github/workspace/oilspill_pipeline_medslik_157> a cwl:Workflow ;
    rdfs:label "Oil Spill Detection and Analysis Pipeline 1-2-3-5" ;
    rdfs:comment "Oil Spill Detection and Analysis Pipeline 1-2-3-5, Medslik forecasting" ;
    cwl:inputs <file:///github/workspace/asf_password>,
        <file:///github/workspace/asf_username>,
        <file:///github/workspace/bbox>,
        <file:///github/workspace/cds_token>,
        <file:///github/workspace/cont_slick>,
        <file:///github/workspace/date_spill>,
        <file:///github/workspace/debug>,
        <file:///github/workspace/end_date>,
        <file:///github/workspace/ftp_password>,
        <file:///github/workspace/ftp_server>,
        <file:///github/workspace/ftp_user>,
        <file:///github/workspace/lat_point>,
        <file:///github/workspace/lon_point>,
        <file:///github/workspace/max_lat>,
        <file:///github/workspace/max_lon>,
        <file:///github/workspace/min_lat>,
        <file:///github/workspace/min_lon>,
        <file:///github/workspace/password>,
        <file:///github/workspace/remote_dir>,
        <file:///github/workspace/sat>,
        <file:///github/workspace/spill_dur>,
        <file:///github/workspace/spill_res>,
        <file:///github/workspace/spill_tons>,
        <file:///github/workspace/start_date>,
        <file:///github/workspace/time_interval>,
        <file:///github/workspace/use_case_directory>,
        <file:///github/workspace/use_high_res>,
        <file:///github/workspace/username>,
        <file:///github/workspace/verbose> ;
    cwl:outputs <file:///github/workspace/pipeline_output> .

<file:///github/workspace/pipeline_output> rdfs:label "Pipeline output" ;
    rdfs:comment "STAC catalog and related outputs generated by the pipeline." ;
    sld:type cwl:Directory .

<file:///github/workspace/preprocessing_tool> a cwl:CommandLineTool ;
    s:author [ a s:Person ;
            s:email "fazzini@meeo.it" ;
            s:name "Noemi Fazzini" ],
        [ a s:Person ;
            s:email "outmani@meeo.it" ;
            s:name "Sabrina Outmani" ] ;
    s:citation "" ;
    s:dateCreated "2024-12-01" ;
    s:description "Pre-processing of SAR images from Sentinel-1" ;
    s:keywords "SAR",
        "Sentinel-1",
        "oil spill",
        "snappy" ;
    s:license "https://opensource.org/licenses/MIT" ;
    s:name "Sentinel-1 Oil Spill Detection Pipeline Preprocessing Tool" ;
    s:producer [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ] ;
    s:programmingLanguage "python" ;
    s:softwareVersion "1.0.0" ;
    s:sourceOrganization [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "PT" ] ;
            s:name "INESCTEC" ;
            s:url <https://inesctec.pt> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "GR" ] ;
            s:name "FORTH" ;
            s:url <https://www.forth.gr/> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ] ;
    s:spatialCoverage [ a s:GeoShape ;
            s:box "-90 -180 90 180" ] ;
    s:temporalCoverage "2014-01-01T00:00:00Z/" ;
    cwl:arguments ( "--use-case-directory" [ cwl:valueFrom "$(inputs.use_case_directory.path)" ] "--sentinel-list" [ cwl:valueFrom "$(inputs.sentinel_list.path)" ] [ ns6:shellQuote false ;
                cwl:valueFrom """${ return inputs.verbose ? '--verbose' : ''; }
""" ] [ ns6:shellQuote false ;
                cwl:valueFrom """${ return inputs.debug ? '--debug' : ''; }
""" ] ) ;
    cwl:baseCommand ( "/srv/miniconda3/envs/oilspill002/bin/python" "-m" "oilspill002.main" ) ;
    cwl:inputs <file:///github/workspace/debug>,
        <file:///github/workspace/sentinel_list>,
        <file:///github/workspace/use_case_directory>,
        <file:///github/workspace/verbose> ;
    cwl:outputs <file:///github/workspace/db_list>,
        <file:///github/workspace/results> ;
    cwl:requirements [ a cwl:InitialWorkDirRequirement ;
            cwl:listing [ ns1:writable true ] ],
        [ a cwl:DockerRequirement ;
            ns5:dockerPull "iliad-repository.inesctec.pt/meeo-oilspill002:1.0.0" ],
        [ a cwl:InlineJavascriptRequirement ],
        [ a cwl:ResourceRequirement ;
            ns3:coresMax 2 ;
            ns3:coresMin 1 ;
            ns3:ramMax 4096 ;
            ns3:ramMin 2048 ],
        [ a cwl:NetworkAccess ;
            ns4:networkAccess true ] .

<file:///github/workspace/range> rdfs:comment "optional range 0-100 for image contrast enhancement" ;
    s:description "optional range 0-100 for image contrast enhancement" ;
    s:name "Range" ;
    sld:type <file:///github/workspace/string> .

<file:///github/workspace/segmentation_tool> a cwl:CommandLineTool ;
    s:author [ a s:Person ;
            s:email "fazzini@meeo.it" ;
            s:name "Noemi Fazzini" ],
        [ a s:Person ;
            s:email "outmani@meeo.it" ;
            s:name "Sabrina Outmani" ] ;
    s:citation "" ;
    s:dateCreated "2024-12-01" ;
    s:description "Deep learning model for detection and segmentation oil spills in Sentinel-1 SAR images." ;
    s:keywords "SAR",
        "Sentinel-1",
        "deep learning",
        "oil spill",
        "segmentation" ;
    s:license "https://opensource.org/licenses/MIT" ;
    s:name "Sentinel-1 Oil Spill Detection and Segmentation Pipeline" ;
    s:producer [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ] ;
    s:programmingLanguage "python" ;
    s:softwareVersion "1.0.0" ;
    s:sourceOrganization [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "GR" ] ;
            s:name "FORTH" ;
            s:url <https://www.forth.gr/> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "PT" ] ;
            s:name "INESCTEC" ;
            s:url <https://inesctec.pt> ] ;
    s:spatialCoverage [ a s:GeoShape ;
            s:box "-90 -180 90 180" ] ;
    s:temporalCoverage "2014-01-01T00:00:00Z/" ;
    cwl:arguments ( "--use-case-directory" [ cwl:valueFrom "$(inputs.use_case_directory.path)" ] "--sentinel-list" [ cwl:valueFrom "$(inputs.sentinel_list.path)" ] "--png-output-path" [ cwl:valueFrom "$(inputs.png_output_path.path)" ] "--csv-output-path" [ cwl:valueFrom "$(inputs.csv_output_path.path)" ] [ ns6:shellQuote false ;
                cwl:valueFrom """${ return inputs.delete ? '--delete' : ''; }
""" ] [ ns6:shellQuote false ;
                cwl:valueFrom """${ return inputs.verbose ? '--verbose' : ''; }
""" ] [ ns6:shellQuote false ;
                cwl:valueFrom """${ return inputs.debug ? '--debug' : ''; }
""" ] ) ;
    cwl:baseCommand ( "/srv/miniconda3/envs/oilspill005/bin/python" "-m" "oilspill005.main" ) ;
    cwl:inputs <file:///github/workspace/csv_output_path>,
        <file:///github/workspace/debug>,
        <file:///github/workspace/delete>,
        <file:///github/workspace/png_output_path>,
        <file:///github/workspace/sentinel_list>,
        <file:///github/workspace/use_case_directory>,
        <file:///github/workspace/verbose> ;
    cwl:outputs <file:///github/workspace/results> ;
    cwl:requirements [ a cwl:DockerRequirement ;
            ns5:dockerPull "iliad-repository.inesctec.pt/meeo-oilspill005:2.0.0" ],
        [ a cwl:ResourceRequirement ;
            ns3:coresMax 4 ;
            ns3:coresMin 1 ;
            ns3:ramMax 8192 ;
            ns3:ramMin 2048 ],
        [ a cwl:InitialWorkDirRequirement ;
            cwl:listing [ ns1:writable true ] ],
        [ a cwl:InlineJavascriptRequirement ],
        [ a cwl:NetworkAccess ;
            ns4:networkAccess true ] .

<file:///github/workspace/stac_result> rdfs:label "STAC result" ;
    rdfs:comment "STAC output" ;
    cwl:outputBinding [ ns2:glob "stac_result" ] ;
    sld:type cwl:Directory .

<file:///github/workspace/asf_password> rdfs:label "ASF Password" ;
    rdfs:comment "Password for ASF",
        "Password for accessing ASF service" ;
    s:description "Password for the ASF platform authentication." ;
    s:name "ASF Password" ;
    sld:type xsd:string .

<file:///github/workspace/asf_username> rdfs:label "ASF Username" ;
    rdfs:comment "Username for ASF",
        "Username for accessing ASF service" ;
    s:description "Username for the ASF platform authentication." ;
    s:name "ASF Username" ;
    sld:type xsd:string .

<file:///github/workspace/bbox> rdfs:label "Bounding box" ;
    rdfs:comment "Bounding box for image search" ;
    s:description "Optional bounding box to restrict the image search." ;
    s:name "Bounding Box" ;
    sld:type <file:///github/workspace/string> .

<file:///github/workspace/cds_token> rdfs:label "CDS Token" ;
    rdfs:comment "Token for accessing the CDS service" ;
    sld:type <file:///github/workspace/string> .

<file:///github/workspace/cont_slick> rdfs:label "Continuous slick" ;
    rdfs:comment "Continuous slick option" ;
    sld:default "NO" ;
    sld:type xsd:string .

<file:///github/workspace/csv_output_path> rdfs:comment ".txt file containing csv data paths (output from application package 3) - csv_paths.txt" ;
    s:description "Text file containing sentinel data paths (output from application package 3) - csv_paths.txt" ;
    s:name "Csv list file" ;
    cwl:outputBinding [ ns2:glob "$(inputs.use_case_directory.path)/intermediate_dir/csv_paths.txt" ] ;
    sld:type cwl:File .

<file:///github/workspace/date_spill> rdfs:label "Date of spill" ;
    rdfs:comment "Date and time when the spill occurred." ;
    sld:default "2024-11-07T06:22:00Z" ;
    sld:type <file:///github/workspace/string> .

<file:///github/workspace/db_list> rdfs:comment ".txt file containing paths of preprocessed sentinel-1 images (output from application package 2) - db_paths.txt" ;
    s:description ".txt file containing paths of preprocessed sentinel-1 images (output from application package 2) - db_paths.txt" ;
    s:name "Db list file" ;
    cwl:outputBinding [ ns2:glob "$(inputs.use_case_directory.path)/intermediate_dir/db_paths.txt" ] ;
    sld:type cwl:File .

<file:///github/workspace/end_date> rdfs:label "End date" ;
    rdfs:comment "End date for data search" ;
    s:description "The end date for data search (optional)." ;
    s:name "End Date" ;
    sld:type <file:///github/workspace/string> .

<file:///github/workspace/ftp_password> rdfs:label "FTP Password" ;
    rdfs:comment "FTP password for uploading results" ;
    sld:type xsd:string .

<file:///github/workspace/ftp_server> rdfs:label "FTP Server" ;
    rdfs:comment "FTP server for uploading results" ;
    sld:type xsd:string .

<file:///github/workspace/ftp_user> rdfs:label "FTP User" ;
    rdfs:comment "FTP user for uploading results" ;
    sld:type xsd:string .

<file:///github/workspace/lat_point> rdfs:label "Latitude point" ;
    rdfs:comment "Latitude of the spill location." ;
    sld:default 3.5496e+01 ;
    sld:type <file:///github/workspace/float> .

<file:///github/workspace/lon_point> rdfs:label "Longitude point" ;
    rdfs:comment "Longitude of the spill location." ;
    sld:default -1.57433e+01 ;
    sld:type <file:///github/workspace/float> .

<file:///github/workspace/max_lat> rdfs:label "Maximum latitude" ;
    rdfs:comment "Maximum latitude of the geographic area to process." ;
    sld:default 3.599064e+01 ;
    sld:type <file:///github/workspace/float> .

<file:///github/workspace/max_lon> rdfs:label "Maximum longitude" ;
    rdfs:comment "Maximum longitude of the geographic area to process." ;
    sld:default 2.499034e+01 ;
    sld:type <file:///github/workspace/float> .

<file:///github/workspace/medslik_result> rdfs:comment "Medslik simulation result" ;
    sld:type cwl:Directory .

<file:///github/workspace/metadata> rdfs:comment "metadata file description" ;
    cwl:outputBinding [ ns2:glob "./metadata.json" ] ;
    sld:type cwl:File .

<file:///github/workspace/min_lat> rdfs:label "Minimum latitude" ;
    rdfs:comment "Minimum latitude of the geographic area to process." ;
    sld:default 3.509663e+01 ;
    sld:type <file:///github/workspace/float> .

<file:///github/workspace/min_lon> rdfs:label "Minimum longitude" ;
    rdfs:comment "Minimum longitude of the geographic area to process." ;
    sld:default 2.406912e+01 ;
    sld:type <file:///github/workspace/float> .

<file:///github/workspace/password> rdfs:label "Password" ;
    rdfs:comment "Password for accessing the service" ;
    sld:type xsd:string .

<file:///github/workspace/png_output_path> rdfs:comment ".txt file containing png data paths (output from application package 3) - png_paths.txt" ;
    s:description "Text file containing sentinel data paths (output from application package 3) - png_paths.txt" ;
    s:name "Png list file" ;
    cwl:outputBinding [ ns2:glob "$(inputs.use_case_directory.path)/intermediate_dir/png_paths.txt" ] ;
    sld:type cwl:File .

<file:///github/workspace/remote_dir> rdfs:label "Remote Directory" ;
    rdfs:comment "Remote directory for FTP upload" ;
    sld:type xsd:string .

<file:///github/workspace/sat> rdfs:label "Satellite" ;
    rdfs:comment "Satellite option" ;
    sld:default "NO" ;
    sld:type xsd:string .

<file:///github/workspace/spill_dur> rdfs:label "Spill duration" ;
    rdfs:comment "Duration of the spill" ;
    sld:type xsd:string .

<file:///github/workspace/spill_res> rdfs:label "Spill resolution" ;
    rdfs:comment "Resolution of the spill" ;
    sld:type xsd:string .

<file:///github/workspace/spill_tons> rdfs:label "Spill tons" ;
    rdfs:comment "Amount of spill in tons" ;
    sld:default 1.4e+00 ;
    sld:type xsd:float .

<file:///github/workspace/start_date> rdfs:label "Start date" ;
    rdfs:comment "Start date for data search" ;
    s:description "The start date to search for data." ;
    s:name "Start Date" ;
    sld:type <file:///github/workspace/string> .

<file:///github/workspace/time_interval> rdfs:label "Time interval" ;
    rdfs:comment "Time interval (n of days) for data search" ;
    s:description "Number of days for the data search interval." ;
    s:name "Time Interval" ;
    sld:type <file:///github/workspace/int> .

<file:///github/workspace/use_high_res> rdfs:label "Use high resolution" ;
    rdfs:comment "Use high resolution option" ;
    sld:default "NO" ;
    sld:type xsd:string .

<file:///github/workspace/username> rdfs:label "Username" ;
    rdfs:comment "Username for accessing the service" ;
    sld:type xsd:string .

<file:///github/workspace/sentinel_list> rdfs:comment ".txt file containing sentinel data paths (output from application package 1) - sentinel_paths.txt" ;
    s:description "Text file containing sentinel data paths (output from application package 1) - sentinel_paths.txt" ;
    s:name "Sentinel list file" ;
    cwl:outputBinding [ ns2:glob "$(inputs.use_case_directory)/raw_sentinel/sentinel_paths.txt" ] ;
    sld:type cwl:File .

<file:///github/workspace/debug> rdfs:label "Debug" ;
    rdfs:comment "Enable debug mode" ;
    s:description "Flag to enable debug mode for additional logging." ;
    s:name "Debug Mode" ;
    sld:type <file:///github/workspace/boolean> .

<file:///github/workspace/verbose> rdfs:label "Verbose" ;
    rdfs:comment "Enable verbose logging" ;
    s:description "Flag to enable verbose logging." ;
    s:name "Verbose Logging" ;
    sld:type <file:///github/workspace/boolean> .

<file:///github/workspace/results> rdfs:comment "NetCDF output file with the Medslik simulation results" ;
    cwl:inputBinding [ ns6:position 1 ] ;
    cwl:outputBinding [ ns2:glob "$(inputs.use_case_directory.path)" ],
        [ ns2:glob "$(inputs.use_case_directory)" ],
        [ ns2:glob "$(runtime.outdir)/OUT/" ],
        [ ns2:glob "$(inputs.use_case_directory.path)" ],
        [ ns2:glob "$(inputs.use_case_directory.path)" ] ;
    sld:type cwl:Directory .

<file:///github/workspace/use_case_directory> rdfs:label "Use case directory" ;
    rdfs:comment "Directory where to find input files and store outputs",
        "Path to directory as a string where to find input files and where to store outputs" ;
    s:description "Directory to store input and output files." ;
    s:name "Use Case Directory" ;
    sld:type xsd:string,
        cwl:Directory .

[] a s:SoftwareApplication ;
    s:author [ a s:Role ;
            s:additionalType <https://credit.niso.org/contributor-roles/project-administration/> ;
            s:author [ a s:Person ;
                    s:affiliation [ a s:Organization ;
                            s:identifier "https://ror.org/04s5n7912" ;
                            s:name "MEEO SRL" ] ;
                    s:email "outmani@meeo.it" ;
                    s:familyName "Outmani" ;
                    s:givenName "Sabrina" ] ;
            s:roleName "Project administration" ],
        [ a s:Role ;
            s:additionalType <https://credit.niso.org/contributor-roles/project-administration/> ;
            s:author [ a s:Person ;
                    s:affiliation [ a s:Organization ;
                            s:identifier "https://ror.org/04s5n7912" ;
                            s:name "MEEO SRL" ] ;
                    s:email "fazzini@meeo.it" ;
                    s:familyName "Fazzini" ;
                    s:givenName "Noemi" ] ;
            s:roleName "Project administration" ] ;
    s:citation "" ;
    s:dateCreated "2024-12-01" ;
    s:description "Sentinel-1 Oil Spill Object Detection Pipeline using Deep Learning tecniques" ;
    s:downloadUrl <https://raw.githubusercontent.com/GeoLabs/bblocks-cwl-osc/master/_sources/cwl-app-package/examples/medslik-157.json> ;
    s:hasPart <file:///github/workspace/2stac2_medslik_pipeline>,
        <file:///github/workspace/datasearch_tool>,
        <file:///github/workspace/medslik_tool>,
        <file:///github/workspace/netcdf_metadata_medslik>,
        <file:///github/workspace/object_detection_tool>,
        <file:///github/workspace/oilspill_pipeline_medslik_157>,
        <file:///github/workspace/preprocessing_tool>,
        <file:///github/workspace/segmentation_tool> ;
    s:isPartOf [ a s:ResearchProject ;
            s:identifier "eh26-proj-apkg-osc" ;
            s:name "EH26 Application Package to OSC" ] ;
    s:keywords "SAR",
        "Sentinel-1",
        "deep learning",
        "object detection",
        "oil spill" ;
    s:license [ a s:CreativeWork ;
            s:identifier "MIT" ;
            s:name "MIT License" ;
            s:url <https://spdx.org/licenses/MIT.html> ] ;
    s:name "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5" ;
    s:producer [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ] ;
    s:programmingLanguage "python" ;
    s:publisher [ a s:Organization ;
            s:name "INESCTEC" ] ;
    s:softwareHelp [ a s:CreativeWork ;
            s:name "Help" ;
            s:url <https://inesctec.pt> ] ;
    s:softwareVersion "1.0.0" ;
    s:sourceOrganization [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "IT" ] ;
            s:name "MEEO SRL" ;
            s:url <https://meeo.it/> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "PT" ] ;
            s:name "INESCTEC" ;
            s:url <https://inesctec.pt> ],
        [ a s:Organization ;
            s:address [ a s:PostalAddress ;
                    s:addressCountry "GR" ] ;
            s:name "FORTH" ;
            s:url <https://www.forth.gr/> ] ;
    s:spatialCoverage [ a s:GeoShape ;
            s:box "-90 -180 90 180" ] ;
    s:temporalCoverage "2014-01-01T00:00:00Z/" ;
    cwl:cwlVersion "v1.2" .


```

## Schema

```yaml
$schema: https://json-schema.org/draft/2020-12/schema
title: CWL Application Package with Schema.org software metadata
description: 'An OGC EO Application Package (CWL `$graph` document holding at least
  one `Workflow`)

  carrying the root-level Schema.org `SoftwareApplication` annotations read by Terradue

  transpiler-mate / osc-client to build Open Science Catalogue workflow records.


  The schema assumes the conventional `s:` prefix bound to `https://schema.org/` in
  `$namespaces`

  (JSON Schema cannot follow arbitrary JSON-LD prefixes; the jq transform can).

  Each `$graph` item reuses `ogc.cwl.v1_2_1.CWLGraphItem`. `ogc.cwl.v1_2_1.CWL` itself
  is NOT reused

  because its `CWLGraph` branch restricts `$graph` to a single item (`maxItems: 1`),
  which rejects

  the usual Workflow + CommandLineTool Application Package layout.

  '
type: object
required:
- cwlVersion
- $namespaces
- $graph
- '@type'
- s:name
- s:description
- s:dateCreated
- s:license
- s:softwareVersion
- s:author
properties:
  cwlVersion:
    type: string
    pattern: ^v1\.[0-2](\.[0-9]+)?$
    x-jsonld-id: https://w3id.org/cwl/cwl#cwlVersion
  $namespaces:
    type: object
    required:
    - s
    properties:
      s:
        type: string
        pattern: ^https?://schema\.org/?$
        x-jsonld-id: https://schema.org/
    additionalProperties:
      type: string
  $graph:
    type: array
    minItems: 1
    items:
      $ref: https://ogcincubator.github.io/bblocks-cwl/build/annotated/cwl/v1_2_1/CWLGraphItem/schema.yaml
    contains:
      type: object
      required:
      - class
      - id
      properties:
        class:
          const: Workflow
          x-jsonld-id: '@type'
    x-jsonld-id: https://schema.org/hasPart
    x-jsonld-container: '@set'
  '@type':
    const: s:SoftwareApplication
  s:name:
    type: string
    minLength: 1
    x-jsonld-id: https://schema.org/name
  s:description:
    type: string
    minLength: 1
    x-jsonld-id: https://schema.org/description
  s:dateCreated:
    type: string
    pattern: ^[0-9]{4}-[0-9]{2}-[0-9]{2}(T[0-9:.]+(Z|[+-][0-9]{2}:[0-9]{2}))?$
    x-jsonld-id: https://schema.org/dateCreated
  s:dateModified:
    type: string
    x-jsonld-id: https://schema.org/dateModified
  s:softwareVersion:
    type: string
    minLength: 1
    x-jsonld-id: https://schema.org/softwareVersion
  s:keywords:
    oneOf:
    - $ref: '#/$defs/Keyword'
    - type: array
      items:
        $ref: '#/$defs/Keyword'
    x-jsonld-id: https://schema.org/keywords
  s:license:
    oneOf:
    - $ref: '#/$defs/License'
    - type: array
      minItems: 1
      items:
        $ref: '#/$defs/License'
    x-jsonld-id: https://schema.org/license
  s:author:
    oneOf:
    - $ref: '#/$defs/Agent'
    - type: array
      minItems: 1
      items:
        $ref: '#/$defs/Agent'
    x-jsonld-id: https://schema.org/author
  s:contributor:
    oneOf:
    - $ref: '#/$defs/Agent'
    - type: array
      items:
        $ref: '#/$defs/Agent'
    x-jsonld-id: https://schema.org/contributor
  s:softwareHelp:
    oneOf:
    - $ref: '#/$defs/CreativeWork'
    - type: array
      items:
        $ref: '#/$defs/CreativeWork'
    x-jsonld-id: https://schema.org/softwareHelp
  s:publisher:
    $ref: '#/$defs/Organization'
    x-jsonld-id: https://schema.org/publisher
  s:codeRepository:
    type: string
    format: uri
    x-jsonld-type: '@id'
    x-jsonld-id: https://schema.org/codeRepository
  s:downloadUrl:
    description: URL of the CWL document itself; used as the `application` link of
      the OSC record.
    type: string
    format: uri
    x-jsonld-type: '@id'
    x-jsonld-id: https://schema.org/downloadUrl
  s:isPartOf:
    description: 'OSC project the workflow belongs to (`s:identifier` = OSC project
      id, `s:name` = project title).

      GeoLabs convention replacing osc-client''s `--project-id/--project-name` options.

      '
    type: object
    required:
    - s:identifier
    properties:
      '@type':
        enum:
        - s:ResearchProject
        - s:Project
      s:identifier:
        type: string
        minLength: 1
        x-jsonld-id: https://schema.org/identifier
      s:name:
        type: string
        x-jsonld-id: https://schema.org/name
    x-jsonld-id: https://schema.org/isPartOf
$defs:
  Keyword:
    oneOf:
    - type: string
      minLength: 1
    - $ref: '#/$defs/DefinedTerm'
  DefinedTerm:
    type: object
    required:
    - '@type'
    properties:
      '@type':
        const: s:DefinedTerm
      s:name:
        type: string
        x-jsonld-id: https://schema.org/name
      s:description:
        type: string
        x-jsonld-id: https://schema.org/description
      s:termCode:
        type: string
        x-jsonld-id: https://schema.org/termCode
      s:inDefinedTermSet:
        type: string
        format: uri
        x-jsonld-type: '@id'
        x-jsonld-id: https://schema.org/inDefinedTermSet
  CreativeWork:
    type: object
    properties:
      '@type':
        const: s:CreativeWork
      s:name:
        type: string
        x-jsonld-id: https://schema.org/name
      s:url:
        type: string
        format: uri
        x-jsonld-type: '@id'
        x-jsonld-id: https://schema.org/url
      s:identifier:
        type: string
        x-jsonld-id: https://schema.org/identifier
  License:
    oneOf:
    - type: string
      format: uri
    - allOf:
      - $ref: '#/$defs/CreativeWork'
      - anyOf:
        - required:
          - s:identifier
        - required:
          - s:url
  Organization:
    type: object
    required:
    - s:name
    properties:
      '@type':
        const: s:Organization
      s:name:
        type: string
        x-jsonld-id: https://schema.org/name
      s:email:
        type: string
        x-jsonld-id: https://schema.org/email
      s:identifier:
        type: string
        x-jsonld-id: https://schema.org/identifier
  Person:
    type: object
    required:
    - '@type'
    properties:
      '@type':
        const: s:Person
      s:givenName:
        type: string
        x-jsonld-id: https://schema.org/givenName
      s:familyName:
        type: string
        x-jsonld-id: https://schema.org/familyName
      s:name:
        type: string
        x-jsonld-id: https://schema.org/name
      s:email:
        type: string
        x-jsonld-id: https://schema.org/email
      s:identifier:
        type: string
        x-jsonld-id: https://schema.org/identifier
      s:affiliation:
        oneOf:
        - $ref: '#/$defs/Organization'
        - type: array
          items:
            $ref: '#/$defs/Organization'
        x-jsonld-id: https://schema.org/affiliation
    anyOf:
    - required:
      - s:familyName
    - required:
      - s:name
  Role:
    description: schema.org Role wrapping the Person under the same property name
      (s:author / s:contributor).
    type: object
    required:
    - '@type'
    properties:
      '@type':
        const: s:Role
      s:roleName:
        type: string
        x-jsonld-id: https://schema.org/roleName
      s:startDate:
        type: string
        x-jsonld-id: https://schema.org/startDate
      s:additionalType:
        type: string
        format: uri
        x-jsonld-type: '@id'
        x-jsonld-id: https://schema.org/additionalType
      s:author:
        $ref: '#/$defs/Person'
        x-jsonld-id: https://schema.org/author
      s:contributor:
        $ref: '#/$defs/Person'
        x-jsonld-id: https://schema.org/contributor
  Agent:
    oneOf:
    - $ref: '#/$defs/Person'
    - $ref: '#/$defs/Role'
x-jsonld-extra-terms:
  id: '@id'
  Workflow: https://w3id.org/cwl/cwl#Workflow
  CommandLineTool: https://w3id.org/cwl/cwl#CommandLineTool
  ExpressionTool: https://w3id.org/cwl/cwl#ExpressionTool
  label: http://www.w3.org/2000/01/rdf-schema#label
  doc: http://www.w3.org/2000/01/rdf-schema#comment
  s:additionalType:
    x-jsonld-type: '@id'
  s:inDefinedTermSet:
    x-jsonld-type: '@id'
x-jsonld-prefixes:
  s: https://schema.org/
  cwl: https://w3id.org/cwl/cwl#
  rdfs: http://www.w3.org/2000/01/rdf-schema#
x-bblocks-metadata:
  itemIdentifier: geolabs.earthcode.cwl-app-package
  register: https://geolabs.github.io/bblocks-cwl-osc/build/register.json
  version: '0.1'
  dateOfLastChange: '2026-12-03'

```

Links to the schema:

* YAML version: [schema.yaml](https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/cwl-app-package/schema.json)
* JSON version: [schema.json](https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/cwl-app-package/schema.yaml)


# JSON-LD Context

```jsonld
{
  "@context": {
    "id": "@id",
    "Workflow": "cwl:Workflow",
    "CommandLineTool": "cwl:CommandLineTool",
    "ExpressionTool": "cwl:ExpressionTool",
    "label": "rdfs:label",
    "doc": "rdfs:comment",
    "s:additionalType": {
      "@type": "@id"
    },
    "s:inDefinedTermSet": {
      "@type": "@id"
    },
    "cwlVersion": "cwl:cwlVersion",
    "s": "https://schema.org/",
    "$graph": {
      "@context": {
        "arguments": {
          "@context": {
            "itemSeparator": "cwl:CommandLineBinding/itemSeparator",
            "position": "cwl:CommandLineBinding/position",
            "prefix": "cwl:CommandLineBinding/prefix",
            "shellQuote": "cwl:CommandLineBinding/shellQuote",
            "valueFrom": "cwl:valueFrom"
          },
          "@id": "cwl:arguments",
          "@container": "@list"
        },
        "baseCommand": {
          "@id": "cwl:baseCommand",
          "@container": "@list"
        },
        "hints": {
          "@context": {
            "DockerRequirement": "cwl:DockerRequirement",
            "EnvVarRequirement": "cwl:EnvVarRequirement",
            "InitialWorkDirRequirement": "cwl:InitialWorkDirRequirement",
            "InlineJavascriptRequirement": "cwl:InlineJavascriptRequirement",
            "InplaceUpdateRequirement": "cwl:InplaceUpdateRequirement",
            "LoadListingRequirement": "cwl:LoadListingRequirement",
            "MultipleInputFeatureRequirement": "cwl:MultipleInputFeatureRequirement",
            "NetworkAccess": "cwl:NetworkAccess",
            "ResourceRequirement": "cwl:ResourceRequirement",
            "ScatterFeatureRequirement": "cwl:ScatterFeatureRequirement",
            "SchemaDefRequirement": "cwl:SchemaDefRequirement",
            "ShellCommandRequirement": "cwl:ShellCommandRequirement",
            "SoftwareRequirement": "cwl:SoftwareRequirement",
            "StepInputExpressionRequirement": "cwl:StepInputExpressionRequirement",
            "SubworkflowFeatureRequirement": "cwl:SubworkflowFeatureRequirement",
            "ToolTimeLimit": "cwl:ToolTimeLimit",
            "WorkReuse": "cwl:WorkReuse",
            "dockerFile": "cwl:DockerRequirement/dockerFile",
            "dockerImageId": "cwl:DockerRequirement/dockerImageId",
            "dockerImport": "cwl:DockerRequirement/dockerImport",
            "dockerLoad": "cwl:DockerRequirement/dockerLoad",
            "dockerOutputDirectory": "cwl:DockerRequirement/dockerOutputDirectory",
            "dockerPull": "cwl:DockerRequirement/dockerPull",
            "packages": {
              "@context": {
                "package": "cwl:SoftwarePackage/package",
                "specs": {
                  "@id": "cwl:SoftwarePackage/specs",
                  "@type": "@id"
                }
              },
              "@id": "cwl:SoftwareRequirement/packages",
              "@container": "@id"
            },
            "envDef": {
              "@context": {
                "envName": "cwl:EnvironmentDef/envName",
                "envValue": "cwl:EnvironmentDef/envValue"
              },
              "@id": "cwl:EnvVarRequirement/envDef",
              "@container": "@id"
            },
            "types": {
              "@context": {
                "type": {
                  "@id": "sld:type",
                  "@type": "@vocab"
                },
                "fields": {
                  "@context": {
                    "format": {
                      "@id": "cwl:format",
                      "@type": "@id"
                    },
                    "loadContents": "cwl:loadContents",
                    "secondaryFiles": "cwl:secondaryFiles",
                    "streamable": "cwl:FieldBase/streamable"
                  },
                  "@id": "sld:fields",
                  "@container": "@id"
                },
                "name": "@id",
                "items": {
                  "@id": "sld:items",
                  "@type": "@vocab"
                }
              },
              "@id": "cwl:SchemaDefRequirement/types"
            },
            "listing": "cwl:listing",
            "expressionLib": "cwl:InlineJavascriptRequirement/expressionLib",
            "inplaceUpdate": "cwl:InplaceUpdateRequirement/inplaceUpdate",
            "loadListing": "cwl:loadListing",
            "networkAccess": "cwl:NetworkAccess/networkAccess",
            "coresMin": "cwl:ResourceRequirement/coresMin",
            "coresMax": "cwl:ResourceRequirement/coresMax",
            "ramMin": "cwl:ResourceRequirement/ramMin",
            "ramMax": "cwl:ResourceRequirement/ramMax",
            "outdirMin": "cwl:ResourceRequirement/outdirMin",
            "outdirMax": "cwl:ResourceRequirement/outdirMax",
            "tmpdirMin": "cwl:ResourceRequirement/tmpdirMin",
            "tmpdirMax": "cwl:ResourceRequirement/tmpdirMax",
            "timelimit": "cwl:ToolTimeLimit/timelimit",
            "enableReuse": "cwl:WorkReuse/enableReuse"
          },
          "@id": "cwl:hints",
          "@container": "@type"
        },
        "inputs": {
          "@context": {
            "default": {
              "@context": {
                "basename": "cwl:basename",
                "location": "@id",
                "nameroot": "cwl:File/nameroot",
                "path": {
                  "@id": "cwl:path",
                  "@type": "@id"
                }
              },
              "@id": "sld:default"
            },
            "type": {
              "@id": "sld:type",
              "@type": "@vocab"
            },
            "inputBinding": {
              "@context": {
                "itemSeparator": "cwl:CommandLineBinding/itemSeparator",
                "position": "cwl:CommandLineBinding/position",
                "prefix": "cwl:CommandLineBinding/prefix",
                "shellQuote": "cwl:CommandLineBinding/shellQuote",
                "valueFrom": "cwl:valueFrom"
              },
              "@id": "cwl:inputBinding"
            }
          },
          "@id": "cwl:inputs",
          "@container": "@id"
        },
        "intent": {
          "@id": "cwl:Process/intent",
          "@type": "@id"
        },
        "outputs": {
          "@context": {
            "outputBinding": {
              "@context": {
                "glob": "cwl:CommandOutputBinding/glob"
              },
              "@id": "cwl:outputBinding"
            },
            "type": {
              "@id": "sld:type",
              "@type": "@vocab"
            }
          },
          "@id": "cwl:outputs",
          "@container": "@id"
        },
        "requirements": {
          "@context": {
            "DockerRequirement": "cwl:DockerRequirement",
            "EnvVarRequirement": "cwl:EnvVarRequirement",
            "InitialWorkDirRequirement": "cwl:InitialWorkDirRequirement",
            "InlineJavascriptRequirement": "cwl:InlineJavascriptRequirement",
            "InplaceUpdateRequirement": "cwl:InplaceUpdateRequirement",
            "LoadListingRequirement": "cwl:LoadListingRequirement",
            "MultipleInputFeatureRequirement": "cwl:MultipleInputFeatureRequirement",
            "NetworkAccess": "cwl:NetworkAccess",
            "ResourceRequirement": "cwl:ResourceRequirement",
            "ScatterFeatureRequirement": "cwl:ScatterFeatureRequirement",
            "SchemaDefRequirement": "cwl:SchemaDefRequirement",
            "ShellCommandRequirement": "cwl:ShellCommandRequirement",
            "SoftwareRequirement": "cwl:SoftwareRequirement",
            "StepInputExpressionRequirement": "cwl:StepInputExpressionRequirement",
            "SubworkflowFeatureRequirement": "cwl:SubworkflowFeatureRequirement",
            "ToolTimeLimit": "cwl:ToolTimeLimit",
            "WorkReuse": "cwl:WorkReuse",
            "dockerFile": "cwl:DockerRequirement/dockerFile",
            "dockerImageId": "cwl:DockerRequirement/dockerImageId",
            "dockerImport": "cwl:DockerRequirement/dockerImport",
            "dockerLoad": "cwl:DockerRequirement/dockerLoad",
            "dockerOutputDirectory": "cwl:DockerRequirement/dockerOutputDirectory",
            "dockerPull": "cwl:DockerRequirement/dockerPull",
            "packages": {
              "@context": {
                "package": "cwl:SoftwarePackage/package",
                "specs": {
                  "@id": "cwl:SoftwarePackage/specs",
                  "@type": "@id"
                }
              },
              "@id": "cwl:SoftwareRequirement/packages",
              "@container": "@id"
            },
            "envDef": {
              "@context": {
                "envName": "cwl:EnvironmentDef/envName",
                "envValue": "cwl:EnvironmentDef/envValue"
              },
              "@id": "cwl:EnvVarRequirement/envDef",
              "@container": "@id"
            },
            "types": {
              "@context": {
                "type": {
                  "@id": "sld:type",
                  "@type": "@vocab"
                },
                "fields": {
                  "@context": {
                    "format": {
                      "@id": "cwl:format",
                      "@type": "@id"
                    },
                    "loadContents": "cwl:loadContents",
                    "secondaryFiles": "cwl:secondaryFiles",
                    "streamable": "cwl:FieldBase/streamable"
                  },
                  "@id": "sld:fields",
                  "@container": "@id"
                },
                "name": "@id",
                "items": {
                  "@id": "sld:items",
                  "@type": "@vocab"
                }
              },
              "@id": "cwl:SchemaDefRequirement/types"
            },
            "listing": "cwl:listing",
            "expressionLib": "cwl:InlineJavascriptRequirement/expressionLib",
            "inplaceUpdate": "cwl:InplaceUpdateRequirement/inplaceUpdate",
            "loadListing": "cwl:loadListing",
            "networkAccess": "cwl:NetworkAccess/networkAccess",
            "coresMin": "cwl:ResourceRequirement/coresMin",
            "coresMax": "cwl:ResourceRequirement/coresMax",
            "ramMin": "cwl:ResourceRequirement/ramMin",
            "ramMax": "cwl:ResourceRequirement/ramMax",
            "outdirMin": "cwl:ResourceRequirement/outdirMin",
            "outdirMax": "cwl:ResourceRequirement/outdirMax",
            "tmpdirMin": "cwl:ResourceRequirement/tmpdirMin",
            "tmpdirMax": "cwl:ResourceRequirement/tmpdirMax",
            "timelimit": "cwl:ToolTimeLimit/timelimit",
            "enableReuse": "cwl:WorkReuse/enableReuse"
          },
          "@id": "cwl:requirements",
          "@container": "@type"
        },
        "scatter": {
          "@id": "cwl:scatter",
          "@type": "@id",
          "@container": "@list"
        },
        "scatterMethod": {
          "@id": "cwl:scatterMethod",
          "@type": "@vocab"
        },
        "stderr": "cwl:stderr",
        "stdin": "cwl:stdin",
        "stdout": "cwl:stdout",
        "version": "cwl:SoftwarePackage/version",
        "class": "@type"
      },
      "@id": "https://schema.org/hasPart",
      "@container": "@set"
    },
    "s:url": {
      "@type": "@id"
    },
    "s:codeRepository": {
      "@type": "@id"
    },
    "s:downloadUrl": {
      "@type": "@id"
    },
    "writable": "cwl:Dirent/writable",
    "checksum": "cwl:File/checksum",
    "size": "cwl:File/size",
    "null": "sld:null",
    "boolean": "xsd:boolean",
    "int": "xsd:int",
    "integer": "xsd:int",
    "long": "xsd:long",
    "float": "xsd:float",
    "double": "xsd:double",
    "string": "xsd:string",
    "File": "cwl:File",
    "Directory": "cwl:Directory",
    "BuiltinRequirement": "ogccwl:BuiltinRequirement",
    "OGCAPIRequirement": "ogccwl:OGCAPIRequirement",
    "WPS1Requirement": "ogccwl:WPS1Requirement",
    "cwl": "https://w3id.org/cwl/cwl#",
    "rdfs": "http://www.w3.org/2000/01/rdf-schema#",
    "cwltool": "http://commonwl.org/cwltool#",
    "sld": "https://w3id.org/cwl/salad#",
    "xsd": "http://www.w3.org/2001/XMLSchema#",
    "ogccwl": "https://w3id.org/ogc/cwl/",
    "@version": 1.1
  }
}
```

You can find the full JSON-LD context here:
[context.jsonld](https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/cwl-app-package/context.jsonld)

## Sources

* [OGC Best Practice for Earth Observation Application Package (20-089r1)](https://docs.ogc.org/bp/20-089r1.html)
* [Transpiler Mate - CWL metadata conventions](https://terradue.github.io/transpiler-mate/explanation/cwl-metadata-conventions/)
* [Transpiler Mate - OGC API Records crosswalk](https://terradue.github.io/transpiler-mate/reference/crosswalks/ogc-record/)
* [osc-client (Terradue)](https://github.com/Terradue/osc-client)
* [osc-metadata-client (Terradue) - CWL to OSC workflow/experiment/product records](https://terradue.github.io/osc-metadata-client/)
* [osc-metadata-client source code](https://github.com/Terradue/osc-metadata-client)
* [cwl2ogcrecords (Transpiler-Mate) - CWL to OGC API - Records plugin](https://transpiler-mate.github.io/cwl2ogcrecords/)
* [cwl2ogcrecords source code](https://github.com/Transpiler-Mate/cwl2ogcrecords)
* [eoap-validator - EO Application Package validator (used by the build-time validator plugin)](https://github.com/eoap/eoap-validator)
* [EOAP application package patterns (pattern-1)](https://eoap.github.io/application-package-patterns/pattern-1)

# For developers

The source code for this Building Block can be found in the following repository:

* URL: [https://github.com/GeoLabs/bblocks-cwl-osc](https://github.com/GeoLabs/bblocks-cwl-osc)
* Path: `_sources/cwl-app-package`

