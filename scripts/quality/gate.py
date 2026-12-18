import json
import os
import sys

OPTIONAL_WHEN_NO_UI_CHANGES = {"ui"}


def gate_errors(needs: dict) -> list[str]:
    errors = []
    mode = needs.get("changes", {}).get("outputs", {}).get("e2e_mode", "")
    for job, info in sorted(needs.items()):
        result = info.get("result")
        if result == "success":
            continue
        if result == "skipped" and job in OPTIONAL_WHEN_NO_UI_CHANGES and mode == "none":
            continue
        errors.append(f"{job}: {result}")
    if "changes" not in needs:
        errors.append("changes: missing")
    return errors


def main() -> int:
    needs = json.loads(os.environ["NEEDS_JSON"])
    errors = gate_errors(needs)
    for job, info in sorted(needs.items()):
        print(f"{job}: {info.get('result')}")
    for error in errors:
        print(f"error: {error}", file=sys.stderr)
    print("quality gate passed" if not errors else "quality gate failed")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
