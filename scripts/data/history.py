from wikidata import ENTITY_PREFIX, qid, run_query, sort_key, value
from wikidata_lines import STATION_BATCH, station_values

GONE = ("removed", "transferred", "merged")
MAX_LOSS = 0.05


class LossError(RuntimeError):
    pass


def fates_query(stations: list[str]) -> str:
    return f"""PREFIX owl: <http://www.w3.org/2002/07/owl#>
SELECT ?s ?target ?operator ?end ?rank ?closed WHERE {{
  {station_values(stations)}
  {{ ?s owl:sameAs ?target }}
  UNION
  {{
    ?s p:P137 ?statement .
    ?statement ps:P137 ?operator ;
               wikibase:rank ?rank .
    OPTIONAL {{ ?statement pq:P582 ?end }}
  }}
  UNION
  {{ ?s wdt:P3999|wdt:P576 ?closed }}
}}"""


def ended(binding: dict, jr_qids: set[str]) -> bool:
    operator = qid(value(binding, "operator") or "")
    rank = value(binding, "rank") or ""
    return operator in jr_qids and (value(binding, "end") is not None or rank.endswith("DeprecatedRank"))


def parse_fates(bindings: list[dict], jr_qids: set[str]) -> dict[str, dict]:
    fates: dict[str, dict] = {}
    for binding in bindings:
        fate = fates.setdefault(qid(binding["s"]["value"]), {"target": None, "closed": False, "jr_ended": False})
        target = value(binding, "target")
        if target and target.startswith(ENTITY_PREFIX):
            fate["target"] = qid(target)
        fate["closed"] = fate["closed"] or value(binding, "closed") is not None
        fate["jr_ended"] = fate["jr_ended"] or ended(binding, jr_qids)
    return fates


def fetch_fates(stations: set[str], jr_qids: set[str], request) -> dict[str, dict]:
    ordered = sorted(stations, key=sort_key)
    fates: dict[str, dict] = {}
    for start in range(0, len(ordered), STATION_BATCH):
        bindings = run_query(fates_query(ordered[start : start + STATION_BATCH]), request)
        fates |= parse_fates(bindings, jr_qids)
    return fates


def redirects(stations: set[str], request) -> dict[str, str]:
    if not stations:
        return {}
    fates = fetch_fates(stations, set(), request)
    return {station: fate["target"] for station, fate in fates.items() if fate["target"]}


def status_of(row: dict, fate: dict | None) -> tuple[str, str | None]:
    fate = fate or {"target": None, "closed": False, "jr_ended": False}
    if fate["target"]:
        return "merged", fate["target"]
    if fate["closed"] or row["status"] == "closed":
        return "closed", None
    if fate["jr_ended"]:
        return "transferred", None
    return "removed", None


def kept(row: dict, fate: dict | None, today: str) -> dict:
    if row.get("missing_since"):
        return row
    status, replaced_by = status_of(row, fate)
    return {**row, "status": status, "missing_since": today, "replaced_by": replaced_by}


def losses(old: list[dict], kept_rows: list[dict]) -> dict[str, tuple[int, int]]:
    before: dict[str, int] = {}
    for row in old:
        if not row.get("missing_since"):
            for operator in row["operators"]:
                before[operator] = before.get(operator, 0) + 1
    lost: dict[str, int] = {}
    newly = {row["id"] for row in old if not row.get("missing_since")}
    for row in kept_rows:
        if row["id"] in newly and row["status"] == "removed":
            for operator in row["operators"]:
                lost[operator] = lost.get(operator, 0) + 1
    return {operator: (count, before[operator]) for operator, count in lost.items()}


def check(old: list[dict], kept_rows: list[dict], max_loss: float = MAX_LOSS) -> None:
    too_many = {op: pair for op, pair in losses(old, kept_rows).items() if pair[0] > max_loss * pair[1]}
    if too_many:
        detail = ", ".join(f"{op} {lost} of {total}" for op, (lost, total) in sorted(too_many.items()))
        raise LossError(f"stations missing from Wikidata with no merge, closure or transfer: {detail}")


def carry(old: list[dict], new: dict, today: str, request, max_loss: float = MAX_LOSS) -> list[dict]:
    present = {row["id"] for row in new["stations"]}
    missing = [row for row in old if row["id"] not in present]
    fresh = {row["id"] for row in missing if not row.get("missing_since")}
    fates = fetch_fates(fresh, {op["qid"] for op in new["operators"]}, request) if fresh else {}
    kept_rows = [kept(row, fates.get(row["id"]), today) for row in missing]
    check(old, kept_rows, max_loss)
    return sorted(new["stations"] + kept_rows, key=lambda row: sort_key(row["id"]))
