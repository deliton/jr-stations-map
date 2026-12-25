import json
import sys
from pathlib import Path

from lizard_languages.kotlin import KotlinReader

ROOT = Path(__file__).resolve().parents[2]


def comment_lines(source: str) -> list[int]:
    found = []
    line = 1
    for token in KotlinReader.generate_tokens(source):
        if token.startswith(("//", "/*")):
            found.append(line)
        line += token.count("\n")
    return found


def kotlin_files(directories: list[str], root: Path = ROOT) -> list[Path]:
    files = [path for name in directories for path in (root / name).rglob("*.kt*") if path.suffix in (".kt", ".kts")]
    return sorted(path for path in files if "build" not in path.relative_to(root).parts)


def main() -> int:
    config = json.loads((ROOT / "quality" / "config.json").read_text(encoding="utf-8"))
    files = kotlin_files(config["kotlinSourceDirs"])
    errors = [
        f"{path.relative_to(ROOT)}:{line}: code comments are not allowed, explain it in the PR or in docs/"
        for path in files
        for line in comment_lines(path.read_text(encoding="utf-8"))
    ]
    print("\n".join(errors) or f"no comments in {len(files)} Kotlin files")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
