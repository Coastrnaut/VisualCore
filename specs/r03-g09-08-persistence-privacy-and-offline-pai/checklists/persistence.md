# Requirements Quality Checklist: R03-G09-08 — Polar Waveglass persistence, privacy and offline paid completion

**Purpose**: unit tests for the requirements of R03-G09-08, modelled on R03-G08-08's persistence.md. It covers
completeness, the save form and the reachable settings, moves and ticks, outcome validity, migration, the digest,
kept solutions, replay and watching, refusal codes, the shared lift L1 and its no-change proof for Phase Prism, the
shared size limit, reset, UX clarity and accessibility, GLSL portability, determinism, memory, licensing and
originality, paid content, privacy and no ads, and testing and evidence.

**Created**: 2026-12-22
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-22 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (exact command exit, independent replay proof, renderer stills with SHA256SUMS, source hash in the
seal, simulator result bundle; signed device samples after ImplementationLock-100).

## Completeness

- [x] CHK001 Are save, migration, restore, kept solutions, watching, offline completion and the privacy audit each
  covered by a story and a requirement? [US1–US5; FR-R03G0908-001 … 012]
- [x] CHK002 Is every field of the save named with its allowed values, including `play.petals`, `play.amplitudes`,
  `play.twists`, `play.moves`, `play.lastTick` (integer or `null`) and `play.outcome`? [FR-R03G0908-001;
  Clarifications; data-model.md §Play object]
- [x] CHK003 Is every restore refusal named with a typed reason and a stable `r03-g09.save.<case>` code?
  [FR-R03G0908-002, 008; data-model.md]
- [x] CHK004 Are the invalid-request codes complete for every control (`polar.petals`, `polar.amplitude`,
  `polar.twist`, the shared tail) and for a value that is not a whole number? [FR-R03G0908-008; plan.md §Fail-closed
  paths; research D6]
- [x] CHK005 Is the list of new and edited files complete and consistent with the plan's agent ownership? [Spec
  §Proposed files; plan.md file ownership] Corrected at checklist: the spec's shared entry said "whatever the plan's
  copy check lifts"; it now names L1 (`RingTurns.holds`), its tests and Phase Prism's adoption, and the shared-pieces
  paragraph names the lifted piece.
- [x] CHK006 Is the stale-tick case after a restore specified? [Edge Cases]
- [x] CHK007 Is a schema 1 save with a damaged progress specified? [Edge Cases]
- [x] CHK008 Is `hint.next` on an ended play or at the ladder's top specified? [Edge Cases]

## Save form, reachable settings, moves and ticks

- [x] CHK009 Is it stated which state is stored and which is excluded (undo history, watching position, sweep
  preview, camera, shimmer phase, selection, celebration)? [FR-R03G0908-001; Session 2026-12-22 Q2; data-model.md]
- [x] CHK010 Are the setting rules stated with their boundaries (twist 23 valid, 24 and −1 invalid and not reduced; a
  fixed twist at its start; a petal count or amplitude in its allowed list)? [FR-R03G0908-002; Session Q1; Edge Cases]
- [x] CHK011 Is the moves rule complete: the dial-distance lower bound, the parity of the excess with the odd-ring
  (allowed list of 3) exception, and the no-adjustable-dial case? [Clarifications: Valid moves; Session Q1;
  FR-R03G0908-002; research D3]
- [x] CHK012 Is the tick rule complete for Polar's optional tick: `null` only at 0 moves and `open`, else ≥ moves − 1
  when `open` and ≥ moves after a commit, with edge cases for each bound? [Clarifications: Valid last tick; Edge
  Cases; data-model.md]
- [x] CHK013 Is the stored form fixed (integer arrays in lens order, sorted keys, `null` for no tick) so two saves of
  one state cannot differ? [data-model.md §Play object; plan.md §Numeric stability; research D4]
- [x] CHK014 Is the claim that the restore rules equal the reachable set justified, and is a proof by enumeration
  required? [Session Q1; research D3; plan.md §Planning probe (463,772 pairs, 0 mismatches); quickstart.md step 3]

## Outcome validity and the aided rule

- [x] CHK015 Is the valid stored outcome defined for every kind (`open`, `solved`, `impossible`, `failedCommit` with
  `gateMissed`, `crestOutsideWindow`, `strayCrest`, `shardCrossed`) with its exact canonical text? [data-model.md
  §Outcome text; research §0]
- [x] CHK016 Is the split between `invalidPlay` (unparsable text), `damaged` (not a string) and `statusMismatch` (a
  parsed outcome the commit does not give there) stated? [data-model.md §Outcome text]
- [x] CHK017 Is it stated that the restore recomputes the commit outcome rather than trusting the stored judgement
  (the gate, spoke, shard and radii included)? [FR-R03G0908-002; plan.md §Numeric stability]
- [x] CHK018 Is the aided flag's lifetime (set by the hint ladder, kept by restart and restore, cleared by opening a
  level) specified? [Clarifications: Aided flag; FR-R03G0908-008; Edge Cases]

## Migration and the digest

- [x] CHK019 Is the only migration step (1 → 2) justified and its defaults (last opened level or pw-001, default
  settings, no kept solutions, no tick) stated? [US2; Assumptions; research D5]
- [x] CHK020 Are newer and damaged saves assigned to the shell's recoverable message with Reset, nothing overwritten?
  [US2; Edge Cases]
- [x] CHK021 Is the digest's coverage stated, including what it excludes (tick, presentation)? [FR-R03G0908-004;
  research D7]
- [x] CHK022 Is the digest domain fixed (`r03-g09.polar-waveglass.v2`)? [Clarifications; contracts/persistence.md]
- [x] CHK023 Is the schema 1 example's owner fixed (R03-G09-10, not this feature)? [Session Q4; Exit gates]

## Kept solutions, replay and watching

- [x] CHK024 Are the keep rule and the trace content (effective steps since the last restart, then the solving
  commit; failed commits not traced) stated? [FR-R03G0908-005; US3; research D2]
- [x] CHK025 Are the replay check and the drop rule (≤ 64 actions, every action accepted, ends solved; drop and count)
  stated, with a real counterexample? [FR-R03G0908-006; Counterexamples 3]
- [x] CHK026 Is the honest bound (≤ 15 actions in this catalog) consistent with the general bound (64)? [Key
  Entities; research D2]
- [x] CHK027 Is watching specified (start, step, stop; play actions refused while watching; past the end refused)?
  [FR-R03G0908-007; SC-R03G0908-007; plan.md §Fail-closed paths]

## Shared lift L1 and the size limit

- [x] CHK028 Is L1's contract stated (no ring → moves 0; else moves ≥ Σ distances and an even excess, or an odd one
  through a ring of odd size c with excess ≥ c − 2·distance; false on bad input)? [research D1;
  contracts/persistence.md]
- [x] CHK029 Is the no-change proof for Phase Prism stated as its unchanged play-restore, save and experience-core
  suites, bytes, digests and package manifest? [Spec §Shared pieces, §Exit gates; quickstart.md step 2]
- [x] CHK030 Is the size limit's decision justified with a number (52,775 bytes of kept solutions against 65,536) and
  required to be measured? [Session Q5; research D8; SC-R03G0908-006]

## UX clarity and accessibility

- [x] CHK031 Is the restored presentation specified (no selection, no pending step, first view, ladder 0, no
  celebration)? [Session Q2]
- [x] CHK032 Is the corrupt-save message's owner (the shell) and its only action (Reset) stated, with no game-specific
  text to localise? [US2; Edge Cases]

## GLSL portability, determinism and memory

- [x] CHK033 Is it stated that no shader changes and that stills come from the R03-G09-05 lit drawing? [plan.md
  §Technical Context; research D10]
- [x] CHK034 Are the stills' conditions fixed (390 × 844, highest tier, first view, frame time 0, clues off) and their
  tolerance across runtimes (2/255)? [Session Q2; SC-R03G0908-008]
- [x] CHK035 Is determinism stated (no clock, random source or network; integers, booleans and `null` only in save
  and digest)? [plan.md §Constraints, §Numeric stability]
- [x] CHK036 Is a memory bound stated? [plan.md §Memory budget]

## Licensing, originality, paid content, privacy and no ads

- [x] CHK037 Is the rejection-as-duplicate condition stated? [Spec §Rejection as a duplicate]
- [x] CHK038 Is entitlement stated as the shared purchase controller only, with no store call in the game? [Spec
  canonical override; Constitution check III]
- [x] CHK039 Is the privacy audit's scope (Core, Scene, Experience) and its seeded failure required? [FR-R03G0908-010;
  research D9]
- [x] CHK040 Is offline completion stated with a measurable bound (100 of 100 witnesses solve and reconcile with no
  network)? [SC-R03G0908-004; FR-R03G0908-009; research D10]

## Testing and evidence

- [x] CHK041 Does every success criterion name its command and run-check? [plan.md §Compile and test plan;
  quickstart.md]
- [x] CHK042 Are device-only checks tagged for after ImplementationLock-100? [quickstart.md step 5; Constitution V]

## Notes

- `/speckit-implement` reads this file's state; it does not change the markers.
- Corrected at checklist: spec §Proposed files and §Shared pieces now name L1 (CHK005).
