# Implement log: R03-G04-01 — Harmonic Archipelago

Amendments and decisions made during `/speckit-implement` and `/speckit-converge`, dated, with the evidence that
proves each one. Agents A–D drafted their files outside the working tree; the lead installed, ran and committed them.

## 2026-12-04

- **T-R03G0401-001 baseline:** `Packages/VisualCore` was last changed at 5abe0bf89 (R03-G03-10 T-029, T-030). Its
  host-full run on those sources is `X-R03-G03.visualcore-host` (exit 0, 2026-12-04), so no baseline run is repeated.
- **I1, two imports (agent D's finding).** Once the module's own `GridPoint` is deleted, two Ripple Clockwork files
  must import `VisualCoreMath` themselves, because neither did before:
  - `RippleClockwork/Core/RippleClockworkSolver.swift` gets `import VisualCoreMath`.
  - `RippleClockwork/CoreTests/RippleClockworkSolverTests.swift` gets the same one-line import. This is the only
    test-file edit of T-R03G0401-005, and it changes no assertion.
  - Rejected: a `typealias GridPoint` in the game module, which would add a name to the API baseline.
- **I2, public initializers (agent A).** `CourseSphere`, `CourseCapsule`, `CourseContact` and `CourseClosePair`
  have public memberwise initializers, which the contract implied but did not show.
- **I3, `StandingMode` decoding validates (agent A).** `init(from:)` refuses what `init?` refuses, so a decoded
  level cannot hold an invalid fixed mode. The stored keys are `amplitude`, `mode` and `phase`.
- **I4, exempt counts (agent A).** In `firstClose`, `exempt.start` and `exempt.end` count the segments skipped at
  each end of a polyline: segment i takes part when start ≤ i < count − end.
- **I5, puzzle moves and state (agent C).** These follow tasks.md T-R03G0401-013 and the contract rather than the
  shorter wording of clarification 7:
  - The moves are only the controls an island has. An island with one mode lists no mode moves, and an island with one
    step lists no phase moves.
  - The state is the full `ArchipelagoSettings`, one entry per island. The value of a fixed control is 0.
- **I6, cues (agent C):**
  - `shakeIsland` for an unknown control, an amount and both range reasons.
  - `lockIsland` for a fixed island; "fixed" is judged per control.
  - `flashBudget` when the budget is exhausted.
  - `none` for level ended, stale tick and nothing to undo or redo.
- **I7, commit precedence (agent C):** `certifiedImpossible` gives `failed(.impossible)`. Otherwise a solving setting
  gives `solved`, then no moves left gives `failed(.noMovesLeft)`, and anything else gives `blocked(reason)`.
- **I8, the judgement's contact and crossing types (agent B).** The contract's tuple `(bridge, volume)?` cannot be
  Equatable, and `CourseClosePair` holds only segment indices. So the judgement carries two small types instead:
  - `ArchipelagoContact` holds the bridge, segment and volume.
  - `ArchipelagoCrossing` holds the two bridges and their two segments.
- **I9, base-line rounding (agent B).** Each sample's base point is round((P·(M−k) + Q·k) / M), rounded half away from
  zero per axis, rather than P + round((Q − P)·k / M). Only this form gives a reversed bridge exactly the same samples.
  - A bridge with even fixed modes is mirror-exact only in real arithmetic, because the kernel's sines at mirrored
    phases may differ by rounding. The reversal test therefore allows 1 grid unit of z for such bridges.
- **I10, missed stone (agent B).** The reported stone is the first order that is not passed, or whose entry does not
  exceed the previous entry. When two stones share a segment, the later one is reported.
- **I11, install fixes (lead):**
  - `HarmonicArchipelagoField.joined(_:)` (integers joined with commas), which the digest line used but nobody had
    written, was added.
  - The stored-form literal of `HarmonicArchipelagoLevelTests` had `budget` before `bridges`. It now has the sorted
    order the canonical encoder writes.
  - Agent C's level helper now uses agent B's initializer (no `schema:` or `hold:` arguments).
- **I12, pins:** two host runs agreed on 10 level fingerprints, the trace hash of ha-08-wide and the judgement digest of
  ha-01-span. They were pinned on 2026-12-04, and `host-core` then passed 46 tests in 4 suites.
- **I13, convergence round 1:** converge found that FR-R03G0401-011 had no pinned value linking the replay across
  platforms, and appended T-R03G0401-022. The SHA-256 of the 64-action script's state fingerprints is now pinned, and
  it holds on the host, iOS 27.2 and iOS 26.5.
