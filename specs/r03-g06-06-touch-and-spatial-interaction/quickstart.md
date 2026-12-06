# Quickstart: R03-G06-06 — Gradient Locksmith interaction

Validation only; contracts in [contracts/interaction.md](contracts/interaction.md), types in
[data-model.md](data-model.md), lifts in [research.md](research.md) D8.

## Host

```bash
swift test --package-path Packages/VisualCore --filter "RingTwistCameraTests|SteppedCommitWrapTests|SceneSelectionCycleTests|SceneAnnouncementsLevelEndedTests|SceneInputRangesRefusalTests|ScenePickerTouchPickTests|SphereFramingReframedTests|SelectionHighlightCoverageTests"
swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicHelix|RippleClockwork|PrismSymphony'
swift test --package-path Packages/ExperiencesRound03 --filter 'HarmonicArchipelago|ColorAlchemySpires|GradientLocksmith'
```

Expected: the lifted pieces' tests; the 16 touch transcripts (SC-001), the keyboard and accessibility transcripts
(SC-004), the 11 refusal cases (SC-005), the replay digest pin (SC-006), the picking fixtures (SC-002), the camera
transcripts (SC-003) and the highlight twin cases (SC-007) pass; every adopter's pinned transcript digests, scene
digests and tests are unchanged.

## Simulators (iOS 27.2, then 26.5)

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name g0606-vcr-27 --only-testing VisualCoreUITests/SceneInteractionViewTests --only-testing VisualCoreUITests/SceneInputHostTests --only-testing VisualCoreRenderingTests/HighlightUniformsTests
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name g0606-gl-27 --only-testing GradientLocksmithSceneTests/GradientLocksmithInteractionTests --only-testing GradientLocksmithExperienceTests/GradientLocksmithInputTests --only-testing GradientLocksmithExperienceTests/GradientLocksmithLookParityTests --only-testing GradientLocksmithExperienceTests/GradientLocksmithLitStillTests
```

The adopters' `*InputTests`, `*InteractionTests`, `*LookParityTests` and lit still classes run in their own chunks
on both runtimes (shared shader and view code changed). Stills: run the input tests with an absolute
`TEST_RUNNER_VC_WRITE_STILLS` exported in the shell (never in argv) pointing at
`docs/apps/gradient-locksmith/stills-input/ios27` (and `ios26`), then
`python3 scripts/compare_stills.py --dir docs/apps/gradient-locksmith/stills-input` — at most 2/255 per channel
between runtimes (SC-008).

## Gate checks

API baseline (`check_public_api.py --update`, then `check_public_api.py`), documented API per changed source folder,
package manifests of the six games (`check_package_manifest.py --experience <id> --write`), docs, script tests
alone, the reference regression in two chunks, and the catalog check last.
