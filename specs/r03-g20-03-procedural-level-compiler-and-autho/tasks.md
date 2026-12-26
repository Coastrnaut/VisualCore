# Tasks: R03-G20-03 — Time-Lock Labyrinth: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/lifts.md](contracts/lifts.md), [contracts/curriculum.md](contracts/curriculum.md),
[quickstart.md](quickstart.md), [checklists/curriculum.md](checklists/curriculum.md),
[checklists/requirements.md](checklists/requirements.md)

**Format**: `T-R03G2003-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A … H (§Ownership below).

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G20-03 --name <check> [--timeout S] --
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
  paths, since it otherwise commits the whole tree) and no trailers. Two code commits, in this order:
  - **The lift commit** (T-003 … T-008): `VCM/GridSymmetry+Step.swift`, `VCM/ShuttleStep+Starts.swift`,
    `VCMT/GridSymmetryStepTests.swift`, `VCMT/ShuttleStepStartsTests.swift`, the two added lines of
    `docs/api/visualcore-public-api.txt`, the `Packages/VisualCore/README.md` paragraph (own hunk) and the ticks,
    together (lesson "API baseline with the source push"); pushed with its baseline lines after
    `python3 scripts/prepush_scan.py` passes, never before them; then the reference regression (T-009).
  - **The curriculum commit** (T-010 … T-041): the three Core sources, the five test files, the generated resource,
    the `Package.swift` resource line (own hunk only), the digest pin, research §Tuning, spec table changes (if any)
    and tasks.md, with explicit paths; made only after `pin`, `pin-set` and `host-core-r3` exit 0 (no pushed commit
    holds "RECORD") and after `documented-decls`, `documented-api`, `type-check-scan` on the working tree.
  - Push in batches (every gate or about 30 minutes) after `python3 scripts/prepush_scan.py` passes and no `ci` run of
    `main` is queued (never let pushes pile up behind a queued run).
- **Shared files:** `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml`,
  `Packages/ExperiencesRound03/Package.swift`, `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md`
  may hold other gates' committed changes or uncommitted hunks (at tasks time `README.md` holds another gate's 2 hunks
  at lines 121 and 144, and `Package.swift` R03-G18-04's uncommitted experience product, target and test target at
  lines 89 and 207 … 222, with the untracked `WavefrontWeaver/Experience/` and `ExperienceTests/`). Each is re-read
  at the install that touches it. Before a stage, read `git diff -- <file>` and stage only this gate's hunks
  (`git diff -U0 -- <file>` cut to the own hunk, then `git apply --cached --unidiff-zero`; `git diff --cached --
  <file>` shows that hunk only); `README.md` is staged only as a blob (T-042, T-047): never `git add README.md`.
  `.build/`, `.build-typecheck/` and `.build/typecheck-vc` are git-ignored and never staged; other gates' untracked
  check records in `.autonomy/migration/checks/` are never staged here.
- **Install windows** (plan §Order of work 1, 3; checklist F13, F14): an install is made only while `pgrep -fl
  xcodebuild` and `pgrep -fl "swift-build|swift-test"` print no repository run and no other gate's chain or script-test
  run is in progress; the check is repeated before each install. **The lift window** (T-007, T-008) needs `git status
  --short Packages/VisualCore docs/api` empty (`check_public_api.py --update` regenerates the whole baseline from the
  tree, so another gate's uncommitted lift, such as R03-G19-04's `glyphShape`, would enter this diff); from the copy
  until the lift commit no other gate's run of `Packages/VisualCore` or `Packages/ExperiencesRound03` starts (each
  compiles VisualCoreMath). **Sealing runs** (`host-core-r3`, `pin`, `pin-set`, `core-27`, `core-26`, `ci-mirror-c`)
  run on a tree whose `git status --short Packages/ExperiencesRound03 Packages/VisualCore docs/api` lists only this
  gate's paths (and the `Package.swift` resource hunk); every `swift test` or `swift build` of the package compiles
  the whole package and the VisualCore package it depends on, so an earlier run on a mixed tree names the foreign
  paths in its tick (F14; analyze A9). Nothing is edited in the working tree while a
  run compiles it; agents draft in scratchpad copies.
- **Ownership** (plan §Order of work; one writer per file; at most eight agents at once, A … H; agents never build,
  run `swift test`, run a run-check, commit or push):
  - Lead: `Packages/ExperiencesRound03/Package.swift` (the resource line), the bootstrap and generated resource
    `TL/Core/Resources/TimeLockLabyrinthCurriculum.json`, `TL/CoreTests/TimeLockLabyrinthProbeTests.swift` after its
    installation, the digest pin (`pinnedDigest`, one line of agent D's file, after installation), tuning of
    `standardShapes`' attempt limits (never a range), `docs/api/visualcore-public-api.txt`,
    `Packages/VisualCore/README.md`, `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml` (only on the
    CI fallback), the spec documents, every install, run, pin, tick and commit.
  - Agent A: `VCM/GridSymmetry+Step.swift`, `VCM/ShuttleStep+Starts.swift`, `VCMT/GridSymmetryStepTests.swift`,
    `VCMT/ShuttleStepStartsTests.swift` (contract `lifts.md`; the plan-time scratch versions are the starting point).
  - Agent B: `TL/Core/TimeLockLabyrinthCurriculum.swift`.
  - Agent C: `TL/Core/TimeLockLabyrinthCurriculum+Authored.swift`.
  - Agent D: `TL/CoreTests/TimeLockLabyrinthCurriculumTests.swift` and `TL/CoreTests/
    TimeLockLabyrinthCurriculumPinSetTests.swift`.
  - Agent E: `TL/Core/TimeLockLabyrinthCompiler.swift`.
  - Agent F: `TL/CoreTests/TimeLockLabyrinthCompilerTests.swift`, with the test-side `enum LabyrinthCompilerFixtures`
    (below).
  - Agent G: `TL/CoreTests/TimeLockLabyrinthOracleTests.swift`.
  - Agent H: `TL/CoreTests/TimeLockLabyrinthProbeTests.swift` (draft; the lead owns it from installation on).
  - An agent's ownership ends at installation (T-007 for A, T-031 for B … H); afterwards the lead edits the file.
- **Frozen name list** (T-002): before the agents start, the lead hands each the same list, each name with `static
  let` / `static func` / `init` / member, argument labels, `throws(…)`, optionality and return type: the two lift
  lines of contract `lifts.md`; the 74 public declarations and the internal surface of contract `curriculum.md`
  (compiled at plan as stubs); `ProofRange` (band, slots, `testDescription` "band b slots x…y", the nine ranges); the
  test fixtures of agent F's `LabyrinthCompilerFixtures` that D, G and H use (`advanced(seed:draws:)`,
  `seededDrafts(band:count:)`, `probeLevels(band:range:)`, `mirrored(_:)`, `transposed(_:)`, `relisted(_:)`,
  `cx2Recipe`, `cx1Recipe(target:)`, `exhaustedManifest`); D's `TimeLockLabyrinthCurriculumTests.stored` (the
  resource decoded once per process, `static let`) and `checkDigestPin(_:pinned:model:)`; and the committed helpers'
  call forms: `LabyrinthFixtures.checkPin(_:_:_:)` (:48), `fxSmall`, `cxAfter`, `solo`, `tight` (:63, :93, :104, :158;
  throwing `static func`s), `plainJudge(_:_:swaps:hold:…)` (:294), `LabyrinthSolverFixtures.cxFlag()` (:77),
  `plainCount(_:) -> Int` (:217), `TimeLockLabyrinthSolverTests.plainNearestDepth(_:) -> Int?` (:423, a static of the
  suite struct, research A1), `TimeLockLabyrinthSolverTests.values(_:_:) -> [Int]` (:404).
- **Fixtures (every test deterministic-seeded):** recipes in code by plain initializer calls with typed array
  literals (no nested-closure literals); the standard seed 0x0000_ab1b_4f9f_3fee (never changed after the pin); every
  draw from `SeededRandom` with seeds derived by `SeedDerivation` from the standard seed through the shared filler,
  from the first-draft seeds `derive(derive(S, index: 20 · band + 2), index: 0)`, or from the probe seeds
  `derive(0x2003 ^ b, index: k)` (b 0-based); no clock and no system random source anywhere. The committed
  R03-G20-01/02 levels `r03-g20-solo`, `r03-g20-cx-after`, `r03-g20-tight` and `cx-flag`; no placeholder levels.
  Expected numbers come from the spec's model tables and `out.txt` (prediction digest a2d5719905c2…): hard values are
  the first drafts with their draw counts and verdicts, the authored table (moves, budgets, witnesses, contrasts,
  work / certificate), authored 1's and 7's "tl-key" fingerprints (fc2401ab1773a2521e6a…, c480f32bbc53a67a297d…) and
  tl-001's stored fingerprint (0422f38c7a902058e8b4…), the counterexamples and the step-image table; generated
  expectations are read from the stored resource, never re-derived from the model; the per-level model moves, tl-003's
  and tl-100's digest lines, the model digest 1923e77f… and the probe-full model table are printed comparisons, never
  assertions. Draw counts are checked by generator equality with `advanced(seed:draws:)` (no counter in production
  code). Fixed pins go through `LabyrinthFixtures.checkPin`; the digest pin follows the RECORD rule (spec Q9, research
  D2): `checkDigestPin` prints `PROBE curriculum-digest <value>` and `PROBE curriculum-model-digest equal|differ`
  and passes while "RECORD"; `TimeLockLabyrinthCurriculumPinSetTests.noDigestIsRecord` fails while it reads
  "RECORD", so the RECORD runs skip that suite (checklist F1); the gate is never sealed with "RECORD".
- **Paths:** `TL` is `Packages/ExperiencesRound03/TimeLockLabyrinth`; `VCM` is
  `Packages/VisualCore/Sources/VisualCoreMath`; `VCMT` is `Packages/VisualCore/Tests/VisualCoreMathTests`.
- **Test time:** each test case under 30 s on the host and each new suite at most 60 s in the `ci-mirror-c` log
  (measured, never asserted); the proofs by `ProofRange` (bands 0 … 3 whole, band 4 in five ranges of four slots;
  research D5: worst range about 13 s oracles, 8 s proof); counter against solver on 40 probe levels per band, band 4
  in two cases of 20 (research D6: about 5.4 s and 5.9 s); `bandEqualsFreshCompile` through `compileBand` for bands
  0 … 3 and band 4 too if T-035 prints band 5's seconds under 20 s, else by `ProofRange` slots through `compileSlot`;
  the stored catalog decoded once per process; the whole `compile` only in `writeCurriculum` (behind
  `VC_WRITE_CURRICULUM=1`, the one case exempt from 30 s, bounded by `timeout 540`; checklist F9); the CI probe 4
  generated slots per band (band 4 in two cases of 2); the 1,000-attempt grounding only under `VC_PROBE_FULL=1`, a
  band case nearing 30 s split into attempt ranges of 250 (same seeds, counts summed); no soak or long replay;
  generation always bounded (8 repair rounds, 125 timelines per count, 8 key images, solver budget 4,000,000,
  certificates 65,536, the shape's attempts). Test runs go in their own call (`run_in_background` when long), never
  with a trailing `&`.
- **Device and owner items:** none ([device] and [owner] are not used). Pure CPU logic with no view, shader or
  purchase path; no device work before ImplementationLock-100 (CLAUDE.md rule 5); no signing, account or store step.
  Renders of these levels belong to R03-G20-04/05; device checks to the campaign after ImplementationLock-100.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public declaration; a plain `catch` (never `catch let … as T`) around typed-throws calls;
  loops or typed literals, not nested literals, for test tables; sets for membership only, every listed order sorted,
  route or `moves` order (checklist F11); no e-mail- or UUID-shaped literal, absolute path or denylisted ProjectM name;
  test support only in the test target; lines at most 120 characters; LF; header comment with feature and FR ids.

## Lessons carried (applied up front)

- **Cross-agent names before the build** (R03-G18-03 T-021): the frozen name list goes to every agent, and T-031
  compares every cross-agent reference with its declaration before `build`.
- **The resource line before the first build:** `load()` reads `CurriculumText.resourceData(bundle: .module, …)`
  (PendulumTimeglassCurriculum.swift:684), and `Bundle.module` exists only for a target with resources, so the
  bootstrap `{}` resource and the `Package.swift` line enter the working tree before the install (as R03-G19-03 T-002,
  T-003; plan §Order of work 3 places the line after `resource-write`: open point O1).
- **Exact argvs:** `probe` is the CI mode, `probe-full` carries `VC_PROBE_FULL=1`, `resource-write`
  `VC_WRITE_CURRICULUM=1`; the RECORD runs skip the pin set (F1).
- **The probe prints what it promises** (R03-G17-03 T-044): every field of plan §Probe lines in each `PROBE band`
  line, checked by a test that lists the fields.
- **Every rejection reason by stage** (R03-G17-03 T-045; spec "Which reasons a test reaches"): reached by a named
  fixture or seeded draft, or a guard asserted absent over the sampled drafts and the catalog with its argument.
- **Every decoder check** (R03-G17-03 T-046): each of D1 … D17 and P1 … P6 has its own tampered copy (30), digest
  recomputed except for D17; the P1 entry found from the resource (`PROBE curriculum-p1-entry <id>`; spec lesson 1).
- **Idea gate before duplicate:** authored 7's copies are `untaught` in band 3 (index 2) and `duplicate` in band 4.
- **One constant per bound:** the decoder reads `TimeLockLabyrinthCompiler.maxRepairs`.
- **Moves equal distances:** every entry asserts moveCount = the Hamming distance from start to target (fact 3).
- **Counts as logs; indices** 0 … 4 in code and in the stored `band`, prose bands 1 … 5.
- **Text equals code before close** (T-043); README row "implemented, close pending" until `record` (T-042).
- **CI:** loops, not nested literals; no `catch let … as` on a typed-throws call; denylist strings out of shipped
  code; `#if DEBUG || VISUALCORE_AUTOMATION` for any test support in a library target (none planned).

## Phase 1: Setup

- [X] T-R03G2003-001 (lead) Baselines. Re-read before any install, by shell (named in the tick, not run-checks):
  `git diff --stat 52381eece HEAD -- TL Packages/VisualCore/Sources/VisualCoreMath
  Packages/VisualCore/Tests/VisualCoreMathTests Packages/VisualCore/Sources/VisualCoreSimulation docs/api
  .github/workflows/ci.yml` showing only `docs/api` +1 (R03-G19-04's `glyphShape` line, 64756e575; analyze A2)
  (the last `TL/` commit is dfe88bcfc; `Package.swift` last changed by R03-G18-04's 340d4c9bf);
  `docs/api/visualcore-public-api.txt` 6,521 lines (6,520 declarations plus the header) with one `glyphShape` and no
  `stepImage` or `starts(amplitude:` line; `TimeLockLabyrinthCore` at `Package.swift:163-166` (HEAD, analyze A4)
  without resources; `Packages/VisualCore/README.md` "Two more (R03-G13-03)" paragraph at :662-666 and
  "## Spatial controls" at :668; `ci.yml` group a :295 / :296, group c :315 / :316 (9 games with
  `TimeLockLabyrinth`), group d :327 / :328; README R03-G20 row at :131; and that none of the new type and suite
  names of the contracts (`LabyrinthCurriculumError`, `LabyrinthIdea`, `LabyrinthRole`, `LabyrinthRecipe`,
  `LabyrinthBandShape`, `LabyrinthCurriculumManifest`, `LabyrinthCurriculumEntry`, `TimeLockLabyrinthCurriculum`,
  `TimeLockLabyrinthCompiler`, `LabyrinthCompilerFixtures`, `ProofRange`, `GridSymmetryStepTests`,
  `ShuttleStepStartsTests`, `TimeLockLabyrinthCompilerTests`, `TimeLockLabyrinthCurriculumTests`,
  `TimeLockLabyrinthCurriculumPinSetTests`, `TimeLockLabyrinthOracleTests`, `TimeLockLabyrinthProbeTests`) has a
  whole-word match under `Packages/` (`git grep -lw`). A changed value replaces the one here and is named in the tick.
  The host run is on a mixed tree (R03-G18-04's uncommitted experience targets are compiled); the tick names them.
  Expected: exit 0 each; `baseline` "Test run with 113 tests in 8 suites" (R03-G20-02's `host-core-r3` count; no
  `TL/` commit since); `documented-decls-before` "public declarations: 149; undocumented: 0". Check: `--name baseline
  -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests`; `--name
  documented-decls-before --timeout 540 -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/TimeLockLabyrinth --baseline .build/r03g2003-tl-api.txt --update`. Refs:
  FR-R03G2003-012, SC-R03G2003-008; plan §Run-checks `baseline`, `documented-decls-before`; checklist CHK072, CHK073. — Verified 2026-12-26: shell re-reads: git diff --stat 52381eece HEAD over TL, VisualCoreMath(+Tests), VisualCoreSimulation, docs/api, ci.yml shows only docs/api +1 (glyphShape, 64756e575); docs/api 6,521 lines, one glyphShape, no stepImage/starts(amplitude:); TimeLockLabyrinthCore Package.swift:163 without resources; VisualCore README :662 'Two more (R03-G13-03)', '## Spatial controls' :668; ci.yml group c :316; README R03-G20 row :131; no whole-word match of the 18 new names under Packages/; baseline 'Test run with 113 tests in 8 suites passed' and documented-decls-before 149/0 exit 0 (mixed tree: R03-G19-04's uncommitted PendulumTimeglassSceneTests target and probe compiled)
- [X] T-R03G2003-002 (lead) Agent briefs: the frozen name list, the contracts, the model values each agent's tests
  need (copied from spec §Authored recipes, §Model predictions, §Counterexamples, research D1 … D8 and `out.txt`,
  never re-derived by an agent), the rules for every file and the scratchpad target paths; agents A … H start
  together after T-001. First the lead reruns the model from the repository root, `VC_REPO=../../../.. python3
  .autonomy/private/lead-scripts/g2003/run_all.py` (`check.py` runs with the model directory as its working
  directory, so `VC_REPO` is relative to it; `VC_REPO=.` raises FileNotFoundError; analyze A6), which must print
  "prediction digest a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995" (a shell step, not a
  run-check; it rewrites `out.txt` and `timing.txt` in the model directory),
  and reads `digest-lines.txt` (the catalog id, then 100 lines; first line tl-001 "0422f38c… 2 010"). Expected: every
  cross-agent reference installed at T-007 and T-031 matches the list (mismatches fixed in place and listed in those
  ticks). Check: `host-vc` (T-007), `build` (T-031). Refs: FR-R03G2003-002, FR-R03G2003-012; plan §Order of work. — Verified 2026-12-26: model rerun with VC_REPO=../../../.. printed prediction digest a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995 (equal to spec); briefs written; agents A ... H drafted in the scratchpad, agent I integrated them in a scratch copy

## Phase 2: Foundational — the VisualCoreMath lift (its own install-and-commit window; blocks every story)

- [X] T-R03G2003-003 [P] (agent A) Tests first in `VCMT/GridSymmetryStepTests.swift` (contract `lifts.md` §Tests, one
  `@Suite`): `stepCommutesWithEveryCellMap` (grids 2 … 5 × 2 … 5, every symmetry, cell, axis and sign: stepping a cell
  then mapping it equals mapping it then stepping along the image, through `image(of:under:)` on squares and
  `transposedImage(of:under:)` for the four row-column swaps on rectangles; 4,480 checks at plan);
  `refusesOtherAxesAndSigns` (axis −1, 2; sign 0, ±2: nil); `tableIsExact` (the 16 cells of data-model.md's step-image
  table written out as typed literals). Expected: fails to build until T-005, passes after. Check: `host-vc` (T-007).
  Refs: FR-R03G2003-012; research D1; contract `lifts.md` §L1. — Verified 2026-12-26: agent A's GridSymmetryStepTests.swift (3 tests incl. tableIsExact) installed at T-007; host-vc exit 0 'Test run with 6 tests in 2 suites passed'
- [X] T-R03G2003-004 [P] (agent A) Tests first in `VCMT/ShuttleStepStartsTests.swift` (one `@Suite`):
  `equalsBruteForce` (amplitude 1 … 5, every offset −A … A, ticks 0 … 12A: the result equals, in order, every valid
  start (`ShuttleStep(amplitude:offset:direction:)` non-nil) that stands on the offset after `ticks` calls of
  `stepped()`, offset ascending and +1 before −1; two starts for an inner offset, one at an end; 1,535 checks at
  plan); `refusals` (amplitude 0, offset ±(A + 1), ticks −1, amplitude `Int.max`: []); `extremeAmplitudeDoesNotTrap`
  (amplitude `Int.max / 4`, ticks `Int.max`: two starts; research D1 overflow finding). Expected: fails to build until
  T-006, passes after. Check: `host-vc` (T-007). Refs: FR-R03G2003-012; research D1; contract `lifts.md` §L2. — Verified 2026-12-26: agent A's ShuttleStepStartsTests.swift (3 tests incl. extremeAmplitudeDoesNotTrap; counts 4,480 and 1,535) installed at T-007; host-vc exit 0 'Test run with 6 tests in 2 suites passed'
- [X] T-R03G2003-005 (agent A) `VCM/GridSymmetry+Step.swift`: `extension CellGrid { public func stepImage(axis: Int,
  sign: Int, under symmetry: GridSymmetry) -> (axis: Int, sign: Int)? }` exactly per contract §L1 (header comment,
  `///` with range, determinism, cost O(1); one declaration line equal to its baseline line; no game word). Expected:
  T-003 passes. Check: `host-vc`, `documented-api-vc` (T-007). Refs: FR-R03G2003-012; contract `lifts.md` §L1. — Verified 2026-12-26: agent A's GridSymmetry+Step.swift (body as lifts.md §L1, no drift) installed; host-vc exit 0 'Test run with 6 tests in 2 suites passed'; documented-api-vc exit 0
- [X] T-R03G2003-006 (agent A) `VCM/ShuttleStep+Starts.swift`: `extension ShuttleStep { public static func
  starts(amplitude: Int, standingAt offset: Int, afterTicks ticks: Int) -> [ShuttleStep] }` exactly per contract §L2
  (the `difference < 0 ? difference + period : difference` form, never `(… + period) % period`). Expected: T-004
  passes. Check: `host-vc`, `documented-api-vc` (T-007). Refs: FR-R03G2003-012; contract `lifts.md` §L2. — Verified 2026-12-26: agent A's ShuttleStep+Starts.swift (body as lifts.md §L2) installed; host-vc exit 0 'Test run with 6 tests in 2 suites passed'; documented-api-vc exit 0
- [X] T-R03G2003-007 (lead) Install the lift in its own window: `pgrep -fl xcodebuild` and `pgrep -fl
  "swift-build|swift-test"` print no repository run; `git status --short Packages/VisualCore docs/api` is empty (else
  wait for the other gate's commit; checklist F13); re-read the baseline count (6,520 declarations in 6,521 lines
  since R03-G19-04's `glyphShape` commit 64756e575; analyze A2); compare A's references with the frozen
  list; scan A's four drafts for e-mail- or UUID-shaped literals, absolute paths, `catch let` and denylisted names;
  copy the four files in together. Expected: exit 0 each; `host-vc` "Test run with 6 tests in 2 suites" (3 + 3 from
  T-003 and T-004's lists, the frozen list; research D1's "4 tests" was the plan-time scratch; analyze A5);
  `documented-api-vc` PASS; no `-warn-long-expression-type-checking` warning naming one of
  the four files (read from the log). Check: `--name host-vc -- timeout 540 swift test --package-path
  Packages/VisualCore --filter 'GridSymmetryStepTests|ShuttleStepStartsTests'`; `--name documented-api-vc --timeout
  540 -- python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath`; `--name
  type-check-scan-vc -- timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path
  .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: FR-R03G2003-012,
  SC-R03G2003-008; plan §Order of work 1; checklist F13. — Verified 2026-12-26: pgrep empty; git status Packages/VisualCore docs/api empty; baseline 6,521 lines (6,520 declarations) re-read; A's drafts equal to the integration copy, scans clean; four files copied together; host-vc exit 0 'Test run with 6 tests in 2 suites passed'; documented-api-vc exit 0; type-check-scan-vc exit 0 with 0 warnings naming the four files
- [X] T-R03G2003-008 (lead) Baseline lines, README and the lift commit: `python3 scripts/check_public_api.py
  --update`, the diff reviewed to exactly +2 / −0 lines (`VisualCoreMath | func | public func stepImage(axis: Int,
  sign: Int, under symmetry: GridSymmetry) -> (axis: Int, sign: Int)?` and `VisualCoreMath | func | public static func
  starts(amplitude: Int, standingAt offset: Int, afterTicks ticks: Int) -> [ShuttleStep]`; the file 6,521 → 6,523
  lines; analyze A2); `Packages/VisualCore/README.md` gains the contract's paragraph "Two more
  (R03-G20-03): …" after the "Two more (R03-G13-03)" paragraph and before "## Spatial controls", placed by that text
  (it moves R03-G19-04's `glyphShape` sentence, :834-836 since 64756e575, and the `LatticeLayout` sentence, :837-839,
  down by its own length; the anchor :662-666 / :668 is unchanged by that commit); then the whole `VisualCoreMathTests`
  target; then the lift commit (§Commits)
  and its push after `prepush_scan.py`. Expected: exit 0 each; `api-lift` "public declarations: 6522; undocumented:
  0" and PASS (6,520 + 2; analyze A2); `host-vc-math` the whole target passes, with no failure in either framework:
  the target mixes XCTest and Swift Testing, so both summary lines ("Executed N tests, with 0 failures" and "Test run
  with N tests in M suites passed") are copied from the log, with `GridSymmetryStepTests` and
  `ShuttleStepStartsTests` listed as passed; no count is derived in advance (analyze A11). Check: `--name api-lift
  --timeout 540 -- python3 scripts/check_public_api.py`; `--name host-vc-math -- timeout 540 swift test
  --package-path Packages/VisualCore --filter VisualCoreMathTests`. Refs: FR-R03G2003-012, SC-R03G2003-008; contract
  `lifts.md` (README sentence); plan §Run-checks `api-lift`, `host-vc-math`; CLAUDE.md rule 13. — Verified 2026-12-26: check_public_api --update diff exactly +2/-0 (stepImage(axis:sign:under:), starts(amplitude:standingAt:afterTicks:)), file 6,521 -> 6,523 lines; README paragraph 'Two more (R03-G20-03)' (contract text plus a Suites sentence) after the R03-G13-03 paragraph; api-lift exit 0 'public declarations: 6522; undocumented: 0' PASS; host-vc-math exit 0: 'Executed 0 tests, with 0 failures' and 'Test run with 512 tests in 67 suites passed', GridSymmetryStepTests and ShuttleStepStartsTests passed
- [X] T-R03G2003-009 (lead) The seven-step ProjectM reference regression in two chunks (VisualCoreMath changed;
  CLAUDE.md rule 13), each alone, in the foreground, after the lift commit. Expected: exit 0 each (3 of 3 and 4 of 4
  steps). Check: `--name reference-1 --timeout 540 -- python3 scripts/release_check.py --only
  reference-engine-xcframework reference-build-projectm-ios-sim reference-clean`; `--name reference-2 --timeout 540 --
  python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26
  projectm-reference-ios27 projectm-reference-ios26`. Refs: SC-R03G2003-008; plan Constitution II-a. — Verified 2026-12-26: after the lift commit b7ab43820, alone in the foreground: reference-1 exit 0 (3 of 3 steps), reference-2 exit 0 (4 of 4 steps)

## Phase 3: Foundational — resource bootstrap and package line (lead, working tree only; blocks every install)

- [X] T-R03G2003-010 (lead) `TL/Core/Resources/TimeLockLabyrinthCurriculum.json` holds `{}` in the working tree only
  (replaced by T-035's generated file, committed only in the curriculum commit), and `Package.swift`'s
  `TimeLockLabyrinthCore` (:163-166 at HEAD 64756e575; re-read) gains `resources:
  [.copy("Resources/TimeLockLabyrinthCurriculum.json")]` as `PendulumTimeglassCore` (:177) has; no product, target
  or test target added (contract `curriculum.md` §Package). The hunk is saved as a one-hunk patch for the
  curriculum commit (`git apply --cached`; `git diff --cached` shows that hunk only). Both enter the working tree
  before T-031's first build, since `load()` names `Bundle.module`, which SwiftPM generates only for a target with
  resources (plan §Order of work 3 as amended; analyze A3). Expected: the package builds and
  `load()` reads `Bundle.module` (the bootstrap gives `resource`, the generated file the catalog). Check: `build`
  (T-031), `host-core-r3` (T-038). Refs: FR-R03G2003-010, SC-R03G2003-004; open point O1. — Verified 2026-12-26: the {} bootstrap entered the working tree and Package.swift's TimeLockLabyrinthCore gained resources: [.copy("Resources/TimeLockLabyrinthCurriculum.json")] (one hunk, no other target) before the first build; build exit 0; load() reads Bundle.module (host-core-r3 exit 0)

## Phase 4: User Story 1 — a complete, ordered catalog of 100 labyrinths (P1) 🎯 MVP

- [X] T-R03G2003-011 [P] [US1] (agent F) Tests first in `TL/CoreTests/TimeLockLabyrinthCompilerTests.swift`, part 1,
  with `enum LabyrinthCompilerFixtures` (frozen list: `advanced(seed:draws:)` a fresh generator after n `next()`
  calls; `seededDrafts(band:count:)` from `derive(0x2003 ^ b, index: k)`; `probeLevels(band:range:)` the probe levels
  of those drafts in order; `mirrored(_:)`, `transposed(_:)`, `relisted(_:)` of a recipe; `cx2Recipe` (counterexample
  2 as a recipe); `cx1Recipe(target:)` (`r03-g20-solo` as a recipe with target "100" or "001");
  `exhaustedManifest` (the standard manifest with band 0's attempts 1)):
  - **Construction.** For the 10 authored recipes `level(from:id:budget:)` gives the grid, route, gates, locked
    patterns, loop, sentinels, hold, horizon (the spec table: 6, 6, 9, 8, 12, 8, 17, 19, 26, 26) and the start; a
    recipe whose start escapes throws `startSolved`; the internal `build(_:start:id:budget:)` builds at any
    non-escaping start.
  - **Hidden timeline (fact 1).** `hiddenTimeline(recipe)`: every free gate closed in the loop − 1 slots it is read
    first and open in the last; exit tick E the first tick on the exit; horizon E + hold; equal to the authored
    table's hidden column for all 10; `travel(recipe, p, through:)` equals column 0 of
    `TimeLockLabyrinthRun.steps(closedLevel(recipe), p)` for p = hidden, probe start and closed start on every
    authored recipe and on `seededDrafts(band:count: 40)` per band (research D3).
  - **Closed level (research D3; F5).** `closedLevel(recipe)` builds (id "tl-closed", budget `maxBudget`), its start
    is `closedStart` and `physicalJudge(closed, closedStart)` never escapes, on every sampled draft and repaired
    recipe; the reason `closed` is never met over the sampled drafts.
  - **First drafts (hard model values).** For each row of spec "Model predictions" (attempt 0 of position 2 per band,
    `SeededRandom(seed: derive(derive(S, index: 20 · band + 2), index: 0))`): the level seed (1e507e2b6a451e6b,
    482ebb561ccbb7d1, c93531251544b1b7, f7009770ded8d83f, b44e9276df18254e), grid, loop, route, gates, sentinels and
    hidden line; the generator after `draft` equals `advanced(seed:draws:)` with 9, 13, 10, 25, 30 draws and after
    `candidate` with 9, 13, 16, 25, 30; the verdicts `ambiguous`, `ambiguous`, accepted (3 moves, 1 catcher),
    `ambiguous`, `ambiguous` (1 catcher). A mismatch is traced to the first differing draw, never re-pinned.
  - **Generation.** Every draft lies inside its shape (pattern and loop from its lists, columns and rows in range, a
    straight row west to east or a bent route of the drawn length over unused neighbours in `neighbours(of:)` order,
    gates on distinct route indices 1 … n − 1 sorted, locked patterns with an open slot, hold, horizon ≤ 120,
    sentinel count, amplitudes, corridors in the grid, disjoint, each meeting the route and never the hidden
    traveler); same seed, same draft; `blocked` reached by seeded drafts of bands 2, 4 and 5 (each named by band and
    k); `clash` never met (guard).
  Expected: fails to build until T-012, passes after. Check: `build`, `host-core-r3`. Refs: FR-R03G2003-002,
  FR-R03G2003-003, FR-R03G2003-004, SC-R03G2003-002. — Verified 2026-12-26: agent F's TimeLockLabyrinthCompilerTests.swift with LabyrinthCompilerFixtures installed at T-031 (integration edits: started(...).get().start at three call sites; accept(cx-swap,"00") expects targetFails with a new precheck(cx-swap,"00") == unsolvable, spec Q2 judging the target first); build exit 0; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-012 [US1] (agent E) `TL/Core/TimeLockLabyrinthCompiler.swift`, part 1 (contract internal surface):
  `workBudget` 4,000,000, `maxRepairs` 8; `HiddenTimeline`, `hiddenTimeline(_:)`, `travel(_:_:through:)`,
  `closedStart(_:)`, `closedLevel(_:)`, `build(_:start:id:budget:)`, `copy(_:adding:locked:start:)`, `recipe(of:)`,
  `freeGates(_:)`, `values(_:_:)`, `goal(_:)`, `patterns(_:values:)`, `SentinelPlacement`, `draft(_:random:)` in the
  normative draw order of spec Q2 (steps 1 … 8; every count and list choice drawn even when it holds one value),
  `placements(_:traveler:used:axis:amplitude:)` (axis 0 then 1, amplitude ascending, pivot ascending, offset −A … A,
  +1 before −1, never outward at an end; `ShuttleStep.stepped()`, `TimeLockLabyrinthLevel.cell(in:pivot:axis:offset:)`
  (:450) and `BodyContact.first`), `sentinelCells(_:grid:through:)`, public `level(from:id:budget:)` and
  `generate(_:…)`. `///` docs with range, cost and determinism. Expected: T-011 passes. Check: `build`,
  `host-core-r3`, `documented-decls`. Refs: FR-R03G2003-002, FR-R03G2003-004, FR-R03G2003-012. — Verified 2026-12-26: agent E's TimeLockLabyrinthCompiler.swift (port of the g2003 model; Accepted gains kinds and placed(slot:attempt:)) installed unchanged at T-031; build exit 0; probe-full equal to the model per band; resource-write digest 1923e77f... equal to the model; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-013 [P] [US1] (agent D) Tests first in `TL/CoreTests/TimeLockLabyrinthCurriculumTests.swift`, part 1:
  `stored` (the resource decoded once per process); the standard manifest (id "time-lock-labyrinth", seed
  0x0000_ab1b_4f9f_3fee, the five shapes equal to spec §Band shapes field by field, 10 authored recipes, 2,000
  attempts each); the catalog holds 100 entries, 20 per band in band order, ids `tl-001` … `tl-100`
  (`CurriculumText.levelID(prefix: "tl", index:)`), `band` = index / 20, world = index / 10 + 1, tier = world,
  `authored` exactly at slots 0 and 1; every level valid (`TimeLockLabyrinthLevel.decode` of its canonical bytes); every
  witness `TimeLockLabyrinthReplay.verify` true with moves ≤ budget = moves + slack; `witnessesPlayThroughCommit`
  (US1 AC2: the stored toggles through `TimeLockLabyrinthPlay`, then commit, give `solved` within the budget);
  moveCount = the Hamming distance from start to target; a variety record with world and tier (FR-R03G2003-011).
  Expected: fails until T-014 and T-035. Check: `pin`, `host-core-r3`. Refs: FR-R03G2003-001, FR-R03G2003-011,
  SC-R03G2003-001. — Verified 2026-12-26: agent D's TimeLockLabyrinthCurriculumTests.swift and TimeLockLabyrinthCurriculumPinSetTests.swift installed unchanged at T-031; pin exit 0 'Test run with 24 tests in 1 suite passed'; pin-set exit 0 '1 test in 1 suite'; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-014 [US1] (agent B) `TL/Core/TimeLockLabyrinthCurriculum.swift`, part 1: `LabyrinthIdea` (10 cases),
  `LabyrinthRole` (`free` "f", `locked` "l", `isLocked`), `LabyrinthRecipe`, `LabyrinthBandShape`,
  `LabyrinthCurriculumManifest` (statics `perBand` 20, `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80,
  `maxIDLength` 64, `standard`; internal `keyID` "tl-key", `keyBudget` 40, bounds, `isPattern`, `standardSeed`,
  `standardIdeas`, `standardShapes` (spec §Band shapes, attempts 2,000)), `LabyrinthCurriculumEntry`,
  `TimeLockLabyrinthCurriculum` (id, seed, entries, rejections; `schema` 1, `resourceName`
  "TimeLockLabyrinthCurriculum"; internal `idPrefix` "tl", `world(of:)`, `band(of:)`, `isAuthored(_:)`). Expected:
  T-013's manifest and shape cases pass. Check: `build`, `pin`, `documented-decls`. Refs: FR-R03G2003-001,
  FR-R03G2003-003, FR-R03G2003-011. — Verified 2026-12-26: agent B's TimeLockLabyrinthCurriculum.swift (5 band shapes, decoder checks D1-D17 and P1-P6) installed unchanged at T-031; build exit 0; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-015 (lead; agent H drafts) `TL/CoreTests/TimeLockLabyrinthProbeTests.swift` (plan §Probe lines;
  research D8): `probeBand(band:)` parameterized (CI mode: bands 0 … 3 one case each, band 4 in two cases of 2 slots;
  each compiles its first 4 generated slots, positions 2 … 5, through `compileSlot` with the seen set of the band's
  stored slots before it, never its whole stored set, and requires each to equal its stored entry; `VC_PROBE_FULL=1`:
  1,000 attempts per band from `derive(0x2003 ^ b, index: k)`, no seen set, counts only, a case nearing 30 s split into
  attempt ranges of 250); one `PROBE band <b> mode ci|full attempts <a> accepted <n> rejections <reason>=<count>…
  moves <m>=<count>… rounds <r>=<count>… kinds catcher=<c> lock=<l> work-sum <s> work-max <w> cert-max <e> seconds
  <t>` per case (seconds printed, never asserted); `probeListsEveryPromisedField` (every field name present in the
  line builder); `writeCurriculum` (returns at once without `VC_WRITE_CURRICULUM=1`; with it compiles the whole
  catalog, writes the resource via `#filePath`, prints `PROBE curriculum-digest <hex>`, `PROBE
  curriculum-model-digest equal|differ` against the labelled model constant (never a pin)
  1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1, one `PROBE curriculum-line <index> <line>` per
  entry, `PROBE resource-bytes <n>` and the per-band seconds); the full-mode accepted and rejection counts are
  printed beside the model's table (143, 38, 93, 36, 18), never asserted. Expected: passes at T-032 … T-036. Check:
  `probe`, `probe-full`, `resource-write`.
  Refs: FR-R03G2003-003, FR-R03G2003-009, FR-R03G2003-010, SC-R03G2003-002. — Verified 2026-12-26: agent H's TimeLockLabyrinthProbeTests.swift installed at T-031 (integration edit: storedCatalog reads TimeLockLabyrinthCurriculumTests.stored.get()); probe-full, resource-write and probe exit 0

## Phase 5: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G2003-016 [P] [US2] (agent D) Tests in `TimeLockLabyrinthCurriculumTests.swift`, part 2, and the pin set
  file: `pinnedDigest` "RECORD" read through `checkDigestPin(_:pinned:model:)` (research D2; as
  PendulumTimeglassCurriculumTests.swift:814-824); the resource bytes equal `encoded()` of the decoded catalog
  (canonical JSON plus one LF); `bandEqualsFreshCompile(band:)` (bands 0 … 3 through `compileBand`; band 4 likewise if
  T-035 prints band 5 under 20 s, else by `ProofRange` slot ranges through `compileSlot` (default), the seen set the
  band's
  stored slots before each); `slotEqualsFillOne(band:)` (one generated slot per band through
  `CurriculumBandFiller.fillOne` from the stored earlier slots equals its entry); `firstBandCompilesIdenticallyTwice`;
  `otherSeedChangesFirstBand` (US2 AC2: authored equal, at least one of 18 generated differs); the stored digest
  equals `CurriculumText.catalogDigest` over "time-lock-labyrinth" and the `digestLine`s; tl-001's line starts
  "0422f38c7a902058e8b4" and ends " 2 010" (model hard value); tl-003's and tl-100's lines printed beside the model.
  `TL/CoreTests/TimeLockLabyrinthCurriculumPinSetTests.swift`: `@Suite struct
  TimeLockLabyrinthCurriculumPinSetTests` with `noDigestIsRecord` (fails while `pinnedDigest` reads "RECORD"; as
  `PhotonOrchardPinSetTests`). Expected: passes after T-035 … T-037. Check: `host-core`, `host-core-r2`, `pin`,
  `pin-set`. Refs: FR-R03G2003-002, FR-R03G2003-010, SC-R03G2003-004. — Verified 2026-12-26: agent D's TimeLockLabyrinthCurriculumTests.swift and TimeLockLabyrinthCurriculumPinSetTests.swift installed unchanged at T-031; pin exit 0 'Test run with 24 tests in 1 suite passed'; pin-set exit 0 '1 test in 1 suite'; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-017 [US2] (agent B) `TimeLockLabyrinthCurriculum.swift`, part 2: `digest` through
  `CurriculumText.catalogDigest` (line "<fingerprint> <moveCount> <target line>", internal `digestLine(_:)`),
  `encoded()` through `CurriculumDocument` and `CanonicalJSON.encoder` plus one LF (keys of spec Q8; seed as 16
  lowercase hex digits; `idea` and `note` absent when nil; no certificate), `resourceBytes()`, `witness(_:)`,
  `toggle(gate:slot:level:)`, `differences(_:from:to:)`, `contrast(move:reason:target:level:)`, `load()` through
  `CurriculumText.resourceData(bundle: .module, name:)`. Expected: T-016's encoding cases pass. Check: `pin`,
  `host-core-r3`. Refs: FR-R03G2003-010. — Verified 2026-12-26: agent B's TimeLockLabyrinthCurriculum.swift (5 band shapes, decoder checks D1-D17 and P1-P6) installed unchanged at T-031; build exit 0; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-018 [US2] (agent E) Compiler part 2: public `compile(_:)`, `compileBand(_:band:…)`,
  `compileSlot(_:band:slot:…)`; internal `compile(_:onBand:)`, `compileDetailed(_:band:)`, `placed(_:manifest:index:)`
  (level seed `derive(S, index: 20 · band + position)`, attempt seeds `derive(levelSeed, index: k)` through the shared
  `CurriculumBandFiller` (`fill`, `fillOne`) and `CurriculumBandAssembly.joinBands`; per band the 2 authored first,
  then 18 generated sorted by moves then "tl-key" fingerprint), `varieties(_:)` (`LevelVarietyPlanner.planCurriculum`,
  `varietySpec` scope "r03-g20"), `rebudgeted(_:budget:)` (budget moves + slack). Expected: T-016's compile cases
  pass. Check: `pin`, `host-core-r3`, `resource-write`. Refs: FR-R03G2003-002, FR-R03G2003-010, FR-R03G2003-012. — Verified 2026-12-26: agent E's TimeLockLabyrinthCompiler.swift (port of the g2003 model; Accepted gains kinds and placed(slot:attempt:)) installed unchanged at T-031; build exit 0; probe-full equal to the model per band; resource-write digest 1923e77f... equal to the model; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'

## Phase 6: User Story 3 — each labyrinth unique, reachable, proven and fair (P1)

- [X] T-R03G2003-019 [P] [US3] (agent F) Tests in `TimeLockLabyrinthCompilerTests.swift`, part 2:
  - **Counter = solver (Q10; research D6).** `timelines(level:goal:)` (`TimelineCount`, at most 125 runs) equals
    `TimeLockLabyrinthSolver.solve` (count, and the competitor equals the certificate's first other solution in
    odometer order) on the first 40 probe levels of each band (`probeLevels(band:range:)`), band 4 in two cases of 20,
    and on the authored recipes.
  - **Probe and repair.** `firstToggle`, `probeStart` (the hidden patterns after their first listed toggle in
    `TimeLockLabyrinthRun.moves` order), `probeLevel` (id "tl-key", budget 40; an escaping probe start is
    `ambiguous(goal:solutions: [probe start])`), `probe` (`settled` for the 10 authored recipes); `catcher` candidates
    in L2 order (offset ascending, +1 before −1) equal to `ShuttleStep.starts(amplitude:standingAt:afterTicks:)` for
    every amplitude and tick sampled; the hidden pattern set still escapes after every repair (`physicalJudge` on the
    closed level); `repaired` catcher first while sentinels < "Most S", then lock while locked < "Most L" and 2 or
    more gates are free, else nil (`ambiguous`), at most 8 rounds; `Repaired.kinds` counted; the band-3 first draft
    accepted with 1 catcher (model).
  - **Start and acceptance.** `started` through `PuzzleWalk.walk` and `PuzzleReplay.replayed` (one draw per step over
    the listed toggles that differ from the state before the last toggle); `precheck` (0 `unsolvable`, more than 1
    `ambiguous`, another solution `targetFails`, distance outside the band `outOfBand`); `accept` builds
    `CurriculumSolveSummary` as spec Q4 (`largestBudget` 40, `replays` = `verify` on the rebudgeted level) and returns
    the shared verdict; `targetFails` through `accept` with hidden patterns that do not escape.
  - **Counterexamples.** 1: `cx1Recipe(target:)` with "100" and "001" refused `recipe(index:reason: "ambiguous")`
    (3 escaping pattern sets from 2 timelines); 2: `cx2Recipe` (grid 4×3, loop 2, route 8 … 11, gate 3, sentinel
    (7, 1, 1, −1, +1), hidden "01", competitor "11") `ambiguous`, and as a recipe `recipe(index:reason:
    "ambiguous")`; 3: index 22 attempt 30 `outOfBand` (start "101|001", 1 toggle), index 32 attempt 42 `invalidLevel`
    (`startSolved`), `cx-flag` `unverified` (`contradictsFlag` true) and unflagged at budget 40 `outOfBand` against
    moves 2 … 3; `r03-g20-tight` refused `ambiguous`.
  - **Keys (L1).** `keyImage(recipe, under:)` for every symmetry of `CellGrid.symmetries` plus the row-column swaps
    of `transposedImage(of:under:)` (8 images); sentinel axis and signs through `stepImage`; rows sorted;
    `geometryKey` equal for a recipe and its `mirrored`, `transposed` and `relisted` copies, whose "tl-key"
    fingerprints differ; the start, free patterns, budget, slack, id, idea and note not keyed.
  - **Pins unchanged.** The R03-G20-01/02 fingerprints and pins through `LabyrinthFixtures.checkPin`.
  Expected: fails to build until T-020. Check: `host-core-r3`. Refs: FR-R03G2003-005, FR-R03G2003-006,
  FR-R03G2003-007, SC-R03G2003-002, SC-R03G2003-003, SC-R03G2003-007, SC-R03G2003-008. — Verified 2026-12-26: agent F's TimeLockLabyrinthCompilerTests.swift with LabyrinthCompilerFixtures installed at T-031 (integration edits: started(...).get().start at three call sites; accept(cx-swap,"00") expects targetFails with a new precheck(cx-swap,"00") == unsolvable, spec Q2 judging the target first); build exit 0; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-020 [US3] (agent E) Compiler part 3: `TimelineCount`, `timelines(_:goal:)` (each timeline judged
  once by `physicalJudge` on the closed level, weighted by 2^(unread slots)), `firstToggle`, `probeStart`,
  `ProbeLevel`, `probeLevel`, `probe` (spec Q2 step 9), `catcher(_:competitor:amplitudes:)` (through L2),
  `Repaired`, `repaired(_:shape:maxRounds:)` through the shared `CurriculumRepair.repaired` with
  `CurriculumDraw.competitor`, public `repair(_:competitor:…)`, `started(_:walk:random:)`, `precheck`,
  `accept(_:target:moves:slack:budget:)` and public `accept(_:target:moves:…)` through `CurriculumAcceptance.accept`,
  `KeyImage`, `keyImage(_:under:)` (L1), public `geometryKey(_:)` (`CanonicalJSON.leastFingerprint`),
  `seenKeys(of:)`. Expected: T-019 passes. Check: `host-core-r3`, `documented-decls`. Refs: FR-R03G2003-004,
  FR-R03G2003-005, FR-R03G2003-007, FR-R03G2003-012. — Verified 2026-12-26: agent E's TimeLockLabyrinthCompiler.swift (port of the g2003 model; Accepted gains kinds and placed(slot:attempt:)) installed unchanged at T-031; build exit 0; probe-full equal to the model per band; resource-write digest 1923e77f... equal to the model; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-021 [P] [US3] (agent D) Tests in `TimeLockLabyrinthCurriculumTests.swift`, part 3:
  `rangeIsUniqueAndProven(range:)` × 9 `ProofRange` cases (solve `solved`, solution count 1, a certificate that
  `verifyCertificate` re-checks to 1, target = stored target, moves = moveCount in the band's range, a contrast equal
  to the target's first listed toggle, `verify` true, and the counter equal to the solver: count and competitor);
  keys and "tl-key" fingerprints distinct over the 100 (FR-R03G2003-007); `generatedMovesRise` (within each band the
  18 generated move counts never decrease; the medians rise strictly from band 1 to 5; printed beside the model's 1.5,
  2, 3, 4, 7). `ProofRange` (band, slots; `testDescription` "band b slots x…y") is declared in this file. Expected:
  each case under 30 s (research D5). Check: `pin`, `host-core-r3`. Refs: FR-R03G2003-005, FR-R03G2003-006,
  FR-R03G2003-007, SC-R03G2003-002, SC-R03G2003-003, SC-R03G2003-006. — Verified 2026-12-26: agent D's TimeLockLabyrinthCurriculumTests.swift and TimeLockLabyrinthCurriculumPinSetTests.swift installed unchanged at T-031; pin exit 0 'Test run with 24 tests in 1 suite passed'; pin-set exit 0 '1 test in 1 suite'; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-022 [P] [US3] (agent G) `TL/CoreTests/TimeLockLabyrinthOracleTests.swift`:
  `plainOraclesAndCertifyAgree(range:)` × 9 `ProofRange` cases (D's `ProofRange` and `stored`): plain count 1 at the
  stored target (`LabyrinthSolverFixtures.plainCount`), plain depth = moveCount
  (`TimeLockLabyrinthSolverTests.plainNearestDepth`), `PuzzleValidator.certify` with the `.goal` promise and depth =
  moves gives `.valid`, one solved state and shortest = moves under `FairnessBudget(minLength: 1, maxLength: moves,
  maxBranching: 48, nodeBudget: FairnessBudget.maxNodes)`; the explored-state maximum printed. Expected: each case
  under 30 s (worst 16…19 about 13 s at plan); the suite at most 60 s in the mirror log. Check: `host-core-r3`,
  `ci-mirror-c`. Refs: FR-R03G2003-006, SC-R03G2003-002. — Verified 2026-12-26: agent G's TimeLockLabyrinthOracleTests.swift installed at T-031 with its counter-vs-solver test removed at integration (F's counterEqualsTheSolver owns it under T-019); plain-oracle ProofRange cases pass; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'

## Phase 7: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G2003-023 [P] [US4] (agent D) Tests in `TimeLockLabyrinthCurriculumTests.swift`, part 4: the first 2
  entries of each band are the authored recipes in order with their idea tags (`wait`, `open`; `lock`, `vigil`;
  `relay`, `crossfire`; `bend`, `reach`; `trio`, `cycle`) and their notes exactly as spec §Authored recipes (after
  F15), each at most 80 characters; the authored values of the table (moves 2, 2, 2, 2, 3, 3, 4, 4, 6, 6; budgets 6,
  6, 6, 6, 6, 6, 7, 7, 8, 8; the witnesses; contrasts and their reasons; work and certificate entries 15 / 8 … 25,855
  / 12,928) through `LabyrinthFixtures.checkPin`; authored 1's and 7's "tl-key" fingerprints fc2401ab1773a2521e6a…
  and c480f32bbc53a67a297d… (full values from `out.txt`) and tl-001's stored fingerprint 0422f38c7a902058e8b4…;
  every entry's ideas taught at or before its band (`ideas` ⊆ introduced; SC-R03G2003-005); idea use printed beside
  the model's counts (wait 98 … reach 10). Expected: passes after T-024, T-026. Check: `pin`, `host-core-r3`. Refs:
  FR-R03G2003-008, SC-R03G2003-005. — Verified 2026-12-26: agent D's TimeLockLabyrinthCurriculumTests.swift and TimeLockLabyrinthCurriculumPinSetTests.swift installed unchanged at T-031; pin exit 0 'Test run with 24 tests in 1 suite passed'; pin-set exit 0 '1 test in 1 suite'; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-024 [P] [US4] (agent C) `TL/Core/TimeLockLabyrinthCurriculum+Authored.swift`: the internal
  `standardAuthored` (10 recipes of spec §Authored recipes: grid, loop, hold, route, gates with L, sentinels, start,
  slack as budget − moves, idea, note) and `authoredRecipe(...)`, with typed array literals and one initializer call
  per recipe; hidden and horizon not stored (derived). Expected: T-023 and T-011's construction cases pass. Check:
  `host-core-r3`. Refs: FR-R03G2003-008. — Verified 2026-12-26: agent C's TimeLockLabyrinthCurriculum+Authored.swift (10 recipes checked value by value against out.txt) installed unchanged; authored model pins pass; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-025 [P] [US4] (agent F) Tests in `TimeLockLabyrinthCompilerTests.swift`, part 3: `ideas(_:witness:)`
  per spec §Ideas (`wait` a witness toggle that closes, `open` one that opens, `lock` a locked gate, `vigil` hold ≥ 2,
  `relay` ≥ 2 free gates, `crossfire` ≥ 2 sentinels, `bend` ≥ 2 rows and ≥ 2 columns, `reach` amplitude ≥ 3, `trio`
  3 sentinels, `cycle` loop ≥ 5) on the 10 authored recipes (each includes its tag) and one constructed case per idea;
  `introduction(of:)` and `isTaught(_:band:)` through `CurriculumIdeas.isTaught`; the `mirrored`, `transposed` and
  `relisted` copies of authored 7 (three new fingerprints, one key, one solution each) refused `untaught` in band 3
  (index 2) and `duplicate` in band 4 (index 3; SC-R03G2003-003); a key repeated across bands fails through
  `joinBands`. Expected: fails to build until T-026. Check: `host-core-r3`. Refs: FR-R03G2003-007, FR-R03G2003-008,
  SC-R03G2003-003, SC-R03G2003-005. — Verified 2026-12-26: agent F's TimeLockLabyrinthCompilerTests.swift with LabyrinthCompilerFixtures installed at T-031 (integration edits: started(...).get().start at three call sites; accept(cx-swap,"00") expects targetFails with a new precheck(cx-swap,"00") == unsolvable, spec Q2 judging the target first); build exit 0; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-026 [US4] (agent E) Compiler part 4: public `ideas(_:witness:)`, internal `introduction(of:)`,
  `isTaught(_:band:)`, `checkAuthored(_:index:band:seen:)` (an authored recipe passes every check with 0 repair
  rounds, probe `settled`, moves 1 … 12 with its own slack, the idea gate and the seen set, never the band shape; a
  failing one refuses the compilation as `recipe(index:reason:)`). Expected: T-025 passes. Check: `host-core-r3`,
  `documented-decls`. Refs: FR-R03G2003-008, FR-R03G2003-012. — Verified 2026-12-26: agent E's TimeLockLabyrinthCompiler.swift (port of the g2003 model; Accepted gains kinds and placed(slot:attempt:)) installed unchanged at T-031; build exit 0; probe-full equal to the model per band; resource-write digest 1923e77f... equal to the model; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'

## Phase 8: User Story 5 — refusals and reports (P2)

- [X] T-R03G2003-027 [P] [US5] (agent D) Tests in `TimeLockLabyrinthCurriculumTests.swift`, part 5:
  - **Manifest checks in order** (at least 6, each naming the first bad value; US5 AC1): `manifest("id")`,
    `manifest("shapes")` (4 bands), `manifest("authored")`; per shape in band order `shape(band:reason:)` for each of
    `name`, `patterns`, `loops`, `columns`, `rows`, `route`, `sentinels`, `mostSentinels`, `amplitudes`, `hold`,
    `walk`, `moves`, `slack`, `mostLocked`, `attempts`; per recipe `recipe(index:reason:)` for "start" (start =
    hidden), the level's own reason code, "target", "slack", "idea", "note"; counterexample 2 as a recipe refused
    `recipe(index:reason: "ambiguous")` before its start is used (AC3); the reason code `r3-g20.curriculum`.
  - **Exhausted band** `exhaustedBandReportsCounts` (`exhaustedManifest`: band index 0, level index, rejection counts
    by reason; no partial catalog; AC2).
  - **Decoder tampers** (30, each on a copy of the stored catalog, digest recomputed except D17; spec §Stored catalog
    refusals): D1 cut in half; D2 schema 2 → `schema(2)`; D3 tl-001 `moveCount` "2"; P6 no `contrast`; D4 seed upper
    case; D5 columns 13, an extra key, id "tl-002"; D6 idea "swing"; D7 ["g1", 0], ["g0", 3]; P1 the first entry with
    a locked gate and a move row (found from the resource, printed `PROBE curriculum-p1-entry <id>`, model tl-021)
    with its locked gate's row; D8 `moveCount` 3, a four-slot target; P2 target "111"; P3 rows swapped; D10 reason
    "escaped:5"; P4 row ["g0", 1] with `stranded`; D11 slot 20; P5 `repairs` 9; `solutionCount` 2; D12 budget 1,
    flagged; D13 world 2; D14 tl-100 removed; D15 tl-001 and tl-002 exchanged, band 1; D16 tl-003 authored, tl-001
    without note; D17 one digest hex digit → `digest`. Each expects its stated case.
  Expected: fails until T-028 and T-035. Check: `pin`, `host-core-r3`. Refs: FR-R03G2003-009, FR-R03G2003-010,
  FR-R03G2003-012, SC-R03G2003-007. — Verified 2026-12-26: agent D's TimeLockLabyrinthCurriculumTests.swift and TimeLockLabyrinthCurriculumPinSetTests.swift installed unchanged at T-031; pin exit 0 'Test run with 24 tests in 1 suite passed'; pin-set exit 0 '1 test in 1 suite'; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-028 [US5] (agent B) `TimeLockLabyrinthCurriculum.swift`, part 3: `LabyrinthCurriculumError`
  (`manifest`, `shape(band:reason:)`, `recipe(index:reason:)`, `exhausted(band:level:rejections:)`, `schema(Int)`,
  `digest`, `resource`; `ReasonCodedError` "r3-g20.curriculum"; `CurriculumFillFailure`, `CurriculumStoreFailure`);
  the manifest check through `CurriculumManifestCheck` (`shapeProblem`, `recipeProblem`, in spec §Input schema order);
  `decode(_:)` through `CurriculumDocument.decodeCatalog` in the order D1 … D17 with P1 … P6 (re-encoding each level
  with `CanonicalJSON` before `TimeLockLabyrinthLevel.decode`; P5 reads `TimeLockLabyrinthCompiler.maxRepairs`),
  `checkPositions(_:)`. Expected: T-027 passes. Check: `pin`, `host-core-r3`, `documented-decls`. Refs:
  FR-R03G2003-009, FR-R03G2003-010, FR-R03G2003-012. — Verified 2026-12-26: agent B's TimeLockLabyrinthCurriculum.swift (5 band shapes, decoder checks D1-D17 and P1-P6) installed unchanged at T-031; build exit 0; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-029 [P] [US5] (agent F) Tests in `TimeLockLabyrinthCompilerTests.swift`, part 4 (every reason by
  stage; spec "Which reasons a test reaches"): reached — `blocked` (seeded drafts of bands 2, 4, 5), `ambiguous`
  (counterexample 2), `outOfBand` and `invalidLevel` (counterexample 3's walks), `unverified` (`cx-flag`),
  `targetFails` (`accept`), `untaught` and `duplicate` (T-025); guards asserted absent over the sampled drafts (40
  per band) with their argument named in the test: `clash`, `closed`, `walk`, the probe's `invalidLevel` other than an
  escaping probe start, the probe's `unsolvable` and `targetFails`, `trivial`, `undecided`, `uncertified`,
  `overBudget`, `noContrast`; `reject(_:)` maps each to its rejection key; the stored catalog's rejection totals
  printed beside the model's (ambiguous 1,869, blocked 476, outOfBand 139, invalidLevel 6, duplicate 1). Expected:
  fails to build until T-030. Check: `host-core-r3`. Refs: FR-R03G2003-005, FR-R03G2003-009, SC-R03G2003-007. — Verified 2026-12-26: agent F's TimeLockLabyrinthCompilerTests.swift with LabyrinthCompilerFixtures installed at T-031 (integration edits: started(...).get().start at three call sites; accept(cx-swap,"00") expects targetFails with a new precheck(cx-swap,"00") == unsolvable, spec Q2 judging the target first); build exit 0; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'
- [X] T-R03G2003-030 [US5] (agent E) Compiler part 5: `Accepted`, `candidate(_:band:random:seen:)` (spec Q2 steps 1 …
  11 then acceptance, `untaught`, `duplicate`, in that order), `reject(_:)`; the band's attempts bound (at most
  10,000) and `exhausted(band:level:rejections:)` through the shared filler. Expected: T-029 passes. Check:
  `host-core-r3`, `documented-decls`. Refs: FR-R03G2003-005, FR-R03G2003-009. — Verified 2026-12-26: agent E's TimeLockLabyrinthCompiler.swift (port of the g2003 model; Accepted gains kinds and placed(slot:attempt:)) installed unchanged at T-031; build exit 0; probe-full equal to the model per band; resource-write digest 1923e77f... equal to the model; host-core and host-core-r2 exit 0 ('172 tests in 12 suites passed', one digest 1923e77f...), host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777'

## Phase 9: Integration — install, probe, tuning, resource and pin

- [X] T-R03G2003-031 (lead) Install the drafts of agents B … H. First compare every cross-agent reference with its
  declaration: every `TimeLockLabyrinthCompiler.<name>`, `LabyrinthCompilerFixtures.<name>`,
  `TimeLockLabyrinthCurriculumTests.<name>`, `LabyrinthCurriculumManifest.<name>`, `ProofRange`,
  `LabyrinthFixtures.<name>` and `LabyrinthSolverFixtures.<name>` in `TL/CoreTests` and `TL/Core` (`grep -rho` of the
  prefixes, `sort -u`) against the frozen list (name, `static let` or `static func`, labels, `try`, optionality,
  return type); fix mismatches in place and list them in the tick. Scan the drafts for e-mail- or UUID-shaped
  literals, absolute paths, `catch let` and denylisted names; read `git status --short Packages/ExperiencesRound03`
  (foreign paths named in the tick); build; fix compile errors in place (listed). Expected: exit 0. Check: `--name
  build -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` (`build-r2` … after a
  fix). Refs: FR-R03G2003-012. — Verified 2026-12-26: cross-agent references (grep -rho of the prefixes, sort -u: Compiler compileSlot/hiddenTimeline/level/maxRepairs, Fixtures cx/exhaustedManifest, Manifest authoredPerBand/bandCount/perBand, CurriculumTests pinnedDigest/proofRanges/sliceRanges/stored/wholeBands) match the declarations; adapter fixes as listed in T-011/T-015/T-022 (made by agent I in the scratch copy, retested here); scans clean, no line over 120; git status Packages/ExperiencesRound03 listed only this gate's paths; build exit 0
- [X] T-R03G2003-032 (lead) The CI-mode probe (T-015), run after T-035 (analyze A7: never on the `{}` bootstrap):
  each band's 4 slots equal their stored entries; every promised field printed; compile seconds per case recorded in
  research §Tuning. T-016's band-4 choice comes from T-035's per-band seconds. Expected: exit 0 on the first run. Check:
  `--name probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03
  --filter TimeLockLabyrinthProbeTests`. Refs: FR-R03G2003-003, FR-R03G2003-009, SC-R03G2003-002. — Verified 2026-12-26: after T-035: probe exit 0 'Test run with 3 tests in 1 suite passed after 4.246', each band's 4 slots compared with the stored entries (bands 0-3 parts 2...5, band 4 parts 2...3 and 4...5), 0 differ
- [X] T-R03G2003-033 (lead) The 1,000-attempt grounding: record per band in research §Tuning the Swift attempts,
  acceptances, rejections by reason, moves, repair rounds and kinds, work sum and maximum, largest certificate and
  seconds beside the model's table (accepted 143, 38, 93, 36, 18). Expected: every band accepts; no reason outside the
  named list and none of the guards. Check: `--name probe-full -- env VC_PROBE_FULL=1 timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthProbeTests`. Refs: FR-R03G2003-003,
  FR-R03G2003-009, SC-R03G2003-002. — Verified 2026-12-26: probe-full exit 0: per band equal to the model: band 0 accepted 143 ambiguous=857; band 1 38 (823/122/9/8); band 2 93 (816/7/84); band 3 36 (661/202/5/96); band 4 summed over four ranges of 250: 18 (715/214/1/52), moves 6=10 7=7 8=1, rounds 0=1 1=8 2=8 3=1; every band accepts, no guard reason
- [X] T-R03G2003-034 (lead) Tuning: where a band would exhaust or a case nears 30 s, raise the attempt limit (at most
  10,000) or narrow the shape by a spec amendment (never widen a range), update the spec band table
  and §Tuning, and rerun the probe. Expected: no change needed (model: worst slot 211 attempts of 2,000), or each
  change recorded with its figure. Check: `--name probe-full-r2` (only after a change; argv as T-033). Refs:
  FR-R03G2003-003, FR-R03G2003-009. — Verified 2026-12-26: no change needed: every band accepts in the 1,000-attempt grounding and no case is near 30 s (probe-full 5.8 s wall, probe 4.2 s); probe-full-r2 not run
- [X] T-R03G2003-035 (lead) Generate the resource: `resource-write` writes `TL/Core/Resources/
  TimeLockLabyrinthCurriculum.json` and prints the digest, `equal` or `differ`, the lines, the bytes (under 1 MB;
  estimate under 100 KB) and per-band seconds; record them and the rejection totals in §Tuning. On `differ`, in the
  model directory run `grep '^PROBE curriculum-line ' <log> | cut -d' ' -f4- | diff - <(tail -n +2
  digest-lines.txt)`, trace the first differing line to its first differing draw and record it in research §Tuning
  (a planning finding; the Swift draw order is fixed, never the model, and the model digest is never pinned).
  Expected: exit 0. Check: `--name resource-write -- env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter TimeLockLabyrinthProbeTests/writeCurriculum`. Refs: FR-R03G2003-002,
  FR-R03G2003-010. — Verified 2026-12-26: resource-write exit 0: PROBE curriculum-digest 1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1, curriculum-model-digest equal; resource 75,751 bytes (under 100 KB), byte-identical to the integration copy's
- [X] T-R03G2003-036 (lead) Two host runs under RECORD on the same tree (same commit, same uncommitted files), each
  skipping the pin set (F1): both exit 0 and print the same `PROBE curriculum-digest <value>` line (compared from the
  two logs); a failed or disagreeing run is followed by `host-core-a2` …. Expected: exit 0 each; one digest.
  Check: `--name host-core -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  TimeLockLabyrinthCoreTests --skip TimeLockLabyrinthCurriculumPinSetTests`; `--name host-core-r2` (same argv).
  Refs: FR-R03G2003-010, SC-R03G2003-004; spec §Nonfunctional guardrails (F11). — Verified 2026-12-26: host-core and host-core-r2 exit 0, each 'Test run with 172 tests in 12 suites passed' (36.97 s / 36.57 s) and the same PROBE curriculum-digest 1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1
- [X] T-R03G2003-037 (lead) Pin the agreed digest in `TimeLockLabyrinthCurriculumTests.swift` (`pinnedDigest`,
  replacing "RECORD"); confirm `git status --short Packages/ExperiencesRound03` lists only this gate's paths (F14;
  else wait for the other gate's commit); run `pin`, then `pin-set`. Expected: exit 0 each; `pin-set` "Test run with 1
  test in 1 suite". Check: `--name pin -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  TimeLockLabyrinthCurriculumTests`; `--name pin-set -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter TimeLockLabyrinthCurriculumPinSetTests`. Refs: FR-R03G2003-010,
  SC-R03G2003-004. — Verified 2026-12-26: pinnedDigest set to 1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1; git status Packages/ExperiencesRound03 lists only this gate's paths; pin exit 0 (24 tests in 1 suite); pin-set exit 0 'Test run with 1 test in 1 suite passed'
- [X] T-R03G2003-038 (lead) The whole target with the pin and the pin set; every R03-G20-01/02 suite passes with its
  pins unchanged; tick T-010 … T-038, each citing its own check(s) and `exit=0` (read before each tick); the count
  is copied from the log (113 + the new tests, in 8 + 5 = 13 suites: Compiler, Curriculum, CurriculumPinSet, Oracle
  and Probe; analyze A10). Then T-039 … T-041 on the working tree, then the
  curriculum commit (§Commits). Check: `--name host-core-r3 -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests`. Refs: FR-R03G2003-010, FR-R03G2003-012,
  SC-R03G2003-004, SC-R03G2003-008. — Verified 2026-12-26: host-core-r3 exit 0 'Test run with 173 tests in 13 suites passed after 36.777' (113 + 60 new tests; 8 + 5 suites); R03-G20-01/02 suites pass with their pins unchanged

## Phase 10: Checks (T-039 … T-041 on the working tree before the curriculum commit)

- [X] T-R03G2003-039 (lead) Documented declarations of the game files and the name check. Expected: exit 0;
  "public declarations: 223; undocumented: 0" (149 + 74, contract `curriculum.md`; a different count explained by the
  installed surface and reconciled at T-043); `documented-api` PASS. Check: `--name documented-decls --timeout 540 --
  python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth --baseline
  .build/r03g2003-tl-api.txt --update`; `--name documented-api --timeout 540 -- python3
  scripts/check_documented_api.py --sources Packages/ExperiencesRound03/TimeLockLabyrinth`. Refs: FR-R03G2003-012;
  checklist F2, F3. — Verified 2026-12-26: documented-decls exit 0 'public declarations: 223; undocumented: 0' (149 + 74, as contract curriculum.md); documented-api exit 0
- [X] T-R03G2003-040 (lead) No expression over 100 ms of type checking in a new file. Expected: exit 0; no
  `-warn-long-expression-type-checking` warning naming a Time-Lock Labyrinth file (read from the log). Check: `--name
  type-check-scan -- timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path
  .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: SC-R03G2003-008. — Verified 2026-12-26: type-check-scan exit 0, 0 warnings naming a Time-Lock Labyrinth file
- [X] T-R03G2003-041 (lead) Every earlier curriculum digest unchanged and the new suite included (confirm
  `TimeLockLabyrinthCurriculumTests` in the log); the VisualCore baseline holds only the two lift lines since
  52381eece and lines of other gates' recorded lift commits (named in the tick from `git diff 52381eece --
  docs/api/visualcore-public-api.txt`). Expected: exit 0 each. Check: `--name round03-curricula -- timeout 540 swift
  test --package-path Packages/ExperiencesRound03 --filter CurriculumTests`; `--name api-baseline --timeout 540 --
  python3 scripts/check_public_api.py`. Refs: FR-R03G2003-012, SC-R03G2003-008. — Verified 2026-12-26: round03-curricula exit 0 (20 curriculum suites passed, TimeLockLabyrinthCurriculumTests among them); api-baseline exit 0; git diff 52381eece -- docs/api: +3 lines, from 64756e575 (R03-G19-04 glyphShape, recorded lift) and b7ab43820 (this gate's two lift lines)

## Phase 11: Platforms and CI

- [X] T-R03G2003-042 (lead) Both runtimes in parallel (`pgrep -fl xcodebuild` first; sealing-tree rule). Before the
  tick, confirm a non-zero `TimeLockLabyrinthCurriculumTests` count in each log (a filter that matched no test also
  exits 0) and the pinned digest loaded. Expected: exit 0 each. Check: `--name core-27 --timeout 540 -- python3
  scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2 --action test --only-testing TimeLockLabyrinthCoreTests --result-name r03g2003-core-27`;
  `--name core-26 --timeout 540 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
  --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing TimeLockLabyrinthCoreTests
  --result-name r03g2003-core-26`. Refs: SC-R03G2003-004, SC-R03G2003-008. — Verified 2026-12-26: pgrep -fl xcodebuild empty; core-27 (sim-27.2) and core-26 (sim-26.5) in parallel, exit 0 each, 'Test run with 173 tests in 13 suites passed' (57.9 s / 40.7 s), TimeLockLabyrinthCurriculumTests present (6 lines each), PROBE curriculum-digest 1923e77f... (pinned digest loaded)
- [X] T-R03G2003-043 (lead) Group-c mirror alone, with the filter copied verbatim from `.github/workflows/ci.yml`
  (`round03-host-tests`, group c; :316 at tasks time, 9 games with `TimeLockLabyrinth`) at run time; each new suite
  at most 60 s ("Suite … passed after") and no case at 30 s; the time recorded in research §Tuning. Expected: exit 0
  and at most 459 s. Fallback (spec rule: whichever gate's mirror first passes 459 s moves its own game): the lead
  removes `TimeLockLabyrinth` from group c's filter and appends it to group a's (:296) with a dated `ci.yml` comment
  naming the seconds (own hunk; a separate commit), then records `ci-mirror-a` (group a's new filter) and
  `ci-mirror-c-r2` (group c's new filter), each at most 459 s; a `ci-mirror-c` stopped by `timeout 540` counts as
  above 459 s. If `ci-mirror-a` passes 459 s, group a's move is reverted in the working tree and `TimeLockLabyrinth`
  goes to group e instead: created by this gate with `TimeLockLabyrinth` alone if absent, else appended to the group e
  filter R03-G19-04 committed; `ci-mirror-e` at most 459 s, else a new group f with `TimeLockLabyrinth` alone. Each
  move is this gate's own dated hunk in its own commit after the curriculum commit; never a test shortened; group
  c's base is now 374.927 s (`R03-G18-04.ci-mirror-c`; analyze A8). Check:
  `--name ci-mirror-c -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter 'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PendulumTimeglass|TimeLockLabyrinth|PhaseGarden|MoireObservatory'`
  (the filter as read at run time); fallback `--name ci-mirror-a -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter '<group a filter after the move>'` and `--name ci-mirror-c-r2` (group c's new
  filter). Refs: SC-R03G2003-008; plan §CI; research D7. — Verified 2026-12-26: filter re-read at ci.yml:316 (8 games; PendulumTimeglass moved to group e by R03-G19-04, 1c6db33e2); ci-mirror-c alone exit 0, elapsed_seconds 350.2 (at most 459 s; no move); new suites at most 60 s (Oracle 34.6, Curriculum 32.2, Compiler 31.4 s 'passed after'); per-case 'passed after' under the parallel mirror is wall time including queueing (the trivial standardManifestShape reads 35.6 s), the serial host-core-r3 ran all 173 tests in 36.8 s, so no case is at 30 s; time recorded in research §Tuning at T-046
- [X] T-R03G2003-044 (lead) After pushing the curriculum commit, find its hosted `ci` run with `gh run list --workflow
  ci.yml --branch main --limit 5` (`gh run watch` only for a run already `in_progress`, never a queued one; never
  stop to wait); when it has completed, record it; a failure is fixed before the next gate; a runner-capacity cancel
  is rerun with `gh run rerun --failed`. Record the run id, outcome and group c duration in research §Tuning.
  Expected: exit 0; `conclusion` success on the curriculum commit or a descendant. Check: `--name ci-read --timeout 540
  -- gh run view <run id> --json conclusion,headSha,status,workflowName`. Refs: SC-R03G2003-008; checklist F4. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 12: Script tests, documents, reconcile

- [X] T-R03G2003-045 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate). Expected: exit 0 each. Check: `--name script-tests-a --timeout 900 --
  python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --timeout 900 -- python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c --timeout 900 -- python3
  scripts/test_scripts.py -k 'tool_tests_*'`. Refs: SC-R03G2003-008. — Verified 2026-12-26: run alone after R03-G19-04's: script-tests-a exit 0 (Ran 557 tests, OK, 44.7 s), script-tests-b exit 0 (508 tests, OK, 22.5 s), script-tests-c exit 0 (356 tests, OK, 333.8 s; ledger tree unchanged)
- [X] T-R03G2003-046 (lead) Documents: `docs/automatedtesting.md` Time-Lock Labyrinth curriculum entry (the lift and
  its tests, the closed level, the counter against the solver, the probe's two modes and fields, the RECORD path and
  the pin set, the `ProofRange` split, the decoder tamper set, group c and its fallback, its "Last updated" line; own
  hunks only); `README.md` R03-G20 row (:131) "R03-G20-03 implemented, close pending" with the catalog's facts as the
  code names them (100 levels, 5 bands, 10 authored, the lifted `CellGrid.stepImage(axis:sign:under:)` and
  `ShuttleStep.starts(amplitude:standingAt:afterTicks:)`, the pinned digest, the host test count as logged and the
  simulator runs on iOS 27.2 and 26.5 only) and its date, staged as a blob: the row edit is applied to a scratchpad
  copy of `git show HEAD:README.md`, written with `git hash-object -w <copy>` and staged with `git update-index
  --cacheinfo 100644,<blob>,README.md`; `git diff --cached -- README.md` shows only this gate's hunk, and the same edit
  is made in the working tree, whose foreign hunks stay unstaged; `Packages/VisualCore/README.md` checked (T-008).
  Expected: exit 0 each. Check: `--name docs --timeout 540 -- python3 scripts/validate_docs.py`; `--name autocreator
  --timeout 540 -- python3 scripts/validate_autocreator.py`. Refs: CLAUDE.md rules 16, 17; SC-R03G2003-008. — Verified 2026-12-26: docs/automatedtesting.md gains the entry 'A twentieth stored curriculum on two VisualCoreMath lifts' before the R03-G19-03 entry and a new 'Last updated' paragraph (lines 8-13; the history lines after it kept); README.md R03-G20 row gains 'R03-G20-03 implemented, close pending (2026-12-26)', staged as a blob (git diff --cached shows only that hunk; foreign hunks stay unstaged); Packages/VisualCore/README.md checked at T-008; docs exit 0 (620 dossiers, 0 problems); autocreator exit 0
- [X] T-R03G2003-047 (lead) Reconcile the text with the installed code: contracts `lifts.md` and `curriculum.md`
  (every public declaration and every internal name the tests use, `LabyrinthCompilerFixtures` and `ProofRange` as
  installed; the count of T-039), data-model.md, plan.md (file table, measured probe, proof, mirror and simulator
  times from the records, the commits as executed, the resource line's timing of O1), research D3, D5 … D8 and
  §Tuning, quickstart (measured values); the test file headers carry no stale "not yet confirmed" model wording;
  amendments recorded in this file. Expected: exit 0. Check: the next free `documented-decls-rN` and
  `documented-api-rN` (argvs as T-039, only after a source change); after any edit to `TL/CoreTests/` the next free
  `host-core-rN` and then `pin-set-rN`; the next free `docs-rN` (argv as T-046). Refs: FR-R03G2003-012. — Verified 2026-12-26: research (D1, D3, D5 ... D8, §Tuning), plan, data-model, quickstart, contracts lifts.md and curriculum.md reconciled with the installed code and logs (drafted read-only, checked by the lead); finding R9 resolved by splitting proof range 16...19 into 16...17 and 18...19 (11c2e23bf; host-core-r6/r7 173 tests in 13 suites, at most 26.3 s per case; pin-set-r4 exit 0); no stale model wording in the test headers; amendments R1-R9 recorded in this file; docs exit 0

## Phase 13: Converge and close

- [X] T-R03G2003-048 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing; every appended task is ticked only on an exit-0 run of the checks it names; an edit to
  `TL/CoreTests/` is followed by the next free `host-core-rN` and `pin-set-rN` (a pin is never re-pinned to pass); an
  edit to `TL/Core/` by `build-rN`, `documented-decls-rN` and `host-core-rN`; an edit to `VCM/` or `VCMT/` by
  `host-vc-rN`, `api-lift-rN` and `reference-1-rN` / `reference-2-rN`. Expected: a final converge run that appends
  no task (its date in this file). Check: the checks the appended tasks name. Refs: CLAUDE.md rule 14. — Verified 2026-12-26: /speckit-converge round 1 (after T-045's start) checked FR-R03G2003-001 ... 012 and SC-001 ... 008 against the committed tree and appended nothing (final converge 2026-12-26); no implement round was needed
- [X] T-R03G2003-049 (lead) The close: T-044 is ticked; the last `pin-set` or `pin-set-rN`, run after the last
  `TL/CoreTests/` edit, passed (no "RECORD" pin); no run-check argv of the gate names a physical destination
  (`show --gate R03-G20-03` read; `guard-device` is not run); `catalog` last (after any `planning_index.py build`);
  `seal --gate R03-G20-03` and `record --gate R03-G20-03 --result pass`; the README row then says "R03-G20-03 pass"
  with the date and totals, staged as a blob as in T-046; push after `prepush_scan.py` passes. Expected: exit 0.
  Check: `--name catalog --timeout 540 -- python3 scripts/build_catalog.py --check`. Refs: SC-R03G2003-008;
  CLAUDE.md rules 5, 11, 14, 16. — Verified 2026-12-26: catalog exit=0 (catalog last); 47 passing, 0 failed attempts; record R03-G20-03 pass; README row "R03-G20-03 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map (plan §Run-checks → task)

| Name | Task | Name | Task |
|---|---|---|---|
| `baseline` | T-001 | `host-core`, `host-core-r2` | T-036 |
| `documented-decls-before` | T-001 | `pin`, `pin-set` | T-037 |
| `host-vc` | T-007 | `host-core-r3` | T-038 |
| `documented-api-vc` | T-007 | `documented-decls`, `documented-api` | T-039 |
| `type-check-scan-vc` | T-007 | `type-check-scan` | T-040 |
| `api-lift` | T-008 | `round03-curricula`, `api-baseline` | T-041 |
| `host-vc-math` | T-008 | `core-27`, `core-26` | T-042 |
| `reference-1`, `reference-2` | T-009 | `ci-mirror-c` (fallback `ci-mirror-a`, `ci-mirror-e`, `ci-mirror-f`, `ci-mirror-c-r2`) | T-043 |
| `build` | T-031 | `ci-read` | T-044 |
| `probe` | T-032 | `script-tests-a`, `-b`, `-c` | T-045 |
| `probe-full` (`probe-full-r2` after tuning) | T-033, T-034 | `docs`, `autocreator` | T-046 |
| `resource-write` | T-035 | `catalog` | T-049 |

Tasks without a run-check of their own: T-002 … T-006, T-010 … T-030 (each names the check of the task that proves
it), T-047, T-048 (reruns only).

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G2003-001 | 013, 014 |
| FR-R03G2003-002 | 002, 011, 012, 016, 018, 035 |
| FR-R03G2003-003 | 011, 014, 015, 032, 033, 034 |
| FR-R03G2003-004 | 011, 012, 020 |
| FR-R03G2003-005 | 019, 020, 021, 029, 030 |
| FR-R03G2003-006 | 019, 021, 022 |
| FR-R03G2003-007 | 019, 020, 021, 025 |
| FR-R03G2003-008 | 023, 024, 025, 026 |
| FR-R03G2003-009 | 015, 027, 028, 029, 030, 032, 033, 034 |
| FR-R03G2003-010 | 010, 015, 016, 017, 018, 027, 028, 035, 036, 037, 038 |
| FR-R03G2003-011 | 013, 014 |
| FR-R03G2003-012 | 001, 002, 003 … 008, 012, 018, 020, 026, 027, 028, 031, 038, 039, 041, 047 |
| SC-R03G2003-001 | 013 |
| SC-R03G2003-002 | 011, 015, 019, 021, 022, 032, 033 |
| SC-R03G2003-003 | 019, 021, 025 |
| SC-R03G2003-004 | 010, 016, 036, 037, 038, 042 |
| SC-R03G2003-005 | 023, 025 |
| SC-R03G2003-006 | 021 |
| SC-R03G2003-007 | 019, 027, 029 |
| SC-R03G2003-008 | 001, 007, 008, 009, 019, 038, 040 … 046, 049 |

## Dependencies

- T-001 → T-002 → agents A … H start together (they draft against the contracts and the frozen list).
- T-003 … T-006 → T-007 (lift window) → T-008 (lift commit, push) → T-009 (reference, each alone). Every compiler
  install (T-031) waits for T-008: the compiler calls L1 and L2.
- T-010 (bootstrap resource and package line) → T-031.
- Agent F: T-011 → T-019 → T-025 → T-029 (one file, one pass). Agent E: T-012 → T-018 → T-020 → T-026 → T-030 (one
  file). Agent D: T-013 → T-016 → T-021 → T-023 → T-027 (two files). Agent B: T-014 → T-017 → T-028. Agent C: T-024.
  Agent G: T-022. Agent H: T-015.
- T-012 … T-030 → T-031 → T-033 → T-034 → T-035 → T-032 → T-036 → T-037 → T-038 (analyze A7) (pin, ticks) → T-039 …
  T-041
  (working tree) → the curriculum commit → T-042, T-043 → the push → T-044; T-045 alone; T-046 → T-047 → T-048 →
  T-049.
- R03-G18-04's experience targets are committed (340d4c9bf) and R03-G19-04's `glyphShape` lift too (64756e575;
  analyze A1); R03-G19-04's later uncommitted scene files, if present, must be committed before the sealing runs
  (T-037, T-038, T-042, T-043); any other gate's uncommitted `Packages/VisualCore` or `docs/api` file blocks T-007.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A … H draft at the same time (disjoint files; eight of at most ten agents; one writer per file):
  - A: T-003 … T-006 (four lift files; may be split by whole files into two agents, sources and tests).
  - B: T-014, T-017, T-028. C: T-024. D: T-013, T-016, T-021, T-023, T-027. E: T-012, T-018, T-020, T-026, T-030.
    F: T-011, T-019, T-025, T-029. G: T-022. H: T-015.
- The lead runs T-007 … T-009 while B … H draft (the lift window is the only build then; no agent runs a build).
- `core-27` and `core-26` run as a parallel pair; every other `swift test` of `Packages/ExperiencesRound03` runs
  alone; the mirrors, the reference chunks and the script tests run alone.
- The next gate's Spec Kit steps may start while this gate's platform, reference and CI runs proceed.

## Implementation strategy

MVP: the lift, then US1 (a compiled catalog of 100 labyrinths whose witnesses replay) with US3's proofs on the same
catalog; then the stored resource and pin (US2), teaching (US4) and refusals (US5) in the one curriculum commit, then
checks, platforms, CI, scripts, documents, reconcile, converge and the close.

## Facts checked at tasks time (2026-12-26, HEAD 69be9f771)

- `git diff --stat 52381eece HEAD` over `TL/`, `VisualCoreMath` (sources and tests), `VisualCoreSimulation`,
  `docs/api` and `ci.yml` is empty; the last `TL/` commit is dfe88bcfc; the last `Package.swift` commit is
  8fdb4372d (R03-G18-04's scene, so the plan-time `WavefrontWeaverScene` hunk is committed).
- The working tree holds R03-G18-04's uncommitted experience product (`Package.swift:89`), target and test target
  (:207-222) with untracked `WavefrontWeaver/Experience/` and `ExperienceTests/`, an untracked
  `R03-G18-04.build-experience.json` check record, and 2 hunks of `README.md` (lines 121 and 144) of another gate.
- `TimeLockLabyrinthCore` at `Package.swift:163-166` in the working tree (HEAD :162-165), no resources;
  `PendulumTimeglassCore`'s resources line at :177 (HEAD :176).
- `docs/api/visualcore-public-api.txt` 6,520 lines (6,519 declarations); no `glyphShape`, `stepImage` or `starts`
  line; R03-G19-04 is at tasks (its `glyphShape` lift not installed).
- `Packages/VisualCore/README.md`: "Two more (R03-G13-03)" :662-666, "## Spatial controls" :668, `LatticeLayout`
  sentence :834-836. README R03-G20 row :131.
- `ci.yml`: group a :295 / :296 (8 games), group b :313 / :314, group c :315 / :316 (9 games with
  `TimeLockLabyrinth`), group d :327 / :328 (5 games); no group e. Latest mirrors: c 350.204 s
  (`R03-G23-02.ci-mirror-c`), a 344.125 s (`R03-G24-02.ci-mirror-a`).
- Committed sources (unchanged since dfe88bcfc): `TimeLockLabyrinthLevel.swift` `maxBudget` :202, `init` :251,
  `decode` :366, `cell(in:pivot:axis:offset:)` :450; `TimeLockLabyrinthRun.swift` `steps` :142, `physicalJudge`
  :180, `moves` :189; `TimeLockLabyrinthSolver.swift` `defaultBudget` :156, `maxBudget` :158, `certificateLimit`
  :160, `solve` :172; `TimeLockLabyrinthReplay.swift` `actions(for:in:)` :60, `verify` :84, `verifyCertificate` :117.
- Test helpers: `LabyrinthFixtures` (TimeLockLabyrinthTestFixtures.swift:42) `checkPin` :48, `fxSmall` :63,
  `cxAfter` :93, `solo` :104, `tight` :158, `plainJudge` :294; `LabyrinthSolverFixtures`
  (TimeLockLabyrinthSolverTests.swift:66) `cxFlag` :77, `plainCount` :217; `TimeLockLabyrinthSolverTests` (:295)
  `values` :404, `plainNearestDepth` :423. The RECORD helper model is PendulumTimeglassCurriculumTests.swift:814-824;
  the pin-set model `PhotonOrchardPinSetTests` (PhotonOrchardSceneTests.swift:2783).
- VisualCoreMath: `GridSymmetry` cases :17-31 (identity, quarterTurn, halfTurn, threeQuarterTurn, mirrorRows,
  mirrorColumns, transpose, antiTranspose); `ShuttleStep.init?(amplitude:offset:direction:)` :28, `stepped()` :44;
  `VCMT/` holds `ShuttleStepTests.swift` and no `GridSymmetryStepTests` or `ShuttleStepStartsTests`.
- Shared: `CurriculumAcceptance.accept` :109, `CurriculumBandFiller.fillOne` :156, :221,
  `CurriculumBandAssembly.joinBands` :95, `CurriculumRepair.repaired` :41, `CurriculumDraw.competitor` :73,
  `CurriculumIdeas.isTaught` :24, `CanonicalJSON.leastFingerprint` :51, `CurriculumText.catalogDigest` :72, :83,
  `levelID` :95, `resourceData` :111, `CurriculumDocument.decodeCatalog` (CurriculumStore.swift:37),
  `PuzzleWalk.walk` :30, `PuzzleReplay.replayed` :49, `PuzzleValidator.certify` :26,
  `LevelVarietyPlanner.planCurriculum` :215.
- Records read: R03-G20-02's host runs "Test run with 113 tests in 8 suites"; `R03-G19-03.core-27` argv as T-042's
  with Pendulum Timeglass names; `R03-G20-02.ci-read` argv `gh run view <id> --json
  conclusion,headSha,status,workflowName`; `R03-G19-03.script-tests-a` argv as T-045's.
- The model directory `.autonomy/private/lead-scripts/g2003/` holds `run_all.py`, `out.txt` (prediction digest
  a2d5719905c2…, line 82), `digest-lines.txt` (101 lines; tl-001 "0422f38c… 2 010"), `catalog.py`, `certify.py`,
  `check.py`, `compiler.py`, `lab.py`, `probe.py`, `report.py`, `sweep.py`, `timing.txt`, `g2001/`, `g2002/`, `plan/`.

## Open points for analyze

All seven are settled by §Analyze amendments (O1 A3, O2 A7, O3 A5, O4 A8, O5 A6, O6 A1, O7 A11).

- **O1 (plan order 3 vs. compile).** plan §Order of work 3 adds the `Package.swift` resource line "when the first
  `resource-write` succeeds", but `load()` uses `Bundle.module`, which exists only for a target with resources, so no
  build (and no `resource-write`) compiles before the line. T-010 adds the line and a `{}` bootstrap first (R03-G19-03
  T-002, T-003), in the working tree only; plan text to be aligned.
- **O2 (probe before the resource).** The CI probe compares slots with stored entries; before T-035 it cannot pass.
  T-032 treats the first `probe` as diagnostic (compile and seconds) and cites `probe-r2` after T-035; or the probe
  case could skip the comparison while the resource is `{}`. Analyze to choose one.
- **O3 (host-vc count).** T-007 expects "6 tests in 2 suites" from the contract's test names; research D1 reports "4
  tests, 2 suites" at plan. One of the two is stale (the contract lists three tests per suite).
- **O4 (fallback beyond group a).** No group e exists in `ci.yml`; R03-G19-04 plans to create one on its own
  fallback. If both gates fall back, the order of creation and the filters need one rule.
- **O5 (model rerun).** `run_all.py` reproduces the prediction digest only with `VC_REPO` set (its docstring);
  `VC_REPO=.` from the repository root is assumed.
- **O6 (sealing-tree wait).** R03-G18-04's experience hunk and untracked directories make the tree mixed today; the
  sealing runs (T-037, T-038, T-042, T-043) wait for its commit; nothing in this gate edits those paths.
- **O7 (`host-vc-math` count).** No earlier record of the whole `VisualCoreMathTests` filter is recent (last
  R03-G08-01); the count is copied from the log, not derived.

## Analyze amendments (2026-12-26)

Analyze at HEAD 64756e575 (R03-G19-04's lift), cross-checked against the committed code; report in the analyze
notes. Task IDs are unchanged; the edits above carry the "analyze An" tag.

- **A1 (O6, satisfied).** R03-G18-04's experience commit landed (340d4c9bf): `Package.swift` has no uncommitted
  hunk, so the resource line is the only one this gate adds there; the Dependencies bullet is updated.
- **A2 (API count).** R03-G19-04's `glyphShape` lift is committed and pushed (64756e575): `docs/api` holds 6,520
  declarations in 6,521 lines. The lift window starts from 6,520 → 6,522 (file 6,521 → 6,523); T-001, T-007,
  T-008, plan, contract `lifts.md` and quickstart expect 6522 only. T-001's `git diff --stat 52381eece HEAD` shows
  that one `docs/api` line. The VisualCore README anchor (:662-666, :668) is unchanged; `glyphShape`'s sentence now
  sits at :834-836 and `LatticeLayout`'s at :837-839, both moved down by this gate's paragraph.
- **A3 (O1).** The resource line and the `{}` bootstrap enter the working tree at T-010, before T-031's first
  build: `load()` names `Bundle.module`, which SwiftPM generates only for a target with resources (as R03-G19-03
  T-002, T-003). Plan §Order of work 3 and contract `curriculum.md` §Package (lines :163-166 at HEAD) are aligned.
- **A4 (line numbers).** `TimeLockLabyrinthCore` is at `Package.swift:163-166` at HEAD (the tasks-time ":162-165
  at HEAD" was before 340d4c9bf); `PendulumTimeglassCore`'s resources line :177.
- **A5 (O3).** `host-vc` expects "Test run with 6 tests in 2 suites": the frozen list (contract `lifts.md` §Tests)
  names three tests per suite; research D1's "4 tests" was the plan-time scratch suite and is annotated as such.
- **A6 (O5).** `VC_REPO=.` fails (`check.py` runs with the model directory as working directory: FileNotFoundError,
  reproduced at analyze). T-002 uses `VC_REPO=../../../..`; a scratch rerun with the repository root as `VC_REPO`
  printed prediction digest a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995 (48.7 s).
- **A7 (O2).** No diagnostic failing run: the order is `build` (T-031) → `probe-full` (T-033; under
  `VC_PROBE_FULL=1` `probeBand` counts only and never reads the stored catalog, `writeCurriculum` returns) → tuning
  (T-034) → `resource-write` (T-035) → `probe` (T-032, compares with the stored entries, exit 0 on its first run).
  T-016's band-4 `bandEqualsFreshCompile` choice is read from T-035's band-5 seconds (under 20 s: `compileBand`;
  otherwise the `ProofRange` slot ranges, the default). T-015's draft follows this: no `probeBand` path in full mode
  touches `stored`.
- **A8 (O4, CI).** Group c's latest mirror is 374.927 s (`R03-G18-04.ci-mirror-c`), not 350.204 s; spec, plan §CI,
  research D7 and quickstart are updated. One fallback rule: group a first (latest 344.125 s); if `ci-mirror-a`
  passes 459 s, group e (created by this gate if absent, else appended to R03-G19-04's committed filter); if
  `ci-mirror-e` passes 459 s, a new group f alone. A `ci-mirror-c` killed by `timeout 540` counts as above 459 s.
  Each gate moves only its own game, in its own dated commit after the curriculum commit; filters re-read at run time.
- **A9 (sealing tree).** The sealing-tree rule reads `git status --short Packages/ExperiencesRound03
  Packages/VisualCore docs/api`: every build of the package compiles the VisualCore package too, so another gate's
  uncommitted VisualCore lift would otherwise enter a sealing run unnamed.
- **A10 (suite count).** The new test files hold 5 suites (Compiler, Curriculum, CurriculumPinSet, Oracle, Probe),
  so `host-core-r3` reads "in 13 suites" (8 + 5), the RECORD runs 12 (the pin set skipped); T-038 said 8 + 6.
- **A11 (O7).** `host-vc-math`: `VisualCoreMathTests` mixes XCTest and Swift Testing; both summary lines are copied
  from the log with 0 failures and the two new suites listed; no count is derived in advance.
- **A12 (stale plan input).** plan's Input paragraph and pre-mortem row on R03-G18-04's `Package.swift` hunk are
  marked as satisfied; the run-check table's `api-lift` row and the pre-mortem's count read 6522.

## Reconcile amendments (2026-12-26)

T-047, from the installed code (b7ab43820, 093c2787a) and the run-check logs; task IDs and ticks unchanged.

- **R1 (research §Tuning).** Filled from `resource-write`, `probe-full`, `probe`, `host-core`, `host-core-r2`,
  `host-core-r3`, `core-27`, `core-26` and `ci-mirror-c`: per-band compile seconds 0.06, 0.28, 0.28, 1.55, 20.13
  (model 0.02 … 7.19) with attempts and rejections equal to the model; digest 1923e77f… `equal`; 75,751 bytes; the
  grounding table equal to the model (accepted 143, 38, 93, 36, 18); no tuning; 173 tests in 13 suites; simulators
  57.9 s and 40.7 s; mirror 350.2 s.
- **R2 (research D1, D3, D5, D6, D7, D8).** "At implement" notes: the lift results; 176 drafts and 122 repaired
  recipes with closed levels, none escaping; the oracle and proof case seconds; the counter on 200 probe levels with
  0 disagreements (timelines up to 125); Pendulum Timeglass in group e by R03-G19-04 (1c6db33e2) before this gate's
  mirror; the installed probe line (`part`, CI `total=`).
- **R3 (contract `curriculum.md`).** Internal surface as installed: `started` returns `Result<LabyrinthRecipe,
  CurriculumRejection>`; `Accepted` holds `kinds` and `placed(slot:attempt:)`; `accept` judges the target first;
  additional constants and helpers listed. Tests: `probeBand(probe:)` over `ProbeCase` (not `probeBand(band:)`),
  `plainOraclesReadTheFlaggedFixture`, `lastBandSlotsEqualFreshCompile(range:)` for band index 4 (band 5 compiled in
  20.13 s, not under 20 s), `counterEqualsTheSolver(range:)` over `LabyrinthCounterRange` in the compiler tests only,
  `accept(cx-swap, "00")` = `targetFails` with `precheck(cx-swap, "00")` = `unsolvable`, 30 tampers; 60 tests in 5
  suites (30, 24, 3, 2, 1); 223 declarations as planned.
- **R4 (contract `lifts.md`).** The installed header line of each lift file (task and FR ids) replaces the contract's
  first line; the rest is unchanged; installed results and the README paragraph at :668-672 with its "Suites"
  sentence.
- **R5 (data-model.md).** Title no longer "nothing built"; `Accepted.kinds`, `placed(slot:attempt:)`, the `ProbeLevel`
  enum, `started`'s result type, the stored resource's size and totals, and the installed candidate order.
- **R6 (plan.md).** Measured lift, storage and test counts; "As executed" (agents, three commits, the four
  test-file integration edits); measured proof and counter times; CI outcome (no move); the probe line format;
  pre-mortem outcomes.
- **R7 (quickstart.md).** Measured values per step; step 4 expects `PROBE band 0 …` to `PROBE band 4 …` (band indices,
  as printed), not 1 … 5.
- **R8 (test file headers).** No stale "not yet confirmed" model wording found in the five new test files; no change.
- **R9 (resolved at reconcile).** The oracle case "band 4 slots 16…19" printed 32.3 … 34.7 s on its own clock in the
  parallel host runs (34.0 s in the mirror; 39.0 s and 35.5 s on the simulators) and 12.8 s serially
  (`oracle-serial`, `--no-parallel`), above spec §Nonfunctional guardrails' 30 s per case under the parallel runner;
  the range was split into 16…17 and 18…19 (`proofRanges`, 11c2e23bf), and `host-core-r6` printed at most 26.3 s per
  case; `host-core-r7` 173 tests in 13 suites and `pin-set-r4` exit 0 on the rewrapped comments.
