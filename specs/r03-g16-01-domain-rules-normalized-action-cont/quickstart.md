# Quickstart: R03-G16-01 validation

1. Shared pieces: `swift test --package-path Packages/VisualCore --filter 'HueStepArcTests|DriveTreeAdjacencyTests'` —
   the arc test equals (h − a) mod 12 < w for every hue, start and width −1 … 13 (false at width ≤ 0, true at ≥ 12);
   the pairs of fixed trees and forests equal a plain parent–child and sibling enumeration, sorted, with no pair of
   roots.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests` — fixed levels
   round-trip, at least one refusal per reason code, gate ids, the action script, readouts against the independent
   evaluation, the nested turn against `DriveTree.turned`, undo and restart, certification of `r03-g16-fx-small`
   (1,728 settings, one solution [3, 8, 8], shortest 5 steps), the constraint form against brute force and
   `ProductSearch` (37 units of work), and the three counterexamples reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing ColorVaultsCoreTests` and the same with `sim-26.5`: the pinned fingerprints, readout hash and
   judgement digest equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only the `isOnArc` and `adjacentPairs`
   lines added.
