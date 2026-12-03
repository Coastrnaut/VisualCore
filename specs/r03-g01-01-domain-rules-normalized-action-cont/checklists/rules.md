# Requirements Quality Checklist: R03-G01-01 — Harmonic Helix rules

**Purpose**: Unit tests for the requirements of R03-G01-01. The areas covered are completeness, clarity, input and
action semantics, determinism, numeric robustness, memory, performance, licensing, originality, paid content, privacy,
no-ads, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md
and its run-check record.

## Completeness
- [x] CHK001 Are all level fields named with units and ranges (spirals, dials, rings, volumes, budget, hold, spin)?
  [Spec §Input schema; data-model]
- [x] CHK002 Are the statuses and every rejection reason and cue listed? [Contract; data-model]
- [x] CHK003 Is the puzzle-contract mapping complete (state, move order, solved, rulesID)? [Spec §FR-R03G0101-010;
  research D6]

## Clarity
- [x] CHK004 Is the sample formula exact? It must cover the curve parameter, the dial and spin phases, and the Q30 to
  grid rounding rule. [Clarifications Q1, Q2; FR-R03G0101-004]
- [x] CHK005 Are the ring-pass, order and volume-contact rules exact, including how `uncertain` is treated? [Clarifications
  Q3, Q4]
- [x] CHK006 Are move costs, commit outcomes and failure reasons unambiguous? [Clarifications Q5; contract §Action
  rules]
- [x] CHK007 Is the action validation order stated? [Contract; FR-R03G0101-008]

## Input and actions
- [x] CHK008 Are illegal actions defined, so that each leaves the state unchanged and carries a reason and a cue? [Spec
  §US2, FR-R03G0101-008]
- [x] CHK009 Is the phase wrap of turns defined, together with the step range of "set"? [Spec §US2 AS1; contract]

## Determinism and replay
- [x] CHK010 Is truth integer-only, with the platform-independent kernel and a stated encoding (sorted keys, LF)?
  [Spec §FR-R03G0101-002, 004; research D2]
- [x] CHK011 Is the win independent of when the player commits, so a dial setting is solved or not by itself?
  [Clarifications Q2]
- [x] CHK012 Is cross-platform replay proven by pinned fingerprints and a trace hash on 3 platforms?
  [Spec §SC-R03G0101-001, 007]

## Numeric robustness and edge cases
- [x] CHK013 Is each of these addressed: phase wrap, grazing contact, out-of-order rings, a zero-length capsule, the
  limits, stale ticks, and non-divisor step counts? [Spec §Edge Cases]
- [x] CHK014 Do coordinates stay inside the distance function's 1,000,000 limit, by construction? [Clarifications Q1]

## Memory and performance
- [x] CHK015 Are the size limits and the judgement cost stated, with timing measured rather than asserted?
  [Spec §Limits; plan §Technical Context]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK016 Is it stated that the rules are original (from the archived design)? Is it stated that premium
  entitlement comes from the shared controller at X-R03-G01, with no store listing, ads or data collection? [Spec
  §Overrides; plan Constitution X, XII]

## Testing and evidence
- [x] CHK017 Does each success criterion carry a count? [Spec §SC-R03G0101-001…008]
- [x] CHK018 Are the evidence types named? They are run-check exits, brute-force judgement references (independent
  replay), pinned fingerprints and trace hashes (source hashes), and simulator result bundles. This kernel has no
  frames and no device samples. [Plan §Tests]

## Consistency
- [x] CHK019 Do the spec, contract and data model agree on names, ranges and reason codes? [Contract; data-model]
- [x] CHK020 Is the new package placed and justified as in Auto-Creator.md section 16? Is it wired into CI?
  [Spec §FR-R03G0101-012; plan §Complexity Tracking]

## Notes
- `/speckit-implement` reads these markers and does not change them.
