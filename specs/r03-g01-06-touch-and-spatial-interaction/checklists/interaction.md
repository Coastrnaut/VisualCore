# Requirements Quality Checklist: R03-G01-06 — Harmonic Helix touch and spatial interaction

**Purpose**: unit tests for the requirements of R03-G01-06, modelled on R03-G01-05's shading.md. Covers:

- completeness;
- UX clarity;
- accessibility;
- GLSL 3 portability;
- determinism;
- memory and performance;
- licensing and originality;
- paid content, privacy and no-ads;
- testing and evidence.

**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the mapping from every gesture to its outcome stated? [Spec §FR-001 … 004; research D1]
  - tap;
  - double tap;
  - drag from a spiral, a ring, a volume and empty space;
  - pinch;
  - cancel.
- [x] CHK002 Is the full keyboard map given, with keys and commands? [Spec §FR-006; data-model.md §HelixKeyCommand]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust, activate and custom actions?
  [Spec §FR-007]
- [x] CHK004 Is the response to every `RejectReason` named, with its cue and announcement? [Spec §FR-008;
  data-model.md §HelixFeedback]
- [x] CHK005 Are the input settings listed with ranges and the reason code `r3-g01.input`? [Spec §Input schema]

## UX clarity

- [x] CHK006 Is the drag direction defined geometrically, including the foreshortened case?
  [Spec clarification 1; research D3]
- [x] CHK007 Is "one step" quantified (24 points of travel), with rounding and the clamp? [Spec §FR-003]
- [x] CHK008 Is the selection highlight measurable? [Spec §SC-007]
  - hue kept within 15°;
  - luminance +0.05;
  - glow cap kept.
- [x] CHK009 Is it stated when a move is spent and when it is not? [Spec §FR-009]

## Accessibility

- [x] CHK010 Is parity between touch, keyboard and VoiceOver stated as equal action lists and move counts?
  [Spec §SC-004, FR-009]
- [x] CHK011 Are touch targets tied to the shared 44-point HUD scale and Dynamic Type? [Spec §FR-011]
- [x] CHK012 Is Reduce Motion handled for the view reset and the shake cue? [Spec §US3 AC2;
  §Replay, invalid actions, UI]
- [x] CHK013 Is every refusal announced for VoiceOver? [Spec §FR-008, US5]

## Portability

- [x] CHK014 Is the shader change bounded: one uniform, GLSL ES 3.00, no extension, twin parity within 2/255?
  [Spec §Non-functional guardrails; corrected 2026-12-03]
- [x] CHK015 Are both simulator runtimes required for transcripts and stills? [Spec §SC-001, SC-006, SC-008]

## Determinism

- [x] CHK016 Are clock reads, randomness and device state excluded from the interaction? [Spec §Non-functional
  guardrails; corrected 2026-12-03]
- [x] CHK017 Is the replay basis the action list, not pointer events, with a pinned digest? [Spec §Replay, SC-006]
- [x] CHK018 Is the camera excluded from game state, with a fingerprint check? [Spec §US3 AC3, FR-004]

## Memory and performance

- [x] CHK019 Are memory bounds stated for the interaction, the pickables and the preview rebuilds?
  [Spec §Non-functional guardrails; corrected 2026-12-03]
- [x] CHK020 Are latency and feel deferred to devices, with no simulator timing claim? [Spec §Non-functional
  guardrails]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK021 Is originality stated: no third-party gesture libraries or assets? [Spec §Non-functional guardrails;
  corrected 2026-12-03]
- [x] CHK022 Are entitlement, input privacy, analytics and ads stated as untouched or absent? [Spec §Non-functional
  guardrails; corrected 2026-12-03]

## Edge cases

- [x] CHK023 Are these addressed? [Spec §Edge Cases]
  - a second finger during a drag;
  - a system cancel;
  - a very large drag;
  - a resize mid-drag;
  - spin during a gesture;
  - a stale tick;
  - lit-drawing fallback.
- [x] CHK024 Are the impossible states listed, so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK025 Is each success criterion tied to a run command? [quickstart.md steps 1 … 4]
- [x] CHK026 Are all the evidence types named? [Spec §SC-001, SC-006, SC-008; quickstart]
  - command exit (run-check);
  - independent replay proof (the Core replays the action list; digest pinned);
  - final render screenshots (highlight and preview PNGs with SHA-256);
  - source hash (the commit);
  - the simulator result (the run log);
  - later, signed device samples.
- [x] CHK027 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
