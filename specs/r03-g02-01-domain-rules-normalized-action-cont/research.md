# Research: R03-G02-01 — Ripple Clockwork domain rules

## 0. Read-only audit (2026-12-03; signatures verified)

- **`PuzzleRules`**: `State: Hashable & Codable & Sendable`, `Move: Hashable & Codable & Sendable`, `rulesID`,
  `moves(in:)`, `apply(_:to:) -> State?`, `isSolved(_:)`; `PuzzleValidator.certify(_:rules:)` uses it.
- **`HarmonicKernel.sum(_:tick:)`** returns a Q30 sum; amplitude ±32,768, frequency 0 … 1,024, phase 0 … 65,535,
  tick ≥ 0. Kernel frequency 128 · r for r ≤ 8 is ≤ 1,024; at sub-tick depth k ≤ 3 the frequency 128 · r / 2^k is a
  whole number (≥ 16).
- **`SegmentDistance.squared(_:_:)`**, **`squared(point:segment:)`**, **`bound(_:...)`**, **`verdict(distanceSquared:
  radius:bound:)`** → `inside | outside | uncertain`; `Segment3` throws beyond 1,000,000.
- **`Packages/ExperiencesRound03`** already holds Harmonic Helix (Core, Scene, Experience); its scheme with several
  products is `ExperiencesRound03-Package` (R03-G01-10).
- **CI:** `round03-host-tests` runs `swift test --package-path Packages/ExperiencesRound03` (whole package).

## Decisions

- **D1 Target placement.** `RippleClockworkCore` at path `RippleClockwork/Core`, tests at `RippleClockwork/CoreTests`,
  depending on VisualCoreMath and VisualCoreSimulation only. *Rationale:* Round 3 pattern (R03-G01-01). *Rejected:* a
  separate package per game (ADR-0009 D-06 keeps one package per round).
- **D2 Encoding.** `JSONEncoder` with `.sortedKeys` plus a trailing LF; fingerprint `StableHash.sha256Hex`; decoding
  re-validates and requires canonical bytes (R03-G01-01 N3). *Rejected:* a binary format (no gain at this size).
- **D3 Positions.** Clarification 1: per axis one kernel sum over gears; x uses phase + 16,384 (cosine), y and z the
  phase; z uses the lift V_i as amplitude. Sub-tick (k, j): frequency 128 · r / 2^k, tick 2^k · t + j.
  *Rejected:* computing cosine with a separate table (a second kernel).
- **D4 Volume test.** Second-pass clarification: S_k = ⌈10 · Σ (A_i + |V_i|) · r_i² / (524,288 · 4^k)⌉ + 1, k the
  smallest of 0 … 3 with S_k ≤ ⌊r_min / 4⌋ (else 3). Chord vs capsule axis with radius + S_k; `inside`/`uncertain`
  touch. Closing chord 511 → 0 included. *Rejected:* exact curve–capsule distance (no closed form in integers).
- **D5 Node test.** Exact `Int64` squared distance at ticks T_j … T_j + 4 (mod 512). *Rejected:* `SegmentDistance`
  for nodes (needless tolerance).
- **D6 Play.** Undo and redo stacks of snapshots (settings, moves spent, status); the state fingerprint excludes
  `lastTick` (R03-G01-01 N2). Restart is undoable and clears redo.
- **D7 Puzzle.** State = `ClockSettings` (dial steps, ratio indices); moves: for each control in level order (dials
  first, then ratio selectors), −1 then +1; `apply` returns nil for a ratio past an end. rulesID
  `r03-g02-ripple-clockwork`.
- **D8 Reason precedence.** First missed node (order, first failing hold tick), else first volume contact (tick,
  sub-tick, volume).
