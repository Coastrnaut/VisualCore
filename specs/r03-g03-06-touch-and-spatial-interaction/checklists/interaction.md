# Requirements Quality Checklist: R03-G03-06 — Prism Symphony touch and spatial interaction

**Purpose**: unit tests for the requirements of R03-G03-06, modelled on R03-G02-06's interaction.md. Covers:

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

**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-04 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the mapping from every gesture to its outcome stated? [Spec §FR-001 … 006; research D2, D4]
  - tap on an adjustable prism, a fixed prism, a ring, a voice, the links and empty space;
  - double tap;
  - drag from an adjustable prism, a fixed prism, a ring, a blocker and empty space;
  - pinch;
  - cancel.
- [x] CHK002 Is the full keyboard map given, with keys and commands (16 kinds)? [Spec §FR-007; data-model.md
  §PrismKeyCommand]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust, activate and custom actions,
  for adjustable prisms, fixed prisms and rings? [Spec §FR-008; data-model.md §Accessibility elements]
- [x] CHK004 Is the response to each of the 9 `RejectReason`s named, with its cue and announcement? [Spec §FR-009,
  SC-005; research D7]
- [x] CHK005 Are the input settings listed with ranges, defaults and the reason code `r3-g03.input`? [Spec §Input
  schema]
- [x] CHK006 Is the pending count's mapping to one action (turn for ±1, set otherwise) defined for touch, keyboard
  digits and VoiceOver? [Spec clarification 1, FR-003, FR-007, FR-008]

## UX clarity

- [x] CHK007 Is the twist defined geometrically: axis, centre, sense, the end-on and near-centre fallbacks, and the
  occurrence chosen for a shared prism? [Spec clarification 2; research D3]
- [x] CHK008 Is "one place" quantified (24 points of arc), with rounding and the ±(n − 1) clamp? [Spec §FR-003]
- [x] CHK009 Is the highlight measurable (hue within 15°, encoded luminance +0.05, cap 0.40, glow rules kept)?
  [Spec §SC-007, clarification 3]
- [x] CHK010 Is it stated when a move is spent and when it is not? [Spec §FR-010]
- [x] CHK011 Are the ring-reading words fixed, without colour names? [Spec clarification 8, FR-004]

## Accessibility

- [x] CHK012 Is parity between touch, keyboard and VoiceOver stated as equal action lists and move counts (12 of
  12)? [Spec §SC-004, FR-010]
- [x] CHK013 Are touch targets tied to the shared 44-point HUD scale and Dynamic Type? [Spec §Replay, invalid
  actions, UI; research D6 (`grown(minimum: 44)`)]
- [x] CHK014 Is Reduce Motion handled for the view reset and the shake and lock cues? [Spec §Replay, invalid
  actions, UI]
- [x] CHK015 Is every refusal except `staleTick` announced for VoiceOver? [Spec §FR-009, US5]

## Portability

- [x] CHK016 Is the shader change bounded: one uniform, GLSL ES 3.00, no extension, twin parity within 2/255?
  [Spec §Non-functional guardrails]
- [x] CHK017 Are both simulator runtimes required for transcripts and stills? [Spec §SC-001, SC-006, SC-008]

## Determinism

- [x] CHK018 Are clock reads, randomness and device state excluded from the interaction and the shared flow? [Spec
  §Non-functional guardrails, clarification 7]
- [x] CHK019 Is the replay basis the action list, not pointer events, with a pinned digest? [Spec §Replay, SC-006]
- [x] CHK020 Is the camera excluded from game state, with a fingerprint check? [Spec §SC-003, FR-005]

## Memory and performance

- [x] CHK021 Are memory bounds stated for the interaction, the pickables (≤ 34) and the preview rebuild (one prism
  part)? [Spec §Non-functional guardrails, clarification 5; plan §Technical Context (corrected 2026-12-04: the
  pickables are mesh references, not ring samples)]
- [x] CHK022 Are latency and feel deferred to devices, with no simulator timing claim? [Spec §Non-functional
  guardrails]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK023 Is originality stated: no third-party gesture libraries or assets? [Spec §Non-functional guardrails]
- [x] CHK024 Are entitlement, input privacy, analytics and ads stated as untouched or absent? [Spec §Non-functional
  guardrails]

## Shared reuse

- [x] CHK025 Is the shared cut named piece by piece, with its package and what stays per game? [Spec clarification
  6, FR-012; research D1; contracts/interaction.md]
- [x] CHK026 Is a measurable proof required that the lift changed no Ripple behaviour (unchanged public API, pinned
  interaction digest and tests)? [Spec §SC-006, FR-012; research D1]
- [x] CHK027 Is copying Ripple's flow named as a rejection condition? [Spec §Rejection as a duplicate]

## Edge cases

- [x] CHK028 Are these addressed? [Spec §Edge Cases]
  - a second finger during a twist;
  - a system cancel;
  - a very large twist;
  - a prism end-on and from behind;
  - a shared prism touched at another occurrence;
  - a resize mid-twist;
  - a stale tick;
  - lit-drawing fallback.
- [x] CHK029 Are the impossible states listed, so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK030 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK031 Are all the evidence types named (command exit, independent replay proof, render stills, source hash,
  simulator run log, later signed device samples)? [Spec §Exit gates]
- [x] CHK032 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates; this checklist's ownership note]
