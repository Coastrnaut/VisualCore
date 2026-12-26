# Quickstart: R03-G23-02 — Aurora Geode solver, proof and replay

As executed (reconciled 2026-12-26, T-R03G2302-033; solver commit `0135a624e`, move commit `bfb3a760a`). Every
command runs from the repository root through `python3
scripts/migration_ledger.py run-check --gate R03-G23-02 --name <name> -- <argv>` (plan.md §Compile and test plan, 31
rows); argument lists only.

## Before any edit

Long argument lists are wrapped with `\` for reading; each command is one argument list.

```text
git status --short Packages .github
pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'
git diff --exit-code --stat b6cd31861 -- Packages/ExperiencesRound03/AuroraGeode
git diff --exit-code --stat 2f56ad1ab HEAD -- Packages/ExperiencesRound03/AuroraGeode \
    Packages/VisualCore/Sources/VisualCoreSimulation
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline \
    .build/r03g2302-ag-api.txt --update
```

Expected: no foreign file under `Packages/ExperiencesRound03/AuroraGeode` or `.github`, no build running, both diffs
empty, `public declarations: 110; undocumented: 0`. As run (T-001): `baseline`, `baseline-head` and
`documented-decls-before` exit 0 with exactly these readings.

## Group a before the move

```text
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter \
    'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago|PhotonOrchard'
```

The filter is group a's line read from `ci.yml` at run time (`:292` with 4 names at plan; as run, `:293` with 5 names
after R03-G17-04 moved `PhotonOrchard`). Alone; its seconds go into the move's dated comment. As run
(`ci-mirror-a-before`, T-004): exit 0 in 276.3 s.

## Model (lead's private scripts, from a copy)

```text
VC_REPO=<repo> python3 run_all.py
```

Expected: prediction digest `f5a7c8a392427d77adc138f840c524682da192a3830e19d9d9de6680b7a1a29d`; "pins equal 27 of
27"; the spec's table, boundaries, refusals, tampers and digests.

## Install, build and test

```text
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter \
    'AuroraGeodeSolverProbeTests|AuroraGeodeSolverWorstTests'
```

Expected: 110 tests in 9 suites pass; the first two host-core runs print `PROBE replay-digest <hex>` while the pin
reads "RECORD" (model `daf06bf5…`); the lead pins only after two agreeing exit-0 runs; the probe run prints eight
`PROBE` lines, `worst-work 10000` among them (the clarify fallback, amendment P1).

As run: `build` exit 0 with no compile fix (8.5 s); `host-core` and `host-core-r2` 110 tests in 9 suites (18.8 s, 18.4
s), each printing `PROBE replay-digest daf06bf5…` (the model's); pinned; `host-core-r3` 110 tests (18.5 s); `probe` 5
tests in 2 suites (2.8 s) printing `replay-digest daf06bf5…`, `replay-digest-action7-a3 07363ab5…`,
`replay-digest-empty 8eafab8e…`, `fx-small-ms 159`, `wide-ms 2771`, `wide-work 10000`, `worst-ms 1516`,
`worst-work 10000`.

## After the install

```text
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline \
    .build/r03g2302-ag-api.txt --update
python3 scripts/check_public_api.py
```

Expected: `public declarations: 140; undocumented: 0`; PASS with no baseline line added ("public declarations: 6513"
since R03-G17-04's lift `c5bd6e3c7`; analyze A2). The pin itself is proven by the third host run; `pin-set` runs once,
at the close (below; analyze A4). As run: `documented-decls` 140, undocumented 0; `api` "public declarations: 6513",
PASS.

## The group move

Lead only, one writer of `ci.yml`, after R03-G17-04's T-024 … T-025 (its A7 holds since its scene install
`c1b2ce99d`; analyze A1): re-read `ci.yml` from `HEAD` (with `PhotonOrchard` moved, group a has 5 names and group c
12), remove
`AuroraGeode|SnowflakeFoundry|GeodeLocksmith` from group c's filter, append them to group a's, add a dated comment
naming the seconds directly above group a's entry (below R03-G17-04's comment if it landed first), commit `ci.yml`
alone, then:

```text
git log -1 --stat --format=%h -- .github/workflows/ci.yml
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <group c's committed filter>
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <group a's committed filter>
```

Expected: `ci.yml` only (amendment P5); group c 9 names (10 if `PhotonOrchard` were still there), group a 8 (7
without it); both mirrors within 540 s, group c about 340 … 390 s and group a about 330 … 350 s (a warning above 432
s; past 459 s the group d / group e rule of plan.md applies).

As run: the move commit `bfb3a760a` changes `ci.yml` alone (5 insertions, 2 deletions); `git show -U0` shows three
hunks, because the unchanged `- group: a` line (`:295`) separates the dated comment (`:292 … 294`, below R03-G17-04's
comment) from group a's filter (`:296`); group c's filter is `:316`. `ci-mirror-c` (9 names) exit 0 in 350.2 s and
`ci-mirror-a` (8 names, `PhotonOrchard` among them) exit 0 in 379.7 s, both under 432 s, so no further move.

## Simulators (parallel pair)

```text
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-27.2 --action test --only-testing AuroraGeodeCoreTests --result-name r03-g23-02-core-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-26.5 --action test --only-testing AuroraGeodeCoreTests --result-name r03-g23-02-core-26
```

As run: `core-27` and `core-26` exit 0, each 110 tests in 9 suites (20.2 s and 20.1 s), the pin held on both.

## Closing rows

`reference-1`, `reference-2`, `script-tests-a`, `-b`, `-c` (each alone; each through run-check with
`--timeout 900` before `--`, analyze A11), `docs`, `ci-read` after the pushes, then after converge `pin-set` and
`catalog` last (plan.md rows 24 … 31 and 16). As run so far: `reference-1` and `reference-2` exit 0 (33.3 s, 41.7 s),
`script-tests-a`, `-b`, `-c` exit 0 (59.4 s, 52.4 s, 403.7 s); `docs`, `ci-read`, `pin-set` and `catalog` are open:

```text
git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- \
    Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift
python3 scripts/build_catalog.py --check
```

Expected: the file listed with exit 0 (no "RECORD" left); the catalog check passes.

## Using the solver (illustration; the values are the installed tests' for fx-small)

```swift
let level: AuroraGeodeLevel = try AuroraGeodeFixtures.fxSmall()
switch try AuroraGeodeSolver.solve(level) {
case .solved(let witness):
    let actions: [AuroraGeodeAction] = AuroraGeodeReplay.actions(for: witness, in: level)  // 4 edits + commit
    let honest: Bool = AuroraGeodeReplay.verify(level, witness: witness)                   // true
    let proven: Int? = try witness.certificate.map { try AuroraGeodeReplay.verifyCertificate(level, $0) }  // 2
default:
    break
}
```
