# Quickstart: R03-G22-03 — Moire Observatory curriculum

Repository-relative commands; run from the repository root. Evidence is recorded only through
`python3 scripts/migration_ledger.py run-check --gate R03-G22-03 --name <name> -- <argv>` (plan §Run-checks).

## 1. The model (lead; never committed)

```bash
VC_REPO=. python3 -I -B .autonomy/private/lead-scripts/g2203/run_all.py > <scratch>/out.txt   # about 13 s; exit 0
cmp <scratch>/out.txt .autonomy/private/lead-scripts/g2203/out.txt                            # no output: equal
grep -E "catalog digest|prediction digest|band medians" <scratch>/out.txt
```

Expected: catalog digest `ab7c5836…`, prediction digest `4953f192…` (the pin line reads the committed R03-G22-01/02
tests through `VC_REPO`), medians [2.0, 3.0, 4.0, 5.0, 6.0].

## 2. Build and first measurements

```bash
pgrep -fl xcodebuild; pgrep -fl "swift-build|swift-test"           # nothing running
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter MoireObservatoryProbeTests                                # grounding vs research D8
env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter MoireObservatoryProbeTests/writeCurriculum                # writes the resource
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter MoireObservatoryCurriculumTests/loadTimeIsPrinted          # PROBE load seconds, budget 1.0
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter MoireObservatoryRecompileTests                            # serial seconds per case
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter MoireObservatoryOracleTests                               # serial seconds per case
```

Read `PROBE curriculum-digest` and `PROBE curriculum-model-digest equal`; split any case above 10 s serial.

## 3. Pin (RECORD rule)

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests \
  --skip MoireObservatoryCurriculumPinSetTests                       # twice: host-core, host-core-r2
# write the agreeing digest into MoireObservatoryCurriculumTests' pin, then:
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCurriculumTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCurriculumPinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests
```

## 4. Simulator, iOS 27.2 only (from an export outside ~/Documents; plan §Simulator matrix)

Make the export (plan §Simulator matrix, including the two ANGLE xcframeworks), then:

```bash
python3 <export>/scripts/xcodebuild_package.py \
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing MoireObservatoryCoreTests --result-name r03g2203-core-27-x
```

A stall ("timed out while preparing to run tests"): `sample` the simulator's xctest process before any retry.

## 5. CI mirror and close

```bash
# the group c filter of ci.yml:316 (round03-host-tests), copied verbatim at run time
F='PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|'
F="${F}TimeLockLabyrinth|PhaseGarden|MoireObservatory"
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter "$F"
```

At 459 s or more: move `MoireObservatory` to group e, or to the next free letter (plan §CI). Then the script tests
(three parts, alone), `python3 scripts/validate_docs.py`, `python3 scripts/validate_autocreator.py`, the CI read (may be
deferred by the owner ruling of 2026-12-26) and last `python3 scripts/build_catalog.py --check`.
