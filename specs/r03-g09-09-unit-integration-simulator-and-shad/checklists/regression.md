# Requirements Quality Checklist: R03-G09-09 — Polar Waveglass unit, integration, simulator and shader regression

**Purpose**: unit tests for the requirements of R03-G09-09, modelled on R03-G08-09's regression.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, pseudorandom determinism, memory and performance,
licensing and originality, paid content, privacy and no-ads, shared reuse (the copy check's lifts R1 and R2),
consistency of counts and names, and testing and evidence.

**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-22 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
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
- [x] CHK004 Are the 12 session checkpoints named in order in the spec, with what each records? [FR-007; clarification
  3: `fresh` … `watch-end`, name, core digest, frame digest, accessibility value]
- [x] CHK005 Is the witness replay defined as a player would play it, with ticks and step count? [FR-001: the stored
  moves at ticks 1, 2, 3, …, then a commit, exactly the recorded move count; research D3]
- [x] CHK006 Are the re-solve parts named, with what each compares? [FR-002; clarification 2; data-model.md:
  `fewest` (move count and changed-variable count), `moves` (the move list), `unique` (solutionCount 1), `target`]
- [x] CHK007 Are a missing, extra or malformed manifest entry, a duplicate key, a wrong schema and a missing runtime
  specified, each with what the failure names? [Edge Cases; data-model.md: file and key; NOT RUN, exit non-zero]
- [x] CHK008 Are the fixture paths, the new resource folder and the Core dependency stated truly? [Fixed in spec.md:
  §Proposed files said `PolarWaveglassCore` "gains the VisualCoreExperience dependency if it does not have it"; it
  has linked it since R03-G09-08, and the text now says so; plan Technical Context]
- [x] CHK009 Does the list of proposed files name every file the lifts add or change (shared sources, shared tests,
  the API baseline, the adopters' suites and manifests)? [Fixed in spec.md: §Proposed files said "only what the plan's
  copy check finds"; it now names `PuzzleSessionTestHost.swift` (R1), `GoldenFrameSuite.swift` or
  `GoldenDrawingChecks.swift` (R2), their tests, `docs/api/visualcore-public-api.txt`, the adopters'
  `<Game>SessionTests.swift` and `<Game>GoldenFrameTests.swift` and their package manifests]
- [x] CHK010 Are the counterexamples concrete, each with its level, part or frame key? [Spec §Counterexamples: the
  rim program and `hero`; pw-037 budget 7 below 4 → `budget`; an earlier game's frame key]

## UX clarity and accessibility

- [x] CHK011 Is it stated that the feature changes no interface? [Spec §Replay, invalid actions, UI and limits]
- [x] CHK012 Is the pinned accessibility value defined the same way in spec, research and data model? [Fixed in
  spec.md: FR-007 and clarification 3 pinned only the twist dial (100) and gate (200) values, while plan D6, research
  D6 and data-model.md use the shared `SceneAccessibilitySummary`, which lists every object element of the input view;
  FR-007 and clarification 3 now state the shared summary over every object element (100 and 200 among them), and
  data-model.md no longer lists unverified element ids]
- [x] CHK013 Is the VoiceOver input of the session specified with its expected effect and why no limit refuses it?
  [Clarification 3 (5): decrement of element 100 back to twist 2; the twist wraps on its ring of 24]
- [x] CHK014 Is each refusal of checkpoint 3 specified with its code, its digest and save effect and whether it is
  announced? [Clarification 3; §Replay, invalid actions: `r03-g09.staleTick` silent, `r03-g09.locked` shown and
  announced, digest and save unchanged both times]
- [x] CHK015 Are system accessibility audits deferred to the device campaign? [Guardrails: `VC_RUN_AUDITS=1` only
  there]

## GLSL 3 portability

- [x] CHK016 Is it stated that no shader changes and that every expanded shader source is pinned, the shared
  includes expanded? [Guardrails; clarification 2; Limits: 19 pins = 2 vertex stages + 17 fragment programs;
  data-model.md pin table]
- [x] CHK017 Are the GPU/CPU tolerance and the parity grid given as numbers, per class and tier? [FR-005: 64 × 64
  cells, 11 surface classes × 4 tiers = 44 grids, every cell, 2/255 per 8-bit channel; research D1, D9]
- [x] CHK018 Is the runtime difference bound given as a number? [FR-005; SC-003: 2/255 per channel between iOS 27.2
  and 26.5]
- [x] CHK019 Are the shared includes an edit could alter named, so the pin failure is attributable? [Specify facts:
  the ten `vc/` includes; counterexample 1]
- [x] CHK020 Is the shading language version fixed? [plan Technical Context: GLSL ES 3.00, unchanged, pinned only]

## Pseudorandom determinism

- [x] CHK021 Are seeds, clock, random source, network and device state excluded from every check? [FR-012;
  Guardrails]
- [x] CHK022 Is the solver's work budget quantified and its overrun a named failure? [FR-002: 4,000,000 units of
  work; undecided fails by level as `fewest` (data-model.md)]
- [x] CHK023 Is a tier change required to leave the core digest unchanged? [FR-008; US3 scenario 2; research D7]
- [x] CHK024 Is regeneration of a baseline or transcript gated by an explicit switch, and is a write run required to
  fail? [FR-006; Impossible states; plan §Deterministic fixture format]
- [x] CHK025 Are the beat, clues, highlight and celebration fixed for every golden and session frame, so the rim
  shimmer, the solved pulse or an interaction state cannot move a frame? [Clarification 1; FR-004; plan pre-mortem]
- [x] CHK026 Is the wrapping twist dial addressed, so a long-way-round move list fails by level? [Clarification 2:
  `moves` compares the solver's move list with the stored one; the ring of 24 in clarification 3]
- [x] CHK027 Is the outcome of every session checkpoint pinned? [FR-007: one transcript both runtimes must equal;
  clarification 3 gives each checkpoint's expected state]

## Memory and performance

- [x] CHK028 Is the memory bound measurable, relative to cycle 1, and applied only in an isolated process?
  [FR-009; clarification 5; SC-005; `POLAR_WAVEGLASS_MEMORY_ISOLATED`, `TEST_RUNNER_` on the simulator]
- [x] CHK029 Is "no live GPU object" defined by a readable count for both drawings? [FR-009: the lit and geometry
  drawings' GPU part counts are 0 after each warning and close]
- [x] CHK030 Are timing limits measured locally, never asserted on CI, with each simulator run under 540 s?
  [Guardrails; plan Performance Goals]
- [x] CHK031 Are device frame-time and memory items separated after ImplementationLock-100? [SC-008 {device}]

## Licensing and originality

- [x] CHK032 Are goldens required to be frames of the code renderer, never mockups or stored art? [FR-004;
  Guardrails; plan Constitution Check X, XIII]
- [x] CHK033 Is re-implementing the solver, compiler, renderer, twin or stills comparison, or copying an earlier
  game's pieces, ruled out? [Spec §Rejection as a duplicate]
- [x] CHK034 Is a repeat of an existing test without a new regression property ruled out? [Spec §Rejection as a
  duplicate: the R03-G09-04 … 08 suites]

## Paid content, privacy and no ads

- [x] CHK035 Is entitlement left with the shared purchase controller and nothing added by the game? [Overrides:
  Money; plan XII]
- [x] CHK036 Does the R03-G09-08 privacy audit keep running in the host part? [plan Constitution Check VIII]
- [x] CHK037 Are advertising, analytics identifiers, subscriptions, consumables and accounts excluded? [Overrides:
  Money]

## Shared reuse (copy check, research D11)

- [x] CHK038 Is the copy check's result recorded with what was compared, how and why? [research D11: eight games,
  seven file kinds, names replaced by placeholders, bodies of five or more lines, each shared body with a decision]
- [x] CHK039 Does the spec name the lifts R1 and R2, their module and their adopters, instead of describing lifts as
  findings to come? [Fixed in spec.md: FR-012 said "every body the plan's copy check finds"; it now names R1 (moves of
  a session host's recorded outputs, six adopters) and R2 (golden drawing-state problems, three adopters, two more
  only with byte-identical texts) in VisualCoreTestSupport]
- [x] CHK040 Are the copy check's rejected bodies kept out of the requirements? [Fixed in spec.md: FR-012 now states
  that the rejected bodies stay game code]
- [x] CHK041 Is "unchanged" for the adopters defined, given that their test bodies change? [FR-012: every test name,
  case name, `#expect` text, `PROBE` line, shader pin, fixture and still unchanged byte for byte]
- [x] CHK042 Is it stated which earlier games do not adopt, and why? [Fixed in spec.md: FR-012 now names Ripple
  Clockwork and Harmonic Helix as having neither body]
- [x] CHK043 Are Polar Waveglass's new grids, pins, session and golden checks required to be written on the shared
  pieces and lifts? [Fixed in spec.md: FR-012 now adds "its session on R1 and its golden drawing checks on R2"]
- [x] CHK044 Is the effect of the adopters' edited test files on their package manifests specified? [FR-012; SC-007;
  §Proposed files (fixed): manifests re-recorded for the edited files' hashes only]

## Consistency of counts and names

- [x] CHK045 Do spec, plan, research and data model agree on 100 levels, 21 frames, 44 parity grids (11 existing +
  33 new), 19 shader pins, 12 checkpoints and 12 cycles? [Spec Limits; plan Scale/Scope; research D4, D5, D9;
  data-model.md]
- [x] CHK046 Do the alteration kinds agree between FR-003, SC-002 and research D2? [9 kinds; the D2 table has one
  row per kind]
- [x] CHK047 Do the command's parts agree between spec, plan, research and contract? [US5 scenario 1; research D10;
  contracts/regression.md: host, sim27, sim26, memory, stills; package part at R03-G09-10]
- [x] CHK048 Does every exit gate map to a named run-check in the plan, the adopters' simulator runs included?
  [Fixed in spec.md: the exit gate said "every adopter's affected suites"; it now names their Session and GoldenFrame
  suites before and after the adoption, matching plan `adopters-before-sim27/26`, `adopters-sim27/26`, and the
  adopters' manifest checks `<game>-package`]
- [x] CHK049 Does SC-007 cover the adopters' simulator-only suites, which no host regression runs? [SC-007: any
  adopter passes its affected suites on iOS 27.2 and 26.5 with pins, digests and `PROBE` lines unchanged; US5
  scenario 3]

## Testing and evidence

- [x] CHK050 Is a part that did not run required to be reported as not run, never as passed? [Impossible states;
  contract: NOT RUN, exit 0 only when every part ran and passed]
- [x] CHK051 Are the evidence types named: command exit (run-check), independent witness replay and re-solve,
  golden stills, shader source pins, simulator result bundles, later device samples? [Exit gates; plan Compile and
  test plan `--result-name`; quickstart.md; SC-008]
- [x] CHK052 Is a false green from a Markdown checkbox ruled out? [Spec §Exit gates: a run-check attestation with
  exit 0, never a checkbox]
- [x] CHK053 Is each success criterion measurable without human interpretation? [SC-001 … SC-007: counts, digests,
  2/255, 16 MB, exit codes; SC-008 device-only]

## Notes

- 53 items; 44 passed as the spec was written; 9 passed after the spec.md corrections (CHK008, 009, 012, 039, 040,
  042, 043, 044, 048); data-model.md was aligned for CHK012.
- `/speckit-implement` reads this checklist's state and does not change its markers.
