# Quickstart: R03-G05-06 — Color Alchemy Spires interaction

Validation only; contracts in [contracts/interaction.md](contracts/interaction.md), types in
[data-model.md](data-model.md).

## Host

```bash
swift test --package-path Packages/VisualCore --filter "CarryGestureTests|SelectionHighlightTests|SceneInputRangesTests"
swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpires
swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicArchipelago|HarmonicHelix|PrismSymphony|RippleClockwork"
```

Expected: the 16 touch transcripts (SC-001), the keyboard and accessibility transcripts (SC-004), the 12 refusal cases
(SC-005), the replay digest pin (SC-006), the picking fixtures (SC-002), the camera transcripts (SC-003) and the
highlight twin cases (SC-007) pass; the adopters' pins, digests and tests are unchanged.

## Simulators (iOS 27.2, then 26.5)

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name g0506-ui-27 --only-testing VisualCoreUITests/SceneInputHostTests --only-testing VisualCoreUITests/SceneInputBridgeTests
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --result-name g0506-cas-27 --only-testing ColorAlchemySpiresSceneTests/ColorAlchemySpiresInteractionTests --only-testing ColorAlchemySpiresExperienceTests/ColorAlchemySpiresInputTests --only-testing ColorAlchemySpiresExperienceTests/ColorAlchemySpiresLookParityTests
```

Stills: run the input tests with `TEST_RUNNER_VC_WRITE_STILLS=$PWD/docs/apps/color-alchemy-spires/stills-input/ios27`
(and `ios26`), then `python3 scripts/compare_stills.py --dir docs/apps/color-alchemy-spires/stills-input` — at most
2/255 per channel between runtimes (SC-008). The adopters' input, interaction and parity classes run in their own
chunks.

## Gate checks

API baseline (`check_public_api.py --update`, then `check_public_api.py`), documented API per changed source folder,
package manifests of the five games (`check_package_manifest.py --experience <id> --write`), docs, script tests
alone, the reference regression in two chunks, and the catalog check last.
