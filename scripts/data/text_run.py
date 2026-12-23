import argparse
import concurrent.futures
import datetime
import json
import re
import sys
import threading
from pathlib import Path

import text_ai
import text_dates
import text_fix
import text_model
import text_names
import text_sources

NOTICE = {
    "ja": "この文章はウィキペディア日本語版の記事をもとに、要約・再構成したものです（CC BY-SA 4.0）。",
    "en": "Summarized and rewritten from Japanese Wikipedia articles, translated from Japanese (CC BY-SA 4.0).",
}
TRANSLATION_INPUT_TOKENS = 1500
HIDDEN = ("text", "readings", "labels")
LEFT_OUT = "English left out"
DISAMBIGUATION = re.compile(r" \(.*\)$")
OPERATOR_EN = re.compile(r"^JR(?: East| Central| West| Kyushu| Hokkaido| Shikoku)? ")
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


def article_station(station: dict, sources: list[dict]) -> dict:
    article = next((source["title"] for source in sources if source["id"] == text_ai.STATION_SOURCE), "")
    title = DISAMBIGUATION.sub("", article)
    name = DISAMBIGUATION.sub("", station["name_ja"])
    if not title.endswith("駅") or title == station["name_ja"] or not name.endswith(title):
        return station
    english = OPERATOR_EN.sub("", DISAMBIGUATION.sub("", station.get("name_en") or "")) or None
    return station | {"name_ja": title, "name_en": english}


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


def town_part(sources: list[dict]) -> tuple[list[dict], dict | None]:
    station = [source for source in sources if source["id"] == text_ai.STATION_SOURCE]
    town = next((source for source in sources if source["id"] == text_ai.TOWN), None)
    return station, town


def town_id(town: dict | None) -> str | None:
    if not town:
        return None
    return town.get("qid") or town["title"]


def prepare(station: dict, request) -> dict:
    sources, town = town_part(text_sources.collect(station["id"], request))
    named = article_station(station, sources)
    year = text_ai.opening_year(sources, opened_year(station))
    rules = [event for event in rule_timeline(sources) if not text_ai.before_opening(event, named["name_ja"], year)]
    trusted = [event for event in rules if event["era_ok"] is not False]
    rewrite = text_ai.rewrite_request(named["name_ja"], sources, trusted)
    return {
        "station": station,
        "sources": sources,
        "town": town,
        "town_id": town_id(town),
        "rules": rules,
        "rewrite": rewrite,
        "estimate": text_model.estimate(rewrite, TRANSLATION_INPUT_TOKENS),
    }


def prepare_town(job: dict) -> dict:
    sources = [job["town"]]
    rules = [event for event in rule_timeline(sources) if text_ai.town_event_ok(event)]
    trusted = [event for event in rules if event["era_ok"] is not False]
    rewrite = text_ai.town_request(job["town"]["title"], sources, trusted)
    estimate = text_model.estimate(rewrite, TRANSLATION_INPUT_TOKENS, text_model.TOWN_OUTPUT_TOKENS)
    return {
        "id": job["town_id"],
        "station": job["station"],
        "sources": sources,
        "rules": rules,
        "rewrite": rewrite,
        "estimate": estimate,
    }


def town_jobs(jobs: list[dict]) -> list[dict]:
    towns: dict[str, dict] = {}
    for job in jobs:
        if job["town_id"] and job["town_id"] not in towns:
            towns[job["town_id"]] = prepare_town(job)
    return list(towns.values())


def source_meta(sources: list[dict]) -> list[dict]:
    return [{key: value for key, value in s.items() if key not in HIDDEN} | {"chars": len(s["text"])} for s in sources]


def base_record(job: dict, today: str, status: str) -> dict:
    return {
        "station_id": job["station"]["id"],
        "name_ja": job["station"]["name_ja"],
        "town": job["town_id"],
        "generated_on": today,
        "status": status,
        "model": None,
        "prompt_version": text_ai.PROMPT_VERSION,
        "notice": NOTICE,
        "sources": source_meta(job["sources"]),
        "review": review(job["station"], job["sources"]),
        "rule_timeline": job["rules"],
        "about": None,
        "timeline": [],
        "places": [],
        "glossary": [],
        "dropped": [],
    }


def town_name_en(source: dict) -> str | None:
    english = source.get("labels", {}).get(source["title"].split(" (")[0])
    return text_names.place_en(english) if english else None


def town_record(job: dict, today: str, status: str) -> dict:
    return {
        "town_id": job["id"],
        "name_ja": job["sources"][0]["title"],
        "name_en": town_name_en(job["sources"][0]),
        "generated_on": today,
        "status": status,
        "model": None,
        "prompt_version": text_ai.PROMPT_VERSION,
        "notice": NOTICE,
        "sources": source_meta(job["sources"]),
        "rule_timeline": job["rules"],
        "timeline": [],
        "highlights": [],
        "dropped": [],
    }


def unchanged(previous: dict | None, job: dict) -> bool:
    if not previous or previous.get("status") != "ai" or previous.get("prompt_version") != text_ai.PROMPT_VERSION:
        return False
    if any(str(item.get("reason", "")).startswith(LEFT_OUT) for item in previous.get("dropped", [])):
        return False
    old = [(s["title"], s["revision"]) for s in previous["sources"]]
    return old == [(s["title"], s["revision"]) for s in job["sources"]]


def pending(jobs: list[dict], towns: list[dict], out: Path) -> list[dict]:
    stations = [job for job in jobs if not unchanged(read_json(out / "stations" / f"{job['station']['id']}.json"), job)]
    return stations + [job for job in towns if not unchanged(read_json(out / "towns" / f"{job['id']}.json"), job)]


def translated(record: dict, ja: dict, en: dict, names: dict, sources: list[dict]) -> dict:
    problem = text_ai.translation_problem(ja, en)
    if problem:
        record["dropped"].append({"kind": "translation", "reason": f"{LEFT_OUT}: {problem}", "item": en})
        merged = text_ai.japanese_only(ja, sources)
    else:
        merged = text_ai.merge(ja, en, names, sources)
    record["dropped"] += merged.pop("translation_dropped")
    return record | {key: value for key, value in merged.items() if key in record}


def rewrite(job: dict, model, today: str, labels: dict[str, str] | None = None) -> dict:
    station = job["station"]
    if not job["sources"]:
        return base_record(job, today, "no-source")
    reply = model.complete(f"{station['id']}-ja", job["rewrite"])
    year = text_ai.opening_year(job["sources"], opened_year(station))
    named = article_station(station, job["sources"])
    ja, dropped = text_ai.validate(reply, job["sources"], bare_name(named), year, named["name_ja"])
    own = {named["name_ja"]: named["name_en"]} if named is not station and named["name_en"] else {}
    found = (labels or {}) | text_names.station_labels(station) | own
    names = text_names.table(text_ai.ja_texts(ja), job["sources"], found)
    en = model.complete(f"{station['id']}-en", text_ai.translate_request(ja, names))
    record = base_record(job, today, "ai") | {"model": text_ai.MODEL, "dropped": dropped}
    return translated(record, ja, en, names, job["sources"])


def rewrite_town(job: dict, model, today: str, labels: dict[str, str] | None = None) -> dict:
    reply = model.complete(f"{job['id']}-town-ja", job["rewrite"])
    ja, dropped = text_ai.validate(reply, job["sources"], timeline_max=text_ai.TOWN_TIMELINE_MAX)
    names = text_names.table(
        text_ai.ja_texts(ja), job["sources"], (labels or {}) | text_names.station_labels(job["station"])
    )
    en = model.complete(f"{job['id']}-town-en", text_ai.translate_request(ja, names))
    record = town_record(job, today, "ai") | {"model": text_ai.MODEL, "dropped": dropped}
    return translated(record, ja, en, names, job["sources"])


def read_json(path: Path) -> dict | None:
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else None


def write_json(path: Path, value: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def write_prompt(folder: Path, name: str, job: dict) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    request = job["rewrite"]
    text = f"# system\n{request['system']}\n\n# user\n{request['messages'][0]['content']}\n"
    (folder / f"{name}.txt").write_text(text, encoding="utf-8")


def write_prompts(folder: Path | None, jobs: list[dict], towns: list[dict]) -> None:
    if not folder:
        return
    for job in jobs:
        write_prompt(folder, job["station"]["id"], job)
    for job in towns:
        write_prompt(folder, f"town-{job['id']}", job)


def write_report(path: Path | None, text: str) -> None:
    if path:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
    else:
        print(text)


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


def town_row(job: dict, status: str) -> str:
    source = job["sources"][0]
    cost = job["estimate"]
    return (
        f"| {source['title']} ({job['id']}) | rev {source['revision']}, {len(source['text'])} chars "
        f"| {len(job['rules'])} | {cost['input_tokens']:,} | ${cost['usd']:.4f} | {status} |"
    )


def report(jobs: list[dict], statuses: list[str], shown: dict, mode: str, towns: tuple = ([], [])) -> str:
    town_jobs_, town_statuses = towns
    station_total = sum(job["estimate"]["usd"] for job in jobs)
    town_total = sum(job["estimate"]["usd"] for job in town_jobs_)
    station_average = station_total / len(jobs) if jobs else 0.0
    town_average = town_total / len(town_jobs_) if town_jobs_ else 0.0
    projected = station_average * shown["stations"] + town_average * shown["towns"]
    lines = [
        f"## Station text ({mode})",
        "",
        "| Station | Sources | Rule events | Era mismatches | Est. input tokens | Est. cost | Status | Review |",
        "| --- | --- | --- | --- | --- | --- | --- | --- |",
        *(report_row(job, status) for job, status in zip(jobs, statuses, strict=True)),
        "",
        "| Town | Source | Rule events | Est. input tokens | Est. cost | Status |",
        "| --- | --- | --- | --- | --- | --- |",
        *(town_row(job, status) for job, status in zip(town_jobs_, town_statuses, strict=True)),
        "",
        f"Estimated cost for these {len(jobs)} stations and {len(town_jobs_)} towns: "
        f"${station_total + town_total:.4f}.",
        f"Same averages over all {shown['stations']:,} shown stations in {shown['towns']:,} municipalities: "
        f"${projected:.2f} (estimate, not measured).",
    ]
    return "\n".join(lines) + "\n"


def shown_counts(data_dir: Path) -> dict:
    stations = shown_stations(data_dir)
    towns = {station.get("city_ja") or station["id"] for station in stations}
    return {"stations": len(stations), "towns": len(towns)}


def make_model(mode: str, replies: Path | None, save: Path | None = None):
    if mode == "live":
        return text_model.LiveModel(save=save)
    if mode == "replay":
        if replies is None:
            raise SystemExit("--replies is required with --mode replay")
        return text_model.ReplayModel(replies)
    return None


def process(job: dict, model, path: Path, kind: dict, settings: dict) -> str:
    previous = read_json(path)
    if model is not None and unchanged(previous, job):
        return corrected(previous, path, settings, "unchanged")
    if model is None:
        if previous and previous.get("status") == "ai":
            return corrected(previous, path, settings, "kept")
        record = kind["base"](job, settings["today"], "dry-run")
    else:
        record = kind["rewrite"](job, model, settings["today"], settings["labels"])
    return corrected(record, path, settings, record["status"], always=True)


def corrected(record: dict, path: Path, settings: dict, status: str, always: bool = False) -> str:
    changed, unmatched = text_fix.apply(record, settings["corrections"])
    settings["unmatched"] += unmatched
    translated = text_fix.translate(record, settings.get("english", {}))
    if changed or translated or always:
        write_json(path, record)
    return status


STATION_KIND = {"base": base_record, "rewrite": rewrite}
TOWN_KIND = {"base": town_record, "rewrite": rewrite_town}


def cached(request):
    store: dict[str, dict] = {}
    lock = threading.Lock()

    def fetch(url: str) -> dict:
        with lock:
            if url in store:
                return store[url]
        found = request(url)
        with lock:
            store[url] = found
        return found

    return fetch


PROGRESS_STEPS = 20


def counted(function, total: int, label: str):
    lock = threading.Lock()
    done = [0]
    every = max(total // PROGRESS_STEPS, 1)

    def call(item):
        result = function(item)
        with lock:
            done[0] += 1
            if done[0] % every == 0 or done[0] == total:
                print(f"{label}: {done[0]}/{total}", file=sys.stderr, flush=True)
        return result

    return call


def parallel(function, items: list, workers: int, label: str | None = None) -> list:
    if label:
        function = counted(function, len(items), label)
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(workers, 1)) as pool:
        return list(pool.map(function, items))


def guarded(function, errors: list[str], name) -> object:
    def call(item):
        try:
            return function(item)
        except Exception as error:
            errors.append(f"{name(item)}: {type(error).__name__}: {error}")
            return None

    return call


def report_notes(unmatched: list[str], errors: list[str], model) -> str:
    text = ""
    if unmatched:
        text += f"\nCorrections that matched nothing: {', '.join(sorted(set(unmatched)))}.\n"
    if errors:
        text += "\nErrors (these were skipped; run them again):\n" + "".join(f"- {error}\n" for error in sorted(errors))
    if model is not None:
        usage = model.usage
        text += f"\nMeasured usage: {usage['input_tokens']:,} input, {usage['output_tokens']:,} output tokens.\n"
    return text


def run_settings(args: argparse.Namespace) -> dict:
    return {
        "today": args.today,
        "labels": name_labels(args.data),
        "corrections": text_fix.load(args.out / "corrections.json"),
        "english": text_fix.load_english(args.out / "english.json"),
        "unmatched": [],
    }


def run(args: argparse.Namespace, request=None) -> int:
    fetch = cached(request or text_sources.request_json)
    errors: list[str] = []
    stations = pick(args.data, args.stations)
    prepared = parallel(
        guarded(lambda station: prepare(station, fetch), errors, lambda s: s["id"]), stations, args.workers, "sources"
    )
    jobs = [job for job in prepared if job is not None]
    towns = town_jobs(jobs)
    total = sum(job["estimate"]["usd"] for job in pending(jobs, towns, args.out))
    if args.mode == "live" and total > args.max_usd:
        raise SystemExit(f"estimated ${total:.2f} is above --max-usd {args.max_usd:.2f}")
    model = make_model(args.mode, args.replies, args.save_replies)
    settings = run_settings(args)

    def station_step(job: dict) -> str:
        return process(job, model, args.out / "stations" / f"{job['station']['id']}.json", STATION_KIND, settings)

    def town_step(job: dict) -> str:
        return process(job, model, args.out / "towns" / f"{job['id']}.json", TOWN_KIND, settings)

    statuses = parallel(guarded(station_step, errors, lambda job: job["station"]["id"]), jobs, args.workers, "stations")
    town_statuses = parallel(guarded(town_step, errors, lambda job: job["id"]), towns, args.workers, "towns")
    write_prompts(args.prompts, jobs, towns)
    text = report(
        jobs,
        [status or "error" for status in statuses],
        shown_counts(args.data),
        args.mode,
        (towns, [status or "error" for status in town_statuses]),
    )
    text += f"Estimated cost of the calls this run needs: ${total:.2f} (text that is current is not called again).\n"
    text += report_notes(settings["unmatched"], errors, model)
    write_report(args.report, text)
    return 0


def parse(argv: list[str] | None) -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--stations", nargs="*")
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--out", type=Path, default=Path("data/text"))
    parser.add_argument("--mode", choices=("dry-run", "replay", "live"), default="dry-run")
    parser.add_argument("--replies", type=Path)
    parser.add_argument("--save-replies", type=Path)
    parser.add_argument("--workers", type=int, default=1)
    parser.add_argument("--max-usd", type=float, default=0.5)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--prompts", type=Path)
    parser.add_argument("--today", default=datetime.datetime.now(datetime.UTC).date().isoformat())
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    return run(parse(argv))


if __name__ == "__main__":
    sys.exit(main())
