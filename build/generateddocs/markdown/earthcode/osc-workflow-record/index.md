
# Open Science Catalogue workflow record (Schema)

`geolabs.earthcode.osc-workflow-record` *v0.1*

ESA EarthCODE Open Science Catalogue workflow record (`workflows/{id}/record.json`): an OGC API - Records GeoJSON record profiled with the rules of the OSC validator and the `osc:*` properties written by Terradue osc-client.

[*Status*](http://www.opengis.net/def/status): Under development

## Description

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

## Examples

### Record generated from the EOAP pattern-1 Application Package
Output of the `cwl-to-osc-workflow` jq transform of `geolabs.earthcode.cwl-app-package`
(what transpiler-mate + `osc-metadata-client workflow` would produce, minus random id/timestamps).

#### json
```json
{
  "id": "pattern-1",
  "type": "Feature",
  "geometry": {
    "type": "MultiPoint",
    "coordinates": [
      [
        -180,
        -90,
        180.0,
        90.0
      ]
    ]
  },
  "conformsTo": [
    "http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core"
  ],
  "properties": {
    "version": "1",
    "created": "2025-01-01T00:00:00Z",
    "updated": "2025-01-01T00:00:00Z",
    "type": "workflow",
    "title": "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold",
    "description": "* one input parameter of type `Directory`\n* one output parameter of type `Directory`\n\n  This scenario typically takes one input, applies an algorithm and produces a result\n\nImplementation: delineate water bodies using NDWI and Otsu automatic threshold taking as input a Landsat-8/9 acquisition\n",
    "keywords": [
      "CWL",
      "Workflow",
      "Earth Observation"
    ],
    "themes": [
      {
        "scheme": "https://github.com/stac-extensions/osc#theme",
        "concepts": [
          {
            "id": "land"
          }
        ]
      }
    ],
    "language": {
      "code": "en-US",
      "name": "English (United States)",
      "alternate": "English (United States)"
    },
    "languages": [
      {
        "code": "en-US",
        "name": "English (United States)",
        "alternate": "English (United States)"
      }
    ],
    "resourceLanguages": [
      {
        "code": "en-US",
        "name": "English (United States)",
        "alternate": "English (United States)"
      }
    ],
    "formats": [
      {
        "name": "CWL",
        "mediaType": "application/cwl"
      }
    ],
    "contacts": [
      {
        "identifier": "https://orcid.org/0000-9999-0000-9999",
        "name": "Lane, Lois",
        "position": "Project administration",
        "organization": "Make Earth Observation Great Again",
        "emails": [
          {
            "value": "lois.lane@meoga.com"
          }
        ]
      },
      {
        "identifier": "https://orcid.org/9999-0000-9999-0000",
        "name": "Kent, Clark",
        "position": "Supervision",
        "organization": "Make Earth Observation Great Again",
        "emails": [
          {
            "value": "clark.kent@meoga.com"
          }
        ]
      }
    ],
    "license": "Apache-2.0",
    "osc:type": "workflow",
    "osc:project": "earthcode-tutorial-examples",
    "osc:status": "completed"
  },
  "links": [
    {
      "rel": "via",
      "hreflang": "en",
      "title": "User Manual",
      "href": "https://eoap.github.io/application-package-patterns/pattern-1/",
      "created": "2025-01-01T00:00:00Z",
      "updated": "2025-01-01T00:00:00Z"
    },
    {
      "rel": "related",
      "href": "../../projects/earthcode-tutorial-examples/collection.json",
      "type": "application/json",
      "title": "Project: EarthCODE Tutorial Workshops",
      "hreflang": "en-US"
    },
    {
      "rel": "root",
      "href": "../../catalog.json",
      "type": "application/json",
      "title": "Open Science Catalog",
      "hreflang": "en-US"
    },
    {
      "rel": "parent",
      "href": "../catalog.json",
      "type": "application/json",
      "title": "Workflows",
      "hreflang": "en-US"
    },
    {
      "rel": "application",
      "href": "https://raw.githubusercontent.com/eoap/application-package-patterns/main/cwl-workflow/pattern-1.cwl",
      "type": "application/cwl",
      "title": "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold",
      "hreflang": "en-US",
      "created": "2025-01-01T00:00:00Z",
      "updated": "2025-01-01T00:00:00Z"
    },
    {
      "rel": "application-platform",
      "href": "https://cwltool.readthedocs.io/en/latest/",
      "type": "text/html",
      "title": "cwltool",
      "hreflang": "en-US"
    },
    {
      "rel": "related",
      "href": "../../themes/land/catalog.json",
      "type": "application/json",
      "title": "Theme: Land"
    },
    {
      "rel": "vcs",
      "href": "https://github.com/eoap/application-package-patterns",
      "title": "Git source repository",
      "vcs:type": "git"
    }
  ]
}

```

#### jsonld
```jsonld
{
  "@context": "https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/osc-workflow-record/context.jsonld",
  "id": "pattern-1",
  "type": "Feature",
  "geometry": {
    "type": "MultiPoint",
    "coordinates": [
      [
        -180,
        -90,
        180.0,
        90.0
      ]
    ]
  },
  "conformsTo": [
    "http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core"
  ],
  "properties": {
    "version": "1",
    "created": "2025-01-01T00:00:00Z",
    "updated": "2025-01-01T00:00:00Z",
    "type": "workflow",
    "title": "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold",
    "description": "* one input parameter of type `Directory`\n* one output parameter of type `Directory`\n\n  This scenario typically takes one input, applies an algorithm and produces a result\n\nImplementation: delineate water bodies using NDWI and Otsu automatic threshold taking as input a Landsat-8/9 acquisition\n",
    "keywords": [
      "CWL",
      "Workflow",
      "Earth Observation"
    ],
    "themes": [
      {
        "scheme": "https://github.com/stac-extensions/osc#theme",
        "concepts": [
          {
            "id": "land"
          }
        ]
      }
    ],
    "language": {
      "code": "en-US",
      "name": "English (United States)",
      "alternate": "English (United States)"
    },
    "languages": [
      {
        "code": "en-US",
        "name": "English (United States)",
        "alternate": "English (United States)"
      }
    ],
    "resourceLanguages": [
      {
        "code": "en-US",
        "name": "English (United States)",
        "alternate": "English (United States)"
      }
    ],
    "formats": [
      {
        "name": "CWL",
        "mediaType": "application/cwl"
      }
    ],
    "contacts": [
      {
        "identifier": "https://orcid.org/0000-9999-0000-9999",
        "name": "Lane, Lois",
        "position": "Project administration",
        "organization": "Make Earth Observation Great Again",
        "emails": [
          {
            "value": "lois.lane@meoga.com"
          }
        ]
      },
      {
        "identifier": "https://orcid.org/9999-0000-9999-0000",
        "name": "Kent, Clark",
        "position": "Supervision",
        "organization": "Make Earth Observation Great Again",
        "emails": [
          {
            "value": "clark.kent@meoga.com"
          }
        ]
      }
    ],
    "license": "Apache-2.0",
    "osc:type": "workflow",
    "osc:project": "earthcode-tutorial-examples",
    "osc:status": "completed"
  },
  "links": [
    {
      "rel": "via",
      "hreflang": "en",
      "title": "User Manual",
      "href": "https://eoap.github.io/application-package-patterns/pattern-1/",
      "created": "2025-01-01T00:00:00Z",
      "updated": "2025-01-01T00:00:00Z"
    },
    {
      "rel": "related",
      "href": "../../projects/earthcode-tutorial-examples/collection.json",
      "type": "application/json",
      "title": "Project: EarthCODE Tutorial Workshops",
      "hreflang": "en-US"
    },
    {
      "rel": "root",
      "href": "../../catalog.json",
      "type": "application/json",
      "title": "Open Science Catalog",
      "hreflang": "en-US"
    },
    {
      "rel": "parent",
      "href": "../catalog.json",
      "type": "application/json",
      "title": "Workflows",
      "hreflang": "en-US"
    },
    {
      "rel": "application",
      "href": "https://raw.githubusercontent.com/eoap/application-package-patterns/main/cwl-workflow/pattern-1.cwl",
      "type": "application/cwl",
      "title": "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold",
      "hreflang": "en-US",
      "created": "2025-01-01T00:00:00Z",
      "updated": "2025-01-01T00:00:00Z"
    },
    {
      "rel": "application-platform",
      "href": "https://cwltool.readthedocs.io/en/latest/",
      "type": "text/html",
      "title": "cwltool",
      "hreflang": "en-US"
    },
    {
      "rel": "related",
      "href": "../../themes/land/catalog.json",
      "type": "application/json",
      "title": "Theme: Land"
    },
    {
      "rel": "vcs",
      "href": "https://github.com/eoap/application-package-patterns",
      "title": "Git source repository",
      "vcs:type": "git"
    }
  ]
}
```

#### ttl
```ttl
@prefix dcat: <http://www.w3.org/ns/dcat#> .
@prefix dct: <http://purl.org/dc/terms/> .
@prefix geojson: <https://purl.org/geojson/vocab#> .
@prefix ns1: <http://www.iana.org/assignments/> .
@prefix ns2: <osc:> .
@prefix ns3: <vcs:> .
@prefix oa: <http://www.w3.org/ns/oa#> .
@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .
@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
@prefix rec: <https://www.opengis.net/def/ogc-api/records/> .
@prefix thns: <https://w3id.org/ogc/stac/themes/> .
@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .

<file:///github/workspace/pattern-1> a <file:///github/workspace/workflow>,
        geojson:Feature ;
    dct:conformsTo <http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core> ;
    dct:created "2025-01-01T00:00:00Z" ;
    dct:description """* one input parameter of type `Directory`
* one output parameter of type `Directory`

  This scenario typically takes one input, applies an algorithm and produces a result

Implementation: delineate water bodies using NDWI and Otsu automatic threshold taking as input a Landsat-8/9 acquisition
""" ;
    dct:modified "2025-01-01T00:00:00Z" ;
    dct:title "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold" ;
    rdfs:seeAlso [ rdfs:label "cwltool" ;
            dct:format "text/html" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/application-platform> ;
            oa:hasTarget <https://cwltool.readthedocs.io/en/latest/> ],
        [ rdfs:label "Open Science Catalog" ;
            dct:format "application/json" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/root> ;
            oa:hasTarget <file:///catalog.json> ],
        [ rdfs:label "Workflows" ;
            dct:format "application/json" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/parent> ;
            oa:hasTarget <file:///github/catalog.json> ],
        [ rdfs:label "Git source repository" ;
            ns1:relation <http://www.iana.org/assignments/relation/vcs> ;
            oa:hasTarget <https://github.com/eoap/application-package-patterns> ;
            ns3:type "git" ],
        [ rdfs:label "Theme: Land" ;
            dct:format "application/json" ;
            ns1:relation <http://www.iana.org/assignments/relation/related> ;
            oa:hasTarget <file:///themes/land/catalog.json> ],
        [ rdfs:label "Project: EarthCODE Tutorial Workshops" ;
            dct:format "application/json" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/related> ;
            oa:hasTarget <file:///projects/earthcode-tutorial-examples/collection.json> ],
        [ rdfs:label "Pattern 1 - Water bodies detection based on NDWI and the otsu threshold" ;
            dct:created "2025-01-01T00:00:00Z" ;
            dct:format "application/cwl" ;
            dct:language "en-US" ;
            dct:modified "2025-01-01T00:00:00Z" ;
            ns1:relation <http://www.iana.org/assignments/relation/application> ;
            oa:hasTarget <https://raw.githubusercontent.com/eoap/application-package-patterns/main/cwl-workflow/pattern-1.cwl> ],
        [ rdfs:label "User Manual" ;
            dct:created "2025-01-01T00:00:00Z" ;
            dct:language "en" ;
            dct:modified "2025-01-01T00:00:00Z" ;
            ns1:relation <http://www.iana.org/assignments/relation/via> ;
            oa:hasTarget <https://eoap.github.io/application-package-patterns/pattern-1/> ] ;
    dcat:contactPoint [ ],
        [ ] ;
    dcat:keyword "CWL",
        "Earth Observation",
        "Workflow" ;
    dcat:license "Apache-2.0" ;
    geojson:geometry [ a geojson:MultiPoint ;
            geojson:coordinates ( ( -180 -90 1.8e+02 9e+01 ) ) ] ;
    rec:format [ rec:mediaType "application/cwl" ;
            rec:name "CWL" ] ;
    rec:language [ ] ;
    rec:languages [ ] ;
    rec:resourceLanguages [ ] ;
    rec:themes [ thns:concepts [ thns:id "land" ] ;
            thns:scheme "https://github.com/stac-extensions/osc#theme" ] ;
    ns2:project "earthcode-tutorial-examples" ;
    ns2:status "completed" ;
    ns2:type "workflow" .


```


### Notebook-based workflow record from the OSC metadata repository
Adapted from `workflows/delta-nbr-workflow-example/record.json` of
[ESA-EarthCODE/open-science-catalog-metadata](https://github.com/ESA-EarthCODE/open-science-catalog-metadata)
(description shortened, one "Open notebook on the EDC platform" link dropped). Shows the
Jupyter flavour (`application` link of type `application/x-ipynb+json`) next to the CWL flavour.

#### json
```json
{
  "id": "delta-nbr-workflow-example",
  "type": "Feature",
  "conformsTo": [
    "http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core",
    "https://stac-extensions.github.io/application/v0.1.0/schema.json",
    "https://raw.githubusercontent.com/EOEPCA/metadata-profile/refs/heads/1.0/schemas/application-type-jupyter-notebook",
    "https://stac-extensions.github.io/scientific/v1.0.0/schema.json"
  ],
  "geometry": null,
  "properties": {
    "sci:publications": [{"doi": "10.83395/tg3h-0m30"}],
    "sci:doi": "10.83395/vs35-nr81",
    "created": "2025-05-05T10:50:07.411224+00:00",
    "updated": "2025-05-05T10:50:07.411224+00:00",
    "type": "workflow",
    "title": "Workshop Training Wildfires Workflow",
    "description": "This workflow demonstrates a simple example of how to fetch Sentinel-2 satellite data and generate burn severity maps (description shortened).",
    "jupyter_kernel_info": {
      "name": "Pangeo",
      "python_version": 3.11,
      "env_file": "https://github.com/ESA-EarthCODE/bids2025-tutorial/blob/main/environment.yml"
    },
    "application:type": "jupyter-notebook",
    "application:container": true,
    "application:language": "Python",
    "keywords": ["Earth Science", "Burnt Areas", "Sentinel-2", "DNBR"],
    "contacts": [
      {
        "name": "Deyan Samardzhiev",
        "organization": "Lampata",
        "links": [{"rel": "about", "type": "text/html", "href": "https://www.lampata.eu/"}],
        "roles": ["principal investigator"]
      }
    ],
    "themes": [
      {"concepts": [{"id": "land"}], "scheme": "https://github.com/stac-extensions/osc#theme"}
    ],
    "formats": [],
    "license": "proprietary",
    "osc:project": "earthcode-tutorial-examples"
  },
  "linkTemplates": [],
  "links": [
    {"rel": "root", "href": "../../catalog.json", "type": "application/json", "title": "Open Science Catalogue"},
    {"rel": "parent", "href": "../catalog.json", "type": "application/json", "title": "Workflows"},
    {"rel": "self", "href": "https://esa-earthcode.github.io/open-science-catalog-metadata/workflows/burned-area-workflow/record.json", "type": "application/json"},
    {"rel": "related", "href": "../../projects/earthcode-tutorial-examples/collection.json", "type": "application/json", "title": "Project: EarthCODE Tutorial Workshops"},
    {"rel": "vcs", "title": "Git source repository", "href": "https://github.com/ESA-EarthCODE/bids2025-tutorial", "vcs:type": "git", "vcs:branch": "main"},
    {"rel": "related", "href": "../../themes/land/catalog.json", "type": "application/json", "title": "Theme: Land"},
    {
      "rel": "application",
      "title": "Jupyter Notebook: Workshop Training Wildfires Workflow",
      "href": "https://github.com/ESA-EarthCODE/bids2025-tutorial/blob/main/burnt-area-example/pangeo_on_EarthCODE.ipynb",
      "file:local_path": "pangeo_on_EarthCODE.ipynb",
      "type": "application/x-ipynb+json",
      "application:type": "jupyter-notebook",
      "application:container": true,
      "application:language": "Python",
      "jupyter:kernel": {"name": "Pangeo", "pythonVersion": 3.11, "envFile": "https://github.com/ESA-EarthCODE/bids2025-tutorial/blob/main/environment.yml"}
    },
    {
      "rel": "application-platform",
      "title": "Pangeo",
      "href": "https://pangeo.io",
      "type": "text/html",
      "application:platform_supports": ["jupyter-notebook"],
      "application:preferred_app": "JupyterLab"
    }
  ]
}

```

#### jsonld
```jsonld
{
  "@context": "https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/osc-workflow-record/context.jsonld",
  "id": "delta-nbr-workflow-example",
  "type": "Feature",
  "conformsTo": [
    "http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core",
    "https://stac-extensions.github.io/application/v0.1.0/schema.json",
    "https://raw.githubusercontent.com/EOEPCA/metadata-profile/refs/heads/1.0/schemas/application-type-jupyter-notebook",
    "https://stac-extensions.github.io/scientific/v1.0.0/schema.json"
  ],
  "geometry": null,
  "properties": {
    "sci:publications": [
      {
        "doi": "10.83395/tg3h-0m30"
      }
    ],
    "sci:doi": "10.83395/vs35-nr81",
    "created": "2025-05-05T10:50:07.411224+00:00",
    "updated": "2025-05-05T10:50:07.411224+00:00",
    "type": "workflow",
    "title": "Workshop Training Wildfires Workflow",
    "description": "This workflow demonstrates a simple example of how to fetch Sentinel-2 satellite data and generate burn severity maps (description shortened).",
    "jupyter_kernel_info": {
      "name": "Pangeo",
      "python_version": 3.11,
      "env_file": "https://github.com/ESA-EarthCODE/bids2025-tutorial/blob/main/environment.yml"
    },
    "application:type": "jupyter-notebook",
    "application:container": true,
    "application:language": "Python",
    "keywords": [
      "Earth Science",
      "Burnt Areas",
      "Sentinel-2",
      "DNBR"
    ],
    "contacts": [
      {
        "name": "Deyan Samardzhiev",
        "organization": "Lampata",
        "links": [
          {
            "rel": "about",
            "type": "text/html",
            "href": "https://www.lampata.eu/"
          }
        ],
        "roles": [
          "principal investigator"
        ]
      }
    ],
    "themes": [
      {
        "concepts": [
          {
            "id": "land"
          }
        ],
        "scheme": "https://github.com/stac-extensions/osc#theme"
      }
    ],
    "formats": [],
    "license": "proprietary",
    "osc:project": "earthcode-tutorial-examples"
  },
  "linkTemplates": [],
  "links": [
    {
      "rel": "root",
      "href": "../../catalog.json",
      "type": "application/json",
      "title": "Open Science Catalogue"
    },
    {
      "rel": "parent",
      "href": "../catalog.json",
      "type": "application/json",
      "title": "Workflows"
    },
    {
      "rel": "self",
      "href": "https://esa-earthcode.github.io/open-science-catalog-metadata/workflows/burned-area-workflow/record.json",
      "type": "application/json"
    },
    {
      "rel": "related",
      "href": "../../projects/earthcode-tutorial-examples/collection.json",
      "type": "application/json",
      "title": "Project: EarthCODE Tutorial Workshops"
    },
    {
      "rel": "vcs",
      "title": "Git source repository",
      "href": "https://github.com/ESA-EarthCODE/bids2025-tutorial",
      "vcs:type": "git",
      "vcs:branch": "main"
    },
    {
      "rel": "related",
      "href": "../../themes/land/catalog.json",
      "type": "application/json",
      "title": "Theme: Land"
    },
    {
      "rel": "application",
      "title": "Jupyter Notebook: Workshop Training Wildfires Workflow",
      "href": "https://github.com/ESA-EarthCODE/bids2025-tutorial/blob/main/burnt-area-example/pangeo_on_EarthCODE.ipynb",
      "file:local_path": "pangeo_on_EarthCODE.ipynb",
      "type": "application/x-ipynb+json",
      "application:type": "jupyter-notebook",
      "application:container": true,
      "application:language": "Python",
      "jupyter:kernel": {
        "name": "Pangeo",
        "pythonVersion": 3.11,
        "envFile": "https://github.com/ESA-EarthCODE/bids2025-tutorial/blob/main/environment.yml"
      }
    },
    {
      "rel": "application-platform",
      "title": "Pangeo",
      "href": "https://pangeo.io",
      "type": "text/html",
      "application:platform_supports": [
        "jupyter-notebook"
      ],
      "application:preferred_app": "JupyterLab"
    }
  ]
}
```

#### ttl
```ttl
@prefix dcat: <http://www.w3.org/ns/dcat#> .
@prefix dct: <http://purl.org/dc/terms/> .
@prefix geojson: <https://purl.org/geojson/vocab#> .
@prefix ns1: <http://www.iana.org/assignments/> .
@prefix ns2: <application:> .
@prefix ns3: <file:> .
@prefix ns4: <sci:> .
@prefix ns5: <vcs:> .
@prefix ns6: <osc:> .
@prefix ns7: <jupyter:> .
@prefix oa: <http://www.w3.org/ns/oa#> .
@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
@prefix rec: <https://www.opengis.net/def/ogc-api/records/> .
@prefix thns: <https://w3id.org/ogc/stac/themes/> .
@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .

<file:///github/workspace/delta-nbr-workflow-example> a <file:///github/workspace/workflow>,
        geojson:Feature ;
    ns2:container true ;
    ns2:language "Python" ;
    ns2:type "jupyter-notebook" ;
    dct:conformsTo <http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core>,
        <https://raw.githubusercontent.com/EOEPCA/metadata-profile/refs/heads/1.0/schemas/application-type-jupyter-notebook>,
        <https://stac-extensions.github.io/application/v0.1.0/schema.json>,
        <https://stac-extensions.github.io/scientific/v1.0.0/schema.json> ;
    dct:created "2025-05-05T10:50:07.411224+00:00" ;
    dct:description "This workflow demonstrates a simple example of how to fetch Sentinel-2 satellite data and generate burn severity maps (description shortened)." ;
    dct:modified "2025-05-05T10:50:07.411224+00:00" ;
    dct:title "Workshop Training Wildfires Workflow" ;
    rdfs:seeAlso [ rdfs:label "Open Science Catalogue" ;
            dct:format "application/json" ;
            ns1:relation <http://www.iana.org/assignments/relation/root> ;
            oa:hasTarget <file:///catalog.json> ],
        [ rdfs:label "Project: EarthCODE Tutorial Workshops" ;
            dct:format "application/json" ;
            ns1:relation <http://www.iana.org/assignments/relation/related> ;
            oa:hasTarget <file:///projects/earthcode-tutorial-examples/collection.json> ],
        [ dct:format "application/json" ;
            ns1:relation <http://www.iana.org/assignments/relation/self> ;
            oa:hasTarget <https://esa-earthcode.github.io/open-science-catalog-metadata/workflows/burned-area-workflow/record.json> ],
        [ rdfs:label "Workflows" ;
            dct:format "application/json" ;
            ns1:relation <http://www.iana.org/assignments/relation/parent> ;
            oa:hasTarget <file:///github/catalog.json> ],
        [ rdfs:label "Pangeo" ;
            ns2:platform_supports "jupyter-notebook" ;
            ns2:preferred_app "JupyterLab" ;
            dct:format "text/html" ;
            ns1:relation <http://www.iana.org/assignments/relation/application-platform> ;
            oa:hasTarget <https://pangeo.io> ],
        [ rdfs:label "Git source repository" ;
            ns1:relation <http://www.iana.org/assignments/relation/vcs> ;
            oa:hasTarget <https://github.com/ESA-EarthCODE/bids2025-tutorial> ;
            ns5:branch "main" ;
            ns5:type "git" ],
        [ rdfs:label "Theme: Land" ;
            dct:format "application/json" ;
            ns1:relation <http://www.iana.org/assignments/relation/related> ;
            oa:hasTarget <file:///themes/land/catalog.json> ],
        [ rdfs:label "Jupyter Notebook: Workshop Training Wildfires Workflow" ;
            ns2:container true ;
            ns2:language "Python" ;
            ns2:type "jupyter-notebook" ;
            ns3:local_path "pangeo_on_EarthCODE.ipynb" ;
            dct:format "application/x-ipynb+json" ;
            ns1:relation <http://www.iana.org/assignments/relation/application> ;
            oa:hasTarget <https://github.com/ESA-EarthCODE/bids2025-tutorial/blob/main/burnt-area-example/pangeo_on_EarthCODE.ipynb> ;
            ns7:kernel [ ] ] ;
    dcat:contactPoint [ rdfs:seeAlso [ dct:format "text/html" ;
                    ns1:relation <http://www.iana.org/assignments/relation/about> ;
                    oa:hasTarget <https://www.lampata.eu/> ] ] ;
    dcat:keyword "Burnt Areas",
        "DNBR",
        "Earth Science",
        "Sentinel-2" ;
    dcat:license "proprietary" ;
    rec:themes [ thns:concepts [ thns:id "land" ] ;
            thns:scheme "https://github.com/stac-extensions/osc#theme" ] ;
    ns6:project "earthcode-tutorial-examples" ;
    ns4:doi "10.83395/vs35-nr81" ;
    ns4:publications [ ] .


```


### Record produced by osc-metadata-client for the ILIAD medslik_157 Application Package
Unmodified output of `osc-metadata-client` 0.8.0 (transpiler-mate 0.50.0) for the `medslik-157.json`
example of `geolabs.earthcode.cwl-app-package`, except for the `application` link, rewritten from the
local `file://` source to the published URL:

```bash
osc-metadata-client --id oilspill_pipeline_medslik_157 \
  --project-id eh26-proj-apkg-osc --project-name "EH26 Application Package to OSC" \
  --ogc-api-processes-endpoint https://earthcode.hackfest2026.geolabs.fr/ogc-api \
  --geobrowser-endpoint https://earthcode.hackfest2026.geolabs.fr/geobrowser \
  --output out file://$PWD/medslik-157.json workflow
```

Compared with the `cwl-to-osc-workflow` jq transform output for the same input, it only differs by
the `updated` timestamps (generation time), the `via`/`alternate` links built from the two endpoint
options, `"identifier": "None"` on contacts without an identifier, and `dir: ltr` on languages.

#### json
```json
{
  "id": "oilspill_pipeline_medslik_157",
  "type": "Feature",
  "geometry": {
    "type": "MultiPoint",
    "coordinates": [
      [
        -180,
        -90,
        180,
        90
      ]
    ]
  },
  "conformsTo": [
    "http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core"
  ],
  "properties": {
    "version": "1",
    "created": "2024-12-01T00:00:00Z",
    "updated": "2026-12-03T09:42:08.860992Z",
    "type": "workflow",
    "title": "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5",
    "description": "Sentinel-1 Oil Spill Object Detection Pipeline using Deep Learning tecniques",
    "keywords": [
      "oil spill",
      "SAR",
      "deep learning",
      "object detection",
      "Sentinel-1"
    ],
    "language": {
      "code": "en-US",
      "name": "English (United States)",
      "alternate": "English (United States)",
      "dir": "ltr"
    },
    "languages": [
      {
        "code": "en-US",
        "name": "English (United States)",
        "alternate": "English (United States)",
        "dir": "ltr"
      }
    ],
    "resourceLanguages": [
      {
        "code": "en-US",
        "name": "English (United States)",
        "alternate": "English (United States)",
        "dir": "ltr"
      }
    ],
    "formats": [
      {
        "name": "CWL",
        "mediaType": "application/cwl"
      }
    ],
    "contacts": [
      {
        "identifier": "None",
        "name": "Outmani, Sabrina",
        "position": "Project administration",
        "organization": "MEEO SRL",
        "emails": [
          {
            "value": "outmani@meeo.it"
          }
        ]
      },
      {
        "identifier": "None",
        "name": "Fazzini, Noemi",
        "position": "Project administration",
        "organization": "MEEO SRL",
        "emails": [
          {
            "value": "fazzini@meeo.it"
          }
        ]
      }
    ],
    "license": "MIT",
    "osc:type": "workflow",
    "osc:project": "eh26-proj-apkg-osc",
    "osc:status": "completed"
  },
  "links": [
    {
      "rel": "via",
      "hreflang": "en",
      "title": "Help",
      "created": "2024-12-01T00:00:00Z",
      "updated": "2026-12-03T09:42:08.860974Z",
      "href": "https://inesctec.pt/"
    },
    {
      "rel": "related",
      "type": "application/json",
      "hreflang": "en-US",
      "title": "Project: EH26 Application Package to OSC",
      "href": "../../projects/eh26-proj-apkg-osc/collection.json"
    },
    {
      "rel": "root",
      "type": "application/json",
      "hreflang": "en-US",
      "title": "Open Science Catalog",
      "href": "../../catalog.json"
    },
    {
      "rel": "parent",
      "type": "application/json",
      "hreflang": "en-US",
      "title": "Workflows",
      "href": "../catalog.json"
    },
    {
      "rel": "application",
      "type": "application/cwl",
      "hreflang": "en-US",
      "title": "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5",
      "created": "2024-12-01T00:00:00Z",
      "updated": "2024-12-01T00:00:00Z",
      "href": "https://raw.githubusercontent.com/GeoLabs/bblocks-cwl-osc/master/_sources/cwl-app-package/examples/medslik-157.json"
    },
    {
      "rel": "application-platform",
      "type": "text/html",
      "hreflang": "en-US",
      "title": "cwltool",
      "href": "https://cwltool.readthedocs.io/en/latest/"
    },
    {
      "rel": "via",
      "type": "application/json",
      "hreflang": "en-US",
      "title": "OGC API Processes - Process: oilspill_pipeline_medslik_157",
      "href": "https://earthcode.hackfest2026.geolabs.fr/ogc-api/processes/oilspill_pipeline_medslik_157"
    },
    {
      "rel": "alternate",
      "type": "text/html",
      "hreflang": "en-US",
      "title": "GEP Geobrowser - Process: oilspill_pipeline_medslik_157",
      "href": "https://earthcode.hackfest2026.geolabs.fr/geobrowser/processes/oilspill_pipeline_medslik_157"
    }
  ]
}

```

#### jsonld
```jsonld
{
  "@context": "https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/osc-workflow-record/context.jsonld",
  "id": "oilspill_pipeline_medslik_157",
  "type": "Feature",
  "geometry": {
    "type": "MultiPoint",
    "coordinates": [
      [
        -180,
        -90,
        180,
        90
      ]
    ]
  },
  "conformsTo": [
    "http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core"
  ],
  "properties": {
    "version": "1",
    "created": "2024-12-01T00:00:00Z",
    "updated": "2026-12-03T09:42:08.860992Z",
    "type": "workflow",
    "title": "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5",
    "description": "Sentinel-1 Oil Spill Object Detection Pipeline using Deep Learning tecniques",
    "keywords": [
      "oil spill",
      "SAR",
      "deep learning",
      "object detection",
      "Sentinel-1"
    ],
    "language": {
      "code": "en-US",
      "name": "English (United States)",
      "alternate": "English (United States)",
      "dir": "ltr"
    },
    "languages": [
      {
        "code": "en-US",
        "name": "English (United States)",
        "alternate": "English (United States)",
        "dir": "ltr"
      }
    ],
    "resourceLanguages": [
      {
        "code": "en-US",
        "name": "English (United States)",
        "alternate": "English (United States)",
        "dir": "ltr"
      }
    ],
    "formats": [
      {
        "name": "CWL",
        "mediaType": "application/cwl"
      }
    ],
    "contacts": [
      {
        "identifier": "None",
        "name": "Outmani, Sabrina",
        "position": "Project administration",
        "organization": "MEEO SRL",
        "emails": [
          {
            "value": "outmani@meeo.it"
          }
        ]
      },
      {
        "identifier": "None",
        "name": "Fazzini, Noemi",
        "position": "Project administration",
        "organization": "MEEO SRL",
        "emails": [
          {
            "value": "fazzini@meeo.it"
          }
        ]
      }
    ],
    "license": "MIT",
    "osc:type": "workflow",
    "osc:project": "eh26-proj-apkg-osc",
    "osc:status": "completed"
  },
  "links": [
    {
      "rel": "via",
      "hreflang": "en",
      "title": "Help",
      "created": "2024-12-01T00:00:00Z",
      "updated": "2026-12-03T09:42:08.860974Z",
      "href": "https://inesctec.pt/"
    },
    {
      "rel": "related",
      "type": "application/json",
      "hreflang": "en-US",
      "title": "Project: EH26 Application Package to OSC",
      "href": "../../projects/eh26-proj-apkg-osc/collection.json"
    },
    {
      "rel": "root",
      "type": "application/json",
      "hreflang": "en-US",
      "title": "Open Science Catalog",
      "href": "../../catalog.json"
    },
    {
      "rel": "parent",
      "type": "application/json",
      "hreflang": "en-US",
      "title": "Workflows",
      "href": "../catalog.json"
    },
    {
      "rel": "application",
      "type": "application/cwl",
      "hreflang": "en-US",
      "title": "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5",
      "created": "2024-12-01T00:00:00Z",
      "updated": "2024-12-01T00:00:00Z",
      "href": "https://raw.githubusercontent.com/GeoLabs/bblocks-cwl-osc/master/_sources/cwl-app-package/examples/medslik-157.json"
    },
    {
      "rel": "application-platform",
      "type": "text/html",
      "hreflang": "en-US",
      "title": "cwltool",
      "href": "https://cwltool.readthedocs.io/en/latest/"
    },
    {
      "rel": "via",
      "type": "application/json",
      "hreflang": "en-US",
      "title": "OGC API Processes - Process: oilspill_pipeline_medslik_157",
      "href": "https://earthcode.hackfest2026.geolabs.fr/ogc-api/processes/oilspill_pipeline_medslik_157"
    },
    {
      "rel": "alternate",
      "type": "text/html",
      "hreflang": "en-US",
      "title": "GEP Geobrowser - Process: oilspill_pipeline_medslik_157",
      "href": "https://earthcode.hackfest2026.geolabs.fr/geobrowser/processes/oilspill_pipeline_medslik_157"
    }
  ]
}
```

#### ttl
```ttl
@prefix dcat: <http://www.w3.org/ns/dcat#> .
@prefix dct: <http://purl.org/dc/terms/> .
@prefix geojson: <https://purl.org/geojson/vocab#> .
@prefix ns1: <http://www.iana.org/assignments/> .
@prefix ns2: <osc:> .
@prefix oa: <http://www.w3.org/ns/oa#> .
@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .
@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
@prefix rec: <https://www.opengis.net/def/ogc-api/records/> .
@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .

<file:///github/workspace/oilspill_pipeline_medslik_157> a <file:///github/workspace/workflow>,
        geojson:Feature ;
    dct:conformsTo <http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core> ;
    dct:created "2024-12-01T00:00:00Z" ;
    dct:description "Sentinel-1 Oil Spill Object Detection Pipeline using Deep Learning tecniques" ;
    dct:modified "2026-12-03T09:42:08.860992Z" ;
    dct:title "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5" ;
    rdfs:seeAlso [ rdfs:label "cwltool" ;
            dct:format "text/html" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/application-platform> ;
            oa:hasTarget <https://cwltool.readthedocs.io/en/latest/> ],
        [ rdfs:label "Help" ;
            dct:created "2024-12-01T00:00:00Z" ;
            dct:language "en" ;
            dct:modified "2026-12-03T09:42:08.860974Z" ;
            ns1:relation <http://www.iana.org/assignments/relation/via> ;
            oa:hasTarget <https://inesctec.pt/> ],
        [ rdfs:label "GEP Geobrowser - Process: oilspill_pipeline_medslik_157" ;
            dct:format "text/html" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/alternate> ;
            oa:hasTarget <https://earthcode.hackfest2026.geolabs.fr/geobrowser/processes/oilspill_pipeline_medslik_157> ],
        [ rdfs:label "Open Science Catalog" ;
            dct:format "application/json" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/root> ;
            oa:hasTarget <file:///catalog.json> ],
        [ rdfs:label "Sentinel-1 Oil Spill Object Detection Pipeline 1-2-3-5" ;
            dct:created "2024-12-01T00:00:00Z" ;
            dct:format "application/cwl" ;
            dct:language "en-US" ;
            dct:modified "2024-12-01T00:00:00Z" ;
            ns1:relation <http://www.iana.org/assignments/relation/application> ;
            oa:hasTarget <https://raw.githubusercontent.com/GeoLabs/bblocks-cwl-osc/master/_sources/cwl-app-package/examples/medslik-157.json> ],
        [ rdfs:label "Workflows" ;
            dct:format "application/json" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/parent> ;
            oa:hasTarget <file:///github/catalog.json> ],
        [ rdfs:label "OGC API Processes - Process: oilspill_pipeline_medslik_157" ;
            dct:format "application/json" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/via> ;
            oa:hasTarget <https://earthcode.hackfest2026.geolabs.fr/ogc-api/processes/oilspill_pipeline_medslik_157> ],
        [ rdfs:label "Project: EH26 Application Package to OSC" ;
            dct:format "application/json" ;
            dct:language "en-US" ;
            ns1:relation <http://www.iana.org/assignments/relation/related> ;
            oa:hasTarget <file:///projects/eh26-proj-apkg-osc/collection.json> ] ;
    dcat:contactPoint [ ],
        [ ] ;
    dcat:keyword "SAR",
        "Sentinel-1",
        "deep learning",
        "object detection",
        "oil spill" ;
    dcat:license "MIT" ;
    geojson:geometry [ a geojson:MultiPoint ;
            geojson:coordinates ( ( -180 -90 180 90 ) ) ] ;
    rec:format [ rec:mediaType "application/cwl" ;
            rec:name "CWL" ] ;
    rec:language [ ] ;
    rec:languages [ ] ;
    rec:resourceLanguages [ ] ;
    ns2:project "eh26-proj-apkg-osc" ;
    ns2:status "completed" ;
    ns2:type "workflow" .


```

## Schema

```yaml
$schema: https://json-schema.org/draft/2020-12/schema
title: Open Science Catalogue workflow record
description: 'ESA EarthCODE Open Science Catalogue (OSC) workflow record: an OGC API
  - Records GeoJSON record

  (`workflows/{id}/record.json`) profiled with the constraints enforced by

  ESA-EarthCODE/open-science-catalog-validation (`schemas/workflows/children.json`,
  `records.json`,

  `catalog.json`, `themes.json`, `contacts.json`, `osc.json`, `license.json`), plus
  the

  `osc:type`/`osc:status` properties written by Terradue osc-client.

  '
allOf:
- $ref: https://ogcincubator.github.io/bblocks-ogcapi-records/build/annotated/api/records/v1/schemas/recordGeoJSON/schema.yaml
- type: object
  required:
  - id
  - type
  - geometry
  - properties
  - links
  properties:
    type:
      const: Feature
    conformsTo:
      type: array
      items:
        type: string
      contains:
        const: http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core
    properties:
      type: object
      required:
      - type
      - title
      - osc:project
      properties:
        type:
          const: workflow
        title:
          type: string
          minLength: 1
        description:
          type: string
          minLength: 1
        created:
          $ref: '#/$defs/utcDateTime'
        updated:
          $ref: '#/$defs/utcDateTime'
        keywords:
          type: array
          items:
            type: string
            minLength: 1
        themes:
          $ref: '#/$defs/themes'
        formats:
          type: array
          items:
            type: object
            anyOf:
            - required:
              - name
            - required:
              - mediaType
        contacts:
          type: array
          minItems: 1
          items:
            type: object
            required:
            - name
            properties:
              name:
                type: string
              emails:
                type: array
                items:
                  type: object
                  required:
                  - value
                  properties:
                    value:
                      type: string
                      format: email
              roles:
                type: array
                items:
                  type: string
                  minLength: 1
        license:
          description: Must be one of the identifiers of the OSC license list (SPDX
            ids, `proprietary`, `various`, ...).
          $ref: https://raw.githubusercontent.com/ESA-EarthCODE/open-science-catalog-validation/main/schemas/license.json
        osc:type:
          const: workflow
        osc:project:
          type: string
          minLength: 1
        osc:status:
          enum:
          - planned
          - ongoing
          - completed
    links:
      type: array
      items:
        $ref: '#/$defs/oscLink'
$defs:
  utcDateTime:
    type: string
    format: date-time
    pattern: (\+00:00|Z)$
  themes:
    type: array
    minItems: 1
    items:
      type: object
      required:
      - concepts
      - scheme
      properties:
        scheme:
          type: string
          minLength: 1
        concepts:
          type: array
          minItems: 1
          items:
            type: object
            required:
            - id
            properties:
              id:
                type: string
                minLength: 1
              title:
                type: string
                minLength: 1
              description:
                type: string
                minLength: 1
              url:
                type: string
                format: uri
  oscLink:
    description: 'Mirrors `catalog.json#/definitions/links_root_parent_child_2related_via_other`
      of the OSC validator:

      root/parent/child/related(STAC) links must be `application/json`, web `related`
      links `text/html`,

      `via` links one of the listed media types; any other `rel` is free.

      '
    type: object
    required:
    - href
    - rel
    properties:
      href:
        type: string
        minLength: 1
      rel:
        type: string
      title:
        type: string
        minLength: 1
      type:
        type: string
    oneOf:
    - title: Other link
      properties:
        rel:
          not:
            enum:
            - root
            - parent
            - child
            - related
            - via
    - title: Root/parent/child link
      properties:
        rel:
          enum:
          - root
          - parent
          - child
        type:
          enum:
          - application/json
    - title: Related link (STAC)
      properties:
        rel:
          const: related
        type:
          enum:
          - application/json
    - title: Related link (website)
      properties:
        rel:
          const: related
        type:
          enum:
          - text/html
    - title: Via link
      properties:
        rel:
          const: via
        type:
          enum:
          - application/json
          - application/pdf
          - application/zip
          - text/html
          - text/plain
x-bblocks-metadata:
  itemIdentifier: geolabs.earthcode.osc-workflow-record
  register: https://geolabs.github.io/bblocks-cwl-osc/build/register.json
  version: '0.1'
  dateOfLastChange: '2026-12-03'

```

Links to the schema:

* YAML version: [schema.yaml](https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/osc-workflow-record/schema.json)
* JSON version: [schema.json](https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/osc-workflow-record/schema.yaml)


# JSON-LD Context

```jsonld
{
  "@context": {
    "Feature": "geojson:Feature",
    "FeatureCollection": "geojson:FeatureCollection",
    "GeometryCollection": "geojson:GeometryCollection",
    "LineString": "geojson:LineString",
    "MultiLineString": "geojson:MultiLineString",
    "MultiPoint": "geojson:MultiPoint",
    "MultiPolygon": "geojson:MultiPolygon",
    "Point": "geojson:Point",
    "Polygon": "geojson:Polygon",
    "features": {
      "@container": "@set",
      "@id": "geojson:features"
    },
    "type": "@type",
    "id": "@id",
    "properties": "@nest",
    "geometry": {
      "@context": {
        "coordinates": {
          "@container": "@list",
          "@id": "geojson:coordinates"
        }
      },
      "@id": "geojson:geometry"
    },
    "bbox": {
      "@container": "@list",
      "@id": "geojson:bbox"
    },
    "links": {
      "@context": {
        "href": {
          "@type": "@id",
          "@id": "oa:hasTarget"
        },
        "rel": {
          "@context": {
            "@base": "http://www.iana.org/assignments/relation/"
          },
          "@id": "http://www.iana.org/assignments/relation",
          "@type": "@id"
        },
        "type": "dct:format",
        "hreflang": "dct:language",
        "title": "rdfs:label",
        "length": "dct:extent"
      },
      "@id": "rdfs:seeAlso"
    },
    "conformsTo": {
      "@container": "@set",
      "@id": "dct:conformsTo",
      "@type": "@id"
    },
    "time": "dct:temporal",
    "linkTemplates": {
      "@context": {
        "href": {
          "@type": "@id",
          "@id": "oa:hasTarget"
        },
        "rel": {
          "@context": {
            "@base": "http://www.iana.org/assignments/relation/"
          },
          "@id": "http://www.iana.org/assignments/relation",
          "@type": "@id"
        },
        "type": "dct:format",
        "hreflang": "dct:language",
        "title": "rdfs:label",
        "length": "dct:extent",
        "uriTemplate": {
          "@type": "xsd:string",
          "@id": "rec:uriTemplate"
        },
        "varBase": "rec:varBase",
        "variables": {
          "@id": "rec:hasVariable",
          "@container": "@index",
          "@index": "dct:identifier"
        }
      },
      "@id": "rec:hasLinkTemplate"
    },
    "title": {
      "@container": "@set",
      "@id": "dct:title"
    },
    "geojson": "https://purl.org/geojson/vocab#",
    "rdfs": "http://www.w3.org/2000/01/rdf-schema#",
    "oa": "http://www.w3.org/ns/oa#",
    "dct": "http://purl.org/dc/terms/",
    "dcat": "http://www.w3.org/ns/dcat#",
    "rec": "https://www.opengis.net/def/ogc-api/records/",
    "skos": "http://www.w3.org/2004/02/skos/core#",
    "xsd": "http://www.w3.org/2001/XMLSchema#",
    "owl": "http://www.w3.org/2002/07/owl#",
    "rdf": "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
    "w3ctime": "http://www.w3.org/2006/time#",
    "dctype": "http://purl.org/dc/dcmitype/",
    "vcard": "http://www.w3.org/2006/vcard/ns#",
    "prov": "http://www.w3.org/ns/prov#",
    "foaf": "http://xmlns.com/foaf/0.1/",
    "thns": "https://w3id.org/ogc/stac/themes/",
    "created": "dct:created",
    "updated": "dct:modified",
    "description": {
      "@container": "@set",
      "@id": "dct:description"
    },
    "keywords": {
      "@container": "@set",
      "@id": "dcat:keyword"
    },
    "language": "rec:language",
    "languages": {
      "@container": "@set",
      "@id": "rec:languages"
    },
    "resourceLanguages": {
      "@container": "@set",
      "@id": "rec:resourceLanguages"
    },
    "externalIds": {
      "@context": {
        "scheme": "rec:scheme",
        "value": "rec:id"
      },
      "@container": "@set",
      "@id": "rec:scopedIdentifier"
    },
    "themes": {
      "@context": {
        "concepts": {
          "@context": {
            "id": "thns:id",
            "url": "@id"
          },
          "@id": "thns:concepts",
          "@container": "@set"
        },
        "scheme": "thns:scheme"
      },
      "@container": "@set",
      "@id": "rec:themes"
    },
    "formats": {
      "@context": {
        "name": "rec:name",
        "mediaType": "rec:mediaType"
      },
      "@container": "@set",
      "@id": "rec:format",
      "@type": "@id"
    },
    "contacts": {
      "@container": "@set",
      "@id": "dcat:contactPoint",
      "@type": "@id"
    },
    "license": "dcat:license",
    "rights": "dcat:rights",
    "@version": 1.1
  }
}
```

You can find the full JSON-LD context here:
[context.jsonld](https://geolabs.github.io/bblocks-cwl-osc/build/annotated/earthcode/osc-workflow-record/context.jsonld)

## Sources

* [OSC validation schemas (ESA-EarthCODE/open-science-catalog-validation)](https://github.com/ESA-EarthCODE/open-science-catalog-validation/tree/main/schemas)
* [OSC metadata repository (workflows)](https://github.com/ESA-EarthCODE/open-science-catalog-metadata/tree/main/workflows)
* [OSC STAC extension](https://github.com/stac-extensions/osc)
* [osc-client (Terradue) - models.py / workflow.py](https://github.com/Terradue/osc-client)
* [osc-metadata-client (Terradue) - produces OSC workflow records (`workflow` command)](https://terradue.github.io/osc-metadata-client/)
* [osc-metadata-client source code](https://github.com/Terradue/osc-metadata-client)
* [cwl2ogcrecords (Transpiler-Mate) - CWL to OGC API - Records plugin](https://transpiler-mate.github.io/cwl2ogcrecords/)
* [EarthCODE - contribute to the OSC manually](https://esa-earthcode.github.io/examples/osc-pr-manual)

# For developers

The source code for this Building Block can be found in the following repository:

* URL: [https://github.com/GeoLabs/bblocks-cwl-osc](https://github.com/GeoLabs/bblocks-cwl-osc)
* Path: `_sources/osc-workflow-record`

