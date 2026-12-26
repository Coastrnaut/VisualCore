# Quickstart: R03-G23-02 — Aurora Geode solver, proof and replay

Proposals until installed. Every command runs from the repository root through `python3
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
empty, `public declarations: 110; undocumented: 0`.

## Group a before the move

```text
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter \
    'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'
```

The filter is group a's line read from `ci.yml` at run time (`:292` at plan). Alone; its seconds go into the move's
dated comment.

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

## After the install

```text
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline \
    .build/r03g2302-ag-api.txt --update
python3 scripts/check_public_api.py
```

Expected: `public declarations: 140; undocumented: 0`; PASS with no baseline line added ("public declarations: 6513"
since R03-G17-04's lift `c5bd6e3c7`; analyze A2). The pin itself is proven by the third host run; `pin-set` runs once,
at the close (below; analyze A4).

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

Expected: `ci.yml` only, two hunks (amendment P5); group c 9 names (10 if `PhotonOrchard` were still there), group a
8 (7 without it); both mirrors within 540 s, group c about 340 … 390 s and group a about 330 … 350 s (a warning above
432 s; past 459 s the group d / group e rule of plan.md applies).

## Simulators (parallel pair)

```text
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-27.2 --action test --only-testing AuroraGeodeCoreTests --result-name r03-g23-02-core-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
    --destination sim-26.5 --action test --only-testing AuroraGeodeCoreTests --result-name r03-g23-02-core-26
```

## Closing rows

`reference-1`, `reference-2`, `script-tests-a`, `-b`, `-c` (each alone; each through run-check with
`--timeout 900` before `--`, analyze A11), `docs`, `ci-read` after the pushes, then after converge `pin-set` and
`catalog` last (plan.md rows 24 … 31 and 16):

```text
git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- \
    Packages/ExperiencesRound03/AuroraGeode/CoreTests/AuroraGeodeReplayTests.swift
python3 scripts/build_catalog.py --check
```

Expected: the file listed with exit 0 (no "RECORD" left); the catalog check passes.

## Using the solver (proposal)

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
