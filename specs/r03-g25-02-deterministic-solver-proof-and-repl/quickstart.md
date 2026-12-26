# Quickstart: R03-G25-02 — Geode Locksmith solver, proof and replay

All commands from the repository root, each through `python3 scripts/migration_ledger.py run-check --gate R03-G25-02
--name <name> [--timeout <s>] -- <argv>` (plan §Compile and test plan has all 26 with their argv). Each long run goes in
its own call (`run_in_background` when long, never a trailing `&`); no two `swift test` runs of one package overlap;
nothing in the working tree is edited while one compiles it.

## 1. Before any edit

```bash
git status --short Packages .github          # nothing under GeodeLocksmith, VisualCore or .github modified
pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'   # no run of this repository
```

Run-checks `baseline` (empty from `a59f998c5`), `baseline-head` (empty from the clarify commit `4012a4f6b`) and
`documented-decls-before` (`public declarations: 102; undocumented: 0`).

## 2. Install and build

Copy in the five files (two Core, three CoreTests; plan §Project Structure) after the lead compared every cross-agent
reference with the frozen list (contracts/solver.md). Then `build`, `g2501-unchanged`, `no-private-search`,
`no-judgement-memo`, `documented-decls` (131; 0 undocumented), `documented-api`, `type-check-scan`.

## 3. The RECORD pair and the pin

```text
host-core      timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests
host-core-r2   (same)
```

Both exit 0 with "120 tests in 8 suites"; each log holds one `RECORD replay-digest <hex>` and one `PROBE
replay-digest <hex>` line, all four equal (model `ac62c557…`). Then the lead writes the value into
`GeodeLocksmithReplayTests.pinnedReplayDigest` (one line) and runs `host-core-r3` (the comparison) and `probe`
(`--filter GeodeLocksmithSolverProbeTests`: the eight `PROBE` lines, each once; `deep-work 211`, `worst-work 3145`).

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

## 5. Before converge, then the close (the order of tasks.md; analyze A6)

1. `script-tests-a`, `-b`, `-c` with run-check `--timeout 900`, each alone (T-028).
2. `docs` (T-029); reconcile (T-030; the next free `docs-rN` after a document change).
3. `ci-read` (`gh run list --workflow ci.yml --branch main --limit 3`; never watch a queued run; the next free
   `ci-read-rN` with `--limit 10` if the run is no longer listed) (T-031).
4. Converge (T-032), then `ci-mirror-a` once, alone, on the final tree: group a's filter read from `ci.yml` (line 296,
   8 names) as one argument; under 432 s expected (estimate 390 … 405 s with R03-G24-02's suites); past 459 s the
   R03-G17-04 move rule; its seconds into the documents, checked by the next free `docs-rN` (T-033).
5. `pin-set` (no "RECORD" pin left), then `catalog` last (T-034).

README.md is committed through a staged blob built on `HEAD:README.md` (research S16), never `git add README.md`
while another gate's edit sits in the working tree.

No reference regression: this gate changes no VisualCore file. If it does, `reference-1` and `reference-2` run, each
alone, with run-check `--timeout 900`; another gate's VisualCore change carries its own reference regression.

## 6. Model (expected values)

```bash
python3 .autonomy/private/lead-scripts/g2502/run_all.py
```

Prediction digest `b0d6decd3e61d1a9d802a8cf98908a24b905df0e15119df0fb929714c430ec6e`; "pins 29 reproduced 29".
