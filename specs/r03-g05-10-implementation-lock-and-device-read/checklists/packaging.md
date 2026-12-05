# Requirements Quality Checklist: R03-G05-10 — Color Alchemy Spires packaging and implementation lock readiness

**Purpose**: unit tests for the requirements of R03-G05-10, modelled on R03-G04-10's packaging.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, reuse, and testing and evidence (the archived checklist prompt's list).

**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-05 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are the contract's five elements (target integration, automation-only build, manifests, artifact hashing,
  no fabricated device success) each covered by a story and a requirement? [US1–US5; FR-001 … 012]
- [x] CHK002 Is every new file named with its owner, shared ones included? [Spec "New files"; plan "Project
  Structure", "Agent split"]
- [x] CHK003 Does the spec define the candidate's lifecycle (candidate now, integrated at X-R03-G05, never both)?
  [FR-003; data-model "Candidate registration"; Impossible states]
- [x] CHK004 Are all fields of the registration entry specified, with the summary's 300-character limit? [FR-006]
- [x] CHK005 Are the scenario set's members and count stated so that the X gate's content audit is met (9 + 2 + 80 +
  50 = 141)? [FR-005; SC-002; Limits]
- [x] CHK006 Are the six open device tasks named and each mapped to a row? [Clarifications; research R6; FR-009]

## Clarity

- [x] CHK007 Is "XcodeGen target integration" given one reading (link products, register a candidate; no target)?
  [Canonical overrides; FR-001]
- [x] CHK008 Is "automation-only signed build" given one reading, with signing left to the owner? [Canonical overrides]
- [x] CHK009 Are the package manifest's inputs and its three difference kinds defined exactly, shader names
  included? [FR-007, 008; research R5]
- [x] CHK010 Is GLSL 3 portability addressed (no new shader; the programs of the eleven pinned expanded sources hashed, a pin
  mismatch failing the package check)? [Guardrails]
- [x] CHK011 Is determinism stated measurably (no random source or clock; every scenario replayed twice to the same
  digests; timing in engine steps)? [Guardrails; SC-002; Clarifications Q2; research R3a]

## Consistency

- [x] CHK012 Is the candidate path the same as R03-G01-10's … R03-G04-10's, so the X gate's runner
  needs no change? [Canonical overrides; research R1]
- [x] CHK013 Do the device scenarios (11) and the manifest scenarios (141) stay distinct and consistent? [SC-005;
  FR-005]
- [x] CHK014 Are acceptance-row levels consistent with R03-G05-08's opening and checked restore? [research R3]
- [x] CHK015 Is the input schema the same as the core's declared controls (13 controls, ranges)? [Input schema;
  data-model]

## Reuse (owner ruling 2026-12-03)

- [x] CHK016 Is each lifted piece (P1 … P8) named with its shared home, what each game supplies and its adopters,
  and are R03-G04-10's pieces (L1 … L11) used unchanged listed? [FR-012; Clarifications Q1; research R2]
- [x] CHK017 Is the four earlier games' unchanged output stated measurably (0 bytes differ in their scenario
  manifests; same probes; package manifests differing only in adopted sources)? [SC-006; quickstart step 2]
- [x] CHK018 Is what stays per game (moves, injections, drawings, interaction, rows, entry point) stated, so the lifts
  have a boundary, and is Harmonic Helix's partial adoption (pre-puzzle-session types) explained? [Clarifications Q1;
  research R2 "HH" column, Guards; FR-012]
- [x] CHK034 Does each lift name the guard that keeps the earlier games byte-identical (manifest order, probe names,
  save digest path, probe timing flag, identifiers and labels, summary prefixes, shader sources, test method names)?
  [research R2 "Guards"]

## UX and accessibility

- [x] CHK019 Are the panel's controls listed and required to be reachable by touch alone, labelled and
  text-scalable? [UI behavior; E-12]
- [x] CHK020 Is the refusal of an invalid action described for the user (text shown, no success cue)? [Response to
  an invalid action]
- [x] CHK021 Is VoiceOver on devices marked non-gating and still covered by a row? [Clarifications Q5 CAS-D5;
  research R6]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK022 Is originality required for every added file (no third-party code, font, image, sound or data)?
  [Guardrails]
- [x] CHK023 Is premium access decided only by the shared entitlement gate, with no store code in the experience?
  [Money override; FR-011; Clarifications Q4]
- [x] CHK024 Are network use, ads and tracking excluded explicitly? [Guardrails; Money override]
- [x] CHK025 Is the candidate's absence from builds without candidates stated measurably (available count
  unchanged)? [US1 scenario 3; SC-001]

## Memory and performance

- [x] CHK026 Is a memory bound stated for the presenter (12 cycles, growth under 2 MiB; isolated footprint within
  16 MB) and zero live GL objects after teardown and memory warning? [FR-004; SC-003; clarify Q on caps]
- [x] CHK035 Is the fallback path specified (lit drawing → geometry drawing, digest unchanged, no probes) with a test
  that forces it? [Edge cases; clarify Q on fallback; research R9]
- [x] CHK027 Is shader compilation placed in preparation, not the first interactive frame? [Guardrails; E-01]
- [x] CHK028 Are hardware frame-time and thermal claims deferred to device rows rather than asserted from the
  simulator? [FR-009; research R6]

## Testing and evidence

- [x] CHK029 Does every SC name a count or a pass/fail outcome a command can produce? [SC-001 … 008]
- [x] CHK030 Are the evidence types listed (command exit, replay, renderer screenshot, source hash, result bundle,
  signed device samples later)? [Guardrails]
- [x] CHK031 Is a false green from a Markdown checkbox ruled out (ticks need reproduced proof)? [Exit gates; this
  file's ownership note]
- [x] CHK032 Are three counterexamples given, each with the check that catches it? [Counterexamples]
- [x] CHK033 Are the exit gates listed as run-check attestations, with the X gate and device gates excluded?
  [Exit gates; SC-008]

## Deferrals and evidence of the lifts

- [x] CHK036 Are the deferred lifts (presenter state class, input routing, lit-slot frame steps, witness-driven
  script moves) named with the reason each stays per game, so a later gate can take them up? [Clarifications Q1;
  research R2 "Decision"]
- [x] CHK037 Is it stated that the test-side lifts (P1 … P4) keep every test method name, so the earlier games' test
  ids and results stay comparable? [research R2 "Guards"]
- [x] CHK038 Is the shared refusal block (P5 `refuseShared`) limited to the games whose rows match in order, with the
  reason the others keep theirs (their manifests would change)? [research R2 table P5]
- [x] CHK039 Are the iOS compatibility analog's budget limit and its fallback to the witness order stated, so the
  scenario cannot end in a refusal? [Clarifications (clarify) Q on the budget; research R3a; Edge cases]
- [x] CHK040 Is the rule for a rejection whose cell kind does not occur on the reachable levels stated (another
  reachable level, or left out with the reason recorded; never invented)? [research R3a]

## Notes

- Evaluated 2026-12-05 by the lead under the owner's delegation. One correction before ticking: the spec's
  Clarifications Q1 and FR-012 named only presenter, scenario-move, schema-example, probe and script-test code as
  lifts; the plan also lifts the presenter, fault and scenario test bodies (P1 … P4) and defers the presenter state
  class and input routing. Both were reworded to the plan's list (CHK016, CHK036).
- `/speckit-implement` reads this file's state; it does not change the markers.
