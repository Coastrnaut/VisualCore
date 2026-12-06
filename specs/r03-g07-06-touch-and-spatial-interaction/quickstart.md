# Quickstart: R03-G07-06 — Bessel Fountain interaction

Validation only; contracts in [contracts/interaction.md](contracts/interaction.md), types in
[data-model.md](data-model.md), lifts in [research.md](research.md) D8.

## Host

```bash
swift test --package-path Packages/VisualCore --filter "SceneHitSplitTests|SceneNearestTests|SceneAnnouncementsNumbersTests|TwistGestureStartTests|SteppedCommitUnitStepTests|VertexCodeTrianglesTests|SelectionHighlightRangeTests"
swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain|HarmonicArchipelago|GradientLocksmith|ColorAlchemySpires'
swift test --package-path Packages/ExperiencesRound03 --filter 'PrismSymphony|RippleClockwork|HarmonicHelix'
```

Expected: the lifted pieces' tests; the 16 touch transcripts (SC-001), the keyboard and accessibility transcripts
(SC-004), the 13 refusal cases (SC-005), the replay digest pin (SC-006), the picking fixtures (SC-002), the camera
transcripts (SC-003) and the highlight twin cases (SC-007) pass; every adopter's pinned transcript digests, scene
digests and tests are unchanged.

## Simulators (iOS 27.2 and 26.5 in parallel; separate DerivedData)

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name g0706-vcr-27 --only-testing VisualCoreRenderingTests/HighlightUniformsTests --only-testing VisualCoreRenderingTests/ShaderBundleTests --only-testing VisualCoreUITests/SceneInteractionViewTests
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name g0706-bf-27 --only-testing BesselFountainSceneTests/BesselFountainInteractionTests --only-testing BesselFountainExperienceTests/BesselFountainInputTests --only-testing BesselFountainExperienceTests/BesselFountainLookParityTests --only-testing BesselFountainExperienceTests/BesselFountainLitStillTests
```

The adopters' changed classes run in their own chunks on both runtimes. Stills: run the input tests with an absolute
`TEST_RUNNER_VC_WRITE_STILLS` exported in the shell (never in argv) pointing at
`docs/apps/bessel-fountain/stills-input/ios27` (and `ios26`), then
`python3 scripts/compare_stills.py --dir docs/apps/bessel-fountain/stills-input` — at most 2/255 per channel between
runtimes (SC-008). The R03-G07-05 lit stills are rerun with nothing selected and must stay byte-identical (SC-007).

## Gate checks

API baseline (`check_public_api.py --update`, then `check_public_api.py`), documented API per changed source folder,
package manifests of every changed game (`check_package_manifest.py --experience <id> --write`), docs, ci-local halves
a and b, script tests alone, the reference regression in two chunks (VisualCore changes), and the catalog check last.
