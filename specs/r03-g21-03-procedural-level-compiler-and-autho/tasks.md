# Tasks: R03-G21-03 — Phase Garden: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/lifts.md](contracts/lifts.md), [contracts/curriculum.md](contracts/curriculum.md),
[quickstart.md](quickstart.md), [checklists/curriculum.md](checklists/curriculum.md),
[checklists/requirements.md](checklists/requirements.md)

**Format**: `T-R03G2103-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A … I (§Ownership below).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G21-03 --name <check> [--timeout S] --
  <argv>`, with an argument list only (no `bash -c`, no `python3 -c`, no pipe, no redirection: run-check refuses
  them), relative paths only (never an absolute or scratchpad path in an argv) and a new name for every run. The names
  and argvs are plan.md §Run-checks, written out in full in the task that runs each. A planned name never takes a
  `-rN` suffix except a rerun after a failure or a change, which takes the next free `-rN` of its stem; the planned
  exceptions are `host-core-r2` (the second RECORD run) and `host-core-r3` (the run with the pin): a failed or
  disagreeing RECORD run is followed by `host-core-a2`, `-a3` … until two exit-0 runs on one tree print one digest,
  and reruns after the pin are `host-core-r4` …. Every run stays under 540 s: an argv that starts with `timeout 540`
  (or `env … timeout 540`) carries its own limit; every other check (`xcodebuild_package.py`, `release_check.py`, the
  Python checkers, `git`, `gh`) runs with run-check's `--timeout 540` before `--`, except `script-tests-a/b/c`, which
  take `--timeout 900`. After a run that timed out, `pgrep -fl xcodebuild` and `pgrep -fl "swift-build|swift-test"`
  are read before anything else starts. Elapsed times are read from the run-check records. Each task names its
  checks after "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line ("— Verified YYYY-MM-DD: …") cites
  the date, the check name and `exit=0`, and copies every count as the log prints it ("Test run with N tests in M
  suites", "public declarations: N; undocumented: M", a `PROBE` line). A failed check keeps its record and is named in
  the tick with its fix; the cited run is the first exit-0 run after the fix. No run-check, tick or ledger write while
  the script tests of this or another gate run.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths, since it otherwise commits the whole tree) and no trailers. The commits, in this order (plan §Order of work):
  - **The lift commit** (T-003 … T-009): `VCM/IndexPermutations.swift`, `VCMT/IndexPermutationsTests.swift`, the two
    adopter files `WW` and `NMR`, the three added lines of `docs/api/visualcore-public-api.txt`, the
    `Packages/VisualCore/README.md` paragraph (own hunk) and the ticks, together (lesson "API baseline with the source
    push"); pushed with its baseline lines after `python3 scripts/prepush_scan.py` passes, never before them; then the
    reference regression (T-010).
  - **The curriculum commit** (T-011 … T-044): the three Core sources, the six test files, the generated resource,
    the `Package.swift` resource line (own hunk only, from the saved one-hunk patch), the digest pin, research
    §Tuning, the recompile table as fixed, spec table changes (if any) and tasks.md, with explicit paths; made only
    after `pin`, `pin-set` and `host-core-r3` exit 0 (no pushed commit holds "RECORD") and after `documented-decls`,
    `documented-api`, `type-check-scan`, `round03-curricula` and `api-baseline` on the working tree.
  - **The CI move commit** (T-046, only on the fallback): the dated `ci.yml` hunk alone.
  - **The evidence commit** (T-045 … T-047 ticks and their records) and **the docs commit** (T-049).
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes and no `ci` run of
    `main` is queued (never let pushes pile up behind a queued run).
- **Shared files:** `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml`,
  `Packages/ExperiencesRound03/Package.swift`, `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`
  and the two adopter files may hold other gates' committed changes or uncommitted hunks (at tasks time `README.md`
  holds another gate's 2 uncommitted hunks at lines 121 and 144; nothing else under these paths is uncommitted). Each
  is re-read at the install that touches it. Before a stage, read `git diff -- <file>` and stage only this gate's
  hunks (`git diff -U0 -- <file>` cut to the own hunk, then `git apply --cached --unidiff-zero`; `git diff --cached
  -- <file>` shows that hunk only); `README.md` is staged only as a blob (T-049, T-052): never `git add README.md`.
  `.build/`, `.build-typecheck/` and `.build/typecheck-vc` are git-ignored and never staged; other gates' untracked
  check records in `.autonomy/migration/checks/` are never staged here.
- **Install windows** (plan §Order of work 1, 3): an install is made only while `pgrep -fl xcodebuild` and `pgrep -fl
  "swift-build|swift-test"` print no repository run and no other gate's chain or script-test run is in progress; the
  check is repeated before each install. **The lift window** (T-007 … T-009) needs `git status --short
  Packages/VisualCore docs/api Packages/ExperiencesRound03/WavefrontWeaver Packages/ExperiencesRound03/NeonMosaicRoute`
  empty (`check_public_api.py --update` regenerates the whole baseline from the tree, so another gate's uncommitted
  lift would enter this diff); from the copy until the lift commit no other gate's run of `Packages/VisualCore` or
  `Packages/ExperiencesRound03` starts (each compiles VisualCoreMath). **Sealing runs** (`host-core-r3`, `pin`,
  `pin-set`, `core-27`, `core-26`, `ci-mirror-c`) run on a tree whose `git status --short Packages/ExperiencesRound03
  Packages/VisualCore docs/api` lists only this gate's paths (and the `Package.swift` resource hunk); every `swift
  test` or `swift build` of the package compiles the whole package and the VisualCore package it depends on, so an
  earlier run on a mixed tree names the foreign paths in its tick. Nothing is edited in the working tree while a run
  compiles it; agents draft in scratchpad copies.
- **Ownership** (plan §Project Structure, §Order of work; one writer per file; nine agents A … I of at most ten;
  agents never build, run `swift test`, run a run-check, commit or push):
  - Lead: `Packages/ExperiencesRound03/Package.swift` (the resource line), the bootstrap and generated resource
    `PG/Core/Resources/PhaseGardenCurriculum.json`, `PG/CoreTests/PhaseGardenProbeTests.swift` after its installation,
    the digest pin (`pinnedDigest`, one line of agent F's file, after installation), the `RecompileRange` table after
    `recompile-measure` (one table of agent I's file), tuning of `standardShapes` (narrowing only, never widening),
    `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`, `README.md`, `docs/automatedtesting.md`,
    `.github/workflows/ci.yml` (only on the CI fallback), the spec documents, every install, run, pin, tick and
    commit.
  - Agent A: `VCM/IndexPermutations.swift`, `VCMT/IndexPermutationsTests.swift`, and the adopter edits of `WW` and
    `NMR` (contract `lifts.md`; the plan-time scratch versions are the starting point).
  - Agent B: `PG/Core/PhaseGardenCurriculum.swift`.
  - Agent C: `PG/Core/PhaseGardenCurriculum+Authored.swift`.
  - Agent D: `PG/Core/PhaseGardenCompiler.swift`.
  - Agent E: `PG/CoreTests/PhaseGardenCompilerTests.swift`, with the test-side `enum GardenCompilerFixtures` (below).
  - Agent F: `PG/CoreTests/PhaseGardenCurriculumTests.swift` (with `ProofRange`) and
    `PG/CoreTests/PhaseGardenCurriculumPinSetTests.swift`.
  - Agent G: `PG/CoreTests/PhaseGardenOracleTests.swift`.
  - Agent H: `PG/CoreTests/PhaseGardenProbeTests.swift` (draft; the lead owns it from installation on).
  - Agent I: `PG/CoreTests/PhaseGardenRecompileTests.swift` (with `RecompileRange`).
  - An agent's ownership ends at installation (T-007 for A, T-033 for B … I); afterwards the lead edits the file.
- **Frozen name list** (T-002): before the agents start, the lead hands each the same list, each name with `static let`
  / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return type: the three lift lines of
  contract `lifts.md`; the 70 public declarations and the internal surface of contract `curriculum.md` (compiled at plan
  as stubs; the internal `finish(_:target:shape:band:seen:)` added at analyze A5); `ProofRange` (band, slots;
  `testDescription` "band b slots x…y"; the eight ranges of the contract) and F's `PhaseGardenCurriculumTests.stored`
  (the resource decoded once per process, `static let`, a `Result<PhaseGardenCurriculum, PhaseGardenCurriculumError>`),
  `pinnedDigest`, `modelDigest`, `proofRanges` and `checkDigestPin(_:pinned:model:)`; `RecompileRange` (band, authored,
  slots, attempts; `testDescription` "band b part <label>"; 14 cases) in I's file; agent E's `GardenCompilerFixtures`
  (`advanced(seed:draws:)` a fresh generator after n `next()` calls; `probeSeed(band:attempt:)` = `derive(0x2103 ^ (band
  + 1), attempt)`; `relabeled(_:relabeling:)` of a level; `smallGardens` (six committed fixtures with at most 4,096
  loops each, named in the file)), used by E only; and the committed helpers' call forms: `checkPin(_:_:_:)` (free
  function, `PhaseGardenTestFixtures.swift:38`, records an Issue on "RECORD"), `PhaseGardenFixtures.fxSmall()` (:58) and
  `.all()` (:139) (throwing `static func`s), `IndependentGarden.allLoops(_:)` (:246) and `.line(_:)` (:271),
  `BloomSolverFixtures.cxFlag()` (`PhaseGardenSolverTests.swift:67`), `plainCount(_:) -> Int` (:180),
  `plainReach(_:from:) -> [String: Int]` (:191).
- **Fixtures (every test deterministic-seeded):** recipes and manifests in code by plain initializer calls with typed
  array literals (no nested-closure literals); the standard seed 0x0000_d30d_11b5_683c (never changed after the pin);
  every draw from `SeededRandom` with seeds derived by `SeedDerivation` from the standard seed through the shared
  filler (level seed `derive(S, 20 · band + position)`, attempt `derive(levelSeed, k)`), from the authored seeds
  `derive(derive(S, 1000 + i), k)` (i = 2 · band + position), or from the probe seeds `derive(0x2103 ^ (b + 1), k)`
  (b 0-based, research D8); no clock or system random source in production code (test code reads a clock only to
  print seconds, never to assert). The committed R03-G21-01/02 fixtures `r03-g21-fx-small`, `cx-flag` and
  `PhaseGardenFixtures.all()`; no placeholder levels. Expected numbers come from the spec's tables and the model's
  `out.txt` (prediction digest 517c0d2a…): hard values are the first drafts (out.txt :150-154), the authored table
  (:139-148: search k, start, target, moves, budget, witness, contrast, work / certificate), the counterexamples
  (:156-163) and the per-band rejection counts of the catalog (:16-21); generated expectations are read from the
  stored resource, never re-derived from the model; the per-level model moves, the model catalog digest 4bc24892…,
  the idea use, the grounding table and the attempts per band are printed comparisons, never assertions. Draw counts
  are checked by generator equality with `advanced(seed:draws:)` (no counter in production code). Fixed pins go
  through `checkPin`; the digest pin follows the RECORD rule (research D9): `checkDigestPin` prints `PROBE
  curriculum-digest <value>` and `PROBE curriculum-model-digest equal|differ` and passes while "RECORD";
  `PhaseGardenCurriculumPinSetTests.noDigestIsRecord` fails while it reads "RECORD", so the RECORD runs skip that
  suite; the gate is never sealed with "RECORD".
- **Paths:** `PG` is `Packages/ExperiencesRound03/PhaseGarden`; `VCM` is `Packages/VisualCore/Sources/VisualCoreMath`;
  `VCMT` is `Packages/VisualCore/Tests/VisualCoreMathTests`; `WW` is
  `Packages/ExperiencesRound03/WavefrontWeaver/CoreTests/WavefrontWeaverCompilerTests.swift`; `NMR` is
  `Packages/ExperiencesRound03/NeonMosaicRoute/CoreTests/NeonMosaicRouteCurriculumTests.swift`.
- **Test time:** each test case at most 10 s serial by measurement or arithmetic, so under 30 s under the parallel
  runner (spec §Nonfunctional guardrails), and each new suite measured in the `ci-mirror-c` log (never asserted); the
  proofs and oracles by `ProofRange` (bands 0 … 3 whole, band 4 in four ranges of 5; research D6: at most 0.74 s
  serial); the byte-for-byte recompile by the 14 `RecompileRange` cases (research D7; measured at T-037 before the
  table is fixed, a case over 10 s split by slot or attempt range); the stored catalog decoded once per process; the
  whole `compile` only in `writeCurriculum` (behind `VC_WRITE_CURRICULUM=1`, the one case exempt from the 30 s rule,
  a tool run alone bounded by `timeout 540`; spec §Nonfunctional guardrails); the CI probe 100 attempts per band; the
  1,000-attempt grounding only under `VC_PROBE_FULL=1`, bands 4 and 5 (indices 3, 4) in two attempt ranges of 500
  (same seeds, counts summed); no soak or long replay; generation always bounded (8 repair rounds, at most 4,096
  counter loops per draft, the solver's 500,000-node budget, certificates 65,536, the shape's attempts ≤ 10,000).
  Test runs go in their own call (`run_in_background` when long), never with a trailing `&`.
- **Device and owner items:** none ([device] and [owner] are not used). Pure CPU logic and one data resource, with no
  view, shader, scene or purchase path (spec §Canonical overrides "Device-only items: none … Owner-only items: none");
  no device work before ImplementationLock-100 (CLAUDE.md rule 5); no signing, account or store step. Renders of
  these levels belong to the later R03-G21 scene features; device checks to the campaign after ImplementationLock-100.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public declaration; a plain `catch` (never `catch let … as T`) around typed-throws calls;
  loops or typed literals, not nested literals, for test tables; sets and dictionaries for membership and lookup only,
  every listed order defined (odometer, slot, index, sorted links); no e-mail- or UUID-shaped literal, absolute path
  or denylisted ProjectM name; test support only in the test target; lines at most 120 characters; LF; a header
  comment with the feature, task and FR ids.

## Lessons carried (applied up front)

- **The adopters proven inside the lift window** (R03-G19-04 T-006, analyze A15): `ww-unchanged` and
  `nmr-unchanged` run before the lift commit, so the commit carries their proof; the adopters' diff is only the
  removed private copy and its one call.
- **Cross-agent names before the build** (R03-G20-03 T-002, T-031): the frozen name list goes to every agent, and
  T-033 compares every cross-agent reference with its declaration before `build`.
- **The resource line before the first build** (R03-G20-03 analyze A3): `load()` names `Bundle.module`, which SwiftPM
  generates only for a target with resources, so the `{}` bootstrap and the `Package.swift` line enter the working
  tree before the first build (T-011).
- **No diagnostic failing run** (R03-G20-03 analyze A7): `build` → `probe-full` → tuning → `resource-write` →
  `recompile-measure` → `probe`; nothing that reads the stored catalog runs on the `{}` bootstrap (checklist F4).
- **Exact argvs:** `probe` is the CI mode, `probe-full` carries `VC_PROBE_FULL=1`, `resource-write`
  `VC_WRITE_CURRICULUM=1`; the RECORD runs skip the pin set (checklist F2).
- **Parallel-runner factor** (R03-G20-03 reconcile R9): a case 12.8 s serial ran 32 … 39 s under the parallel
  runner; every case here is sized to at most 10 s serial, and every printed `PROBE oracle-seconds` and `PROBE
  recompile … seconds` in the parallel host runs is read against 30 s.
- **The probe prints what it promises** (R03-G17-03 T-044): every field of plan §Probe lines in each `PROBE band`
  line, checked by a test that lists the fields.
- **Every rejection reason by stage** (R03-G17-03 T-045): reached by a named fixture or seeded draft, or a guard
  asserted absent over the sampled drafts and the catalog with its argument.
- **Every decoder check** (R03-G17-03 T-046): each of S1 … S13 has at least one tampered copy (30 in all), the digest
  recomputed except for the S13 tamper.
- **Idea gate before duplicate:** `pg-061`'s relabelings 102 and 210 are `untaught` in band 3 (index 2) and
  `duplicate` in band 4 (index 3).
- **One constant per bound:** the decoder and the tests read `PhaseGardenCompiler.maxRepairs` and
  `PhaseGardenCurriculumManifest.attemptBounds`.
- **Moves equal distances:** every entry asserts moveCount = the Hamming distance from start to target.
- **Counts as logs; indices** 0 … 4 in code and in the stored `band`, prose bands 1 … 5.
- **Text equals code before close** (T-050); README row "implemented, close pending" until `record` (T-049).
- **CI:** loops, not nested literals; no `catch let … as` on a typed-throws call; denylist strings out of shipped
  code; `#if DEBUG || VISUALCORE_AUTOMATION` for any test support in a library target (none planned); the API
  baseline lines go in the same push as the lift source.

## Phase 1: Setup

- [X] T-R03G2103-001 (lead) Baselines and the untouched core. Re-read before any install, by shell (named in the tick,
  not run-checks): `git diff --stat 72f34d60e HEAD -- PG VCM VCMT Packages/VisualCore/Sources/VisualCoreSimulation
  Packages/ExperiencesRound03/Package.swift WW NMR docs/api .github/workflows/ci.yml` empty (the last `PG/` commit is
  dc8dd48ea; `Package.swift` last changed by d1af1c0ca; `docs/api` and `VCM` by b7ab43820; `ci.yml` by 1c6db33e2);
  `docs/api/visualcore-public-api.txt` 6,523 lines (6,522 declarations plus the header) with no `IndexPermutations`
  line; `PhaseGardenCore` at `Package.swift:156-159` without resources (comment :155, test target :160-164);
  `Packages/VisualCore/README.md` "Two more (R03-G20-03)" paragraph at :668-672 and "## Spatial controls" at :674;
  `ci.yml` group c :315 / :316 (8 games with `PhaseGarden`), group e :332 / :333 (`PendulumTimeglass` alone, comment
  :329-331); README R03-G21 row at :132; the adopters' private copies at `WW:308-319` (call :330) and `NMR:204-221`
  (call :244), 31 and 25 `@Test` lines; no `"RECORD"` pin left in `PG/CoreTests` (`git grep -n '= "RECORD"'` empty); and
  that none of the new names (`IndexPermutations`, `IndexPermutationsTests`, `PhaseGardenCurriculum`,
  `PhaseGardenCurriculumError`, `PhaseGardenCompiler`, `PhaseGardenIdea`, `PhaseGardenBandShape`, `PhaseGardenRecipe`,
  `PhaseGardenCurriculumManifest`, `PhaseGardenCurriculumEntry`, `GardenSketch`, `BloomFacts`, `GardenDraft`,
  `EarliestSync`, `RecompileRange`, `GardenCompilerFixtures`, `PhaseGardenCompilerTests`, `PhaseGardenCurriculumTests`,
  `PhaseGardenCurriculumPinSetTests`, `PhaseGardenOracleTests`, `PhaseGardenProbeTests`, `PhaseGardenRecompileTests`)
  has a whole-word match under `Packages/` (`git grep -lw`; all absent at analyze, HEAD d8a2a9150; the five curriculum
  types carry the `PhaseGarden` prefix, analyze A3); `ProofRange` exists in `TimeLockLabyrinthCoreTests` only (a
  separate test module, kept). A changed value replaces the one here and is named in the tick. Expected: exit 0 each;
  `baseline` "Test run with 114 tests in 8 suites" (`R03-G21-02.host-core-r4`; no `PG/` commit since);
  `documented-decls-before` "public declarations: 142; undocumented: 0". Check: `--name baseline -- timeout 540 swift
  test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests`; `--name documented-decls-before
  --timeout 540 -- python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline
  .build/r03g2103-pg-api.txt --update`. Refs: FR-R03G2103-012, SC-R03G2103-008; plan §Run-checks `baseline`,
  `documented-decls-before`; checklist CHK077. — Verified 2026-12-26: shell re-reads at HEAD 69bf87168 all as listed (diff since 72f34d60e empty; api baseline 6,523 lines, no IndexPermutations; Package.swift :155-164; README :668/:674; ci.yml :315-316/:332-333; WW :308/:330, NMR :204/:244, 31 and 25 @Test; the two RECORD hits are comparisons, no pin; no new name under Packages; ProofRange only in TimeLockLabyrinthCoreTests); baseline exit=0 "Test run with 114 tests in 8 suites"; documented-decls-before exit=0 "public declarations: 142; undocumented: 0".
- [X] T-R03G2103-002 (lead) Model rerun and agent briefs. First the lead reruns the model from the repository root,
  `python3 -B .autonomy/private/lead-scripts/g2103/run_all.py` (a shell step, not a run-check; it prints to standard
  output and writes no file, `-B` keeping `__pycache__` out of the model directory; it runs from any directory; about
  52 s, 53.7 s at analyze in a scratch copy, where the docstring's "about 3 minutes" is stale), whose last line must
  read
  "prediction digest 517c0d2abad0d7067c8b2f14b241f425acffc12917f0183391d426bcefe4bc9b" and whose line "## catalog
  digest 4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9"; the output is compared line by line with
  `out.txt` (equal). Then the briefs: the frozen name list, the contracts, the model values each agent's tests need
  (copied from spec §Band shapes, §Authored levels, §Model predictions, §Counterexamples, research D1 … D11 and
  `out.txt`, never re-derived by an agent), the rules for every file and the scratchpad target paths; one hard value
  computed at tasks time with the model's `compiler.candidate` and re-checked here: authored recipe 0 (band 0,
  `gust`) at search index 0 instead of 34 gives an accepted level with ideas {gust, lock}, which the position-0 rule
  refuses (`recipe(index: 0, reason: "idea")`; the next such indices 9, 17, 23, 27, 33). Agents A … I start together
  after T-001. Expected: every cross-agent reference installed at T-007 and T-033 matches the list (mismatches fixed
  in place and listed in those ticks). Check: `host-vc` (T-007), `build` (T-033). Refs: FR-R03G2103-002,
  FR-R03G2103-004, FR-R03G2103-012; plan §Order of work; checklist CHK009, CHK029. — Verified 2026-12-26: model rerun by the lead (run_all.py, 53.5 s) byte-equal with out.txt, prediction digest 517c0d2a…, catalog digest 4bc24892…; shared brief and frozen names handed to agents A … I; cross-agent references confirmed by build-r2 exit=0 (one test-side fix, T-033) and host-vc exit=0 (T-007).

## Phase 2: Foundational — the VisualCoreMath lift L1 (its own install-and-commit window; blocks every story)

- [X] T-R03G2103-003 [P] (agent A) Tests first in `VCMT/IndexPermutationsTests.swift` (contract `lifts.md` §Tests, one
  `@Suite struct IndexPermutationsTests`, plain loops and explicit types): `allEqualsBruteForce` (`all(count: n)`
  equals an odometer brute force over 0 ..< n keeping the bijections, in ascending lexicographic order, for n = 0 … 6:
  1 + 1 + 2 + 6 + 24 + 120 + 720 = 874 orders; `all(count: 8)` has 40,320 orders, the identity first and the reversal
  last; `all(count:)` equals iterating `next(after:)` from the identity); `nextStepsMultisetsAndEnds` ([0, 0, 1, 2]
  steps through its 12 distinct orders ascending, then nil; [], [7], [3, 3, 3] and [1, 0] give nil);
  `refusesOutOfRangeCounts` (counts −1, 9, `Int.min`, `Int.max` give []; count 0 gives [[]]). Fixture: the literal
  lists above, no seed. Expected: fails to build until T-004, passes after (scratch: 3 of 3 in 0.036 s). Check:
  `host-vc` (T-007). Refs: FR-R03G2103-007, FR-R03G2103-012; research D1; contract `lifts.md` §Tests; checklist
  CHK031, CHK038. — Verified 2026-12-26: IndexPermutationsTests installed (3 tests: all(count:) against brute force n 0…8, all equals stepping next(after:), n 8 identity to reversal); host-vc exit=0 "Test run with 3 tests in 1 suite".
- [X] T-R03G2103-004 (agent A) `VCM/IndexPermutations.swift`: `public enum IndexPermutations` with `public static func
  all(count: Int) -> [[Int]]` and `public static func next(after values: [Int]) -> [Int]?` exactly per contract §L1
  (header comment naming R03-G21-03, FR-R03G2103-007, -012 and lift L1; the contract's `///` docs with range,
  determinism and cost; standard library only, no import; each declaration one line equal to its baseline line; no
  game word). Expected: T-003 passes. Check: `host-vc`, `documented-api-vc` (T-007). Refs: FR-R03G2103-012; contract
  `lifts.md` §L1; checklist CHK031. — Verified 2026-12-26: VCM/IndexPermutations.swift installed per contract lifts.md §L1 (public enum, all(count:) n ≤ 8, next(after:) with the >= / <= duplicate-safe comparisons of both copies); host-vc exit=0; documented-api-vc exit=0 PASS; type-check-scan-vc exit=0, no warning naming a lift file.
- [X] T-R03G2103-005 [P] (agent A) Adopter `WW`: the private `nextPermutation(_:) -> [Int]?` with its doc (:308-319)
  is removed; its one call (:330) becomes `while let next = IndexPermutations.next(after: permutation) {`; the file
  already imports VisualCoreMath (:45); its header gains one line naming R03-G21-03 T-R03G2103-005 (lift L1 adopted).
  No other line changes; the suite keeps its 31 tests. Expected: `ww-unchanged` passes with the same test count.
  Check: `ww-unchanged` (T-008). Refs: FR-R03G2103-012, SC-R03G2103-008; contract `lifts.md` §Adopters; checklist
  CHK034. — Verified 2026-12-26: WW diff only the removed private copy, the one call (IndexPermutations.next(after:)) and the header line; ww-unchanged exit=0 "Test run with 31 tests in 1 suite" (31 at T-001), no pin line in the diff.
- [X] T-R03G2103-006 [P] (agent A) Adopter `NMR`: the private `nextPermutation(_ values: inout [Int]) -> Bool` with its
  doc (:204-221) is removed; its one call (:244) becomes `if let next = IndexPermutations.next(after: hues) { hues =
  next } else { more = false }`; the file already imports VisualCoreMath (:36); a header line names R03-G21-03
  T-R03G2103-006. The removed copy returned false for fewer than 2 values and `next(after:)` gives nil for them, so the
  loop ends the same way (argued in the tick). The suite keeps its 25 tests. Expected: `nmr-unchanged` passes with
  the same test count. Check: `nmr-unchanged` (T-008). Refs: FR-R03G2103-012, SC-R03G2103-008; contract `lifts.md`
  §Adopters; checklist CHK034. `VCMT/TileArrangementsTests.swift:19` keeps its private oracle (plan A1, O1 of plan). — Verified 2026-12-26: NMR diff only the removed inout copy, the one call (if let next … else more = false, same end-of-loop behaviour) and the header line; nmr-unchanged exit=0 "Test run with 25 tests in 1 suite" (25 at T-001), no pin line.
- [X] T-R03G2103-007 (lead) Install the lift in its own window: `pgrep -fl xcodebuild` and `pgrep -fl
  "swift-build|swift-test"` print no repository run; `git status --short Packages/VisualCore docs/api
  Packages/ExperiencesRound03/WavefrontWeaver Packages/ExperiencesRound03/NeonMosaicRoute` is empty (else wait for the
  other gate's commit); re-read the baseline count (6,522 declarations in 6,523 lines since b7ab43820); compare A's
  references with the frozen list; scan A's four drafts for e-mail- or UUID-shaped literals, absolute paths, `catch
  let` and denylisted names; read `git diff` of `WW` and `NMR` after the copy (only the removed copy, the one call and
  the header line); copy the four files in together. Expected: exit 0 each; `host-vc` "Test run with 3 tests in 1
  suite"; `documented-api-vc` PASS (it subtracts the declarations of its own `--sources`, so it cannot see
  `IndexPermutations`; the evidence that the lift is documented is T-042's `documented-api` over Phase Garden, which
  uses it; analyze A14); no `-warn-long-expression-type-checking` warning naming one of the four files (read from the
  log). Check: `--name host-vc -- timeout 540 swift test --package-path Packages/VisualCore --filter
  IndexPermutationsTests`; `--name documented-api-vc --timeout 540 -- python3 scripts/check_documented_api.py
  --sources Packages/VisualCore/Sources/VisualCoreMath`; `--name type-check-scan-vc -- timeout 540 swift build
  --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100`. Refs: FR-R03G2103-012, SC-R03G2103-008; plan §Order of work 1; checklist
  CHK031, CHK033. — Verified 2026-12-26: no repository xcodebuild/swift run; the four paths clean before the copy; baseline 6,523 lines; A's names equal the frozen list; scan of the four drafts: no e-mail/UUID literal, absolute path, catch let or denylisted name; host-vc exit=0 (3 tests in 1 suite); documented-api-vc exit=0 PASS; type-check-scan-vc exit=0 with 0 long-expression warnings naming the files.
- [X] T-R03G2103-008 (lead) The two adopters, still inside the lift window (before its commit), each alone, one after
  the other. Expected: exit 0 each; `ww-unchanged` "Test run with 31 tests in 1 suite" and `nmr-unchanged` "Test run
  with 25 tests in 1 suite" (the `@Test` counts read at T-001 and the scratch runs of research D1; a different logged
  count is explained in the tick, never accepted silently). The adopted files' test counts and pins equal those of
  their bases (no pin line in the diff). A failure restores the saved original and retries (plan pre-mortem). Check:
  `--name ww-unchanged -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  WavefrontWeaverCompilerTests`; `--name nmr-unchanged -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter NeonMosaicRouteCurriculumTests`. Refs: FR-R03G2103-012, SC-R03G2103-008; plan
  §Run-checks `ww-unchanged`, `nmr-unchanged`; spec §Exit gates; checklist CHK034. — Verified 2026-12-26: ww-unchanged exit=0 "Test run with 31 tests in 1 suite"; nmr-unchanged exit=0 "Test run with 25 tests in 1 suite"; counts equal T-001's @Test counts.
- [X] T-R03G2103-009 (lead) Baseline lines, README and the lift commit: `python3 scripts/check_public_api.py --update`,
  the diff reviewed to exactly +3 / −0 lines (`VisualCoreMath | enum | public enum IndexPermutations`, `VisualCoreMath |
  func | public static func all(count: Int) -> [[Int]]`, `VisualCoreMath | func | public static func next(after values:
  [Int]) -> [Int]?`; the file 6,523 → 6,526 lines); `Packages/VisualCore/README.md` gains the contract's paragraph "One
  more (R03-G21-03): …" after the "Two more (R03-G20-03)" paragraph (:668-672) and before "## Spatial controls" (:674),
  placed by that text; then the whole `VisualCoreMathTests` target; then the lift commit (§Commits) and its push after
  `prepush_scan.py`. Expected: exit 0 each; `api-lift` "public declarations: 6525; undocumented: 0" and PASS (6,522 +
  3); `host-vc-math` the whole target passes with no failure in either framework (the target mixes XCTest and Swift
  Testing: both summary lines are copied from the log, with `IndexPermutationsTests` and `TileArrangementsTests` listed
  as passed; no count derived in advance; printed beside `R03-G20-03.host-vc-math`, "512 tests in 67 suites", since no
  VisualCore commit followed b7ab43820; analyze A15). Check: `--name api-lift --timeout 540 -- python3
  scripts/check_public_api.py`; `--name host-vc-math -- timeout 540 swift test --package-path Packages/VisualCore
  --filter VisualCoreMathTests`. Refs: FR-R03G2103-012, SC-R03G2103-008; contract `lifts.md` (baseline lines, README
  paragraph); plan §Run-checks `api-lift`, `host-vc-math`; checklist CHK032, CHK033, CHK036; CLAUDE.md rule 13. — Verified 2026-12-26: check_public_api.py --update diff exactly +3/-0 (enum IndexPermutations, all(count:), next(after:)), file 6,523 → 6,526 lines; VisualCore README paragraph "One more (R03-G21-03)" placed after "Two more (R03-G20-03)" and before "## Spatial controls"; api-lift exit=0 "public declarations: 6525; undocumented: 0" PASS; host-vc-math exit=0 "Test run with 515 tests in 68 suites" (512 in 67 at R03-G20-03 + 3 in 1; XCTest lines "Executed 0 tests, with 0 failures"), IndexPermutationsTests and TileArrangementsTests passed; lift commit pushed after prepush_scan.
- [X] T-R03G2103-010 (lead) The seven-step ProjectM reference regression in two chunks (VisualCoreMath changed;
  CLAUDE.md rule 13), each alone, in the foreground, after the lift commit. Expected: exit 0 each (3 of 3 and 4 of 4
  steps). Check: `--name reference-1 --timeout 540 -- python3 scripts/release_check.py --only
  reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`; `--name reference-2 --timeout 540 --
  python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26
  projectm-reference-ios27 projectm-reference-ios26`. Refs: SC-R03G2103-008; plan Constitution II-a; checklist CHK037. — Verified 2026-12-26: after lift commit 4b62b10b8, each alone in the foreground: reference-1 exit=0 "PASS: 3/3 steps passed"; reference-2 exit=0 "PASS: 4/4 steps passed".

## Phase 3: Foundational — resource bootstrap and package line (lead, working tree only; blocks every install)

- [X] T-R03G2103-011 (lead) After the lift commit (T-009; analyze A16, so the lift-window runs compile no uncommitted
  Phase Garden hunk), `PG/Core/Resources/PhaseGardenCurriculum.json` holds `{}` in the working tree only (replaced by
  T-036's generated file, committed only in the curriculum commit), and `Package.swift`'s `PhaseGardenCore` (:156-159 at
  HEAD; re-read) gains `resources: [.copy("Resources/PhaseGardenCurriculum.json")]` as `WavefrontWeaverCore` (:221) has
  (contract `curriculum.md` §Package; the `path:` line gains a trailing comma); no product, target or test target added.
  The hunk is saved as a one-hunk patch for the curriculum commit (`git apply --cached`; `git diff --cached` shows that
  hunk only). Both enter the working tree before T-033's first build, since `load()` names `Bundle.module`, which
  SwiftPM generates only for a target with resources. Expected: the package builds and `load()` reads `Bundle.module`
  (the bootstrap gives `resource`, the generated file the catalog). Check: `build` (T-033), `host-core-r3` (T-041).
  Refs: FR-R03G2103-010, SC-R03G2103-004; plan §Order of work 3; checklist CHK071. — Verified 2026-12-26: PhaseGardenCurriculum.json bootstrap {} in the working tree after lift commit 4b62b10b8, Package.swift PhaseGardenCore gains resources [.copy("Resources/PhaseGardenCurriculum.json")] (one hunk, path line with trailing comma); build-r2 exit=0; load() via bundle .module read by pin exit=0 and host-core-r3 exit=0.

## Phase 4: User Story 1 — a complete, ordered catalog of 100 gardens (P1) 🎯 MVP

- [X] T-R03G2103-012 [P] [US1] (agent E) Tests first in `PG/CoreTests/PhaseGardenCompilerTests.swift`, part 1, with
  `enum GardenCompilerFixtures` (frozen list):
  - **Fast judgement (research D2).** `run(_:values:horizon:)` / `judge` equal `PhaseGardenRun.physicalJudge` on every
    loop of the free slots of `smallGardens` (six committed fixtures, at most 4,096 loops each, through
    `IndependentGarden.allLoops`), judgement by judgement; `facts` (a lone bloom, a cascade bloom) equal those read
    from `PhaseGardenRun` ticks on the same loops; `aloneBlooms` and `loneCounts` on hand-checked cases.
  - **First drafts (hard model values, out.txt :150-154).** Position 2, attempt 0 of each band,
    `SeededRandom(seed: derive(derive(S, 20 · band + 2), 0))`: level seeds 199f72775067fc5e, 97390ee74c63d753,
    30d2cd91773d0734, aeec9cb5365c2045, df27914bda6a9430; band 0 periods [7, 5], phases [4, 2], no link, hold 0,
    draft loop [0, 0, 2], sync tick 3, no pre-lock, 10 draft draws, verdict `blocked`; band 1 periods [5, 6, 7], phases
    [0, 0, 0], hold 0, loop [0, 3, 3, 2], sync 5, 12 draft draws, verdict `ambiguous` after 13 draws; band 2 periods
    [8, 10, 8], phases [0, 2, 2], links (1, 0, 1), (2, 0, 1), hold 0, loop [2, 1, 1, 0, 2], sync 6, 17 draft draws,
    verdict `outOfBand` after 22 draws; bands 3 and 4 `blocked` before the draft after 16 and 17 draws. Draw counts by
    generator equality with `advanced(seed:draws:)`. A mismatch is traced to the first differing draw, never
    re-pinned.
  - **Generation.** Every draft lies inside its shape (flowers, loop, periods, links on distinct unused ordered pairs
    with nudge 1 … 3 sorted, hold, sync tick in range and feasible, pre-locks); the one-value ranges are drawn (band
    0's link count 0 consumes one draw); same seed, same draft.
  - **Counter (CHK011).** `earliest` gives T_min and the ties in odometer order equal to a plain enumeration of every
    loop through `IndependentGarden` on the first drafts and on `probeSeed(band:attempt:)` drafts (40 per band);
    `blocked` when a loop syncs below the loop length; `settle` draws the hidden loop among the ties, sets horizon
    T_min + hold, tightens every stamina to the hidden loop's lone counts and re-filters the ties.
  - **Walk level (research D3; CHK014).** `walkLevel` exists for every settled sampled draft (id "pg-walk", budget 40,
    horizon T_min + hold − 1 ≥ 2, start the hidden loop, not synced); `moves` and `applied` on it equal those on the
    level at the stored horizon.
  Expected: fails to build until T-013, passes after. Check: `build`, `host-core-r3`. Refs: FR-R03G2103-002,
  FR-R03G2103-003, FR-R03G2103-004, SC-R03G2103-002; research D2, D3, D4; checklist CHK009 … CHK015. — Verified 2026-12-26: PhaseGardenCompilerTests.swift installed (agent E); one fix in checkCounter: a draft whose every loop syncs inside a horizon below the loop length has no carrier level, now asserted blocked with no draw (band 3 k 10, band 4 k 19, 23); host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-013 [US1] (agent D) `PG/Core/PhaseGardenCompiler.swift`, part 1 (contract internal surface):
  `workBudget` (`PhaseGardenSolver.defaultBudget`, 500,000), `maxRepairs` 8, the idea constants, `walkID` "pg-walk",
  `authoredSeedBase` 1,000, `probeSeedBase` 0x2103; `GardenSketch`, `BloomFacts`, `judge`, `facts`, `run`,
  `aloneBlooms`, `loneCounts`, `GardenDraft`, `draft(_:random:)` in the normative draw order of FR-R03G2103-004
  (periods, link count, per link a pair index over the unused ordered pairs ascending and a nudge, hold, draft loop,
  sync tick among the feasible ticks ascending, phase combination among that tick's syncing combinations in odometer
  order, pre-locked slots; every range drawn even with one value), `EarliestSync`, `earliest`, `Settled`, `settle`,
  `build`, `walkLevel`, `rebuilt`. `///` docs with range, cost and determinism. Expected: T-012 passes. Check:
  `build`, `host-core-r3`, `documented-decls`. Refs: FR-R03G2103-002, FR-R03G2103-004, FR-R03G2103-012; research D2,
  D3, D4. — Verified 2026-12-26: PhaseGardenCompiler.swift part 1 installed (agent D), build-r2 exit=0; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-014 [P] [US1] (agent F) Tests first in `PG/CoreTests/PhaseGardenCurriculumTests.swift`, part 1:
  `stored` (the resource decoded once per process); the standard manifest (id "phase-garden", seed
  0x0000_d30d_11b5_683c, the five shapes equal to spec §Band shapes field by field, 10 recipes with search indices 34,
  4, 26, 0, 11, 41, 72, 634, 166, 921); the catalog holds 100 entries, 20 per band in band order, ids `pg-001` …
  `pg-100` (`CurriculumText.levelID(prefix: "pg", index:)`), `band` = index / 20, world = index / 10 + 1, tier = world,
  `authored` exactly at index mod 20 < 2, whose `slot` is 0 and 1 and whose `attempt` is the recipe's search index; the
  18 generated entries of each band carry `slot` values that are a permutation of 2 … 19 (the filler position, never
  index mod 20: entries are stored in band order, analyze A1); n ≤ 3 on 100 of 100 and n = 3 in bands 1 … 4 (indices;
  prose 2 … 5); every level valid (`PhaseGardenLevel.decode` of its canonical bytes) and not flagged; every witness
  `PhaseGardenReplay.verify` true with moves ≤ budget = moves + slack; moveCount = the Hamming distance from start to
  target; the variety record from scope "r03-g21" with palettes dawn, meadow, lilac, amber, nightbloom and ranges
  petalGlow 0.8 … 1.2, ghostTrail 0.85 … 1.15, swayPace 0.9 … 1.1 (FR-R03G2103-011); `generatedMovesRise` (within each
  band the 18 generated move counts never decrease; the medians rise strictly; printed beside the model's 1, 2, 3, 4, 5;
  US1 AC2). Expected: fails until T-015 and T-036. Check: `pin`, `host-core-r3`. Refs: FR-R03G2103-001, FR-R03G2103-003,
  FR-R03G2103-011, SC-R03G2103-001, SC-R03G2103-006; checklist CHK001, CHK003, CHK047. — Verified 2026-12-26: PhaseGardenCurriculumTests.swift part 1 installed (agent F); host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-015 [US1] (agent B) `PG/Core/PhaseGardenCurriculum.swift`, part 1: `PhaseGardenIdea` (10 cases, one per
  line), `PhaseGardenBandShape`, `PhaseGardenRecipe`, `PhaseGardenCurriculumManifest` (statics `perBand` 20,
  `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64, `standard`; internal `keyID` "pg-key",
  `keyBudget` 40, `maxNameLength` 32, `attemptBounds` 1 … 10,000, `standardSeed`, `standardShapes` (spec §Band shapes)),
  `PhaseGardenCurriculumEntry`, `PhaseGardenCurriculum` (id, seed, entries, rejections; `schema` 1, `resourceName`
  "PhaseGardenCurriculum"; internal `idPrefix` "pg", `world(of:)`, `band(of:)`, `isAuthored(_:)`). Expected: T-014's
  manifest and shape cases pass. Check: `build`, `pin`, `documented-decls`. Refs: FR-R03G2103-001, FR-R03G2103-003,
  FR-R03G2103-011; data-model.md §PhaseGardenCore. — Verified 2026-12-26: PhaseGardenCurriculum.swift part 1 installed (agent B); host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites"; documented-decls exit=0 "public declarations: 212; undocumented: 0".
- [X] T-R03G2103-016 (lead; agent H drafts) `PG/CoreTests/PhaseGardenProbeTests.swift` (plan §Probe lines; research
  D8): `probe(band:)` parameterized over bands 0 … 4 in CI mode (100 attempts per band from `derive(0x2103 ^ (b + 1),
  k)` through `candidate`, no seen set, counts only; asserts that the attempts equal the sum of accepted and
  rejections, that every rejection reason is in the contract's named list and that no guard reason of T-031 appears;
  accepted counts printed, never asserted, since band index 4 accepts about 0.5 %; analyze A9); with
  `VC_PROBE_FULL=1` 1,000 attempts per band, band indices 3 and 4 in two attempt ranges of 500 (same seeds); one
  `PROBE band <b> mode ci|full part <x>…<y> attempts <a> accepted <n> rejections <reason>=<count>… moves <m>=<count>…
  rounds <r>=<count>… locks <l>=<count>… runs <counter runs> work-sum <s> work-max <w> seconds <t>` per case (seconds
  printed, never asserted); `probeListsEveryPromisedField` (every field name present in the line builder);
  `unfillableBandIsExhausted` (US5 AC2; analyze A6: the standard manifest with band index 0's attempts 1, every other
  field unchanged; the authored recipes need no attempt, and slot 2's attempt 0 is the first draft of T-012, `blocked`
  (out.txt :150), so `compile` throws `exhausted(band: 0, level: 2, rejections: ["blocked": 1])` and returns no
  partial catalog);
  `writeCurriculum` (returns at once without `VC_WRITE_CURRICULUM=1`; with it compiles the whole catalog through
  `compile(_:onBand:)`, writes the resource via `#filePath`, prints `PROBE compile band <b> seconds <t> attempts <a>
  runs <r> rejections …` per band, `PROBE curriculum-digest <hex>`, `PROBE curriculum-model-digest equal|differ`
  against the labelled model constant 4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9 (never a pin),
  one `PROBE curriculum-line <index> <line>` per entry and `PROBE resource-bytes <n>`). The full-mode counts are
  printed beside the model's table (accepted 248, 437, 123, 43, 5), never asserted. Expected: passes at T-034,
  T-036, T-038. Check: `probe`, `probe-full`, `resource-write`. Refs: FR-R03G2103-003, FR-R03G2103-009,
  FR-R03G2103-010, SC-R03G2103-002, SC-R03G2103-007; checklist CHK007, CHK056 … CHK059. — Verified 2026-12-26: PhaseGardenProbeTests.swift installed (agent H); probe exit=0 "Test run with 4 tests in 1 suite" (3.4 s); probe-full exit=0 (4 tests in 1 suite, 16.9 s).

## Phase 5: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G2103-017 [P] [US2] (agent F) Tests in `PhaseGardenCurriculumTests.swift`, part 2, and the pin set file:
  `pinnedDigest` "RECORD" read through `checkDigestPin(_:pinned:model:)` (research D9; as
  `TimeLockLabyrinthCurriculumTests.swift:322-331`: prints, compares only when not "RECORD", never records an Issue;
  never `checkPin`, which records an Issue on "RECORD"); `modelDigest` the labelled model constant 4bc24892…; the
  resource bytes equal `encoded()` of the decoded catalog (canonical JSON plus one LF; US2 AC2);
  `firstBandCompilesIdenticallyTwice` (`compileBand(standard, band: 0)` twice gives equal entries and equal encoded
  bytes; US2 AC1); `otherSeedChangesFirstBand` (analyze A2; the authored levels derive from the manifest seed, so with
  seed + 1 `compileBand(_, band: 0)` throws `recipe(index: 0, reason: "blocked")` (model at analyze: recipes 0 and 1
  both `blocked`); `compileSlot(seed + 1, band: 0, slot: 2, seen:)` with the `seenKeys(of:)` of the stored `pg-001` and
  `pg-002` accepts a level whose `seenKeys(of:)` differ from those of the stored entry whose `slot` is 2 (model: attempt
  8 against the standard attempt 5)); the stored digest equals `CurriculumText.catalogDigest` over "phase-garden" and
  the `digestLine`s (`<fingerprint> <moveCount> <target line>`); the variety record is outside the digest (changing one
  entry's variety leaves the digest equal). `PG/CoreTests/PhaseGardenCurriculumPinSetTests.swift`: `@Suite struct
  PhaseGardenCurriculumPinSetTests` with `noDigestIsRecord` (fails while `pinnedDigest` reads "RECORD"; checks 64
  lowercase hex digits; as `TimeLockLabyrinthCurriculumPinSetTests.swift:11-18`). Expected: passes after T-036 … T-040.
  Check: `host-core`, `host-core-r2`, `pin`, `pin-set`. Refs: FR-R03G2103-002, FR-R03G2103-010, SC-R03G2103-004;
  research D9; checklist CHK039 … CHK044. — Verified 2026-12-26: curriculum tests part 2 and PhaseGardenCurriculumPinSetTests installed; pin exit=0 "Test run with 19 tests in 1 suite"; pin-set exit=0 "Test run with 1 test in 1 suite".
- [X] T-R03G2103-018 [US2] (agent B) `PhaseGardenCurriculum.swift`, part 2: `digest` through
  `CurriculumText.catalogDigest` (internal `digestLine(_:)`), `encoded()` through `CurriculumDocument` and
  `CanonicalJSON` plus one LF (the stored fields of data-model.md §Stored resource; seed as 16 lowercase hex digits;
  `idea` and `note` absent when nil; no certificate), `StoredEdit`, `StoredContrast`, `StoredEntry`,
  `resourceBytes()`, `witness(_:)`, `load()` through `CurriculumText.resourceData(bundle: .module, name:)`. Expected:
  T-017's encoding cases pass. Check: `pin`, `host-core-r3`. Refs: FR-R03G2103-010; data-model.md §Stored resource. — Verified 2026-12-26: curriculum part 2 (digest, canonical text) installed; resource-write digest 4bc24892… equal to the model; host-core-a2/a3 print the same PROBE curriculum-digest.
- [X] T-R03G2103-019 [US2] (agent D) Compiler part 2: public `compile(_:)`, `compileBand(_:band:)`,
  `compileSlot(_:band:slot:seen:)`; internal `compile(_:onBand:)`, `compileDetailed(_:band:)`, `placed`,
  `finalEntries`, `entry`, `varieties(_:)` (`LevelVarietyPlanner.planCurriculum`, `varietySpec` scope "r03-g21" with
  the names of FR-R03G2103-011), level seed `derive(S, 20 · band + position)` and attempt seeds `derive(levelSeed, k)`
  through the shared `CurriculumBandFiller` (`fill`, `fillOne`) and `CurriculumBandAssembly` (`assemble`,
  `joinBands`); per band the 2 authored first, then 18 generated sorted by moves then "pg-key" fingerprint.
  Expected: T-017's compile cases pass. Check: `pin`, `host-core-r3`, `resource-write`. Refs: FR-R03G2103-002,
  FR-R03G2103-010, FR-R03G2103-011, FR-R03G2103-012. — Verified 2026-12-26: compiler part 2 (compile, compileBand, compileSlot) installed; resource-write exit=0 compiles 100 entries with attempts 58, 42, 116, 363, 5,341 and rejections equal to the model per band.
- [X] T-R03G2103-020 [P] [US2] (agent I) `PG/CoreTests/PhaseGardenRecompileTests.swift`: `RecompileRange` (band,
  authored, slots, attempts; `testDescription` "band b part <label>") with the 14 cases of contract `curriculum.md`
  §Fixtures (bands 0 … 2 whole through `compileBand`; band 3 {authored 0, slots 2…19} and {authored 1}; band 4 {authored
  0, slots 2…7}, {authored 1}, {8…9}, {10…14}, {15…16}, {17}, {18}, and slot 19 in two attempt ranges whose bounds are
  read from the stored entry's `attempt` at run time (model: accepted at attempt 1292; 0…645 and 646…1292));
  `rangeRecompilesByteForByte(range:)`: an authored part through `checkAuthored` with the band's stored earlier authored
  entries as the seen set; a slot part through `compileSlot` with the band's stored authored entries and stored
  generated entries of lower `slot` (keys and fingerprints through `seenKeys(of:)`); the attempt parts through
  `candidate` with seeds `derive(derive(S, 20 · band + position), k)`, the first range rejected throughout (reasons
  counted), the second ending at the stored attempt with the stored entry; each compares the recompiled entries'
  canonical bytes with the stored ones and prints `PROBE recompile band <b> part <label> slots <x>…<y> authored <i,…|->
  attempts <a> runs <r> seconds <t>`. A case's slot is a generation slot: its stored entry is the one whose `slot` field
  equals it (generated entries are stored in band order, so never found by index; analyze A1). Expected: passes after
  T-036; each case at most 10 s serial (T-037 measures). Check: `recompile-measure`, `host-core-r3`. Refs:
  FR-R03G2103-002, FR-R03G2103-009, FR-R03G2103-010, SC-R03G2103-004; research D7; checklist CHK053 … CHK055, CHK060. — Verified 2026-12-26: PhaseGardenRecompileTests.swift installed (agent I), table fixed at T-037 (16 cases); recompile-measure-r2 exit=0 "Test run with 2 tests in 1 suite", every case byte-equal and ≤ 9.6 s serial; runs printed "-" (no doubled counter run, lead decision).

## Phase 6: User Story 3 — each garden unique, reachable, proven and fair (P1)

- [X] T-R03G2103-021 [P] [US3] (agent E) Tests in `PhaseGardenCompilerTests.swift`, part 2:
  - **Repair (CHK017).** `probe` is settled at one tie, else ambiguous with the ties in odometer order; `repair` locks
    the free slot where `CurriculumDraw.competitor` differs that leaves the fewest ties, the lowest slot on a tie, while
    locks < the band's most and at least 2 free slots remain; `repaired` at most 8 rounds with the helper's order of
    refusals (rounds spent, competitor nil, repair nil, each `ambiguous`).
  - **Start and acceptance.** `started` through `PuzzleWalk.walk` on the walk level (one draw per step); `precheck`
    (Hamming distance outside the band's moves → `outOfBand`); `accept` through `CurriculumAcceptance.accept` after
    `PhaseGardenSolver.solve` in the helper's verdict order; `targetFails` through `accept` with a target that is not
    the solver's solution.
  - **Counterexamples (spec §Counterexamples; out.txt :156-163).** 1: `PhaseGardenFixtures.fxSmall()` has 68 syncing
    loops (sync ticks 7 and 8; first 002222, second 020022), and target 020202 is unique after locking slots 0, 2, 4
    (3 of 6). 2: band 0, level index 2, attempt 3: periods [6, 3], phases [2, 0], stamina [0, 0], hold 1, loop 3,
    horizon 4; seven loops sync at T_min 3 (001 010 011 012 100 101 102); hidden 012; locking slot 2 leaves 012 and
    102; band 0 allows one lock → `ambiguous`. 3a: level index 22, attempt 1: hidden 1332, locked [0, 3], walk s1=1,
    s1=2, start 1232, 1 move against band 1's moves 2 … 3 → `outOfBand`. 3b: probe band index 1 attempt 11
    (`probeSeed(band: 1, attempt: 11)`): hidden 3013, locked [1, 3], walk s0=0, s0=1, s0=3 returns to the hidden loop
    → `invalidLevel` (`startSolved`). 3c: `BloomSolverFixtures.cxFlag()` solves with count 1 (edits s0 f1, s1 f1)
    but is flagged → `unverified`; unflagged at budget 6 `verify` is true.
  - **Keys (L1; research D5).** `keyImage(level, relabeling:)` for every order of `IndexPermutations.all(count: n)`
    (2 or 6 images); links mapped and sorted, locked slots with mapped gusts ascending; `geometryKey` equal for
    `pg-061`'s level and its relabelings 102 and 210 (`relabeled(_:relabeling:)`), whose "pg-key" fingerprints differ
    and each of which has one solution; free-slot gusts, budget and id not keyed (changing them keeps the key).
  - **Pins unchanged.** The R03-G21-01/02 fingerprints and pins through `checkPin` (their suites run unchanged in the
    same target).
  Expected: fails to build until T-022. Check: `host-core-r3`. Refs: FR-R03G2103-004, FR-R03G2103-005,
  FR-R03G2103-006, FR-R03G2103-007, SC-R03G2103-002, SC-R03G2103-003, SC-R03G2103-007, SC-R03G2103-008; checklist
  CHK016 … CHK024. — Verified 2026-12-26: compiler tests part 2 installed; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-022 [US3] (agent D) Compiler part 3: `probe`, `repair`, `repaired` through the shared
  `CurriculumRepair.repaired` with `CurriculumDraw.competitor`, `started` (walk level, `PuzzleWalk.walk`), `precheck`,
  internal `accept(_:target:moves:slack:budget:)` and public `accept(_:target:moves:slack:)` through
  `CurriculumAcceptance.accept`, internal `finish(_:target:shape:band:seen:)` (precheck, accept, ideas → untaught, key
  or fingerprint in `seen` → duplicate, in the model's `finish` order, `compiler.py:264-302`; analyze A5), `KeyImage`,
  `keyImage(_:relabeling:)` over `IndexPermutations.all(count:)` (L1), public `geometryKey(_:)`
  (`CanonicalJSON.leastFingerprint`), `seenKeys(of:)`. Expected: T-021 passes. Check: `host-core-r3`,
  `documented-decls`. Refs: FR-R03G2103-004, FR-R03G2103-005, FR-R03G2103-007, FR-R03G2103-012; research D4, D5. — Verified 2026-12-26: compiler part 3 (probe, repair, repaired) installed; probe-full exit=0 with rounds and locks per band equal to the model.
- [X] T-R03G2103-023 [P] [US3] (agent F) Tests in `PhaseGardenCurriculumTests.swift`, part 3:
  `rangeIsUniqueAndProven(range:)` × 8 `ProofRange` cases (bands 0 … 3 whole; band 4 slots 0…4, 5…9, 10…14, 15…19):
  `PhaseGardenSolver.solve` gives `solved` with solution count 1 within `workBudget`, a certificate that
  `PhaseGardenReplay.verifyCertificate` re-checks to 1, target = stored target, moves = moveCount in the band's range, a
  contrast equal to the stored contrast, `verify` true, and the counter's tie count at the level's horizon equal to the
  solver's count (1); prints `PROBE oracle-seconds band <b> slots <x>…<y> proof <t> oracle -` (analyze A10); keys and
  "pg-key" fingerprints distinct over the 100 (FR-R03G2103-007); `ProofRange` (band, slots; `testDescription` "band b
  slots x…y"; a slot is a band-order position, index mod 20, analyze A1) is declared in this file. Expected: each case
  under 30 s (research D6: at most 0.44 s proof serial). Check: `pin`, `host-core-r3`. Refs: FR-R03G2103-005,
  FR-R03G2103-006, FR-R03G2103-007, SC-R03G2103-001, SC-R03G2103-002, SC-R03G2103-003; checklist CHK016, CHK020, CHK052. — Verified 2026-12-26: curriculum tests part 3 installed; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-024 [P] [US3] (agent G) `PG/CoreTests/PhaseGardenOracleTests.swift`:
  `plainOraclesAndCertifyAgree(range:)` × 8 `ProofRange` cases (F's `ProofRange` and `stored`): plain count 1 at the
  stored target (`BloomSolverFixtures.plainCount`), plain breadth-first depth from the start to the target =
  moveCount (`plainReach(_:from:)`), `PuzzleValidator.certify` with the `.goal` promise and depth = moves giving
  `.valid`, one solved state and shortest = moves under `FairnessBudget`; the explored-state maximum printed beside the
  model's (19, 64, 376, 1,909, 4,096); prints `PROBE oracle-seconds band <b> slots <x>…<y> proof - oracle <t>`.
  Expected: each case under 30 s (research D6: at most 0.74 s serial); the suite measured in the mirror log. Check:
  `host-core-r3`, `ci-mirror-c`. Refs: FR-R03G2103-006, SC-R03G2103-002; checklist CHK018, CHK021, CHK052. — Verified 2026-12-26: PhaseGardenOracleTests.swift installed (agent G, 8 proof ranges); host-core-a3 exit=0, oracle cases at most 21.7 s under the parallel runner.

## Phase 7: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G2103-025 [P] [US4] (agent F) Tests in `PhaseGardenCurriculumTests.swift`, part 4: the first 2 entries of
  each band are the authored recipes in order with their idea tags (gust, lock; trio, stamina; pollen, cascade; hold,
  endurance; octave, swarm) and their notes exactly as spec §Authored levels, each at most 80 characters; position 0
  uses the band's first idea and not its second, position 1 the second (FR-R03G2103-008); the authored values of
  out.txt :139-148 through `checkPin` (moves 1, 1, 2, 2, 3, 3, 4, 4, 5, 5; budgets 5, 5, 6, 6, 6, 6, 7, 7, 7, 7; the
  starts and targets, e.g. pg-001 start 022 target 222 and pg-061 start 2333021 target 2113111; the witnesses, e.g.
  pg-001 s0=2 and pg-061 s1=1 s2=1 s4=1 s5=1; the contrasts and their reasons, e.g. pg-001 s0=0 `wilted:3:0`; work and
  certificate 25 / 17 … from the same lines); every entry's ideas taught at or before its band (SC-R03G2103-005); idea
  use printed beside the model's counts (gust 98, lock 96, trio 80, stamina 65, pollen 60, cascade 52, hold 28,
  octave 20, swarm 5, endurance 3). Expected: passes after T-026, T-028 and T-036. Check: `pin`, `host-core-r3`.
  Refs: FR-R03G2103-008, SC-R03G2103-005; checklist CHK027, CHK028, CHK030, CHK068. — Verified 2026-12-26: curriculum tests part 4 (authored entries) installed; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-026 [P] [US4] (agent C) `PG/Core/PhaseGardenCurriculum+Authored.swift`: the internal
  `standardAuthored` (10 `PhaseGardenRecipe(band:position:idea:note:search:)` calls in index order with the spec's tags,
  notes and search indices 34, 4, 26, 0, 11, 41, 72, 634, 166, 921; one initializer call per recipe, typed array
  literal). The level itself is not stored in the recipe: `checkAuthored` builds it from the search index. Expected:
  T-025 and T-027's authored cases pass. Check: `host-core-r3`. Refs: FR-R03G2103-008; data-model.md (authored
  recipes); checklist CHK028, CHK029. — Verified 2026-12-26: PhaseGardenCurriculum+Authored.swift installed (agent C, ten recipes, search 34, 4, 26, 0, 11, 41, 72, 634, 166, 921; notes from spec §Authored levels); resource-write levels pg-001 … pg-100 equal to the model.
- [X] T-R03G2103-027 [P] [US4] (agent E) Tests in `PhaseGardenCompilerTests.swift`, part 3: `ideas(_:witness:)` per spec
  §Ideas (gust a witness value ≥ 1, lock a locked slot, trio ≥ 3 flowers, stamina a lone bloom in the target run, pollen
  a link, cascade a cascade bloom in the target run, hold ≥ 2, endurance some stamina ≥ 2, octave loop ≥ 8, swarm ≥ 3
  links) on the 10 authored levels (each includes its tag; position 0 lacks the band's second idea) and one constructed
  case per idea; `introduction(of:)` (gust, lock 0; trio, stamina 1; pollen, cascade 2; hold, endurance 3; octave, swarm
  4) and `isTaught(_:band:)` through `CurriculumIdeas.isTaught`; `checkAuthored` accepts the 10 standard recipes; recipe
  0 at search 0 (model: ideas {gust, lock}) is refused `recipe(index: 0, reason: "idea")`; `pg-061`'s relabelings 102
  and 210 (one key, new fingerprints, one solution each) refused through `finish` as `untaught` in band index 2 (shape
  of band index 2, empty seen set) and `duplicate` in band index 3 (seen set the stored `pg-061`'s `seenKeys(of:)`;
  SC-R03G2103-003; analyze A5); a key repeated across bands fails through `joinBands`. Expected: fails to build until
  T-028. Check: `host-core-r3`. Refs: FR-R03G2103-007, FR-R03G2103-008, SC-R03G2103-003, SC-R03G2103-005; checklist
  CHK024 … CHK027, CHK029. — Verified 2026-12-26: compiler tests part 3 (ideas) installed; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-028 [US4] (agent D) Compiler part 4: public `ideas(_:witness:)`, internal `introduction(of:)`,
  `isTaught(_:band:)`, `checkAuthored(_:index:manifest:seen:)` (runs `candidate` once at `derive(derive(S, 1000 + i),
  search)` with the band's seen set; requires the recipe's idea among the level's ideas and, at position 0, the
  band's second idea absent; a failing one refuses the compilation as `recipe(index:reason:)` with the rejection
  reason or "idea"). Expected: T-027 passes. Check: `host-core-r3`, `documented-decls`. Refs: FR-R03G2103-008,
  FR-R03G2103-012; research D11. — Verified 2026-12-26: compiler part 4 (ideas, introduction) installed; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".

## Phase 8: User Story 5 — refusals and reports (P2)

- [X] T-R03G2103-029 [P] [US5] (agent F) Tests in `PhaseGardenCurriculumTests.swift`, part 5:
  - **Manifest checks in order** (at least 6, each naming the first bad value; US5 AC1): `manifest("id")`,
    `manifest("shapes")` (4 bands), `manifest("authored")` (9 recipes); per shape in band order `shape(band:reason:)`
    for each field of `shapeProblem` (name, flowers 4, loop 9, periods 2…7, most stamina 7, links 0…13, hold 0…7,
    sync below the loop, cap 0, pre-locks equal to the loop, most locks below pre-locks, walk 0, moves 0, slack 11,
    attempts 0 and 10,001, ideas empty); per recipe `recipe(index:reason:)` for band 5, position 2, positions out of
    band order, note empty and 81 characters, search −1 and 10,000; the reason code `r3-g21.curriculum`.
  - **Decoder tampers** (30, each on a copy of the stored catalog's `StoredJSONValue` tree, re-encoded canonically,
    the digest recomputed except for the S13 tampers; data-model.md S-table): bytes that are not a catalog document
    → `.resource`; S1 schema 2 → `.schema(2)`; S2 id "phase-gardens"; S3 entry 100 removed; S4 pg-021 moved to band 0;
    S5 id "pg-1", ids exchanged; S6 a period 13, a locked slot set to every slot, a start that is already synced; S7
    `certifiedImpossible` true; S8 target of the wrong length, a target value out of range; S9 a witness edit on a
    locked slot, a witness that misses the target; S10 `moveCount` + 1; S11 budget below the moves, on an entry with
    moves ≥ 2 (`pg-021`, budget 1; on `pg-001` budget 0 would be refused at S6); S12 entry j's level, target, moves
    and `moveCount` copied into entry k of the same band (k's id, index, band and slot kept; a level alone would be
    refused at S8 or S9); S13 one digest hex digit changed → `.digest`; and the remaining 11 (analyze A7): S1 schema
    0; S2 id ""; S3 `pg-100` appended a second time (101 entries); S4 `pg-041`'s `band` set to 4; S5 `pg-100`'s id
    set to "pg-101"; S6 `pg-041`'s link nudge set to 4, a hold 7; S7 `certifiedImpossible` true on `pg-001`; S9 a
    witness edit to the value n + 1; S10 `moveCount` 0; S13 the digest replaced by 64 zeros. Each expects its stated
    case, in S-order (a tamper that breaks two steps gives the earlier).
  Expected: fails until T-030 and T-036. Check: `pin`, `host-core-r3`. Refs: FR-R03G2103-009, FR-R03G2103-010,
  FR-R03G2103-012, SC-R03G2103-007; checklist CHK008, CHK048 … CHK051. — Verified 2026-12-26: curriculum tests part 5 (refusals, 30 tampers) installed, reason strings aligned with agent B; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-030 [US5] (agent B) `PhaseGardenCurriculum.swift`, part 3: `PhaseGardenCurriculumError` (`manifest`,
  `shape(band:reason:)`, `recipe(index:reason:)`, `exhausted(band:level:rejections:)`, `schema(Int)`, `digest`,
  `resource`; `ReasonCodedError` "r3-g21.curriculum"; `CurriculumFillFailure`, `CurriculumStoreFailure`); the manifest
  initializer's checks through `CurriculumManifestCheck`, then `shapeProblem`, then `recipeProblem` (contract
  §Manifest checks); `decode(_:)` through `CurriculumDocument` / `CurriculumStore.decodeCatalog` in the order S1 …
  S13 (re-encoding each level with `CanonicalJSON` before `PhaseGardenLevel.decode`); `checkPositions(_:)`. Expected:
  T-029 passes. Check: `pin`, `host-core-r3`, `documented-decls`. Refs: FR-R03G2103-009, FR-R03G2103-010,
  FR-R03G2103-012. — Verified 2026-12-26: curriculum part 3 (PhaseGardenCurriculumError, manifest and decoder checks) installed; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-031 [P] [US5] (agent E) Tests in `PhaseGardenCompilerTests.swift`, part 4 (every reason by stage):
  reached — `blocked` (first drafts of band indices 0, 3, 4), `ambiguous` (counterexample 2 and band index 1's first
  draft), `outOfBand` (counterexample 3a and band index 2's first draft), `invalidLevel` (3b), `unverified` (3c),
  `targetFails` (`accept`), `untaught` and `duplicate` (T-027, through `finish`); guards asserted absent over the
  sampled drafts (40 per band from `probeSeed`) with their argument named in the test: `walk` (the walk range is always
  met on the walk level), `trivial` (the start is never synced), `unsolvable` (the hidden loop syncs), `undecided` (at
  most 4,096 loops against 500,000 nodes), `uncertified`, `overBudget` (budget = moves + slack), `noContrast`;
  `reject(_:)` maps each to its rejection key; the stored catalog's rejection totals printed beside the model's
  (ambiguous 1,762, blocked 3,813, duplicate 1, outOfBand 254). Expected: fails to build until T-032. Check:
  `host-core-r3`. Refs: FR-R03G2103-005, FR-R03G2103-009, SC-R03G2103-007; checklist CHK012, CHK019, CHK022. — Verified 2026-12-26: compiler tests part 4 (reasons by stage) installed; host-core-a2 and host-core-a3 exit=0 "Test run with 164 tests in 13 suites", host-core-r3 exit=0 "Test run with 165 tests in 14 suites".
- [X] T-R03G2103-032 [US5] (agent D) Compiler part 5: `Accepted`, `candidate(_:band:random:seen:)` (draft, settle,
  repaired, started, build "pg-key" level, then `finish`: precheck, accept, ideas → `untaught`, key and fingerprint in
  the seen set → `duplicate`, in that order; data-model.md §State transitions; analyze A5), `reject(_:)`; the slot's
  attempts bound (at most 10,000) and `exhausted(band:level:rejections:)` through the shared filler. Expected: T-031
  passes. Check: `host-core-r3`, `documented-decls`. Refs: FR-R03G2103-005, FR-R03G2103-009. — Verified 2026-12-26: compiler part 5 (Accepted, candidate, finish in the model order) installed; probe-full exit=0: every band equal to the model (accepted 248, 437, 123, 43, 5; rejections, moves, rounds and counter runs 20083, 232997, 649551, 2253025, 1573138 equal).

## Phase 9: Integration — install, probe, resource, recompile table and pin

- [X] T-R03G2103-033 (lead) Install the drafts of agents B … I (install window). First compare every cross-agent
  reference with its declaration: every `PhaseGardenCompiler.<name>`, `GardenCompilerFixtures.<name>`,
  `PhaseGardenCurriculumTests.<name>`, `PhaseGardenCurriculumManifest.<name>`, `PhaseGardenCurriculum.<name>`,
  `ProofRange`, `RecompileRange`, `IndexPermutations.<name>`, `PhaseGardenFixtures.<name>`, `IndependentGarden.<name>`
  and `BloomSolverFixtures.<name>` in `PG/CoreTests` and `PG/Core` (`grep -rho` of the prefixes, `sort -u`) against the
  frozen list (name, `static let` or `static func`, labels, `try`, optionality, return type); fix mismatches in place
  and list them in the tick. Scan the drafts for e-mail- or UUID-shaped literals, absolute paths, `catch let` and
  denylisted names, and `PG/Core` for a clock or system random source or file input (`Date`, `random(`,
  `SystemRandomNumberGenerator`, `ProcessInfo`, `FileManager`, `#filePath`: none; `Bundle.module` only in `load()`;
  FR-R03G2103-002, analyze A13); read `git status --short Packages/ExperiencesRound03` (foreign paths named in the
  tick); build; fix compile errors in place (listed). Expected: exit 0. Check: `--name build -- timeout 540 swift build
  --package-path Packages/ExperiencesRound03 --build-tests` (`build-r2` … after a fix). Refs: FR-R03G2103-012; plan
  §Order of work 2, 3. — Verified 2026-12-26: B … I installed; scans: no e-mail/UUID literal, absolute path, catch let or denylisted name; PG/Core has no Date, random(, SystemRandomNumberGenerator, ProcessInfo, FileManager or #filePath, bundle .module only in resourceBytes for load(); git status lists only this gate's paths; build exit=1 (PhaseGardenRecompileTests.swift:446, a String concatenation passed as Comment), fixed; build-r2 exit=0.
- [X] T-R03G2103-034 (lead) The 1,000-attempt grounding (before the resource; full mode never reads `stored`, and
  `writeCurriculum` returns): record per band in research §Tuning the Swift attempts, acceptances, rejections by
  reason, moves, repair rounds, locks, counter runs, work sum and maximum and seconds beside the model's table
  (out.txt :10-14: accepted 248, 437, 123, 43, 5). Expected: exit 0; every band accepts; no reason outside the named
  list and none of the guards; counts equal to the model's per band (a difference is a planning finding traced to the
  first differing draw). Check: `--name probe-full -- env VC_PROBE_FULL=1 timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter PhaseGardenProbeTests`. Refs: FR-R03G2103-003, FR-R03G2103-009,
  SC-R03G2103-002; checklist CHK058. — Verified 2026-12-26: probe-full exit=0: band 0 248/1000 (ambiguous 465, blocked 287), band 1 437, band 2 123, band 3 22+21=43, band 4 2+3=5; rejections, moves, rounds and counter runs equal to out.txt :10-14 in every band; no guard reason; longest case 8.82 s.
- [X] T-R03G2103-035 (lead) Tuning: where a band would exhaust or a case nears 10 s serial, narrow the shape by a spec
  amendment (never widen a range; attempts at most 10,000), update the spec band table and §Tuning, and rerun the
  probe. Expected: no change needed (model: worst slot 1,293 of 10,000 attempts), or each change recorded with its
  figure. Check: `--name probe-full-r2` (only after a change; argv as T-034). Refs: FR-R03G2103-003,
  FR-R03G2103-009; checklist CHK005, CHK006. — Verified 2026-12-26: no tuning needed: every band accepts at the model counts, worst slot 1,292 attempts of 10,000; no shape changed.
- [X] T-R03G2103-036 (lead) Generate the resource (a tool run, alone, in the foreground): `resource-write` writes
  `PG/Core/Resources/PhaseGardenCurriculum.json` and prints the per-band `PROBE compile` lines (attempts against the
  model's 58, 42, 116, 363, 5,341; rejections against out.txt :16-20), the digest, `equal` or `differ`, the lines and
  the bytes (under 1 MB; estimate under 100 KB); record them and the seconds in §Tuning (estimate about 60 s serial,
  analyze A8); no printed line names an absolute path (the `#filePath` target is never printed). On `differ`, the lead
  prints the model's 100 digest lines with a read-only scratch helper over the model's `catalog.py` and compares them
  with the `PROBE curriculum-line` lines, traces the first differing line to its first differing draw and records it in
  research §Tuning (a planning finding; the Swift draw order is fixed, never the model, and the model digest is never
  pinned). Expected: exit 0. Check: `--name resource-write -- env VC_WRITE_CURRICULUM=1 timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter PhaseGardenProbeTests/writeCurriculum`. Refs: FR-R03G2103-002,
  FR-R03G2103-010, FR-R03G2103-011; spec §Nonfunctional guardrails (the write path); checklist CHK045, CHK056, CHK067. — Verified 2026-12-26: resource-write exit=0 (144.7 s, the exempt tool run; compile 74.35 s): attempts 58, 42, 116, 363, 5,341 and rejections equal to the model; PROBE curriculum-digest 4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9, curriculum-model-digest equal; 66,233 bytes; no absolute path printed.
- [X] T-R03G2103-037 (lead) Measure the recompile, then fix the 14 ranges: `recompile-measure` after T-036 (every case
  compares with the stored entries) runs with `--no-parallel` (analyze A4), so its seconds are serial; read every `PROBE
  recompile … seconds` line and the slot-19 attempt bound; a case over 10 s serial is split further by slot or attempt
  range, the table in agent I's file and contract `curriculum.md` §Fixtures updated to the measured cases and the check
  rerun as `recompile-measure-r2`; the fixed table and the seconds go into research D7 and §Tuning. Expected: exit 0;
  every case byte-equal; every case at most 10 s serial (the parallel figures are read against 30 s at T-039). Check:
  `--name recompile-measure -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter
  PhaseGardenRecompileTests`. Refs: FR-R03G2103-009, FR-R03G2103-010, SC-R03G2103-004; research D7 "Measure first";
  checklist CHK053, CHK054, CHK067. — Verified 2026-12-26: recompile-measure exit=0 (--no-parallel): two cases at or over the margin (band 4 authored 0 slots 2…7 9.69 s, slots 8…9 10.94 s) split into 2…4 / 5…7 and 8 / 9 (16 cases); recompile-measure-r2 exit=0, every case byte-equal, longest s17 9.60 s serial; slot 19 parts 0…645 and 646…1292 (model 1292).
- [X] T-R03G2103-038 (lead) The CI-mode probe (T-016) after T-036 and T-037: every band's 100 attempts counted, every
  promised field printed, the unfillable band refused `exhausted`, `writeCurriculum` returns at once; seconds per case
  recorded in §Tuning. Expected: exit 0 on the first run. Check: `--name probe -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter PhaseGardenProbeTests`. Refs: FR-R03G2103-003,
  FR-R03G2103-009, SC-R03G2103-007; checklist CHK007, CHK057, CHK059. — Verified 2026-12-26: probe exit=0 "Test run with 4 tests in 1 suite" (3.4 s): 100 attempts per band counted, every promised field printed, unfillable band exhausted, writeCurriculum returns at once.
- [X] T-R03G2103-039 (lead) Two host runs under RECORD on the same tree (same commit, same uncommitted files), each
  skipping the pin set: both exit 0 and print the same `PROBE curriculum-digest <value>` line (compared from the two
  logs); every `PROBE oracle-seconds` and `PROBE recompile … seconds` value below 30 s; a failed or disagreeing run is
  followed by `host-core-a2` …. Expected: exit 0 each; one digest; "Test run with N tests in 13 suites" (8 + 5: the
  pin set skipped). Check: `--name host-core -- timeout 540 swift test --package-path Packages/ExperiencesRound03
  --filter PhaseGardenCoreTests --skip PhaseGardenCurriculumPinSetTests`; `--name host-core-r2` (same argv). Refs:
  FR-R03G2103-010, SC-R03G2103-004; spec §Nonfunctional guardrails; checklist CHK040, CHK043. — Verified 2026-12-26: host-core exit=1 and host-core-r2 exit=1 (same three counterEqualsAPlainEnumeration cases, test-side, fixed at T-012); host-core-a2 exit=0 and host-core-a3 exit=0, "Test run with 164 tests in 13 suites", both PROBE curriculum-digest 4bc24892…; every oracle and recompile case below 30 s (longest 21.7 s).
- [X] T-R03G2103-040 (lead) Pin the agreed digest in `PhaseGardenCurriculumTests.swift` (`pinnedDigest`, replacing
  "RECORD"); confirm `git status --short Packages/ExperiencesRound03 Packages/VisualCore docs/api` lists only this
  gate's paths (else wait for the other gate's commit); run `pin`, then `pin-set`. Expected: exit 0 each; `pin-set`
  "Test run with 1 test in 1 suite". Check: `--name pin -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter PhaseGardenCurriculumTests`; `--name pin-set -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter PhaseGardenCurriculumPinSetTests`. Refs: FR-R03G2103-010,
  SC-R03G2103-004; checklist CHK043, CHK044. — Verified 2026-12-26: pinnedDigest set to 4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9; git status lists only this gate's paths; pin exit=0 "Test run with 19 tests in 1 suite"; pin-set exit=0 "Test run with 1 test in 1 suite".
- [X] T-R03G2103-041 (lead) The whole target with the pin and the pin set; every R03-G21-01/02 suite passes with its
  pins unchanged; tick T-011 … T-041, each citing its own check(s) and `exit=0` (read before each tick); the count is
  copied from the log (114 + the new tests, in 8 + 6 = 14 suites: Compiler, Curriculum, CurriculumPinSet, Oracle,
  Probe and Recompile). Then T-042 … T-044 on the working tree, then the curriculum commit (§Commits). Check: `--name
  host-core-r3 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests`.
  Refs: FR-R03G2103-010, FR-R03G2103-012, SC-R03G2103-004, SC-R03G2103-008; checklist CHK044, CHK077. — Verified 2026-12-26: host-core-r3 exit=0 "Test run with 165 tests in 14 suites" (114 + 51 in 8 + 6 suites); R03-G21-01/02 pins unchanged.

## Phase 10: Checks (T-042 … T-044 on the working tree before the curriculum commit)

- [X] T-R03G2103-042 (lead) Documented declarations of the game files and the name check. Expected: exit 0; "public
  declarations: 212; undocumented: 0" (142 + 70, contract `curriculum.md`; a different count explained by the
  installed surface and reconciled at T-050); `documented-api` PASS. Check: `--name documented-decls --timeout 540 --
  python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PhaseGarden --baseline
  .build/r03g2103-pg-api.txt --update`; `--name documented-api --timeout 540 -- python3
  scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhaseGarden`. Refs: FR-R03G2103-012;
  plan §Run-checks notes. — Verified 2026-12-26: documented-decls exit=0 "public declarations: 212; undocumented: 0" (142 + 70); documented-api exit=0 PASS.
- [X] T-R03G2103-043 (lead) No expression over 100 ms of type checking in a new file. Expected: exit 0; no
  `-warn-long-expression-type-checking` warning naming a Phase Garden file or an adopter file (read from the log).
  Check: `--name type-check-scan -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
  --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs:
  SC-R03G2103-008; plan pre-mortem "CI type-check timeouts". — Verified 2026-12-26: type-check-scan exit=0; no long-expression warning naming a Phase Garden or adopter file.
- [X] T-R03G2103-044 (lead) Every earlier curriculum digest unchanged and the new suite included (confirm
  `PhaseGardenCurriculumTests` and `NeonMosaicRouteCurriculumTests` in the log); the VisualCore baseline holds only the
  three lift lines since 72f34d60e and lines of other gates' recorded lift commits (named in the tick from `git diff
  72f34d60e -- docs/api/visualcore-public-api.txt`). Expected: exit 0 each; `api-baseline` "public declarations: 6525"
  (or the re-read count of other gates' recorded lifts, named). Check: `--name round03-curricula -- timeout 540 swift
  test --package-path Packages/ExperiencesRound03 --filter CurriculumTests`; `--name api-baseline --timeout 540 --
  python3 scripts/check_public_api.py`. Refs: FR-R03G2103-012, SC-R03G2103-008; checklist CHK032. — Verified 2026-12-26: round03-curricula exit=0 (PhaseGardenCurriculumTests and NeonMosaicRouteCurriculumTests suites passed, every earlier curriculum suite passed); api-baseline exit=0 "public declarations: 6525"; docs/api diff since 72f34d60e only the three lift lines.

## Phase 11: Platforms and CI

- [X] T-R03G2103-045 (lead) Both runtimes in parallel (`pgrep -fl xcodebuild` first; sealing-tree rule), after the
  curriculum commit. Before the tick, confirm a non-zero `PhaseGardenCurriculumTests` count in each log (a filter that
  matched no test also exits 0), the pinned digest loaded (`PROBE curriculum-digest` equal to `pinnedDigest`) and the
  key over L1 run (`PhaseGardenCompilerTests` present). If either nears 540 s the run is split by suite, the recompile
  suite on its own (`core-27-a`, `core-27-b` …). Expected: exit 0 each; 3 of 3 platforms with one digest (host,
  iOS 27.2, iOS 26.5). Check: `--name core-27 --timeout 540 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
  PhaseGardenCoreTests --result-name r03g2103-core-27`; `--name core-26 --timeout 540 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-26.5 --action test --only-testing PhaseGardenCoreTests --result-name r03g2103-core-26`. Refs:
  SC-R03G2103-004, SC-R03G2103-008; plan §Simulator matrix; checklist CHK038, CHK041, CHK061. — Verified 2026-12-26: after curriculum commit 2e2c62bfb, in parallel: core-27 exit=0 and core-26 exit=0, each "Test run with 165 tests in 14 suites" (53.8 s and 54.3 s), PhaseGardenCurriculumTests and PhaseGardenCompilerTests present, PROBE curriculum-digest 4bc24892… equal to pinnedDigest; 3 of 3 platforms (host, iOS 27.2, iOS 26.5) with one digest.
- [X] T-R03G2103-046 (lead) Group-c mirror alone, with the filter copied verbatim from `.github/workflows/ci.yml`
  (`round03-host-tests`, group c; :316 at tasks time, 8 games with `PhaseGarden`) at run time; each new suite's
  "Suite … passed after" read and no case at 30 s; the time recorded in research §Tuning. Expected: exit 0 and below
  459 s (base 350.197 s, `R03-G20-03.ci-mirror-c`; estimate 375 … 450 s); above 432 s the evidence note records it.
  Fallback (spec §Canonical overrides "CI group", plan A7): at 459 s or more, or stopped by `timeout 540`, the lead
  removes `PhaseGarden` from group c's filter and appends it to group e's (:333, `'PendulumTimeglass'`, latest
  143.347 s, `R03-G19-04.ci-mirror-e`) with a dated `ci.yml` comment naming the seconds (own hunk; its own commit
  after the curriculum commit), then records `ci-mirror-e` (group e's new filter) and `ci-mirror-c-r2` (group c's new
  filter), each below 459 s; if `ci-mirror-e` reaches 459 s, a new group f with `PhaseGarden` alone (`ci-mirror-f`;
  analyze A11, now in spec and plan). Never a test shortened. Check: `--name ci-mirror-c -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03
  --filter 'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|TimeLockLabyrinth|PhaseGarden|MoireObservatory'`
  (the filter as read at run time); fallback `--name ci-mirror-e -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter 'PendulumTimeglass|PhaseGarden'` and `--name ci-mirror-c-r2` (group c's new
  filter). Refs: SC-R03G2103-008; plan §CI; research D10; spec §Exit gates; checklist CHK062 … CHK065. — Verified 2026-12-26: ci-mirror-c exit=0 with ci.yml :316's filter read at run time, wall 397.6 s (below 432 s; base 350.197 s), Phase Garden 165 tests in 14 suites, its new suites passed after at most 25.4 s (no case at 30 s); no move needed.
- [X] T-R03G2103-047 (lead) After pushing the curriculum commit (and the move commit, if any), find its hosted `ci`
  run with `gh run list --workflow ci.yml --branch main --limit 5` (`gh run watch` only for a run already
  `in_progress`, never a queued one; never stop to wait; keep engineering and check between steps); when it has
  completed, record it; a failure is fixed before the next gate; a runner-capacity cancel is rerun with `gh run rerun
  --failed`. Record the run id, outcome and group c (or e) duration in research §Tuning. Expected: exit 0;
  `conclusion` success on the curriculum commit or a descendant. Check: `--name ci-read --timeout 540 -- gh run view
  <run id> --json conclusion,headSha,status,workflowName`. Refs: SC-R03G2103-008; plan `ci-read`; checklist CHK064. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 12: Script tests, documents, reconcile

- [X] T-R03G2103-048 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate). Expected: exit 0 each. Check: `--name script-tests-a --timeout 900 --
  python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --timeout 900 -- python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c --timeout 900 -- python3
  scripts/test_scripts.py -k 'tool_tests_*'`. Refs: SC-R03G2103-008. — Verified 2026-12-26: alone, nothing else writing meanwhile: script-tests-a exit=0 "Ran 557 tests" OK (45.4 s); script-tests-b exit=0 "Ran 508 tests" OK (22.1 s); script-tests-c exit=0 "Ran 356 tests" OK (349.2 s).
- [X] T-R03G2103-049 (lead) Documents: `docs/automatedtesting.md` Phase Garden curriculum entry before the R03-G20-03
  entry (:1134 at tasks time; the lift `IndexPermutations` and its tests, the two adopters, the level-free fast
  judgement against `physicalJudge`, the walk level, the counter against the solver, the probe's modes and fields,
  the write path as the one 30 s exemption, the RECORD path and the pin set, the `ProofRange` and `RecompileRange`
  splits with their measured seconds, the decoder tamper set, group c and its fallback) and its "Last updated" line
  (:8; own hunks only); `README.md` R03-G21 row (:132) "R03-G21-03 implemented, close pending" with the catalog's
  facts as the code names them (100 levels, 5 bands, 10 authored, at most 3 flowers, the lifted
  `IndexPermutations.all(count:)` and `next(after:)` with two adopters, the pinned digest, the resource bytes, the host
  test count as logged and the simulator runs on iOS 27.2 and 26.5 only) and the README date (:42), staged as a blob:
  the edit is applied to a scratchpad copy of `git show HEAD:README.md`, written with `git hash-object -w <copy>` and
  staged with `git update-index --cacheinfo 100644,<blob>,README.md`; `git diff --cached -- README.md` shows only this
  gate's hunks, and the same edit is made in the working tree, whose foreign hunks stay unstaged;
  `Packages/VisualCore/README.md` checked (T-009). Expected: exit 0 each. Check: `--name docs --timeout 540 -- python3
  scripts/validate_docs.py`; `--name autocreator --timeout 540 -- python3 scripts/validate_autocreator.py`. Refs:
  CLAUDE.md rules 16, 17; SC-R03G2103-008; checklist CHK079. — Verified 2026-12-26: docs/automatedtesting.md entry "A twenty-first stored curriculum on a VisualCoreMath permutation lift" before the R03-G20-03 entry and the Last updated paragraph re-wrapped in place (history lines untouched); README R03-G21 row "R03-G21-03 implemented, close pending" staged as a blob (one hunk), the working tree edited the same way; VisualCore README checked (T-009); docs exit=0 "PASS: 621 feature dossiers checked, 0 problems"; autocreator exit=0 "PASS: steering documents, 16 checks, 0 problems".
- [X] T-R03G2103-050 (lead) Reconcile the text with the installed code: contracts `lifts.md` and `curriculum.md`
  (every public declaration and every internal name the tests use, `GardenCompilerFixtures`, `ProofRange` and
  `RecompileRange` as installed; the count of T-042), data-model.md, plan.md (file table, measured probe, proof,
  recompile, mirror and simulator times from the records, the commits as executed, the "Measured against predicted"
  table), research D1, D6 … D8, D10 and §Tuning, quickstart (measured values); the test file headers carry no stale
  "not yet confirmed" model wording; amendments recorded in this file. Expected: exit 0. Check: the next free
  `documented-decls-rN` and `documented-api-rN` (argvs as T-042, only after a source change); after any edit to
  `PG/CoreTests/` the next free `host-core-rN` and then `pin-set-rN`; the next free `docs-rN` (argv as T-049). Refs:
  FR-R03G2103-012. — Verified 2026-12-26: contracts lifts.md and curriculum.md, data-model, plan (As executed, Measured against predicted), research (D1, D6 … D8, D10, §Tuning) and quickstart reconciled with the installed code and the records; spec 16 recompile cases; Reconcile amendments R1 … R10 appended; RecompileTests :406 comment fixed, host-core-r4 exit=0 "Test run with 165 tests in 14 suites", pin-set-r2 exit=0 "Test run with 1 test in 1 suite"; docs exit=0.

## Phase 13: Converge and close

- [X] T-R03G2103-051 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing; every appended task is ticked only on an exit-0 run of the checks it names; an edit to
  `PG/CoreTests/` is followed by the next free `host-core-rN` and `pin-set-rN` (a pin is never re-pinned to pass); an
  edit to `PG/Core/` by `build-rN`, `documented-decls-rN` and `host-core-rN`; an edit to `VCM/` or `VCMT/` by
  `host-vc-rN`, `api-lift-rN` and `reference-1-rN` / `reference-2-rN`; an edit to `WW` or `NMR` by `ww-unchanged-rN`
  or `nmr-unchanged-rN`. Expected: a final converge run that appends no task (its date in this file). Check: the
  checks the appended tasks name. Refs: CLAUDE.md rule 14. — Verified 2026-12-26: /speckit-converge round 1 (skill invoked) checked FR-R03G2103-001 … 012 and SC-R03G2103-001 … 008 against the installed code and the run-check records (shared CurriculumAcceptance, LevelVarietyPlanner, IndexPermutations.all, CurriculumRepair, CurriculumBandFiller, PuzzleWalk in use; digest pinned on 3 platforms; no TODO) and appended nothing; no further implement round.
- [X] T-R03G2103-052 (lead) The close: T-047 is ticked; the last `pin-set` or `pin-set-rN`, run after the last
  `PG/CoreTests/` edit, passed (no "RECORD" pin); no run-check argv of the gate names a physical destination
  (`show --gate R03-G21-03` read; `guard-device` is not run); `catalog` last (after any `planning_index.py build`);
  `seal --gate R03-G21-03` and `record --gate R03-G21-03 --result pass`; the README row then says "R03-G21-03 pass"
  with the date and totals, staged as a blob as in T-049; push after `prepush_scan.py` passes. Expected: exit 0.
  Check: `--name catalog --timeout 540 -- python3 scripts/build_catalog.py --check`. Refs: SC-R03G2103-008;
  CLAUDE.md rules 5, 11, 14, 16; checklist CHK074, CHK079. — Verified 2026-12-26: catalog exit=0 (catalog last); 47 passing, 4 failed attempts; record R03-G21-03 pass; README row "R03-G21-03 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map (plan §Run-checks → task)

| Name | Task | Name | Task |
|---|---|---|---|
| `baseline` | T-001 | `probe` | T-038 |
| `documented-decls-before` | T-001 | `host-core`, `host-core-r2` | T-039 |
| `host-vc` | T-007 | `pin`, `pin-set` | T-040 |
| `documented-api-vc` | T-007 | `host-core-r3` | T-041 |
| `type-check-scan-vc` | T-007 | `documented-decls`, `documented-api` | T-042 |
| `ww-unchanged`, `nmr-unchanged` | T-008 | `type-check-scan` | T-043 |
| `api-lift` | T-009 | `round03-curricula`, `api-baseline` | T-044 |
| `host-vc-math` | T-009 | `core-27`, `core-26` | T-045 |
| `reference-1`, `reference-2` | T-010 | `ci-mirror-c` (fallback `ci-mirror-e`, `ci-mirror-f`, `ci-mirror-c-r2`) | T-046 |
| `build` | T-033 | `ci-read` | T-047 |
| `probe-full` (`probe-full-r2` after tuning) | T-034, T-035 | `script-tests-a`, `-b`, `-c` | T-048 |
| `resource-write` | T-036 | `docs`, `autocreator` | T-049 |
| `recompile-measure` (`-r2` after a split) | T-037 | `catalog` | T-052 |

Every name of plan §Run-checks is mapped. Tasks without a run-check of their own: T-002 … T-006, T-011 … T-032
(each names the check of the task that proves it), T-050, T-051 (reruns only).

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G2103-001 | 014, 015 |
| FR-R03G2103-002 | 002, 012, 013, 017, 019, 020, 033 (analyze A13), 036 |
| FR-R03G2103-003 | 012, 014, 015, 016, 034, 035, 038 |
| FR-R03G2103-004 | 002, 012, 013, 021, 022 |
| FR-R03G2103-005 | 021, 022, 023, 031, 032 |
| FR-R03G2103-006 | 021, 023, 024 |
| FR-R03G2103-007 | 003, 021, 022, 023, 027 |
| FR-R03G2103-008 | 025, 026, 027, 028 |
| FR-R03G2103-009 | 016, 020, 029, 030, 031, 032, 034, 035, 037, 038 |
| FR-R03G2103-010 | 011, 016, 017, 018, 019, 020, 029, 030, 036, 037, 039, 040, 041 |
| FR-R03G2103-011 | 014, 015, 019, 036 |
| FR-R03G2103-012 | 001, 002, 003 … 009, 013, 015, 019, 022, 028, 029, 030, 033, 041, 042, 044, 050 |
| SC-R03G2103-001 | 014, 023 |
| SC-R03G2103-002 | 012, 016, 021, 023, 024, 034 |
| SC-R03G2103-003 | 021, 023, 027 |
| SC-R03G2103-004 | 011, 017, 020, 037, 039, 040, 041, 045 |
| SC-R03G2103-005 | 025, 027 |
| SC-R03G2103-006 | 014 |
| SC-R03G2103-007 | 016, 021, 029, 031, 038 |
| SC-R03G2103-008 | 001, 005 … 010, 021, 041, 043 … 049, 052 |

## Dependencies

- T-001 → T-002 → agents A … I start together (they draft against the contracts and the frozen list).
- T-003 … T-006 → T-007 (lift window) → T-008 (adopters, same window) → T-009 (lift commit, push) → T-010
  (reference, each alone). Every compiler install (T-033) waits for T-009: the key calls L1.
- T-009 → T-011 (bootstrap resource and package line, after the lift commit; analyze A16) → T-033.
- Agent E: T-012 → T-021 → T-027 → T-031 (one file, one pass). Agent D: T-013 → T-019 → T-022 → T-028 → T-032 (one
  file). Agent F: T-014 → T-017 → T-023 → T-025 → T-029 (two files). Agent B: T-015 → T-018 → T-030. Agent C: T-026.
  Agent G: T-024. Agent H: T-016. Agent I: T-020.
- T-012 … T-032 → T-033 → T-034 → T-035 → T-036 → T-037 → T-038 → T-039 → T-040 → T-041 (pin, ticks) → T-042 …
  T-044 (working tree) → the curriculum commit → T-045, T-046 → the push → T-047; T-048 alone; T-049 → T-050 →
  T-051 → T-052.
- Any other gate's uncommitted `Packages/VisualCore`, `docs/api` or adopter file blocks T-007; any other gate's
  uncommitted `Packages/ExperiencesRound03` or `Packages/VisualCore` file must be committed before the sealing runs
  (T-040, T-041, T-045, T-046).
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A … I draft at the same time (disjoint files; nine of at most ten agents; one writer per file):
  - A: T-003 … T-006 (four lift files; may be split by whole files into two agents, lift and adopters).
  - B: T-015, T-018, T-030. C: T-026. D: T-013, T-019, T-022, T-028, T-032. E: T-012, T-021, T-027, T-031.
    F: T-014, T-017, T-023, T-025, T-029. G: T-024. H: T-016. I: T-020.
- The lead runs T-007 … T-010, then T-011, while B … I draft (the lift window is the only build then; no agent runs
  a build).
- `core-27` and `core-26` run as a parallel pair; every other `swift test` of `Packages/ExperiencesRound03` runs
  alone; the mirrors, the reference chunks and the script tests run alone.
- The next gate's Spec Kit steps may start while this gate's platform, reference and CI runs proceed.

## Implementation strategy

MVP: the lift with its adopters, then US1 (a compiled catalog of 100 gardens whose witnesses replay) with US3's
proofs on the same catalog; then the stored resource, recompile and pin (US2), teaching (US4) and refusals (US5) in
the one curriculum commit, then checks, platforms, CI, scripts, documents, reconcile, converge and the close.

## Facts checked at tasks time (2026-12-26, HEAD 8b6745201)

- `git diff --stat 72f34d60e HEAD` over `PG/`, `VCM`, `VCMT`, `Package.swift`, `WW`, `NMR`, `docs/api` and `ci.yml` is
  empty; the last `PG/` commit is dc8dd48ea; `Package.swift` d1af1c0ca; `docs/api` and `VCM` b7ab43820; `ci.yml`
  1c6db33e2. The working tree holds only another gate's 2 hunks of `README.md` (lines 121 and 144).
- `Package.swift`: product `PhaseGardenCore` :98; target comment :155, `PhaseGardenCore` :156-159 (no resources),
  `PhaseGardenCoreTests` :160-164; `WavefrontWeaverCore`'s resources line :221; `TimeLockLabyrinthCore`'s :170.
- `docs/api/visualcore-public-api.txt` 6,523 lines (6,522 declarations); no `IndexPermutations` line;
  `R03-G21-02.api` printed 6,512 before R03-G19-04's and R03-G20-03's lifts.
- `Packages/VisualCore/README.md`: "Two more (R03-G20-03)" :668-672, "## Spatial controls" :674.
- `ci.yml`: group a :295 / :296 (8 games), group b :313 / :314, group c :315 / :316 (8 games with `PhaseGarden` and
  `NeonMosaicRoute`, `WavefrontWeaver`), group d :327 / :328 (5 games), group e :332 / :333 (`PendulumTimeglass`;
  dated comment :329-331). Latest mirrors: c 350.197 s (`R03-G20-03.ci-mirror-c`), e 143.347 s
  (`R03-G19-04.ci-mirror-e`); `R03-G21-02.ci-mirror-c` (382.189 s) ran an older 13-game filter.
- Adopters: `WW` imports VisualCoreMath :45, doc :308, `nextPermutation` :309-319, call :330, suite :369, 31 `@Test`
  lines (last commit 2412e0dc6); `NMR` imports VisualCoreMath :36, doc :204-205, `nextPermutation` :206-221, call
  :244, suite :40, 25 `@Test` lines (last commit e275038fd); `VCMT/TileArrangementsTests.swift:19` keeps its private
  oracle (call :45). No other `nextPermutation` under `Packages/`. Neither game has a `docs/apps/<game>/package-
  manifest.json`, so no manifest is staled by the adoption.
- README: R03-G21 row :132 (R03-G20 row :131); date line :42. `docs/automatedtesting.md`: "Last updated" :8;
  R03-G20-03's entry :1134.
- Committed sources (unchanged since dc8dd48ea): `PhaseGardenLevel.swift` `startSolved` :68, `maxBudget` :168,
  `init` :210; `PhaseGardenRun.swift` `physicalJudge` :163, `moves` :172, `applied` :188;
  `PhaseGardenSolver.swift` `defaultBudget` :145, `solve` :160; `PhaseGardenReplay.swift` `verify` :81,
  `verifyCertificate` :112.
- Test helpers: `checkPin` free function `PhaseGardenTestFixtures.swift:38` (Issue on "RECORD" :40),
  `PhaseGardenFixtures` :49 (`fxSmall` :58, `all` :139), `IndependentGarden` :162 (`allLoops` :246, `line` :271);
  `BloomSolverFixtures` (`PhaseGardenSolverTests.swift:50`) `cxFlag` :67, `plainCount` :180, `plainReach` :191;
  suite :278. No `= "RECORD"` pin in `PG/CoreTests` (`PhaseGardenReplayTests.swift:863` reads a pinned value). The
  RECORD helper model is `TimeLockLabyrinthCurriculumTests.swift:322-331` (`checkDigestPin`); the pin-set model
  `TimeLockLabyrinthCurriculumPinSetTests.swift:11-18`.
- Records read: `R03-G21-02.host-core-r4` "Test run with 114 tests in 8 suites"; `R03-G21-02.documented-decls`
  "public declarations: 142; undocumented: 0"; `R03-G20-03.core-27` argv as T-045's with Time-Lock Labyrinth names;
  `R03-G21-02.ci-read` argv `gh run list …` (this gate uses `gh run view <id>` as plan §Run-checks names).
- Name collisions (superseded at analyze, A3): the contract's unprefixed curriculum types repeated names public in
  `SpectrumGardenCore` (`SpectrumGardenCurriculum.swift:57`, :89, :206, :283, :476) and `StandingWaveGardenCore`
  (`StandingWaveGardenCurriculum.swift:51`, :82, :135, :224, :389); the five Phase Garden types now carry the
  `PhaseGarden` prefix. `ProofRange` exists in `TimeLockLabyrinthCoreTests` only.
- The model directory `.autonomy/private/lead-scripts/g2103/` holds `run_all.py`, `out.txt` (165 lines; catalog
  digest :164, prediction digest :165), `catalog.py`, `compiler.py`, `cx.py`, `fast.py`, `levels.py`, `oracle.py`,
  `probe.py`, `rng.py`, `rules.py`, `search.py`, `solver.py`, `tune.py`; no digest-lines file. The model's authored
  search (`catalog.py` `find_authored`, k from 0) is counted in its per-band counter runs (out.txt :16-20 "authored
  search included"). Recipe 0 at search 0 gives an accepted level with ideas {gust, lock} (computed at tasks time
  with the model's `compiler.candidate`, read-only).

## Open points for analyze

- **O1 (type names across modules).** The contract's public `GardenIdea`, `GardenBandShape`, `GardenRecipe`,
  `GardenCurriculumManifest` and `GardenCurriculumEntry` repeat names already public in `SpectrumGardenCore` and
  `StandingWaveGardenCore` (which already repeat each other). Separate modules compile (plan's scratch build); a later
  file importing two of these modules (an experience registry, an X gate) would need module-qualified names. Keep
  the contract (precedent) or rename with a `PhaseGarden` prefix before the agents start; analyze to choose.
- **O2 (CI probe assertions).** At 100 attempts band index 4 accepts about 0.5 (model 5 of 1,000), so T-016 asserts
  counts and reasons only and prints acceptances; the plan never said whether the CI probe asserts acceptance.
- **O3 (`PROBE oracle-seconds` owner).** Plan §Probe lines has one line with `proof <t> oracle <t>`, but proofs run
  in `PhaseGardenCurriculumTests` and oracles in `PhaseGardenOracleTests`; T-023 and T-024 each print their half with
  "-" for the other. Alternatively one suite prints both (it would run both).
- **O4 (compile estimate counts the model's authored search).** Research D7's authored runs (e.g. 1,507,786 for
  k 634, 9.3 s) and the 80 … 90 s write estimate include the model's search over k = 0 … k, while `checkAuthored`
  runs one candidate at k; the authored recompile cases (band 3 {authored 1}, band 4 {authored 1}) are probably far
  below 10 s. T-037 measures; whether a cheap case is merged back is analyze's call (the table may only be split by
  the plan's rule).
- **O5 (serial seconds from a parallel run).** The 10 s rule is serial, but `recompile-measure` (plan argv) runs the
  suite under the parallel runner, whose per-case seconds include queueing (R03-G20-03 T-043 note; reconcile R9 used
  `--no-parallel`). Either add `--no-parallel` to `recompile-measure` or add a `recompile-serial` check; T-037 reads
  the printed seconds as an upper bound meanwhile.
- **O6 (group f).** Plan §CI and spec name only group e for the fallback; T-046 adds a group f if `ci-mirror-e`
  reaches 459 s (as R03-G20-03 A8). Analyze to confirm or drop.
- **O7 (unfillable-band fixture).** The contract puts the unfillable band in `PhaseGardenProbeTests` ("a shape no
  draft can meet, attempts 1"); with attempts 1 the first attempt's verdict decides, so the fixture must be a seed
  and shape whose attempt 0 is rejected (model value to be printed in the brief at T-002), or a shape that no draft
  can meet by construction (e.g. sync range above every reachable tick). T-016 leaves the choice to the brief.
- **O8 (pre-check order).** Research D4 lists `outOfBand` from the Hamming pre-check before the solve, and the
  shared acceptance also checks `outOfBand` after `targetFails`; the stored rejection counts (out.txt :16-21) come from
  the model's order, so the Swift order must equal `compiler.py` `finish` exactly (checked by the resource digest).

## Analyze amendments (2026-12-26)

Analyze at HEAD d8a2a9150 (this gate's tasks commit), cross-checked against the committed code and a scratch rerun
of the model; report in the analyze notes. Task IDs are unchanged and no task is added; the edits above carry the
"analyze An" tag. The open points above are kept as written and are settled here.

Facts re-read at HEAD d8a2a9150:

- `git diff 72f34d60e..HEAD` over `Packages/`, `.github/` and `docs/api` is empty; no VisualCore commit since
  b7ab43820. `Package.swift` product :98, `PhaseGardenCore` :156-159 (comment :155), tests :160-164, resources lines
  :170 and :221; `docs/api` 6,523 lines, no `IndexPermutations`, no `all(count:` or `next(after` line (+3 holds).
- `ci.yml` group a :295-296, b :313-314, c :315-316 (filter names `PhaseGarden`), d :327-328, e :332-333 (comment
  :329-331); latest mirrors `R03-G20-03.ci-mirror-c` 350.197 s, `R03-G19-04.ci-mirror-e` 143.347 s.
- `R03-G21-02.host-core-r4` "114 tests in 8 suites"; `R03-G21-02.documented-decls` 142 declarations, 0
  undocumented; `R03-G20-03.host-vc-math` "512 tests in 67 suites"; `R03-G20-03.oracle-serial` used `--no-parallel`.
- Every line cited in `PhaseGardenLevel`, `PhaseGardenRun`, `PhaseGardenSolver`, `PhaseGardenReplay`, the test
  fixtures (`checkPin` :38, `PhaseGardenFixtures` :49, `IndependentGarden` :162, `BloomSolverFixtures` :50, :180,
  :191), `WavefrontWeaverCurriculum` (:45, :308-319, :330), `NeonMosaicRouteCurriculum` (:36, :204-221, :244),
  `TileArrangementsTests` (:19, :45), README (:42, :131, :132), the VisualCore README (:668, :674),
  `docs/automatedtesting.md` (:8, :1134) and constitution 2.21.0 matches. `round3.md` manifest rows are 23223 …
  23322 (23222 is the separator).
- `GardenIdea`, `GardenRecipe`, `GardenBandShape`, `GardenCurriculumManifest`, `GardenCurriculumEntry` are public in
  `SpectrumGardenCurriculum.swift` :57, :89, :206, :283, :476 and `StandingWaveGardenCurriculum.swift` :51, :82,
  :135, :224, :389; no source imports two garden cores; `scripts/check_public_api.py` keys rows by module "Core" and
  `--packages` scope, and `scripts/check_documented_api.py` by bare name with the consumer's own types subtracted.
- Model rerun in a scratch copy (`python3 -B .../run_all.py`): output equal to the committed `out.txt`, 53.7 s.

Amendments:

- **A1 (slot semantics; HIGH).** T-014 said `slot` = index mod 20, but the recompile cases (T-020) look generated
  entries up by generation slot, and the model stores the filler position (2 … 19) with entries in band order (as
  `TimeLockLabyrinthCurriculum.swift:533-534`). `slot` is the generation position (authored 0 and 1); T-014 asserts
  a permutation of 2 … 19 per band; T-020 finds the stored entry by its `slot` field; `ProofRange` slots stay
  band-order positions. Changed: T-014, T-020, T-023; spec §Input schema, §Nonfunctional; plan §Tests; data-model;
  contract `curriculum.md`.
- **A2 (T-017 other seed; HIGH).** The authored levels derive from the manifest seed; with seed + 1 the model
  rejects both band-0 recipes `blocked`, so a whole-band compile throws and "at least one of band 0's entries
  differs" cannot run. T-017 asserts `recipe(index: 0, reason: "blocked")` and compares `compileSlot` slot 2 (model
  attempt 8 against 5). Changed: T-017.
- **A3 (O1: names).** Rename before the agents start, at no cost now: `GardenIdea` → `PhaseGardenIdea`,
  `GardenBandShape` → `PhaseGardenBandShape`, `GardenRecipe` → `PhaseGardenRecipe`, `GardenCurriculumManifest` →
  `PhaseGardenCurriculumManifest`, `GardenCurriculumEntry` → `PhaseGardenCurriculumEntry`; no type of
  `SpectrumGardenCore` or `StandingWaveGardenCore` changes. Reason: a later registry, `AppModelTests` or scene file
  that imports two garden cores would need module-qualified names, and two public types of one name in the app's
  graph invite the wrong one by bare name. The +70 count and 142 → 212 are unchanged (no prefixed name exists).
  Changed everywhere outside "Open points for analyze": spec, plan, data-model, contract `curriculum.md`, tasks
  (T-001 name list, T-015, T-024, T-033 and others), the Facts collision bullet. The checklist keeps its evaluated
  names (CHK040 and CHK046, its lines 216 and 245), superseded here.
- **A4 (O5: serial seconds).** `recompile-measure` runs with `--no-parallel` (as `R03-G20-03.oracle-serial`), so
  the 10 s rule reads serial seconds; the 30 s rule is read from the parallel runs at T-039. Changed: T-037, plan
  §Run-checks, research D7, quickstart, spec §Nonfunctional.
- **A5 (O8: order).** An internal `finish(_:target:shape:band:seen:)` holds the stages after the "pg-key" level in
  the model's `finish` order (`compiler.py:264-302`: precheck → outOfBand, solve and `CurriculumAcceptance.accept`,
  ideas → untaught, key or fingerprint → duplicate). `candidate` calls it; T-027 and T-031 reach `untaught` and
  `duplicate` through it. The order fixes the stored `rejections` bytes, not only the digest. Changed: T-022, T-027,
  T-031, T-032, the frozen name list; contract `curriculum.md`; research D4; plan decisions.
- **A6 (O7: unfillable fixture).** The standard manifest with band index 0's attempts 1: slot 2's attempt 0 is the
  model's first draft, `blocked` (out.txt :150), so `compile` throws `exhausted(band: 0, level: 2, rejections:
  ["blocked": 1])`. Changed: T-016, contract `curriculum.md`.
- **A7 (tamper list).** T-029 now names all 30 tampers: S11 on an entry with moves ≥ 2 (`pg-021`; budget 0 on
  `pg-001` would be refused at S6), S12 copies the whole entry (a level alone would be refused at S8 or S9), and the
  remaining 11 are listed. Changed: T-029, contract `curriculum.md`.
- **A8 (O4: estimates).** `checkAuthored` runs one candidate (27 … 4,096 counter runs, about 0.03 s), so the
  compile is about 9.57 million runs, about 60 s serial, not 80 … 90 s; the two cheap authored cases are kept as
  separate cases (no merge, the table may only be split). Changed: T-036; research D7, D8, D10; plan; spec
  §Nonfunctional; quickstart.
- **A9 (O2: CI probe).** Confirmed: the CI probe asserts counts, reasons and invariants and prints acceptances.
  Changed: T-016 tag; plan §Probe lines note.
- **A10 (O3: oracle seconds).** Confirmed: T-023 and T-024 each print their half with "-" for the other. Changed:
  T-023 tag; plan §Probe lines.
- **A11 (O6: group f).** Confirmed and made normative: if `ci-mirror-e` reaches 459 s, a new group f with
  `PhaseGarden` alone (`ci-mirror-f`). Changed: T-046 tag; spec §CI group, §Exit gates; plan §CI; research D10.
- **A12 (manifest checks owner).** The contract listed the six invalid manifests under the compiler tests; T-029
  (agent F, `PhaseGardenCurriculumTests`) owns them. Changed: contract `curriculum.md` §Tests.
- **A13 (determinism scan).** T-033 scans `PG/Core` for `Date`, `random(`, `SystemRandomNumberGenerator`,
  `ProcessInfo`, `FileManager` and `#filePath` (none; `Bundle.module` only in `load()`), evidence for
  FR-R03G2103-002 beside the digest. Changed: T-033, the requirement map; T-036 (no absolute path printed).
- **A14 (`documented-api-vc`).** It subtracts the declarations of its own sources, so it cannot see
  `IndexPermutations`; T-042's `documented-api` over Phase Garden is the evidence. Changed: T-007.
- **A15 (`host-vc-math`).** Printed beside "512 tests in 67 suites" (no count asserted; +3 tests and +1 suite
  expected). Changed: T-009.
- **A16 (bootstrap order).** T-011 follows T-009's lift commit, so the lift-window runs compile no uncommitted Phase
  Garden hunk. Changed: T-011, Dependencies, Parallel execution.
- **A17 (authored attempt).** An authored entry's `attempt` is its recipe's search index k (model `attempt=k`).
  Changed: T-014; data-model; contract `curriculum.md`.
- **A18 (references).** `catalog.py:16-20` and :27 (not :16-17); `round3.md` rows 23223 … 23322; the Facts
  collision bullet lists all five lines per file. Changed: spec FR-008, FR-011; research; Facts.
- **A19 (model rerun).** T-002 runs the model with `python3 -B` (no `__pycache__` in the model directory); 53.7 s at
  analyze, the docstring's "about 3 minutes" is stale. Changed: T-002.
- **A20 (core-26 at a non-X gate).** CLAUDE.md rule 7 keeps iOS 26 for X gates; `core-26` stays because the lift
  changes `VisualCoreMath`, which every round's code uses, and it is one host package run, not an app pass (as
  R03-G20-03). Changed: plan §Run-checks rationale.
- **A21 (labels).** Inline "open point On" in task text is replaced by "analyze An"; the open-points section keeps
  its numbering for the record. Changed: T-016, T-023, T-036, T-037, T-046.
- **A22 (count).** The +70 counts distinct normalized lines (the tool keeps a set); a member line equal to one of
  the 142 is not counted again. Changed: contract `curriculum.md`.

## Reconcile amendments (2026-12-26)

T-050, from the installed code (4b62b10b8, 2e2c62bfb, 8d1e9121f) and the run-check logs; task IDs and ticks unchanged.

- **R1 (research §Tuning).** Filled from `probe-full`, `resource-write`, `recompile-measure`, `recompile-measure-r2`,
  `probe`, `host-core` … `host-core-r3`, `pin`, `pin-set`, `core-27`, `core-26` and `ci-mirror-c`: the grounding
  equal to the model in every count (accepted 248, 437, 123, 43, 5; counter runs included); the compile 74.35 s
  (bands 0.02, 0.06, 0.43, 5.90, 67.93 s) with attempts 58, 42, 116, 363, 5,341 and rejections equal to the model,
  Swift counter runs 1,155 … 8,609,119 beside the model's 1,819 … 10,397,987 (the model counts its authored search);
  digest 4bc24892… `equal`; 66,233 bytes; no tuning; 165 tests in 14 suites; simulators 53.8 s and 54.3 s; mirror
  397.6 s.
- **R2 (research D1, D6, D7, D8, D10).** "At implement" notes: the lift results; the explored maxima equal and the
  proof and oracle seconds; the compile at about 7.8 µs per counter run and the recompile split; the probe's three
  modes measured; group c 397.6 s, no move.
- **R3 (recompile table, research D7, contract `curriculum.md` §Fixtures).** `recompile-measure` (serial) put {band
  index 4, authored 0, slots 2…7} at 9.69 s and {slots 8…9} at 10.94 s; they were split into {authored 0, slots 2…4},
  {5…7}, {8} and {9}, giving 16 cases (planned 14); `recompile-measure-r2` every case byte-equal, longest 9.60 s
  (slot 17), 74.5 s in all. Task texts that say "14 cases" (§Lessons, the frozen name list, T-037) and spec.md :363
  stand as written; the installed table is the record.
- **R4 (contract `curriculum.md`).** Internal surface as installed: the manifest's ten bound constants,
  `standardID`, `standardIdeas`, `recipeProblem(_:index:)`; the decoder's `Place`, `checkPlaces`, `storedID`,
  `target(_:level:)`, `contrast(move:reason:target:level:)`; the compiler's `Manifest` alias,
  `GardenSketch.with(phases:stamina:)`, `sketch(of:)`, `syncingPhases`, `consistent`, `Accepted.placed(slot:attempt:)`;
  names unused by tests marked. The manifest checks in installed order (id slug first; links ≤ n · (n − 1); recipe
  band and position equal to the index's). Tests: 51 in 6 suites (24, 19, 1, 1, 4, 2) named one by one;
  `GardenCompilerFixtures` with seven members (three beyond the frozen list), `GardenFirstDraft`,
  `GardenCounterRange` (7 cases), `GardenSettledCase`, `GardenProbeCase`, `ProofRange`, `RecompileRange` with
  `AttemptPart`; the 70 public declarations unchanged (212 = 142 + 70, T-042).
- **R5 (contract `lifts.md`).** The installed header line, the tests' extra checks (stepping equals `all` for
  n = 0 … 8; [0, 1] → [1, 0]), the adopters' installed call lines (WW :318, NMR :225) and header lines (:43, :34), the
  installed results and the README paragraph at :674-677.
- **R6 (data-model.md).** Title no longer "(plan)"; the manifest check order; stored rejections; shape names,
  attempts and no narrowing; `with(phases:stamina:)`, `sketch(of:)`, `placed(slot:attempt:)`, the decoder helpers;
  case counts 8 and 16; the resource's size and digest; S4, S5 and the checks between S11 and S13 as installed.
- **R7 (plan.md).** The file table with installed sizes and commits; §As executed (agents, the lift, curriculum and
  platforms commits, the `build` and `host-core` failures with their test-side fixes, the "runs -" decision);
  measured proof, recompile, simulator and mirror times; reruns and checks not run; the additional PROBE lines;
  pre-mortem outcomes; "Measured against predicted" filled.
- **R8 (quickstart.md).** Commands as run (the CI-mode `probe` and `pin` added) with the measured value after each
  step; expected values replaced by the measured ones.
- **R9 (counter test, T-012, resolved at implement).** `host-core` and `host-core-r2` failed on three
  `counterEqualsAPlainEnumeration` cases (band index 3 k 10, band index 4 k 19 and 23): every loop of these drafts
  syncs inside a horizon shorter than the loop, so no carrier level exists (the level refuses `startSolved`) and the
  test's plain enumeration had no level; the compiler already answered `blocked`. The test now asserts `blocked` with
  no draw; `host-core-a2` and `host-core-a3` exit 0 with one digest. No source change.
- **R10 (test file headers).** No stale "not yet confirmed" model wording in the six new test files or the adopters'
  header lines; one doc comment at `PhaseGardenRecompileTests.swift:406` still reads "(provisional until
  `recompile-measure`)"; the lead fixed it to "(fixed by `recompile-measure`, 16 cases)" and reran `host-core-r4`
  and `pin-set-r2`; spec §Nonfunctional guardrails now says 16 cases (14 planned, two split).
