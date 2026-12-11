# Requirements Quality Checklist: R03-G08-08 — Phase Prism persistence, privacy and offline paid completion

**Purpose**: unit tests for the requirements of R03-G08-08, modelled on R03-G07-08's persistence.md. It covers
completeness, the save form and the reachable settings and moves, outcome validity, migration, the digest, kept
solutions, replay and watching, refusal codes, the shared lift L1 and its no-change proof for six earlier games, the
shared size limit, reset, UX clarity and accessibility, GLSL portability, determinism, memory, licensing and
originality, paid content, privacy and no ads, and testing and evidence.

**Created**: 2026-12-11
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-11 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (exact command exit, independent replay proof, renderer stills with SHA256SUMS, source hash in the
seal, simulator result bundle; signed device samples after ImplementationLock-100).

## Completeness

- [x] CHK001 Are save, migration, restore, kept solutions, watching, offline completion and the privacy audit each
  covered by a story and a requirement? [US1–US5; FR-R03G0808-001 … 012]
- [x] CHK002 Is every field of the save named with its allowed values, including `play.phases`, `play.harmonics`,
  `play.moves`, `play.lastTick` and `play.outcome`? [FR-R03G0808-001; Clarifications; data-model.md §Play object]
- [x] CHK003 Is every restore refusal named with a typed reason and a stable `r03-g08.save.<case>` code?
  [FR-R03G0808-002, 008; data-model.md]
- [x] CHK004 Are the invalid-request codes complete for every control (`prism.phase`, `prism.harmonic`, the shared
  tail) and for a value that is not a whole number? [FR-R03G0808-008; plan.md §Fail-closed paths; research D6]
- [x] CHK005 Is the list of new and edited files complete and consistent with the plan's agent ownership? [Spec
  §Proposed files; plan.md file ownership] Corrected at checklist: the spec's shared entry said "whatever the copy
  check finds (none is assumed)"; it now names L1, its tests and the six adopters' `perform` edits.
- [x] CHK006 Is the stale-tick case after a restore specified? [Edge Cases]
- [x] CHK007 Is a schema 1 save with a damaged progress specified? [Edge Cases]
- [x] CHK008 Is `hint.next` on an ended play or at the ladder's top specified? [Edge Cases]

## Save form, reachable settings and moves

- [x] CHK009 Is it stated which state is stored and which is excluded (undo history, watching position, sweep
  preview, camera, shimmer phase, selection)? [FR-R03G0808-001; Session 2026-12-11 Q2; data-model.md]
- [x] CHK010 Are the setting rules stated with their boundaries (phase 3 valid, 4 and −1 invalid and not reduced; a
  fixed chamber at its start phase; a harmonic in its allowed list)? [FR-R03G0808-002; Session Q1; Edge Cases]
- [x] CHK011 Is the moves rule complete: the dial-distance lower bound and the parity of the excess, with the 3-entry
  harmonic exception and the no-adjustable-variable case? [Clarifications: Valid moves; FR-R03G0808-002; research D3]
  Corrected at checklist: the clarified rule (moves ≥ dial distance) was necessary but not sufficient; the plan found
  the parity condition, now in Valid moves, the Q1 answer (marked as refined), FR-002 and Edge Cases (pp-001 at phase
  2 with 2 moves).
- [x] CHK012 Is the tick bound complete: last tick ≥ moves, and ≥ moves + 1 after a commit? [Valid moves; FR-002;
  Edge Cases] Corrected at checklist: the spec said "≥ 1 for a non-open outcome"; it now says moves + 1, with an edge
  case for a failed check whose last tick equals its moves.
- [x] CHK013 Is the stored form fixed (integer arrays in chamber and packet order, sorted keys) so two saves of one
  state cannot differ? [data-model.md §Play object; plan.md §Numeric stability]
- [x] CHK014 Is the claim that the restore rules equal the reachable set justified, and is a proof by enumeration
  required? [research D3; quickstart.md step 3]

## Outcome validity and the aided rule

- [x] CHK015 Is the valid stored outcome defined for every kind (`open`, `solved`, `impossible`, `failedCommit
  beadDim:…`, `failedCommit trapLit:…`) with its exact canonical text? [data-model.md §Outcome text; research §0]
- [x] CHK016 Is the split between `invalidPlay` (unparsable text), `damaged` (not a string) and `statusMismatch` (a
  parsed outcome the commit does not give there) stated? [data-model.md §Outcome text]
- [x] CHK017 Is it stated that the restore recomputes the commit outcome rather than trusting the stored judgement
  (the counts n/d included)? [FR-R03G0808-002; plan.md §Numeric stability]
- [x] CHK018 Is the aided flag's lifetime (set by the hint ladder, kept by restart and restore, cleared by opening a
  level) specified? [FR-R03G0808-008; Edge Cases]

## Migration and the digest

- [x] CHK019 Is the only migration step (1 → 2) justified and its defaults (last opened level or pp-001, default
  settings, no kept solutions) stated? [US2; Assumptions; research D5]
- [x] CHK020 Are newer and damaged saves assigned to the shell's recoverable message with Reset, nothing overwritten?
  [US2; Edge Cases]
- [x] CHK021 Is the digest's coverage stated, including what it excludes (tick, presentation)? [FR-R03G0808-004;
  research D7]
- [x] CHK022 Is the digest domain fixed (`r03-g08.phase-prism.v2`)? [Clarifications; contracts/persistence.md]
- [x] CHK023 Is the schema 1 example's owner fixed (R03-G08-10, not this feature)? [Session Q4; Exit gates]

## Kept solutions, replay and watching

- [x] CHK024 Are the keep rule and the trace content (effective turns since the last restart, then the solving
  commit) stated? [FR-R03G0808-005; US3]
- [x] CHK025 Are the replay check and the drop rule (≤ 64 actions, every action accepted, ends solved; drop and count)
  stated, with a real counterexample? [FR-R03G0808-006; Counterexamples 3]
- [x] CHK026 Is the honest bound (≤ 13 actions in this catalog) consistent with the general bound (64)? [Key
  Entities; research D2]
- [x] CHK027 Is watching specified (start, step, stop; play actions refused while watching; past the end refused)?
  [FR-R03G0808-007; SC-R03G0808-007; plan.md §Fail-closed paths]

## Shared lift L1 and the size limit

- [x] CHK028 Is L1's contract stated (refusal → reason text, a carried-out commit → committed(solved), otherwise
  moved) with the commit told by the trace kind? [research D1; contracts/persistence.md]
- [x] CHK029 Is the no-change proof for the six adopters stated as their unchanged save and experience-core suites,
  bytes, digests and codes? [Spec §Shared pieces; quickstart.md step 2]
- [x] CHK030 Is the size limit's decision justified with a number (≈ 39 KB of kept solutions against 65,536) and
  required to be measured? [Session Q5; research D8; SC-R03G0808-006]

## UX clarity and accessibility

- [x] CHK031 Is the restored presentation specified (no selection, no pending turn, first view, ladder 0)? [Session
  Q2]
- [x] CHK032 Is the corrupt-save message's owner (the shell) and its only action (Reset) stated, with no game-specific
  text to localise? [US2; Edge Cases]

## GLSL portability, determinism and memory

- [x] CHK033 Is it stated that no shader changes and that stills come from the R03-G08-05 lit drawing? [plan.md
  §Technical Context; research D10]
- [x] CHK034 Are the stills' conditions fixed (390 × 844, highest tier, first view, frame time 0, clues off) and their
  tolerance across runtimes (2/255)? [Session Q2; SC-R03G0808-008]
- [x] CHK035 Is determinism stated (no clock, random source or network; integers only in save and digest)? [plan.md
  §Constraints, §Numeric stability]
- [x] CHK036 Is a memory bound stated? [plan.md §Memory budget]

## Licensing, originality, paid content, privacy and no ads

- [x] CHK037 Is the rejection-as-duplicate condition stated? [Spec §Rejection as a duplicate]
- [x] CHK038 Is entitlement stated as the shared purchase controller only, with no store call in the game? [Spec
  canonical override; Constitution check III]
- [x] CHK039 Is the privacy audit's scope (Core, Scene, Experience) and its seeded failure required? [FR-R03G0808-010;
  research D9]
- [x] CHK040 Is offline completion stated with a measurable bound (100 of 100 witnesses solve and reconcile with no
  network)? [SC-R03G0808-004; FR-R03G0808-009; research D10]

## Testing and evidence

- [x] CHK041 Does every success criterion name its command and run-check? [plan.md §Compile and test plan;
  quickstart.md]
- [x] CHK042 Are device-only checks tagged for after ImplementationLock-100? [quickstart.md step 5; Constitution V]

## Notes

- `/speckit-implement` reads this file's state; it does not change the markers.
