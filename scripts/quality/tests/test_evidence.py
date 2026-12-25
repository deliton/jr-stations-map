import io
import json
import tempfile
import unittest
import zipfile
from argparse import Namespace
from datetime import UTC, datetime
from pathlib import Path
from subprocess import CalledProcessError, CompletedProcess

from evidence import (
    MEASURING_SCRIPTS,
    UNIT_JOB,
    Repository,
    base,
    base_name,
    first_artifact,
    gh_api,
    measuring_tools,
    same_tree,
    ui_name,
    unit_name,
    usable_proof,
    wait_for_base,
)

QUALITY = ".github/workflows/quality.yml"


def archive(**files):
    data = io.BytesIO()
    with zipfile.ZipFile(data, "w") as target:
        for name, text in files.items():
            target.writestr(f"{name}.json", text)
    return data.getvalue()


class FakeGitHub:
    def __init__(self):
        self.artifacts = []
        self.runs = {}
        self.unit_states = []
        self.commits = {
            "base": {"parents": [{"sha": "old-main"}, {"sha": "pull-head"}]},
        }
        self.quality = {"base": [], "pull-head": [], "old-main": []}
        self.down = False

    def add(self, name, run, path=QUALITY, head_repository=1, expired=False, created="2026-12-22T00:00:00Z"):
        self.runs[run] = {"path": path}
        self.artifacts.append(
            {
                "id": run * 10,
                "name": name,
                "expired": expired,
                "created_at": created,
                "workflow_run": {"id": run, "repository_id": 1, "head_repository_id": head_repository},
            }
        )

    def key(self, commit):
        if self.down:
            raise CalledProcessError(128, "git", stderr="no answer")
        return "tree1"

    def artifacts_reply(self, path):
        name = path.split("name=")[1].split("&")[0]
        return {"artifacts": [entry for entry in self.artifacts if entry["name"] == name]}

    def add_push_run(self, *states):
        self.quality["base"] = [{"id": 9, "event": "push", "conclusion": None}]
        self.unit_states = list(states)

    def jobs_reply(self):
        state = self.unit_states.pop(0) if len(self.unit_states) > 1 else self.unit_states[0]
        ui = {"name": "UI tests", "status": "queued"}
        return {"jobs": [ui] if state == "missing" else [ui, {"name": UNIT_JOB, "status": state}]}

    def __call__(self, path):
        if self.down:
            raise ConnectionError(path)
        path = path.removeprefix("repos/o/r/")
        if path.startswith("git/commits/"):
            reply = self.commits[path.split("/")[-1]]
        elif path.startswith("actions/artifacts?"):
            reply = self.artifacts_reply(path)
        elif path.startswith("actions/artifacts/"):
            return archive(coverage='{"files": {}}')
        elif path.startswith("actions/workflows/"):
            reply = {"workflow_runs": self.quality[path.split("head_sha=")[1].split("&")[0]]}
        elif "/jobs" in path:
            reply = self.jobs_reply()
        else:
            reply = self.runs[int(path.split("/")[-1])]
        return json.dumps(reply).encode()


class EvidenceTests(unittest.TestCase):
    def setUp(self):
        self.github = FakeGitHub()
        self.repository = Repository("o/r", self.github, key=self.github.key)
        self.slept = 0

    def sleep(self, seconds):
        self.slept += seconds

    def wait(self, minutes=45):
        return wait_for_base(self.repository, "base", minutes, clock=lambda: self.slept, sleep=self.sleep)

    def test_names_are_different_for_each_kind_of_proof(self):
        self.assertEqual(len({unit_name("t"), ui_name("t"), base_name("t")}), 3)

    def test_newest_trusted_artifact_wins(self):
        self.github.add("unit-passed-tree1", 5)
        self.github.add("unit-passed-tree1", 7)
        self.assertEqual(self.repository.artifact("unit-passed-tree1")["id"], 70)

    def test_other_trees_are_not_proof(self):
        self.github.add("unit-passed-tree2", 5)
        self.assertIsNone(self.repository.artifact("unit-passed-tree1"))

    def test_an_artifact_from_a_fork_is_not_proof(self):
        self.github.add("unit-passed-tree1", 5, head_repository=2)
        self.assertIsNone(self.repository.artifact("unit-passed-tree1"))

    def test_an_artifact_from_another_workflow_is_not_proof(self):
        self.github.add("unit-passed-tree1", 5, path=".github/workflows/other.yml")
        self.assertIsNone(self.repository.artifact("unit-passed-tree1"))

    def test_an_expired_artifact_is_not_proof(self):
        self.github.add("unit-passed-tree1", 5, expired=True)
        self.assertIsNone(self.repository.artifact("unit-passed-tree1"))

    def test_an_older_trusted_artifact_is_used_when_the_newest_is_not_trusted(self):
        self.github.add("unit-passed-tree1", 5)
        self.github.add("unit-passed-tree1", 7, head_repository=2)
        self.assertEqual(self.repository.artifact("unit-passed-tree1")["id"], 50)

    def test_reads_a_file_of_the_artifact(self):
        self.github.add("unit-passed-tree1", 5)
        self.assertEqual(self.repository.file({"id": 50}, "coverage.json"), b'{"files": {}}')

    def test_names_are_tried_in_order(self):
        self.github.add(base_name("tree1"), 5)
        found = first_artifact(self.repository, [unit_name("tree1"), base_name("tree1")])
        self.assertEqual(found["name"], base_name("tree1"))

    def test_the_base_is_read_at_once_when_its_code_was_already_measured(self):
        self.github.add("unit-passed-tree1", 5)
        self.github.add_push_run("queued")
        self.assertEqual(self.wait()["id"], 50)
        self.assertEqual(self.slept, 0)

    def test_the_base_waits_for_the_unit_job_on_main_and_not_for_its_ui_job(self):
        self.github.add_push_run("missing", "queued", "in_progress", "completed")
        self.assertIsNone(self.wait())
        self.assertEqual(self.slept, 540)

    def test_the_result_of_the_run_on_main_is_picked_up(self):
        self.github.add_push_run("in_progress", "completed")

        def finish(seconds):
            self.sleep(seconds)
            self.github.add("unit-passed-tree1", 5)

        found = wait_for_base(self.repository, "base", 45, clock=lambda: self.slept, sleep=finish)
        self.assertEqual((found["id"], self.slept), (50, 180))

    def test_the_base_is_not_waited_for_without_a_run_on_main(self):
        self.github.quality["base"] = [{"id": 9, "event": "pull_request", "conclusion": None}]
        self.assertIsNone(self.wait())
        self.assertEqual(self.slept, 0)

    def test_the_wait_has_a_limit(self):
        self.github.add_push_run("queued")
        self.assertIsNone(self.wait(minutes=6))
        self.assertEqual(self.slept, 360)

    def test_no_wait_looks_once(self):
        self.github.add_push_run("queued")
        self.assertIsNone(self.wait(minutes=0))
        self.assertEqual(self.slept, 0)


class ProofTests(unittest.TestCase):
    def setUp(self):
        self.github = FakeGitHub()
        self.repository = Repository("o/r", self.github, key=self.github.key)
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.out = Path(self.folder.name) / "coverage.json"
        self.outputs = Path(self.folder.name) / "outputs"

    def proof(self, day=23):
        return usable_proof(self.repository, "unit-passed-tree1", "base", datetime(2026, 12, day, tzinfo=UTC))

    def run_command(self, command):
        command(
            self.repository,
            Namespace(commit="base", out=str(self.out), github_output=str(self.outputs), wait_minutes=0),
        )
        return dict(line.split("=") for line in self.outputs.read_text().splitlines())

    def test_a_recent_green_run_is_proof(self):
        self.github.add("unit-passed-tree1", 5)
        self.assertEqual(self.proof()["id"], 50)

    def test_an_old_proof_is_not_used(self):
        self.github.add("unit-passed-tree1", 5)
        self.assertIsNone(self.proof(day=30))

    def test_a_later_failed_run_of_the_pull_request_voids_the_proof(self):
        self.github.add("unit-passed-tree1", 5)
        self.github.quality["pull-head"] = [{"id": 6, "event": "pull_request", "conclusion": "failure"}]
        self.assertIsNone(self.proof())

    def test_an_earlier_failed_run_or_a_cancelled_one_does_not(self):
        self.github.add("unit-passed-tree1", 5)
        self.github.quality["pull-head"] = [
            {"id": 4, "event": "pull_request", "conclusion": "failure"},
            {"id": 6, "event": "pull_request", "conclusion": "cancelled"},
        ]
        self.assertEqual(self.proof()["id"], 50)

    def test_same_tree_names_the_runs_and_saves_the_coverage(self):
        now = datetime.now(UTC).isoformat()
        self.github.add("unit-passed-tree1", 5, created=now)
        self.assertEqual(self.run_command(same_tree), {"tree": "tree1", "unit_evidence": "5", "ui_evidence": ""})
        self.assertEqual(self.out.read_text(), '{"files": {}}')

    def test_without_an_answer_from_github_nothing_is_proven(self):
        self.github.down = True
        self.assertEqual(self.run_command(same_tree), {"tree": "base", "unit_evidence": "", "ui_evidence": ""})

    def test_without_an_answer_from_github_the_base_is_measured(self):
        self.github.down = True
        self.assertEqual(self.run_command(base), {"found": "false"})
        self.assertFalse(self.out.exists())


class ToolsTests(unittest.TestCase):
    def tools(self, changed=None, **environment):
        with tempfile.TemporaryDirectory() as folder:
            for name in MEASURING_SCRIPTS:
                (Path(folder) / name).write_text("new" if name == changed else "old")
            return measuring_tools(Path(folder), environment)

    def test_every_measuring_script_and_the_xcode_version_change_the_name(self):
        names = {self.tools(changed=name, XCODE_VERSION="16.4") for name in (None, *MEASURING_SCRIPTS)}
        names.add(self.tools(XCODE_VERSION="26.0"))
        names.add(self.tools(XCODE_VERSION="16.4", SIMULATOR="iPhone 17"))
        self.assertEqual(len(names), len(MEASURING_SCRIPTS) + 3)


class RetryTests(unittest.TestCase):
    def call(self, *codes):
        replies = iter(codes)
        self.slept = []
        return gh_api(
            "path",
            run=lambda *_, **__: CompletedProcess([], next(replies), b"ok", b"HTTP 502"),
            sleep=self.slept.append,
        )

    def test_a_failed_call_is_tried_again(self):
        self.assertEqual(self.call(1, 1, 0), b"ok")
        self.assertEqual(self.slept, [5, 10])

    def test_three_failures_are_an_error(self):
        with self.assertRaises(ConnectionError):
            self.call(1, 1, 1)


if __name__ == "__main__":
    unittest.main()
