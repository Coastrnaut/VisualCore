# Quickstart: R03-G20-02 validation

Every expected value below is a model prediction from spec §Model predictions (g2002 model, `python3 run_all.py`,
prediction digest `4a3e66fd…`); the tests that pin them are the only evidence. The one new pin, the replay digest,
read "RECORD" (printed and passing) until `host-core` and `host-core-r2` agreed; it is now pinned and compared. All
commands run from the repository root, each as a `run-check` of plan.md §Compile and test plan.

1. Lifts on the host: `timeout 540 swift test --package-path Packages/VisualCore --filter
   'BlockJudgementMemoTests|BinaryBlockSearchTests'` (`host-vc`) — synthetic 3 × 3 from `000|111|010`: work 701, 401
   judge runs (701 plain), 252 solutions, 351 certificate entries (0: 50, 1: 49), one toggle block 0 slot 2 opening;
   from `100|010|001` no toggle; budget 700 unfinished at work 700 (400 runs); 0 blocks work 1; two malformed starts
   nil; `variables(65)`; `budget(0)`.
2. API: `python3 scripts/check_public_api.py --update` (lead, once, with the lift sources), then
   `python3 scripts/check_public_api.py` (`api`) — 17 lines added, none removed;
   `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation`.
3. Time-Lock Labyrinth on the host: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   TimeLockLabyrinthCoreTests` (`host-core`, then `host-core-r2`, `host-core-r3`) — every R03-G20-01 test unchanged
   (20 pins), and:
   - fx-small solved in 3 toggles (g0 s3, g1 s0, g2 s2; target `0001|1000|0010`, `escaped:15`), 4 solutions, work
     6,151, 3,076 certificate entries (0: 19, 1: 3,053), contrast g0 s0 `caught:6:0`; 3,281 timeline runs;
   - locked 2 toggles (g0 s2, g2 s1), 4 solutions, work 43, 25 runs; trio 2 toggles, 16 solutions, work 91, 49 runs;
   - cx-swap and cx-hold unsolvable with 1- and 4-entry certificates proving 0;
   - cx-flag (fingerprint `e39f33b3…`; the model's `c73ff271…` is its data with the flag false) solved in 1 toggle
     with `contradictsFlag` true and `verify` false; fx-b2's third toggle refused
     (`budgetExhausted`), `verify` false; tight's contrast g0 s0 `stranded`;
   - contrasts: solo g0 s1 `caught:3:0`, pair g0 s1 `stranded`, locked g0 s1 `caught:3:0`; sf-12 from `111` trivial
     with no contrast; solo from `101` trivial with contrast g0 s1 `caught:3:0`;
   - budgets: fx-small 1 / 6,150 undecided, 6,151 solved; trio 90 / 91; locked 42 / 43; cx-hold 6 / 7; cx-swap
     unsolvable at 1; wide `undecided(work: 100,000)` with 50,183 runs; no budget equals 4,000,000 on fx-small;
   - refusals: budgets 0 and 100,000,001, five non-board starts, budget 0 with a non-board start `.budget(0)`;
     `000|011|000` on locked is a board;
   - tampered fx-small certificates: `gap(entry: 5)`, `notSolved(entry: 3)`, `notViolated(entry: 41)`,
     `notViolated(entry: 0)`, entry 1 as a solution `.size`, domain sizes `.size`;
   - 20 seeded levels: 4 unsolvable (sf-02, sf-03, sf-06, sf-11), 4 unique (sf-17 … sf-20), 12 several;
     `PuzzleValidator` agrees on cx-after and sf-17 … sf-20;
   - replay: the 21-action list; digest `892356c3…` (equal to the model, pinned after two agreeing runs), action 5
     with slot 2 `8e59ec3c…`, empty list `b86cad6e…`; `lockedGate` on locked leaves the fingerprint unchanged.
4. Probe: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter LabyrinthSolverProbeTests`
   (`probe`) — prints `PROBE replay-digest <hex>`, `PROBE replay-digest-action5-slot2 <hex>`, `PROBE wide-100k-ms <n>`.
5. Pendulum Timeglass after the migration (after R03-G19-03's commits under `PendulumTimeglass/`; the base is the
   last of them, `d6da94db4` at install, `780f1dd91` at analyze): `git diff --exit-code --stat d6da94db4 --
   Packages/ExperiencesRound03/PendulumTimeglass/CoreTests` (`timeglass-diff`), the line check `python3
   scripts/compare_line_range.py d6da94db4
   Packages/ExperiencesRound03/PendulumTimeglass/Core/PendulumTimeglassSolver.swift 174 178` (`timeglass-lines-r2`),
   and `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   PendulumTimeglass` (`timeglass-unchanged`) — runs 721 / 41 / 7,841, every R03-G19-02 and R03-G19-03 pin.
6. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthCoreTests
   --only-testing PendulumTimeglassCoreTests --result-name r03-g20-02-core-27` (and `sim-26.5`, `r03-g20-02-core-26`);
   `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination
   sim-27.2 --action test --only-testing VisualCoreSimulationTests --result-name r03-g20-02-vc-27` (and `sim-26.5`).
7. Scans: `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline
   .build/r03g2002-tll-api.txt --update` (149 declarations, 0 undocumented), the type-check scans of plan.md rows 17
   and 18, the CI group c mirror (filter re-read from `.github/workflows/ci.yml`; about 368 … 383 s expected, a
   warning above 432 s, a group-d move past 459 s; measured 383.97 s at T-027), the reference
   chunks, the script tests, `docs`, then `catalog` last.
