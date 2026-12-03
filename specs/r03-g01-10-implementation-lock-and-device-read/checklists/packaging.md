# Requirements Quality Checklist: R03-G01-10 — Harmonic Helix packaging and implementation lock readiness

**Purpose**: unit tests for the requirements of R03-G01-10, modelled on R03-G01-09's regression.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory and performance, licensing and
originality, paid content, privacy and no-ads, and testing and evidence (the archived checklist prompt's list).

**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Are the contract's five elements (target integration, automation-only build, manifests, artifact hashing,
  no fabricated device success) each covered by a story and a requirement? [US1–US5; FR-001 … 012]
- [x] CHK002 Is every new file named with its owner? [Spec "New files"; plan "Project Structure", "Agent split"]
- [x] CHK003 Does the spec define the candidate's lifecycle (candidate now, integrated at X-R03-G01, never both)?
  [FR-003; data-model "Candidate registration"; Impossible states]
- [x] CHK004 Are all fields of the registration entry specified, with the summary's 300-character limit? [FR-006]
- [x] CHK005 Are the scenario set's members and count stated so that the X gate's content audit is met (9 + 2 + 80 +
  50 = 141)? [FR-005; SC-002; corrected at plan: the first draft had 11 scenarios]
- [x] CHK006 Are the six open device tasks named and each mapped to a row? [Clarifications; research R6; FR-009]

## Clarity

- [x] CHK007 Is "XcodeGen target integration" given one reading (link packages, register a candidate; no target)?
  [Canonical overrides; FR-001]
- [x] CHK008 Is "automation-only signed build" given one reading, with signing left to the owner? [Canonical overrides]
- [x] CHK009 Are the package manifest's inputs and its three difference kinds defined exactly? [FR-007, 008; research
  R5]
- [x] CHK010 Is GLSL 3 portability addressed (no new shader; the four pinned GLSL ES 3.00 programs hashed)?
  [Guardrails; added at checklist]
- [x] CHK011 Is determinism stated measurably (no random source or clock; every scenario replayed twice to the same
  digests)? [Guardrails; SC-002; added at checklist]

## Consistency

- [x] CHK012 Is the earlier specs' "links only at X" sentence reconciled with candidate registration, rather than
  contradicted silently? [Canonical overrides; Clarifications Q1]
- [x] CHK013 Do the device scenarios (11) and the manifest scenarios (141) stay distinct and consistent? [SC-005;
  FR-005]
- [x] CHK014 Are acceptance-row levels consistent with R03-G01-08's opening and checked restore? [research R3]

## UX and accessibility

- [x] CHK015 Are the panel's controls listed and required to be reachable by touch alone, labelled and text-scalable?
  [UI behavior; E-12]
- [x] CHK016 Is the refusal of an invalid action described for the user (text shown, no success cue)? [Response to an
  invalid action]
- [x] CHK017 Is VoiceOver on devices marked non-gating and still covered by a row? [research R6 HH-D5]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK018 Is originality required for every added file (no third-party code, font, image, sound or data)?
  [Guardrails; added at checklist]
- [x] CHK019 Is premium access decided only by the shared entitlement gate, with no store code in the experience?
  [Money override; FR-011; Clarifications (premium lock)]
- [x] CHK020 Are network use, ads and tracking excluded explicitly? [Guardrails; Money override]
- [x] CHK021 Is the candidate's absence from release-style builds stated measurably (50 available)? [US1 scenario 3;
  SC-001]

## Memory and performance

- [x] CHK022 Is a memory bound stated for the presenter (12 cycles, growth under 2 MiB) and zero live GL objects
  after teardown? [plan Technical Context; SC-003]
- [x] CHK023 Is shader compilation placed in preparation, not the first interactive frame? [Guardrails; E-01]
- [x] CHK024 Are hardware frame-time and thermal claims deferred to device rows rather than asserted from the
  simulator? [FR-009; research R6]

## Testing and evidence

- [x] CHK025 Does every SC name a count or a pass/fail outcome a command can produce? [SC-001 … 008]
- [x] CHK026 Are the evidence types listed (command exit, replay, renderer screenshot, source hash, result bundle,
  signed device samples later)? [Guardrails; added at checklist]
- [x] CHK027 Is a false green from a Markdown checkbox ruled out (ticks need reproduced proof)? [Exit gates; this
  file's ownership note]
- [x] CHK028 Are three counterexamples given, each with the check that catches it? [Counterexamples]
- [x] CHK029 Are the exit gates listed as run-check attestations, with the X gate and device gates excluded?
  [Exit gates; SC-008]

## Notes

- Four items (CHK010, CHK011, CHK018, CHK026) needed spec text, added to Nonfunctional guardrails on
  2026-12-03; CHK005 records the plan-time correction.
- `/speckit-implement` reads this file's state; it does not change the markers.
