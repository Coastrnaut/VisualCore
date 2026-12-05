# Implement log: R03-G06-02

- **I1 (2026-12-05, fixtures, analysis A1).** The R03-G06-01 counterexample levels were reached by widening
  `CounterexampleFixture` to internal; the members typed by the file's private `PlainLock` stay `fileprivate`. The
  unchanged suite (`host-core-fixtures`, 59 tests) ran before any new file was installed.
- **I2 (2026-12-05, slow literal).** The first `host-core` run failed to compile: one `#expect` over a modular
  literal could not be type-checked in reasonable time. A named `let` fixed it (`host-core-r1`, 81 tests). A scan of
  the package's tests with `-warn-long-expression-type-checking=150` then reported no expression in the new files.
- **I3 (2026-12-05, pins).** The replay digest of the 20-action script on gl-04-gear-against printed
  `2d9ce46f…df1bb5a` in `host-core-r2` and in a second host run of the replay suite; it was pinned after those two
  agreeing runs, and `host-core-r3`, `core-27` and `core-26` passed with it.
- **I4 (2026-12-05, exact counts).** Agents C and D derived every work count and certificate by hand or with a
  Python model outside the repository (gl-10-twelve: 13 nodes, 12 entries; cx-handedness: 5 nodes, 4 dead ends);
  the first host run confirmed every figure.
- **I5 (2026-12-05, public initializers).** `LockWitness` and `LockContrast` have public memberwise initializers
  beyond the contract's stored properties, as Color Alchemy Spires' witness types do; the tests build tampered
  witnesses with them, and the game package is outside the API baseline (analysis A4).
- **I6 (2026-12-05, checker independence).** `GradientLocksmithReplay` recomputes the free wheels, constraint count
  and decision depths itself and judges with `judge`, never the solver or `firstViolation` (research D6); the tests
  compare both tables on every level.

## Converge round 1 (2026-12-05)

All 12 functional requirements, 8 success criteria, 5 user stories, research decisions D1 … D11 and analysis
amendments A1 … A4 were assessed against the code and the `R03-G06-02.*` checks. The round-three copy check
(six-line windows shared by three or more games) found only declaration shapes in the solver (the result cases and
the certificate limit) and the level decode and save lines already present at R03-G06-01; no logic is copied, and
the game's replay loop is the shared `PuzzleReplay`. No gap was found, and nothing was appended to tasks.md.
