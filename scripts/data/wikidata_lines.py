from wikidata import RAILWAY_STATION, qid, run_query, value

LINE_BATCH = 150


def adjacency_query(operator_qid: str) -> str:
    return f"""SELECT ?s ?adjacent ?line WHERE {{
  ?s wdt:P137 wd:{operator_qid} ;
     wdt:P31/wdt:P279* wd:{RAILWAY_STATION} ;
     p:P197 ?statement .
  ?statement ps:P197 ?adjacent .
  OPTIONAL {{ ?statement pq:P81 ?line }}
}}"""


def station_lines_query(operator_qid: str) -> str:
    return f"""SELECT ?s ?line WHERE {{
  ?s wdt:P137 wd:{operator_qid} ;
     wdt:P31/wdt:P279* wd:{RAILWAY_STATION} ;
     wdt:P81 ?line .
}}"""


def parse_station_lines(bindings: list[dict], known: set[str]) -> list[dict]:
    rows = {(qid(b["s"]["value"]), qid(b["line"]["value"])) for b in bindings if b.get("line")}
    return [{"station": station, "line": line} for station, line in sorted(rows) if station in known]


def codes_query(operator_qid: str) -> str:
    return f"""SELECT ?s ?code ?line ?codeOperator ?kind WHERE {{
  ?s wdt:P137 wd:{operator_qid} ;
     wdt:P31/wdt:P279* wd:{RAILWAY_STATION} ;
     p:P296 ?statement .
  ?statement ps:P296 ?code .
  OPTIONAL {{ ?statement pq:P81 ?line }}
  OPTIONAL {{ ?statement pq:P137 ?codeOperator }}
  OPTIONAL {{ ?statement pq:P31 ?kind }}
}}"""


def lines_query(line_qids: list[str]) -> str:
    values = " ".join(f"wd:{line}" for line in line_qids)
    return f"""SELECT ?line (SAMPLE(?ja) AS ?nameJa) (SAMPLE(?en) AS ?nameEn)
  (GROUP_CONCAT(DISTINCT ?operator; separator="|") AS ?operators) (SAMPLE(?colour) AS ?color)
  (GROUP_CONCAT(DISTINCT ?type; separator="|") AS ?types)
WHERE {{
  VALUES ?line {{ {values} }}
  OPTIONAL {{ ?line rdfs:label ?ja . FILTER(LANG(?ja) = "ja") }}
  OPTIONAL {{ ?line rdfs:label ?en . FILTER(LANG(?en) = "en") }}
  OPTIONAL {{ ?line wdt:P137 ?operator }}
  OPTIONAL {{ ?line wdt:P465 ?colour }}
  OPTIONAL {{ ?line wdt:P31 ?type }}
}}
GROUP BY ?line"""


def optional_qid(binding: dict, key: str) -> str | None:
    text = value(binding, key)
    return qid(text) if text and text.startswith("http") else None


def parse_adjacency(bindings: list[dict], known: set[str]) -> list[dict]:
    rows = {}
    for binding in bindings:
        station, adjacent = qid(binding["s"]["value"]), qid(binding["adjacent"]["value"])
        if station in known and adjacent in known and station != adjacent:
            line = optional_qid(binding, "line")
            rows[(station, adjacent, line or "")] = {"station": station, "adjacent": adjacent, "line": line}
    return [rows[key] for key in sorted(rows)]


def parse_codes(bindings: list[dict]) -> list[dict]:
    rows = {}
    for binding in bindings:
        station = qid(binding["s"]["value"])
        code = (value(binding, "code") or "").strip()
        if not code:
            continue
        row = {
            "station": station,
            "code": code,
            "line": optional_qid(binding, "line"),
            "operator": optional_qid(binding, "codeOperator"),
            "kind": optional_qid(binding, "kind"),
        }
        rows[(station, code, row["line"] or "", row["operator"] or "", row["kind"] or "")] = row
    return [rows[key] for key in sorted(rows)]


def split(text: str | None) -> list[str]:
    return sorted({qid(part) for part in (text or "").split("|") if part})


def parse_lines(bindings: list[dict], operator_ids: dict[str, str]) -> list[dict]:
    lines = []
    for binding in bindings:
        operators = split(value(binding, "operators"))
        lines.append(
            {
                "id": qid(binding["line"]["value"]),
                "name_ja": value(binding, "nameJa"),
                "name_en": value(binding, "nameEn"),
                "operators": sorted(operator_ids[op] for op in operators if op in operator_ids),
                "color": value(binding, "color"),
                "types": split(value(binding, "types")),
            }
        )
    return sorted(lines, key=lambda line: line["id"])


def fetch(qids: dict[str, str], known: set[str], request) -> dict[str, list[dict]]:
    adjacency: list[dict] = []
    codes: list[dict] = []
    station_lines: list[dict] = []
    for operator_qid in qids.values():
        adjacency += parse_adjacency(run_query(adjacency_query(operator_qid), request), known)
        codes += parse_codes(run_query(codes_query(operator_qid), request))
        station_lines += parse_station_lines(run_query(station_lines_query(operator_qid), request), known)
    station_lines = [dict(pair) for pair in sorted({tuple(sorted(r.items())) for r in station_lines})]
    adjacency = list({(r["station"], r["adjacent"], r["line"] or ""): r for r in adjacency}.values())
    codes = list({(r["station"], r["code"], r["line"] or ""): r for r in codes}.values())
    line_qids = sorted({row["line"] for row in adjacency + codes + station_lines if row["line"]})
    operator_ids = {operator_qid: operator_id for operator_id, operator_qid in qids.items()}
    bindings: list[dict] = []
    for start in range(0, len(line_qids), LINE_BATCH):
        bindings += run_query(lines_query(line_qids[start : start + LINE_BATCH]), request)
    return {
        "adjacency": sorted(adjacency, key=lambda r: (r["station"], r["adjacent"], r["line"] or "")),
        "codes": sorted(codes, key=lambda r: (r["station"], r["code"], r["line"] or "")),
        "station_lines": sorted(station_lines, key=lambda r: (r["station"], r["line"])),
        "line_items": parse_lines(bindings, operator_ids),
    }
