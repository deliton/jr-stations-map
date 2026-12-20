# Station text

One file per station in `stations/<Wikidata ID>.json`, written by `scripts/data/text_run.py`, never by hand. Japanese is the base text; English is translated from the Japanese, never written from the sources directly.

## License

Everything in this folder except this README is derived from Japanese Wikipedia articles and is licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.ja), not under the MIT license of the code. Each file lists its articles in `sources` with the article URL, the revision it was read at, the history page (the list of authors) and the license. Wherever the app shows this text it must show:

- the `notice` of the file (the text was summarized and rewritten, and translated from Japanese),
- a link to each source article (`url`) and its authors (`history_url`),
- the license name with a link (`license`, `license_url`).

The rest of the database (Wikidata, CC0) stays separate from this folder, so the CC BY-SA terms apply only to this text.

## How the text is made

1. **Sources.** For a station's Wikidata item, the Japanese Wikipedia article linked from it (sections 冒頭, 概要, 歴史, 年表, 駅周辺; at most 12,000 characters) and the article of the municipality the item is located in (P131, section 歴史 only; at most 6,000 characters). Notes, references and links sections are left out.
2. **Rules, no AI.** Dated lines of the 年表 form (`1888年（明治21年）11月1日：…`, `令和元年（2019年）…`, and month lines under a year) become `rule_timeline`. `era_ok` is `false` when the 和暦 in brackets does not convert to the same year; those lines are not passed to the AI as hints.
3. **Japanese rewrite (Claude Haiku 5.5, effort low).** The model reads only the sources and returns `about`, `timeline`, `places` and `glossary` in Japanese, each item with the exact sentence it is based on (`quote`) and the source it came from.
4. **Checks.** An item is dropped, and listed in `dropped` with the reason, when its quote is not in that source, its year is not in the quote (or in the year heading above a month line), a place or term is not named in its quote, or a text is empty or too long.
5. **English translation.** A second call sees only the checked Japanese text. The record is `rejected` when the translation has a different number of items or loses a year.

`status` is `dry-run` (sources and rules only, no AI call), `ai`, `rejected` or `no-source`. A station whose sources have the same revisions as last time is not sent to the AI again.

## Running

```sh
python3 scripts/data/text_run.py --stations Q590272 --mode dry-run --report build/text-report.md --prompts build/text-prompts
```

`--mode live` needs `ANTHROPIC_API_KEY` and stops before any call when the estimate is above `--max-usd`. On a pull request, the `text:sample` label runs the dry run on four sample stations and commits the result; `text:live` does the same with the AI, using the `ANTHROPIC_API_KEY` secret of the `anthropic-pr` environment. A live run on `main` uses the `anthropic` environment instead, which only `main` can use, so no other branch, pull request or workflow can read the production key. The `anthropic-pr` key is a separate key with a low monthly spend limit in the Anthropic Console.
