# Quickstart: R03-G17-04 — Photon Orchard scene compiler

How to reproduce the gate's evidence from the repository root. Every command is run through `python3
scripts/migration_ledger.py run-check --gate R03-G17-04 --name <name> [--timeout 540] -- <argv>` with the exact argv
of plan §Run-checks; the commands below are those argvs. Relative paths only.

## 0. Before

```bash
git status --short --branch
pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'   # must print nothing before an install or a run
python3 .autonomy/private/lead-scripts/g1704/run_all.py         # 48/48; prediction digest 12c1f2ac…
python3 .autonomy/private/lead-scripts/g1704/derive.py          # derived constants; derived digest cd94b3f3…
```

The two model scripts live under the git-ignored `.autonomy/private/`; they are the independent model, not evidence.

## 1. The shared outline and Color Vaults' adoption

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter MeshOutlineHueGlyphTests
python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreScenes
python3 scripts/check_public_api.py                             # "public declarations: 6513; undocumented: 0"
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests
python3 scripts/compare_line_range.py a3b068ee9 \
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift 202 206
git grep --no-index -L -F -e glyph.shape -e 'Double.pi / 4' -- \
    Packages/ExperiencesRound03/ColorVaults/Scene/ColorVaultsSceneCompiler.swift   # lists the file, exit 0
```

## 2. Scene (host)

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneProbeTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests \
    --skip PhotonOrchardPinSetTests                             # RECORD runs: host-scene, host-scene-a2
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests   # after pins
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardPinSetTests
```

Read the five digests with the exact pattern `^PROBE scene-digest po-0[02468]1 [0-9a-f]{64}$`; pin them only when two
exit-0 runs on the same tree agree.

## 3. CI mirrors (after the scene commit, before its push; each alone, ≤ 432 s)

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
    --filter 'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard'
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
    --filter 'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PendulumTimeglass|TimeLockLabyrinth|PhaseGarden|MoireObservatory|AuroraGeode|SnowflakeFoundry|GeodeLocksmith'
```

(The run-check argv is one line; the backslashes here only wrap the display. The pipes are regular-expression
alternation inside one quoted argument.)

## 4. Simulators and stills

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-27.2 --action test --only-testing PhotonOrchardSceneTests PhotonOrchardExperienceTests \
    --result-name r03g1704-sim-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-26.5 --action test --only-testing PhotonOrchardSceneTests PhotonOrchardExperienceTests \
    --result-name r03g1704-sim-26
export TEST_RUNNER_VC_WRITE_STILLS=1   # stills only; never in an argv
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-27.2 --action test --only-testing PhotonOrchardExperienceTests/PhotonOrchardStillTests \
    --result-name r03g1704-stills-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-26.5 --action test --only-testing PhotonOrchardExperienceTests/PhotonOrchardStillTests \
    --result-name r03g1704-stills-26
```

Both runtimes may run in parallel; no `VC_RUN_AUDITS`. PNGs land in `docs/apps/photon-orchard/stills/{ios27,ios26}/`.

## 5. Close

```bash
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard \
    --baseline .build/r03g1704-po-api.txt --update             # "public declarations: 302; undocumented: 0"
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 \
    projectm-reference-ios27 projectm-reference-ios26
python3 scripts/validate_docs.py
python3 scripts/test_scripts.py -k '__main__.[A-L]*'           # then [M-Z]*, then tool_tests_*, each alone
gh run list --workflow ci.yml --branch main --limit 3
python3 scripts/build_catalog.py --check                       # last
python3 scripts/prepush_scan.py                                # after every commit
```

## Expected values (model)

| Value | Expected |
|---|---|
| Row sums of 200 scenes (vertices) | 656,410 / 445,354 / 370,506 / 223,642 |
| Largest / least scene, row 0 | po-092 target 7,486 / po-018 start 974 |
| Rules bound, row 0 … 3 | 16,052 / 11,100 / 9,092 / 5,708 (17 parts) |
| Records digest of 200 scenes | `487de9e747ffc4a498ea288904071fd665dfd3eb88f6701f88b3ab4cc4036449` |
| Counts digest of 200 scenes | `ee5a696d069926ee76c1df2097f586f094ff0c5f9b6225dcc95e83bd73bfead4` |
| Prism builds over all witnesses | 753 (po-092 16) |
| Beam ends over 518 settings | emitter 100, fruit 383, leaf 23, loop 45, out 407 |
| Stills, row 0 | po-001 6 / 1,663; po-021 9 / 3,339; po-041 8 / 2,462; po-061 11 / 4,268; po-081 11 / 4,343 |
| Probe lines (phase 2) | 336 |
| API baseline | 6,513 declarations (+1) |
| Photon Orchard documented decls | 225 → 302 |
