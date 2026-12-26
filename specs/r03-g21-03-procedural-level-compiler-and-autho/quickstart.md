# Quickstart: R03-G21-03 (plan; commands run at implement)

All commands from the repository root; relative paths only; each test run alone in the foreground, under 540 s.

## 1. Lift L1 (own window)

```bash
pgrep -fl xcodebuild; pgrep -fl "swift-build|swift-test"; git status --short Packages/VisualCore docs/api
timeout 540 swift test --package-path Packages/VisualCore --filter IndexPermutationsTests
python3 scripts/check_public_api.py --update && git diff --stat docs/api   # exactly +3 lines, -0
python3 scripts/check_public_api.py                                         # "public declarations: 6525"
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCompilerTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCurriculumTests
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests   # whole target (T-009)
python3 scripts/prepush_scan.py
```

Then `reference-1` and `reference-2` (plan §Run-checks), each alone.

## 2. Curriculum and compiler

```bash
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PhaseGardenProbeTests
env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PhaseGardenProbeTests/writeCurriculum      # PROBE curriculum-digest, model-digest equal|differ
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter PhaseGardenRecompileTests                  # serial PROBE recompile seconds, each <= 10 s (analyze A4)
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PhaseGardenCoreTests --skip PhaseGardenCurriculumPinSetTests   # twice under RECORD, same digest
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCurriculumPinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests
```

## 3. Simulators (in parallel)

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-27.2 --action test --only-testing PhaseGardenCoreTests --result-name r03g2103-core-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-26.5 --action test --only-testing PhaseGardenCoreTests --result-name r03g2103-core-26
```

## 4. Expected values

- Catalog digest `4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9` (model; the Swift value is
  the evidence and is pinned by the RECORD rule).
- VisualCore public declarations 6,525; Phase Garden 212; undocumented 0.
- Every `PROBE oracle-seconds` and `PROBE recompile … seconds` value below 30 s in the parallel host runs; every
  serial `PROBE recompile … seconds` of `recompile-measure` at most 10 s.
- Whole compile (`resource-write`) about 60 s serial (estimate; analyze A8).
