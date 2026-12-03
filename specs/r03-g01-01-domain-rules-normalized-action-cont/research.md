# Research: R03-G01-01 — Harmonic Helix domain rules

## 0. Read-only audit (2026-12-03; signatures verified)

- **`PuzzleRules`** declares `State: Hashable & Codable & Sendable`, `Move: Hashable & Codable & Sendable`, `rulesID`,
  `moves(in:)`, `apply(_:to:) -> State?` and `isSolved(_:)`. `PuzzleValidator.certify(_:rules:)` uses it.
- **`HarmonicKernel.sum(_:tick:)`** returns a Q30 sum. Its ranges: amplitude ±32,768, frequency 0 … 1,024, phase
  0 … 65,535, tick ≥ 0.
- **`SegmentDistance.squared(point:segment:)`**, **`squared(_:_:)`**, **`bound(_:...)`** and **`verdict(...)`**: the
  last returns `inside`, `outside` or `uncertain`. `Segment3` coordinates are limited to 1,000,000.
- **`StableHash.sha256Hex`.**
- **`ExperiencesRound02`:** one Core target per game at path `<Game>/Core`, tests at `<Game>/CoreTests`, Swift Testing,
  and a CI host job with a name filter.

## Decisions

- **D1:** New package `Packages/ExperiencesRound03` (iOS 26, macOS 15), with `HarmonicHelixCore` depending on
  VisualCoreMath and VisualCoreSimulation only. No rendering dependency yet, so the host CI job needs no ANGLE
  stand-ins.
- **D2:** Level encoding is `JSONEncoder` with `.sortedKeys`, plus a trailing LF. The fingerprint is
  `StableHash.sha256Hex` of those bytes. Decoding re-validates.
- **D3:** Samples follow clarification 1. The x harmonics use the phase as given; dials and spin add to the phase
  modulo 65,536.
- **D4:** Ring and volume tests follow clarifications 3 and 4. The capsule axis is a `Segment3`, and a zero-length
  capsule axis is a point (sphere).
- **D5:** Actions and play follow clarification 5. Undo and redo use stacks of snapshots holding the dial steps, the
  moves spent and the status.
- **D6:** For the puzzle contract, State is the dial steps (`[Int]`), Move is `(dial, delta ±1)` listed for dial 0…n−1,
  first +1 then −1. The puzzle wraps a level.

## Implementation notes (2026-12-03)

- **N1 — The package scheme is `ExperiencesRound03`** (a package with one product gets no `-Package` scheme); the
  first simulator runs (`core-27`, `core-26`, exit 65) named the wrong scheme.
- **N2 — The play-state fingerprint excludes `lastTick`.** It covers the level fingerprint, steps, moves spent and
  status, so undo and redo restore the exact earlier fingerprint at any later tick (SC-R03G0101-005).
- **N3 — Canonical bytes are required on decode.** A stored level must equal its re-encoding byte for byte, else
  `.encoding("noncanonical")`; the stored form carries `schema` and `hold`.
- **N4 — Pins.** The 10 level fingerprints and 2 trace hashes were recorded from the first host run after two runs
  agreed; both trace hashes equal an independent Python port of the integer CORDIC, the rounding and the judge
  (agent A's model). A first fixture used frequency 2,048, outside the kernel's 0 … 1,024; it was redesigned.
- **N5 — Additive public API beyond the contract:** range constants on the level, memberwise initialisers for
  `HelixJudgement`, `HelixContact` and `HelixMove`, and `HarmonicHelixAction.tick`. Repeated dials on one harmonic add
  their phases.
