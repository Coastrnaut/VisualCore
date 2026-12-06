# Requirements Quality Checklist: R03-G07-06 — Bessel Fountain touch and spatial interaction

**Purpose**: unit tests for the requirements of R03-G07-06, modelled on R03-G06-06's interaction.md. Covers:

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

**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-06 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the mapping from every gesture to its outcome stated? [Spec §FR-001 … 006, Edge Cases; research D1]
  - tap on a mode dial, a level dial, a locked dial, a crown, a slab, the water, the pump, the rim and empty space;
  - double tap;
  - drag from a steppable dial (half a step, a long sweep, back to 0, onto the other dial), a locked dial, a crown, a
    slab, the water, the pump, the rim and empty space;
  - pinch; cancel.
- [x] CHK002 Is the full keyboard map given, with keys, commands and the no-selection start? [Spec §FR-007;
  research D7]
- [x] CHK003 Is every accessibility element specified with its label, value, adjust and custom actions, for the mode
  and level dials of full, amplitude and fixed slots and for crowns, slabs and the pump? [Spec §FR-008; data-model.md
  §Accessibility elements]
- [x] CHK004 Is the response to each of the 11 `FountainRejectReason`s and the 2 blocked drags named, with its cue
  and announcement? [Spec §FR-009, SC-005, Clarifications (refusal table, ended-level text)]
- [x] CHK005 Are the preview's contents defined (the stepped emitter, the reshaped fountain, crown and lid states,
  the pump) and its behaviour for a refused pending step? [Spec §FR-003, US2 AC3–4, Clarifications (pending refusal,
  preview truth, preview tier); research D5]
- [x] CHK006 Is the highlight defined for each selectable thing (a mode dial's beads, a level dial's beads or the
  whole emitter at level 0, a single crown, a single slab)? [Spec §FR-006, Clarifications (highlight); research D6]
- [x] CHK007 Are all new files and edits listed? [Spec §Proposed files; plan §Project Structure]
  Gap fixed: the spec named only a proposed height split, final cut at plan; its Reuse paragraph and Proposed files
  now name L1–L9 and the adopting games.
- [x] CHK008 Is what is announced after an accepted step, undo, redo, restart and commit stated, for every commit
  status? [Spec Clarifications (post-action texts, ended-level text)]

## UX clarity

- [x] CHK009 Is the stepped dial defined by the touch-down pick, not the release position? [Spec §US1 AC5,
  counterexample 2]
- [x] CHK010 Is the direction of +1 defined against the picture for both dials and the twist sense fixed? [Spec
  Clarifications (which sweep is +1); research D3]
- [x] CHK011 Is the travel that arms a step quantified (half a step, 12 points at the default 24)? [plan §Numeric
  stability; Spec §Input schema]
- [x] CHK012 Are the dial, crown, slab and ring of a hit defined exactly (split height b + 0.12 with ≥; nearest ring
  radius; span; ties to the lower index)? [Spec §Edge Cases, Clarifications (which dial); plan §Numeric stability]
- [x] CHK013 Are the reading texts given word for word, numbered as stated and colour-free, with the height format
  fixed? [Spec §FR-004, FR-008, Assumptions; research D10]
- [x] CHK014 Are the camera rate, its limits and the reset quantified? [Spec §FR-005, SC-003]
- [x] CHK015 Are the cue durations and their Reduce Motion behaviour stated? [Spec §Replay, invalid actions, UI and
  limits]
  Gap fixed: the lock mark's duration and the flashes' durations were unstated; now 0.5 s each, with the Reduce
  Motion forms named.

## Accessibility

- [x] CHK016 Does every touch action have a keyboard and a VoiceOver path with the same action and move cost? [Spec
  §US4, FR-007, FR-008, FR-010, SC-004]
- [x] CHK017 Are element frames, minimum target size and hidden parts specified? [Spec §FR-008; research D2, D7]
- [x] CHK018 Is "Reset view" reachable without touch? [Spec §FR-007 (0), FR-008 (shared element)]

## GLSL 3 portability

- [x] CHK019 Is the highlight bounded to uniforms in GLSL ES 3.00 variant programs, with no extension, and is the
  no-highlight picture required to be bit-identical? [Spec §Non-functional guardrails, FR-006, SC-007; research D6]
- [x] CHK020 Is CPU–GPU parity quantified (2/255) on both runtimes, including the code-range coverage? [Spec §SC-007,
  SC-008; contracts/interaction.md L8]

## Determinism

- [x] CHK021 Are clock, random source and device state excluded from the interaction, with time only from events?
  [Spec §Non-functional guardrails; Clarifications (timings)]
- [x] CHK022 Is replay defined from action lists, with pointer transcripts only as fixtures and a pinned digest?
  [Spec §Replay, FR-011, SC-006; research D9]

## Memory and performance

- [x] CHK023 Are the picking cap (9 pickables, one pick per touch-down) and the rebuild cap (the fountain, one emitter
  and the pump per frame) stated? [Spec §Non-functional guardrails; Clarifications (timings)]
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
- [x] CHK030 Is each new shared piece justified by the copies it prevents (or as a generic first use), with its
  adopters and their unchanged pins named, and are the bodies not lifted recorded with a reason? [Spec §FR-012,
  SC-006; research D8]
- [x] CHK031 Are the conditions for rejecting the feature as a duplicate stated? [Spec §Rejection as a duplicate]

## Edge cases and impossible states

- [x] CHK032 Are these addressed? [Spec §Edge Cases]
  - a second finger during a sweep;
  - a system cancel;
  - a sweep back to the start;
  - which crown, which slab, which ring;
  - a level of 0 and a sign change;
  - the rim and the pump;
  - a blocked play;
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
