# Requirements Quality Checklist: R03-G08-06 — Phase Prism touch and spatial interaction

**Purpose**: unit tests for the requirements of R03-G08-06, modelled on R03-G07-06's interaction.md. Covers:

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

**Created**: 2026-12-10
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-10 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the mapping from every gesture to its outcome stated? [Spec §FR-001 … 006, Edge Cases; research D1;
  data-model.md §State transitions]
  - tap on an adjustable chamber, a fixed chamber, an adjustable source, a locked source, a ring, a cage, a light bead,
    the frame and empty space;
  - double tap;
  - drag from a steppable dial (half a step, a long sweep, back to 0, drifting onto another chamber), a locked dial, a
    ring, a cage, a bead, the frame and empty space;
  - pinch; cancel.
- [x] CHK002 Is the full keyboard map given, with keys, commands and the no-selection start? [Spec §FR-007;
  research D7]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust and custom actions, for adjustable
  and fixed chambers, adjustable and locked sources, rings and cages? [Spec §FR-008; data-model.md §Accessibility
  elements]
- [x] CHK004 Is the response to each of the 9 `PrismRejectReason`s and the 2 blocked drags named, with its cue and
  announcement? [Spec §FR-009, SC-005, §Replay, invalid actions, UI and limits (refusal table)]
- [x] CHK005 Are the preview's contents defined (the stepped pointer or harmonic marks, every bead re-lit, ring and
  cage states) and its source (`stepped` of the shown setting)? [Spec §FR-003, US1 AC1, Clarifications (preview
  tier); research D5]
- [x] CHK006 Is the highlight defined for each selectable thing (a whole chamber or source part, a single ring by code,
  a single cage by code) and is it stated that beads are read, not selected? [Spec §FR-004, FR-006, Clarifications
  (highlight); research D6]
- [x] CHK007 Are all new files and edits listed? [Spec §Proposed files; plan §Project Structure]
  Gap fixed: the spec named the lifts only as "named by the plan's copy check"; Proposed files now name M1–M6 and the
  adopting games.
- [x] CHK008 Is what is announced after an accepted step, undo, redo, restart and commit stated, for every judgement?
  [Spec §Replay, invalid actions, UI and limits (after an accepted action)]

## UX clarity

- [x] CHK009 Is the stepped dial defined by the touch-down pick, not the release position? [Spec §US1 AC5,
  counterexample 2]
- [x] CHK010 Is the direction of +1 defined against the picture for both dials and the twist sense fixed? [Spec
  Clarifications (phase ring twist); research D3]
- [x] CHK011 Is the travel that arms a step quantified (half a step, 12 points at the default 24)? [plan §Numeric
  stability; Spec §Input schema]
- [x] CHK012 Are the ring, cage and facet of a hit defined exactly (nearest centre, cages with z set to 0, lit facets
  only, ties to the lower index)? [Spec §Edge Cases, Clarifications (merged-part split); plan §Numeric stability]
- [x] CHK013 Are the reading texts given word for word, numbered as stated, with exact fractions "n of 4^k" and colour
  never the only carrier? [Spec §FR-004, FR-008, Assumptions; research D10]
- [x] CHK014 Are the camera rate, its limits and the reset quantified? [Spec §FR-005, SC-003]
- [x] CHK015 Are the cue durations and their Reduce Motion behaviour stated? [Spec §Replay, invalid actions, UI and
  limits]

## Accessibility

- [x] CHK016 Does every touch action have a keyboard and a VoiceOver path with the same action and move cost? [Spec
  §US4, FR-007, FR-008, FR-010, SC-004]
- [x] CHK017 Are element frames, minimum target size and hidden parts specified? [Spec §FR-008; research D2, D7;
  plan §Constitution Check (44-pt targets)]
- [x] CHK018 Is "Reset view" reachable without touch? [Spec §FR-007 (0), FR-008 (shared element)]

## GLSL 3 portability

- [x] CHK019 Is the highlight bounded to uniforms in GLSL ES 3.00 variant programs, with no extension, and is the
  no-highlight picture required to be bit-identical? [Spec §Non-functional guardrails, FR-006, SC-007; research D6]
- [x] CHK020 Is CPU–GPU parity quantified (2/255) on both runtimes, including the single-code coverage? [Spec
  §SC-007, SC-008; contracts/interaction.md §PhasePrismExperience]

## Determinism

- [x] CHK021 Are clock, random source and device state excluded from the interaction, with time only from events?
  [Spec §Non-functional guardrails; Clarifications (timings)]
- [x] CHK022 Is replay defined from action lists, with pointer transcripts only as fixtures and a pinned digest?
  [Spec §Replay, FR-011, SC-006; research D9]

## Memory and performance

- [x] CHK023 Are the picking cap (33 pickables, one pick per touch-down) and the rebuild cap (the stepped chamber or
  source part and the light, rings and cages parts per frame) stated? [Spec §Non-functional guardrails,
  Clarifications (preview tier)]
  Gap fixed: the spec named only the light parts; the rings' and cages' states follow the previewed setting, so their
  parts rebuild too (plan §Technical Context).
- [x] CHK024 Is the memory budget quantified (under 1 MB, no mesh copies)? [Spec §Non-functional guardrails; plan
  §Technical Context]
- [x] CHK025 Is device-only measurement of latency stated, with no simulator timing claimed? [Spec §Non-functional
  guardrails]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK026 Are third-party gesture code, assets and textures excluded? [Spec §Non-functional guardrails]
- [x] CHK027 Is entitlement untouched and the experience premium through the shared controller? [Spec §Canonical
  overrides]
- [x] CHK028 Are recording, logging, analytics, ad SDKs and tracking identifiers excluded? [Spec §Non-functional
  guardrails]

## Shared reuse

- [x] CHK029 Is every shared piece reused named, and is a change to one gated by a failing test and an ADR? [Spec
  §Canonical overrides "No new input stack"]
- [x] CHK030 Is each new shared piece justified by the copies it prevents (or as a first use), with its adopters and
  their unchanged pins named, and are the bodies not lifted recorded with a reason? [Spec §FR-012, SC-006; research
  D8]
- [x] CHK031 Are the conditions for rejecting the feature as a duplicate stated? [Spec §Rejection as a duplicate]

## Edge cases and impossible states

- [x] CHK032 Are these addressed? [Spec §Edge Cases]
  - a second finger during a sweep;
  - a system cancel;
  - a sweep back to the start;
  - the phase wrap and the harmonic wrap;
  - which ring, which cage, which facet; a dark facet;
  - the frame;
  - a failed commit;
  - a new level;
  - a resize mid-gesture;
  - lit-drawing fallback;
  - a stale tick.
- [x] CHK033 Are the impossible states listed, so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK034 Is each success criterion tied to a run command? [quickstart.md §Host, §Simulators, §Gate checks]
- [x] CHK035 Are all the evidence types named (command exit, independent replay proof, render stills, source hash,
  simulator run log, later signed device samples)? [Spec §Exit gates]
- [x] CHK036 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates; this checklist's ownership note]
