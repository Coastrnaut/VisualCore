# Requirements Quality Checklist: R03-G02-06 — Ripple Clockwork touch and spatial interaction

**Purpose**: unit tests for the requirements of R03-G02-06, modelled on R03-G01-06's interaction.md. Covers:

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

**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the mapping from every gesture to its outcome stated? [Spec §FR-001 … 005; research D3, D4]
  - tap on a controllable gear, a blocker and empty space;
  - double tap;
  - drag from a dial gear, a selector-only gear, a blocker and empty space;
  - pinch;
  - cancel.
- [x] CHK002 Is the full keyboard map given, with keys and commands (13)? [Spec §FR-007; data-model.md
  §ClockKeyCommand]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust, activate and custom actions,
  for dial, selector and dual gears? [Spec §FR-008]
- [x] CHK004 Is the response to each of the 9 `RejectReason`s named, with its cue and announcement? [Spec §FR-009,
  SC-005; research D9]
- [x] CHK005 Are the input settings listed with ranges, defaults and the reason code `r3-g02.input`? [Spec §Input
  schema]
- [x] CHK006 Is the ratio shift defined for touch, keyboard and VoiceOver, and its absence for gears without a
  selector? [Spec §US2, FR-004]

## UX clarity

- [x] CHK007 Is the twist defined geometrically: centre, tangent, sense and the edge-on and near-centre fallbacks?
  [Spec clarification 1; research D3]
- [x] CHK008 Is "one step" quantified (24 points of arc), with rounding and the clamp? [Spec §FR-003]
- [x] CHK009 Is the gear highlight measurable (hue within 15°, encoded luminance +0.05, cap 0.40, glow rules kept)?
  [Spec §SC-007, clarification 3]
- [x] CHK010 Is it stated when a move is spent and when it is not? [Spec §FR-010]

## Accessibility

- [x] CHK011 Is parity between touch, keyboard and VoiceOver stated as equal action lists and move counts (16 of 16)?
  [Spec §SC-004, FR-010]
- [x] CHK012 Are touch targets tied to the shared 44-point HUD scale and Dynamic Type? [Spec §Replay, invalid actions,
  UI; plan §Summary (`grownFrame`)]
- [x] CHK013 Is Reduce Motion handled for the view reset and the shake and lock cues? [Spec §US3 AC3; §Replay,
  invalid actions, UI]
- [x] CHK014 Is every refusal except `staleTick` announced for VoiceOver? [Spec §FR-009, US5]

## Portability

- [x] CHK015 Is the shader change bounded: one uniform, GLSL ES 3.00, no extension, twin parity within 2/255?
  [Spec §Non-functional guardrails]
- [x] CHK016 Are both simulator runtimes required for transcripts and stills? [Spec §SC-001, SC-006, SC-008]

## Determinism

- [x] CHK017 Are clock reads, randomness and device state excluded from the interaction? [Spec §Non-functional
  guardrails]
- [x] CHK018 Is the replay basis the action list, not pointer events, with a pinned digest? [Spec §Replay, SC-006]
- [x] CHK019 Is the camera excluded from game state, with a fingerprint check? [Spec §US3 AC3, FR-005]

## Memory and performance

- [x] CHK020 Are memory bounds stated for the interaction, the pickables (≤ 14) and the preview rebuild (path only)?
  [Spec §Non-functional guardrails, clarification 5]
- [x] CHK021 Are latency and feel deferred to devices, with no simulator timing claim? [Spec §Non-functional
  guardrails]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK022 Is originality stated: no third-party gesture libraries or assets? [Spec §Non-functional guardrails]
- [x] CHK023 Are entitlement, input privacy, analytics and ads stated as untouched or absent? [Spec §Non-functional
  guardrails]

## Shared reuse

- [x] CHK024 Is the shared cut named piece by piece, with the target package of each? [Spec clarification 2,
  FR-012; research D1]
- [x] CHK025 Is a measurable proof required that the lift changed no Helix behaviour (unchanged transcript digest,
  look digest, stills)? [Spec §SC-006; research D1]
- [x] CHK026 Is copying a Helix helper named as a rejection condition? [Spec §Rejection as a duplicate]

## Edge cases

- [x] CHK027 Are these addressed? [Spec §Edge Cases]
  - a second finger during a twist;
  - a system cancel;
  - a very large twist;
  - a gear edge-on and from behind;
  - a resize mid-twist;
  - moving gears during a gesture;
  - a stale tick;
  - lit-drawing fallback.
- [x] CHK028 Are the impossible states listed, so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK029 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK030 Are all the evidence types named (command exit, independent replay proof, render stills, source hash,
  simulator run log and result summary, later signed device samples)? [Spec §Exit gates; corrected 2026-12-03:
  the evidence-type line was added]
- [x] CHK031 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates; this checklist's ownership note]
