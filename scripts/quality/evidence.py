import argparse
import hashlib
import io
import json
import os
import subprocess
import sys
import time
import zipfile
from datetime import UTC, datetime, timedelta
from pathlib import Path

from areas import commit_key

TRUSTED_WORKFLOWS = (".github/workflows/quality.yml", ".github/workflows/nightly.yml")
UNIT_JOB = "Build, unit tests, dead code"
POLL_SECONDS = 180
MAX_AGE = timedelta(days=7)
SCRIPTS = Path(__file__).resolve().parent
MEASURING_SCRIPTS = ("base_coverage.sh", "coverage_gate.py", "simulator.py", "xcode.sh")


def gh_api(path: str, run=subprocess.run, sleep=time.sleep) -> bytes:
    for attempt in range(1, 4):
        reply = run(["gh", "api", path], capture_output=True)
        if reply.returncode == 0:
            return reply.stdout
        print(f"attempt {attempt} on {path} failed: {reply.stderr.decode().strip()}", file=sys.stderr)
        sleep(5 * attempt)
    raise ConnectionError(path)


class Repository:
    def __init__(self, name: str, api=gh_api, key=commit_key):
        self.name = name
        self.api = api
        self.key = key

    def read(self, path: str) -> dict:
        return json.loads(self.api(f"repos/{self.name}/{path}"))

    def tree(self, commit: str) -> str:
        try:
            return self.key(commit)
        except subprocess.CalledProcessError as error:
            raise ConnectionError(f"git could not read {commit}: {error.stderr}") from error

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

    def quality_runs(self, commit: str) -> list[dict]:
        return self.read(f"actions/workflows/quality.yml/runs?head_sha={commit}&per_page=50")["workflow_runs"]

    def push_run(self, commit: str) -> int | None:
        pushes = [run["id"] for run in self.quality_runs(commit) if run["event"] == "push"]
        return max(pushes, default=None)

    def unit_job_open(self, run: int) -> bool:
        jobs = self.read(f"actions/runs/{run}/jobs?per_page=100")["jobs"]
        units = [job for job in jobs if job["name"] == UNIT_JOB]
        return any(job["status"] != "completed" for job in units or jobs)

    def failed_after(self, commit: str, run: int) -> bool:
        parents = [parent["sha"] for parent in self.read(f"git/commits/{commit}")["parents"]]
        later = [entry for parent in parents[1:] for entry in self.quality_runs(parent) if entry["id"] > run]
        return any(entry["conclusion"] == "failure" for entry in later)


def unit_name(tree: str) -> str:
    return f"unit-passed-{tree}"


def ui_name(tree: str) -> str:
    return f"ui-full-passed-{tree}"


def measuring_tools(scripts: Path = SCRIPTS, environment=os.environ) -> str:
    parts = [environment.get(name, "").encode() for name in ("XCODE_VERSION", "SIMULATOR")]
    parts += [(scripts / name).read_bytes() for name in MEASURING_SCRIPTS]
    return hashlib.sha256(b"\0".join(parts)).hexdigest()[:12]


def base_name(tree: str) -> str:
    return f"base-coverage-{tree}-{measuring_tools()}"


def first_artifact(repository: Repository, names: list[str]) -> dict | None:
    return next((found for found in map(repository.artifact, names) if found), None)


def wait_for_base(repository: Repository, commit: str, minutes: int, clock=time.monotonic, sleep=time.sleep):
    tree = repository.tree(commit)
    names = [unit_name(tree), base_name(tree)]
    found = first_artifact(repository, names)
    run = None if found else repository.push_run(commit)
    if run is None:
        return found
    deadline = clock() + minutes * 60
    while clock() < deadline and repository.unit_job_open(run):
        print(f"run {run} on main is still measuring this code, waiting for it", flush=True)
        sleep(POLL_SECONDS)
    return first_artifact(repository, names)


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


def usable_proof(repository: Repository, name: str, commit: str, now: datetime) -> dict | None:
    proof = repository.artifact(name)
    if not proof or now - datetime.fromisoformat(proof["created_at"]) > MAX_AGE:
        return None
    if repository.failed_after(commit, proof["workflow_run"]["id"]):
        print(f"{name} is not used: a later run of the merged pull request failed")
        return None
    return proof


def same_tree(repository: Repository, args: argparse.Namespace) -> None:
    found = {"unit_evidence": "", "ui_evidence": ""}
    tree = args.commit
    try:
        tree = repository.tree(args.commit)
        now = datetime.now(UTC)
        unit = usable_proof(repository, unit_name(tree), args.commit, now)
        if unit:
            save_coverage(repository, unit, args.out)
            found["unit_evidence"] = run_of(unit)
        ui = usable_proof(repository, ui_name(tree), args.commit, now)
        if ui:
            found["ui_evidence"] = run_of(ui)
    except ConnectionError as error:
        print(f"GitHub did not answer ({error}), jobs without a proof run", file=sys.stderr)
    write_outputs(args.github_output, {"tree": tree, **found})


def base(repository: Repository, args: argparse.Namespace) -> None:
    found = None
    try:
        found = wait_for_base(repository, args.commit, args.wait_minutes)
        if found:
            save_coverage(repository, found, args.out)
    except ConnectionError as error:
        found = None
        print(f"GitHub did not answer ({error}), the base is measured", file=sys.stderr)
    write_outputs(args.github_output, {"found": "true" if found else "false"})


def name_base(repository: Repository, args: argparse.Namespace) -> None:
    write_outputs(args.github_output, {"name": base_name(args.tree)})


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--repository", default=os.environ.get("GITHUB_REPOSITORY"))
    parser.add_argument("--github-output")
    parser.add_argument("--out", default="build/coverage.json")
    commands = parser.add_subparsers(dest="command", required=True)
    same = commands.add_parser("same-tree")
    same.add_argument("--commit", required=True)
    same.set_defaults(run=same_tree)
    earlier = commands.add_parser("base")
    earlier.add_argument("--commit", required=True)
    earlier.add_argument("--wait-minutes", type=int, default=90)
    earlier.set_defaults(run=base)
    naming = commands.add_parser("base-name")
    naming.add_argument("--tree", required=True)
    naming.set_defaults(run=name_base)
    args = parser.parse_args(argv)
    args.run(Repository(args.repository), args)
    return 0


if __name__ == "__main__":
    sys.exit(main())
