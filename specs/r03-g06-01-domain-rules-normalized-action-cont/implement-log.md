# Implement log: R03-G06-01 — Gradient Locksmith domain rules

Notes taken during `/speckit-implement` (2026-12-05). Each one records a decision made while the tasks were carried
out, with its reason. None changes a requirement.

- **I1 — A gear chain of five links cannot be written.** Wheel 0 is fixed and a fixed wheel never drives, and a
  driver is always nearer the core (clarification 1), so six wheels give at most the chain 1 → 2 → 3 → 4 → 5 of four
  links. The "chain longer than 4 links" refusal of the input schema is therefore kept as a guard in the level's
  validation, and T-R03G0601-007 loads the four-link chain (`gl-08-long-chain`) instead of refusing a five-link one.
- **I2 — A hue of 12 is refused through decoding.** `HueStep` cannot hold 12, so the initializer can never receive
  one; the refusal is tested by decoding a stored level with a hue of 12.
- **I3 — Hold and schema are defaulted initializer parameters** (`hold: 8`, `schema: 1`), as in Color Alchemy
  Spires, so their refusals can be tested through the initializer; calls with the contract's signature are unchanged.
- **I4 — Pins.** The ten level fingerprints, the readout hash and judgement digest of `r03-g06-fx-small` and the
  replay chain of the play script were recorded by two agreeing host runs (`host-core`, `host-core-b2`) and agree
  with an independent Python model of the rules written before any Swift ran.
- **I5 — Moonlit Mechanism's train builds its drive tree once per call** (`driveTree(_:)`), with a precondition
  failure for parents that do not form a tree; `MoonlitMechanismLevel` already refuses such gears.
- **I6 — Convergence round 1 (T-023, T-024).** A copy check across the six round-three cores found Gradient
  Locksmith's id check identical to `CurriculumText.isSlug` and its canonical encoder identical to the private encoders
  of the five earlier games. The id check now forwards to `CurriculumText.isSlug`, and the encoder is lifted as
  `CanonicalJSON` (`encoder`, `data(_:)`) in VisualCoreSimulation. The 59 core tests pass with every pinned fingerprint
  unchanged, which shows the bytes are identical. The five earlier games keep their private encoders: forwarding them
  would change files of sealed gates and belongs to the next gate that touches each game.
- **I7 — Convergence round 2 (T-026).** The state fingerprint of every round-three play (sorted keys, unescaped
  slashes, no LF, SHA-256; the digest of no bytes if encoding fails) is lifted as `CanonicalJSON.fingerprint(_:)`, and
  Gradient Locksmith's state forwards to it with all pins unchanged. A getter that declares a local struct needs an
  explicit `return` (the first core run, `host-core-c2`, failed to compile; `host-core-c2b` passes).
- **I8 — Convergence round 3 (T-027).** The play's undo and redo lists are now the shared `SnapshotHistory` (record
  pushes and clears redo; undo and redo exchange the current snapshot). `ControlHistory` was not used: it is bounded,
  labelled and coalescing, and lives in VisualCoreScenes. The validation order still refuses an empty list before the
  history is asked, so its nil results never reach the play. The earlier games' plays keep their private lists for the
  same reason as I6.
