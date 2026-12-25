import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path

from e2e_select import Change, matches, parse_changes

ROOT = Path(__file__).resolve().parents[2]
RULES = ROOT / "quality" / "areas.json"
NO_COMMIT = "0" * 40


def git(*args: str, run=subprocess.run) -> str:
    return run(["git", "-c", "core.quotepath=off", *args], cwd=ROOT, check=True, capture_output=True, text=True).stdout


def areas_of(path: str, rules: dict) -> set[str]:
    if matches(path, rules["common"]):
        return set()
    found = {name for name, patterns in rules["areas"].items() if matches(path, patterns)}
    return found or set(rules["areas"])


def affected(changes: list[Change] | None, rules: dict) -> dict[str, list[str]]:
    if changes is None:
        return {name: ["everything runs"] for name in rules["areas"]}
    reasons: dict[str, list[str]] = {name: [] for name in rules["areas"]}
    for change in changes:
        for name in areas_of(change.path, rules):
            reasons[name].append(change.path)
    return reasons


def changes_between(base: str, head: str) -> list[Change] | None:
    if not base or base == NO_COMMIT:
        return None
    try:
        return parse_changes(git("diff", "--name-status", "--find-renames", "-l0", f"{base}...{head}"))
    except subprocess.CalledProcessError as error:
        print(f"could not compare with {base}, everything runs: {error.stderr.strip()}", file=sys.stderr)
        return None


def key(listing: str, area: str, rules: dict) -> str:
    entries = [line for line in listing.splitlines() if area in areas_of(line.split("\t", 1)[1], rules)]
    return hashlib.sha256("\n".join(entries).encode()).hexdigest()[:40]


def listing_of(commit: str) -> str:
    try:
        git("cat-file", "-e", f"{commit}^{{commit}}")
    except subprocess.CalledProcessError:
        git("fetch", "--quiet", "--depth=1", "--filter=blob:none", "origin", commit)
    return git("ls-tree", "-r", commit)


def commit_key(commit: str, area: str = "ios") -> str:
    return key(listing_of(commit), area, json.loads(RULES.read_text(encoding="utf-8")))


def summary(reasons: dict[str, list[str]]) -> str:
    lines = ["### What this change can affect", ""]
    for name, paths in reasons.items():
        shown = ", ".join(f"`{path}`" for path in paths[:5])
        more = f" and {len(paths) - 5} more" if len(paths) > 5 else ""
        lines.append(f"- {name}: {shown + more if paths else 'nothing, its jobs are skipped'}")
    return "\n".join(lines) + "\n"


def append(path: str | None, text: str) -> None:
    print(text, end="")
    if path:
        with open(path, "a", encoding="utf-8") as handle:
            handle.write(text)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="command", required=True)
    choose = commands.add_parser("affected")
    choose.add_argument("--base", required=True)
    choose.add_argument("--head", default="HEAD")
    choose.add_argument("--github-output")
    choose.add_argument("--summary")
    name = commands.add_parser("key")
    name.add_argument("--commit", required=True)
    args = parser.parse_args(argv)
    if args.command == "key":
        print(commit_key(args.commit))
        return 0
    reasons = affected(changes_between(args.base, args.head), json.loads(RULES.read_text(encoding="utf-8")))
    append(args.github_output, "".join(f"{area}={'true' if paths else 'false'}\n" for area, paths in reasons.items()))
    append(args.summary, summary(reasons))
    return 0


if __name__ == "__main__":
    sys.exit(main())
