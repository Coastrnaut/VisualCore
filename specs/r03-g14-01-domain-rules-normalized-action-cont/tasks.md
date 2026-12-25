# Tasks: R03-G14-01 — Surface Sonata: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/surface-sonata-core.md](contracts/surface-sonata-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G14-01 --name <check> -- <command>`, with
  relative paths only and a new name for each run.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove. Nothing is installed in the working tree while an evidence
  chain runs; agents draft in a scratchpad copy.
- **Ownership (one writer per file, plan §Parallel work and ownership):**
  - Agent A: `CyclicProfile+Harmonics.swift`, `CyclicProfile+Descent.swift`, `CyclicProfileHarmonicSumTests.swift`
    and `CyclicProfileDescentTests.swift`.
  - Agent B: the Level and Membrane files, `SurfaceSonataTestFixtures.swift` and the level and membrane tests.
  - Agent C: the Play and Puzzle files and their tests, against the contract.
  - Agent D: `SurfaceSonataCounterexampleTests.swift` (fixture, counterexamples, search, digests).
  - The lead: Package.swift, ci.yml, the API baseline, the READMEs, the documents, installation, every run, every
    pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift in `SurfaceSonataTestFixtures.swift`; no random source (the catalogue's
  golden seed `39f215dcc95b` is first used by the level compiler of R03-G14-03; the pseudo-random sets below come from
  a linear congruential sequence written in the test, seed 1). Pins stay "RECORD" until two host runs agree, each pin
  is first predicted by the Python model of research S6, and the pin check records an Issue while a pin is "RECORD",
  so a placeholder can never pass.
- **Lessons of R03-G10-01 … R03-G13-01 carried up front:**
  - `ProductSearch.run` counts a full prefix with no violation as a solution, so a full setting must report the
    judgement's failure as constraint 0, 1 or 2 and nil only when it solves.
  - Heights come only from `CyclicProfile.harmonicSum` over `CyclicProfile.cosineTable(steps: 24, scale: 16)`, rolls
    only from `CyclicProfile.descent`, phase steps from `RingTurns.stepped`; no local table, modulo 24 or roll loop in
    the kernel (the tests' independent evaluation writes its own on purpose).
  - `turned` refuses exactly what play refuses on the setting (unknown or pinned patch, a direction other than ±1, a
    frequency stop), so the puzzle's moves and play agree (R03-G09-01 convergence T-023).
  - `PuzzleValidator` saturates its path and solved-state counts at 2 (R03-G13-01): tests count shortest sequences
    and solving settings themselves.
  - Long `describe` expressions are split into small statements (R03-G13-01: a type-check timeout).
  - Narrow-level tests assert what the level fixes, not a count they assume (R03-G10-01 host-core).
  - The contract is kept to the shipped names; the documented-API check runs on the game directory.
  - Simulator package tests need Developer Tools access on this Mac; while the owner step of 2026-12-22
    (docs/release/owner-devtools-blocked-2026-12-22.md) is open they are held: check `DevToolsSecurity -status` first
    and never start a run that can only time out.
  - A planned count copied from the model may be off by one (R03-G11-01): the tests compute counts by brute force and
    compare, and any difference is traced and noted, never pinned blindly.
  - The first host run may fail only on "RECORD" pins; the printed values are compared with the Python predictions
    before any pin is written.
- **No device or owner tasks** in this feature ([device] and [owner] items: none).

## Phase 1: Setup

- [X] T-R03G1401-001 Baseline: record the last VisualCore host-full run (`R03-G13-01.baseline-host`, exit 0, finished
  23:44 UTC on 2026-12-22) against the last change of `Packages/VisualCore` with `git log` (89b180210, 23:26 UTC,
  before that run); no baseline rerun on an unchanged source tree. — Verified 2026-12-22: Packages/VisualCore last changed at 89b180210 (23:26 UTC) before R03-G13-01.baseline-host exit 0 (23:44 UTC) ran on its unchanged sources; no baseline rerun
- [X] T-R03G1401-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `SurfaceSonataCore`, the target `SurfaceSonataCore` (path `SurfaceSonata/Core`, depending on VisualCoreMath and
  VisualCoreSimulation) and the test target `SurfaceSonataCoreTests` (path `SurfaceSonata/CoreTests`), with an
  "R03-G14-01" comment. Proven by `host-core`. — Verified 2026-12-22: SurfaceSonataCore product/target and SurfaceSonataCoreTests in Package.swift; R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing)

## Phase 2: Foundational — the shared summed profile and descent (blocks every story)

- [X] T-R03G1401-003 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileHarmonicSumTests.swift` (agent A, Swift Testing):
  `CyclicProfile.harmonicSum(table:amplitudes:frequencies:offsets:)` equals a plain loop written in the test (its own
  `((i % n) + n) % n`, not `RingTurns`) for the 24-step scale-16 table with the fixture's start patches (heights 72,
  12, −40, −59, −54, −47, −56, −63, −46, 5, 64, 92, 72, 20, −24, −37, −26, −17, −24, −33, −18, 27, 80, 100), for
  negative offsets (Polar Waveglass's −twist form) and for 200 term lists of 1 … 4 terms from the linear congruential
  sequence (seed 1) over tables of 3 … 48 entries; no terms give n zeros; an empty table, lists of unequal length and
  an `Int.max` amplitude (overflow) give nil. — Verified 2026-12-22: CyclicProfileHarmonicSumTests (fixture heights, negative offsets, 200 LCG term lists vs a plain loop, nil cases) in R03-G14-01.host-math exit 0 (14 tests in 2 suites passed)
- [X] T-R03G1401-004 [P] Write tests first in
  `Packages/VisualCore/Tests/VisualCoreMathTests/CyclicProfileDescentTests.swift` (agent A): `CyclicProfile.descent`
  equals a brute-force walk written in the test on fixed profiles and 300 profiles of 3 … 48 values from the linear
  congruential sequence (seed 1), every start: a flat or higher pair of neighbours rests at once (path = [start]); one
  lower and one equal neighbour moves to the lower; two lower neighbours by different amounts take the lower; equal
  drops stop with `teeters` true; a descent wraps past index 0 and past n − 1; every step strictly lowers the value and
  the path has at most n entries; `rest == path.last`; fewer than 3 values or a start of −1 or n give nil. — Verified 2026-12-22: CyclicProfileDescentTests (every rule, wraps, extremes, both Surface Sonata cases, 300 LCG profiles at every start vs brute force) in R03-G14-01.host-math exit 0
- [X] T-R03G1401-005 Write `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Harmonics.swift` and
  `CyclicProfile+Descent.swift` (agent A) following the contract, every declaration with `///` docs giving range,
  cost and determinism; integers only; overflow through `multipliedReportingOverflow` and `addingReportingOverflow`;
  indices through `RingTurns.wrapped`; no import beyond the module. Check first that the names `harmonicSum`,
  `descent` and `CyclicDescent` are unused in VisualCore. Evidence: `--name host-math -- swift test --package-path
  Packages/VisualCore --filter 'CyclicProfileHarmonicSumTests|CyclicProfileDescentTests'`. — Verified 2026-12-22: R03-G14-01.host-math exit 0 (14 tests in 2 suites); names unused before; overflow-reporting arithmetic, RingTurns.wrapped, no import beyond the module
- [X] T-R03G1401-006 (lead) Update the API baseline (`python3 scripts/check_public_api.py --update`, then `--name api
  -- python3 scripts/check_public_api.py`; the diff names only `harmonicSum`, `descent`, `CyclicDescent` and its
  members) and add their rows and a paragraph to `Packages/VisualCore/README.md`. — Verified 2026-12-22: baseline +6 lines (harmonicSum, descent, CyclicDescent and its members) only; R03-G14-01.api exit 0; VisualCore README row and paragraph added

## Phase 3: User Story 1 — an exact, versioned membrane (P1) 🎯

- [X] T-R03G1401-007 [P] [US1] Write
  `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataTestFixtures.swift` (agent B): 10 fixed levels
  (1 … 4 patches; 1 … 3 turnable; 1 … 4 beads; a wrapping cradle; among them `r03-g14-fx-small` and the three
  counterexamples exactly as spec §Certified fixture and §Counterexamples write them), the linear congruential
  sequence (seed 1), an independent plain-loop height and roll and judgement (their own cosine literal list, modulo
  and walk, not `CyclicProfile` or `RingTurns`), every setting of a level, and `checkPin(_:_:)` that records an Issue
  while a pin is "RECORD". — Verified 2026-12-22: SurfaceSonataTestFixtures.swift (ten levels, plain evaluation, checkPin, LCG seed 1) used by all five suites; R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing)
- [X] T-R03G1401-008 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataLevelTests.swift` (agent B):
  - the 10 fixed levels round-trip byte for byte (`CanonicalJSON`) and decode only canonical bytes (`encoding`
    otherwise); their fingerprints equal pinned constants ("RECORD" until two host runs agree);
  - at least 11 refusals, one or more per `r3-g14.*` code of data-model.md: version 2 (`version`); an id that is not
    a slug or longer than 32 (`id`); no patch, five patches, unequal lists (`patches`); amplitude 0 and 5
    (`amplitude`); frequency 0 and 5 (`frequency`); phase −1 and 12 (`phase`); pinned unsorted, repeated, outside,
    every patch pinned, four turnable patches (`pinned`); no bead, five beads, a repeated bead, a bead on −1 or 24
    (`beads`); missing cradles, a cradle start 24, a length 0 or 7 (`cradle`); budget 0 and 61 (`budget`); a start
    that already solves (`startSolved`);
  - the validation order of data-model.md (a level with two faults reports the earlier);
  - `turnablePatches` ([0, 1] for the fixture), `startSetting`, `settingCount` (2,304 for the fixture, 48 for each
    counterexample) and `inCradle` for a wrapping cradle (start 22, length 4 holds 22, 23, 0, 1 and not 2 or 21). — Verified 2026-12-22: SurfaceSonataLevelTests (37 refusals, all 11 codes, order, ten-level byte round trip with pinned fingerprints); R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing)
- [X] T-R03G1401-009 [US1] Write `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataLevel.swift` (agent B)
  following the contract and the data model ("1 … 4 patches; the three lists of equal length; amplitude 1 … 4;
  frequency 1 … 4; phase 0 … 11; pinned sorted, distinct patch indices, 1 … 3 patches not pinned; 1 … 4 beads,
  distinct, each 0 … 23; one cradle per bead, start 0 … 23, length 1 … 6; budget 1 … 60; the start does not solve"),
  validating in that order, encoding with `CanonicalJSON`, the id with `CurriculumText.isSlug(id, maxLength: 32)`,
  `SurfaceSonataError` conforming to `ReasonCodedError` (exposing `reasonCode`), the fingerprint as
  `StableHash.sha256Hex(Array(canonicalData()))`. Evidence: `--name host-core -- swift test --package-path
  Packages/ExperiencesRound03 --filter SurfaceSonataCoreTests`. — Verified 2026-12-22: SurfaceSonataLevel.swift; R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing); documented-api-2 exit 0

## Phase 4: User Story 3 — exact win predicate (P1)

- [X] T-R03G1401-010 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataMembraneTests.swift` (agent B):
  - **Dial ids:** `dialID` / `control(id:)` round-trip every dial of 3 levels; `f0`, `p3` accepted on a four-patch
    level; `f00`, `f-1`, `f+1`, `F0`, `f`, `q0`, `p4` on a four-patch level refused.
  - **Heights and readouts:** `table` equals the spec's table; on every setting of 3 small levels the heights and every
    bead's path, rest and teeter flag equal the independent evaluation; the readout lists all 24 heights, every patch
    (amplitude, frequency, phase, pinned) and every bead (start, path, rest, cradle, teeters, inCradle, colliding).
  - **Judgements:** at least 8 fixed membranes, each equal to the independent evaluation: solved (the fixture at
    patch 0 frequency 4 phase 1, patch 1 frequency 3 phase 2); the fixture's start `unsettled(teetering: [],
    outside: [0], colliding: [])` (bead 0 rests at once on 7, bead 1 rolls 14 → 15, bead 2 rolls 20 → 19); a teeter
    (counterexample 1 at patch 0 frequency 2 phase 10, bead 0 teetering, not also outside); a collision inside both
    cradles (counterexample 2, `unsettled(teetering: [], outside: [], colliding: [0, 1])`); outside and colliding
    together (counterexample 2's start, outside [0, 1] and colliding [0, 1]); the steeper side (counterexample 3's
    solution, path 2 → 3 → 4); `impossible` on a certified level while `physicalJudge` reports the roll's judgement;
    `canonicalText` `unsettled::0:`.
  - **Constraint form:** on every full setting of the fixture and the three counterexamples `firstViolation` returns
    nil exactly on solving settings and otherwise the smallest violated constraint (0 teeter, 1 outside, 2 collision);
    every shorter prefix returns nil; `violates(_:prefix:constraint:)` is true for every reported constraint;
    `variables` are the turnable patches and `domainSize` 48; `setting(values:)` maps 12 · (f − 1) + φ and refuses
    48 and −1.
  - **Turns:** `turns` lists, per turnable patch, frequency +1, −1, phase +1, −1, leaving out a frequency turn past 1
    or 4 (the fixture's start: 6 turns, patch 0 at frequency 4 has no frequency +1, patch 1 at frequency 1 no −1);
    `turned` is nil for a pinned patch, an outside control and a stop, and wraps phase 11 → 0 and 0 → 11.
  - **Hashes:** `readoutHash` of a fixed membrane and `judgementDigest` of `r03-g14-fx-small` (2,304 settings) are
    pinned by the "RECORD" rule; the digest is nil above 4,096 settings (a three-turnable level). — Verified 2026-12-22: SurfaceSonataMembraneTests (fixture heights and rolls, 6 start turns, 200 LCG settings per fixture vs plain evaluation, pinned readout hash and judgement digest); R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing)
- [X] T-R03G1401-011 [US3] Write `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataMembrane.swift`
  (agent B) using `CyclicProfile.cosineTable`, `CyclicProfile.harmonicSum`, `CyclicProfile.descent`,
  `RingTurns.stepped`, `DialTurn`, `ReachableDigest` and `StableHash`. Evidence: `--name host-core-r2`. — Verified 2026-12-22: SurfaceSonataMembrane.swift (heights via CyclicProfile.harmonicSum, rolls via CyclicProfile.descent, RingTurns); R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing); documented-api-2 exit 0

## Phase 5: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G1401-012 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataPlayTests.swift` (agent C):
  - **Fixed script** of at least 40 actions on the fixture and a second level: exact states and rejections; every
    rejection leaves the fingerprint unchanged and carries its reason and the cue of spec §Replay, invalid actions, in
    the spec's check order. Rejections covered: `unknownDial` (`f3` on a three-patch level, `p01`, `x`), `badDirection`
    (0, 2, −2), `pinnedPatch` (`f2` and `p2` on the fixture), `frequencyStop` (patch 0 frequency 4 turned +1, patch 1
    frequency 1 turned −1), `budgetExhausted`, `levelEnded` (turn, undo and commit after `solved` and after
    `impossible`), `staleTick`, `nothingToUndo`, `nothingToRedo`. The SHA-256 of the script's fingerprints, each
    followed by LF, is pinned ("RECORD" rule; FR-R03G1401-011 replay).
  - **Acceptance scenarios** US2 and US4 exactly as written (phase 11 + 1 is 0 and one move; pinned, unknown, stop and
    bad direction refused; budget 8 spent refuses turns while undo works).
  - **Commit outcomes:** solved after the 4-step witness (`p0` −1, `f1` +1 twice, `p1` −1); a failed commit that
    leaves play open with setting, moves and history unchanged; a commit with the budget spent; a repeated commit with
    the same judgement; `impossible` on a `certifiedImpossible` level; a turn that makes a bead teeter is accepted
    (judged at commit only); a turn costs 1 move, the other actions none.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including an undone restart, a restart
    at the start, and redo cleared by a new turn and by a restart; the same accepted actions on different ticks give
    the same fingerprints. — Verified 2026-12-22: SurfaceSonataPlayTests (82-action script, 49 refusals over all 9 reasons, undo/redo/restart, pinned chain); R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing)
- [X] T-R03G1401-013 [US2] [US4] Write `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataPlay.swift`
  (agent C) following the contract's action rules and the check order of spec §Replay, invalid actions; undo and redo
  through `SnapshotHistory`; the state fingerprint through `CanonicalJSON.fingerprint`, excluding the last tick.
  Evidence: `--name host-core-r3`. — Verified 2026-12-22: SurfaceSonataPlay.swift; R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing); documented-api-2 exit 0

## Phase 6: User Story 5 — puzzle contract (P2)

- [X] T-R03G1401-014 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataPuzzleTests.swift` (agent C):
  - moves in fixed order: `turns(level, state)`;
  - `apply` returns nil exactly where play refuses the turn;
  - `isSolved` equals the judgement on every reachable state of the fixture;
  - `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 8)` and the
    witness (control 1 −1, control 2 +1 twice, control 3 −1) gives `valid`, shortest 4 and one solved setting on
    `r03-g14-fx-small` (SC-R03G1401-006), explored 1,004 (the settings within 8 steps; 2,304 at maxLength 18,
    implement note); the reported path count is 2 (saturated) and the test counts the 12 shortest sequences itself. — Verified 2026-12-22: SurfaceSonataPuzzleTests (moves on all 2,304 states, certify valid shortest 4 explored 1,004 at maxLength 8 and 2,304 at 18, notUnique, illegalMove, notSolved); R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing)
- [X] T-R03G1401-015 [US5] Write `Packages/ExperiencesRound03/SurfaceSonata/Core/SurfaceSonataPuzzle.swift` (agent C)
  with rulesID `r03-g14-surface-sonata`, State `SonataSetting` and Move `DialTurn`. Evidence: `--name host-core-r4`. — Verified 2026-12-22: SurfaceSonataPuzzle.swift (rulesID r03-g14-surface-sonata); R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing); documented-api-2 exit 0
- [X] T-R03G1401-016 [P] [US3] [US5] Write
  `Packages/ExperiencesRound03/SurfaceSonata/CoreTests/SurfaceSonataCounterexampleTests.swift` (agent D):
  - `r03-g14-fx-small`: the start is `unsettled(teetering: [], outside: [0], colliding: [])`; all 2,304 settings
    reachable; exactly one solves (patch 0 frequency 4 phase 1, patch 1 frequency 3 phase 2); outcome counts solved 1,
    outside only 410, outside and collision 1,882, teeter 11 (8 with outside, 3 with outside and collision); fewest
    steps 4 by breadth-first search with exactly 12 shortest sequences; the farthest setting 18 steps away; a
    `ProductSearch` with the constraint form does 2,353 units of work (11 dead ends on constraint 0, 2,292 on 1) and
    finds the one solution [37, 26];
  - counterexample 1: 48 settings, none solves (42 outside, 6 teeter); an exhaustive `ProductSearch` finishes after 49
    units with 0 solutions (6 dead ends on constraint 0, 42 on 1) and `RefutationChecker` accepts the refutation
    (SC-R03G1401-007); commit with `certifiedImpossible` reports `impossible`; the roll-right tie-break written in the
    test would solve one setting (frequency 2 phase 10, 5 steps away);
  - counterexample 2: 48 settings, none solves; 5 collide inside both cradles at sample 22; the search finds 0
    solutions (43 dead ends on constraint 1, 5 on 2); a judgement ignoring collisions, written in the test, would
    solve those 5, the nearest (frequency 1 phase 8) 2 steps away (implement note);
  - counterexample 3: exactly one of 48 settings solves (frequency 4 phase 9, 4 steps away); the search finds one
    solution [45] (47 dead ends on constraint 1); a first-lower (left) rule written in the test solves none. — Verified 2026-12-22: SurfaceSonataCounterexampleTests (fixture counts, three counterexamples, alternative rules, ProductSearch + RefutationChecker; cx-clash nearest frequency 1 phase 8 at 2 steps); R03-G14-01.host-core-2 exit 0 (64 tests in 5 suites; pins from host-core exit 1 on RECORD only, values equal to the Python predictions, agreeing)

## Phase 7: Platforms, CI, regression and close

- [X] T-R03G1401-017 Record the pinned fingerprints, readout hash, judgement digest and replay chain after two
  agreeing host runs, each equal to the Python prediction. Then, once `DevToolsSecurity -status` reports Developer
  mode enabled, run the simulator checks, iOS 27.2 first, then iOS 26.5:
  - `--name core-27` and `--name core-26`: `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
    SurfaceSonataCoreTests`;
  - `--name math-27` and `--name math-26`: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
    VisualCoreMathTests/CyclicProfileHarmonicSumTests --only-testing VisualCoreMathTests/CyclicProfileDescentTests`. — Verified 2026-12-24: pins agree in two host runs (host-core-2 exit 0, no RECORD left); simulator checks core-26, core-27, math-26, math-27 exit 0 after the owner enabled Developer Tools
- [X] T-R03G1401-018 (lead) Add `SurfaceSonata` to round-three group c
  (`PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|SpectrumGarden`, ci.yml line 302)
  of the "ExperiencesRound03 host tests" matrix (research S7) and run the covering command locally: `--name ci-mirror
  -- swift test --package-path Packages/ExperiencesRound03 --filter
  'PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|SpectrumGarden|SurfaceSonata'`
  (split by suite if it would pass 540 s). — Verified 2026-12-22: ci.yml group c filter gains SurfaceSonata with a comment; R03-G14-01.ci-mirror exit 0 (9 test bundles passed, SurfaceSonata's 5 suites among them)
- [X] T-R03G1401-019 (lead) Documented-API check: `--name documented-api -- python3 scripts/check_documented_api.py
  --sources Packages/ExperiencesRound03/SurfaceSonata`. The shared pieces' own `///` docs are proven by `api`. — Verified 2026-12-22: R03-G14-01.documented-api-2 exit 0 on Packages/ExperiencesRound03/SurfaceSonata
- [X] T-R03G1401-020 Run the VisualCore host tests once on the changed sources (`--name baseline-host -- swift test
  --package-path Packages/VisualCore`) and the reference regression in two chunks (`--name reference-1`, `--name
  reference-2`; reference-2 is a simulator run and waits on the owner step like T-017). — Verified 2026-12-24: baseline-host, reference-1, reference-2 exit 0 (reference-2 after the owner enabled Developer Tools)
- [X] T-R03G1401-021 Docs: update `docs/automatedtesting.md` (the new target, the shared pieces and their commands)
  and the README (the R03-G14 row, the package rows). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-22: docs/automatedtesting.md entry (fourteenth core target), README row R03-G14 and package list, VisualCore README paragraph; docs check below
- [X] T-R03G1401-022 Run the script tests on their own in three parts (`--name script-tests-a`, `-b`, `-c` --
  `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`, `'__main__.[M-Z]*'`, `'tool_tests_*'`). — Verified 2026-12-22: R03-G14-01.script-tests-a, -b and -c exit 0, run alone
- [X] T-R03G1401-023 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then
  `build_catalog.py --check` last (`--name catalog`), seal and record the gate. — Verified 2026-12-24: converge audit traced every FR/SC and acceptance scenario to source and to tests that passed in core-27 and core-26 (64 tests each; math 14); nothing appended; catalog-held exit 0 last

## Analyze amendments (2026-12-22)

- I1 (MEDIUM): T-010 counted 7 turns at the fixture's start; the frequency stops leave 6 (patch 0 at frequency 4:
  frequency −1, phase ±1; patch 1 at frequency 1: frequency +1, phase ±1). Corrected.
- U1 (LOW): T-014 names the fairness budget, `FairnessBudget(maxLength: 8)` (committed defaults maxBranching 64,
  nodeBudget 100,000; the fixture needs length 4 and branching at most 8; maxLength 8 explores the 1,004 settings
  within 8 steps, corrected at implement).
- Stale assumptions to verify before implement: the names `harmonicSum`, `descent` and `CyclicDescent` unused
  (checked 2026-12-22); ci.yml group c filter at line 302; `DevToolsSecurity -status` (simulator runs held while
  disabled).

## Dependencies and parallel work

- T-001 first. T-003 and T-004 (agent A) run in parallel; T-005 then T-006.
- T-007, T-008, T-010 (agent B), T-012, T-014 (agent C) and T-016 (agent D) are written in parallel against the
  contract; T-009 and T-011 before T-013 and T-015 are proven (play and puzzle use the level and the membrane).
- T-002 before the first `host-core`; T-017 after every core task; T-018 … T-022 after T-017's host pins; T-023 last.
- Story order: US1 → US3 → US2/US4 → US5; each story's tests are independently runnable with the `--filter` of its
  test class.
- Requirement mapping: FR-001…004 → T-003…T-009; FR-005…007 → T-010, T-011; FR-008, 009 → T-012, T-013; FR-010 →
  T-014, T-015; FR-011 → T-010, T-012, T-016, T-017; FR-012 → T-009…T-015, T-019; SC-001, 002 → T-008; SC-003, 005 →
  T-012; SC-004 → T-010; SC-006 → T-014; SC-007 → T-016; SC-008 → T-010, T-016, T-017.

## Implementation strategy

MVP: Phase 2 and US1 (a loading, encoded membrane on the shared pieces); then US3 (the exact roll and judgement), which
the solver of R03-G14-02 needs; then play and the puzzle contract. Every phase ends with a host run-check.
