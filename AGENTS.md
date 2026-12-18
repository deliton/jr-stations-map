# Working in this repository

These rules apply to every agent and person who changes this repository. The full description of the checks is in [docs/quality-pipeline.md](docs/quality-pipeline.md).

## Branches and pull requests

- Branch names start with `feature/`, `bug/` or `hotfix/` (lowercase, digits, `.`, `_`, `-`). Nothing else, `claude/` included.
- Every change goes through a pull request to `main`. Do not merge: the owner merges.
- Fill in every section of the PR template: Before, After, How, Verification, Not verified.
- A PR is ready for review only when the **Quality gate** and **Branch name and PR description** checks are green.

## Code

- No code comments, in Swift, scripts or workflows. Explanations go in the PR description or in `docs/`.
- Put logic where a unit test can reach it. A function stays at or under cyclomatic complexity 10, 40 lines and 5 parameters.
- Every screen or user flow has an XCUITest, and every file the app ships is listed in `quality/e2e-map.json`: under a feature (with its UI tests), under `fullSuite` or under `noUiImpact`. A new UI test class lives in `JRStationsMapUITests/<ClassName>.swift` and belongs to exactly one feature.
- Use accessibility identifiers (`screen.element`) for anything a UI test touches.

## Before you open or update a PR

1. Commit, then run `scripts/verify.sh` on a Mac. It runs the same checks as CI against `origin/main` and prints one line per check.
2. On a machine without Xcode, run what you can (`python3 scripts/quality/e2e_select.py validate`, `ruff`, the script tests, `shellcheck`, `actionlint`, `python3 scripts/quality/complexity.py`, `jscpd`) and let CI run the rest. Say in "Not verified" which checks only CI ran.
3. For a bug fix, write the test first and show it failing on the base code and passing on the branch (see `.claude/skills/verify/SKILL.md`).

## What never happens

- Lowering a threshold, disabling a rule, adding `continue-on-error`, skipping or deleting a test, or writing a test that cannot fail, to make a check green. Fix the cause.
- Handing over a PR with a red check and an explanation. If a check cannot pass for a reason outside the code (runner, tool, network, account settings), stop and ask the owner, with the exact error and a plan.
- Changing `quality/config.json`, `.swiftlint.yml`, `.swift-format`, `.jscpd.json`, `.periphery.yml` or the workflows unless the task asks for it. Such a change is called out in the PR's "How" section.
