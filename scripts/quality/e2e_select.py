import argparse
import json
import re
import subprocess
import sys
from dataclasses import dataclass, field
from functools import cache
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_MAP = ROOT / "quality" / "e2e-map.json"
MOVED_AWAY = "R"


@cache
def glob_to_regex(pattern: str) -> re.Pattern:
    out = []
    i = 0
    while i < len(pattern):
        if pattern.startswith("**/", i):
            out.append("(?:.*/)?")
            i += 3
        elif pattern.startswith("**", i):
            out.append(".*")
            i += 2
        elif pattern[i] == "*":
            out.append("[^/]*")
            i += 1
        elif pattern[i] == "?":
            out.append("[^/]")
            i += 1
        else:
            out.append(re.escape(pattern[i]))
            i += 1
    return re.compile("^" + "".join(out) + "$")


def matches(path: str, patterns: list[str]) -> bool:
    return any(glob_to_regex(p).match(path) for p in patterns)


@dataclass
class Change:
    status: str
    path: str


@dataclass
class Selection:
    mode: str = "none"
    tests: set[str] = field(default_factory=set)
    reasons: list[str] = field(default_factory=list)
    unmapped: list[str] = field(default_factory=list)

    def only_testing(self, target: str) -> list[str]:
        if self.mode != "selected":
            return []
        return [f"{target}/{name}" for name in sorted(self.tests)]

    def as_dict(self, target: str) -> dict:
        return {
            "mode": self.mode,
            "onlyTesting": self.only_testing(target),
            "reasons": self.reasons,
            "unmapped": self.unmapped,
        }


def ui_test_class(path: str, mapping: dict) -> str | None:
    ui_dir = mapping["uiTestDir"].rstrip("/") + "/"
    if not path.startswith(ui_dir) or not path.endswith(".swift"):
        return None
    if matches(path, mapping.get("uiTestSupport", [])):
        return None
    return Path(path).stem


def features_for(path: str, mapping: dict) -> list[str]:
    return [name for name, feature in mapping["features"].items() if matches(path, feature["sources"])]


def classify(change: Change, mapping: dict) -> tuple[str, list[str]]:
    path = change.path
    if matches(path, mapping["fullSuite"]):
        return "full", []
    test_class = ui_test_class(path, mapping)
    if test_class is not None:
        return ("deleted-test", []) if change.status in ("D", MOVED_AWAY) else ("test", [test_class])
    feature_names = features_for(path, mapping)
    if feature_names:
        return "feature", feature_names
    if matches(path, mapping["noUiImpact"]):
        return "ignored", []
    return "unmapped", []


def record(selection: Selection, change: Change, mapping: dict) -> bool:
    kind, values = classify(change, mapping)
    if kind == "full":
        selection.reasons.append(f"{change.path}: full-suite trigger")
        return True
    if kind == "test":
        selection.tests.update(values)
        selection.reasons.append(f"{change.path}: changed UI test {values[0]}")
    elif kind == "feature":
        for name in values:
            selection.tests.update(mapping["features"][name]["uiTests"])
        selection.reasons.append(f"{change.path}: feature {', '.join(values)}")
    elif kind == "unmapped" and change.status == MOVED_AWAY:
        selection.reasons.append(f"{change.path}: moved, its new path decides")
    elif kind == "unmapped":
        selection.unmapped.append(change.path)
    return False


def select(changes: list[Change], mapping: dict, force_full: bool = False) -> Selection:
    selection = Selection()
    if force_full:
        selection.mode = "full"
        selection.reasons.append("full suite requested")
        return selection
    needs_full = False
    for change in changes:
        needs_full = record(selection, change, mapping) or needs_full
    if selection.unmapped:
        selection.mode = "error"
    elif needs_full:
        selection.mode = "full"
    elif selection.tests:
        selection.mode = "selected"
    return selection


def declared_test_class(path: Path) -> str | None:
    found = re.search(r"\bclass\s+(\w+)\s*:\s*XCTestCase\b", path.read_text(encoding="utf-8"))
    return found.group(1) if found else None


def feature_errors(files: list[str], mapping: dict) -> tuple[list[str], dict[str, list[str]]]:
    errors = []
    owners: dict[str, list[str]] = {}
    for name, feature in mapping["features"].items():
        if not any(matches(f, feature["sources"]) for f in files):
            errors.append(f"feature {name}: no file matches its sources")
        if not feature["uiTests"]:
            errors.append(f"feature {name}: lists no UI tests")
        for test in feature["uiTests"]:
            owners.setdefault(test, []).append(name)
    return errors, owners


def test_file_errors(files: list[str], mapping: dict, root: Path) -> tuple[list[str], dict[str, str]]:
    errors = []
    test_files = {}
    for f in files:
        test_class = ui_test_class(f, mapping)
        if test_class is None:
            continue
        test_files[test_class] = f
        if declared_test_class(root / f) != test_class:
            errors.append(f"{f} must declare class {test_class}: XCTestCase")
    return errors, test_files


def ownership_errors(owners: dict[str, list[str]], test_files: dict[str, str], mapping: dict) -> list[str]:
    errors = []
    for test, feature_names in owners.items():
        if test not in test_files:
            errors.append(f"UI test {test} is mapped but {mapping['uiTestDir']}/{test}.swift does not exist")
        if len(feature_names) > 1:
            errors.append(f"UI test {test} belongs to more than one feature: {', '.join(feature_names)}")
    for test, path in test_files.items():
        if test not in owners:
            errors.append(f"{path} is not listed under any feature in quality/e2e-map.json")
    return errors


def validate(files: list[str], mapping: dict, root: Path) -> list[str]:
    unclassified = [f for f in files if classify(Change("M", f), mapping)[0] == "unmapped"]
    errors = [f"{f} is not covered by quality/e2e-map.json" for f in unclassified]
    mapped_errors, owners = feature_errors(files, mapping)
    file_errors, test_files = test_file_errors(files, mapping, root)
    return errors + mapped_errors + file_errors + ownership_errors(owners, test_files, mapping)


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, check=True, capture_output=True, text=True).stdout


def parse_changes(listing: str) -> list[Change]:
    changes = []
    for line in listing.splitlines():
        status, *paths = line.split("\t")
        if status[0] == MOVED_AWAY:
            changes += [Change(MOVED_AWAY, paths[0]), Change("A", paths[1])]
        else:
            changes.append(Change(status[0], paths[0]))
    return changes


def changed_files(base: str, head: str) -> list[Change]:
    return parse_changes(git("diff", "--name-status", "--find-renames", "-l0", f"{base}...{head}"))


def tracked_files() -> list[str]:
    return [f for f in git("ls-files").splitlines() if f]


def write_outputs(result: dict, github_output: str | None) -> None:
    if not github_output:
        return
    with open(github_output, "a", encoding="utf-8") as handle:
        handle.write(f"mode={result['mode']}\n")
        handle.write(f"only_testing={' '.join(result['onlyTesting'])}\n")


def summary(result: dict) -> str:
    lines = [f"### UI test selection: {result['mode']}", ""]
    lines += [f"- `{t}`" for t in result["onlyTesting"]]
    lines += ["", "Why:"] + [f"- {r}" for r in result["reasons"]] if result["reasons"] else []
    lines += ["", "Unmapped files:"] + [f"- {u}" for u in result["unmapped"]] if result["unmapped"] else []
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--map", default=str(DEFAULT_MAP))
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("validate")
    sel = sub.add_parser("select")
    sel.add_argument("--base", required=True)
    sel.add_argument("--head", default="HEAD")
    sel.add_argument("--full", action="store_true")
    sel.add_argument("--github-output")
    sel.add_argument("--summary")
    args = parser.parse_args(argv)
    mapping = json.loads(Path(args.map).read_text(encoding="utf-8"))

    if args.command == "validate":
        errors = validate(tracked_files(), mapping, ROOT)
        for error in errors:
            print(f"error: {error}", file=sys.stderr)
        print("e2e map valid" if not errors else f"{len(errors)} e2e map error(s)")
        return 1 if errors else 0

    selection = select(changed_files(args.base, args.head), mapping, force_full=args.full)
    result = selection.as_dict(mapping["uiTestTarget"])
    print(json.dumps(result, indent=2))
    write_outputs(result, args.github_output)
    if args.summary:
        with open(args.summary, "a", encoding="utf-8") as handle:
            handle.write(summary(result))
    if selection.mode == "error":
        print("error: map these files in quality/e2e-map.json (feature, fullSuite or noUiImpact)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
