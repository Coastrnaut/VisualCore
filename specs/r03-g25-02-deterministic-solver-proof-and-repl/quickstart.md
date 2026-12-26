# Quickstart: R03-G25-02 — Geode Locksmith solver, proof and replay

All commands from the repository root, each through `python3 scripts/migration_ledger.py run-check --gate R03-G25-02
--name <name> [--timeout <s>] -- <argv>` (plan §Compile and test plan has all 26 with their argv). Each long run goes in
its own call (`run_in_background` when long, never a trailing `&`); no two `swift test` runs of one package overlap;
nothing in the working tree is edited while one compiles it.

As run (reconciled 2026-12-26, T-R03G2502-030): the readings below are the run-check logs'
(`.autonomy/logs/migration/R03-G25-02.<name>.log`); sections 1 … 4 and the first two steps of section 5 have run, the
rest follows at T-031 … T-034.

## 1. Before any edit

```bash
git status --short Packages .github          # nothing under GeodeLocksmith, VisualCore or .github modified
pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'   # no run of this repository
```

Run-checks `baseline` (empty from `a59f998c5`), `baseline-head` (empty from the clarify commit `4012a4f6b`) and
`documented-decls-before` (`public declarations: 102; undocumented: 0`).

As run: these were not run before the install (the T-001 slip); `baseline-committed` (`git diff --exit-code --stat
a59f998c5 HEAD` on the committed tree, which held none of the drafts) and `baseline-head` ran after it, exit 0 with
empty stats, and `documented-decls-before` on a `git archive` export of HEAD read "public declarations: 102;
undocumented: 0".

## 2. Install and build

Copy in the five files (two Core, three CoreTests; plan §Project Structure) after the lead compared every cross-agent
reference with the frozen list (contracts/solver.md). Then `build`, `g2501-unchanged`, `no-private-search`,
`no-judgement-memo`, `documented-decls` (131; 0 undocumented), `documented-api`, `type-check-scan`.

As run: `build` 26.5 s, "Build complete! (24.24 sec)", no warning; `g2501-unchanged` empty; `no-private-search` both
files listed; `no-judgement-memo` the solver file listed; `documented-decls` 131, 0 undocumented; `documented-api` PASS,
30 VisualCore names used, 30 documented; `type-check-scan` 23.0 s, no warning.

## 3. The RECORD pair and the pin

```text
host-core      timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests
host-core-r2   (same)
```

Both exit 0 with "120 tests in 8 suites"; each log holds one `RECORD replay-digest <hex>` and one `PROBE
replay-digest <hex>` line, all four equal (model `ac62c557…`). Then the lead writes the value into
`GeodeLocksmithReplayTests.pinnedReplayDigest` (one line) and runs `host-core-r3` (the comparison) and `probe`
(`--filter GeodeLocksmithSolverProbeTests`: the eight `PROBE` lines, each once; `deep-work 211`, `worst-work 3145`).

As run: `host-core` 40.6 s ("120 tests in 8 suites passed after 19.915 seconds") and `host-core-r2` 26.7 s (14.039 s)
printed `ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e` in all four lines, the model's; pinned at
`GeodeLocksmithReplayTests.swift:235`; `host-core-r3` 18.8 s (7.493 s) passed with the pin; `probe` 9.2 s, "4 tests in 1
suite passed after 0.183 seconds", each line once (`fx-small-ms 2`, `deep-ms 4`, `deep-work 211`, `worst-ms 183`,
`worst-work 3145`).

## 4. Committed tree

`api` (PASS, no line added by this gate: 6516 at `561d3e0fe`, or a later foreign commit's move named in the tick),
`vc-unchanged` (empty from `f5bdd1908`, scoped to VisualCoreMath,
VisualCoreParameters, VisualCoreSimulation and their tests), then `core-27` and `core-26` as a parallel pair:

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-27.2 --action test --only-testing GeodeLocksmithCoreTests --result-name r03-g25-02-core-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-26.5 --action test --only-testing GeodeLocksmithCoreTests --result-name r03-g25-02-core-26
```

As run: `api` PASS, "public declarations: 6516; undocumented: 0" (R03-G18-04's lift `64eb91fc1` moved it to 6519
afterwards, foreign); `vc-unchanged` empty; `core-27` 22.0 s (Swift Testing 7.151 s) and `core-26` 21.7 s (7.503 s),
both "120 tests in 8 suites" and `** TEST SUCCEEDED **` on `61139930d`'s tree, `worst-ms` 748 / 740.

## 5. Before converge, then the close (the order of tasks.md; analyze A6)

1. `script-tests-a`, `-b`, `-c` with run-check `--timeout 900`, each alone (T-028).
2. `docs` (T-029); reconcile (T-030; the next free `docs-rN` after a document change).
3. `ci-read` (`gh run list --workflow ci.yml --branch main --limit 3`; never watch a queued run; the next free
   `ci-read-rN` with `--limit 10` if the run is no longer listed) (T-031).
4. Converge (T-032), then `ci-mirror-a` once, alone, on the final tree: group a's filter read from `ci.yml` (line 296,
   8 names) as one argument; under 432 s expected (estimate 390 … 405 s with R03-G24-02's suites); past 459 s the
   R03-G17-04 move rule; its seconds into the documents, checked by the next free `docs-rN` (T-033).
5. `pin-set` (no "RECORD" pin left), then `catalog` last (T-034).

As run so far: `script-tests-a` 45.0 s ("Ran 557 tests" OK), `-b` 22.7 s (508 OK), `-c` 340.6 s (356 OK); `docs` "PASS:
620 feature dossiers checked, 0 problems"; T-030 is this reconcile. Not run yet: `ci-read`, `ci-mirror-a`, `pin-set`,
`catalog`. R03-G24-02's `ci-mirror-a` (344.1 s, exit 0) already ran after this gate's solver commit, with the Geode
Locksmith bundle at 120 tests in 8 suites in 8.1 s.

README.md is committed through a staged blob built on `HEAD:README.md` (research S16), never `git add README.md`
while another gate's edit sits in the working tree.

No reference regression: this gate changes no VisualCore file. If it does, `reference-1` and `reference-2` run, each
alone, with run-check `--timeout 900`; another gate's VisualCore change carries its own reference regression.

As run: no VisualCore file changed; neither chunk ran.

## 6. Model (expected values)

```bash
python3 .autonomy/private/lead-scripts/g2502/run_all.py
```

Prediction digest `b0d6decd3e61d1a9d802a8cf98908a24b905df0e15119df0fb929714c430ec6e`; "pins 29 reproduced 29".
