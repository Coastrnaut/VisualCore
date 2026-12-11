# Requirements Quality Checklist: R03-G08-09 — Phase Prism unit, integration, simulator and shader regression

**Purpose**: unit tests for the requirements of R03-G08-09, modelled on R03-G07-09's regression.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, pseudorandom determinism, memory and performance,
licensing and originality, paid content, privacy and no-ads, shared reuse (the copy check's lifts Q1 and Q2),
consistency of counts and names, and testing and evidence.

**Created**: 2026-12-11
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-11 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction ("fixed in spec.md").

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (exact command exit), the independent witness replay and re-solve, the golden stills (final render
screenshots), the shader source pins (source hashes), the simulator result bundles and, after
ImplementationLock-100, the device samples.

## Completeness

- [x] CHK001 Are the contract's four elements (compile on all simulators, real game states, goldens, evidence) each
  covered by a story and a requirement? [US1–US5; FR-001, 004, 007, 010, 011]
- [x] CHK002 Is every alteration kind listed and assigned to the suite that detects it, with its named part?
  [FR-003: 9 kinds, five catalog kinds on the host (Core), save byte and kept solution (Scene), golden frame and
  shader source (Experience); research D2 table]
- [x] CHK003 Is the golden set enumerated (levels, tiers, beat, size, hero, keys, glow, clues, highlight and
  celebration left out) with a count? [FR-004; clarification 1; SC-003: 5 levels × 4 tiers + `hero` = 21 frames]
- [x] CHK004 Are the 12 session checkpoints named in order in the spec, with what each records? [FR-007; fixed in
  spec.md: FR-007 now names `fresh` … `watch-end` in the order of data-model.md, which before lived only in
  data-model.md and research D6]
- [x] CHK005 Is the witness replay defined as a player would play it, with ticks and step count? [FR-001: the stored
  moves at ticks 1, 2, 3, …, then a commit, exactly the recorded move count; research D3]
- [x] CHK006 Are the re-solve parts named, with what each compares? [FR-002; data-model.md: `fewest` (move count
  and changed-variable count), `moves` (the move list), `unique` (solutionCount 1), `target`]
- [x] CHK007 Are a missing, extra or malformed manifest entry, a duplicate key, a wrong schema and a missing runtime
  specified, each with what the failure names? [Edge Cases; data-model.md: file and key; NOT RUN, exit non-zero]
- [x] CHK008 Are the fixture paths, the new resource folder and the new Core dependency named? [Spec §Proposed
  files; plan Technical Context: `resources: [.copy("Fixtures")]`, `PhasePrismCore` gains VisualCoreExperience]
- [x] CHK009 Does the list of proposed files name every file the lifts add or change (shared sources, shared tests,
  the API baseline, the three adopters' suites and manifests)? [Fixed in spec.md: §Proposed files named only a
  memory-cycle candidate; it now names `ParityTierPairs.swift`, `GoldenFrameSuite.swift`, their host tests,
  `docs/api`, the adopters' LookParity and GoldenFrame suites and their package manifests]
- [x] CHK010 Are the counterexamples concrete, each with its level, part or frame key? [Spec §Counterexamples: the
  rings program and `hero`; pp-037 budget 7 below 4 → `budget`; an earlier game's frame key]

## UX clarity and accessibility

- [x] CHK011 Is it stated that the feature changes no interface? [Spec §Replay, invalid actions, UI and limits]
- [x] CHK012 Is the pinned accessibility value defined the same way in spec, research and data model? [Fixed in
  spec.md: FR-007 said "status accessibility value" while research D6 and data-model.md pin the status text followed
  by the input view's element values (chamber 0, source 0, ring 0); FR-007 now states the full value]
- [x] CHK013 Is the VoiceOver input of the session specified with its expected effect and why no limit refuses it?
  [Clarification 3 (5): increment of chamber 0's adjustable element back to phase 1; the ring of 4 wraps]
- [x] CHK014 Is each refusal of checkpoint 3 specified with its code, its digest and save effect and whether it is
  announced? [Fixed in spec.md: §Invalid action and clarification 3 said a refusal text is announced for both; the
  shared `PuzzleSessionScript.staleAndLocked` refuses the stale tick silently and announces only the locked
  refusal's text; both texts now say so]
- [x] CHK015 Are system accessibility audits deferred to the device campaign? [Guardrails: `VC_RUN_AUDITS=1` only
  there]

## GLSL 3 portability

- [x] CHK016 Is it stated that no shader changes and that every expanded shader source is pinned, the shared
  includes expanded? [Guardrails; clarification 2; Limits: 20 pins = 2 vertex stages + 18 fragment programs;
  data-model.md pin table]
- [x] CHK017 Are the GPU/CPU tolerance and the parity grid given as numbers, per class and tier? [FR-005: 64 × 64
  cells, 8 surface classes × 4 tiers = 32 grids, every cell, 2/255 per 8-bit channel; research D1, D9]
- [x] CHK018 Is the runtime difference bound given as a number? [FR-005; SC-003: 2/255 per channel between iOS 27.2
  and 26.5]
- [x] CHK019 Are the shared includes an edit could alter named, so the pin failure is attributable? [Counterexample
  1: eight `vc/` includes; research §0 adds the highlight and clue includes of the variants]
- [x] CHK020 Is the shading language version fixed? [plan Technical Context: GLSL ES 3.00, unchanged, pinned only]

## Pseudorandom determinism

- [x] CHK021 Are seeds, clock, random source, network and device state excluded from every check? [FR-012;
  Guardrails]
- [x] CHK022 Is the solver's work budget quantified and its overrun a named failure? [FR-002: 4,000,000 units of
  work; undecided fails by level as `fewest` (data-model.md)]
- [x] CHK023 Is a tier change required to leave the core digest unchanged? [FR-008; US3 scenario 2; research D7]
- [x] CHK024 Is regeneration of a baseline or transcript gated by an explicit switch, and is a write run required to
  fail? [FR-006; Impossible states; plan §Deterministic fixture format]
- [x] CHK025 Are the beat, clues, highlight and celebration fixed for every golden and session frame, so the shimmer,
  the solved pulse or an interaction state cannot move a frame? [Clarification 1; Edge Cases; plan pre-mortem]
- [x] CHK026 Is the wrapping dial addressed, so a long-way-round move list fails by level? [Edge Cases: the
  wrapping phase dial → `moves` or `fewest`]
- [x] CHK027 Is the outcome of every session checkpoint pinned, even where research leaves the exact state to the
  first run? [FR-007; research D6: `undo`'s state is confirmed by the first run and recorded in tasks; the
  transcript then pins it]

## Memory and performance

- [x] CHK028 Is the memory bound measurable, relative to cycle 1, and applied only in an isolated process?
  [FR-009; clarification 5; SC-005; Input schema `PHASE_PRISM_MEMORY_ISOLATED`, `TEST_RUNNER_` on the simulator]
- [x] CHK029 Is "no live GPU object" defined by a readable count for both drawings? [FR-009: the lit and geometry
  drawings' `gpuParts` are 0 after each warning and close]
- [x] CHK030 Are timing limits measured locally, never asserted on CI, with each simulator run under 540 s?
  [Guardrails; Edge Cases; plan Performance Goals]
- [x] CHK031 Are device frame-time and memory items separated after ImplementationLock-100? [SC-008 {device}]

## Licensing and originality

- [x] CHK032 Are goldens required to be frames of the code renderer, never mockups or stored art? [FR-004;
  Guardrails; plan Constitution Check X, XIII]
- [x] CHK033 Is re-implementing the solver, compiler, renderer, twin or stills comparison, or copying an earlier
  game's pieces, ruled out? [Spec §Rejection as a duplicate]
- [x] CHK034 Is a repeat of an existing test without a new regression property ruled out? [Spec §Rejection as a
  duplicate: the R03-G08-04 … 08 suites]

## Paid content, privacy and no ads

- [x] CHK035 Is entitlement left with the shared purchase controller and nothing added by the game? [Overrides:
  Money; plan XII]
- [x] CHK036 Does the R03-G08-08 privacy audit keep running in the host part? [plan Constitution Check VIII]
- [x] CHK037 Are advertising, analytics identifiers, subscriptions, consumables and accounts excluded? [Overrides:
  Money]

## Shared reuse (copy check, research D11)

- [x] CHK038 Is the copy check's result recorded with what was compared, how and why? [research D11: seven games,
  eight file kinds and the scripts, names erased, both measures and the 21-pair ranges]
- [x] CHK039 Does the spec name the lifts Q1 and Q2 (their members), their module VisualCoreTestSupport and their
  three adopters, instead of describing lifts as candidates? [Fixed in spec.md: FR-012 and the Shared-pieces
  override said only that a further piece "is lifted"; both now name Q1 `extension ParityGrid`
  (`ParityTierPairs.swift`) and Q2 `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` and
  `programs(count:name:)`, adopted by Color Alchemy Spires, Gradient Locksmith and Bessel Fountain]
- [x] CHK040 Is the memory-cycle candidate the copy check rejected removed from the requirements? [Fixed in spec.md:
  §Proposed files named a shared per-drawing memory body; it is dropped and FR-012 states it was rejected
  (game data only, research D11)]
- [x] CHK041 Is "unchanged" for the adopters defined, given that their test bodies change? [Fixed in spec.md: FR-012
  and the override said "every test unchanged"; they now require every test name, case name, `#expect` text,
  `PROBE` line, shader pin, fixture and still unchanged byte for byte]
- [x] CHK042 Is it stated which earlier games do not adopt, and why? [Fixed in spec.md: the override said "adopted by
  those seven games"; FR-012 now names Archipelago, Prism Symphony, Ripple Clockwork and Helix as not adopting;
  research D11 gives the reason]
- [x] CHK043 Are Phase Prism's new grids and pins required to be written on Q1 and Q2? [Fixed in spec.md: FR-012]
- [x] CHK044 Is the effect of the adopters' edited test files on their package manifests specified? [Fixed in
  spec.md: the three manifests hash `<Game>LookParityTests.swift` and `<Game>GoldenFrameTests.swift`; FR-012 and
  SC-007 now require re-recording only those hashes, curriculum digest and shader pins unchanged]

## Consistency of counts and names

- [x] CHK045 Do spec, plan, research and data model agree on 100 levels, 21 frames, 32 parity grids (14 existing +
  18 new), 20 shader pins, 12 checkpoints and 12 cycles? [Spec Limits; plan Scale/Scope; research D4, D5, D9;
  data-model.md]
- [x] CHK046 Do the alteration kinds agree between FR-003, SC-002 and research D2? [9 kinds; the D2 table joins
  save byte and kept solution in one row]
- [x] CHK047 Do the command's parts agree between spec, plan, research and contract? [Input schema `--only`;
  FR-011; research D10; contracts/regression.md: host, sim27, sim26, memory, stills; package part at R03-G08-10]
- [x] CHK048 Does every exit gate map to a named run-check in the plan, the adopters' simulator runs included?
  [Fixed in spec.md: the exit gates named the earlier games' host suites only "if a piece is lifted" and the API
  checks only "if VisualCore changes"; they now name the Q1/Q2 host tests, the adopters' simulator runs and the
  package manifest checks, matching plan `vc-host`, `api`, `documented-api`, `adopters-sim27`, `adopters-sim26`,
  `<game>-package`]
- [x] CHK049 Does SC-007 cover the adopters' simulator-only suites, which no host regression runs? [Fixed in
  spec.md: SC-007 and US5 scenario 3 claimed golden digests and shader pins from host regressions; they now require
  the three adopters' LookParity and GoldenFrame suites on iOS 27.2 and 26.5 with pins and probe lines unchanged]

## Testing and evidence

- [x] CHK050 Is a part that did not run required to be reported as not run, never as passed? [Edge Cases; contract:
  NOT RUN, exit 0 only when every part ran and passed]
- [x] CHK051 Are the evidence types named: command exit (run-check), independent witness replay and re-solve,
  golden stills, shader source pins, simulator result bundles, later device samples? [Exit gates; plan Compile and
  test plan `--result-name`; quickstart.md; SC-008]
- [x] CHK052 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates: a run-check attestation with
  exit 0, never a checkbox]
- [x] CHK053 Is each success criterion measurable without human interpretation? [SC-001 … SC-007: counts, digests,
  2/255, 16 MB, exit codes; SC-008 device-only]

## Notes

- 53 items; 41 passed as the spec was written; 12 passed after the spec.md corrections (CHK004, 009, 012, 014,
  039–044, 048, 049).
- Outside spec.md (no checklist item depends on them): contracts/regression.md promises a contract section for any
  D11 lift and has none for Q1 and Q2; quickstart.md step 3 still says D11 "decides whether any shared file
  changed"; plan `<game>-package` should use the full ids (`r03-g07.bessel-fountain` …) and `--write` for the three
  adopters.
- `/speckit-implement` reads this checklist's state and does not change its markers.
