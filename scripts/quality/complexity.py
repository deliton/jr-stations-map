import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def command(config: dict) -> list[str]:
    limits = config["complexity"]
    return [
        "lizard",
        "--languages",
        "swift",
        "--CCN",
        str(limits["maxCyclomaticComplexity"]),
        "--length",
        str(limits["maxFunctionLines"]),
        "--arguments",
        str(limits["maxParameters"]),
        "--warnings_only",
        *config["swiftSourceDirs"],
    ]


def main() -> int:
    config = json.loads((ROOT / "quality" / "config.json").read_text(encoding="utf-8"))
    cmd = command(config)
    print("$ " + " ".join(cmd))
    result = subprocess.run(cmd, cwd=ROOT)
    if result.returncode == 0:
        print("complexity within limits")
    return result.returncode


if __name__ == "__main__":
    sys.exit(main())
