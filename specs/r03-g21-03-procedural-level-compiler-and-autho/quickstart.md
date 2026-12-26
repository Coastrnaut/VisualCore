# Quickstart: R03-G21-03 (commands as run at implement, 2026-12-26, with the measured values)

All commands from the repository root; relative paths only; each test run alone in the foreground, under 540 s. The
measured value after each command is the run-check of the same name (`.autonomy/migration/checks/R03-G21-03.<name>`).

## 1. Lift L1 (own window; lift commit 4b62b10b8)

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

Measured: `host-vc` 3 tests in 1 suite (0.063 s); `documented-api-vc` PASS; `type-check-scan-vc` no long-expression
warning naming the files; the baseline diff +3 / −0 (6,523 → 6,526 lines); `api-lift` "public declarations: 6525;
undocumented: 0"; `ww-unchanged` 31 tests (0.79 s); `nmr-unchanged` 25 tests (32.3 s); `host-vc-math` 515 tests in
68 suites (4.3 s). Then `reference-1` (3/3 steps) and `reference-2` (4/4 steps) (plan §Run-checks), each alone.

## 2. Curriculum and compiler (curriculum commit 2e2c62bfb)

```bash
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PhaseGardenProbeTests
env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PhaseGardenProbeTests/writeCurriculum      # PROBE curriculum-digest, model-digest equal|differ
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter PhaseGardenRecompileTests                  # serial PROBE recompile seconds, each <= 10 s (analyze A4)
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenProbeTests   # CI mode
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PhaseGardenCoreTests --skip PhaseGardenCurriculumPinSetTests   # twice under RECORD, same digest
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCurriculumTests   # after the pin
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCurriculumPinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests
```

Measured:

- `build` exit 1 (`PhaseGardenRecompileTests.swift:446`, a `String` concatenation passed as a `Comment`), fixed;
  `build-r2` exit 0.
- `probe-full` 4 tests in 1 suite (16.9 s): every band equal to the model's grounding row (accepted 248, 437, 123,
  43 = 22 + 21, 5 = 2 + 3; counter runs 20,083, 232,997, 649,551, 2,253,025, 1,573,138); longest case 8.82 s (band
  index 3, attempts 0…499).
- `resource-write` 1 test (144.7 s, the one exempt tool run: compile 74.35 s, then the counter re-count): attempts 58,
  42, 116, 363, 5,341 and the rejections equal to the model; `PROBE curriculum-digest
  4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9`, `curriculum-model-digest equal`; 66,233 bytes.
- `recompile-measure` (14 cases) put {band 4, authored 0, slots 2…7} at 9.69 s and {8…9} at 10.94 s; both were split;
  `recompile-measure-r2` 16 cases, every one byte-equal, longest 9.60 s serial (slot 17), 74.5 s in all.
- `probe` (CI mode) 4 tests in 1 suite (3.4 s); accepted 32, 49, 8, 5, 0 of 100 per band index.
- `host-core` and `host-core-r2` exit 1 (three `counterEqualsAPlainEnumeration` cases, a test-side fix);
  `host-core-a2` and `host-core-a3` exit 0, 164 tests in 13 suites, the same digest; longest parallel case 21.7 s.
- `pin` 19 tests in 1 suite; `pin-set` 1 test in 1 suite; `host-core-r3` 165 tests in 14 suites (27.1 s).

## 3. Simulators (in parallel, after the curriculum commit)

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-27.2 --action test --only-testing PhaseGardenCoreTests --result-name r03g2103-core-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-26.5 --action test --only-testing PhaseGardenCoreTests --result-name r03g2103-core-26
```

Measured: `core-27` 165 tests in 14 suites (53.8 s) and `core-26` 165 tests in 14 suites (54.3 s), each loading the
pinned digest (run-checks 178.2 s each). Simulator results, not device evidence. Then `ci-mirror-c` (group c filter of
`ci.yml:316`, read at run time): 397.6 s wall (base 350.197 s), Phase Garden stays in group c.

## 4. Expected values (as measured)

- Catalog digest `4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9`: the Swift value from
  `resource-write`, equal to the model's, pinned in `pinnedDigest` after two agreeing RECORD runs.
- VisualCore public declarations 6,525 (`api-lift`, `api-baseline`); Phase Garden 212 (`documented-decls`, 142 + 70);
  undocumented 0.
- Every `PROBE oracle-seconds` and `PROBE recompile … seconds` value below 30 s in the parallel host runs (at most
  21.7 s in `host-core-a3`, 16.2 s in `host-core-r3`, 16.9 s in `ci-mirror-c`); every serial `PROBE recompile …
  seconds` of `recompile-measure-r2` at most 10 s (at most 9.60 s).
- Whole compile (`resource-write`) 74.35 s serial (estimate about 60 s; analyze A8).
