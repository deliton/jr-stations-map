import argparse
import hashlib
import json
import sys
from pathlib import Path

import build_db
import dataset


def manifest(data_dir: Path, database: Path) -> dict:
    meta = dataset.read(data_dir, "meta", {})
    fetched_on = meta["fetched_on"]
    content = database.read_bytes()
    tag = "data-" + fetched_on.replace("-", ".")
    return {
        "tag": tag,
        "schema_version": build_db.SCHEMA_VERSION,
        "fetched_on": fetched_on,
        "asset": "jr-stations.sqlite",
        "size": len(content),
        "sha256": hashlib.sha256(content).hexdigest(),
        "stations": len(dataset.read(data_dir, "stations", [])),
        "attribution": dataset.ATTRIBUTION,
    }


def release_notes(content: dict) -> str:
    return "\n".join(
        [
            f"Station database built from the sources fetched on {content['fetched_on']}.",
            "",
            f"- stations: {content['stations']}",
            f"- schema version: {content['schema_version']}",
            f"- sha256: `{content['sha256']}`",
            "",
            content["attribution"],
            "",
        ]
    )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--data", type=Path, default=Path("data"))
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(argv)
    content = manifest(args.data, args.database)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(content, indent=1) + "\n", encoding="utf-8")
    args.out.with_name("release-notes.md").write_text(release_notes(content), encoding="utf-8")
    print(json.dumps(content, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
