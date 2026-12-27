# Requirements-quality checklist: Color Vaults persistence, privacy and offline paid completion (R03-G16-08)

**Purpose**: Judge whether the written requirements are complete, clear, consistent and measurable before tasks.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

**Ownership**: the reviewer sets the boxes. `[x]` means that the text answers the question. It does not mean that code
exists or works. A checked box is never evidence: a task is proved by its command's exit and log, a replay, a still with
its SHA-256 or a simulator result, and later by a device sample.

## Save content

- [x] CHK001 Is every part of the input contract, "version profiles" included, given one meaning in this feature?
  [Completeness; Spec §Input, §Canonical overrides]
- [x] CHK002 Is every saved field listed with its type, range and meaning, the last tick's relation to time included?
  [Clarity; Spec §Design decisions (Save form), US5 AC2; data-model §Saved state]
- [x] CHK003 Is it complete what is not saved, and what Reset, the shell and the game each clear or keep? [Completeness;
  Spec §FR-001, §FR-012, US1 AC6; data-model §Saved state]

## Refusal order and reasons

- [x] CHK004 Do spec and contract give one order of checks, so that a save with two faults has one expected reason?
  [Consistency; Spec §FR-002; contracts/persistence.md §Refusal order]
- [x] CHK005 Does every invalid request have a named code, and is it clear which code the app sees through the engine?
  [Completeness; Spec §FR-008; contracts/persistence.md §Codes]
- [x] CHK006 Is the number of malformed saves the same in the success criterion, the plan and the data model, with one
  case per check? [Measurability; Spec §SC-003; plan §Scale; data-model §Malformed saves]

## Migration

- [x] CHK007 Is the result of a schema 1, a schema 2, a newer and a damaged save each required and assigned to a test?
  [Coverage; Spec §FR-003, US2; plan §What each test file must show]
- [x] CHK008 Is every schema 1 input covered, a last level that the progress does not open included? [Edge case; Spec
  §Edge Cases; data-model §Migrated progress fixtures]
- [x] CHK009 Is it stated which stored example the schema change needs, which gate writes it and which one registers it?
  [Traceability; Spec §Exit gates (Later gates); plan §Later gates]

## Guide records and the owed repair

- [x] CHK010 Is the result of each guide record defined for every case: new, repeated, tutorial off, no card, a lower
  step, watching? [Completeness; Spec §FR-006; contracts/lifts.md §L2 (table); research D3, R1]
- [x] CHK011 Is it clear that this gate stores the facts and that only the presenter of R03-G16-10 sends them? [Clarity;
  Spec §Assumptions, §Clarifications Q1; plan §Later gates]
- [x] CHK012 Does the repair owed for the nine games have an owner, a deadline, a way for Harmonic Helix and a
  measurable end? [Measurability; Spec §Exit gates, §Clarifications Q1; research R4]

## Lifts and the nine games

- [x] CHK013 Do the documents agree on which shared files stay as they are and which ones gain an addition?
  [Consistency; Spec §Shared pieces; contracts/lifts.md; plan §Source Code]
- [x] CHK014 Is the proof that the public API only grows able to fail when a declaration disappears? [Measurability;
  contracts/lifts.md §API baseline; plan rows 3, 7, 8]
- [x] CHK015 Is everything that must stay equal in the nine games (bytes, digests, controls, codes, audits) tied to a
  row that would show a change? [Traceability; Spec §FR-012, §SC-005; plan rows 10 to 17b; research D11]
- [x] CHK016 Are Polar Waveglass's changes listed line by line, with a reason why its refusal order and bytes stay the
  same? [Completeness; contracts/lifts.md §What Polar Waveglass changes; plan rows 10 to 14]

## Moves, tick and outcome text

- [x] CHK017 Is the moves rule stated with range, distance and parity, and compared with an exhaustive walk on named
  levels? [Measurability; Spec §Design decisions (Valid moves); research D4; plan §What each test file must show]
- [x] CHK018 Is the last tick rule the same in spec, data model and lift contract for an absent tick, an open play and a
  judged play? [Consistency; Spec §Design decisions (Valid last tick); data-model §Saved state; contracts/lifts.md §L1]
- [x] CHK019 Do spec, contract and fixtures refuse the same outcome texts, with the same reason? [Consistency; Spec
  §Edge Cases, §Clarifications Q4; contracts/persistence.md (The outcome parser); research D5]

## Kept solutions and watching

- [x] CHK020 Is it unambiguous when a new solution replaces the kept one, ties and longer solves included? [Clarity;
  Spec §FR-005, US3 AC1; data-model §Values and relations]
- [x] CHK021 Are the ways back to a kept solution after a part-way restore ones that the rules allow? [Consistency; Spec
  US3 AC5, §Edge Cases (Solved save)]
- [x] CHK022 Is every promise about a bad kept solution assigned to one layer (strict decode, core, engine) and one
  test? [Clarity; Spec §FR-005, §Clarifications Q3; contracts/persistence.md §Layers; research D7]
- [x] CHK023 Is it stated which faults of a kept entry are dropped and which ones refuse the save? [Completeness;
  contracts/persistence.md §Layers; data-model §Malformed saves]
- [x] CHK024 Is watching defined for every request made meanwhile, and is n of "Step p of n" countable? [Completeness;
  Spec §FR-007, §SC-007; data-model §State changes]

## Size and time

- [x] CHK025 Is it clear which figure is measured, which is an upper bound and which is only a model figure, equally in
  all documents? [Consistency; Spec §FR-011, §SC-006; research D6; data-model §Sizes; quickstart]
- [x] CHK026 Is the time limit tied to one named save and one place where it is read, without a clock assertion on CI?
  [Measurability; Spec §SC-006; plan §Performance Goals, row 27]

## Privacy, offline completion and entitlement

- [x] CHK027 Is "nothing about the player" expressed as a closed list of fields that a test can compare? [Measurability;
  Spec US5, §SC-005; data-model §Saved state]
- [x] CHK028 Does the audit requirement name its scope, a seeded failure and the place of the searched names, and does a
  row cover each audit it claims? [Coverage; Spec §FR-010, §SC-005; plan rows 17a, 17b, 23, 33]
- [x] CHK029 Is offline completion measurable by counts, with the real airplane-mode run left to devices?
  [Measurability; Spec US4, §SC-004, §Canonical overrides (Device-only items)]
- [x] CHK030 Is it stated who decides the entitlement, when, and what becomes of the save when it is missing? [Coverage;
  Spec §FR-009, §Canonical overrides (Money), §Edge Cases]

## Stills

- [x] CHK031 Are the still pairs fixed by level, state, size, view, tier, beat, marks and tolerance, so that two people
  would make the same files? [Clarity; Spec §Clarifications Q5, §SC-008; research D9; plan rows 35 to 37]

## Evidence and deferred work

- [x] CHK032 Are the predicted digests kept apart from pins, with a rule for the case that they differ? [Clarity; plan
  §Run-checks (Pin rule); research R8; data-model §Predicted digests]
- [x] CHK033 Are the printed lines and test names that rows and quickstart rely on fixed in a contract? [Traceability;
  plan rows 27 to 29; quickstart; contracts/persistence.md]
- [x] CHK034 Does every run-check row belong to a window, and is it stated how a difference made by another gate is
  read? [Completeness; plan §Commit order, §Run-checks]
- [x] CHK035 Is every deferred item (iOS 26.5, devices, presenter, stored example, repair, CI reading) named with the
  gate that takes it? [Coverage; Spec §Exit gates, §Canonical overrides; plan §Later gates, §Simulator matrix, row 45]

## Notes

- §FR-001 stands for FR-R03G1608-001 and §SC-001 for SC-R03G1608-001, and so on. US and AC are user stories and their
  acceptance scenarios. "Q1" is the first question of the clarifications; D and R are the entries of research.md.
- `/speckit-implement` reads the boxes as a gate and does not change them.
- Evaluated by the lead on 2026-12-26 under the owner's standing delegation: 12 items held as written, 23 after the
  fixes
  F1 … F40, which were applied to the documents first. F27 (measurable end of the owed repair), F29 (missing
  entitlement, read in `AppModel.open`) and F30 (version profiles) add meaning and were ruled as proposed.
