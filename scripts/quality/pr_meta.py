import argparse
import os
import re
import sys

BRANCH_PATTERN = re.compile(r"^(feature|bug|hotfix)/[a-z0-9][a-z0-9._-]*$|^dependabot/.+$")
REQUIRED_SECTIONS = ["Before", "After", "How", "Verification", "Not verified"]


def branch_errors(name: str) -> list[str]:
    if BRANCH_PATTERN.match(name):
        return []
    return [f"branch '{name}' must start with feature/, bug/ or hotfix/ and use lowercase letters, digits, . _ -"]


def sections(body: str) -> dict[str, str]:
    found: dict[str, list[str]] = {}
    current = None
    for line in body.replace("\r\n", "\n").split("\n"):
        heading = re.match(r"^##\s+(.+?)\s*$", line)
        if heading:
            current = heading.group(1)
            found[current] = []
        elif current is not None:
            found[current].append(line)
    return {name: "\n".join(lines).strip() for name, lines in found.items()}


def body_errors(body: str) -> list[str]:
    parsed = sections(body)
    errors = []
    for name in REQUIRED_SECTIONS:
        if name not in parsed:
            errors.append(f"PR description is missing the '## {name}' section")
        elif not parsed[name]:
            errors.append(f"PR description section '## {name}' is empty")
    return errors


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--branch", default=os.environ.get("PR_BRANCH", ""))
    parser.add_argument("--body-env", default="PR_BODY")
    args = parser.parse_args(argv)
    errors = branch_errors(args.branch) + body_errors(os.environ.get(args.body_env, ""))
    for error in errors:
        print(f"error: {error}", file=sys.stderr)
    if not errors:
        print("branch name and PR description ok")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
