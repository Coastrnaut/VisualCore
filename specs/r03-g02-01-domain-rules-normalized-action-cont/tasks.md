# Tasks: R03-G02-01 — Ripple Clockwork: domain rules and normalized action contract

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/ripple-clockwork-core.md](contracts/ripple-clockwork-core.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-01 --name <check> -- <command>`.
- **Commits:** commit after each task with explicit paths and no trailers. Push at least once per gate, or every 30
  minutes.
- **Order:** write the tests before the code they prove.
- **Ownership:**
  - Agent A drafts the Level and Field files and their tests in a scratchpad copy.
  - Agent B drafts the Play and Puzzle files and their tests in a scratchpad copy, against the contract.
  - The lead owns Package.swift, the documents, installation, every run, every pin, every tick and every commit.
- **Fixtures:** fixed levels written in Swift; no random source.

## Phase 1: Setup

- [X] T-R03G0201-001 Baseline: VisualCore is unchanged since its last host-full run (re-verify with `git log` on
  `Packages/VisualCore` and record it); no baseline rerun on an unchanged commit. research.md §0. — Verified 2026-12-03: VisualCore sources unchanged since X-R03-G01.visualcore-host-2 (exit 0, 2026-12-03); later commits touch only catalog test fixtures, covered by X-R03-G01.followthrough-catalog exit 0
- [X] T-R03G0201-002 (lead) Edit `Packages/ExperiencesRound03/Package.swift`: add the library product
  `RippleClockworkCore`, the target `RippleClockworkCore` (path `RippleClockwork/Core`, depending on VisualCoreMath
  and VisualCoreSimulation) and the test target `RippleClockworkCoreTests` (path `RippleClockwork/CoreTests`), with an
  "R03-G02-01" comment. Proven by `host-core`. — Verified 2026-12-03: host-core exit 0 (2026-12-03): RippleClockworkCore and RippleClockworkCoreTests targets build and 45 tests pass

## Phase 2: User Story 1 — an exact, versioned level (P1) 🎯

- [X] T-R03G0201-003 [P] [US1] Write tests first in
  `Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkLevelTests.swift` (agent A, Swift Testing):
  - 10 fixed levels round-trip byte for byte (sorted keys, LF) and decode only canonical bytes.
  - Their fingerprints equal pinned constants, recorded from the first host run after two runs agree ("RECORD" until
    then).
  - At least 12 refusals, each with its reason code: schema 2; an id that is not a slug; 0 and 9 gears; radius 0;
    lift 32,769; ratio 0 and 9; phase 65,536; a dial on a missing gear; two dials on one gear; steps 3 and 2,048; a
    start equal to steps; an unsorted, repeated or single-entry ratio list; a ratio start past the list; no control
    at all; a node order gap; node ticks that do not increase; overlapping hold windows (ticks 510 and 2); node
    radius 0; node tick 512; volume radius 262,145; budget 0 and 51; hold 6. — Verified 2026-12-03: host-core exit 0: RippleClockworkLevelTests (10 fixtures round-trip, refusals with reasons, fingerprints pinned after two agreeing host runs)
- [X] T-R03G0201-004 [US1] Write `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkLevel.swift`
  (agent A) following the contract and the data model ("radius 1 … 32,768; lift −32,768 … 32,768; ratio 1 … 8; steps
  power of two 4 … 1,024; allowed sorted distinct 1 … 8, 2 … 8 entries; node tick 0 … 511; radius 1 … 262,144;
  budget 1 … 50; hold 5; 1 … 8 gears, 0 … 8 dials, 0 … 4 ratio selectors, 1 … 12 nodes, 0 … 16 volumes").
  Evidence: `--name host-core -- swift test --package-path Packages/ExperiencesRound03 --filter
  RippleClockworkCoreTests`. — Verified 2026-12-03: host-core exit 0: RippleClockworkLevel.swift passes RippleClockworkLevelTests

## Phase 3: User Story 3 — exact win predicate (P1)

- [X] T-R03G0201-005 [P] [US3] Write tests first in
  `Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkFieldTests.swift` (agent A):
  - **Positions:** equal an in-test recomputation from `HarmonicKernel.sum` (cosine as phase + 16,384) with the
    stated rounding; the cycle repeats after 512 ticks for every ratio 1 … 8; a sub-tick (k, j) at j = 0 equals the
    tick position; a dial phase equals step · 65,536 / steps.
  - **Sagitta:** S_k equals the integer formula on 3 gear sets; the depth rule picks the smallest k ≤ 3; for 64 fixed
    chords (every 8th tick of 2 gear sets) the curve at 1/64-tick samples never leaves the chord by more than S_k
    (a soundness check).
  - **Judgements:** at least 8 fixed configurations, each equal to an independent dense brute force (1/8-tick samples,
    exact `Int64` distances to nodes, exact point-to-capsule-axis distance in the test): a win; a node missed by one
    phase step; one tick late (hold 4 of 5); a graze between ticks only; a graze at a tick; an uncertain volume
    (touching); a hold wrapping the cycle end; a win reached through a ratio shift. The reported reason follows the
    precedence (first missed node, else first contact).
  - **Trace hash:** 512 positions, pinned with the "RECORD" rule. — Verified 2026-12-03: host-core-r2 exit 0: RippleClockworkFieldTests (positions, sagitta soundness, 8 judgements vs dense brute force, trace hashes pinned)
- [X] T-R03G0201-006 [US3] Write `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkField.swift`
  (agent A) following clarifications 1–4 and the second pass. Evidence: `--name host-core-r2`. — Verified 2026-12-03: host-core-r2 exit 0: RippleClockworkField.swift passes RippleClockworkFieldTests

## Phase 4: User Stories 2 and 4 — normalized actions, failure, undo and restart (P1, P2)

- [X] T-R03G0201-007 [P] [US2] [US4] Write tests first in
  `Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkPlayTests.swift` (agent B):
  - **Fixed script** of at least 40 actions: exact states and rejections; every rejection leaves the fingerprint
    unchanged and carries its reason and cue. Rejections covered: unknown control; turn by 0; turn by more than steps;
    shift by 2; set to steps; ratio past either end; budget exhausted; level ended; stale tick; nothing to undo;
    nothing to redo.
  - **Wrap and commit outcomes:** a turn wraps 31 → 0; a shift stops at the ends; commit gives `solved`,
    `blocked(missedNode)`, `blocked(touchedVolume)`, `failed(.noMovesLeft)`, and `failed(.impossible)` on a
    `certifiedImpossible` level.
  - **Undo, redo and restart:** at least 10 cases restore exact fingerprints, including undo from `failed` and an
    undone restart. — Verified 2026-12-03: host-core-r3 exit 0: RippleClockworkPlayTests (fixed script, rejections, commit outcomes, undo/redo/restart)
- [X] T-R03G0201-008 [US2] [US4] Write `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkPlay.swift`
  (agent B) following the contract's action rules; the state fingerprint excludes `lastTick`. Evidence:
  `--name host-core-r3`. — Verified 2026-12-03: host-core-r3 exit 0: RippleClockworkPlay.swift passes RippleClockworkPlayTests

## Phase 5: User Story 5 — puzzle contract (P2)

- [X] T-R03G0201-009 [P] [US5] Write tests first in
  `Packages/ExperiencesRound03/RippleClockwork/CoreTests/RippleClockworkPuzzleTests.swift` (agent B):
  - moves in fixed order (dials, then selectors; −1 then +1 each); `apply` wraps dials and returns nil past a ratio
    end; `isSolved` equals the judgement on every state of a small level;
  - `PuzzleValidator.certify` on a small fixed level (a solution of 3 moves) gives `valid` with shortest 3;
  - a level whose stated solution does not solve is not valid. — Verified 2026-12-03: host-core-r4 exit 0: RippleClockworkPuzzleTests (move order, apply, isSolved, certify shortest 3, invalid witness)
- [X] T-R03G0201-010 [US5] Write `Packages/ExperiencesRound03/RippleClockwork/Core/RippleClockworkPuzzle.swift`
  (agent B) following research D7. Evidence: `--name host-core-r4`. — Verified 2026-12-03: host-core-r4 exit 0: RippleClockworkPuzzle.swift passes RippleClockworkPuzzleTests

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0201-011 Record the pinned fingerprints and trace hash after two agreeing host runs, then run
  `--name core-27` and `--name core-26` with `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
  --scheme ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  RippleClockworkCoreTests` (SC-R03G0201-001, 007). — Verified 2026-12-03: fingerprints and trace hashes pinned after two agreeing host runs; core-27 and core-26 exit 0 (45 tests each, pins equal on iOS 27.2 and 26.5)
- [X] T-R03G0201-012 (lead) Confirm the `round03-host-tests` CI job runs the whole package (no name filter); change it
  only if it filters. Run its command locally: `--name ci-local`. — Verified 2026-12-03: round03-host-tests runs swift test on the whole package (no filter), unchanged; ci-local exit 0 (whole ExperiencesRound03 package on the host)
- [X] T-R03G0201-013 VisualCore is unchanged, so its API baseline does not change; record the unchanged state
  (`git diff --stat` of `Packages/VisualCore` and `docs/api` since the gate's first commit is empty). — Verified 2026-12-03: visualcore-unchanged exit 0: git diff since 00eb0c630~1 empty for Packages/VisualCore/Sources, Package.swift and docs/api (only X-R03-G01 catalog test fixtures changed); no API baseline change
- [X] T-R03G0201-014 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-03: reference-1 and reference-2 exit 0 (seven-step ProjectM reference regression in two chunks, 2026-12-03)
- [X] T-R03G0201-015 Docs: update `docs/automatedtesting.md` (the new target and its commands) and the README (the
  R03-G02 row). Then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-03: docs exit 0: docs/automatedtesting.md (RippleClockworkCore commands, brute-force and chord lesson) and README R03-G02 row and path map updated; validate_docs.py passes
- [X] T-R03G0201-016 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests-2 exit 0 (run alone; script-tests exit 1 was the stale Harmonic Helix package manifest, regenerated in cc0b92461)
- [X] T-R03G0201-017 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-03: speckit-converge run 1 (2026-12-03): converged, nothing appended (0 findings across FR-001…012, SC-001…008, plan and constitution)

No `[device]` or `[owner]` task applies: this kernel is pure logic.

## Dependencies and parallel work

001 → 002 → {003 → 004 → 005 → 006 (A); 007 → 008, 009 → 010 (B, against the contract)} → 011 → 012 … 017.
Agents A and B run in parallel; neither builds or commits. The MVP is User Stories 1 and 3.

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0201-001, 002, 003 | 003, 004 |
| FR-R03G0201-004 … 007 | 005, 006 |
| FR-R03G0201-008, 009 | 007, 008 |
| FR-R03G0201-010 | 009, 010 |
| FR-R03G0201-011 | 005, 007, 011 |
| FR-R03G0201-012 | 002, 012, 013 |
| SC-R03G0201-001 … 008 | 003, 005, 007, 009, 011, 012, 013, 014 |
