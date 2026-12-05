# Implement log: R03-G05-02

- **I1 (2026-12-04, pins).** The replay digest of the 20-action script on cas-08-mixed printed
  `c428d11d…a261c6` in the interim replay-suite run and in `host-core`; it was pinned after those two agreeing runs,
  and `host-core-r2`, `host-core-r3`, `core-27` and `core-26` passed with it.
- **I2 (2026-12-04, exact counts).** Agent D derived by hand that cas-10-impossible costs 211 nodes with 106
  certificate entries (`undecided(work: 210)` at budget 210); the first host run confirmed every figure.
- **I3 (2026-12-04, noContrast).** From a level's own start, undoing the witness's last move is always accepted and
  never solves (it is one move nearer the start), so `noContrast` is shown from a solving start (`trivial`), as the
  replay tests do with cas-r-quiet. This agrees with clarification 6 and US4.
- **I4 (2026-12-04, cost note).** `pairHolds` reads `level.grid.pairs`, a computed list of at most 60 pairs, on each
  call; its documented cost is O(pairs + heights). The fixture runs take under 0.2 s per suite, so no cache was added
  (which would change R03-G05-01 code).

## Converge round 1 (2026-12-04)

All 12 functional requirements, 8 success criteria, 5 user stories, research decisions D1 … D11 and analysis
amendments A1 … A4 were assessed against the code and the `R03-G05-02.*` checks. No gap was found, and nothing was
appended to tasks.md.
