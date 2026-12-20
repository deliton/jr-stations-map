# Station text

One file per station in `stations/<Wikidata ID>.json`, written by `scripts/data/text_run.py`, never by hand. Japanese is the base text; English is translated from the Japanese, never written from the sources directly.

## License

Everything in this folder except this README is derived from Japanese Wikipedia articles and is licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.ja), not under the MIT license of the code. Each file lists its articles in `sources` with the article URL, the revision it was read at, the history page (the list of authors) and the license. Wherever the app shows this text it must show:

- the `notice` of the file (the text was summarized and rewritten, and translated from Japanese),
- a link to each source article (`url`) and its authors (`history_url`),
- the license name with a link (`license`, `license_url`).

The rest of the database (Wikidata, CC0) stays separate from this folder, so the CC BY-SA terms apply only to this text.

## How the text is made

1. **Sources.** For a station's Wikidata item, the Japanese Wikipedia article linked from it (sections 冒頭, 概要, 歴史, 年表, 駅周辺; at most 12,000 characters) and the 歴史 section of the article of the municipality the item is located in (P131; at most 6,000 characters). When that article is a ward with under 1,500 characters of history, the city above it is used if its history is longer. Notes, references and links sections are left out. Readings written in the articles as `漢字（かな）` are collected from the whole articles.
2. **Rules, no AI.** Dated lines of the 年表 form (`1888年（明治21年）11月1日：…`, `令和元年（2019年）…`, and month lines under a year, including `3月末`) become `rule_timeline`. A line the article wraps in the middle of a sentence is joined back. `era_ok` is `false` when the 和暦 in brackets does not convert to the same year; those lines are not passed to the AI as hints.
3. **Japanese rewrite (Claude Haiku 5.5, effort low).** The model reads only the sources and returns `about`, `timeline`, `places` and `glossary` in plain Japanese (だ・である調), each item with the exact sentences it is based on (`quote` or `quotes`) and the source they came from. Events of other companies start with the company's name.
4. **Checks.** An item is dropped, and listed in `dropped` with the reason, when:
   - a quote is not in that source, or is too short to be a sentence (a place may quote just its own name),
   - a year is not in the quote (or in the year heading above a month line),
   - a place or term is not named in its quotes,
   - at least 15% of the kanji, katakana, letters and digits of the rewritten text are not in its quotes (the station's own name excepted), which catches facts added from outside the quotes,
   - a text is empty or too long.
5. **Readings.** `reading` is only filled from a reading written in the articles. The AI never supplies one.
6. **English translation.** A second call sees only the checked Japanese text and a name table: English names from Wikidata (stations and lines whose Japanese name appears in the text, when the name is unique) and kana readings from the articles. Names with a reading are romanized by the model and checked against a modified Hepburn conversion of that reading. Any other Japanese name stays in Japanese script. An English text with a romanized word (one with a macron) that is not from the table is set to `null` and listed in `dropped`, and so is a romanized name that does not match its reading. `name_en` of a place is `null` when the place has no English name or reading in a source. The record is `rejected` when the translation has a different number of items or loses a year.

`status` is `dry-run` (sources and rules only, no AI call), `ai`, `rejected` or `no-source`. A station whose sources have the same revisions and whose `prompt_version` is current is not sent to the AI again.

What the checks cannot catch: a rewrite that uses the quote's own words but changes their meaning, a glossary entry whose quote uses the term without explaining it, and a romanized name without a macron that the model did not list. These need a person to read the output.

## Running

```sh
python3 scripts/data/text_run.py --stations Q590272 --mode dry-run --report build/text-report.md --prompts build/text-prompts
```

`--mode live` needs `ANTHROPIC_API_KEY` and stops before any call when the estimate is above `--max-usd`. On a pull request, the `text:sample` label runs the dry run on four sample stations and commits the result; `text:live` does the same with the AI, using the `ANTHROPIC_API_KEY` repository secret.
