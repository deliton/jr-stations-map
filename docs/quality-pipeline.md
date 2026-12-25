# Quality pipeline

Every change to this repository, whether an agent or a person wrote it, goes through the checks that it can affect. This page explains what runs, when, and how to work with it. The rules for contributors are in [AGENTS.md](../AGENTS.md).

## The checks

| Check | Tool | Fails when | Runs on |
| --- | --- | --- | --- |
| What is already proven | `scripts/quality/evidence.py` | the label or the proofs cannot be read; see "Work that is not done twice" | Linux |
| Changes and e2e selection | `scripts/quality/e2e_select.py` | a tracked file is not in `quality/e2e-map.json`, a UI test class is unmapped or mapped twice, a mapped test or source no longer exists | Linux |
| Scripts and workflows | ruff, `unittest`, shellcheck, actionlint | Python lint or format, a failing test of the quality scripts, a shell or workflow problem | Linux |
| Swift format | `swift format lint --strict` (Swift 6.1) | any formatting difference from `apps/ios/.swift-format` | Linux (Docker) |
| SwiftLint | SwiftLint 0.59.1, `--strict` | any rule in `apps/ios/.swiftlint.yml`, including `no_code_comments`, force unwraps, image accessibility labels, length limits | Linux (Docker) |
| Complexity | lizard via `scripts/quality/complexity.py` | a Swift or Kotlin function over cyclomatic complexity 10, 40 lines or 5 parameters | Linux |
| Duplication | jscpd 5.4.4 | any duplicated block of 60 tokens and 6 lines or more (Kotlin `import` lines do not count) | Linux |
| Secrets | gitleaks 8.24.3 (checksum verified) | a secret in the PR's commits or in the working tree | Linux |
| Build, unit tests, dead code | `xcodebuild`, `xccov`, Periphery | a build warning (warnings are errors, strict concurrency), a failing unit or integration test, unused code | macOS 15, Xcode 16.4 |
| Base coverage from earlier runs, Base coverage, measured | `scripts/quality/evidence.py`, `scripts/quality/base_coverage.sh` | the base commit's coverage is neither known from an earlier run nor measurable | Linux, macOS only when no run has tested that code |
| Coverage gate | `scripts/quality/coverage_gate.py` | coverage below the floors or below the base commit | Linux |
| UI tests | XCUITest on iPhone 16 | a failing UI test among those selected | macOS 15, Xcode 16.4 |
| Android | `scripts/verify-android.sh` | a comment, a formatting difference, a build or lint warning, a failing unit or screenshot test, or coverage below the floors in the Android app; see "The Android app" | Linux |
| Quality gate | `scripts/quality/gate.py` | any job above did not succeed, or snapshots are being recorded; the UI job may be skipped only when the selection is `none`, and on `main` the build and UI jobs only with a green run of the same code | Linux |
| Branch name and PR description | `scripts/quality/pr_meta.py` | the branch is not `feature/`, `bug/` or `hotfix/`, or a PR template section is missing or empty | Linux |

Thresholds live in one place, `quality/config.json`:

- coverage of the app target: at least 80% in total, at least 70% for each file the PR adds or changes, and no drop against the base commit, in total or per file (0 points allowed);
- complexity: cyclomatic complexity 10, 40 lines and 5 parameters per function.

Unit tests and integration tests share the `JRStationsMapTests` target and always run in full. Integration tests are the ones that exercise several real parts together (for example a data loader with a real bundled file); put them under `apps/ios/JRStationsMapTests/Integration/` once such code exists.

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
    PR --> PLAN[plan: are snapshots being recorded?]
    PLAN --> UNIT[unit: build with warnings as errors, unit tests, Periphery]
    CH --> BASE[baseline: coverage of the base code from the run that tested it, measured on macOS only when there is none]
    UNIT --> COV[coverage: gate against the floors and the base commit]
    BASE --> COV
    CH --> AND[android: format, build, lint, tests, coverage]
    AND --> GATE
    CH --> MODE{selection mode}
    MODE -->|selected or full| UI[ui: XCUITest on iPhone 16]
    MODE -->|none| SKIP[ui skipped]
    MODE -->|error| RED[changes fails]
    SC --> GATE
    FMT --> GATE
    LINT --> GATE
    CX --> GATE
    DUP --> GATE
    SEC --> GATE
    UNIT --> GATE
    COV --> GATE
    UI --> GATE
    SKIP --> GATE
    RED --> GATE
    CH --> GATE[Quality gate]
    GATE -->|every job succeeded| GREEN[Ready for review]
    GATE -->|anything else| BLOCK[Blocked]
    META --> GREEN
```

All Linux jobs start at the same time; they wait only for `changes` to say what the change can affect, and the build and unit tests also for `plan` to read the pull request's labels. The Quality gate is the single check to require in branch protection, together with "Branch name and PR description".

## What runs for which change

A check runs only when the change can affect what it checks. The `changes` job compares the pull request with its base, or a push to `main` with the commit before it, and looks every added, changed, deleted or moved file up in `quality/areas.json`. A moved file counts with its old and its new path.

| The change touches | iPhone jobs, macOS included | Android job | Complexity, duplication | Scripts and workflows |
| --- | --- | --- | --- | --- |
| only `apps/android` | no | yes | yes | no |
| only `apps/ios` | yes | no | yes | no |
| colors, icons, texts or fonts in `apps/ios` that the Android build or its tests read | yes | yes | yes | no |
| `database/`, `data/`, `fonts/`, `scripts/data/schema.sql` | yes | yes | no | yes |
| the other data scripts | no | no | no | yes |
| `quality.yml`, `quality/areas.json`, `quality/config.json`, `scripts/quality/areas.py` | yes | yes | yes | yes |
| a script or workflow of one app only | that app | that app | no | yes |
| docs, READMEs, the license | no | no | no | no |
| a path that no rule names | yes | yes | yes | yes |

The iPhone jobs are Swift format, SwiftLint, the build with its unit tests, the base coverage, the coverage gate and the UI tests. "What is already proven", "Changes and e2e selection", "Secrets", "Branch name and PR description" and the Quality gate run every time.

- **The gate checks the reason.** A skipped job passes the Quality gate only when `changes` succeeded and said `false` for the area of that job. A job that failed, was cancelled or was dropped because GitHub had no runner fails the gate, needed or not, and so does a skip that nobody decided.
- **In doubt, everything runs.** That is the case for a path that no rule names, for a base commit that cannot be read, and for a run started by hand without a pull request. A test fails when a tracked file is in no rule, so a new folder gets one in the pull request that adds it.
- **Every night everything runs** on `main`, whatever changed that day. A push to `main` that skips an app says nothing about it: look at the last run that touched it, or at the nightly one.
- An area belongs to an app when something in the app's build or tests reads it. When a test or a build script starts to read a file from another folder, add that folder to the area.
- The other workflows start only for their own reason: a label (Record snapshots, Record Android snapshots, Data refresh, Station text), a new database on `main` (Data release) or a date.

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
- Runs on `main` and the nightly run are never cancelled: they are the check of what was merged and leave the coverage that pull requests compare against.
- Labels do not start or restart the Quality workflow. Labels such as `snapshots:record` or `data:refresh` used to restart it on the same commit, which threw away a run in progress.
- A commit pushed by a workflow (Record snapshots and Data refresh push such commits) does not start pull request checks on its own: GitHub holds such runs as "approval required". The workflow that pushed it starts Quality and PR meta itself with `scripts/quality/run_pr_checks.sh BRANCH PR`, which dispatches both on the branch. A dispatched run checks the branch head against its merge base with the target branch, attaches its checks to that commit, and is replaced by the next push like any other run. Any new workflow that commits to a pull request branch ends with that script and needs `actions: write`. Removing and adding a label to get checks to run is no longer needed.
- Every job has a timeout, and uploads of test results run only when a job failed and stop after 5 minutes. A stuck upload once held the whole run on `main` for 45 minutes and turned it red.

## Work that is not done twice

The account gets five macOS runners at a time, for every branch together, so a macOS job that repeats work makes every other pull request wait. On 21 December, with up to eight open pull requests, about 30% of the macOS time went to repeated work. Three rules remove it, and none of them changes what has to pass:

```mermaid
flowchart TD
    U[unit job is green] --> UP[proof unit-passed-KEY, with the coverage]
    F[UI job is green with the full suite] --> FP[proof ui-full-passed-KEY]
    M[push to main] --> S{proof for the key of the merge commit?}
    UP --> S
    FP --> S
    S -->|yes| R[main uses that result and names the run]
    S -->|no| B[main builds and tests]
    P[pull request needs the coverage of its base] --> Q{proof for the key of the base?}
    UP --> Q
    Q -->|yes| C[read it]
    Q -->|no, but main is still testing it| W[wait for main]
    Q -->|no, and none is coming| T[measure it and share the result]
```

- **The same code is tested once.** A proof is named with a key: a hash of every file the iPhone jobs depend on, the `ios` area of `quality/areas.json`, workflow and tests included (`areas.py key`). When a pull request is up to date with `main`, merging it gives `main` exactly the files that its last run tested. A change that cannot affect the iPhone app keeps the key, so the next iPhone pull request still finds the coverage of its base. The unit job leaves its coverage as the artifact `unit-passed-<key>` after its last check, and the UI job leaves `ui-full-passed-<key>` when it ran the whole suite. A push to `main` looks for both, and a job whose proof is there is skipped; the Quality gate prints the run it relies on. If the pull request ran only selected UI tests, `main` still runs the whole suite. If the iPhone app on `main` had moved, the key is new and everything runs. A proof older than 7 days, or followed by a failed run of the merged pull request, is not used. Only `main` does this: a pull request always runs its own checks, and the nightly run always builds and tests from scratch.
- **The coverage of the base is not measured again.** A pull request takes the coverage of its base commit from the proof with that key. Right after a merge the proof is the merged pull request's own run. If the build and unit job on `main` is still testing that code, the baseline job waits for it on Linux, up to 90 minutes. If no result comes, because no run tested that code, the unit job on `main` failed or the wait ran out, a macOS job measures it. The result is shared as `base-coverage-<key>-<tools>`, where `<tools>` is a hash of the scripts, the Xcode version and the simulator that measured it, so a pull request that changes how coverage is measured never sets the baseline of another one. The macOS job looks once more before it measures, in case another pull request was faster.
- **No macOS checks while snapshots are being recorded.** Adding `snapshots:record` stops the Quality run in progress and starts one without its macOS jobs, because the unit tests cannot pass before the new references exist. Its Quality gate is red and says so. When the recording ends, with new references or without, it starts the whole Quality run on the newest commit. If the recording itself fails or is cancelled, fix the cause and push, or add the label again. A branch whose own `quality.yml` is older than this rule keeps its checks running.

A merge does not send the other pull requests back to the start either: one without a conflict is not updated with `main` and keeps the checks it has. Two changes that pass separately can still break together, and then the run on `main` turns red after the merge. In that case the merge gives a key that no run has tested, so `main` builds and tests the iPhone app again, the whole UI suite included.

A proof counts only if the artifact comes from a run of the Quality or Nightly workflow in this repository, not from a fork. Proofs are kept for 30 days. If GitHub does not answer after three tries, the jobs run as if there were no proof.

## Which UI tests a PR runs

`quality/e2e-map.json` sorts every tracked file into one of four kinds. The selection looks at each file the PR adds, changes or deletes (`git diff --name-status --find-renames base...HEAD`):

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
- A feature lists its source globs and its UI test classes. When the app grows, each screen or flow becomes a feature, for example `map` with `apps/ios/JRStationsMap/Map/**` and `MapUITests`.
- `noUiImpact` holds what cannot change what the app shows: docs, lint configs, unit tests, the other quality scripts and workflows. Deleted files are classified too, so removing a file also needs a matching entry. A moved file counts in both places, and its old path may be missing from the map.
- Add the label `e2e:full` to a PR to force the whole suite, and with it every other check. The label is read when the run starts, so it applies from the next push; to apply it to the current commit, re-run the Quality run.
- `validate` runs on every PR over the whole tree, so the map cannot drift: a new Swift file without a mapping, a UI test class that no feature owns, or a mapping that points at nothing fails the `changes` job.

## Coverage against the base commit

```mermaid
flowchart TD
    T[unit job: unit tests with coverage] --> X[xccov report for JRStationsMap.app]
    C{baseline job: has a run tested the base commit's iPhone files?}
    C -->|yes| B[coverage of that run]
    C -->|no| W[baseline-measure job, in parallel with the unit job: worktree at the base commit]
    W --> H{base has a unit test target?}
    H -->|yes| R[run its unit tests, read its coverage]
    H -->|no| E[empty baseline]
    R --> B
    E --> B
    X --> G
    B --> G[coverage job: total and changed-file floors, no drop in total or per file]
```

The comparison is against exactly the code the pull request merges into. The baseline used to be saved by the run on `main` only when that run ended, so every pull request updated right after a merge measured the same commit on its own Mac; see "Work that is not done twice" for where it comes from now.

## Build and simulator

`scripts/quality/xcode.sh` builds with `build-for-testing` and then runs `test-without-building`, so the log shows how long each phase took, and prints Xcode's build timing summary after the build. It picks the simulator by name on the newest iOS runtime (`scripts/quality/simulator.py`), boots it when the build has finished, and runs the tests on that simulator instead of on a parallel-testing clone. The first boot of a simulator on a fresh runner starts hundreds of processes: with the boot in the background, the same build took 345 s instead of 80 s on 22 December, and build plus boot 345 s instead of 171 s. The UI modes build the `JRStationsMapUITests` scheme, which holds the app and the UI tests; the unit mode builds the `JRStationsMap` scheme with every target, so warnings and dead code are still checked everywhere. Swift packages are kept in `build/SourcePackages` and cached between runs under a key made from the package references in the Xcode project.

## The Android app

The Android app in `apps/android` has its own job, on Linux, in `.github/workflows/android.yml`. `quality.yml` calls it when a change can affect the Android app, and every night, and the Quality gate needs it. It runs `scripts/verify-android.sh`, the same script that runs on a computer with the Android SDK:

```mermaid
flowchart LR
    C[no code comments] --> F[format: Spotless with ktlint and Compose rules]
    F --> B[build and Android lint, warnings are errors]
    B --> T[unit tests and one screenshot test per preview]
    T --> K[coverage gate on the Kover report]
```

- The limits are the ones of the iPhone app, from `quality/config.json`: cyclomatic complexity 10, 40 lines and 5 parameters per function, at least 80% coverage in total and 70% in each file the pull request adds or changes. Complexity and duplication run in the jobs that check Swift. Functions marked `@Preview` do not count in the coverage.
- The coverage of the base commit is not compared yet: the "no drop" rule covers the iPhone app only.
- Android lint leaves out four rules that turn red when somebody else releases a new version: `AndroidGradlePluginVersion`, `GradleDependency`, `NewerVersionAvailable` and `OldTargetApi`.
- To record the reference pictures of a pull request, add the label `snapshots:record-android`. "Record Android snapshots" draws them on the runner CI uses, commits them to the branch, removes the label and starts the checks again. Look at them in the diff before merging. It does not pause the other checks and does not touch the pictures of the iPhone app.
- A second job, "Flows on a virtual phone", runs `apps/android/scripts/phone.sh`: it builds the app, starts an emulator with Android 15 (a phone that is already connected is used instead), installs the app and walks through the flows in `apps/android/app/src/androidTest`. Those classes are the Android side of `JRStationsMapUITests`: onboarding, home, search, explore, place, navigation, the map, the station page with its stepper and history, the line page, the location, a phone without a connection and the movements. The job keeps the debug APK and a picture of each stop for 14 days. It runs whole whenever the Android checks run: the files of the Android app are under `noUiImpact` in the e2e map, because that map only chooses iPhone UI tests.

## On main and every night

```mermaid
flowchart TD
    P[push to main] --> K{same code already green?}
    K -->|no| Q[Quality workflow, full UI suite]
    K -->|yes| L[Linux checks, coverage gate, and the UI suite unless it ran in full]
    Q --> S[proof and coverage for the next pull requests]
    L --> S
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
