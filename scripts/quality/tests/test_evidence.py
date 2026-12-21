import io
import json
import unittest
import zipfile

from evidence import Repository, base_name, first_artifact, ui_name, unit_name, wait_for_base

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
        self.push_states = []
        self.trees = {"base": "tree1"}

    def add(self, name, run, path=QUALITY, head_repository=1, expired=False):
        self.runs[run] = {"path": path}
        self.artifacts.append(
            {
                "id": run * 10,
                "name": name,
                "expired": expired,
                "workflow_run": {"id": run, "repository_id": 1, "head_repository_id": head_repository},
            }
        )

    def artifacts_reply(self, path):
        name = path.split("name=")[1].split("&")[0]
        return {"artifacts": [entry for entry in self.artifacts if entry["name"] == name]}

    def __call__(self, path):
        path = path.removeprefix("repos/o/r/")
        if path.startswith("git/commits/"):
            reply = {"tree": {"sha": self.trees[path.split("/")[-1]]}}
        elif path.startswith("actions/artifacts?"):
            reply = self.artifacts_reply(path)
        elif path.startswith("actions/artifacts/"):
            return archive(coverage='{"files": {}}')
        elif path.startswith("actions/workflows/"):
            state = self.push_states.pop(0) if self.push_states else None
            reply = {"workflow_runs": [{"status": state}] if state else []}
        else:
            reply = self.runs[int(path.split("/")[-1])]
        return json.dumps(reply).encode()


class EvidenceTests(unittest.TestCase):
    def setUp(self):
        self.github = FakeGitHub()
        self.repository = Repository("o/r", self.github)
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
        self.github.add("base-coverage-tree1", 5)
        found = first_artifact(self.repository, [unit_name("tree1"), base_name("tree1")])
        self.assertEqual(found["name"], "base-coverage-tree1")

    def test_the_base_is_read_at_once_when_its_code_was_already_measured(self):
        self.github.add("unit-passed-tree1", 5)
        self.github.push_states = ["queued"]
        self.assertEqual(self.wait()["id"], 50)
        self.assertEqual(self.slept, 0)

    def test_the_base_waits_for_the_run_on_main(self):
        self.github.push_states = ["queued", "in_progress", "in_progress"]
        self.assertIsNone(self.wait())
        self.assertEqual(self.slept, 180)

    def test_the_result_of_the_run_on_main_is_picked_up(self):
        self.github.push_states = ["in_progress", "in_progress"]

        def finish(seconds):
            self.sleep(seconds)
            self.github.add("unit-passed-tree1", 5)

        found = wait_for_base(self.repository, "base", 45, clock=lambda: self.slept, sleep=finish)
        self.assertEqual((found["id"], self.slept), (50, 60))

    def test_the_base_is_not_waited_for_without_a_run_on_main(self):
        self.assertIsNone(self.wait())
        self.assertEqual(self.slept, 0)

    def test_the_wait_has_a_limit(self):
        self.github.push_states = ["queued"] * 100
        self.assertIsNone(self.wait(minutes=3))
        self.assertEqual(self.slept, 180)


if __name__ == "__main__":
    unittest.main()
