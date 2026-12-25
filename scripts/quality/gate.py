import json
import os
import sys

RECORDING = "snapshots are being recorded, the checks start again when Record snapshots finishes"

AREAS = {
    "scripts": "scripts",
    "format": "ios",
    "lint": "ios",
    "unit": "ios",
    "coverage": "ios",
    "ui": "ios",
    "complexity": "code",
    "duplication": "code",
    "android": "android",
}


def not_affected(job: str, needs: dict) -> bool:
    changes = needs.get("changes", {})
    outputs = changes.get("outputs", {}) if changes.get("result") == "success" else {}
    return job in AREAS and outputs.get(AREAS[job]) == "false"


def skip_is_allowed(job: str, needs: dict) -> bool:
    return not_affected(job, needs) or skip_is_proven(job, needs)


def skip_is_proven(job: str, needs: dict) -> bool:
    proven = needs.get("plan", {}).get("outputs", {})
    if job == "unit":
        return bool(proven.get("unit_evidence"))
    if job == "ui":
        mode = needs.get("changes", {}).get("outputs", {}).get("e2e_mode", "")
        return mode == "none" or bool(proven.get("ui_evidence"))
    return False


def gate_errors(needs: dict) -> list[str]:
    errors = []
    if needs.get("plan", {}).get("outputs", {}).get("recording") == "true":
        errors.append(RECORDING)
    for job, info in sorted(needs.items()):
        result = info.get("result")
        if result == "success" or (result == "skipped" and skip_is_allowed(job, needs)):
            continue
        errors.append(f"{job}: {result}")
    errors += [f"{job}: missing" for job in ("changes", "plan") if job not in needs]
    return errors


def main() -> int:
    needs = json.loads(os.environ["NEEDS_JSON"])
    errors = gate_errors(needs)
    for job, info in sorted(needs.items()):
        unneeded = info.get("result") == "skipped" and not_affected(job, needs)
        print(f"{job}: {info.get('result')}{', this change cannot affect it' if unneeded else ''}")
    for kind in ("unit", "ui"):
        run = needs.get("plan", {}).get("outputs", {}).get(f"{kind}_evidence")
        if run:
            print(f"{kind}: passed on exactly this code in run {run}")
    for error in errors:
        print(f"error: {error}", file=sys.stderr)
    print("quality gate passed" if not errors else "quality gate failed")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
