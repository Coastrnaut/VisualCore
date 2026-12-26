# Quickstart: R03-G24-03 (planned commands, 2026-12-26; values are the model's or estimates until measured)

Every command runs from the repository root through `python3 scripts/migration_ledger.py run-check --gate R03-G24-03
--name <name> -- <argv>` (plan §Run-checks); relative paths only; one heavy run at a time; `pgrep -fl xcodebuild` and
`pgrep -fl "swift-build|swift-test"` first.

## 0. The model (lead, before agents start)

```bash
python3 -I -B .autonomy/private/lead-scripts/g2403/run_all.py | tail -2   # about 56 s
```

Expected last lines: `## catalog digest b1f4607195e45f4ed73c4fb5730b20a8dd17de59838fc82cfb624d524ab5aa02` and
`prediction digest 9e69f0698d724d365d72b2e8dd3e01e9d3737cf210418022b653c10f7b0ad93e` (with the R03-G24-01/02 models
re-run from `lead-scripts/g2401` and `g2402`; `VC_G24_REFS=skip` leaves them out and changes the prediction digest).

## 1. Lift L1 (Branch A; own window; lift commit)

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter HexSymmetryTests          # 8 tests
python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath
python3 scripts/check_public_api.py --update      # reviewed: exactly +9 / −0 on N, the count of `api-before` at T-001
python3 scripts/check_public_api.py               # "public declarations: N + 9; undocumented: 0"
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter 'SnowflakeFoundryCoreTests|GeodeLocksmithCoreTests'
python3 scripts/prepush_scan.py && git push origin main
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 \
  reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```

Branch B instead: `lift-present`, `lift-lines`, `host-vc-math` (plan §Run-checks), no reference regression.

## 2. Curriculum (curriculum commit)

```bash
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter SnowflakeFoundryCurriculumProbeTests                     # 13 ranges equal research D9; `loadSeconds` skips
env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter SnowflakeFoundryCurriculumProbeTests/writeCurriculum      # PROBE curriculum-digest b1f46071…
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter SnowflakeFoundryRecompileTests                            # every PROBE recompile ≤ 10 s
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter SnowflakeFoundryCurriculumProbeTests.loadSeconds          # load-measure: PROBE load-seconds ≤ 1.0
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter SnowflakeFoundryCoreTests --skip SnowflakeFoundryCurriculumPinSetTests   # twice: host-core, -r2
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumPinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests
```

## 3. Simulator (one iOS 27.x pass, from a git-archive export outside ~/Documents)

Commit first; export `git archive HEAD` into the scratch export folder; APFS-clone
`External/projectm-ios/Build/ANGLEFrameworks` into the same relative place of the export; then:

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing SnowflakeFoundryCoreTests --result-name r03g2403-core-27
```

iOS 26.5 runs at X-R03-G24 (CLAUDE.md rule 7), not here (open point O7).

## 4. Close

`ci-mirror-a` alone (fallback moves per plan §CI); script tests a, b, c alone; README row and testing doc; `docs`,
`autocreator`; `ci-read` (or the deferral stated); `/speckit-converge` until nothing is appended; `catalog` last.

## Expected values (model or estimate)

| Quantity | Value |
|---|---|
| Catalog digest | `b1f4607195e45f4ed73c4fb5730b20a8dd17de59838fc82cfb624d524ab5aa02` (model) |
| Generated attempts per band | 103, 106, 117, 188, 658 (model) |
| Full probe accepted of 1,000 | 198, 243, 144, 75, 31 (model) |
| Generated move medians | 1, 2, 3, 4, 5 (model) |
| Authored search indices | 7, 0, 67, 9, 28, 8, 39, 31, 36, 12 (model) |
| HexSymmetry image digest | `4b2d03095bc66259ec01284d068880fd5954d90504944b7f1b5464e72d1be94f` (model = scratch Swift) |
| VisualCore declarations | N + 9 (Branch A; N read at T-001) |
| Snowflake Foundry declarations | 205, 69 more than before (analyze, compiled stub) |
| Whole compile, Swift serial debug | about 33 s (estimate, research D2) |
| Worst recompile case | about 7.5 s serial (estimate, research D8) |
| `load()` of 100 entries | at most 1.0 s required; 0.3 … 0.5 s expected (host debug; research D8) |
| Group a mirror | 335.4 s before; about 360 … 400 s with this gate alone (estimate, research D11) |
