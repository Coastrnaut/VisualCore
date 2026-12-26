# Quickstart: R03-G23-03

All commands from the repository root; relative paths; one test run at a time in the foreground, each under 540 s. The
run-check wrapper and all argvs are in plan.md §Run-checks. Measured values are filled in at implement.

## 1. Before starting

```bash
git status --short --branch && git log --oneline -3
python3 scripts/migration_ledger.py next
pgrep -fl xcodebuild; pgrep -fl "swift-build|swift-test"
git diff --stat 13335b7f8 HEAD -- Packages/ExperiencesRound03/AuroraGeode        # expected: empty
```

## 2. Bootstrap the resource (lead)

Create `Packages/ExperiencesRound03/AuroraGeode/Core/Resources/AuroraGeodeCurriculum.json` holding `{}` and one LF, and
add to the `AuroraGeodeCore` target in `Packages/ExperiencesRound03/Package.swift`:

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

Expected: accepted 92, 57, 99, 38, 14 over the ten probe cases; attempts 236, 309, 197, 872, 2,482;
`curriculum-model-digest equal`; compile about 36 … 44 s; `PROBE load` about 0.3 s; every recompile and proof case at
most 10 s. If the digest differs, compare the printed `slot` lines with research D7 and find the first slot that
differs; do not record a pin (`pin-set` would fail).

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
more: move `AuroraGeode` to a new group at the next free letter (plan.md §CI), run both mirrors, commit `ci.yml`
before pushing.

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
