import unittest

from pr_meta import body_errors, branch_errors

GOOD_BODY = """## Before
Nothing.

## After
Something.

## How
A change.

## Verification
- `scripts/verify.sh` -> exit 0

## Not verified
Nothing.
"""


class BranchTests(unittest.TestCase):
    def test_allowed_prefixes(self):
        for name in ["feature/map-pins", "bug/crash-on-launch", "hotfix/1.0.1", "dependabot/github_actions/x"]:
            self.assertEqual(branch_errors(name), [], name)

    def test_rejected_names(self):
        for name in ["claude/thing", "story/x", "feature/Upper", "main", "feature/"]:
            self.assertNotEqual(branch_errors(name), [], name)


class BodyTests(unittest.TestCase):
    def test_complete_body_passes(self):
        self.assertEqual(body_errors(GOOD_BODY), [])

    def test_missing_section_fails(self):
        errors = body_errors(GOOD_BODY.replace("## Not verified\nNothing.\n", ""))
        self.assertEqual(errors, ["PR description is missing the '## Not verified' section"])

    def test_empty_section_fails(self):
        errors = body_errors(GOOD_BODY.replace("- `scripts/verify.sh` -> exit 0\n", ""))
        self.assertEqual(errors, ["PR description section '## Verification' is empty"])

    def test_windows_line_endings(self):
        self.assertEqual(body_errors(GOOD_BODY.replace("\n", "\r\n")), [])


if __name__ == "__main__":
    unittest.main()
