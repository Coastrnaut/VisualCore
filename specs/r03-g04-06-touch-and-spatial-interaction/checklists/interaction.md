# Requirements Quality Checklist: R03-G04-06 — Harmonic Archipelago touch and spatial interaction

**Purpose**: unit tests for the requirements of R03-G04-06, modelled on R03-G03-06's interaction.md. Covers:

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
  - tap on a crown, a rock, an island fixed in both, a membrane, a stone, the storm and empty space;
  - double tap;
  - drag from an adjustable crown or rock, a fixed control, a membrane, a blocker and empty space;
  - pinch;
  - cancel.
- [x] CHK002 Is the full keyboard map given, with keys and commands (16 kinds in 23 bindings)? [Spec §FR-007;
  data-model.md §ArchipelagoKeyCommand]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust, activate and custom actions,
  for mode and phase controls, islands fixed in both and bridges? [Spec §FR-008; data-model.md §Accessibility
  elements]
- [x] CHK004 Is the response to each of the 10 `ArchipelagoRejection`s named, with its cue and announcement? [Spec
  §FR-009, SC-005; research D7]
- [x] CHK005 Are the input settings listed with ranges, defaults and the reason code `r3-g04.input`? [Spec §Input
  schema; data-model.md §ArchipelagoInputSettings]
- [x] CHK006 Is the pending count's mapping to one action (tune for ±1, set otherwise) defined for touch, arrows,
  digits and VoiceOver, for both mode and phase? [Spec FR-003, FR-007, FR-008, clarification 5; research D4 (both
  tunes wrap, checked in `HarmonicArchipelagoPlay.apply`)]

## UX clarity

- [x] CHK007 Is the twist defined geometrically: centre, axis, radius, sense, edge-on fallback, and the crown/rock
  split by world height? [Spec clarification 2, edge cases "Crown seen edge-on", "Crown seen from below", "Crown or
  rock"; research D3]
- [x] CHK008 Is "one place" quantified (24 points of arc or screen x), with rounding and the ±(S − 1) and ±(n − 1)
  clamps? [Spec §FR-003, §Input schema]
- [x] CHK009 Is the highlight measurable (hue within 15°, encoded luminance +0.05, cap 0.40, glow and flash rules
  kept, bit-identical frames with nothing selected)? [Spec §SC-007, FR-006; research D5]
- [x] CHK010 Is it stated when a move is spent and when it is not? [Spec §FR-010]
- [x] CHK011 Are the bridge-reading words fixed and tied to one source, without colour names? [Spec clarification 1,
  FR-004 (corrected 2026-12-04 at clarify: the state word comes from the drawn membrane states, the detail from the
  judgement)]

## Accessibility

- [x] CHK012 Is parity between touch, keyboard and VoiceOver stated as equal action lists and move counts (16 of
  16)? [Spec §SC-004, FR-010]
- [x] CHK013 Are touch targets tied to the shared 44-point HUD scale and Dynamic Type? [Spec §Replay, invalid
  actions, UI; research D6]
- [x] CHK014 Is Reduce Motion handled for the view reset and the shake and lock cues? [Spec §US3, §Replay, invalid
  actions, UI]
- [x] CHK015 Is every refusal except `staleTick` announced for VoiceOver? [Spec §FR-009, US5]

## Portability

- [x] CHK016 Is the shader change bounded: one float uniform, GLSL ES 3.00, no extension, twin parity within 2/255?
  [Spec §Non-functional guardrails; contracts/interaction.md (`u_select`)]
- [x] CHK017 Are both simulator runtimes required for transcripts and stills, consistently in spec, plan and
  quickstart? [Spec §SC-001, SC-006, SC-008 (corrected 2026-12-04: plan §Technical Context and quickstart step 3
  said one sim-27.2 pass; both now run the interaction classes on sim-27.2 and sim-26.5)]

## Determinism

- [x] CHK018 Are clock reads, randomness and device state excluded from the interaction and the shared pieces?
  [Spec §Non-functional guardrails, clarification 4]
- [x] CHK019 Is the replay basis the action list, not pointer events, with a pinned digest? [Spec §Replay, SC-006;
  research D8]
- [x] CHK020 Is the camera excluded from game state, with a fingerprint check? [Spec §SC-003, FR-005]

## Memory and performance

- [x] CHK021 Are memory bounds stated for the interaction, the pickables (≤ 25) and the preview rebuild (one island
  part and ≤ 7 membranes)? [Spec clarification 6, §Non-functional guardrails (corrected 2026-12-04 at plan: the
  pickables are the scene parts, one stone part per bridge and one storm part, not 56 primitives); plan §Technical
  Context]
- [x] CHK022 Are latency and feel deferred to devices, with no simulator timing claim? [Spec §Non-functional
  guardrails]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK023 Is originality stated: no third-party gesture libraries or assets? [Spec §Non-functional guardrails]
- [x] CHK024 Are entitlement, input privacy, analytics and ads stated as untouched or absent? [Spec §Non-functional
  guardrails]

## Shared reuse

- [x] CHK025 Is the shared cut named piece by piece, with its package and what stays per game? [Spec clarification
  5, FR-012; research D1; contracts/interaction.md]
- [x] CHK026 Is a measurable proof required that the lift changed no Prism behaviour (unchanged public API, pinned
  interaction digest `7c525741…1344d` and tests)? [Spec §SC-006, FR-012; research D1]
- [x] CHK027 Is copying Prism's mapping or the twist flow named as a rejection condition? [Spec §Rejection as a
  duplicate]

## Edge cases

- [x] CHK028 Are these addressed? [Spec §Edge Cases]
  - a second finger during a gesture;
  - a system cancel;
  - a very large gesture;
  - a crown edge-on and from below;
  - crown or rock by hit height;
  - input on the other control while a count is pending;
  - a blocked play;
  - a resize mid-gesture;
  - a stale tick;
  - lit-drawing fallback.
- [x] CHK029 Are the impossible states listed, so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK030 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK031 Are all the evidence types named (command exit, independent replay proof, render stills, source hash,
  simulator run log, later signed device samples)? [Spec §Exit gates]
- [x] CHK032 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates; this checklist's ownership note]
