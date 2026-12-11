# Requirements Quality Checklist: R03-G08-10 — Phase Prism packaging and implementation lock readiness

**Purpose**: unit tests for the requirements of R03-G08-10, modelled on R03-G07-10's packaging.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, reuse, and testing and evidence (the archived checklist prompt's list).

**Created**: 2026-12-11
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-11 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are the contract's five elements (target integration, automation-only build, manifests, artifact hashing,
  no fabricated device success) each covered by a story and a requirement? [US1–US5; FR-001 … 012]
- [x] CHK002 Is every new file named with its owner, the shared lifts C1 … C5 and the earlier games' adopted files
  included? [Spec "New files" (corrected); plan "Project Structure", "Agent split"]
- [x] CHK003 Is every edited file named, `Packages/ExperiencesRound03/Package.swift` and the app model test included?
  [Spec "New files" edits (corrected); Clarifications Q5 (corrected); Assumptions (corrected)]
- [x] CHK004 Does the spec define the candidate's lifecycle (candidate now, integrated at X-R03-G08, never both)?
  [FR-003; data-model "Candidate registration"; Impossible states]
- [x] CHK005 Are all fields of the registration entry specified, with the summary's 300-character limit? [FR-006]
- [x] CHK006 Are the scenario set's members and count stated so that the X gate's content audit is met (9 + 2 + 80 +
  50 = 141)? [FR-005; SC-002; Limits]
- [x] CHK007 Are the six open device tasks named and each mapped to a row? [Assumptions; Clarifications Q4; research
  R6; FR-009; data-model "Device row"]

## Clarity

- [x] CHK008 Is "XcodeGen target integration" given one reading (link products, register a candidate; no target)?
  [Canonical overrides; FR-001]
- [x] CHK009 Is "automation-only signed build" given one reading, with signing left to the owner? [Canonical overrides]
- [x] CHK010 Are the package manifest's inputs and its three difference kinds defined exactly, the 20 shader names of
  the `pins` table included? [FR-007, 008; data-model; research R5; contracts/api.md "Scripts"]
- [x] CHK011 Is GLSL 3 portability addressed (no new shader; the 18 program classes of the 20 pinned expanded sources
  hashed, a pin mismatch failing the package check)? [Guardrails; Clarifications Q4]
- [x] CHK012 Is determinism stated measurably (no random source or clock; every scenario replayed twice to the same
  digests; timing in engine steps)? [Guardrails; SC-002; Replay strategy; Clarifications Q2]
- [x] CHK013 Are the labels of earlier lifts unambiguous (R03-G08-09's Q1, Q2 told apart from R03-G06-10's Q1 … Q8)?
  [Prior completions (corrected)]

## Consistency

- [x] CHK014 Is the candidate path the same as R03-G01-10's … R03-G07-10's, so the X gate's runner needs no change?
  [Canonical overrides; research R1]
- [x] CHK015 Do the device scenarios and the manifest scenarios (141) stay distinct and consistent? [SC-005; FR-005]
- [x] CHK016 Is the input schema the same as the core's declared controls (13 controls; `prism.phase` chamber
  0 … 23, `prism.harmonic` packet 0 … 2, direction −1 … 1)? [Input schema; Clarifications facts; data-model]
- [x] CHK017 Are the refusal reasons named in the spec the core's own (`unknownControl`, `fixedChamber`,
  `harmonicLocked`, `badDirection`, `budgetExhausted`, `levelEnded`, `staleTick`, `nothingToUndo`, `nothingToRedo`,
  the session's `r03-g08.` codes)? [Input schema; Clarifications facts]
- [x] CHK018 Does the app model test's synthetic candidate stay unregistered once Phase Prism is a real candidate
  (moved to `r03-g09.polar-waveglass`)? [Assumptions (corrected); spec "New files" edits (corrected); research R1]

## Reuse (owner ruling 2026-12-03)

- [x] CHK019 Is each lifted piece (C1 … C5) named with its shared module, what each game supplies and its adopters,
  and are the earlier pieces (Q1 … Q8, S1 … S7, B1 … B3) used unchanged listed? [FR-012 (corrected); Clarifications
  Q1 (corrected); research R2; contracts/api.md]
- [x] CHK020 Is the seven earlier games' unchanged output stated measurably (0 bytes differ in their scenario
  manifests; same probes; package manifests differing only in adopted sources)? [SC-006; quickstart step 2]
- [x] CHK021 Is what stays per game (moves, injections, drawings, views, words, entry point, the open-ended Failure
  analog) stated, so the lifts have a boundary? [Clarifications Q1; research R2 "Not lifted"]
- [x] CHK022 Does each lift name the guard that keeps the earlier games byte-identical (test method names, scenario
  entries and step counts, probes, issue texts word for word, Spires' manifest through B2)? [research R2 "Guards"]
- [x] CHK023 Is the specify-time copy measure re-examined against the plan's check rather than repeated (39 of
  Bessel Fountain's 83 shell-test lines shared with Gradient Locksmith, all game-typed declarations, no lift)?
  [Assumptions (corrected); research R2]
- [x] CHK024 Is the analog's use of the lifts consistent with the rejected alternatives (C5 alone, never
  `failOnFirstUnsolvedPair` or `spendAndFail`, which need `level-failed`)? [Clarifications Q2 (corrected); Edge cases]

## UX and accessibility

- [x] CHK025 Are the panel's controls listed (chamber and packet pickers, phase and harmonic turns, budget, the shared
  tail) and required to be reachable by touch alone, labelled and text-scalable, never a segmented picker? [UI
  behavior; research R7, R8]
- [x] CHK026 Is the refusal of an invalid action described for the user (text and its cue shown, no success cue)?
  [Response to an invalid action]
- [x] CHK027 Is the spoken summary's content specified (level, chambers, packets, rings and traps, moves, outcome)?
  [FR-004; US1 scenario 1]
- [x] CHK028 Is VoiceOver on devices marked non-gating where manual and still covered by a row? [Clarifications Q4
  PP-D4, PP-D5; research R6]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK029 Is originality required for every added file (no third-party code, font, image, sound or data)?
  [Guardrails]
- [x] CHK030 Is premium access decided only by the shared entitlement gate, with no store code in the experience?
  [Money override; FR-011; Clarifications Q3]
- [x] CHK031 Are network use, ads and tracking excluded explicitly? [Guardrails; Money override]
- [x] CHK032 Is the candidate's absence from builds without candidates stated measurably (available count
  unchanged)? [US1; SC-001; Counterexample 1]

## Memory and performance

- [x] CHK033 Is a memory bound stated for the presenter (12 cycles, growth under 2 MiB; isolated footprint within
  16 MB; save within 65,536 bytes) and zero live GL objects after teardown and memory warning? [FR-004; SC-003;
  Guardrails]
- [x] CHK034 Is the fallback path specified (lit drawing → geometry drawing, digest unchanged, no probes) with a test
  that forces it? [Edge cases; Clarifications Q4; research R9]
- [x] CHK035 Is shader compilation of all eighteen programs placed in preparation, not the first interactive frame?
  [Guardrails; plan "Performance Goals"]
- [x] CHK036 Are hardware frame-time and thermal claims deferred to device rows rather than asserted from the
  simulator, the largest scene (pp-093) named? [FR-009; Clarifications Q4; research R6]

## Testing and evidence

- [x] CHK037 Does every SC name a count or a pass/fail outcome a command can produce? [SC-001 … 008]
- [x] CHK038 Are the evidence types listed (command exit, independent replay, renderer screenshot, source hash,
  simulator result bundle, signed device samples later)? [Guardrails; Code-only art acceptance]
- [x] CHK039 Is a false green from a Markdown checkbox ruled out (ticks need reproduced proof)? [Exit gates; this
  file's ownership note]
- [x] CHK040 Are the exit gates listed as run-check attestations, the shared C3 suite, the API baseline and the
  `Package.swift` build included, with the X gate and device gates excluded? [Exit gates (corrected); SC-008]
- [x] CHK041 Are the lifts' new public declarations required to be documented and recorded in the API baseline?
  [FR-012 (corrected); plan "Technical Context" constraints; contracts/api.md]

## Notes

- Evaluated 2026-12-11 by the lead under the owner's delegation. Corrections before ticking:
  - Clarifications Q1 described the lift as conditional ("if nothing is found … lifts nothing"); it now names C1 … C5
    with their modules and adopters as the plan's copy check found them (CHK019), and Clarifications Q2 names C4 in
    the compatibility order and C5 as the Failure analog's pair pick (CHK024).
  - "New files" named the shared lifts conditionally; it now names `ArchivedScenarioChecks+Rows.swift` (C1, C2),
    `PresenterChecks+Win.swift` (C3), `ScenarioScript+Order.swift` (C4, C5), B2's call and the adopting files (CHK002).
  - Clarifications Q5, Assumptions and "New files" said `Package.swift` does not change; the two conformances need no
    edge, but `PhasePrismExperience` and `PhasePrismExperienceTests` gain `VisualCoreExperienceHost` (iOS only), as
    Bessel Fountain's targets did (CHK003).
  - The app model test's synthetic candidate `r03-g08.phase-prism` would collide with the registration; Assumptions
    and "New files" now move it to `r03-g09.polar-waveglass` (CHK018).
  - Assumptions said Bessel Fountain's shell test was "all differing"; it now records 39 of 83 lines shared with
    Gradient Locksmith, all game-typed declarations, no lift (CHK023).
  - Prior completions now tell R03-G08-09's Q1, Q2 from R03-G06-10's Q1 … Q8 (CHK013); Clarifications Q1's "Q2" now
    reads "Clarifications Q2".
  - FR-012 now requires `///` documentation and the API baseline for the new shared declarations (CHK041); the exit
    gates name the C3 simulator suite, the API checks and the `Package.swift` build (CHK040); Key Entities and the
    iOS compatibility edge case name C1 … C5 and C4.
- `/speckit-implement` reads this file's state; it does not change the markers.
