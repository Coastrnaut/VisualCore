# Quickstart: R03-G25-03

From the repository root; relative paths; each run alone in the foreground and under 540 s. Names in parentheses are
the run-checks of plan §Run-checks. `<export>` and `<clone>` are defined in plan §Simulator matrix.

## 0. Which branch

```bash
git log --oneline -1 -- Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift   # empty: branch A; else branch B
git status --short Packages/VisualCore docs/api                                        # empty before a lift window
pgrep -fl "xcodebuild|swift-build|swift-test"                                          # nothing
```

## 1. Branch A only: the lift (own window and commit)

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter HexSymmetryTests           # host-lift
python3 scripts/check_public_api.py --update && git diff --stat docs/api                      # exactly +9 lines
python3 scripts/check_public_api.py                                                           # api-lift
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests        # host-shared
python3 scripts/prepush_scan.py
```

Then the lift commit and push, then `reference-1` and `reference-2-x`.

**Branch B (expected)** runs `lift-present`, `lift-signatures` and `host-lift` (argvs in plan §Run-checks) and writes
nothing.

## 2. Curriculum and compiler

```bash
timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests              # build
env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter GeodeLocksmithProbeTests/writeCurriculum                                           # resource-write
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter GeodeLocksmithCurriculumTests/loadTimeIsPrinted                                    # load-measure
timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel \
  --filter 'GeodeLocksmithRecompileTests|GeodeLocksmithOracleTests'                           # recompile-measure
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
  --filter GeodeLocksmithCoreTests --skip GeodeLocksmithCurriculumPinSetTests                 # host-core, twice
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests   # after the pin
```

Expected: `PROBE curriculum-digest e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4`, printed by
`resource-write` and by both RECORD runs; rejections ambiguous 55, noStart 1, untaught 18; every recompile case
byte-equal and at most 10 s serial; every parallel case under 30 s; `PROBE load seconds` at most 1.0.

## 3. Simulator (after the curriculum commit)

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing GeodeLocksmithCoreTests --result-name r03g2503-core-27                       # core-27-x
```

Expected: every test passes and the bundled resource loads with the pinned digest. Not device evidence.

## 4. CI mirror and close

`ci-mirror-a` with group a's filter read from `.github/workflows/ci.yml` at run time: below 432 s nothing, 432 …
459 s a note, 459 s or more the move of plan §CI. Then the script tests a, b, c alone, documents, `docs`,
`autocreator`, `ci-read` (or its deferral), converge, `catalog` last, seal, record.

## When something differs

| Sign | Do |
|---|---|
| another digest | compare the digest lines entry by entry with the model's `out.txt`; the first different index names the attempt; compare draft, locks, start in that order |
| `recipe(index:reason:)` at compile | the stored search index or a draw changed; compare the first drafts with contracts/compiler.md §Draw order |
| a recompile mismatch with an equal digest | variety names, `slot`, `attempt` or `repairs` differ: fields outside the digest |
| `pin-set` fails | a pin still reads "RECORD", or differs from the model's digest |
| `PROBE load seconds` above 1.0 | `sample` first; then move `isProven` (`verify` and S12, nothing else) from `decode` into a host test, then `load-measure-r2` |
