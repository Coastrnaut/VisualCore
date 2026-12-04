# Implement log: R03-G04-02 — Harmonic Archipelago solver, proof and replay

Amendments and decisions made during `/speckit-implement` and `/speckit-converge`, dated, with the evidence that
proves each one. Agents A–D drafted their files outside the working tree. The lead installed, ran and committed them.

## 2026-12-04

- **T-R03G0402-001 baseline:** nothing under `Packages` changed since e9f858816 (R03-G04-01 T-020). Its
  `baseline-host`, `host-core-r5` and `ci-local` runs stand, so no baseline run is repeated.
- **I1, the Helix import (agent A).** `HarmonicHelixSolver.swift` had no `import VisualCoreMath`, and forwarding to
  `RingTurns` needs one. The other Helix Core files already import the module, so no name is new. `host-adopt` passed
  with every pin unchanged.
- **I2, the evaluators' refactor (agent B).** The judge's per-bridge loop body moved, unchanged, into a private
  `bridgeTick(…, wantsContact:)`. The contact search runs only while no contact is known, as before. The pair check
  moved into a private `closePair`, which `firstCrossing` and `clearanceHolds` share. The R03-G04-01 judgement digest,
  trace hash and fingerprints are unchanged (`host-core`, 52 tests).
- **I3, the play-check budget (agent D).** The set actions change the witness target's changed controls n, and n
  can exceed the fewest moves, because the witness minimises tune distance first. A commit stays `blocked` only while a
  move remains. So the play check of a contrast needs n + 1 < budget, and `verify` needs n ≤ budget. The spec's
  "fewest moves + 1 ≤ budget" was off by one and named the wrong count. Second-pass clarifications 2 and 3, User Story
  4, SC-R03G0402-005 and tasks T-008 and T-010 now say this.
- **I4, ha-10-impossible (agent C).** The R03-G04-01 fixture ha-10-impossible is ha-01-span with only the
  `certifiedImpossible` flag set, and it solves at mode 0, step 0. The solver ignores the flag (spec §Edge Cases), so
  the test asserts `solved` and identity with ha-01-span: the solver exposes the flag as a defect. The `unsolvable`
  proof uses ha-s20, a small level whose stone no setting reaches. Its certificate has no solutions.
- **I5, the small-level size (lead).** The draft required at most 32 settings per small level, but ha-s16-chain has
  64. The bound is the agent's own limit, not a requirement (the spec allows up to 4,096), so it became 64.
