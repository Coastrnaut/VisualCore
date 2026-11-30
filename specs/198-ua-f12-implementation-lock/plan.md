# Implementation Plan: UA-F12 — ImplementationLock-100: independent verification of all 100 experiences

**Branch**: `198-ua-f12-implementation-lock` (spec directory only; work on `main`) | **Date**: 2026-11-30 | **Spec**:
[spec.md](spec.md)

**Input**: Feature specification from `specs/198-ua-f12-implementation-lock/spec.md` (five clarifications, binding).

## Summary

Add the lock mechanism all three lock gates use: a lock mode in `scripts/verify_experiences.py` that verifies a set
(`free`, `premium`, `all`) from a clean tree and fresh build products in bounded, resumable pieces; a shared module
`scripts/lock_manifest.py` that plans the pieces, writes the versioned manifest and validates it; and the ledger rule
in `scripts/migration_ledger.py` that records a lock gate only from a valid manifest at the sealed revision and treats
a lock as stale after a change of tracked app or framework source. No app or framework Swift source changes. The
tooling is proven on fixtures; on the real repository the free set's plan and dry run, and real `prepare`, Starlight
Surveyors, `audits` and `release` pieces are run (clarification Q2). Audit: [research.md](research.md) §0. Data:
[data-model.md](data-model.md). Contract: [contracts/lock-cli.md](contracts/lock-cli.md). Quickstart:
[quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Python 3 (standard library only), as the existing tools.
**Primary Dependencies**: `git`, `xcrun simctl`, `xcrun xcresulttool`, `xcodebuild` through the existing
`scripts/xcodebuild_package.py`, `scripts/xcodebuild_app.py`, `scripts/release_check.py` and the UA-F09 driver.
**Storage**: tracked manifests `docs/verification/lock-*.json` and `implementation-lock-100.json`; ignored run state
`.autonomy/verify/lock-<set>/state.json`, build products `Build/DerivedData/lock-<set>/`, reports under
`.autonomy/logs/`.
**Testing**: host script tests `scripts/tests/test_lock_manifest.py`, `test_verify_lock.py`, `test_ledger_lock.py`
(fixture repository in a temporary folder, injected command runner, no simulator); the real pieces as run-checks.
**Target Platform**: the reference macOS host; the script tests also run on CI's `ubuntu-latest` checks job.
**Project Type**: verification and ledger tooling for the one iOS app.
**Performance Goals**: every piece under 540 s; every script test under 10 s.
**Constraints**: no device, no network, no model calls; no Swift change; one writer per file; tests short.
**Scale/Scope**: 100 launch experiences; 7 pieces per experience plus about 65 shared pieces (365 for the free set).

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No renderer change; the pieces rerun the existing rendering tests. | PASS |
| II App-neutral public API | No public VisualCore symbol changes; no API baseline update (research R9). | PASS |
| II-a Preserve the reference and prove it | `External/projectm-ios` untouched; the reference regression runs in two chunks. | PASS |
| III Explicit GPU lifecycle and thread ownership | No GPU code; tools are single-process, write state and manifests whole via temp-file rename. | PASS |
| IV Host-testable domain logic, test-first | Fixture tests are written before the code they prove (tasks order). | PASS |
| V Implementation before devices | The device guard gets stricter (stale lock refused); no device action. | PASS |
| VI Evidence over assertion | A lock is recorded only from a validated manifest of hashed evidence; skipped tests fail. | PASS |
| VII Native, accessible UI | No UI change; system accessibility audits stay with the device campaign (owner ruling). | PASS |
| VIII Public APIs, privacy, truthful capabilities | The release piece rechecks symbols; manifests carry no device identifiers. | PASS |
| IX Bounded untrusted input | Manifests with unknown schema, missing fields or bad hashes are refused, never migrated. | PASS |
| X Licensing and provenance | No new content; manifests record provenance (commit, tree, tools). | PASS |
| XI One app and stable experience identity | Entries are matched to the catalog's ids and tiers exactly. | PASS |
| XII One purchase and no advertising | Premium entries need passing purchase scenarios; no purchase code here. | PASS |
| XIII Code-driven visuals | Unchanged. | PASS |

Post-design re-check: unchanged, all PASS.

## Project Structure

```text
specs/198-ua-f12-implementation-lock/   spec, plan, research, data-model, quickstart, contracts/lock-cli.md, tasks
scripts/lock_manifest.py                 new     piece plan, manifest schema 1, write, validate, staleness, --validate
scripts/verify_experiences.py            modify  --lock <set> with --plan, --piece, --next, --manifest, --dry-run;
                                                 APP_DERIVED from VISUALCORE_DERIVED_ROOT
scripts/xcodebuild_package.py            modify  derived data under VISUALCORE_DERIVED_ROOT (default Build/DerivedData)
scripts/xcodebuild_app.py                modify  default --derived-data under VISUALCORE_DERIVED_ROOT
scripts/migration_ledger.py              modify  record of lock gates validated; validate re-checks locks and staleness;
                                                 guard-device refuses a stale lock
scripts/tests/test_lock_manifest.py      new     schema, counts, tiers, hashes, purchase, hardware list, staleness
scripts/tests/test_verify_lock.py        new     cleanliness, freshness, resume, commit change, skips, manifest
scripts/tests/test_ledger_lock.py        new     record refusals and acceptance, validate, guard-device, re-lock
docs/verification/README.md              modify  the lock manifests and the re-lock procedure
Auto-Creator.md                          modify  section 22.4/22.5: "As built by UA-F12" (in place)
docs/automatedtesting.md                 modify  the lock commands and tests
README.md                                modify  at the record
```

**Dependency direction**: `verify_experiences.py` and `migration_ledger.py` import `lock_manifest.py`;
`lock_manifest.py` imports neither (pure functions over paths, JSON and an injected `git` runner).

**Public API**: none of the Swift packages change. The command-line interface is
[contracts/lock-cli.md](contracts/lock-cli.md).

**Lifecycle and thread ownership**: each command is one process; the lock run state and manifests are written to a
temporary file and renamed; the UA-F09 driver's `.autonomy/verify/lock` file keeps two verification runs from
overlapping; a piece killed at its limit leaves no state entry, so it is rerun.

**Schemas**: manifest schema 1 (data-model.md); run state is untracked and versionless (deleted by `prepare`). No
migration: an unknown schema is refused.

## Tests by layer

- **Host (script tests, seconds):** the three new test files on fixtures; the existing `VerifyDriverTests` and
  ledger tests keep passing.
- **Package tests on iOS 27.x and 26.5 simulators:** unchanged; run as lock pieces (`rendering-27/26`,
  `<id>/package-27/26`) for Starlight Surveyors in this feature.
- **App UI tests:** unchanged; the `ui-*` pieces reuse the release-check chunks (planned, dry run here).

## Commands

See quickstart.md. Gate evidence: `script-tests`, `lock-plan`, `lock-dry-run`, `lock-prepare`, `lock-sts-host`,
`lock-sts-package-27`, `lock-sts-package-26`, `lock-app-build`, `lock-sts-scenarios-27a`, `-27b`, `-26a`, `-26b`,
`lock-audits`, `lock-release`, `ledger-validate`, `guard-device-refuses`, the Stage One runs and `reference-1`, `reference-2`.

## Rollback

Revert the commits; the new manifests are not written by this feature (only by the lock gates), the run state and
build products are ignored folders, and the ledger file is unchanged by this feature's code paths until a lock gate
is recorded.

## Parallel work (owner ruling of 2026-11-13)

The lead writes `scripts/lock_manifest.py`'s interface first (signatures and docstrings); then agents draft in
isolated copies: A `scripts/tests/test_lock_manifest.py` and the module body; B the driver's lock mode and
`scripts/tests/test_verify_lock.py` plus the `VISUALCORE_DERIVED_ROOT` edits of the two xcodebuild wrappers; C the
ledger changes and `scripts/tests/test_ledger_lock.py`. The lead installs, runs the script tests alone, runs the real
pieces one at a time and writes the documents.

## Complexity Tracking

None.
