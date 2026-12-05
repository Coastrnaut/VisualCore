# Quickstart: R03-G06-01 validation

Record evidence for each check with:

```bash
python3 scripts/migration_ledger.py run-check --gate R03-G06-01 --name <check> -- <command>
```

1. **Shared piece, host (`host-math`).** Run:

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
   ```

   Expected: `DriveTreeTests` pass. Root, depth, sign, followers and `turned` equal a brute-force chain walk on every
   forest of 1 … 6 nodes with both signs per link; nil for unequal counts, a parent at or above its index, a sign not
   ±1, a root sign of −1 and 65 nodes. Every other `VisualCoreMathTests` test (`CellGrid`, `HueStep`, `RingTurns`)
   passes unchanged.

2. **Adopter unchanged (`host-adopter`).** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound02 --filter MoonlitMechanism
   ```

   Expected: every pinned fingerprint, golden, solver, generator and regression result of Moonlit Mechanism is equal,
   with no test edited; `turnedEqualsToothByToothWalk` passes on the forwarders.

3. **Game kernel, host (`host-core`).** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithCoreTests
   ```

   Expected results:

   - 10 levels round-trip byte for byte, and their fingerprints are pinned (SC-R03G0601-001).
   - At least 14 refusals, at least one per bullet of the spec's "Impossible states", each with its `r3-g06.*`
     reason code (SC-R03G0601-002).
   - A script of at least 40 actions reproduces its states and rejections, with every reject reason at least once;
     every rejection leaves the state fingerprint unchanged (SC-R03G0601-003).
   - At least 8 judgements equal the independent evaluation: open, a pin one step short, all pins lit with a seam
     conflict, a δ-11 wrap, a sign −1 gear, a geared-on-geared chain, a full turn of S steps, a non-core fixed wheel in
     a pin (SC-R03G0601-004).
   - Undo, redo and restart restore the exact fingerprints in at least 10 cases, including undo from `failed`, undo
     from `solved` and undo of a turn that dragged a geared wheel (SC-R03G0601-005).
   - Fixture `r03-g06-fx-small` (S = 4, three wheels, budget 6): the start is
     `blocked(.pinUnmet(seam: 0, spoke: 0))` on commit; of its 16 settings only offsets (0, 1, 2) open the lock;
     `PuzzleValidator.certify` with uniqueness `.goal` and the witness turn(1, +1), turn(2, +1), turn(2, +1) reports
     `valid`, shortest 3, one solved state; a witness that does not open the lock is rejected (SC-R03G0601-006).
   - Counterexample 1: turning wheel 1 by −1 lights the pin, yet commit gives
     `blocked(.conflict(seam: 0, spoke: 1))`; offset 3 is the only open setting, three moves from the start.
   - Counterexample 2: an exhaustive `ProductSearch` over the 16 settings of its two free wheels, with
     `firstViolation(throughWheel:)` as the prefix test, finishes with 0 solutions; `RefutationChecker.verify` accepts
     the refutation; committing on its `certifiedImpossible` level gives `failed(.impossible)` (SC-R03G0601-007).
   - Counterexample 3: turning wheel 3 is rejected with `gearedWheel` and cue `showDriver(wheel: 1)`; turning wheel 1
     by +1 sets wheel 1 to 1 and wheel 3 to 5; of 36 reachable settings only (0, 3, 0, 3) opens the lock, and
     `certify` reports `valid`, shortest 3, one solved state.
   - The readout hash and the judgement digest of `r03-g06-fx-small` (16 boards) equal their pinned values.

4. **Simulators (`core-27`, `core-26`, `adopter-27`, `adopter-26`, `math-27`, `math-26`).** Run on `sim-27.2`, then
   `sim-26.5`, one run at a time:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme \
     ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing GradientLocksmithCoreTests
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme \
     ExperiencesRound02-Package --destination sim-27.2 --action test --only-testing MoonlitMechanismCoreTests
   python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package \
     --destination sim-27.2 --action test --only-testing VisualCoreMathTests/DriveTreeTests
   ```

   Expected: the same fingerprints, readout hash and judgement digest as the host (3 of 3 platforms), and every
   Moonlit Mechanism pin unchanged on both runtimes.

5. **API and documentation (`api`, `documented-api`, `package-delta`).** After
   `python3 scripts/check_public_api.py --update`, `python3 scripts/check_public_api.py` passes with only the
   `DriveTree` lines added. The documented-API check passes:

   ```bash
   python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/GradientLocksmith
   ```
   `package-delta` is not run: Moonlit Mechanism has no `docs/apps/moonlit-mechanism/package-manifest.json`.

6. **Regression (`baseline-host`, `reference-1`, `reference-2`, `script-tests`, `docs`).** Run, one at a time:

   ```bash
   swift test --package-path Packages/VisualCore
   python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
   python3 scripts/release_check.py --only reference-test-anglerendering-ios27 \
     reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
   python3 scripts/test_scripts.py
   python3 scripts/validate_docs.py
   ```

   Expected: every command exits 0; the reference regression passes 7 of 7 across its two chunks; the script tests run
   alone (no run-check or tick meanwhile). Then `python3 scripts/validate_autocreator.py`.
