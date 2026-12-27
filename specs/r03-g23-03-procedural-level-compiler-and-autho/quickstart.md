# Quickstart: R03-G23-03

All commands from the repository root; relative paths; one test run at a time in the foreground, each under 540 s. The
run-check wrapper and all argvs are in plan.md §Run-checks. Measured values: the table at the end.

## 1. Before starting

```bash
git status --short --branch && git log --oneline -3
python3 scripts/migration_ledger.py next
pgrep -fl xcodebuild; pgrep -fl "swift-build|swift-test"
git diff --stat 13335b7f8 HEAD -- Packages/ExperiencesRound03/AuroraGeode        # empty before 7498771c0
```

## 2. Bootstrap the resource (lead)

Done by `7498771c0`; kept for a rebuild from nothing. Create
`Packages/ExperiencesRound03/AuroraGeode/Core/Resources/AuroraGeodeCurriculum.json` holding `{}` and one LF, and add to
the `AuroraGeodeCore` target in `Packages/ExperiencesRound03/Package.swift`:

```swift
                path: "AuroraGeode/Core",
                resources: [.copy("Resources/AuroraGeodeCurriculum.json")]),
```

## 3. Compile, measure, write

```bash
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter AuroraGeodeCompilerTests/counterEqualsTheSolver
env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeProbeTests
env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter AuroraGeodeProbeTests/writeCurriculum
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter AuroraGeodeCurriculumTests/loadTimeIsPrinted          # PROBE load, budget 1.0 s
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter AuroraGeodeRecompileTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter AuroraGeodeOracleTests
```

Expected (and measured): accepted 92, 57, 99, 38, 14 over the ten probe cases; attempts 236, 309, 197, 872, 2,482;
`curriculum-model-digest equal`; compile 37.7 s; `PROBE load` 0.335 s; every recompile and proof case at most 10 s (the
longest 8.7 s, after the split of places 11 … 19). If the digest differs, compare the printed `slot` lines with research
D7 and find the first slot that differs; do not record a pin (`pin-set` would fail).

## 4. Record and pin

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests \
  --skip AuroraGeodeCurriculumPinSetTests      # twice, exit 0, same digest
# the lead writes the digest into AuroraGeodeCurriculumTests.pinnedCatalogDigest
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCurriculumTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCurriculumPinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests
```

Commit; then write the resource a second time and check `git diff --exit-code` on it.

## 5. Simulator (iOS 27.2 only)

Prepare `<export>` as plan.md §Simulator route describes, then:

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing AuroraGeodeCoreTests --result-name r03g2303-core-27
```

## 6. CI mirror

Copy the group a filter from `.github/workflows/ci.yml` into the command of row 28. Below 459 s: continue. At 459 s or
more: move `AuroraGeode` to a new group at the next free letter (h at the reconcile; plan.md §CI), run both mirrors,
commit `ci.yml` before pushing.

## 7. Close

```bash
python3 scripts/check_public_api.py
python3 scripts/validate_docs.py
python3 scripts/validate_autocreator.py
python3 scripts/test_scripts.py -k '__main__.[A-L]*'      # alone, then [M-Z]*, then 'tool_tests_*'
python3 scripts/planning_index.py build
python3 scripts/build_catalog.py --check                   # last
python3 scripts/prepush_scan.py
```

## Reading a failure

| Symptom | Look at |
|---|---|
| `recipe(index:reason:)` from `compile` | the draw order; authored seeds use 1000 + i |
| `exhausted` | the printed counts against research D1 |
| Counter differs from solver | corner ties: `exits` may return two facets |
| Probe counts differ but the catalog is equal | the probe band is 0-based |
| `load()` throws `resource` after the write | the build copied the old file; build again |

## Measured values (filled at implement)

From the run-check records (2026-12-26; `elapsed_seconds` with the build, each exit 0; counts as logged). "after
<check>" marks a figure whose check has no record yet.

| Check | Measured |
|---|---|
| `baseline-head` | no file listed |
| `documented-decls-before` / `documented-decls` | 140 / 208 declarations, 0 undocumented |
| `documented-api` | 56 shared names used, 56 documented |
| `build` | 5.4 s (warm) |
| `counter-solver` | 15.7 s; 1 test with 6 cases, 3.6 s |
| `probe-full` | 124.4 s; 5 tests in 1 suite, 108.4 s; accepted 92, 57, 99, 38, 14 of 1,000 |
| `resource-write` | 94.4 s; 1 test, 38.0 s; compile 37.7 s; 72,253 bytes; model digest equal; 110 of 110 solves agree |
| `load-measure` | 12.6 s; `PROBE load seconds=0.335 entries=100` |
| `recompile-measure` | 51.3 s; 2 tests, 40.6 s; 8 cases, the longest 8.0 s |
| `proof-measure` | 83.9 s; 4 tests, 72.6 s; the oracle case of places 11 … 19 took 12.9 s, so it was split |
| `proof-measure-r2` | 97.3 s; 4 tests, 81.3 s; 9 + 9 cases, the longest proof 8.7 s, the longest oracle 7.6 s |
| `probe` | 18.6 s; 5 tests in 1 suite, 3.4 s; accepted 12, 12, 12, 6, 1 of 100 |
| `host-core` / `host-core-r2` | 58.4 s / 59.5 s; 175 tests in 14 suites; digest `264830f1…` in both |
| `pin` / `pin-set` | 16.2 s, 23 tests in 1 suite / 11.2 s, 1 test in 1 suite |
| `host-core-r3` | 62.8 s; 176 tests in 15 suites |
| `g2301-unchanged` / `g2302-unchanged` | no file listed |
| `round03-curricula` | 365.8 s; 23 curriculum suites, 560 tests |
| `api-baseline` | "public declarations: 6571; undocumented: 0" |
| `type-check-scan` | 0 slow expressions; 25 files compiled again after their objects were removed (`-r2`; the first run reused old objects) |
| `compile-time` (release) | 127.7 s with the build; 0.02, 0.05, 0.18, 0.35 and 1.76 s for bands 1 … 5 |
| `resource-write-r2` / `resource-equal` | 48.5 s; compile test 36.1 s; digest `264830f1…`, 72,253 bytes, model digest equal / no file listed |
| `vc-unchanged` | exit 0, no change |
| `core-27` | 65 s with the build; 176 tests in 15 suites, 52.8 s; digest `264830f1…` equal to the pin |
| `ci-mirror-a` | 353 s |
| `script-tests-a` / `-b` / `-c` | exit 0; 557, 508 and 356 tests |
| `ci-read` | CI read deferred (run 52036946061 pending on 2026-12-26) |
| `catalog` | exit 0, last run-check before the seal |
| Digest on iOS 26.5 | after X-R03-G23 |
