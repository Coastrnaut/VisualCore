# Quickstart: R03-G19-04 — Pendulum Timeglass scene compiler

Commands the lead runs, in order, from the repository root. Every evidence command goes through
`python3 scripts/migration_ledger.py run-check --gate R03-G19-04 --name <name> [--timeout S] -- <argv>` with the exact
argv of plan §Run-checks; the plain commands below are the same argvs for reading. Nothing here touches a device
(ImplementationLock-100 is not recorded).

## 0. Before

```bash
git status --short --branch && git log --oneline -3
pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'    # must print nothing before an install
git status --short -- Packages/VisualCore Packages/VisualCoreRendering Packages/ExperiencesRound03   # own files only
ls .autonomy/migration/checks/R03-G18-04.ci-mirror-c.json    # must exist before the lift's install (analyze A2)
git log -1 --format=%h 234d47211..HEAD -- Packages/ExperiencesRound03/PendulumTimeglass \
  Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+HueGlyph.swift \
  Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlineHueGlyphTests.swift \
  Packages/VisualCore/Tests/VisualCoreScenesTests/MeshOutlineGlyphShapeTests.swift   # empty: base stays 234d47211
python3 .autonomy/private/lead-scripts/g1904/run_all.py    # prediction digest a99cf75d…, 26 of 26 reproduced
python3 .autonomy/private/lead-scripts/g1904/derive.py     # derived digest f1a6d69d… (plan companion beside the model)
python3 .autonomy/private/lead-scripts/g1904/refusal_population.py   # population 3428 … locked 1180 (analyze A5)
```

Run-checks: `baseline`, `documented-decls-before` (210), `pt-core-unchanged`.

## 1. The lift (agent A drafts; the lead installs)

```bash
swift test --package-path Packages/VisualCore --filter 'MeshOutlineGlyphShapeTests|MeshOutlineHueGlyphTests'
python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes
python3 scripts/check_public_api.py --update    # review: exactly one added line, glyphShape; none removed
python3 scripts/check_public_api.py
swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests      # cv-unchanged
swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests    # po-unchanged
swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests
```

Run-checks: `host-shared`, `documented-api`, `api`, `type-check-scan-vc`, `cv-unchanged`, `cv-pins`, `po-unchanged`,
`po-pins`, `documented-decls-cv`, `documented-decls-po`, `host-visualcore-scenes`. Commit the lift alone (source,
tests, API baseline line, `Packages/VisualCore/README.md` sentence after :833), `prepush_scan.py`, push.

## 2. Scene (host)

```bash
# Package.swift: PendulumTimeglassSceneTests with the probe file only (phase 1)
swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneProbeTests        # probe
# install agent B's sources and agent C's tests, the scene target and product
swift build --package-path Packages/ExperiencesRound03 --build-tests                                     # build-scene
swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests \
  --skip PendulumTimeglassPinSetTests                                                                    # host-scene
# the same again (host-scene-a2); pin the five PROBE scene-digest values only when two exit-0 runs on one tree
# print equal values (each log: exactly five lines ^PROBE scene-digest pt-0[02468]1 [0-9a-f]{64}$)
swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests             # host-scene-r2
swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassPinSetTests            # pin-set
```

Run-checks: `probe`, `build-scene`, `host-scene`, `host-scene-a2`, `host-scene-r2`, `pin-set`, `probe-r2`,
`no-glyph-copy-pt`. Commit the scene (sources, tests, probe, pins, manifest entries).

## 3. CI mirror (after the scene commit, before its push; alone)

```bash
grep -n "filter: 'PhasePrism" .github/workflows/ci.yml     # re-read group c's filter at the scene commit
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter 'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PendulumTimeglass|'\
'TimeLockLabyrinth|PhaseGarden|MoireObservatory'    # one argument (adjacent quoted strings join)
```

`ci-mirror-c` exit 0: ≤ 432 s push; 432 … 459 s push with a recorded warning; above 459 s move Pendulum Timeglass to
group e (a dated `ci.yml` comment, the filter written out, in its own commit after the scene commit; analyze A7),
then `ci-mirror-e` and `ci-mirror-c-r2`, both ≤ 432 s, before the push (research D9). A `ci-mirror-c` rerun after a
failure that is not the move is `ci-mirror-c-a2` (analyze A9). No other gate's group-c mirror runs between the
probe's install and this check.

As run (2026-12-26): `ci-mirror-c` 465.4 s, so Pendulum Timeglass moved to group e (`1c6db33e2`), then:

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass'   # ci-mirror-e 143.3 s
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter 'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|TimeLockLabyrinth|'\
'PhaseGarden|MoireObservatory'    # ci-mirror-c-r2 331.6 s (group c without PendulumTimeglass)
```

## 4. Simulators and stills

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-27.2 --action test --only-testing PendulumTimeglassSceneTests PendulumTimeglassExperienceTests \
  --result-name r03g1904-sim-27                       # and sim-26.5 / r03g1904-sim-26, in parallel
# The still tests read VC_WRITE_STILLS as a folder and write <folder>/<id>.png (as PhotonOrchardStillTests do),
# so the exported value is the absolute path of the runtime's folder, set in the shell, never in an argv.
export TEST_RUNNER_VC_WRITE_STILLS="$PWD/docs/apps/pendulum-timeglass/stills/ios27"
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-27.2 --action test \
  --only-testing PendulumTimeglassExperienceTests/PendulumTimeglassStillTests --result-name r03g1904-stills-27
export TEST_RUNNER_VC_WRITE_STILLS="$PWD/docs/apps/pendulum-timeglass/stills/ios26"
# … the same with sim-26.5 and r03g1904-stills-26; then unset TEST_RUNNER_VC_WRITE_STILLS
(cd docs/apps/pendulum-timeglass/stills/ios27 && shasum -a 256 pt-001.png pt-021.png pt-041.png pt-061.png \
  pt-081.png > SHA256SUMS)                            # and ios26; each line equal to its PROBE still line
python3 scripts/compare_stills.py --dir docs/apps/pendulum-timeglass/stills   # stills-compare (≤ 2/255; sums)
```

Run-checks: `build-experience`, `sim-27`, `sim-26`, `stills-27`, `stills-26`, `stills-compare`. Commit the 10 PNGs,
the two `SHA256SUMS` and the experience targets.

## 5. Close

```bash
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass \
  --baseline .build/r03g1904-pt-api.txt --update      # documented-decls: 281 (Core 210, Scene 60, Experience 11)
swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 \
  --filter PendulumTimeglassSceneTests.probeCompileTimeOfTheLargestLevel     # compile-time (printed)
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 \
  projectm-reference-ios27 projectm-reference-ios26
python3 scripts/validate_docs.py
python3 scripts/test_scripts.py -k '__main__.[A-L]*'   # then [M-Z]*, then tool_tests_*; alone, --timeout 900
gh run list --workflow ci.yml --branch main --limit 3
python3 scripts/build_catalog.py --check               # last
```

Run-checks: `documented-decls`, `type-check-scan`, `compile-time`, `reference-1`, `reference-2`, `pt-in-group-c`,
`manifest-none`, `docs`, `script-tests-a/b/c`, `ci-read`, `pt-core-unchanged-r2`, `catalog`. README (R03-G19 row,
package row, date) and `docs/automatedtesting.md` before `docs`; converge and implement until nothing is appended;
seal and record.

## Expected values (model; reproduced by the plan step's scratch draft)

| Value | Expected |
|---|---|
| Records digest, 200 curriculum scenes at the focus tick | `616bd19971dd9c7750c04dd2798833c7cda69d5a18dd5162038b69e8426762e5` |
| Counts digest (kinds and four rows' counts per scene) | `ab655c67c607b4d1385a616d8d068794fd551910936e1773066ff38e7655c28c` |
| Row sums over 800 scenes | 707,161 / 535,273 / 424,769 / 312,833; 0 step-downs; 8 … 18 parts |
| Largest / least scene | pt-093 target 6,726 (tick 9) / pt-011 start 1,638 (tick 3) |
| Every tick at row 3 | 1,548 scenes, largest 3,032 |
| Rules bound vertices / triangles | 24,535 / 36,488; 22,547 / 33,876; 15,477 / 9,688; 14,233 / 8,036 |
| Cache keys over the 466 witness settings | 1,795 per row (max 38: pt-081, pt-100) |
| Witness steps (dial, echoes, pendulum, verdict changed) | 366: 366, 366, 343, 159 |
| Verdict parts | 119 of 200 |
| Still records digests | pt-001 `c14dd812…`, pt-021 `8b1dd4bb…`, pt-041 `ddfab9a5…`, pt-061 `f443e5da…`, pt-081 `a22dc984…` |
| Fixture records digests | fx-small start `295620c3…`, solution `1818e8ca…`; cx-swap start `a48d2960…`; cx-after solution `fc1ef2b1…`; wide start `0f5fc4f6…` |
| Step-down seam (pt-093 target, tier 0) | budget 5,000 → row 2 (4,040); 3,000 → `.budget(tier: 0, vertices: 3032)` |
| Declarations | VisualCoreScenes +1 (6,519 → 6,520 at `64eb91fc1`, re-read at the install); Pendulum Timeglass 210 → 281 |

Scene digests are not predicted; they are pinned by the RECORD rule. The scratch draft's values (`ef0263e5…`,
`c67f099c…`, `ace6f955…`, `438ede83…`, `36fb7c02…` for pt-001 … pt-081) are a cross-check only.

The installed code printed every value of this table that the probe prints (`probe-r2`, 2026-12-26).

## Measured values

From the run-check records (2026-12-26; `elapsed_seconds`, each exit 0; counts as logged). `<…>` marks a figure not
yet recorded.

| Check | Measured |
|---|---|
| `host-shared` / `host-visualcore-scenes` | 7.5 s, 10 tests in 2 suites / 29.4 s, 836 tests in 83 suites |
| `api` | "public declarations: 6520; undocumented: 0" (the `glyphShape` line at :3798) |
| `cv-unchanged` / `po-unchanged` | 83.2 s, 61 tests in 6 suites / 65.1 s, 31 tests in 3 suites (pins unchanged) |
| `probe` (phase 1) | 12.5 s, 1 test in 1 suite, 8 lines equal to the model |
| `build-scene` | 9.7 s |
| `host-scene` / `host-scene-a2` | 98.3 s / 93.7 s, 32 tests in 2 suites, five equal digests |
| `host-scene-r2` / `pin-set` | 100.4 s, 33 tests in 3 suites / 11.9 s, 1 test in 1 suite |
| `probe-r2` (phase 2) | 87.2 s, 2 tests in 1 suite, 343 PROBE lines, `PROBE replay-all-ms 7152.9` |
| `host-scene-r3` / `pin-set-r2` | 114.3 s, 34 tests in 3 suites / 8.8 s, 1 test in 1 suite |
| Pinned scene digests | pt-001 `ef0263e5…`, pt-021 `c67f099c…`, pt-041 `ace6f955…`, pt-061 `438ede83…`, pt-081 `36fb7c02…` (research D11) |
| `ci-mirror-c` / `ci-mirror-e` / `ci-mirror-c-r2` | 465.4 s (moved) / 143.3 s / 331.6 s |
| `build-experience` | 6.4 s |
| `sim-27` / `sim-26` | 147.8 s / 134.4 s; 34 tests in 3 suites and 3 in 1 each; five digests equal to the host |
| `stills-27` / `stills-26` / `stills-compare` | exit 0; coverage drawn 1.0, stray 0.0; hashes equal across runtimes; worst 0/255 |
| `documented-decls` / `type-check-scan` / `compile-time` | 281 / 0; no slow expression; pt-093 8.246 ms |

The shared walks' times per run are in research §Measurements at implement.
