# Requirements Quality Checklist: R03-G09-06 — Polar Waveglass touch and spatial interaction

**Purpose**: unit tests for the requirements of R03-G09-06, modelled on R03-G08-06's interaction.md. Covers:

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

**Created**: 2026-12-11
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-11 under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the mapping from every gesture to its outcome stated? [Spec §FR-001 … 006, Edge Cases; research D1;
  data-model.md §State transitions]
  - tap on an adjustable and a fixed twist, petal and amplitude dial, a crest bead, the rim tube, a gate, a shard, the
    disk, the frame and empty space;
  - double tap;
  - drag from a steppable dial (half a step, a long sweep, back to 0, drifting onto another dial), a fixed dial, a
    crest, a gate, a shard, the tube, the disk, the frame and empty space;
  - pinch; cancel.
- [x] CHK002 Is the full keyboard map given, with keys, commands, the dial order and the no-selection start? [Spec
  §FR-007; research D7]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust and custom actions, for adjustable
  and fixed dials of all three kinds, crests, gates and shards? [Spec §FR-008; data-model.md §Accessibility elements]
- [x] CHK004 Is every reading's text fixed word for word (dial, crest, gate, shard, rim tube), including every state
  word? [Spec §FR-004; research D10]
- [x] CHK005 Is the refusal table complete for all eight `ActionRejected.Reason` values and the three blocked drags,
  with the cue of each? [Spec §FR-009, §Replay, invalid actions, UI and limits]
- [x] CHK006 Are the commit texts given for every `PolarJudgement` case, solved and impossible? [Spec §Replay, invalid
  actions, UI and limits "After an accepted action"]
- [x] CHK007 Are the input schema fields given with their ranges, defaults and refusal code, and the fixed values
  listed apart from them? [Spec §Input schema]

## UX clarity

- [x] CHK008 Is "+1" defined for each dial kind with its geometric direction and its fallback? [Spec clarification 1;
  research D3]
- [x] CHK009 Is "half a step" quantified (12 points at the default 24) and is the clamp stated? [Spec §FR-003; plan
  §Numeric stability]
- [x] CHK010 Is the dial a sweep steps fixed at touch-down, independent of where the finger lifts? [Spec US1 AS5,
  counterexample 2]
- [x] CHK011 Is the preview defined as the rules' `stepped` setting drawn by the compiler at the current tier, with what
  is rebuilt? [Spec clarification 3, §FR-003]
- [x] CHK012 Is the selection's lifetime defined (which events clear it, what a preview does to a crest selection)?
  [Spec §FR-006, Edge Cases] — corrected 2026-12-11: the preview case was missing; the Edge Cases now say a selected
  crest is highlighted only while its index exists in the previewed rim and changes only on an accepted step.
- [x] CHK013 Is the cue animation of each refusal given with its duration and its Reduce Motion form? [Spec §Replay,
  invalid actions, UI and limits]

## Accessibility

- [x] CHK014 Is keyboard and VoiceOver parity with touch stated as the same actions and the same move costs? [Spec
  US4, §FR-007, §FR-008, §FR-010]
- [x] CHK015 Is colour excluded as the only carrier of state? [Spec §Assumptions; research D10]
- [x] CHK016 Are 44-point targets and Dynamic Type stated for the HUD buttons, and element frames derived from coded
  vertices? [Spec §UI, §FR-008]
- [x] CHK017 Is everything reachable without touch, including picks that touch cannot make (a gate behind a bead)?
  [Spec US4, §FR-007]

## GLSL 3 portability

- [x] CHK018 Is the highlight restricted to the shared uniform in GLSL ES 3.00 with no extension, in variants only, so
  the base programs are unchanged? [Spec §Non-functional guardrails; research D6]
- [x] CHK019 Is the CPU/GPU parity bound stated (2/255) for highlighted parts on both runtimes? [Spec SC-007]

## Determinism

- [x] CHK020 Is every clock, random and device-state source excluded from the interaction, with time only from event
  timestamps and ticks? [Spec §Non-functional guardrails, clarification 5]
- [x] CHK021 Is the tie rule of every nearest choice (tube spoke) stated? [Spec Edge Cases; plan §Numeric stability]
- [x] CHK022 Is the replay digest defined as the Core's existing digest, pinned on the host and both runtimes? [Spec
  §FR-011, SC-006; research D9]

## Memory and performance

- [x] CHK023 Are the pickable count bound (63; 33 measured) and the per-event work bounded? [Spec §Performance; plan
  §Technical Context]
- [x] CHK024 Is the memory budget quantified, and are rebuilds coalesced to one per frame? [Spec §Memory; plan]
- [x] CHK025 Is latency explicitly left to devices after ImplementationLock-100, with no simulator timing claimed?
  [Spec §Performance]

## Licensing, originality, paid content, privacy and no-ads

- [x] CHK026 Are third-party gesture libraries, assets and textures excluded? [Spec §Originality and licensing]
- [x] CHK027 Is entitlement left untouched, with the premium tier from the shared purchase controller? [Spec
  §Canonical overrides]
- [x] CHK028 Are recording, logging, analytics, ad SDKs and tracking identifiers excluded? [Spec §Non-functional
  guardrails]

## Shared reuse

- [x] CHK029 Is every shared piece reused named, and is a change to one gated by a failing test and an ADR? [Spec
  §Canonical overrides "No new input stack"]
- [x] CHK030 Is each new shared piece justified by the copies it prevents (or as a first use), with its adopter and its
  unchanged pins named, and are the bodies not lifted recorded with a reason? [Spec §FR-012, SC-006; research D8]
- [x] CHK031 Are the conditions for rejecting the feature as a duplicate stated? [Spec §Rejection as a duplicate]

## Edge cases and impossible states

- [x] CHK032 Are these addressed? [Spec §Edge Cases]
  - a second finger during a sweep;
  - a system cancel;
  - a sweep back to the start;
  - the twist wrap and the petal and amplitude wraps;
  - which dial of a lens, which crest, which gate, which shard; a part whose codes failed;
  - the disk and the frame;
  - a failed commit;
  - crests appearing or vanishing in a preview;
  - a new level;
  - a resize mid-gesture;
  - lit-drawing fallback;
  - a stale tick.
- [x] CHK033 Are the impossible states listed, so that tests can assert them? [Spec §Impossible states]

## Testing and evidence

- [x] CHK034 Is each success criterion measurable with named levels and counts? [Spec SC-001 … 008] — corrected
  2026-12-11: SC-002 named no levels (now pw-001, pw-041, pw-081, 64 points each) and SC-004 mixed the four transcript
  levels with "the five fixture levels" (now separated).
- [x] CHK035 Is the highlight success criterion achievable for near-grey and white-fitted classes? [Spec SC-007] —
  corrected 2026-12-11 from the R03-G08-06 lessons I8 and I9: a role below saturation 0.10 is bounded by its added
  light's saturation (≤ 0.25), and a white-fitted class by a mean saturation rise ≥ 0.05 instead of luminance.
- [x] CHK036 Is each success criterion tied to a run command? [quickstart.md §Host, §Simulators, §Gate checks]
- [x] CHK037 Are all the evidence types named (command exit, independent replay proof, render stills, source hash,
  simulator run log, later signed device samples)? [Spec §Exit gates]
- [x] CHK038 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates; this checklist's ownership note]

## Notes

- 38 items; 38 pass after three spec corrections (CHK012, CHK034, CHK035), made in spec.md before this checklist was
  committed.
- `/speckit-implement` reads these markers; it does not change them.
