import argparse
import io
import json
import os
import subprocess
import sys
import time
import zipfile
from pathlib import Path

TRUSTED_WORKFLOWS = (".github/workflows/quality.yml", ".github/workflows/nightly.yml")
POLL_SECONDS = 60


def gh_api(path: str) -> bytes:
    return subprocess.run(["gh", "api", path], check=True, capture_output=True).stdout


class Repository:
    def __init__(self, name: str, api=gh_api):
        self.name = name
        self.api = api

    def read(self, path: str) -> dict:
        return json.loads(self.api(f"repos/{self.name}/{path}"))

    def tree(self, commit: str) -> str:
        return self.read(f"git/commits/{commit}")["tree"]["sha"]

    def trusted(self, artifact: dict) -> bool:
        run = artifact.get("workflow_run") or {}
        if artifact.get("expired") or not run.get("id"):
            return False
        if run.get("repository_id") != run.get("head_repository_id"):
            return False
        path = self.read(f"actions/runs/{run['id']}").get("path", "")
        return path.split("@")[0] in TRUSTED_WORKFLOWS

    def artifact(self, name: str) -> dict | None:
        found = self.read(f"actions/artifacts?name={name}&per_page=20")["artifacts"]
        newest_first = sorted(found, key=lambda entry: entry["id"], reverse=True)
        return next((entry for entry in newest_first if self.trusted(entry)), None)

    def file(self, artifact: dict, name: str) -> bytes:
        archive = self.api(f"repos/{self.name}/actions/artifacts/{artifact['id']}/zip")
        with zipfile.ZipFile(io.BytesIO(archive)) as files:
            return files.read(name)

    def push_run_active(self, commit: str) -> bool:
        runs = self.read(f"actions/workflows/quality.yml/runs?head_sha={commit}&event=push&per_page=20")
        return any(run["status"] != "completed" for run in runs["workflow_runs"])


def unit_name(tree: str) -> str:
    return f"unit-passed-{tree}"


def ui_name(tree: str) -> str:
    return f"ui-full-passed-{tree}"


def base_name(tree: str) -> str:
    return f"base-coverage-{tree}"


def first_artifact(repository: Repository, names: list[str]) -> dict | None:
    return next((found for found in map(repository.artifact, names) if found), None)


def wait_for_base(repository: Repository, commit: str, minutes: int, clock=time.monotonic, sleep=time.sleep):
    tree = repository.tree(commit)
    names = [unit_name(tree), base_name(tree)]
    deadline = clock() + minutes * 60
    while True:
        active = repository.push_run_active(commit)
        found = first_artifact(repository, names)
        if found or not active or clock() >= deadline:
            return found
        print(f"the run on main for {commit} is still measuring this code, waiting for it")
        sleep(POLL_SECONDS)


def run_of(artifact: dict) -> str:
    return str(artifact["workflow_run"]["id"])


def write_outputs(path: str | None, values: dict[str, str]) -> None:
    lines = [f"{key}={value}" for key, value in values.items()]
    print("\n".join(lines))
    if path:
        with open(path, "a", encoding="utf-8") as handle:
            handle.write("\n".join(lines) + "\n")


def save_coverage(repository: Repository, artifact: dict, out: str) -> None:
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    Path(out).write_bytes(repository.file(artifact, "coverage.json"))
    print(f"coverage taken from {artifact['name']} of run {run_of(artifact)}")


def same_tree(repository: Repository, args: argparse.Namespace) -> None:
    unit = repository.artifact(unit_name(args.tree))
    ui = repository.artifact(ui_name(args.tree))
    if unit:
        save_coverage(repository, unit, args.out)
    write_outputs(
        args.github_output,
        {"unit_evidence": run_of(unit) if unit else "", "ui_evidence": run_of(ui) if ui else ""},
    )


def base(repository: Repository, args: argparse.Namespace) -> None:
    found = wait_for_base(repository, args.commit, args.wait_minutes)
    if found:
        save_coverage(repository, found, args.out)
    write_outputs(args.github_output, {"found": "true" if found else "false"})


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--repository", default=os.environ.get("GITHUB_REPOSITORY"))
    parser.add_argument("--github-output")
    parser.add_argument("--out", required=True)
    commands = parser.add_subparsers(dest="command", required=True)
    same = commands.add_parser("same-tree")
    same.add_argument("--tree", required=True)
    same.set_defaults(run=same_tree)
    earlier = commands.add_parser("base")
    earlier.add_argument("--commit", required=True)
    earlier.add_argument("--wait-minutes", type=int, default=45)
    earlier.set_defaults(run=base)
    args = parser.parse_args(argv)
    args.run(Repository(args.repository), args)
    return 0


if __name__ == "__main__":
    sys.exit(main())
