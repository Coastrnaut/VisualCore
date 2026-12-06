# Requirements Quality Checklist: R03-G06-09 — Gradient Locksmith unit, integration, simulator and shader regression

**Purpose**: unit tests for the requirements of R03-G06-09, modelled on R03-G05-09's regression.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, shared reuse, and testing and evidence.

**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-06 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are the contract's four elements (compile on all simulators, real game states, goldens, evidence) each
  covered by a story and a requirement? [US1–US5; FR-001, 004, 007, 010, 011]
- [x] CHK002 Is every alteration kind listed and assigned to the suite that detects it, with its named part?
  [FR-003; clarification 2; research D2: 9 kinds]
- [x] CHK003 Is the golden set enumerated (levels, tiers, beat, size, hero, keys, glow, clues, highlight and
  celebration left out) with a count? [FR-004; clarification 1; SC-003: 21 frames]
- [x] CHK004 Are the 12 session checkpoints named in order with what each records? [FR-007; clarification 3;
  data-model.md]
- [x] CHK005 Are the fixture paths and the package resource change named? [Spec §Proposed files; plan Technical
  Context]
- [x] CHK006 Are a missing, extra or malformed manifest entry, a duplicate key and a missing runtime specified?
  [Edge Cases; data-model.md]
- [x] CHK007 Is the witness replay defined as a player would play it, with its turn count? [FR-001; research D3:
  the stored turns at ticks 0, 1, 2, …, then a commit, exactly `turnCount` turns]
- [x] CHK008 Are the re-solve parts named, with what each compares? [FR-002; data-model.md: `fewest` (turn count
  and changed wheels), `moves` (the turn list), `unique` (opening settings), `target`]

## UX clarity and accessibility

- [x] CHK009 Is it stated that the feature changes no interface? [Spec §Replay, invalid actions, UI and limits]
- [x] CHK010 Are the accessibility values the session records named (the status element's value; a wheel element's
  VoiceOver decrement as an input)? [Clarification 3; FR-007; research D6]
- [x] CHK011 Is a refused action required to be announced and to leave the digest unchanged? [Spec §Invalid action]
- [x] CHK012 Are system accessibility audits deferred to the device campaign? [Guardrails: `VC_RUN_AUDITS=1` only
  there]

## GLSL 3 portability

- [x] CHK013 Is it stated that no shader changes and that every expanded shader source is pinned, the shared
  includes expanded? [Guardrails; clarification 2: 14 sources (two vertex stages, twelve fragment programs);
  data-model.md]
- [x] CHK014 Are the GPU/CPU tolerance and the parity grid given as numbers? [FR-005: 64 × 64 cells, 9 classes
  × 4 tiers, every cell, 2/255, the R03-G06-05 bound (research D1)]
- [x] CHK015 Is the runtime difference bound given as a number? [FR-005: 2/255 per channel between iOS 27.2 and 26.5]

## Determinism

- [x] CHK016 Are seeds, clock, random source and device state excluded from every check? [FR-012; Guardrails]
- [x] CHK017 Is the solver's work budget quantified and its overrun a named failure? [FR-002: 1,000,000 visited
  search nodes; undecided fails by level as `fewest`]
- [x] CHK018 Is a tier change required to leave the core digest unchanged? [FR-008; research D7]
- [x] CHK019 Is regeneration of a baseline or transcript gated by an explicit switch? [FR-006; Impossible states]
- [x] CHK020 Are the beat, the clue state, the highlight and the celebration fixed for every golden and session
  frame, so belt travel, ring pulse and an interaction state cannot move a frame? [Clarifications 1, 3; Edge Cases;
  plan pre-mortem]
- [x] CHK021 Is a geared turn's follower motion required to come from the rules, not the witness? [Edge Cases: a
  geared turn]

## Memory and performance

- [x] CHK022 Is the memory bound measurable, relative to cycle 1, and applied only in an isolated process? [FR-009;
  clarification 5; SC-005]
- [x] CHK023 Is "no live GPU object" defined by a readable count? [FR-009: the drawings' `gpuParts` are 0]
- [x] CHK024 Are timing limits measured locally (serially), never asserted on CI, with each simulator run under
  540 s? [Guardrails; Edge Cases; plan Technical Context]
- [x] CHK025 Are device frame-time and memory items separated after ImplementationLock-100? [SC-008 {device}]

## Licensing and originality

- [x] CHK026 Are goldens required to be frames of the code renderer, never stored art? [Guardrails; Constitution IV]
- [x] CHK027 Is re-implementing the solver, renderer, twin or stills comparison, or copying the earlier games'
  pieces, ruled out? [Spec §Rejection as a duplicate]

## Paid content, privacy and no ads

- [x] CHK028 Is entitlement left with the shared purchase controller and nothing added by the game? [Overrides:
  Money]
- [x] CHK029 Does the R03-G06-08 privacy audit keep scanning the new Core and Scene sources? [plan Constitution
  Check III]
- [x] CHK030 Is network use excluded from every check? [Guardrails]

## Shared reuse

- [x] CHK031 Is the lifted piece assigned to a module every caller may depend on (test-only helper outside product
  targets; the footprint read passed in across rule R5)? [plan Summary; research D9: N1]
- [x] CHK032 Are the earlier games required to keep every fixture, pin, digest, probe and script output
  byte-identical? [FR-012; SC-007; research D9]
- [x] CHK033 Is "unchanged" for the shared pieces defined? [FR-012: additions only, no shared signature or output
  changes]
- [x] CHK034 Is what stays per game, and why, recorded? [research D9: session host, memory prepare, render call,
  `solved`, fixture URL line]
- [x] CHK035 Is the scope of the lift's adoption stated (all five games, Prism's `.summarize` kept)? [research D9]

## Testing and evidence

- [x] CHK036 Is a part that did not run required to be reported as not run, never as passed? [Edge Cases]
- [x] CHK037 Are the evidence types named: command exit (run-check), witness replay and re-solve, golden stills,
  shader pins, simulator result, later device samples? [Exit gates; quickstart.md]
- [x] CHK038 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
