# Quickstart: R03-G25-04 — verify the Geode Locksmith scene

Date: 2026-12-27. Corrected at tasks, 2026-12-27: model hash (K1), rows of §5 (K3, K7). Corrected at
analyze, 2026-12-27: §3 (A4), §6 (A6). Run from the repository root.
The recorded form of every command is its row in plan.md §Run-checks.

## 1. The model

`<scratch>` is any folder outside the repository.

```bash
cp -R .autonomy/private/lead-scripts/g2504 <scratch>/g2504
python3 -B <scratch>/g2504/plan_solids.py
(cd <scratch>/g2504 && GL_CURRICULUM=<curriculum> python3 -B plan_run.py)
(cd <scratch>/g2504 && GL_CURRICULUM=<curriculum> python3 -B plan_probe.py)
shasum -a 256 <scratch>/g2504/probe.txt
# 96efc4e1da316a42c74463b5b9163137d551c46a6598ad89b73f4f55b387487d
```

`plan_run.py` ends with `RESULT all checks passed` (under a minute) and exits 1 on a failed check.
`<curriculum>` is the full path of `GeodeLocksmithCurriculum.json` in `GeodeLocksmith/Core/Resources`. Without the
variable the scripts look for it relative to the repository root.

## 2. The lift is there

```bash
git grep -n -F -e "enum HexLayout" -e "func nearest(_ meshes" -e "func standsInPlace(" -e "func facetIndex(" \
    -e "func images(of cells" -e "func locked(" -e "stamped:" HEAD -- Packages/VisualCore/Sources
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests
```

Each of the seven patterns is printed at least once and the kernel, solver and curriculum tests pass (191 tests in 14
suites). R03-G24-04's reference rows are green as well. Otherwise stop: this gate writes no layout and no raster.

## 3. Pieces first

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
    --filter GeodeLocksmithSceneTests.GeodeLocksmithSceneTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneProbeTests
```

The first command runs 3 tests at this point. Phase 1 prints 8 lines equal to lines 1 … 8 of `probe.txt`.

## 4. The scene

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneTests \
    --skip GeodeLocksmithScenePinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithSceneTests
```

Run the first command twice. Write the five pins only when both runs exit 0 and print the same digests. Read the number
of tests in the log (26, then 27; all numbers in plan.md §Run-checks): a filter that matches nothing also exits 0. Then
compare the probe lines:

```bash
grep -a '^PROBE ' .autonomy/logs/migration/R03-G25-04.probe-r2.log | diff - <scratch>/g2504/probe.txt
```

Nothing is printed when all lines agree. The comparison takes the whole log, so a line too many shows as well.

## 5. Nothing shared changed

```bash
git diff --exit-code --stat '<scene commit>^' '<scene commit>' -- \
    Packages/VisualCore Packages/VisualCoreRendering docs/api
python3 scripts/check_public_api.py
```

The same `git diff` for the experience commit and for every later code commit of this gate. The scene target also builds
in Release without test support, and at the close the core stands as R03-G24-04 left it:

```bash
timeout 540 swift build -c release --package-path Packages/ExperiencesRound03 --target GeodeLocksmithScene
git diff --exit-code --stat '<lift commit>' -- Packages/ExperiencesRound03/GeodeLocksmith/Core \
    Packages/ExperiencesRound03/GeodeLocksmith/CoreTests
```

## 6. Simulator, iOS 27.2

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
    --only-testing GeodeLocksmithSceneTests GeodeLocksmithExperienceTests --result-name r03g2504-sim-27
```

The simulator log also holds the lines that contract §8 names as outside the 341. Leave them out before comparing:

```bash
grep -a '^PROBE ' .autonomy/logs/migration/R03-G25-04.sim-27.log \
    | grep -a -v -E '^PROBE (scene-digest|compile-ms|readability|still|still-coverage|still-kind) ' \
    | diff - <scratch>/g2504/probe.txt
```

Then the same with only the still suite and the still-writing variable exported. Look at gl-093 first (tier 3, 19
crystals), then gl-001 at its start: the stub in a hexagon must not look like a match. Compare the copies:

```bash
python3 scripts/compare_stills.py --a docs/apps/geode-locksmith/stills/ios27 \
    --b <export>/docs/apps/geode-locksmith/stills/ios27 --limit 0
```

## 7. CI mirror and documents

Group a's filter as it stands in `.github/workflows/ci.yml`, at most 432 s; above it the edit of plan.md §CI. Then
`python3 scripts/validate_docs.py`, the script tests in three parts, and last
`python3 scripts/build_catalog.py --check`.

## What this does not show

Simulator results are not device results. The stills show plain Lambert colours; the look belongs to R03-G25-05.
