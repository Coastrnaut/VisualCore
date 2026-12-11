# Quickstart: R03-G08-06 — Phase Prism interaction

Validation only; contracts in [contracts/interaction.md](contracts/interaction.md), types in
[data-model.md](data-model.md), lifts in [research.md](research.md) D8.

## Host

```bash
swift test --package-path Packages/VisualCore --filter "TwistSessionReframeTests|ResetViewMovedTests|SceneHistoryTitleTests|VertexCodeBoundsTests|SceneTestGeometryTests"
swift test --package-path Packages/ExperiencesRound03 --filter 'PhasePrism|BesselFountain|GradientLocksmith|HarmonicArchipelago'
swift test --package-path Packages/ExperiencesRound03 --filter 'PrismSymphony|RippleClockwork|HarmonicHelix|ColorAlchemySpires'
```

Expected: the 16 touch transcripts (SC-001), the keyboard and accessibility transcripts (SC-004), the 11 refusal
cases (SC-005), the replay digest pin (SC-006), the 64-point picking fixtures on 3 levels (SC-002), the camera
transcripts (SC-003) and the highlight twin cases (SC-007) pass; the R03-G08-04 scene digests and the R03-G08-05 look
digest are unchanged. The lifts' tests pass and every adopter's pinned transcript digests, scene digests and tests are
unchanged.

## Simulators (iOS 27.2 and 26.5 in parallel; separate DerivedData)

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name g0806-pp-27 --only-testing PhasePrismSceneTests/PhasePrismInteractionTests --only-testing PhasePrismExperienceTests/PhasePrismInputTests --only-testing PhasePrismExperienceTests/PhasePrismLookParityTests --only-testing PhasePrismExperienceTests/PhasePrismLitStillTests
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --result-name g0806-pp-26 --only-testing PhasePrismSceneTests/PhasePrismInteractionTests --only-testing PhasePrismExperienceTests/PhasePrismInputTests --only-testing PhasePrismExperienceTests/PhasePrismLookParityTests --only-testing PhasePrismExperienceTests/PhasePrismLitStillTests
```

Stills: run the input tests with an absolute `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell (never in argv)
pointing at `docs/apps/phase-prism/stills-input/ios27` (and `ios26`), then
`python3 scripts/compare_stills.py --dir docs/apps/phase-prism/stills-input` — at most 2/255 per channel between
runtimes (SC-008). The five R03-G08-05 lit stills are rerun with nothing selected and must stay byte-identical
(SC-007).

## Gate checks

Docs, ci-local halves a and b (Phase Prism is in half b's filter), script tests alone, and the catalog check last.
Because VisualCore changes (the D8 lifts): the API baseline (`check_public_api.py --update`, then
`check_public_api.py`), documented API per changed source folder, every changed packaged adopter's
`docs/apps/<game>/package-manifest.json` rewritten, and the reference regression in two chunks.
