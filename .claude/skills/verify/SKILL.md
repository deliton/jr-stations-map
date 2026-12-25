---
name: verify
description: "Proving a jr-stations-map change works before calling it done: scripts/verify.sh (the same checks CI runs), the UI tests the e2e map selects, reproducing a bug on the base code, and the evidence report for the PR. Use when verifying, testing or reproducing a change or bug, or before opening or updating a PR."
---

# Verify a change

Evidence is commands that ran and what they printed. A check you did not run goes under "Not verified", never under "Verified".

## 1. Run the pipeline locally

Commit first: the checks compare committed code against `origin/main`.

```
scripts/verify.sh
```

It runs, in order: e2e map validation, script lint and tests, `swift format lint --strict`, `swiftlint lint --strict`, complexity (lizard), duplication (jscpd), secrets (gitleaks), build with warnings as errors plus unit tests plus the coverage gate against the base commit, dead code (Periphery), and the UI tests the e2e map selects. It stops with exit 2 if a tool is missing and lists how to install it.

Without Xcode (Linux, cloud agents), run the parts that work there and leave the rest to CI:

```
pip3 install -r scripts/quality/requirements.txt
python3 scripts/quality/e2e_select.py validate
python3 scripts/quality/e2e_select.py select --base origin/main --head HEAD
ruff check scripts && ruff format --check scripts
python3 -m unittest discover -s scripts/quality/tests -t scripts/quality
shellcheck scripts/*.sh scripts/quality/*.sh && actionlint
python3 scripts/quality/complexity.py
npx --yes jscpd@5.4.4 --config .jscpd.json
```

Push as soon as the change is ready and these pass. CI runs the rest on the new commit and cancels the run for the previous one, so there is no reason to wait for an older run first.

## 2. Check what the UI test selection did

`e2e_select.py select` prints the mode (`none`, `selected`, `full`, `error`) and why. If it says `error`, a file is not in `quality/e2e-map.json`: add it to a feature (and give the feature a UI test), to `fullSuite`, or to `noUiImpact`, whichever is true. A new screen gets a new feature with its own UI test class.

## 3. Reproduce a bug on the base code

For a bug fix the strongest evidence is a test that fails on the base code and passes on the branch.

1. Write the test and commit the fix.
2. In a worktree at the base: `git worktree add /tmp/base origin/main`, copy the new test file into it, and run it there with `PROJECT_DIR=/tmp/base/apps/ios DERIVED_DATA=/tmp/base/build/DerivedData scripts/quality/xcode.sh unit /tmp/base/build/unit.xcresult` (or `ui ... JRStationsMapUITests/<Class>`). Record the failure.
3. Run the same test on the branch and record the pass.
4. `git worktree remove --force /tmp/base`.

## 4. Report

Put this in the PR's Verification and Not verified sections:

```
Verified: <behaviour>
Checks: <command> -> exit <n> (one line each)
Base code: <test> -> <result> (bug reproduced: yes/no)
This branch: <test> -> <result>
UI tests: <mode>, <classes run> -> <result>
Not verified: <what, and why>
```
