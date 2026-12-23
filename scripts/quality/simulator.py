import json
import re
import sys

RUNTIME_PATTERN = re.compile(r"\.iOS-(\d+)-(\d+)(?:-(\d+))?$")
RELEASE_PATTERN = re.compile(r"(\d+(\.\d+)*)?")


def runtime_version(identifier: str) -> tuple[int, ...] | None:
    match = RUNTIME_PATTERN.search(identifier)
    if not match:
        return None
    return tuple(int(part) for part in match.groups() if part is not None)


def on_release(version: tuple[int, ...], release: tuple[int, ...]) -> bool:
    return version[: len(release)] == release


def pick_device(listing: dict, name: str, release: tuple[int, ...] = ()) -> str | None:
    candidates = []
    for runtime, devices in listing.get("devices", {}).items():
        version = runtime_version(runtime)
        if version is None or not on_release(version, release):
            continue
        for device in devices:
            if device.get("name") == name and device.get("isAvailable", True):
                candidates.append((version, device["udid"]))
    if not candidates:
        return None
    return max(candidates)[1]


def main(argv: list[str] | None = None) -> int:
    args = sys.argv[1:] if argv is None else argv
    release_text = args[1] if len(args) == 2 else ""
    if len(args) not in (1, 2) or not RELEASE_PATTERN.fullmatch(release_text):
        print("usage: simulator.py DEVICE_NAME [IOS_VERSION] < simctl-list-devices.json", file=sys.stderr)
        return 2
    release = tuple(int(part) for part in release_text.split(".") if part)
    udid = pick_device(json.load(sys.stdin), args[0], release)
    if udid is None:
        wanted = f" on iOS {release_text}" if release_text else ""
        print(f"error: no available iOS simulator named '{args[0]}'{wanted}", file=sys.stderr)
        return 1
    print(udid)
    return 0


if __name__ == "__main__":
    sys.exit(main())
