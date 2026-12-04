# Research: R03-G03-01 — Prism Symphony domain rules

## 0. Read-only audit (2026-12-03; signatures verified)

- **`PuzzleRules`**: `State: Hashable & Codable & Sendable`, `Move: Hashable & Codable & Sendable`, `rulesID`,
  `moves(in:)`, `apply(_:to:) -> State?`, `isSolved(_:)`; `PuzzleValidator.certify(_:rules:)` uses it.
- **`StableHash.sha256Hex(_: [UInt8])`** lives in `VisualCoreMath`.
- **No hue or chord kernel** exists in `Packages/VisualCore/Sources` (searched for Z_12, hue index and pitch-class
  names); `docs/api/visualcore-public-api.txt` is updated by `check_public_api.py --update`.
- **`Packages/ExperiencesRound03`** holds Harmonic Helix and Ripple Clockwork; each game's `ActionRejected` is a type
  of its own module, so a third one in `PrismSymphonyCore` does not clash.
- **CI:** `round03-host-tests` runs the round-three package (whole package, split into halves by filter since
  2026-12-01: the new tests join the half whose filter matches, checked at implement).

## Decisions

- **D1 Shared kernel.** `HueStep` (struct, `rawValue` 0 … 11) and `ChordKind` (enum, `String` raw values) in one file
  `VisualCoreMath/HueRing.swift`. *Rationale:* owner reuse ruling; ten later games share the state model. *Rejected:*
  `VisualCoreSimulation` (pure arithmetic belongs with `StableHash` and the math kernels); a generic ring size.
- **D2 Glyph code.** `glyph = (shape: rawValue / 3, marks: rawValue % 3 + 1)`; names "hue 0" … "hue 11" with the
  glyph spelled out ("triangle, two marks"); shapes circle, triangle, square, diamond. *Rejected:* colour names (no
  palette is fixed here; a palette is a renderer choice).
- **D3 Difference.** `difference(to:)` is the signed step from self to other in −5 … 6 (6 for the opposite step);
  `distance(to:)` its magnitude 0 … 6.
- **D4 Chord match.** `roots(sounding:)` returns the sorted roots r in 0 … 11 with the sorted set of
  `steps(root: r)` equal to the sorted input; an input that is not three distinct steps returns []. *Rejected:*
  interval vectors (cannot tell a fixed root).
- **D5 Target placement.** `PrismSymphonyCore` at `PrismSymphony/Core`, tests at `PrismSymphony/CoreTests`, depending
  on VisualCoreMath and VisualCoreSimulation only (R03-G02-01 D1).
- **D6 Encoding.** `JSONEncoder` with `.sortedKeys` plus a trailing LF; fingerprint `StableHash.sha256Hex`; decoding
  re-validates and requires canonical bytes (R03-G02-01 D2). Chord kinds encode by their raw names; an any-root
  junction encodes `root` as null.
- **D7 Play.** Undo and redo stacks of snapshots (indices, moves spent, status); the state fingerprint excludes
  `lastTick` (R03-G02-01 D6). Restart is undoable and clears redo.
- **D8 Puzzle.** State = `PrismSettings` (one index per prism; fixed prisms stay 0); moves: for each adjustable prism
  in level order, −1 then +1; `apply` wraps and never returns nil for a listed move. rulesID `r03-g03-prism-symphony`.
- **D9 Reason precedence.** First unsounded junction in order, else first conflict in the order of second-pass
  clarification 3.
