import unittest

from gate import gate_errors


def needs(mode="selected", **results):
    base = {"changes": {"result": "success", "outputs": {"e2e_mode": mode}}}
    return base | {job: {"result": result} for job, result in results.items()}


class GateTests(unittest.TestCase):
    def test_all_success_passes(self):
        self.assertEqual(gate_errors(needs(lint="success", ui="success")), [])

    def test_failure_fails(self):
        self.assertEqual(gate_errors(needs(lint="failure", ui="success")), ["lint: failure"])

    def test_cancelled_fails(self):
        self.assertEqual(gate_errors(needs(unit="cancelled")), ["unit: cancelled"])

    def test_skipped_ui_allowed_only_without_ui_changes(self):
        self.assertEqual(gate_errors(needs("none", ui="skipped")), [])
        self.assertEqual(gate_errors(needs("selected", ui="skipped")), ["ui: skipped"])

    def test_other_skipped_jobs_fail(self):
        self.assertEqual(gate_errors(needs("none", lint="skipped")), ["lint: skipped"])

    def test_failed_changes_job_fails(self):
        data = needs(lint="success")
        data["changes"]["result"] = "failure"
        self.assertEqual(gate_errors(data), ["changes: failure"])


if __name__ == "__main__":
    unittest.main()
