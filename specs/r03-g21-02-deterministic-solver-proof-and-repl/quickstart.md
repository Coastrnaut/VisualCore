# Quickstart: R03-G21-02 validation

Every expected value below is a model prediction from spec §Model predictions (g2102 model, `VC_REPO=<repo> python3
run_all.py` from a copy, prediction digest `f346dcd0…`); the tests that pin them are the only evidence. The one new
pin, the replay digest, read "RECORD" (printed and passing) until `host-core` and `host-core-r2` agreed; as installed
it holds `b552787b…` (the model's value) and is compared on every run. All commands run from the repository root,
each as a `run-check` of plan.md §Compile and test plan (argument lists only). As installed (2026-12-25) every value
below held on the first run (research §Tuning).

1. Lift on the host, in its install window (plan §Install windows): `timeout 540 swift test --package-path
   Packages/VisualCore --filter 'CheapestDialSearchUnitTests|CheapestDialSearchTests|BinaryBlockSearchTests'`
   (`host-vc`) — case A from `432`: work 131, 16 solutions, 105 entries (0: 80, 1: 9), best `032`, steps (0, −4);
   A-line `424` cost 3, 2 changed; B from `014` cost 0, no step; budgets 130 / 9 / 1 unfinished (best `032`, `014`,
   none); keep limit 10 certificate nil; `3,4,2,5` from `2310` work 104, 11 solutions, best `1310`; zero entries work
   1, 1 solution; four malformed dials nil with 0 judge calls; `budget(0)`, `variables(65)`, `keepLimit(-1)`; the
   sweep equal to the hand composition; both existing suites pass unchanged. As installed: 24 tests in 3 suites (the
   new suite's 11 with the existing 8 and 5), exit 0.
2. Lift guards: `python3 scripts/compare_line_range.py f47afd6f0
   Packages/VisualCore/Sources/VisualCoreSimulation/CheapestDialSearch.swift 45 82` (`dial-lines`); `git diff
   --exit-code --stat f47afd6f0 -- Packages/VisualCore/Tests/VisualCoreSimulationTests/CheapestDialSearchTests.swift
   Packages/VisualCore/Tests/VisualCoreSimulationTests/BinaryBlockSearchTests.swift` (`dial-tests-unchanged`).
3. API: `python3 scripts/check_public_api.py --update` (lead, once, with the lift sources; `git diff --numstat
   docs/api/visualcore-public-api.txt` shows this gate's 1 added line), then `python3 scripts/check_public_api.py`
   (`api`) — "public declarations: 6512" (R03-G16-04's lift line is already committed, `90691537f`), PASS (as
   installed: 6,513 baseline lines, the overload's line at 5,074);
   `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation`.
4. Phase Garden on the host: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   PhaseGardenCoreTests` (`host-core`, then `host-core-r2`, `host-core-r3`) — every R03-G21-01 test unchanged (26
   pins); as installed 114 tests in 8 suites (solver 27, replay 17, probe 3, R03-G21-01's 67 in 5), and:
   - fx-small solved in 3 edits (s1 f1, s3 f1, s5 f1; target `020202`, `synced:8`), 68 solutions, work 5,033, 3,775
     certificate entries (1: 3,707) proving 68, contrast s0 f0 `wilted:8:2`; the commit after witness and contrast
     `failedCommit:wilted:8:2`;
   - cx-cascade 2 edits (s0 f1, s1 f1), 1 solution, work 13, 9 entries; pair 2 edits, 2 solutions, work 40; trio 2
     edits, 3 solutions, work 337; quad 3 edits, 9 solutions, work 781; locked 1 edit (s0 calm, target `02102`), 16
     solutions, work 25; tight 1 edit (s2 calm), 5 solutions, work 40, contrast s0 calm `unsynced`;
   - cx-wilt and cx-late unsolvable (work 4 and 13) with 3- and 9-entry certificates proving 0;
   - cx-flag (`23528a0f…`) solved in 2 edits with `contradictsFlag` true, play `impossible`, `verify` false; fx-b2
     (`d36bdda3…`) refused at its third edit (`budgetExhausted`), `verify` false; cx-line (`b3c0ab02…`) 1 edit (s0
     calm, target `0012`, `synced:7`), 45 solutions, work 341, contrast s0 f0 `wilted:7:0`, while line rows would
     keep `2011` (2 edits);
   - trivial: tight from `011` (contrast s0 f1 `wilted:7:1`, skipping `111` `synced:4`), from `100` (s0 calm
     `unsynced`); locked from `02102` (s0 f0 `wilted:1:0`); sf-06 skips s0 f0 (contrast s0 f1 `wilted:3:0`);
   - budgets: fx-small 1 / 5,032 undecided, 5,033 solved; quad 780 / 781; trio 336 / 337; cx-late 12 undecided, 13
     unsolvable; cx-wilt 3 / 4; wide `undecided(work: 20,000)` with 2,480 solutions met and best `00000001`; no
     budget equals 500,000 on fx-small (work 5,033); `defaultBudget` ≥ 488,281;
   - refusals: budgets 0 and 100,000,001; five non-board starts (fx-small with 5 values, with 7, with a value 4,
     with −1; locked with s1 changed); budget 0 with a non-board start `.budget(0)`; `02300` on locked accepted;
   - one decision per loop slot: variables = free slots (1 … 6 on the 24, 8 on wide), work ≤ Σ (n + 1)^k; equal on
     14 of the 24 (quad 781, cx-line 341) is model-only, derived from the model table and confirmed by the test;
   - tampered fx-small certificates: `gap(entry: 5)`, `notSolved(entry: 3)`, `notViolated(entry: 170)`,
     `notViolated(entry: 0)`, entry 252 as a solution `.size`, domain sizes 5 `.size`;
   - 12 seeded levels: 3 unsolvable (sf-03, sf-04, sf-05), 3 unique (sf-01, sf-10, sf-12), 6 several;
     `PuzzleValidator` agrees on cx-cascade, sf-01, sf-10, sf-12 (explored 9, 7, 4, 7);
   - replay: the 22-action list; digest `b552787b…` (model; pinned as installed after two agreeing runs), action 5
     with `f2` `8af9bbfa…`, empty list `c72331ba…`; `lockedSlot` on locked (s1 f0 at tick 0, cue `lockSlot`) leaves
     the fingerprint unchanged.
5. Probe: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSolverProbeTests`
   (`probe`) — `PROBE replay-digest <hex>`, `PROBE replay-digest-action5-f2 <hex>`, `PROBE replay-digest-empty <hex>`,
   `PROBE fx-small-ms <n>`, `PROBE wide-20k-ms <n>`, `PROBE wide-20k-work 20000`. As installed: the three digests
   equal the model's, `fx-small-ms 581`, `wide-20k-ms 12540` (a loaded machine), `wide-20k-work 20000`.
6. Guards: `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' --
   Packages/ExperiencesRound03/PhaseGarden/CoreTests/PhaseGardenReplayTests.swift` (`pin-set`, lists the file and
   exits 0 once pinned); `git grep --no-index -L BlockJudgementMemo --
   Packages/ExperiencesRound03/PhaseGarden/Core/PhaseGardenSolver.swift` (`no-judgement-memo`, exit 0 with the file
   listed); `g2101-unchanged` (plan row 16, the ten R03-G21-01 files at `9f8ebf63c`). Not `grep -L`, which exits 1
   when it lists a file (plan §Absence checks).
7. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhaseGardenCoreTests --result-name
   r03-g21-02-core-27` (and `sim-26.5`, `r03-g21-02-core-26`); `python3 scripts/xcodebuild_package.py --package
   Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing
   VisualCoreSimulationTests --result-name r03-g21-02-vc-27` (and `sim-26.5`, `r03-g21-02-vc-26`). As installed:
   `core-27` and `core-26` 114 tests each, `vc-27` and `vc-26` 722 tests (79 suites) each, all exit 0.
8. Scans and closing checks: `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden
   --baseline .build/r03g2102-pg-api.txt --update` (142 declarations, 0 undocumented; as installed exit 0), the
   type-check scans of plan rows 20 and 9 (as installed exit 0), the group c mirror (filter re-read from
   `.github/workflows/ci.yml`, which as installed no longer names `ColorVaults`, moved to group d in `d8af791d7`;
   at most about 390 s by the measured Phase Garden bundle, less without `ColorVaults`; a warning above 432 s;
   `ci.yml` edited only past 459 s, by the group-d move of plan §CI group timing), the reference
   chunks, the script tests, `docs`, `ci-read`, then `catalog` last.
