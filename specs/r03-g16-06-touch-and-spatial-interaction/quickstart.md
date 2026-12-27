# Quickstart: R03-G16-06 — Color Vaults interaction

This is a validation guide only. Contracts are in [contracts/interaction.md](contracts/interaction.md), types in
[data-model.md](data-model.md), the lift in [research.md](research.md) D8, and the attested argvs in
[plan.md](plan.md) §Run-checks.

## Host

```bash
swift test --package-path Packages/VisualCore --filter ScenePickCacheTests
swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassInteractionTests
swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsHighlightTwinTests
swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLookPinTests
swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsInteractionTests
```

Results (host, 2026-12-26: 5, 31, 8, 1 and 39 tests in the order above, all passed):
- these pass: the 16 touch transcripts (SC-001), the pinned-gate transcripts (US2), the keyboard and accessibility
  transcripts and the elements on five levels (SC-004), the 10 refusal cases (SC-005), the replay digest pin
  (SC-006), the 64-point picking fixtures on cv-001, cv-041 and cv-081 (SC-002), the camera transcripts (SC-003) and
  the highlight twin cases (SC-007, host part);
- unchanged: the five R03-G16-04 scene digests, the R03-G16-05 look digest `5c9ae0cc…0b30`, and Polar Waveglass's
  interaction digest `7205d0a3…ac53` after it adopts L1.

Run each test command in its own call, never with a trailing `&`, and never while another swift, xcodebuild or
script-test run is active (`pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` first).

## Simulator (iOS 27.2, one pass, from an export outside ~/Documents)

Since 2026-12-26 simulator runs started under ~/Documents block in `open()`. After committing the sources and tests:

```bash
# 1. a fresh export of HEAD in the session scratchpad (outside ~/Documents)
#    (this gate's own folder; never remove another gate's export)
rm -rf <scratchpad>/vc-export-g1606 && mkdir -p <scratchpad>/vc-export-g1606
git archive HEAD | tar -x -C <scratchpad>/vc-export-g1606
# 2. the ANGLE frameworks the VisualCoreRendering binary targets need (not in a git archive)
mkdir -p <scratchpad>/vc-export-g1606/External/projectm-ios/Build
cp -c -R External/projectm-ios/Build/ANGLEFrameworks <scratchpad>/vc-export-g1606/External/projectm-ios/Build/
# 3. the cold build on its own 540 s limit (plan row 45, sim-build-27-x)
python3 <export>/scripts/xcodebuild_package.py \
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 \
  --action build-for-testing
# 4. the stills switch in the shell, never in the argv
mkdir -p <scratchpad>/vc-export-g1606/docs/apps/color-vaults/stills-input/ios27
export TEST_RUNNER_VC_WRITE_STILLS=<scratchpad>/vc-export-g1606/docs/apps/color-vaults/stills-input/ios27
# 5. the tests, on the built export, by a relative path from the repository root (plan row 27)
python3 <export>/scripts/xcodebuild_package.py \
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing ColorVaultsSceneTests/ColorVaultsInteractionTests ColorVaultsExperienceTests/ColorVaultsInputTests \
  ColorVaultsExperienceTests/ColorVaultsHighlightParityTests \
  --result-name r03g1606-sim-27-x
```

(The attested argv is one line, as plan row 27 writes it; `<scratchpad>` is the session scratchpad. Steps 1, 2
and 4 are preparation, not evidence; the tick names the exported HEAD.)

Results (`sim-27-x-r2`, 39 + 9 + 5 tests):
- every interaction `PROBE` line equal to the host's (`interaction-host-3`) once dictionary entries are sorted,
  digest included (SC-001, SC-006);
- input view: touch bridging, key commands, one element per gate and room (SC-004);
- highlighted gate, floor and beacon within 2/255 of `VaultShading` (SC-007);
- 9 input stills (a gate selection, a room selection and a pending-turn preview for cv-001, cv-041 and cv-081) with
  `SHA256SUMS`, each selection's rise printed as `PROBE input-highlight <level> …` (SC-008, this runtime);
- the five R03-G16-05 lit stills unchanged with nothing selected (`ColorVaultsInputTests`,
  `PROBE input-lit-unchanged`, each digest equal to its line in the committed `stills-lit/ios27/SHA256SUMS`).

Then copy the nine named stills from `<export>/docs/apps/color-vaults/stills-input/ios27` into the repository and run
`stills-copy-equal` (`compare_stills.py --a <repo copy> --b <export folder> --ids cv-001-gate … cv-081-preview
--limit 0`, the nine names of plan §Project Structure). iOS 26.5 and the cross-runtime comparison of SC-008 are made
at X-R03-G16 (plan open point O3, ruled).

If the export build still stalls (for example on the ANGLE frameworks), examine the log tail and process list first,
then use an APFS clone of the working tree instead, as `R04-F03.reference-2-x` did. It did not stall on 2026-12-26.

## Measured values (2026-12-26)

Times are the records' elapsed seconds, build included; they are simulator and host figures, never device figures.

| Check | Seconds | Measured |
|---|---|---|
| `probe-r2` | 34.7 | at most 40 pickables, 0 coding failures; ring extents 58.17 … 65.55, 21.06 … 23.56, 7.87 … 8.42 points |
| `visualcore-lift` | 12.3 | 5 tests in 1 suite |
| `visualcore-tests` | 58.4 | 851 tests in 85 suites |
| `pw-adopt-host` | 63.6 | 31 tests; digest `7205d0a3…ac53` unchanged |
| `api`, `documented-decls` | 0.5, 0.1 | 6,556 and 486 declarations, 0 undocumented |
| `reference-1`, `reference-2-x` | 55.7, 51.4 | 3 of 3 and 4 of 4 steps |
| `look-twin` | 15.7 | 8 tests; farthest hue 9.87°; solved floor's smallest mean rise 0.1147; held star's largest fall 0.0150 |
| `look-pin` | 14.3 | 1 test; look digest unchanged |
| `interaction-host-1`, `-2`, `-3` | 89.9, 32.0, 123.4 | 39 tests each (25.8, 17.2, 61.0 s of tests); digest `90414106…7a29` three times |
| `host-scene-all` | 297.9 | 108 tests in 8 suites (248.4 s of tests) |
| `type-check-scan-vc`, `type-check-scan` | 10.7, 96.4 | no expression reported slow |
| `sim-build-27-x` | 154.3 | the cold build |
| `sim-27-x-r2` | 154.9 | 39 + 9 + 5 tests; `sim-27-x` before it failed in one test (69.1 s, exit 65) |
| `stills-copy-equal` | 3.1 | 9 stills, worst 0/255 |
| `ci-mirror-d`, `ci-mirror-f` | after ci-mirror | after ci-mirror |
| `script-tests-a`, `-b`, `-c` | after the checks | after the checks |

From `interaction-host-3` (equal in `sim-27-x-r2`): picking 64 of 64 on cv-001, cv-041 and cv-081; parity 16 of 16 by
keyboard and 16 of 16 by accessibility; 21 gates touched, the pointers of 9 hidden; 22 drift sweeps.

From `sim-27-x-r2`:

| Value | Measured | Limit |
|---|---|---|
| Highlight against the twin, 11 grids | 0 or 1 of 255 | 2 of 255 |
| Variant at strength 0 and for uncovered codes, 11 grids | byte-equal to the base program | equal |
| Uniform vectors of classes 6, 7, 8 | 44, 32, 31 | 44 |
| Luminance rise of gate 1 on cv-001, cv-041, cv-081 | 0.1976, 0.2395, 0.1711 | at least 0.05 |
| Luminance rise of chamber 1 on cv-001, cv-041, cv-081 | 0.1408, 0.1301, 0.1338 | at least 0.05 |
| Highlighted pixels picked as gate 1, cv-001 and cv-041 | 67 of 67, 65 of 65 | all |
| Elements, keys and commands on cv-081 | 17, 12, 31 | 17, 12, – |
| R03-G16-05 lit stills with nothing selected | five digests unchanged | equal |

Not measured: the interaction's memory (under 1 MB) and the pickables' memory (under 0.3 MB) are arithmetic; touch
latency and feel belong to the device campaign.

## Carried forward to X-R03-G16 (iOS 26.5)

Nothing of this gate ran on iOS 26.5. The X gate runs the three classes of `sim-27-x` on `sim-26.5` with
`TEST_RUNNER_VC_WRITE_STILLS` naming `docs/apps/color-vaults/stills-input/ios26` of the export, copies the nine PNGs,
writes their `SHA256SUMS`, and compares the runtimes:

```bash
python3 scripts/compare_stills.py --dir docs/apps/color-vaults/stills-input --limit 2
```

What must hold is in tasks.md §Carry-forward to X-R03-G16.

## Gate checks

- Because VisualCore changes (L1): the API baseline (`check_public_api.py --update`, then `check_public_api.py`), the
  documented API of `VisualCoreScenes`, Polar Waveglass's `docs/apps/polar-waveglass/package-manifest.json` rewritten,
  and the reference regression in two chunks (`reference-1` in the repository, `reference-2-x` from the clone).
- Color Vaults: `documented-decls`, `documented-api-cv-scene`, `documented-api-cv-experience`, `type-check-scan`.
- Color Vaults moved to a new CI group f, then the group d and group f mirrors, each alone; docs, script tests a, b, c
  alone, the CI read (or its deferral by the owner ruling of 2026-12-26, stated as such), converge until nothing is
  appended, and the catalog check last.
