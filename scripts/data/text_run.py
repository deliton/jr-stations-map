import argparse
import datetime
import json
import re
import sys
from pathlib import Path

import text_ai
import text_dates
import text_model
import text_names
import text_sources

NOTICE = {
    "ja": "この文章はウィキペディア日本語版の記事をもとに、要約・再構成したものです（CC BY-SA 4.0）。",
    "en": "Summarized and rewritten from Japanese Wikipedia articles, translated from Japanese (CC BY-SA 4.0).",
}
TRANSLATION_INPUT_TOKENS = 1500
HIDDEN = ("text", "readings", "labels")
CLOSED = re.compile(r"廃駅|にあった")
SIGNAL = "信号場"


def shown_stations(data_dir: Path) -> list[dict]:
    stations = json.loads((data_dir / "stations.json").read_text(encoding="utf-8"))
    return [s for s in stations if s["status"] == "open" and not s.get("parent_id") and s.get("lat") is not None]


def pick(data_dir: Path, ids: list[str] | None) -> list[dict]:
    stations = shown_stations(data_dir)
    if not ids:
        return stations
    by_id = {station["id"]: station for station in stations}
    missing = [qid for qid in ids if qid not in by_id]
    if missing:
        raise SystemExit(f"not a shown station: {', '.join(missing)}")
    return [by_id[qid] for qid in ids]


def name_labels(data_dir: Path) -> dict[str, str]:
    stations = json.loads((data_dir / "stations.json").read_text(encoding="utf-8"))
    lines = optional_json(data_dir / "lines.json")
    return text_names.labels(stations, lines, optional_json(data_dir / "operators.json"))


def optional_json(path: Path) -> list[dict]:
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else []


def rule_timeline(sources: list[dict]) -> list[dict]:
    events = [
        {key: value for key, value in event.items() if key != "continued"} | {"source": source["id"]}
        for source in sources
        for event in text_dates.chronology(source["text"])
    ]
    return sorted(events, key=text_dates.sort_date)


def opened_year(station: dict) -> int | None:
    opened = station.get("opened_on") or ""
    return int(opened[:4]) if opened[:4].isdigit() else None


def bare_name(station: dict) -> str:
    return station["name_ja"].removesuffix("駅")


def lead(sources: list[dict]) -> str:
    station = next((source for source in sources if source["id"] == "S1"), None)
    if not station:
        return ""
    return station["text"].split("\n\n", 1)[0]


def review(station: dict, sources: list[dict]) -> list[str]:
    text = lead(sources)
    first = text.split("。", 1)[0]
    found = []
    if CLOSED.search(first):
        found.append("the article says this station is closed")
    if SIGNAL in first or station["name_ja"].endswith(SIGNAL):
        found.append("the article says this is a signal station, not a passenger station")
    return found


def prepare(station: dict, request) -> dict:
    sources = text_sources.collect(station["id"], request)
    year = opened_year(station)
    rules = [
        event
        for event in rule_timeline(sources)
        if not text_ai.before_opening(event, station["name_ja"], year) and text_ai.town_event_ok(event)
    ]
    trusted = [event for event in rules if event["era_ok"] is not False]
    rewrite = text_ai.rewrite_request(station["name_ja"], sources, trusted)
    return {
        "station": station,
        "sources": sources,
        "rules": rules,
        "rewrite": rewrite,
        "estimate": text_model.estimate(rewrite, TRANSLATION_INPUT_TOKENS),
    }


def base_record(job: dict, today: str, status: str) -> dict:
    return {
        "station_id": job["station"]["id"],
        "name_ja": job["station"]["name_ja"],
        "generated_on": today,
        "status": status,
        "model": None,
        "prompt_version": text_ai.PROMPT_VERSION,
        "notice": NOTICE,
        "sources": [
            {key: value for key, value in s.items() if key not in HIDDEN} | {"chars": len(s["text"])}
            for s in job["sources"]
        ],
        "review": review(job["station"], job["sources"]),
        "rule_timeline": job["rules"],
        "about": None,
        "timeline": [],
        "places": [],
        "glossary": [],
        "highlights": [],
        "dropped": [],
    }


def unchanged(previous: dict | None, job: dict) -> bool:
    if not previous or previous.get("status") != "ai" or previous.get("prompt_version") != text_ai.PROMPT_VERSION:
        return False
    old = [(s["title"], s["revision"]) for s in previous["sources"]]
    return old == [(s["title"], s["revision"]) for s in job["sources"]]


def rewrite(job: dict, model, today: str, labels: dict[str, str] | None = None) -> dict:
    station = job["station"]
    if not job["sources"]:
        return base_record(job, today, "no-source")
    reply = model.complete(f"{station['id']}-ja", job["rewrite"])
    ja, dropped = text_ai.validate(reply, job["sources"], bare_name(station), opened_year(station), station["name_ja"])
    names = text_names.table(text_ai.ja_texts(ja), job["sources"], (labels or {}) | text_names.station_labels(station))
    en = model.complete(f"{station['id']}-en", text_ai.translate_request(ja, names))
    problem = text_ai.translation_problem(ja, en)
    record = base_record(job, today, "ai")
    record["model"] = text_ai.MODEL
    record["dropped"] = dropped
    if problem:
        record["dropped"].append({"kind": "translation", "reason": f"English left out: {problem}", "item": en})
        merged = text_ai.japanese_only(ja, job["sources"])
    else:
        merged = text_ai.merge(ja, en, names, job["sources"])
    record["dropped"] += merged.pop("translation_dropped")
    return record | merged


def read_json(path: Path) -> dict | None:
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else None


def write_json(path: Path, value: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def write_prompt(folder: Path, job: dict) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    request = job["rewrite"]
    text = f"# system\n{request['system']}\n\n# user\n{request['messages'][0]['content']}\n"
    (folder / f"{job['station']['id']}.txt").write_text(text, encoding="utf-8")


def report_row(job: dict, status: str) -> str:
    sources = ", ".join(f"{s['id']} {s['title']} (rev {s['revision']}, {len(s['text'])} chars)" for s in job["sources"])
    rules = job["rules"]
    mismatches = sum(1 for event in rules if event["era_ok"] is False)
    cost = job["estimate"]
    flags = "; ".join(review(job["station"], job["sources"])) or "-"
    return (
        f"| {job['station']['name_ja']} ({job['station']['id']}) | {sources or 'none'} | {len(rules)} "
        f"| {mismatches} | {cost['input_tokens']:,} | ${cost['usd']:.4f} | {status} | {flags} |"
    )


def report(jobs: list[dict], statuses: list[str], shown: int, mode: str) -> str:
    total = sum(job["estimate"]["usd"] for job in jobs)
    average = total / len(jobs) if jobs else 0.0
    lines = [
        f"## Station text ({mode})",
        "",
        "| Station | Sources | Rule events | Era mismatches | Est. input tokens | Est. cost | Status | Review |",
        "| --- | --- | --- | --- | --- | --- | --- | --- |",
        *(report_row(job, status) for job, status in zip(jobs, statuses, strict=True)),
        "",
        f"Estimated cost for these {len(jobs)} stations: ${total:.4f}.",
        f"Same average over all {shown:,} shown stations: ${average * shown:.2f} (estimate, not measured).",
    ]
    return "\n".join(lines) + "\n"


def make_model(mode: str, replies: Path | None):
    if mode == "live":
        return text_model.LiveModel()
    if mode == "replay":
        if replies is None:
            raise SystemExit("--replies is required with --mode replay")
        return text_model.ReplayModel(replies)
    return None


def process(job: dict, model, out: Path, today: str, labels: dict[str, str] | None = None) -> str:
    path = out / "stations" / f"{job['station']['id']}.json"
    previous = read_json(path)
    if model is not None and unchanged(previous, job):
        return "unchanged"
    if model is None:
        if previous and previous.get("status") == "ai":
            return "kept"
        record = base_record(job, today, "dry-run")
    else:
        record = rewrite(job, model, today, labels)
    write_json(path, record)
    return record["status"]


def run(args: argparse.Namespace, request=None) -> int:
    fetch = request or text_sources.request_json
    jobs = [prepare(station, fetch) for station in pick(args.data, args.stations)]
    total = sum(job["estimate"]["usd"] for job in jobs)
    if args.mode == "live" and total > args.max_usd:
        raise SystemExit(f"estimated ${total:.2f} is above --max-usd {args.max_usd:.2f}")
    model = make_model(args.mode, args.replies)
    labels = name_labels(args.data)
    statuses = [process(job, model, args.out, args.today, labels) for job in jobs]
    if args.prompts:
        for job in jobs:
            write_prompt(args.prompts, job)
    text = report(jobs, statuses, len(shown_stations(args.data)), args.mode)
    if model is not None:
        usage = model.usage
        text += f"\nMeasured usage: {usage['input_tokens']:,} input, {usage['output_tokens']:,} output tokens.\n"
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(text, encoding="utf-8")
    else:
        print(text)
    return 0


def parse(argv: list[str] | None) -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--stations", nargs="*")
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--out", type=Path, default=Path("data/text"))
    parser.add_argument("--mode", choices=("dry-run", "replay", "live"), default="dry-run")
    parser.add_argument("--replies", type=Path)
    parser.add_argument("--max-usd", type=float, default=0.5)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--prompts", type=Path)
    parser.add_argument("--today", default=datetime.datetime.now(datetime.UTC).date().isoformat())
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    return run(parse(argv))


if __name__ == "__main__":
    sys.exit(main())
