# Working in this repository

These rules apply to every agent and person who changes this repository. The full description of the checks is in [docs/quality-pipeline.md](docs/quality-pipeline.md).

## Branches and pull requests

- Branch names start with `feature/`, `bug/` or `hotfix/` (lowercase, digits, `.`, `_`, `-`). Nothing else, `claude/` included.
- Every change goes through a pull request to `main`. Do not merge: the owner merges.
- Fill in every section of the PR template: Before, After, How, Verification, Not verified.
- A PR is ready for review only when the **Quality gate** and **Branch name and PR description** checks are green.

## Iterating on a pull request

- Do not wait for a check run to finish before writing or pushing the next change. A new push cancels the run that is still going on that branch, and the new run checks the new commit.
- Before each push, run the checks that take seconds locally (step 2 under "Before you open or update a PR"). Push as soon as the next change is ready.
- Read each check as it finishes instead of waiting for the whole run: the Linux checks report in about a minute, the build and unit tests in about 10. Fix a red check and push again right away.
- Wait for the whole run only before you ask for review: the **Quality gate** and **Branch name and PR description** must be green on the newest commit.
- Merge `main` into a branch only when the pull request conflicts with it, or needs something that is only on `main`. A pull request without a conflict keeps its green checks when another one is merged, and the run on `main` checks the two together.
- Do not remove and re-add labels to get checks to run. A workflow that commits to a PR branch starts the checks itself (see "Runs that are replaced, not waited for" in [docs/quality-pipeline.md](docs/quality-pipeline.md)). If checks are missing on the newest commit, re-run the last Quality run or push.

## Which checks run

- `quality/areas.json` says which checks a file can affect, and a check runs only when it is affected. An unknown path runs everything.
- A new folder, or a build or test that starts to read a file from another folder, comes with its line in `quality/areas.json`. Never take a path out of an area to get a pull request green.

## Code

- No code comments, in Swift, Kotlin, scripts or workflows. Explanations go in the PR description or in `docs/`.
- Put logic where a unit test can reach it. A function stays at or under cyclomatic complexity 10, 40 lines and 5 parameters.
- Every screen or user flow of the iPhone app has an XCUITest, and every file it ships is listed in `quality/e2e-map.json`: under a feature (with its UI tests), under `fullSuite` or under `noUiImpact`. A new UI test class lives in `apps/ios/JRStationsMapUITests/<ClassName>.swift` and belongs to exactly one feature.
- Use accessibility identifiers (`screen.element`) for anything a UI test touches.

## Before you open or update a PR

1. Commit, then run `scripts/verify.sh` on a Mac. It runs the same checks as CI against `origin/main` and prints one line per check.
   For a change in `apps/android`, run `scripts/verify-android.sh` on any computer with the Android SDK, and `apps/android/scripts/phone.sh` for the flows on a phone or an emulator.
2. On a machine without Xcode, run what you can (`python3 scripts/quality/e2e_select.py validate`, `ruff`, the script tests, `shellcheck`, `actionlint`, `python3 scripts/quality/complexity.py`, `python3 scripts/quality/kotlin_comments.py`, `jscpd`) and let CI run the rest. Say in "Not verified" which checks only CI ran.
3. For a bug fix, write the test first and show it failing on the base code and passing on the branch (see `.claude/skills/verify/SKILL.md`).

## What never happens

- Lowering a threshold, disabling a rule, adding `continue-on-error`, skipping or deleting a test, or writing a test that cannot fail, to make a check green. Fix the cause.
- Handing over a PR with a red check and an explanation. If a check cannot pass for a reason outside the code (runner, tool, network, account settings), stop and ask the owner, with the exact error and a plan.
- Changing `quality/config.json`, `.swiftlint.yml`, `.swift-format`, `.jscpd.json`, `.periphery.yml` or the workflows unless the task asks for it. Such a change is called out in the PR's "How" section.
