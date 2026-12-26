# Quickstart: R03-G18-04 — Wavefront Weaver scene compiler

How to reproduce the gate's evidence from the repository root. Every command is run through `python3
scripts/migration_ledger.py run-check --gate R03-G18-04 --name <name> [--timeout S] -- <argv>` with the exact argv of
plan §Run-checks; the commands below are those argvs (the `git log` base read, `pgrep` and the `export` lines are
shell steps of the lead, not run-checks). Relative paths only in every argv.

## 0. Before

```bash
git status --short --branch
pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'   # must print nothing before an install or a run
python3 .autonomy/private/lead-scripts/g1804/run_all.py         # 28/28 reproduced; prediction digest 6f10fdb8…
python3 .autonomy/private/lead-scripts/g1804/derive.py          # derived constants; derived digest d3f26ce3…
git log -1 --format=%h 4af6bec4e..HEAD -- Packages/ExperiencesRound03/WavefrontWeaver \
    Packages/ExperiencesRound03/PhotonOrchard Packages/VisualCore/Sources/VisualCoreScenes \
    Packages/VisualCore/Tests/VisualCoreScenesTests            # base rule (empty: 4af6bec4e)
git diff --exit-code --stat 4af6bec4e -- Packages/ExperiencesRound03/WavefrontWeaver \
    Packages/ExperiencesRound03/PhotonOrchard Packages/VisualCore/Sources/VisualCoreScenes \
    Packages/VisualCore/Tests/VisualCoreScenesTests            # baseline
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver \
    --baseline .build/r03g1804-ww-api-before.txt --update      # "public declarations: 222; undocumented: 0"
git diff --exit-code --stat 4af6bec4e -- Packages/ExperiencesRound03/WavefrontWeaver/Core \
    Packages/ExperiencesRound03/WavefrontWeaver/CoreTests      # ww-core-unchanged
```

`derive.py` was written at the plan step (it imports `wwscene`, `wwrules` and `wwfixtures` unchanged); at analyze it
was found only in a session temporary folder, so the lead copies it beside the model before the briefs (T-002).
Both live under the git-ignored `.autonomy/private/`; they are the independent model, not evidence.

## 1. The shared layout and Photon Orchard's forwarding

```bash
git grep --no-index -c -E -e '"id":"R03-G17-04",.*"status":"pass","attempts":' -- \
    .autonomy/migration/ledger.json                             # g1704-recorded: exit 0 only once R03-G17-04 passed
timeout 540 swift test --package-path Packages/VisualCore --filter LatticeLayoutTests   # 5 tests in 1 suite
python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes
python3 scripts/check_public_api.py                             # "public declarations: 6519; undocumented: 0"
timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc \
    -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests   # 31 in 3
python3 scripts/compare_line_range.py 4af6bec4e \
    Packages/ExperiencesRound03/PhotonOrchard/SceneTests/PhotonOrchardSceneTests.swift 243 247
git grep --no-index -L -F -e 'size.x - 1) / 2' -e 'size.y - 1) / 2' -e '/ 2 + groundMargin' -- \
    Packages/ExperiencesRound03/PhotonOrchard/Scene/PhotonOrchardSceneCompiler.swift   # lists the file, exit 0
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard \
    --baseline .build/r03g1804-po-api.txt --update             # "public declarations: 302; undocumented: 0"
timeout 540 swift build --package-path Packages/ExperiencesRound03 --target PhotonOrchardScene \
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100
```

`check_public_api.py --update` (no `--packages`) writes the three new baseline lines; the diff of
`docs/api/visualcore-public-api.txt` is reviewed to exactly +3 / −0 before `api` runs.

## 2. Scene (host)

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneProbeTests  # probe
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests                           # build-scene
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests \
    --skip WavefrontWeaverPinSetTests                          # host-scene, then host-scene-a2 (RECORD runs)
# pin the five PROBE scene-digest values only when two exit-0 runs on one tree print equal values
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneTests   # host-scene-r2
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverPinSetTests  # pin-set
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverSceneProbeTests  # probe-r2
git grep --no-index -L -F -e 'size.x - 1) / 2' -e 'size.y - 1) / 2' -e 'Mesh.flatPrism' -- \
    Packages/ExperiencesRound03/WavefrontWeaver/Scene/WavefrontWeaverSceneCompiler.swift   # no-layout-copy-ww
```

## 3. CI mirror (after the scene commit, before its push; alone, ≤ 432 s)

```bash
git grep --no-index -n -E -e "filter: 'PhasePrism.*WavefrontWeaver" -- .github/workflows/ci.yml   # ww-in-group-c
C='PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PendulumTimeglass|'
C="${C}TimeLockLabyrinth|PhaseGarden|MoireObservatory"
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter "$C"   # ci-mirror-c (9 games)
```

(The run-check argv is one line with the whole filter in one quoted argument, plan row 21; the shell variable here only
wraps the display. The pipes are regular-expression alternation inside one quoted argument.)

The filter is group c's at ci.yml:316 (`561d3e0fe`), re-read at the scene commit. Last measured group c mirror:
350.2 s (`R03-G23-02.ci-mirror-c`); expected with the scene suites 390 … 420 s; measured 374.9 s on `8fdb4372d`
(exit 0, no move). Above 459 s the fallback of research D9 runs (`ci-mirror-d` only while group d's latest recorded
mirror is ≤ 432 s, else `ci-mirror-e`, then `ci-mirror-c-r2`); the move is its own commit.

## 4. Simulators and stills

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-27.2 --action test --only-testing WavefrontWeaverSceneTests WavefrontWeaverExperienceTests \
    --result-name r03g1804-sim-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-26.5 --action test --only-testing WavefrontWeaverSceneTests WavefrontWeaverExperienceTests \
    --result-name r03g1804-sim-26
# The still tests read VC_WRITE_STILLS as a folder and write <folder>/<id>.png (as PhotonOrchardStillTests do),
# so the exported value is the absolute path of the runtime's folder, set in the shell, never in an argv.
export TEST_RUNNER_VC_WRITE_STILLS="$PWD/docs/apps/wavefront-weaver/stills/ios27"
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-27.2 --action test --only-testing WavefrontWeaverExperienceTests/WavefrontWeaverStillTests \
    --result-name r03g1804-stills-27
export TEST_RUNNER_VC_WRITE_STILLS="$PWD/docs/apps/wavefront-weaver/stills/ios26"
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-26.5 --action test --only-testing WavefrontWeaverExperienceTests/WavefrontWeaverStillTests \
    --result-name r03g1804-stills-26
unset TEST_RUNNER_VC_WRITE_STILLS
```

`sim-27` and `sim-26` run in parallel (R03-G17-04's pair took 440.6 s and 427.0 s that way after a foreign load,
R03-G16-05's 148.8 / 148.0 s; run them one after the other if the pair passes 432 s again); the stills runs each take
their own exported folder; no `VC_RUN_AUDITS`. Still
tests run only on these two runtimes. PNGs land in `docs/apps/wavefront-weaver/stills/ios27/ww-0X1.png` and
`ios26/ww-0X1.png` (10 files; the test creates the folder). The lead then writes `SHA256SUMS` in each folder (`shasum
-a 256` of the five PNGs, run in the folder) and compares every hash with its `PROBE still` line.

As executed (2026-12-26): `sim-27` 124.7 s and `sim-26` 128.0 s in parallel, `stills-27` 12.5 s and `stills-26`
14.0 s one after the other (simulator figures). The exported folders were `docs/apps/wavefront-weaver/stills/ios27`
and `docs/apps/wavefront-weaver/stills/ios26`; each holds ww-001, ww-021, ww-041, ww-061 and ww-081 (5,763, 3,950,
4,043, 5,797 and 7,650 bytes) and `SHA256SUMS`, committed in `340d4c9bf`; every hash equals its `PROBE still` line
and the two runtimes' files are equal.

## 5. Close

```bash
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/WavefrontWeaver \
    --baseline .build/r03g1804-ww-api.txt --update             # "public declarations: 292; undocumented: 0"
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck \
    -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100
timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 \
    --filter WavefrontWeaverSceneTests.probeCompileTimeOfTheLargestLevel   # compile-time: PROBE scene-compile-ms
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 \
    projectm-reference-ios27 projectm-reference-ios26
git grep --no-index -L -F -e PhotonOrchard -e VisualCoreScenes -e WavefrontWeaver -- \
    docs/apps/bessel-fountain/package-manifest.json            # manifest-none (one file per check; nine manifests)
python3 scripts/validate_docs.py
python3 scripts/test_scripts.py -k '__main__.[A-L]*'           # --timeout 900; then [M-Z]*, then tool_tests_*, alone
gh run list --workflow ci.yml --branch main --limit 3
python3 scripts/build_catalog.py --check                       # last
python3 scripts/prepush_scan.py                                # after every commit
```

## Expected values (model; reproduced by the plan step's scratch draft)

| Value | Expected |
|---|---|
| Rows 0 … 3 over 800 scenes | 552,009 / 367,969 / 298,593 / 180,017 vertices; 0 step-downs |
| Largest / least | ww-084 target 5,687 (row 0) … 2,085 (row 3); ww-019 start 949 … 243 |
| Rules bound | 18,532 / 12,436 / 10,724 / 6,604 vertices, 12 parts |
| Records digest (200 scenes) | `bc5fd415f3d91c44ac862b4c44bd657baaedca9eefd68cf3242dce8a0f9b79b5` |
| Counts digest | `d58c69f3ea5e1c2fcd1a00045b67dfc2685d7e24a15fe73f8570628fe6842fc7` |
| Fixture records digests | fx-small start `6daba1f4…`, solution `55b48fee…`, cx-coherence `70c67b02…`, cube `dc58463d…` |
| Cache keys | 584 over 100 witnesses (ww-099 12); ≤ 96 entries of 128 |
| Step check | 415 steps: shells both 377, flip 17, none 21; nodes 273; marks 211 |
| Probe lines | 340 promised, 0 `PROBE error` |
| API | VisualCoreScenes 6,519 declarations (+3); Wavefront Weaver 292; Photon Orchard 302 |
| Scene digests | RECORD (two agreeing exit-0 host runs), then equal on iOS 27.2 and 26.5 |

## Measured values

From the run-check records and their logs (2026-12-26, every check exit 0; research §Measurements at implement holds
the full table). Simulator figures are not device evidence.

| Value | Measured |
|---|---|
| Rows 0 … 3 over 800 scenes | `PROBE rows_sum` 552,009 / 367,969 / 298,593 / 180,017 (`probe-r2`); 0 step-downs (`everySceneFitsItsTier`) |
| Largest / least | `PROBE largest` ww-084 target 5,687 / 3,895 / 3,247 / 2,085; `PROBE least` ww-019 start 949 / 603 / 457 / 243 |
| Rules bound | `PROBE rules_bound` 18,532 / 12,436 / 10,724 / 6,604 vertices, 12 parts, largest 6,080 / 3,392 / 3,392 / 1,472 |
| Records and counts digests | `PROBE records_digest bc5fd415…`, `PROBE counts_digest d58c69f3…` (the model's) |
| Cache keys | `PROBE cache_keys total 584` |
| Step check | `PROBE steps total=415 moves=285 turns=130 … shells-both=377 shells-flip=17 shells-none=21 nodes=273 marks=211` |
| Probe lines | 341 PROBE lines in `probe-r2` (the 340 promised and `PROBE replay-all-ms 26624.6`), 0 `PROBE error` |
| Replay of all 515 witness states | twice each at tier 3, 515 equal, 515 distinct digests; 26,624.6 ms (`probe-r2`) |
| Sweep | `scene-tests sweep-ms` 17,787.5 … 18,375.0 in the host scene runs, 11,263.3 in `probe-r2` |
| Compile time | `PROBE scene-compile-ms ww-084 7.240` (`compile-time`, release; under 50 ms) |
| Host runs | `host-scene` 38.4 s and `host-scene-a2` 32.8 s (30 tests in 2 suites), `host-scene-r2` 35.3 s (31 in 3), `host-scene-r3` 61.1 s (32 in 3), `probe-r2` 62.9 s, `pin-set` 8.9 s |
| Group c mirror | `ci-mirror-c` 374.9 s alone on `8fdb4372d` (no move) |
| Simulators | `sim-27` 124.7 s, `sim-26` 128.0 s (32 + 3 tests each); `stills-27` 12.5 s, `stills-26` 14.0 s |
| Scene digests | ww-001 `682663d0…`, ww-021 `9660842a…`, ww-041 `c2c53a25…`, ww-061 `4237452e…`, ww-081 `3c45d375…`; equal on the host, iOS 27.2 and 26.5 |
| Stills | coverage drawn 1.0, stray 0.0 for all five on both runtimes; hashes equal across runtimes |
| API | VisualCoreScenes 6,519 declarations (+3); Wavefront Weaver 292; Photon Orchard 302; 0 undocumented |
| Photon Orchard | `po-unchanged` 31 tests in 3 suites with the five pins (128.1 s) |
