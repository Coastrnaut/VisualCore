# Quickstart: R03-G24-02 — Snowflake Foundry solver, proof and replay

All commands from the repository root, each through `python3 scripts/migration_ledger.py run-check --gate R03-G24-02
--name <name> [--timeout <s>] -- <argv>` (plan §Compile and test plan has all 26 with their argv). Each long run goes in
its own call (`run_in_background` when long, never a trailing `&`); no two `swift test` runs of one package overlap;
nothing in the working tree is edited while one compiles it.

## 1. Before any edit

```bash
git status --short Packages .github          # nothing under Packages or .github modified by another gate
pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'   # no run of this repository
```

Run-checks `baseline`, `baseline-head` (both empty diffs) and `documented-decls-before` (`public declarations: 107;
undocumented: 0`).

## 2. Install and build

Copy in the five files (two Core, three CoreTests; plan §Project Structure) after the lead compared every cross-agent
reference with the frozen list (contracts/solver.md). Then `build`, `g2401-unchanged`, `no-private-search`,
`no-judgement-memo`, `documented-decls` (136; 0 undocumented), `documented-api`, `type-check-scan`.

## 3. The RECORD pair and the pin

```text
host-core      timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests
host-core-r2   (same)
```

Both exit 0 with "119 tests in 8 suites"; each log holds one `RECORD replay-digest <hex>` and one `PROBE
replay-digest <hex>` line, all four equal (model `b014f566…`). Then the lead writes the value into
`SnowflakeFoundryReplayTests.pinnedReplayDigest` (one line) and runs `host-core-r3` (the comparison) and `probe`
(`--filter SnowflakeFoundrySolverProbeTests`: the eight `PROBE` lines, each once; `wide-work 79`, `worst-work 898`).

## 4. Committed tree

`api` (PASS, 6516 since R03-G16-05's `d03dc8474`, no line added by this gate), `vc-unchanged` (empty from
`2dfe3d8ca`, scoped to VisualCoreMath, VisualCoreParameters, VisualCoreSimulation and their tests), then `core-27`
and `core-26` as a parallel pair:

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-27.2 --action test --only-testing SnowflakeFoundryCoreTests --result-name r03-g24-02-core-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-26.5 --action test --only-testing SnowflakeFoundryCoreTests --result-name r03-g24-02-core-26
```

## 5. Before converge, after converge, close

1. Before converge: `script-tests-a`, `-b`, `-c` with run-check `--timeout 900`, each alone; `docs`; `ci-read` (`gh
   run list --workflow ci.yml --branch main --limit 3`; never watch a queued run).
2. After converge (analyze A1): `ci-mirror-a` once, alone, on the final tree: group a's filter read from `ci.yml`
   (line 296, 8 names) as one argument; under 432 s expected (estimate 385 … 395 s); past 459 s the R03-G17-04 move
   rule; a later change under `Packages` takes the next free `ci-mirror-a-rN`.
3. Close: `pin-set` (no "RECORD" pin left), then `catalog` last.

No reference regression: no VisualCore file changes (amendment A1). If one does, `reference-1` and `reference-2` run,
each alone, with run-check `--timeout 900`.

## 6. Model (expected values)

```bash
cp -R .autonomy/private/lead-scripts/g2402 <scratch>/g2402 && cd <scratch>/g2402 && VC_REPO=<repo> python3 run_all.py
```

Prediction digest `a24fe8e13a8a984eae22b98d2f3d397533c260fbf5faf7a4ef02e2bf8af85964`; "pins 28 reproduced 28".
