# Requirements Quality Checklist: R03-G02-02 — Ripple Clockwork solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G02-02. Areas: completeness, clarity, determinism, boundedness,
soundness of pruning, proof independence, UX and accessibility (none in scope), GLSL portability (none in scope),
memory, performance, licensing, originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are all four result kinds defined, each with what it carries? [Spec §FR-R03G0202-006; contract]
- [x] CHK002 Are the witness fields and their invariants complete: the move count equal to the cost from the start,
  the moves reaching the target, the target solving and the contrast not solving? [Spec §Input schema; data-model;
  corrected 2026-12-03: the spec's `actions` renamed `moves` with `moveCount`, as in the contract]
- [x] CHK003 Is it stated what happens when the minimal witness exceeds the level's move budget? [Spec §Edge Cases]
- [x] CHK004 Is the behaviour on a `certifiedImpossible` level stated? [Spec §Edge Cases]

## Clarity
- [x] CHK005 Is the pruning bound given as an exact integer inequality with its constants? [Clarification Q1;
  FR-R03G0202-002; contract]
- [x] CHK006 Are the cost (circular dial distance, linear selector distance) and the tie-break exact? [Spec
  §FR-R03G0202-003; research D3]
- [x] CHK007 Are the witness move order, directions and ticks exact? [Clarification Q3; FR-R03G0202-004]
- [x] CHK008 Is the contrast chosen, and its reason computed, by a stated rule (puzzle order, −1 before +1, nil
  applies skipped)? [Clarification Q4; FR-R03G0202-007]
- [x] CHK009 Are the lines of the replay digest exactly specified? [Clarification Q5; contract]

## Determinism and boundedness
- [x] CHK010 Is the search order fixed (gears, dial steps, selector indices) with no time or random input?
  [Clarification Q2; contract]
- [x] CHK011 Is the work unit defined, with the rule that cuts the search (`undecided(work: budget)`)? [Clarification
  Q2; FR-R03G0202-005]
- [x] CHK012 Is it required that partial evidence is never reported as a verdict? [Spec §FR-R03G0202-005, §Impossible
  states]

## Soundness of pruning
- [x] CHK013 Is soundness stated as a requirement (no solving setting dropped) and made measurable (pruned equals
  unpruned on every small level)? [Spec §FR-R03G0202-002, §SC-R03G0202-002]
- [x] CHK014 Is the bound's derivation (displacement ≤ radius + |lift|, rounding and kernel slack) documented with
  its assumptions? [Clarification Q1; research D2]
- [x] CHK015 Is an edge-of-radius counterexample required? [Spec §Counterexamples 2; plan §Pre-mortem]

## Proof independence
- [x] CHK016 Is a witness re-verified using only the public play, separately from the solver? [Spec
  §FR-R03G0202-008; contract `verify`]
- [x] CHK017 Is agreement required with an independent brute force and with the shared validator? [Spec
  §SC-R03G0202-001, 002, 006]

## Edge cases
- [x] CHK018 Are these addressed: a trivial start, ties, an exact-half turn, a gear with dial and selector, a ratio
  end in the contrast, budget limits, an unsolvable level, and no contrast? [Spec §Edge Cases; clarification Q4]

## UX, accessibility and GLSL portability
- [x] CHK019 Is it explicit that this feature has no UI, accessibility surface, shader or frame, and where those come
  later (R03-G02-04, R03-G02-07)? [Spec §Replay, invalid actions, UI and limits]

## Memory and performance
- [x] CHK020 Is work counted rather than timed, with the default and maximum budget and a memory bound stated? [Spec
  §Limits; plan §Technical Context]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK021 Is the solver original and pure, with no network, data, ads or purchase involvement? [Plan §Constitution]

## Testing and evidence
- [x] CHK022 Does every success criterion carry a count? [Spec §SC-R03G0202-001…008]
- [x] CHK023 Are the evidence types named: run-check exits, brute-force and validator agreement (independent replay),
  a pinned replay digest on 3 platforms (a source hash) and simulator result bundles; no frames and no device
  samples in this feature? [Plan §Compile and test plan]

## Consistency
- [x] CHK024 Do the spec, contract and data model agree on names, results and the reason code `r3-g02.solver`?
  [Contract; data-model; corrected 2026-12-03 per CHK002]
