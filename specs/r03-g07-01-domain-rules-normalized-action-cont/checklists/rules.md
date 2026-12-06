# Requirements Quality Checklist: R03-G07-01 — Bessel Fountain rules

**Purpose**: Unit tests for the requirements of R03-G07-01, modelled on R03-G06-01's rules.md. The areas covered are
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, licensing, originality, paid content, privacy, no-ads, the shared drum-mode
table and its reuse, and testing and evidence.
**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-06
under the owner's standing delegation. Where an item failed, the specification or plan was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md
and its run-check record.

## Completeness
- [x] CHK001 Are all level fields named with ranges (rings, limit, pump, slots with kind, modes, start mode and level,
  crowns, lids, budget, hold, certifiedImpossible)? [Spec §Input schema; data-model]
- [x] CHK002 Are the statuses and every rejection reason and cue listed, with the cue of each reason? [Contract;
  data-model; spec §Invalid action]
- [x] CHK003 Is the puzzle-contract mapping complete (state of every slot's mode and level, move order, refusals,
  solved, rulesID, uniqueness `.goal`)? [FR-R03G0701-010; decision "Puzzle contract"; research D5]
- [x] CHK004 Is the status after a blocked commit defined (a later step returns to `playing`, the player may commit
  again)? [Spec §Edge Cases "After a blocked commit", added at checklist; data-model transitions]

## Clarity
- [x] CHK005 Is a height defined exactly as h(k) = Σ level · D_R(n, k) over every slot, with the table's formula,
  scale 1,024 and rounding rule stated? [FR-R03G0701-004, 006; decision "Mode shapes"]
- [x] CHK006 Are crowns (inclusive window) and lids (touching at h ≥ ceiling, whole rings first … last) defined
  exactly, with the swept-segment reduction justified? [Decisions "Crowns", "Lids"; FR-R03G0701-007]
- [x] CHK007 Are the mode-dial wrap, the ±L bound without wrap, and the pump over every slot stated exactly?
  [Decisions "Slots", "Pump"; FR-R03G0701-006; clarification 4]
- [x] CHK008 Are move costs, the commit-only outcome, the single non-rising reason and its order, and failure reasons
  unambiguous? [Decisions "Move cost", "Commit outcome", "Reported reason"; clarifications 1, 2, 5]
- [x] CHK009 Is the action validation order stated? [FR-R03G0701-008; contract]
- [x] CHK010 Is restart's effect on undo and redo stated? [Clarification 3; FR-R03G0701-009; US4]

## Input, actions, UX clarity and accessibility
- [x] CHK011 Is every illegal action defined so that it leaves the state unchanged and carries a reason and a cue?
  [Spec §US2; FR-R03G0701-008; §Invalid action]
- [x] CHK012 Are a wrapping mode step, a locked mode dial, a pump overrun and the exhausted budget each given an
  acceptance scenario? [Spec §US2 AS1–AS4]
- [x] CHK013 Are status values, slots and crowns required to be describable as text, with colour never the only cue
  and no UI in this feature? [Spec §Edge Cases "Accessibility"; Assumptions]

## Determinism and GLSL 3 portability
- [x] CHK014 Is the truth integer-only (a pinned table, no run-time J₀, sine or cosine), with a canonical encoding
  accepted only as canonical bytes? [FR-R03G0701-002, 004; spec §Impossible states]
- [x] CHK015 Is the absence of any random source and wall clock stated, with GLSL portability placed in a later
  feature? [Spec §Replay strategy]
- [x] CHK016 Is the win independent of the tick, with the source's u(t) and 6-tick hold given exact, non-waiting
  meanings? [Decisions "The source's u(t)", "Held for 6 fixed ticks"]
- [x] CHK017 Is cross-platform agreement proven by pinned fingerprints, a readout hash and a judgement digest on 3
  platforms, each defined? [FR-R03G0701-011; SC-R03G0701-001, 007]

## Numeric robustness and edge cases
- [x] CHK018 Is each addressed: mode wrap, level bounds, silent slots, sign, the rim, the pump, fixed slots, an already
  risen start, the limits, stale ticks, ended levels, phase wrapping, singular derivatives and grazing views? [Spec
  §Edge Cases; counterexamples 1–3]
- [x] CHK019 Is every impossible stored state listed with its refusal, including the rim and the settings bound?
  [Spec §Input schema "Impossible states"; SC-R03G0701-002]
- [x] CHK020 Is the table's rounding safety stated measurably (no entry within 10⁻⁶ of a boundary; 195 entries
  recomputed)? [Decision "Mode shapes"; SC-R03G0701-007; plan §Fail-closed]
- [x] CHK021 Is the prefix test required to be sound and exact on full settings, with its bounds defined?
  [FR-R03G0701-007; plan §Fail-closed "Prefix soundness"; research D3]

## Memory and performance
- [x] CHK022 Are the size limits, the per-judgement work, the height bound 12,288, the 1,000,000-setting bound, the
  digest's 4,096-board limit and the memory budget stated, with timing measured rather than asserted? [Spec
  §Limits; plan Technical Context]

## Shared drum-mode table and reuse
- [x] CHK023 Is `DrumModes` required to be game-free, documented, baselined and tested in `VisualCoreMath`, and are
  `RingTurns`, `CanonicalJSON`, `CurriculumText.isSlug` and the puzzle pieces required to be reused without local
  copies? [FR-R03G0701-004, 005, 012; plan Constitution II]
- [x] CHK024 Is the absence of an adopter justified (no committed Bessel code; `StandingMode` unchanged)? [Research
  D2; spec §Overrides "No drum-mode table exists"]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK025 Is it stated that the rules are original (from the archived design), that premium entitlement comes from
  the shared controller at X-R03-G07, and that there is no store listing, ad or data collection? [Spec §Overrides;
  plan Constitution X, XII]
- [x] CHK026 Is duplication of the earlier wave games ruled out with named differences (Harmonic Archipelago, Harmonic
  Bridges, Harmonic Helix, Ripple Clockwork, Wave Knot Keeper) and the hue games? [Spec §Rejection as a duplicate]

## Testing and evidence
- [x] CHK027 Does each success criterion carry a count or a pass/fail outcome, and are the evidence types named
  (run-check exits, an independent evaluation, pinned fingerprints, readout hash and judgement digest, simulator
  result bundles, the API baseline; GL screenshots in R03-G07-04 and later; device samples after
  ImplementationLock-100)? [SC-R03G0701-001…008; plan §Tests and commands; spec §UI behaviour]
- [x] CHK028 Is a false green from a checkbox ruled out (ticks need reproduced proof), and do spec, contract and data
  model agree on names, ranges, hold 6, reasons, cues and reason codes? [This file's ownership note; contract;
  data-model]

## Notes
- One item needed spec text: CHK004 (the status after a blocked commit, added to §Edge Cases on 2026-12-06).
- `/speckit-implement` reads these markers and does not change them.
