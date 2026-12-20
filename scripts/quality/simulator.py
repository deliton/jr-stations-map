import json
import re
import sys

RUNTIME_PATTERN = re.compile(r"\.iOS-(\d+)-(\d+)(?:-(\d+))?$")


def runtime_version(identifier: str) -> tuple[int, ...] | None:
    match = RUNTIME_PATTERN.search(identifier)
    if not match:
        return None
    return tuple(int(part) for part in match.groups() if part is not None)


def pick_device(listing: dict, name: str) -> str | None:
    candidates = []
    for runtime, devices in listing.get("devices", {}).items():
        version = runtime_version(runtime)
        if version is None:
            continue
        for device in devices:
            if device.get("name") == name and device.get("isAvailable", True):
                candidates.append((version, device["udid"]))
    if not candidates:
        return None
    return max(candidates)[1]


def main(argv: list[str] | None = None) -> int:
    args = sys.argv[1:] if argv is None else argv
    if len(args) != 1:
        print("usage: simulator.py DEVICE_NAME < simctl-list-devices.json", file=sys.stderr)
        return 2
    udid = pick_device(json.load(sys.stdin), args[0])
    if udid is None:
        print(f"error: no available iOS simulator named '{args[0]}'", file=sys.stderr)
        return 1
    print(udid)
    return 0


if __name__ == "__main__":
    sys.exit(main())
