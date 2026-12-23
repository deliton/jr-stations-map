import json
from pathlib import Path

RULES = Path(__file__).with_name("ferries.json")


class FerriesError(RuntimeError):
    pass


def load(path: Path = RULES) -> dict[str, dict]:
    ferries = json.loads(path.read_text(encoding="utf-8"))
    for ferry in ferries:
        if not all(ferry.get(key, "").startswith("https://") for key in ("source", "point_source")):
            raise FerriesError(f"the ferry at {ferry['station']} has no source")
    return {ferry["station"]: ferry for ferry in ferries}


def landings(ferries: dict[str, dict]) -> list[dict]:
    return [{"id": f"ferry {station}", "lat": f["lat"], "lon": f["lon"]} for station, f in sorted(ferries.items())]
