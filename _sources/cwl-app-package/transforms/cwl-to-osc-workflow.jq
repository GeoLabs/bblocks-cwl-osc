# CWL Application Package (schema.org-annotated) -> ESA Open Science Catalogue workflow record
#
# Re-implements, deterministically, the chain used by Terradue tools:
#   1. transpiler-mate  OgcRecordsTranspiler.transpile()          (schema.org -> OGC API Records)
#   2. osc-client       load_record_geojson()                     (geometry, languages, project/root links)
#   3. osc-client       workflow.execute()                        (osc:* properties, parent/application/... links)
#
# Input: either the CWL document itself (JSON form), or a wrapper
#   { "cwl": <CWL document>, "osc": { "id", "project": {"id","name"}, "source",
#     "ogcApiProcessesEndpoint", "geobrowserEndpoint", "status", "updated" } }
# whose "osc" members play the role of osc-client's CLI options and take precedence over values
# read from the CWL document.
#
# Deviations from transpiler-mate/osc-client (by design, to stay deterministic) are listed in
# description.md. Items tagged [EXT] are NOT produced by the Terradue tools.

def as_array: if . == null then [] elif type == "array" then . else [.] end;
def prune: walk(if type == "object" then with_entries(select(.value != null)) else . end);
def to_dt:
  if . == null then null
  elif test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$") then . + "T00:00:00Z"
  else . end;
def strip_hash: if type == "string" then ltrimstr("#") else . end;

def GCMD_SCHEME: "https://gcmd.earthdata.nasa.gov/kms/concepts/concept_scheme/sciencekeywords";
def OSC_THEME_SCHEME: "https://github.com/stac-extensions/osc#theme";

(if type == "object" and has("cwl") and (has("cwlVersion") | not)
 then {doc: .cwl, p: (.osc // {})}
 else {doc: ., p: {}} end) as $in
| $in.doc as $doc
| $in.p as $p

# prefix bound to schema.org in $namespaces (transpiler-mate relies on $namespaces as JSON-LD expandContext)
| (($doc["$namespaces"] // {}) | to_entries
   | map(select((.value | type) == "string" and (.value | test("^https?://schema\\.org/?$"))))
   | (.[0].key // "s")) as $s

| def sv($k): .[$s + ":" + $k];
  def is_a($t): ((.["@type"] // null) | as_array | any(. == ($s + ":" + $t) or . == ("https://schema.org/" + $t) or . == ("http://schema.org/" + $t)));

  # ---- main Workflow (process id) ----
  (($doc["$graph"] // [$doc]) | as_array) as $graph
| ($graph | map(select(.class == "Workflow"))) as $wfs
| ((if $p.id then ($wfs | map(select((.id | strip_hash) == $p.id)) | .[0]) else null end)
   // $wfs[0] // $graph[0]) as $main
| ($p.id // ($main.id | strip_hash)) as $id

  # ---- dates ----
| ($doc | sv("dateCreated") | tostring? // null | to_dt) as $created
| ($p.updated // ($doc | sv("dateModified") | to_dt) // $created) as $updated

  # ---- keywords / themes ----
| ($doc | sv("keywords") | as_array) as $kw
| ($kw | map(select(type == "string"))) as $plain
| ($kw | map(select(type == "object" and is_a("DefinedTerm")
                    and (sv("inDefinedTermSet") == GCMD_SCHEME) and (sv("termCode") != null)))) as $gcmd
| ($kw | map(select(type == "object" and is_a("DefinedTerm")
                    and (sv("inDefinedTermSet") == OSC_THEME_SCHEME) and (sv("termCode") != null)))) as $osct
| ( ($gcmd | map({scheme: GCMD_SCHEME,
                  concepts: [{id: (sv("name") // sv("termCode")), title: (sv("name") // sv("termCode")),
                              description: sv("description")}]}))
    + (if ($osct | length) > 0
       then [{scheme: OSC_THEME_SCHEME, concepts: ($osct | map({id: sv("termCode")}))}]   # [EXT]
       else [] end) ) as $themes

  # ---- contacts (s:author: Person or Role wrapping a Person) ----
| ($doc | sv("author") | as_array | map(
      (if is_a("Role") then {pos: sv("roleName"), who: (sv("author") | as_array | .[0])}
       else {pos: null, who: .} end) as $r
    | $r.who as $w
    | {
        identifier: ($w | sv("identifier")),
        name: (if ($w | sv("familyName")) != null or ($w | sv("givenName")) != null
               then "\($w | sv("familyName")), \($w | sv("givenName"))"
               else ($w | sv("name")) end),
        position: $r.pos,
        organization: ($w | sv("affiliation") | as_array | .[0] | if . == null then null else sv("name") end),
        emails: ($w | sv("email") | if . == null then null else [{value: .}] end)
      })) as $contacts

  # ---- license ----
| ($doc | sv("license") | as_array | map(
      if type == "object" then
        (sv("identifier")
         // (sv("url") | if . != null and test("spdx\\.org/licenses/") then capture("licenses/(?<i>[^/]+?)(\\.html|\\.json)?$").i else . end)
         // sv("name"))
      else tostring end) | map(select(. != null))
  | if length > 0 then join(": ") else null end) as $license

  # ---- OSC project (osc-client --project-id / --project-name, or s:isPartOf [EXT]) ----
| ($doc | sv("isPartOf") | as_array | map(select(type == "object")) | .[0]) as $partOf
| ($p.project.id // ($partOf | if . == null then null else sv("identifier") end)) as $projectId
| ($p.project.name // ($partOf | if . == null then null else sv("name") end) // $projectId) as $projectName

| ($doc | sv("name")) as $title
| ($p.source // ($doc | sv("downloadUrl")) // ($id + ".cwl")) as $source
| {code: "en-US", name: "English (United States)", alternate: "English (United States)"} as $lang

  # ---- links, in the order the Terradue chain appends them ----
| (
    # transpiler-mate: s:softwareHelp -> rel=via
    ($doc | sv("softwareHelp") | as_array | map(
       {rel: "via", hreflang: "en", title: sv("name"), href: (sv("url") | tostring),
        created: $created, updated: $updated}))
    # osc-client load_record_geojson
    + (if $projectId then [{rel: "related", href: "../../projects/\($projectId)/collection.json",
                            type: "application/json", title: "Project: \($projectName)", hreflang: "en-US"}]
       else [] end)
    + [{rel: "root", href: "../../catalog.json", type: "application/json",
        title: "Open Science Catalog", hreflang: "en-US"}]
    # osc-client workflow.execute
    + [{rel: "parent", href: "../catalog.json", type: "application/json", title: "Workflows", hreflang: "en-US"},
       {rel: "application", href: $source, type: "application/cwl", title: $title, hreflang: "en-US",
        created: $created, updated: $created},
       {rel: "application-platform", href: "https://cwltool.readthedocs.io/en/latest/", type: "text/html",
        title: "cwltool", hreflang: "en-US"}]
    + (if $p.ogcApiProcessesEndpoint then
         [{rel: "via", href: "\($p.ogcApiProcessesEndpoint)/processes/\($id)", type: "application/json",
           title: "OGC API Processes - Process: \($id)", hreflang: "en-US"}] else [] end)
    + (if $p.geobrowserEndpoint then
         [{rel: "alternate", href: "\($p.geobrowserEndpoint)/processes/\($id)", type: "text/html",
           title: "GEP Geobrowser - Process: \($id)", hreflang: "en-US"}] else [] end)
    # [EXT] OSC theme catalogs, as in records of the OSC metadata repository
    + ($osct | map({rel: "related", href: "../../themes/\(sv("termCode"))/catalog.json", type: "application/json",
                    title: "Theme: \(sv("name") // sv("termCode"))"}))
    # [EXT] source repository, as rel=vcs in records of the OSC metadata repository
    + ($doc | sv("codeRepository") | if . == null then [] else
         [{rel: "vcs", href: ., title: "Git source repository", "vcs:type": "git"}] end)
  ) as $links

| {
    id: $id,
    type: "Feature",
    geometry: {type: "MultiPoint", coordinates: [[-180.0, -90.0, 180.0, 90.0]]},
    conformsTo: ["http://www.opengis.net/spec/ogcapi-records-1/1.0/req/record-core"],
    properties: {
      version: "1",
      created: $created,
      updated: $updated,
      type: "workflow",
      title: $title,
      description: ($doc | sv("description") | if . == "" then null else . end),
      keywords: (if ($plain | length) > 0 then $plain else null end),
      themes: (if ($themes | length) > 0 then $themes else null end),
      language: $lang,
      languages: [$lang],
      resourceLanguages: [$lang],
      formats: [{name: "CWL", mediaType: "application/cwl"}],
      contacts: (if ($contacts | length) > 0 then $contacts else null end),
      license: $license,
      "osc:type": "workflow",
      "osc:project": $projectId,
      "osc:status": ($p.status // "completed")
    },
    links: $links
  }
| prune
