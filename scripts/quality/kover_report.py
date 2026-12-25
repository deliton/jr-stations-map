import argparse
import json
import sys
import xml.etree.ElementTree as ElementTree
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def source_paths(directory: Path, root: Path) -> dict[str, str]:
    found = {}
    for path in directory.glob("**/src/main/kotlin/**/*.kt"):
        package_path = path.as_posix().split("/src/main/kotlin/", 1)[1]
        found[package_path] = path.relative_to(root).as_posix()
    return found


def line_counts(source_file: ElementTree.Element) -> dict:
    lines = source_file.findall("line")
    uncovered = [int(line.get("nr")) for line in lines if int(line.get("ci")) == 0]
    counts = {"covered": len(lines) - len(uncovered), "executable": len(lines)}
    return counts | ({"uncovered": sorted(uncovered)} if uncovered else {})


def coverage(report: ElementTree.Element, paths: dict[str, str]) -> dict:
    files = {}
    for package in report.iter("package"):
        for source_file in package.findall("sourcefile"):
            name = f"{package.get('name')}/{source_file.get('name')}"
            if name not in paths:
                raise SystemExit(f"error: {name} is in the coverage report but in no src/main/kotlin")
            files[paths[name]] = line_counts(source_file)
    return {"target": "android", "files": files}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--report", required=True)
    parser.add_argument("--sources", default="apps/android")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    data = coverage(ElementTree.parse(args.report).getroot(), source_paths(ROOT / args.sources, ROOT))
    Path(args.out).parent.mkdir(parents=True, exist_ok=True)
    Path(args.out).write_text(json.dumps(data, indent=2, sort_keys=True), encoding="utf-8")
    print(f"wrote {len(data['files'])} files to {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
