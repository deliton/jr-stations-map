import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONFIG = ROOT / "quality" / "config.json"


def percent(covered: int, executable: int) -> float:
    return 100.0 if executable == 0 else round(100.0 * covered / executable, 2)


def relative(path: str, repo_root: str) -> str:
    root = repo_root.rstrip("/") + "/"
    return path[len(root) :] if path.startswith(root) else path


def from_xccov(report: dict, target: str, repo_root: str) -> dict:
    matching = [t for t in report.get("targets", []) if t.get("name") == target]
    if not matching:
        names = ", ".join(t.get("name", "?") for t in report.get("targets", []))
        raise SystemExit(f"error: coverage target {target} not in report (found: {names or 'none'})")
    files = {}
    for entry in matching[0].get("files", []):
        files[relative(entry["path"], repo_root)] = {
            "covered": int(entry["coveredLines"]),
            "executable": int(entry["executableLines"]),
        }
    return {"target": target, "files": files}


def uncovered_lines(xcresult: str, path: str, run=subprocess.run) -> list[int]:
    result = run(
        ["xcrun", "xccov", "view", "--archive", "--file", path, "--json", xcresult],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        print(f"could not read line coverage of {path}: {result.stderr.strip()}")
        return []
    found = json.loads(result.stdout)
    lines = found.get(path) or next(iter(found.values()), []) if isinstance(found, dict) else found
    return sorted(line["line"] for line in lines if line.get("isExecutable") and not_run(line))


def not_run(line: dict) -> bool:
    parts = line.get("subranges") or []
    return line.get("executionCount") == 0 or any(part.get("executionCount") == 0 for part in parts)


def with_uncovered(data: dict, report: dict, repo_root: str, xcresult: str, run=subprocess.run) -> dict:
    sources = {
        relative(entry["path"], repo_root): entry["path"]
        for target in report.get("targets", [])
        if target.get("name") == data["target"]
        for entry in target.get("files", [])
    }
    for path, entry in data["files"].items():
        if entry["covered"] < entry["executable"]:
            entry["uncovered"] = uncovered_lines(xcresult, sources[path], run)
    return data


def totals(data: dict) -> tuple[int, int]:
    covered = sum(f["covered"] for f in data["files"].values())
    executable = sum(f["executable"] for f in data["files"].values())
    return covered, executable


def file_percent(data: dict, path: str) -> float:
    entry = data["files"][path]
    return percent(entry["covered"], entry["executable"])


def floor_errors(current: dict, changed: list[str], rules: dict, lines: list[str]) -> list[str]:
    errors = []
    total = percent(*totals(current))
    lines.append(f"total {total:.2f}% (minimum {rules['minTotalPercent']}%)")
    if not current["files"]:
        errors.append("coverage report has no files for the app target")
    if total < rules["minTotalPercent"]:
        errors.append(f"total coverage {total:.2f}% is below {rules['minTotalPercent']}%")
    for path in sorted(p for p in changed if p in current["files"]):
        value = file_percent(current, path)
        missing = current["files"][path].get("uncovered")
        detail = f", uncovered lines {', '.join(map(str, missing))}" if missing else ""
        lines.append(f"changed {path}: {value:.2f}% (minimum {rules['minChangedFilePercent']}%{detail})")
        if value < rules["minChangedFilePercent"]:
            errors.append(f"{path} is {value:.2f}% covered, below {rules['minChangedFilePercent']}%")
    return errors


def drop_errors(current: dict, baseline: dict, rules: dict, lines: list[str]) -> list[str]:
    if not baseline["files"]:
        lines.append("baseline: base commit has no coverage data")
        return []
    errors = []
    allowed = rules["maxDropPercentPoints"]
    total = percent(*totals(current))
    base_total = percent(*totals(baseline))
    lines.append(f"baseline total {base_total:.2f}%")
    if total < base_total - allowed:
        errors.append(f"total coverage dropped from {base_total:.2f}% to {total:.2f}%")
    for path in sorted(p for p in baseline["files"] if p in current["files"]):
        before = file_percent(baseline, path)
        after = file_percent(current, path)
        if after < before - allowed:
            errors.append(f"{path} coverage dropped from {before:.2f}% to {after:.2f}%")
    return errors


def evaluate(current: dict, baseline: dict | None, changed: list[str], rules: dict) -> tuple[list[str], list[str]]:
    lines: list[str] = []
    errors = floor_errors(current, changed, rules, lines)
    if baseline is None:
        lines.append("baseline: none given")
    else:
        errors += drop_errors(current, baseline, rules, lines)
    return errors, lines


def renamed_paths(listing: str) -> dict[str, str]:
    rows = [line.split("\t") for line in listing.splitlines() if line.startswith("R")]
    return {old: new for _, old, new in rows}


def follow_renames(baseline: dict, renames: dict[str, str]) -> dict:
    return baseline | {"files": {renames.get(path, path): entry for path, entry in baseline["files"].items()}}


def load(path: str | None) -> dict | None:
    if path is None:
        return None
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    return data if data.get("files") is not None else None


def extract(args: argparse.Namespace) -> int:
    raw = subprocess.run(
        ["xcrun", "xccov", "view", "--report", "--json", args.xcresult],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    report = json.loads(raw)
    data = from_xccov(report, args.target, args.repo_root)
    data = with_uncovered(data, report, args.repo_root, args.xcresult)
    Path(args.out).write_text(json.dumps(data, indent=2, sort_keys=True), encoding="utf-8")
    print(f"wrote {len(data['files'])} files to {args.out}")
    return 0


def check(args: argparse.Namespace) -> int:
    rules = json.loads(Path(args.config).read_text(encoding="utf-8"))["coverage"]
    current = load(args.current)
    if current is None:
        raise SystemExit(f"error: {args.current} has no coverage data")
    baseline = load(args.baseline) if args.baseline else None
    if baseline and args.renamed_files:
        baseline = follow_renames(baseline, renamed_paths(Path(args.renamed_files).read_text(encoding="utf-8")))
    changed = []
    if args.changed_files:
        changed = [line.strip() for line in Path(args.changed_files).read_text().splitlines() if line.strip()]
    errors, lines = evaluate(current, baseline, changed, rules)
    report = ["### Coverage", ""] + [f"- {line}" for line in lines]
    report += [""] + [f"- **FAIL** {error}" for error in errors] if errors else ["", "- pass"]
    text = "\n".join(report) + "\n"
    print(text)
    if args.summary:
        with open(args.summary, "a", encoding="utf-8") as handle:
            handle.write(text)
    return 1 if errors else 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="command", required=True)
    ext = sub.add_parser("extract")
    ext.add_argument("--xcresult", required=True)
    ext.add_argument("--out", required=True)
    ext.add_argument("--target", default="JRStationsMap.app")
    ext.add_argument("--repo-root", default=str(ROOT))
    chk = sub.add_parser("check")
    chk.add_argument("--current", required=True)
    chk.add_argument("--baseline")
    chk.add_argument("--changed-files")
    chk.add_argument("--renamed-files")
    chk.add_argument("--config", default=str(CONFIG))
    chk.add_argument("--summary")
    args = parser.parse_args(argv)
    return extract(args) if args.command == "extract" else check(args)


if __name__ == "__main__":
    sys.exit(main())
