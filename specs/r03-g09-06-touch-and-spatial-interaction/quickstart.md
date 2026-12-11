# Quickstart: R03-G09-06 — Polar Waveglass interaction

This is a validation guide only. Contracts are in [contracts/interaction.md](contracts/interaction.md), types in
[data-model.md](data-model.md), and the lift in [research.md](research.md) D8.

## Host

```bash
swift test --package-path Packages/VisualCore --filter PickShapeCodesTests
swift test --package-path Packages/ExperiencesRound03 --filter 'PolarWaveglass|PhasePrism'
```

Expected results:
- these pass: the 16 touch transcripts (SC-001), the keyboard and accessibility transcripts (SC-004), the 11 refusal
  cases (SC-005), the replay digest pin (SC-006), the 64-point picking fixtures on 3 levels (SC-002), the camera
  transcripts (SC-003) and the highlight twin cases (SC-007);
- unchanged: the R03-G09-04 scene digests and the R03-G09-05 look digest;
- L1's tests pass, and Phase Prism's pinned transcript digest, scene digests and tests are unchanged.

## Simulators (iOS 27.2 and 26.5 in parallel; separate DerivedData)

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name g0906-pw-27 --only-testing PolarWaveglassSceneTests/PolarWaveglassInteractionTests --only-testing PolarWaveglassExperienceTests/PolarWaveglassInputTests --only-testing PolarWaveglassExperienceTests/PolarWaveglassLookParityTests --only-testing PolarWaveglassExperienceTests/PolarWaveglassLitStillTests
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --result-name g0906-pw-26 --only-testing PolarWaveglassSceneTests/PolarWaveglassInteractionTests --only-testing PolarWaveglassExperienceTests/PolarWaveglassInputTests --only-testing PolarWaveglassExperienceTests/PolarWaveglassLookParityTests --only-testing PolarWaveglassExperienceTests/PolarWaveglassLitStillTests
```

Phase Prism (the L1a adopter) also gets its interaction and input classes on both runtimes, in their own chunk.

**Stills.**
1. Run the input tests with an absolute `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell (never in argv), pointing
   at `docs/apps/polar-waveglass/stills-input/ios27` (and `ios26`).
2. Run `python3 scripts/compare_stills.py --dir docs/apps/polar-waveglass/stills-input`. It allows at most 2/255 per
   channel between runtimes (SC-008).
3. Rerun the five R03-G09-05 lit stills with nothing selected. They must stay byte-identical to their `SHA256SUMS`
   (SC-007).

## Gate checks

- docs, ci-local half b (Polar Waveglass and Phase Prism are in its filter), script tests alone, and the catalog check
  last;
- because VisualCore changes (L1): the API baseline (`check_public_api.py --update`, then `check_public_api.py`), the
  documented API of the changed source folder, Phase Prism's `docs/apps/phase-prism/package-manifest.json` rewritten,
  and the reference regression in two chunks.
