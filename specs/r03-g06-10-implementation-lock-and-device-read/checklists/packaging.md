# Requirements Quality Checklist: R03-G06-10 — Gradient Locksmith packaging and implementation lock readiness

**Purpose**: unit tests for the requirements of R03-G06-10, modelled on R03-G05-10's packaging.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, reuse, and testing and evidence (the archived checklist prompt's list).

**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-06 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are the contract's five elements (target integration, automation-only build, manifests, artifact hashing,
  no fabricated device success) each covered by a story and a requirement? [US1–US5; FR-001 … 012]
- [x] CHK002 Is every new file named with its owner, shared ones included? [Spec "New files" (corrected); plan
  "Project Structure", "Agent split"]
- [x] CHK003 Does the spec define the candidate's lifecycle (candidate now, integrated at X-R03-G06, never both)?
  [FR-003; data-model "Candidate registration"; Impossible states]
- [x] CHK004 Are all fields of the registration entry specified, with the summary's 300-character limit? [FR-006]
- [x] CHK005 Are the scenario set's members and count stated so that the X gate's content audit is met (9 + 2 + 80 +
  50 = 141)? [FR-005; SC-002; Limits]
- [x] CHK006 Are the six open device tasks named and each mapped to a row? [Clarifications; research R6; FR-009]

## Clarity

- [x] CHK007 Is "XcodeGen target integration" given one reading (link products, register a candidate; no target)?
  [Canonical overrides; FR-001]
- [x] CHK008 Is "automation-only signed build" given one reading, with signing left to the owner? [Canonical overrides]
- [x] CHK009 Are the package manifest's inputs and its three difference kinds defined exactly, the 14 shader names
  included? [FR-007, 008; research R5]
- [x] CHK010 Is GLSL 3 portability addressed (no new shader; the programs of the 14 pinned expanded sources hashed, a
  pin mismatch failing the package check)? [Guardrails; Clarifications (clarify) Q on packaging]
- [x] CHK011 Is determinism stated measurably (no random source or clock; every scenario replayed twice to the same
  digests; timing in engine steps)? [Guardrails; SC-002; Clarifications Q on moves; research R3a]

## Consistency

- [x] CHK012 Is the candidate path the same as R03-G01-10's … R03-G05-10's, so the X gate's runner needs no change?
  [Canonical overrides; research R1]
- [x] CHK013 Do the device scenarios and the manifest scenarios (141) stay distinct and consistent? [SC-005; FR-005]
- [x] CHK014 Are acceptance-row levels consistent with R03-G06-08's opening and checked restore? [research R3]
- [x] CHK015 Is the input schema the same as the core's declared controls (12 controls; `lock.turn` wheel 0 … 5,
  direction −1 … 1)? [Input schema; data-model]

## Reuse (owner ruling 2026-12-03)

- [x] CHK016 Is each lifted piece (Q1 … Q8, S1 … S7) named with its shared home, what each game supplies and its
  adopters, and are the earlier pieces (L1 … L11, P1 … P8) used unchanged listed? [FR-012; Clarifications Q1
  (corrected); research R2; contracts/api.md]
- [x] CHK017 Is the five earlier games' unchanged output stated measurably (0 bytes differ in their scenario
  manifests; same probes; package manifests differing only in adopted sources)? [SC-006; quickstart]
- [x] CHK018 Is what stays per game (moves, injections, drawings, interaction, rows, entry point, key tables) stated,
  so the lifts have a boundary? [Clarifications Q1; research R2 "Decision"]
- [x] CHK019 Does each lift name the guard that keeps the earlier games byte-identical (test method names, scenario
  entries and step counts, words, identifiers and probes, Helix's own hint key and summary)? [research R2 "Guards"]
- [x] CHK020 Is Color Alchemy Spires' adoption of R03-G05-10's own P4/P5 it re-declared stated, with its test names
  kept? [research R2 "Cleanups"]

## UX and accessibility

- [x] CHK021 Are the panel's controls listed (wheel picker, turn left, turn right, the shared tail) and required to be
  reachable by touch alone, labelled and text-scalable? [UI behavior; research R7]
- [x] CHK022 Is the refusal of an invalid action described for the user (text shown, no success cue)? [Response to
  an invalid action]
- [x] CHK023 Is VoiceOver on devices marked non-gating and still covered by a row? [Clarifications GL-D4, GL-D5;
  research R6]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK024 Is originality required for every added file (no third-party code, font, image, sound or data)?
  [Guardrails]
- [x] CHK025 Is premium access decided only by the shared entitlement gate, with no store code in the experience?
  [Money override; FR-011; Clarifications Q on premium proof]
- [x] CHK026 Are network use, ads and tracking excluded explicitly? [Guardrails; Money override]
- [x] CHK027 Is the candidate's absence from builds without candidates stated measurably (available count
  unchanged)? [US1; SC-001]

## Memory and performance

- [x] CHK028 Is a memory bound stated for the presenter (12 cycles, growth under 2 MiB; isolated footprint within
  16 MB) and zero live GL objects after teardown and memory warning? [FR-004; SC-003; clarify Q on caps]
- [x] CHK029 Is the fallback path specified (lit drawing → geometry drawing, digest unchanged, no probes) with a test
  that forces it? [Edge cases; clarify Q on fallback; research R9]
- [x] CHK030 Is shader compilation of all twelve programs placed in preparation, not the first interactive frame?
  [Guardrails; plan "Context lifecycle"]
- [x] CHK031 Are hardware frame-time and thermal claims deferred to device rows rather than asserted from the
  simulator? [FR-009; research R6; clarify Q on caps]

## Testing and evidence

- [x] CHK032 Does every SC name a count or a pass/fail outcome a command can produce? [SC-001 … 008]
- [x] CHK033 Are the evidence types listed (command exit, replay, renderer screenshot, source hash, result bundle,
  signed device samples later)? [Guardrails]
- [x] CHK034 Is a false green from a Markdown checkbox ruled out (ticks need reproduced proof)? [Exit gates; this
  file's ownership note]
- [x] CHK035 Are three counterexamples given, each with the check that catches it? [Counterexamples]
- [x] CHK036 Are the exit gates listed as run-check attestations, with the X gate and device gates excluded?
  [Exit gates; SC-008]

## Deferrals and edge cases

- [x] CHK037 Are the deferred lifts (lit-frame scaffolding, presenter state class, Q3 for Helix and Ripple, Q6 for
  Ripple and Prism, F024 key tables) named with the reason each stays per game? [research R2 "Decision"]
- [x] CHK038 Is the iOS compatibility analog's budget argument (the turns commute; the witness's turn count) and its
  fallback to the witness order stated, so the scenario cannot end in a refusal? [Clarifications (clarify) Q on the
  budget; Edge cases]
- [x] CHK039 Is each rejection reason the rejection scenario pins reachable on a curriculum level, or its omission
  required to be recorded rather than invented? [Clarifications Q on moves; research R3a]
- [x] CHK040 Is the one public-surface change of the lifts (`exampleExperienceID` made public) stated as an addition
  recorded in the API baseline? [research R2 "Guards"; contracts/api.md]

## Notes

- Evaluated 2026-12-06 by the lead under the owner's delegation. Two corrections before ticking: the spec's
  Clarifications Q1 named only the presenters as the comparison's subject; it now names the entry points, scenario
  files, schema examples and tests and the lifts Q1 … Q8, S1 … S7 with the deferrals (CHK016, CHK037). The "New
  files" shared bullet named only presenter pieces; it now names the scenario-script, schema-protocol and test-kit
  lifts (CHK002).
- `/speckit-implement` reads this file's state; it does not change the markers.
