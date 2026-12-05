# Implement log: R03-G05-01 — Color Alchemy Spires

Amendments and decisions made during `/speckit-implement` and `/speckit-converge`, dated, with the evidence that
proves each one. Agents A–D drafted their files outside the working tree; the lead installed, ran and committed them.

## 2026-12-04

- **T-R03G0501-001 baseline:** `Packages/VisualCore` was last changed at 184e7ce0f (X-R03-G04's follow-through, a
  test and catalog fixture change). Its host-full run is `X-R03-G04.visualcore-host` (exit 0) on f4b8dc1dd, and the
  changed tests ran in `X-R03-G04.followthrough-catalog` (exit 0), so no baseline run is repeated.
- **I1, one move list (lead, before the agents started).** The contract nested the puzzle's `Move` in
  `ColorAlchemySpiresPuzzle`. The judgement digest (Field) walks the same moves as the puzzle, so the move type is
  `SpireMove` in `ColorAlchemySpiresField.swift`, with `ColorAlchemySpiresField.moves(_:)` and `apply(_:to:in:)`;
  the puzzle uses `typealias Move = SpireMove` and forwards to them. One move list serves both, and agent C does not
  depend on a type in agent B's tests.
  - Rejected: a second move enumeration in the Field (duplication the reuse ruling forbids).
- **I2, test helpers called as statics (lead, first host build).** Agent B's `fixedSpiresNeverDrawOnTheTray` called
  the static fixture helpers `board`, `plinth` and `fixed` from an instance test without `Self.`; the lead prefixed
  them. No assertion changed. Evidence: `R03-G05-01.host-core` exit 1 (compile), `host-core-b2` compiled.
- **I3, pins.** The 10 level fingerprints, the trace hash of the cas-judge win board, the cas-mix judgement digest
  (259 boards) and the replay chain of the 63-action script were printed by `host-core-b2` and `host-core-b3`, which
  agree line for line, and equal the values agent B's separate Python model predicted for the 12 it covered. They
  are pinned; `host-core-r2` exit 0 (42 tests in 4 suites).
- **I4, public additions beyond the contract (kept, documented).** `ColorAlchemySpiresPlay.judgement` (US3 AS1
  reports every beam's arrival hue), `Equatable` on the play, `canonicalText` on `SpireStatus` and `SpireBlock` (the
  state fingerprint's status text), `ColorAlchemySpiresPuzzle.isBoard(_:)` and `start`,
  `ColorAlchemySpiresField.digestLimit`, the level's range statics, `CaseIterable` on `SpireCellKind` and
  `BeamAxis`, and public initializers of `SpireConflict` and `SpireJudgement`. Each is used by the kernel or its
  tests, and `R03-G05-01.documented-api` passes.
- **I5, reading of "fixed spires that already conflict".** Only two neighbouring fixed spires with one kind at one
  height are refused (`r3-g05.fixed`). A fixed spire beside a starting plinth disc of the same kind is allowed, since
  the player can lift the plinth's disc (spec §Input schema: "two fixed spires that already conflict").
- **Converge round 1 (2026-12-04):** nothing appended. Checked: 12 FRs and 8 SCs against the code and the
  R03-G05-01 checks; validation order and reason codes (Level), `HueStep.adding` as the only hue arithmetic and
  `CellGrid` lines and pairs (Field), the FR-R03G0501-008 order and the cues of spec §Invalid action (Play), one move
  list for the puzzle and the digest (I1), and pins equal on the host and both simulators. No further lift: the
  snapshot undo and canonical JSON follow the same pattern as the four earlier kernels, and none of them shares a
  type that this kernel copies.
