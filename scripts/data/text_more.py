import argparse
import collections
import datetime
import json
import sys
from pathlib import Path

import place_text
import text_ai
import text_fix
import text_model
import text_names
import text_run
import text_sections
import text_sources
import text_story

PARTS = ("stations", "towns", "places")
STORY_OUTPUT = 2500
STORY_TRANSLATION = (1500, 1500)
TITLES_OUTPUT = 300
TITLES_TRANSLATION = (800, 300)
ITEM_OUTPUT = 150
PLACE_OUTPUT = 1500
PLACE_TRANSLATION = (1200, 1000)
BUDGET = "skipped: --max-usd reached by the measured usage, run again later"
STALE = "skipped: the text file is older than the article, run the station text first"


def call_cost(request: dict, output: int, translation: tuple[int, int] = (0, 0)) -> dict:
    input_tokens = text_model.estimate_input_tokens(request) + translation[0]
    output_tokens = output + translation[1]
    return {
        "input_tokens": input_tokens,
        "output_tokens": output_tokens,
        "usd": text_model.cost(input_tokens, output_tokens),
    }


def total(costs: list[dict]) -> dict:
    return {key: sum(cost[key] for cost in costs) for key in ("input_tokens", "output_tokens", "usd")}


def revisions(sources: list[dict]) -> list[list]:
    return [[source["title"], source["revision"]] for source in sources]


def own_source(sources: list[dict], source_id: str) -> list[dict]:
    return [source for source in sources if source["id"] == source_id]


def labels_for(station: dict, labels: dict[str, str]) -> dict[str, str]:
    return labels | text_names.station_labels(station)


def retranslation(record: dict, sources: list[dict], labels: dict[str, str]) -> dict | None:
    if record.get("retranslated") == text_story.RETRANSLATE_VERSION:
        return None
    shorts = text_story.short_labels(labels)
    items = text_story.missing_items(record, shorts)
    if not items:
        return None
    texts = [ja for _, _, ja in items]
    names = text_story.name_table(texts, sources, labels)
    reasons = text_story.rejected_reasons(record) + text_story.retry_reasons(items, shorts)
    request = text_story.list_translate_request(texts, names, reasons)
    return {"items": items, "texts": texts, "names": names, "request": request}


def station_job(station: dict, settings: dict, fetch) -> dict | None:
    path = settings["out"] / "stations" / f"{station['id']}.json"
    record = text_run.read_json(path)
    if not record or record.get("status") != "ai":
        return None
    sources = text_sources.collect(station["id"], fetch)
    job = {"kind": "station", "id": station["id"], "path": path, "record": record, "sources": sources, "costs": []}
    if revisions(own_source(sources, "S1")) != revisions(own_source(record["sources"], "S1")):
        return job | {"stale": True}
    labels = labels_for(station, settings["labels"])
    job |= {"station": station, "labels": labels, "kana": text_story.station_reading(record["name_ja"], sources)}
    job["story"] = story_plan(station, record, sources)
    job["retranslate"] = retranslation(record, own_source(sources, "S1"), labels)
    return with_costs(job)


def story_plan(station: dict, record: dict, sources: list[dict]) -> dict | None:
    story = record.get("story") or {}
    today = (story.get("today") or {}).get("ja") or ""
    current = story.get("version") == text_story.STORY_VERSION and story.get("revisions") == revisions(sources)
    if current and not text_story.ADDRESS.search(today):
        return None
    named = text_run.article_station(station, own_source(sources, "S1"))
    return {"named": named, "request": text_story.story_request(named["name_ja"], sources, record["glossary"])}


def with_costs(job: dict) -> dict:
    costs = []
    if job.get("story"):
        costs.append(call_cost(job["story"]["request"], STORY_OUTPUT, STORY_TRANSLATION))
    if job.get("titles"):
        costs.append(call_cost(job["titles"]["request"], TITLES_OUTPUT, TITLES_TRANSLATION))
    if job.get("retranslate"):
        costs.append(call_cost(job["retranslate"]["request"], ITEM_OUTPUT * len(job["retranslate"]["items"])))
    if job.get("place"):
        costs.append(call_cost(job["place"], PLACE_OUTPUT, PLACE_TRANSLATION))
    return job | {"costs": costs}


def town_source(record: dict, fetch) -> list[dict]:
    title = record["sources"][0]["title"]
    page = text_sources.article(title, fetch)
    found = text_sources.source("S2", page, text_sections.AREA_SECTIONS, text_sources.AREA_LIMIT) if page else None
    return [found] if found else []


def town_job(path: Path, settings: dict, fetch) -> dict | None:
    record = text_run.read_json(path)
    if not record or record.get("status") != "ai":
        return None
    sources = town_source(record, fetch)
    job = {"kind": "town", "id": record["town_id"], "path": path, "record": record, "sources": sources, "costs": []}
    if revisions(sources) != revisions(record["sources"]):
        return job | {"stale": True}
    labels = settings["labels"]
    titles = None
    if record["highlights"] and record.get("titles_version") != text_story.TITLES_VERSION:
        titles = {"request": text_story.titles_request(record["highlights"])}
    return with_costs(job | {"labels": labels, "titles": titles, "retranslate": retranslation(record, sources, labels)})


def place_job(place: dict, settings: dict, fetch) -> dict | None:
    sources = place_text.collect(place["id"], fetch)
    if not sources:
        return None
    path = settings["out"] / "places" / f"{place['id']}.json"
    previous = text_run.read_json(path)
    job = {"kind": "place", "id": place["id"], "path": path, "record": previous, "sources": sources, "costs": []}
    labels = settings["labels"] | place_text.labels_for(place)
    if unchanged_place(previous, sources):
        return with_costs(job | {"retranslate": retranslation(previous, sources, labels)})
    return with_costs(
        job | {"item": place, "labels": labels, "place": place_text.place_request(place["name_ja"], sources)}
    )


def unchanged_place(previous: dict | None, sources: list[dict]) -> bool:
    if not previous or previous.get("status") != "ai" or previous.get("prompt_version") != place_text.PLACE_VERSION:
        return False
    return revisions(previous["sources"]) == revisions(sources)


def apply_retranslation(record: dict, plan: dict, model, settings: dict, sources: list[dict]) -> None:
    reply = model.complete(f"{record_id(record)}-retranslate", plan["request"])
    english = text_story.checked_list(plan["texts"], reply, plan["names"], sources, record.setdefault("dropped", []))
    for (item, key, ja), text in zip(plan["items"], english, strict=True):
        previous = item.get(key)
        if text or not previous or text_story.english_problem(ja, previous):
            item[key] = text
    record["retranslated"] = text_story.RETRANSLATE_VERSION
    record["generated_on"] = settings["today"]


def save(path: Path, record: dict, settings: dict) -> None:
    text_fix.translate(record, settings.get("english", {}))
    text_run.write_json(path, record)


def record_id(record: dict) -> str:
    return record.get("station_id") or record.get("town_id") or record.get("place_id") or "record"


def apply_story(job: dict, model, settings: dict) -> None:
    record, sources, plan = job["record"], job["sources"], job["story"]
    named = plan["named"]
    known = [term["term_ja"] for term in record["glossary"]]
    checker = text_story.StoryChecker(sources, text_run.bare_name(named), named["name_ja"], known)
    reply = model.complete(f"{job['id']}-story", plan["request"])
    story, dropped = text_story.validate_story(reply, checker, text_story.room_for(record["glossary"]))
    own = {named["name_ja"]: named["name_en"]} if named is not job["station"] and named["name_en"] else {}
    names = text_story.name_table(text_story.story_texts(story), sources, job["labels"] | own)
    en = model.complete(f"{job['id']}-story-en", text_story.story_translate_request(story, names))
    problem = text_story.story_problem(story, en)
    if problem:
        dropped.append({"kind": "translation", "reason": f"{text_run.LEFT_OUT}: {problem}", "item": en})
        en = None
    merged = text_story.merge_story(story, en, names, sources)
    dropped += merged.pop("translation_dropped")
    record["story"] = merged | {
        "version": text_story.STORY_VERSION,
        "model": text_ai.MODEL,
        "revisions": revisions(sources),
        "extra_sources": text_run.source_meta(own_source(sources, text_ai.TOWN)),
        "dropped": dropped,
    }
    record["generated_on"] = settings["today"]


def station_step(job: dict, model, settings: dict) -> str:
    record = job["record"]
    if job.get("kana") and record.get("kana") != job["kana"]:
        record["kana"] = job["kana"]
    if model is not None and job.get("story"):
        apply_story(job, model, settings)
    if model is not None and job.get("retranslate"):
        apply_retranslation(record, job["retranslate"], model, settings, own_source(job["sources"], "S1"))
    save(job["path"], record, settings)
    return outcome(job, model)


def town_step(job: dict, model, settings: dict) -> str:
    record = job["record"]
    if model is not None and job.get("titles"):
        apply_titles(job, model, settings)
    if model is not None and job.get("retranslate"):
        apply_retranslation(record, job["retranslate"], model, settings, job["sources"])
    if model is not None and job["costs"]:
        save(job["path"], record, settings)
    return outcome(job, model)


def apply_titles(job: dict, model, settings: dict) -> None:
    record = job["record"]
    reply = model.complete(f"{job['id']}-titles", job["titles"]["request"])
    titles, dropped = text_story.checked_titles(record["highlights"], reply.get("titles", []))
    kept = [title for title in titles if title]
    english = iter([])
    if kept:
        names = text_story.name_table(kept, job["sources"], job["labels"])
        en = model.complete(f"{job['id']}-titles-en", text_story.list_translate_request(kept, names, headings=True))
        english = iter(text_story.checked_list(kept, en, names, job["sources"]))
    for item, title in zip(record["highlights"], titles, strict=True):
        item["title_ja"] = title
        item["title_en"] = next(english) if title else None
    record["titles_version"] = text_story.TITLES_VERSION
    record["titles_dropped"] = dropped
    record["generated_on"] = settings["today"]


def place_step(job: dict, model, settings: dict) -> str:
    if model is None or not job["costs"]:
        return outcome(job, model)
    if job.get("retranslate"):
        apply_retranslation(job["record"], job["retranslate"], model, settings, job["sources"])
        save(job["path"], job["record"], settings)
        return outcome(job, model)
    place, sources = job["item"], job["sources"]
    reply = model.complete(f"{place['id']}-place", job["place"])
    history, dropped = place_text.validate(reply, sources, place["name_ja"])
    english: list[str | None] = []
    if history:
        names = place_text.names_for(history, sources, job["labels"])
        texts = [item["text"] for item in history]
        en = model.complete(f"{place['id']}-place-en", text_story.list_translate_request(texts, names))
        english = text_story.checked_list(texts, en, names, sources, dropped)
    save(job["path"], place_record(place, sources, place_text.merged(history, english), dropped, settings), settings)
    return outcome(job, model)


def place_record(place: dict, sources: list[dict], history: list[dict], dropped: list[dict], settings: dict) -> dict:
    return {
        "place_id": place["id"],
        "name_ja": place["name_ja"],
        "generated_on": settings["today"],
        "status": "ai",
        "model": text_ai.MODEL,
        "prompt_version": place_text.PLACE_VERSION,
        "notice": text_run.NOTICE,
        "sources": text_run.source_meta(sources),
        "history": history,
        "dropped": dropped,
    }


def outcome(job: dict, model) -> str:
    if job.get("stale"):
        return STALE
    if not job["costs"]:
        return "unchanged"
    return "dry-run" if model is None else "ai"


def spent(model) -> float:
    if model is None:
        return 0.0
    return text_model.cost(model.usage["input_tokens"], model.usage["output_tokens"])


class BudgetReached(RuntimeError):
    pass


class Budget:
    def __init__(self, model, limit: float) -> None:
        self.model = model
        self.limit = limit

    @property
    def usage(self) -> dict:
        return self.model.usage

    def complete(self, name: str, request: dict) -> dict:
        if spent(self.model) >= self.limit:
            raise BudgetReached(name)
        return self.model.complete(name, request)


STEPS = {"station": station_step, "town": town_step, "place": place_step}


def plan(args: argparse.Namespace, settings: dict, fetch, errors: list[str]) -> list[dict]:
    makers = []
    if "stations" in args.parts:
        makers += [(station_job, station, station["id"]) for station in text_run.pick(args.data, args.stations)]
    if "towns" in args.parts:
        makers += [(town_job, path, path.stem) for path in town_paths(args)]
    if "places" in args.parts:
        makers += [(place_job, place, place["id"]) for place in pick_places(args.data, place_filter(args))]

    def make(entry: tuple) -> dict | None:
        maker, item, _ = entry
        return maker(item, settings, fetch)

    made = text_run.parallel(text_run.guarded(make, errors, lambda entry: entry[2]), makers, args.workers, "sources")
    return [job for job in made if job is not None]


def town_paths(args: argparse.Namespace) -> list[Path]:
    paths = sorted((args.out / "towns").glob("*.json"))
    if not args.stations:
        return paths
    records = [text_run.read_json(args.out / "stations" / f"{qid}.json") or {} for qid in args.stations]
    wanted = {record.get("town") for record in records}
    return [path for path in paths if path.stem in wanted]


def place_filter(args: argparse.Namespace) -> list[str] | None:
    if args.place_ids or not args.stations:
        return args.place_ids
    links = text_run.optional_json(args.data / "station_places.json")
    wanted = set(args.stations)
    return sorted({link["place_id"] for link in links if link["station_id"] in wanted})


def pick_places(data_dir: Path, ids: list[str] | None) -> list[dict]:
    places = json.loads((data_dir / "places.json").read_text(encoding="utf-8"))
    by_qid: dict[str, dict] = {}
    wanted = None if ids is None else set(ids)
    for place in places:
        if place.get("qid") and (wanted is None or {place["id"], place["qid"]} & wanted):
            by_qid.setdefault(place["qid"], place | {"id": place["qid"]})
    return list(by_qid.values())


def summary_row(kind: str, chosen: list[tuple[dict, str | None]]) -> str:
    cost = total([cost for job, _ in chosen for cost in job["costs"]])
    calls = sum(len(job["costs"]) for job, _ in chosen)
    counts = collections.Counter(status or "error" for _, status in chosen)
    states = ", ".join(f"{name} {count}" for name, count in sorted(counts.items()))
    return (
        f"| {kind} | {len(chosen)} | {calls} | {cost['input_tokens']:,} | {cost['output_tokens']:,} "
        f"| ${cost['usd']:.2f} | {states} |"
    )


def summary(jobs: list[dict], statuses: list[str | None]) -> list[str]:
    paired = list(zip(jobs, statuses, strict=True))
    groups = {kind: [pair for pair in paired if pair[0]["kind"] == kind] for kind in ("station", "town", "place")}
    return [summary_row(kind, chosen) for kind, chosen in groups.items() if chosen]


def report(jobs: list[dict], statuses: list[str | None], mode: str, model, errors: list[str]) -> str:
    cost = total([cost for job in jobs for cost in job["costs"]])
    lines = [
        f"## More station text ({mode})",
        "",
        "| Kind | Files | Calls | Est. input tokens | Est. output tokens | Est. cost | Status |",
        "| --- | --- | --- | --- | --- | --- | --- |",
        *summary(jobs, statuses),
        "",
        f"Estimated cost of the calls this run needs: ${cost['usd']:.2f} (estimate, not measured).",
    ]
    text = "\n".join(lines) + "\n"
    return text + text_run.report_notes([], errors, model)


def run(args: argparse.Namespace, request=None) -> int:
    fetch = text_run.cached(request or text_sources.request_json)
    errors: list[str] = []
    settings = {
        "out": args.out,
        "today": args.today,
        "labels": text_run.name_labels(args.data),
        "english": text_fix.load_english(args.out / "english.json"),
    }
    jobs = plan(args, settings, fetch, errors)
    estimate = total([cost for job in jobs for cost in job["costs"]])
    if args.mode == "live" and estimate["usd"] > args.max_usd:
        raise SystemExit(f"estimated ${estimate['usd']:.2f} is above --max-usd {args.max_usd:.2f}")
    model = text_run.make_model(args.mode, args.replies, args.save_replies)

    budget = Budget(model, args.max_usd) if model is not None else None

    def step(job: dict) -> str:
        try:
            return STEPS[job["kind"]](job, budget, settings)
        except BudgetReached:
            return BUDGET

    statuses = text_run.parallel(text_run.guarded(step, errors, lambda job: job["id"]), jobs, args.workers, "text")
    text = report(jobs, statuses, args.mode, model, errors)
    text_run.write_report(args.report, text)
    return 0


def parse(argv: list[str] | None) -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--parts", nargs="+", choices=PARTS, default=list(PARTS))
    parser.add_argument("--stations", nargs="*")
    parser.add_argument("--place-ids", nargs="*")
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--out", type=Path, default=Path("data/text"))
    parser.add_argument("--mode", choices=("dry-run", "replay", "live"), default="dry-run")
    parser.add_argument("--replies", type=Path)
    parser.add_argument("--save-replies", type=Path)
    parser.add_argument("--workers", type=int, default=1)
    parser.add_argument("--max-usd", type=float, default=0.5)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--today", default=datetime.datetime.now(datetime.UTC).date().isoformat())
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    return run(parse(argv))


if __name__ == "__main__":
    sys.exit(main())
