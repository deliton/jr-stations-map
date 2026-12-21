import unittest

from gate import RECORDING, gate_errors


def needs(mode="selected", proven=None, **results):
    base = {
        "changes": {"result": "success", "outputs": {"e2e_mode": mode}},
        "plan": {"result": "success", "outputs": proven or {}},
    }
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

    def test_skipped_unit_allowed_only_with_a_green_run_of_the_same_code(self):
        self.assertEqual(gate_errors(needs(proven={"unit_evidence": "12"}, unit="skipped")), [])
        self.assertEqual(gate_errors(needs(proven={"unit_evidence": ""}, unit="skipped")), ["unit: skipped"])
        self.assertEqual(gate_errors(needs(proven={"ui_evidence": "12"}, unit="skipped")), ["unit: skipped"])

    def test_skipped_ui_allowed_with_a_green_full_run_of_the_same_code(self):
        self.assertEqual(gate_errors(needs("full", proven={"ui_evidence": "12"}, ui="skipped")), [])
        self.assertEqual(gate_errors(needs("full", proven={"unit_evidence": "12"}, ui="skipped")), ["ui: skipped"])

    def test_a_green_run_of_the_same_code_does_not_hide_a_failure(self):
        proven = {"unit_evidence": "12", "ui_evidence": "12"}
        self.assertEqual(
            gate_errors(needs(proven=proven, unit="failure", ui="cancelled")), ["ui: cancelled", "unit: failure"]
        )

    def test_the_gate_stays_red_while_snapshots_are_recorded(self):
        errors = gate_errors(needs("none", proven={"recording": "true"}, unit="skipped", ui="skipped"))
        self.assertEqual(errors, [RECORDING, "unit: skipped"])

    def test_missing_plan_fails(self):
        data = needs(lint="success")
        del data["plan"]
        self.assertEqual(gate_errors(data), ["plan: missing"])


if __name__ == "__main__":
    unittest.main()
