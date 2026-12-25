import re
import unittest
from pathlib import Path

from gate import AREAS, RECORDING, gate_errors

ROOT = Path(__file__).resolve().parents[3]
EVERYTHING = {"ios": "true", "android": "true", "code": "true", "scripts": "true"}


def needs(mode="selected", proven=None, areas=None, **results):
    base = {
        "changes": {"result": "success", "outputs": {"e2e_mode": mode} | EVERYTHING | (areas or {})},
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


class AreaTests(unittest.TestCase):
    IOS_JOBS = ("format", "lint", "unit", "coverage", "ui")

    def results(self, result, *jobs):
        return dict.fromkeys(jobs, result)

    def test_an_android_change_may_skip_every_iphone_job(self):
        skipped = self.results("skipped", *self.IOS_JOBS, "scripts")
        ran = self.results("success", "complexity", "duplication", "android", "secrets")
        areas = {"ios": "false", "scripts": "false"}
        self.assertEqual(gate_errors(needs(areas=areas, **skipped, **ran)), [])

    def test_an_iphone_change_may_skip_only_the_android_job(self):
        areas = {"android": "false"}
        self.assertEqual(gate_errors(needs(areas=areas, android="skipped", unit="success", ui="success")), [])
        self.assertEqual(gate_errors(needs(areas=areas, android="skipped", unit="skipped")), ["unit: skipped"])

    def test_docs_may_skip_all_of_them_but_never_the_secrets(self):
        areas = dict.fromkeys(EVERYTHING, "false")
        self.assertEqual(gate_errors(needs("none", areas=areas, **self.results("skipped", *AREAS))), [])
        self.assertEqual(gate_errors(needs("none", areas=areas, secrets="skipped")), ["secrets: skipped"])

    def test_a_change_of_one_app_still_needs_the_checks_that_read_both(self):
        self.assertEqual(gate_errors(needs(areas={"ios": "false"}, complexity="skipped")), ["complexity: skipped"])

    def test_a_job_that_failed_or_was_dropped_fails_even_when_it_was_not_needed(self):
        areas = {"ios": "false"}
        self.assertEqual(gate_errors(needs(areas=areas, unit="cancelled")), ["unit: cancelled"])
        self.assertEqual(gate_errors(needs(areas=areas, unit="failure")), ["unit: failure"])

    def test_a_skip_without_a_decision_fails(self):
        for decision in ("", "true", "no"):
            with self.subTest(decision=decision):
                self.assertEqual(gate_errors(needs(areas={"ios": decision}, unit="skipped")), ["unit: skipped"])

    def test_a_decision_of_a_job_that_failed_does_not_count(self):
        data = needs(areas={"ios": "false"}, unit="skipped")
        data["changes"]["result"] = "failure"
        self.assertEqual(gate_errors(data), ["changes: failure", "unit: skipped"])


class WorkflowTests(unittest.TestCase):
    def jobs(self):
        text = (ROOT / ".github" / "workflows" / "quality.yml").read_text(encoding="utf-8").split("\njobs:\n")[1]
        return dict(re.findall(r"^  ([a-z-]+):\n((?:    .*\n|\n)+)", text, re.M))

    def test_each_job_runs_on_the_areas_the_gate_excuses_it_for(self):
        jobs = self.jobs()
        for job, area in AREAS.items():
            header = jobs[job].split("steps:")[0]
            named = set(re.findall(r"needs\.changes\.outputs\.([a-z]+) == 'true'", header))
            self.assertEqual(named, {area}, job)

    def test_the_gate_needs_every_job_that_checks_something(self):
        jobs = self.jobs()
        listed = set(re.search(r"needs: \[(.*)\]", jobs["gate"]).group(1).split(", "))
        self.assertEqual(set(jobs) - listed, {"supersede", "baseline", "baseline-measure", "gate"})
        self.assertEqual(listed - set(AREAS), {"plan", "changes", "secrets"})


if __name__ == "__main__":
    unittest.main()
