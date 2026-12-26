# Quickstart: R03-G19-03 — Pendulum Timeglass curriculum

Every command below runs from the repository root with relative paths only and is recorded as
`python3 scripts/migration_ledger.py run-check --gate R03-G19-03 --name <check> -- <command>`. Host and simulator runs
stay under 540 s each; a run that nears it is split, never extended. No run-check, tick or source edit happens while
`scripts/test_scripts.py` runs.

## 1. Baselines (T-001; before any file is installed)

```bash
git diff --exit-code --stat 1bc82161f -- Packages/ExperiencesRound03/PendulumTimeglass \
  Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreSimulation        # baseline
git diff --exit-code --stat 1bc82161f HEAD -- Packages/ExperiencesRound03/PendulumTimeglass \
  Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreSimulation        # baseline-head
git diff --exit-code --stat fb8983bda HEAD -- Packages/ExperiencesRound03/Package.swift              # baseline-package
```

The package baseline uses the HEAD form against fb8983bda, the file's last commit (R03-G18-03's `WavefrontWeaverCore`
resources hunk; empty stat at analyze, 2026-12-25), since another gate may hold a working-tree hunk there. If another
gate commits a hunk first, name that commit and note the reason.

## 2. Install, build, bootstrap

1. Install agent A's and B's files and agent C's probe test (reviewed and owned by the lead); create
   `Packages/ExperiencesRound03/PendulumTimeglass/Core/Resources/PendulumTimeglassCurriculum.json` holding `{}` (the
   bootstrap; never committed); add `resources: [.copy("Resources/PendulumTimeglassCurriculum.json")]` to the
   `PendulumTimeglassCore` target (lines 164 … 167).
2. `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` (`build`).
3. `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests --skip
   PendulumTimeglassCurriculumTests` (`host-bootstrap`; diagnostic only).

## 3. Probe and resource

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PendulumTimeglassProbeTests                                                               # probe
env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PendulumTimeglassProbeTests                                                               # probe-full
env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter PendulumTimeglassProbeTests/writeCurriculum                                               # resource-write
```

`probe` is the CI mode (each band stops at 20 accepted); `probe-full` the 1,000-attempt grounding (a tuning rerun is
`probe-r2` with the `probe-full` argv). Read the `PROBE band …` lines against the model table in research.md; read
`PROBE curriculum-model-digest`. On `differ`, in the model directory: `grep '^PROBE curriculum-line ' <log> | cut -d' '
-f4- | diff - <(tail -n +2 digest-lines.txt)`, trace the first differing draw, record it in research §Tuning. Never edit
the catalog to match.

## 4. Host runs and the pin

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests  # host-core
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests  # host-core-r2
```

Both must exit 0 and print the same `PROBE curriculum-digest <value>`. Write that value over "RECORD" in
`PendulumTimeglassCurriculumTests` (the pin), then run the same command as `host-core-r3` (the tick evidence).

## 5. Documentation and API

```bash
python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/PendulumTimeglass \
  --baseline .build/r03g1903-pt-api.txt --update                                                     # documented-decls
python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PendulumTimeglass/Core  # documented-api
python3 scripts/check_public_api.py                                                                  # api
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests \
  --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100
                                                                                     # type-check-scan
```

`documented-decls` printed 137 public declarations and 0 undocumented before this feature (re-read at analyze) and 210
public declarations, 0 undocumented, after it (2026-12-25).

## 6. Commit, then simulators and CI mirror

Commit sources, tests, the generated resource, the `Package.swift` hunk (alone: `git diff -U0` cut and `git apply
--cached --unidiff-zero`) and the pin together, with explicit paths; `python3 scripts/prepush_scan.py`; push.

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-27.2 --action test --only-testing PendulumTimeglassCoreTests --result-name r03g1903-core-27
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
  --destination sim-26.5 --action test --only-testing PendulumTimeglassCoreTests --result-name r03g1903-core-26
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests          # round03-curricula
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter of ci.yml line 312>'
                                                                                                     # ci-mirror-c
```

The two simulator runs go as a parallel pair. `ci-mirror-c` must stay at most 459 s (estimate about 384 s: 357.4 s at
R03-G18-03 plus about 27 s) with each new suite at most 60 s; otherwise follow the group-d move in plan.md.

## 7. Reference, scripts, docs, catalog

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim \
  reference-clean                                                                                    # reference-1
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 \
  projectm-reference-ios27 projectm-reference-ios26                                                  # reference-2
python3 scripts/test_scripts.py -k '__main__.[A-L]*'                                                 # script-tests-a
python3 scripts/test_scripts.py -k '__main__.[M-Z]*'                                                 # script-tests-b
python3 scripts/test_scripts.py -k 'tool_tests_*'                                                    # script-tests-c
python3 scripts/validate_docs.py                                                                     # docs
python3 scripts/build_catalog.py --check                                                             # catalog (last)
```

Update `README.md` (and its date) and `docs/automatedtesting.md` before `docs`. Then converge rounds, seal and record.

## Expected outcomes

- 100 entries, 20 per band, authored first; every level unique (solver count 1, certificate re-check 1, plain count
  1), reachable (verify, play replay, plain depth equal to moves), keys and fingerprints distinct.
- Authored values as the spec table; first drafts as spec "Model predictions" (draws 11, 16, 16, 21, 30 and 13, 16,
  16, 21, 40).
- Earlier curriculum digests and the VisualCore API baseline unchanged; no renderer, shader or GLSL file touched.
- No device step: device automation for this feature is none and stays disabled until after ImplementationLock-100.
