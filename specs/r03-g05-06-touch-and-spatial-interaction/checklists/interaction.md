# Requirements Quality Checklist: R03-G05-06 — Color Alchemy Spires touch and spatial interaction

**Purpose**: unit tests for the requirements of R03-G05-06, modelled on R03-G04-06's interaction.md. Covers:

- completeness;
- UX clarity;
- accessibility;
- GLSL 3 portability;
- determinism;
- memory and performance;
- licensing and originality;
- paid content, privacy and no-ads;
- shared reuse;
- testing and evidence.

**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-05 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the mapping from every gesture to its outcome stated? [Spec §FR-001 … 006; research D2, D3]
  - tap on a tray slot (with discs, empty, armed), a plinth (with or without an armed kind), a rock, a fixed spire, a
    beam and empty space;
  - double tap;
  - drag from a tray slot (with discs, empty), a plinth (with discs, empty), a rock, a fixed spire, a beam and empty
    space;
  - release over a cell, the tray, a beam and empty space;
  - pinch; cancel.
  Gap fixed: tapping the armed slot (disarm) and tapping an empty slot (cue and text) were in research D3 only; added
  to FR-R03G0506-004.
- [x] CHK002 Is the full keyboard map given, with keys and commands (14 kinds in 22 bindings)? [Spec §FR-007;
  research D6; data-model.md §SpireKeyCommand]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust, activate and custom actions,
  for plinths, rocks, fixed spires, tray kinds and beams? [Spec §FR-008; research D7]
  Gap fixed: activating a tray kind with none left, or one already armed, was unspecified; added to FR-R03G0506-008.
- [x] CHK004 Is the response to each of the 12 `SpireRejectReason`s named, with its cue and announcement? [Spec
  §FR-009, SC-005; research D11]
- [x] CHK005 Are the preview's contents defined for both carry directions and for a target that cannot take the
  disc? [Spec §FR-003, US1, US2, Edge Cases; research D4]
- [x] CHK006 Is the highlight defined for each selectable thing (cell, beam, armed slot) including the tray's
  single part? [Spec §FR-006; Clarifications 3; research D5]
- [x] CHK007 Are all new files and edits listed? [Spec §Proposed files; plan §Project Structure]

## UX clarity

- [x] CHK008 Is "over a cell" and "over the tray" at release defined by a pick, not by a screen distance? [Spec
  §FR-002, FR-003; research D2]
- [x] CHK009 Is the tray slot of a hit defined exactly (world x, pitch 0.90, ties)? [Spec §Edge Cases; plan §Numeric
  stability]
- [x] CHK010 Is the lifetime of the armed kind stated (until tapped again, Escape, empty space, or its count reaches
  0)? [Spec §Edge Cases, Assumptions; research D3]
- [x] CHK011 Are the reading texts given word for word and colour-free? [Spec §FR-004, FR-008, Assumptions;
  research D11]
- [x] CHK012 Is the camera rate, its limits and the reset quantified? [Spec §FR-005, SC-003]
- [x] CHK013 Are the cue durations and their Reduce Motion behaviour stated? [Spec §Replay, invalid actions, UI and
  limits]

## Accessibility

- [x] CHK014 Does every touch action have a keyboard and a VoiceOver path with the same action and move cost? [Spec
  §US4, FR-007, FR-008, FR-010, SC-004]
- [x] CHK015 Are element frames, minimum target size and hidden parts specified? [Spec §FR-008; research D7]
- [x] CHK016 Is "Reset view" reachable without touch? [Spec §FR-007 (0), FR-008 (container action)]

## GLSL 3 portability

- [x] CHK017 Is the highlight bounded to uniforms in the existing GLSL ES 3.00 fragments, with no extension, and is
  the no-highlight picture required to be bit-identical? [Spec §Non-functional guardrails, FR-006; research D5]
- [x] CHK018 Is CPU–GPU parity quantified (2/255) on both runtimes? [Spec §SC-007]

## Determinism

- [x] CHK019 Are clock, random source and device state excluded from the interaction, with time only from events?
  [Spec §Non-functional guardrails; Clarifications 5]
- [x] CHK020 Is replay defined from action lists, with pointer transcripts only as fixtures and a pinned digest?
  [Spec §Replay, FR-011, SC-006; research D10]

## Memory and performance

- [x] CHK021 Are the picking cap (49 pickables, one pick per touch-down and per carrying move) and the rebuild cap
  (one plinth part and the tray part per frame) stated? [Spec §Non-functional guardrails; Clarifications 5]
- [x] CHK022 Is the memory budget quantified (under 1 MB, no mesh copies)? [Spec §Non-functional guardrails; plan
  §Technical Context]
- [x] CHK023 Is device-only measurement of latency stated, with no simulator timing claimed? [Spec §Non-functional
  guardrails]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK024 Are third-party gesture code, assets and textures excluded? [Spec §Non-functional guardrails]
- [x] CHK025 Is entitlement untouched and the experience premium through the shared controller? [Spec §Input,
  Canonical overrides]
- [x] CHK026 Are recording, logging, analytics, ad SDKs and tracking identifiers excluded? [Spec §Non-functional
  guardrails]

## Shared reuse

- [x] CHK027 Is every shared piece reused named, and is a change to one gated by a failing test and an ADR? [Spec
  §Canonical overrides "No new input stack"]
- [x] CHK028 Is each new shared piece justified by a copy it prevents, with its adopters and their unchanged pins
  named? [Spec §FR-012, SC-006; plan §Summary; research D1, D8, D9]
- [x] CHK029 Are the conditions for rejecting the feature as a duplicate stated? [Spec §Rejection as a duplicate]

## Edge cases and impossible states

- [x] CHK030 Are these addressed? [Spec §Edge Cases]
  - a second finger during a carry;
  - a system cancel;
  - a release over the source;
  - plinth or top disc;
  - which tray slot;
  - a hover over a cell that cannot take the disc;
  - a hover moving between cells;
  - the armed kind running out;
  - a blocked play;
  - a new level;
  - a resize mid-gesture;
  - lit-drawing fallback;
  - a stale tick.
- [x] CHK031 Are the impossible states listed, so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK032 Is each success criterion tied to a run command? [quickstart.md §Host, §Simulators, §Gate checks]
- [x] CHK033 Are all the evidence types named (command exit, independent replay proof, render stills, source hash,
  simulator run log, later signed device samples)? [Spec §Exit gates]
- [x] CHK034 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates; this checklist's ownership note]
