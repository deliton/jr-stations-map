# Quality pipeline

Every change to this repository, whether an agent or a person wrote it, goes through the same battery of checks. This page explains what runs, when, and how to work with it. The rules for contributors are in [AGENTS.md](../AGENTS.md).

## The checks

| Check | Tool | Fails when | Runs on |
| --- | --- | --- | --- |
| Changes and e2e selection | `scripts/quality/e2e_select.py` | a tracked file is not in `quality/e2e-map.json`, a UI test class is unmapped or mapped twice, a mapped test or source no longer exists | Linux |
| Scripts and workflows | ruff, `unittest`, shellcheck, actionlint | Python lint or format, a failing test of the quality scripts, a shell or workflow problem | Linux |
| Swift format | `swift format lint --strict` (Swift 6.1) | any formatting difference from `.swift-format` | Linux (Docker) |
| SwiftLint | SwiftLint 0.59.1, `--strict` | any rule in `.swiftlint.yml`, including `no_code_comments`, force unwraps, image accessibility labels, length limits | Linux (Docker) |
| Complexity | lizard via `scripts/quality/complexity.py` | a Swift function over cyclomatic complexity 10, 40 lines or 5 parameters | Linux |
| Duplication | jscpd 5.4.4 | any duplicated block of 60 tokens and 6 lines or more | Linux |
| Secrets | gitleaks 8.24.3 (checksum verified) | a secret in the PR's commits or in the working tree | Linux |
| Build, unit tests, UI tests, dead code | `xcodebuild`, `xccov`, XCUITest on iPhone 16, Periphery | a build warning (warnings are errors, strict concurrency), a failing unit or integration test, a failing UI test among those selected, unused code | macOS 15, Xcode 16.4 |
| Base coverage from cache, Base coverage, measured | Actions cache, `scripts/quality/base_coverage.sh` | the base commit's coverage is neither cached nor measurable | Linux, macOS only on a cache miss |
| Coverage gate | `scripts/quality/coverage_gate.py` | coverage below the floors or below the base commit | Linux |
| Quality gate | `scripts/quality/gate.py` | any job above did not succeed; the UI job may be skipped only when the selection is `none` | Linux |
| Branch name and PR description | `scripts/quality/pr_meta.py` | the branch is not `feature/`, `bug/` or `hotfix/`, or a PR template section is missing or empty | Linux |

Thresholds live in one place, `quality/config.json`:

- coverage of the app target: at least 80% in total, at least 70% for each file the PR adds or changes, and no drop against the base commit, in total or per file (0 points allowed);
- complexity: cyclomatic complexity 10, 40 lines and 5 parameters per function.

Unit tests and integration tests share the `JRStationsMapTests` target and always run in full. Integration tests are the ones that exercise several real parts together (for example a data loader with a real bundled file); put them under `JRStationsMapTests/Integration/` once such code exists.

## A pull request

```mermaid
flowchart TD
    PR[PR opened or updated] --> META[PR meta: branch name and description sections]
    PR --> CH[changes: validate e2e map, select UI tests]
    PR --> SC[scripts: ruff, script tests, shellcheck, actionlint]
    PR --> FMT[format: swift-format]
    PR --> LINT[lint: SwiftLint, no comments]
    PR --> CX[complexity: lizard]
    PR --> DUP[duplication: jscpd]
    PR --> SEC[secrets: gitleaks]
    CH --> UNIT[unit: one build with warnings as errors, unit tests, selected UI tests, Periphery]
    CH --> BASE[baseline: base coverage from the cache, measured on macOS only on a miss]
    UNIT --> COV[coverage: gate against the floors and the base commit]
    BASE --> COV
    CH --> MODE{selection mode}
    MODE -->|selected or full| UI[UI tests step in the unit job, on the same build]
    MODE -->|none| SKIP[UI tests step skipped]
    MODE -->|error| RED[changes fails]
    UI --> UNIT
    SKIP --> UNIT
    SC --> GATE
    FMT --> GATE
    LINT --> GATE
    CX --> GATE
    DUP --> GATE
    SEC --> GATE
    UNIT --> GATE
    COV --> GATE
    RED --> GATE
    CH --> GATE[Quality gate]
    GATE -->|every job succeeded| GREEN[Ready for review]
    GATE -->|anything else| BLOCK[Blocked]
    META --> GREEN
```

All Linux jobs start at the same time; the unit job and the base coverage start as soon as `changes` has picked the UI tests (a few seconds). The unit job builds once, with coverage, and runs the unit tests and then the selected UI tests on that build and the same simulator. It used to be two macOS jobs that each built the app, which took two of the five macOS runners the account gets at a time and left one of them queued when several pull requests ran together. The Quality gate is the single check to require in branch protection, together with "Branch name and PR description".

## Runs that are replaced, not waited for

```mermaid
flowchart LR
    P1[push 1] --> R1[Quality run 1]
    P2[push 2 to the same branch] --> R2[Quality run 2 starts at once]
    R2 -. supersede job cancels .-> R1
    M[push to main or the nightly run] --> RM[runs to the end, never cancelled]
```

- A new push to a branch starts its Quality run at once, and that run's first job (`supersede`) cancels the older Quality runs of the same branch that are still going. The checks always describe the newest commit and nobody waits for a run about code that no longer exists. With a concurrency group instead, the new run had to sit as "pending" until the old one finished cancelling: 25 seconds at the median, but 5 minutes at the 90th percentile and up to 11 minutes when the old run had a macOS job still starting.
- PR meta and Record snapshots runs use a concurrency group per branch that cancels the older run; pull requests from forks use one for Quality too, because their token cannot cancel runs.
- Runs on `main` and the nightly run are never cancelled: they save the coverage baseline that pull requests compare against.
- Labels do not start or restart the Quality workflow. Labels such as `snapshots:record` or `data:refresh` used to restart it on the same commit, which threw away a run in progress.
- A commit pushed by a workflow (Record snapshots and Data refresh push such commits) does not start pull request checks on its own: GitHub holds such runs as "approval required". The workflow that pushed it starts Quality and PR meta itself with `scripts/quality/run_pr_checks.sh BRANCH PR`, which dispatches both on the branch. A dispatched run checks the branch head against its merge base with the target branch, attaches its checks to that commit, and is replaced by the next push like any other run. Any new workflow that commits to a pull request branch ends with that script and needs `actions: write`. Removing and adding a label to get checks to run is no longer needed.
- Every job has a timeout, and uploads of test results run only when a job failed and stop after 5 minutes. A stuck upload once held the whole run on `main` for 45 minutes and turned it red.

## Which UI tests a PR runs

`quality/e2e-map.json` sorts every tracked file into one of four kinds. The selection looks at each file the PR adds, changes or deletes (`git diff --name-status --no-renames base...HEAD`):

```mermaid
flowchart TD
    F[Changed file] --> A{matches fullSuite?}
    A -->|yes| FULL[run the whole UI suite]
    A -->|no| B{UI test class file?}
    B -->|added or changed| ONE[run that test class]
    B -->|deleted| NOTHING[nothing to run]
    B -->|no| C{matches a feature's sources?}
    C -->|yes| FEAT[run that feature's UI tests]
    C -->|no| D{matches noUiImpact?}
    D -->|yes| NOTHING
    D -->|no| ERR[error: map the file first]
```

Then for the whole PR:

```mermaid
flowchart LR
    S[All files classified] --> E{any unmapped?}
    E -->|yes| X[mode error, changes job fails]
    E -->|no| G{any fullSuite file?}
    G -->|yes| FULL[mode full]
    G -->|no| T{any tests collected?}
    T -->|yes| SEL[mode selected: only those classes]
    T -->|no| NONE[mode none: UI job skipped]
```

- `fullSuite` holds what every screen depends on: the Xcode project, the app entry point, assets, shared UI test support, the map itself and the scripts and workflows that run UI tests.
- A feature lists its source globs and its UI test classes. When the app grows, each screen or flow becomes a feature, for example `map` with `JRStationsMap/Map/**` and `MapUITests`.
- `noUiImpact` holds what cannot change what the app shows: docs, lint configs, unit tests, the other quality scripts and workflows. Deleted files are classified too, so removing a file also needs a matching entry.
- Add the label `e2e:full` to a PR to force the whole suite. The label is read when the run starts, so it applies from the next push; to apply it to the current commit, re-run the Quality run.
- `validate` runs on every PR over the whole tree, so the map cannot drift: a new Swift file without a mapping, a UI test class that no feature owns, or a mapping that points at nothing fails the `changes` job.

## Coverage against the base commit

```mermaid
flowchart TD
    T[unit job: unit tests with coverage] --> X[xccov report for JRStationsMap.app]
    C{baseline job: cache coverage-main-BASE_SHA or coverage-base-BASE_SHA?}
    C -->|hit| B[baseline from cache]
    C -->|miss| W[baseline-measure job, in parallel with the unit job: worktree at the base commit]
    W --> H{base has a unit test target?}
    H -->|yes| R[run its unit tests, read its coverage]
    H -->|no| E[empty baseline]
    R --> B
    E --> B
    X --> G
    B --> G[coverage job: total and changed-file floors, no drop in total or per file]
```

Every push to `main` saves its coverage in the Actions cache under `coverage-main-<sha>`. A PR reads the entry for its base commit, so the comparison is against exactly the code it merges into. If that entry is missing, a separate macOS job builds the base commit in a worktree and measures it while the PR's own unit tests run, and the PR keeps the result under `coverage-base-<sha>` so its next pushes skip the measurement. The baseline used to be measured after the PR's own tests, in the same job, which added about 5 minutes to a third of the runs.

## Build and simulator

`scripts/quality/xcode.sh` builds with `build-for-testing` and then runs `test-without-building`. In CI the `build` mode builds both test targets once, and the test modes run with `XCODE_SKIP_BUILD=1` against that build; so the log shows how long each phase took, and prints Xcode's build timing summary after the build. It picks the simulator by name on the newest iOS runtime (`scripts/quality/simulator.py`), boots it in the background while the build runs, and runs the tests on that simulator instead of on a parallel-testing clone. Swift packages are kept in `build/SourcePackages` and cached between runs under a key made from the package references in the Xcode project.

## On main and every night

```mermaid
flowchart TD
    P[push to main] --> Q[Quality workflow, full UI suite]
    Q --> S[save coverage as the next baseline]
    N[every day 18:00 UTC, 03:00 JST, or by hand] --> Q2[Quality workflow, full UI suite]
    N --> M[UI suite on iPhone 16, iPhone 16 Pro Max, iPhone SE 3rd generation]
    M --> R[each device runs the suite up to 3 times and stops at the first failure]
    R --> F[a test that fails once in three runs shows up as flaky]
```

## Running it yourself

On a Mac with Xcode 16.4:

```sh
brew install swiftlint gitleaks periphery node
pip3 install -r scripts/quality/requirements.txt
git commit ...
scripts/verify.sh
```

The script prints one line per check and exits non-zero if any failed. It refuses to run with uncommitted changes or with a tool missing, so a skipped check never looks like a pass. Agents follow `.claude/skills/verify/SKILL.md` and report in the PR with the format given there.

## Branch protection

The checks only block merges once `main` requires them. In the repository settings, under Branches, add a rule for `main` that requires a pull request and the status checks **Quality gate** and **Branch name and PR description**.

## Changing the pipeline

Thresholds, lint rules and the map are code like any other and change through a PR. A change that relaxes a threshold or disables a rule says so in the PR's "How" section, and the reviewer decides.
