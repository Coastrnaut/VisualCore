# Quickstart: R03-G19-02 validation

Every expected value below is a model prediction from spec §Model predictions; the tests that pin them are the only
evidence, and a value still reading "RECORD" prints and records an issue until two host runs agree.

1. Host: `swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests` — every test
   passes except the RECORD digest pin (exit 1 on that pin only): every R03-G19-01 test passes unchanged (16 hash
   pins — ten level fingerprints, two readout hashes, three judgement digests, the play-script chain — plus the
   explored count: 17 `checkPin` calls); the solver and replay suites pass with every value of spec §Model
   predictions.
2. Second and third host runs (`host-core-r2`, `host-core-r3`): the replay digest printed by the first two runs
   agrees (model `325b0a4e…`) and is pinned; then every test passes.
3. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PendulumTimeglassCoreTests
   --result-name r03-g19-02-core-27` (and `sim-26.5` with `r03-g19-02-core-26`) — the pinned digest holds on both.
4. Scenarios to see in the test output:
   - fx-small solved in 3 toggles (p1 s3, p2 s2, p2 s3; target `-|-|2|1,2`, `synced:11`), 1 solution, work 1,351,
     676 certificate entries, contrast p0 s0 `contact:8:0,1`; 721 timeline runs.
   - locked solved in 2 toggles (p0 s0, p2 s2; target `0,1|-|2`), 13 solutions, work 71.
   - quad solved in 1 toggle (p2 s0), 1,237 solutions, work 14,701, certificate 7,351 entries proving 1,237; 7,841
     timeline runs.
   - cx-swap and cx-repeat unsolvable with 10- and 4-entry certificates proving count 0.
   - cx-flag solved in 2 toggles with `contradictsFlag` true and `verify` false; cx-still contrast p0 s1 `unsynced`,
     and `trivial` with no contrast from `0|0`.
   - tight: witness 2 toggles, the play refuses the second (`budgetExhausted`), `verify` false.
   - budgets: fx-small `undecided(work: 1,350)` at 1,350 and solved at 1,351; quad 14,700 / 14,701; cx-swap 18 / 19;
     wide `undecided(work: 100,000)` at 100,000; budget 1 `undecided(work: 1)`.
   - refusals: budgets 0 and 100,000,001 (`.budget`), five non-board starts (`.start("board")`), budget 0 with a
     non-board start `.budget(0)`; `1|0|2` on locked is a board.
   - tampered fx-small certificates: `gap(entry: 5)`, `notSolved(entry: 1)`, `notViolated(entry: 4)`; a domain-size
     mismatch `.size`.
   - 20 seeded levels: 4 unsolvable, 2 unique (sf-01, sf-07), 14 with several solutions; `PuzzleValidator` agrees
     on fx-small, cx-after, sf-01 and sf-07.
5. `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PendulumTimeglass` and
   `python3 scripts/check_public_api.py` — documented, no VisualCore baseline change.
6. CI mirror: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter>'` (the
   group c filter of `round03-host-tests` in `.github/workflows/ci.yml`) — passes inside the 540 s limit.
