# Requirements Quality Checklist: R03-G05-09 — Color Alchemy Spires unit, integration, simulator and shader regression

**Purpose**: unit tests for the requirements of R03-G05-09, modelled on R03-G04-09's regression.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, shared reuse, and testing and evidence.

**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-05 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are the contract's four elements (compile on all simulators, real game states, goldens, evidence) each
  covered by a story and a requirement? [US1–US5; FR-001, 004, 007, 010, 011]
- [x] CHK002 Is every alteration kind listed and assigned to the suite that detects it, with its named part?
  [FR-003; clarification 2; research D2: 9 kinds]
- [x] CHK003 Is the golden set enumerated (levels, tiers, beat, membrane tick, size, hero, keys, glow left out) with
  a count? [FR-004; clarification 1; SC-003: 21 frames]
- [x] CHK004 Are the 12 session checkpoints named in order with what each records? [FR-007; clarification 3;
  data-model.md]
- [x] CHK005 Are the fixture paths and the package resource change named? [Spec §Proposed files; plan Technical
  Context]
- [x] CHK006 Are a missing, extra or malformed manifest entry, a duplicate key and a missing runtime specified?
  [Edge Cases; data-model.md]
- [x] CHK007 Is the witness replay defined as a player would play it, with its move count? [FR-001; research D3:
  the stored lifts and places at ticks 0, 1, 2, …, then a commit, exactly `moveCount` moves]
- [x] CHK008 Are the re-solve parts named, with what each compares? [FR-002; data-model.md: `fewest` (move count and
  changed plinths), `moves`, `unique`, `target`; FR-002 and SC-001 say "a move list equal to the stored moves"]

## UX clarity and accessibility

- [x] CHK009 Is it stated that the feature changes no interface? [Spec §Replay, invalid actions, UI and limits]
- [x] CHK010 Are the accessibility values the session records named (the status element's value; a VoiceOver
  "Lift top disc" action of a plinth element as an input)? [Clarification 3; FR-007; research D6]
- [x] CHK011 Is a refused action required to be announced and to leave the digest unchanged? [Spec §Invalid action]
- [x] CHK012 Are system accessibility audits deferred to the device campaign? [Guardrails: `VC_RUN_AUDITS=1` only
  there]

## GLSL 3 portability

- [x] CHK013 Is it stated that no shader changes and that every expanded shader source is pinned, the five shared
  includes expanded? [Guardrails; clarification 2: 11 sources (two vertex stages, nine fragment programs; research
  P1); data-model.md]
- [x] CHK014 Are the GPU/CPU tolerance and the parity grid given as numbers? [FR-005: 64 × 64 cells, 7 classes
  × 4 tiers, every cell, 2/255, the R03-G05-05 bound in code (research D1)]
- [x] CHK015 Is the runtime difference bound given as a number? [FR-005: 2/255 per channel between iOS 27.2 and 26.5]

## Determinism

- [x] CHK016 Are seeds, clock, random source and device state excluded from every check? [FR-012; Guardrails]
- [x] CHK017 Is the solver's work budget quantified and its overrun a named failure? [FR-002: 1,000,000 visited
  search nodes; undecided fails by level as `fewest`]
- [x] CHK018 Is a tier change required to leave the core digest unchanged? [FR-008; research D7]
- [x] CHK019 Is regeneration of a baseline or transcript gated by an explicit switch? [FR-006; Impossible states]
- [x] CHK020 Are the beat, the clue state and the highlight fixed for every golden and session frame, so the pulse
  and an interaction state cannot move a frame? [Clarifications 1, 3; Edge Cases: pulsing beam; plan pre-mortem]

## Memory and performance

- [x] CHK021 Is the memory bound measurable, relative to cycle 1, and applied only in an isolated process? [FR-009;
  clarification 5; SC-005]
- [x] CHK022 Is "no live GPU object" defined by a readable count? [FR-009: the drawings' `gpuParts` are 0]
- [x] CHK023 Are timing limits measured locally, never asserted on CI, with each simulator run under 540 s?
  [Guardrails; Edge Cases]
- [x] CHK024 Are device frame-time and memory items separated after ImplementationLock-100? [SC-008 {device}]

## Licensing and originality

- [x] CHK025 Are goldens required to be frames of the code renderer, never stored art? [Guardrails; Constitution IV]
- [x] CHK026 Is re-implementing the solver, renderer, twin or stills comparison, or copying the earlier games'
  pieces, ruled out? [Spec §Rejection as a duplicate]

## Paid content, privacy and no ads

- [x] CHK027 Is entitlement left with the shared purchase controller and nothing added by the game? [Overrides:
  Money]
- [x] CHK028 Does the R03-G05-08 privacy audit keep scanning the new Core and Scene sources? [plan Constitution
  Check III]
- [x] CHK029 Is network use excluded from every check? [Guardrails]

## Shared reuse

- [x] CHK030 Is each lifted piece assigned to a module every caller may depend on (shipped modules hold the pure
  checker parts; test-only helpers stay out of product targets; the iOS parity scene in VisualCoreRendering)? [plan
  Summary; research D9: M1–M8]
- [x] CHK031 Are the earlier games required to keep every fixture, pin, digest, probe and script output
  byte-identical? [FR-012; SC-007; research D9]
- [x] CHK032 Is "unchanged" for the shared pieces defined? [FR-012: additions only, no shared signature or output
  changes]
- [x] CHK033 Is what stays per game, and why, recorded? [research D9: entry parts, alteration recipes, CPU twin,
  gesture steps, frame drawing, tutorial cases]
- [x] CHK034 Is the scope of each lift's adoption stated, including which games cannot adopt a piece generic over
  the shared puzzle core? [research D9: Helix adopts M1, M2, M4, M5, M7, M8 only]

## Testing and evidence

- [x] CHK035 Is a part that did not run required to be reported as not run, never as passed? [Edge Cases]
- [x] CHK036 Are the evidence types named: command exit (run-check), witness replay and re-solve, golden stills,
  shader pins, simulator result, later device samples? [Exit gates; quickstart.md]
- [x] CHK037 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
