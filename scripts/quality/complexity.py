import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def command(config: dict, language: str) -> list[str]:
    limits = config["complexity"]
    return [
        "lizard",
        "--languages",
        language,
        "--CCN",
        str(limits["maxCyclomaticComplexity"]),
        "--length",
        str(limits["maxFunctionLines"]),
        "--arguments",
        str(limits["maxParameters"]),
        "--exclude",
        "*/build/*",
        "--warnings_only",
        *config[f"{language}SourceDirs"],
    ]


def main(run=subprocess.run) -> int:
    config = json.loads((ROOT / "quality" / "config.json").read_text(encoding="utf-8"))
    codes = []
    for language in ("swift", "kotlin"):
        cmd = command(config, language)
        print("$ " + " ".join(cmd), flush=True)
        codes.append(run(cmd, cwd=ROOT).returncode)
    if not any(codes):
        print("complexity within limits")
    return max(codes)


if __name__ == "__main__":
    sys.exit(main())
