# Quickstart: R04-F04

No device is used. Every command runs through `python3 scripts/migration_ledger.py run-check --gate R04-F04 --name
<name> -- <command>`. This page shows the main commands; the table in [plan.md](plan.md) § Evidence is the full list of
the 50 run-checks with their names. `<export>` and `<clone>` are the relative paths of plan § Simulator route.

## Models (predictions)

```bash
python3 specs/r04-f04-procedural-surface-ribbon-and-shape/model/r04f04_model.py
```

```bash
python3 specs/r04-f04-procedural-surface-ribbon-and-shape/model/r04f04_ribbon_check.py
```

Expected: prediction digest `06aa1fcd928365298f73ddac9242d5f4663eb79007c6e43053b96841c35a7702`; ribbon check digest
`3b73b78df1122ca629cc168180d5c5c984a2292a181f1bd8634e7747f98f1671` and the L3 digest `7c6b2cca…78c503d6`.

## Host

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests
```

```bash
timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc \
    -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100
```

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter digestsArePinned
```

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 \
    --filter 'RippleClockworkInteractionTests|HarmonicHelixInteractionTests'
```

Expected: every digest of the contracts; the pins `b4801697…`, `c29ca9b9…` and `210582b6…` and the Round 3 scene pins
unchanged; no type-check warning.

## Simulator (iOS 27.2 and 26.5, from the export)

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package \
    --destination sim-27.2 --action test --result-name r04f04-scenes-27-x --only-testing VisualCoreScenesTests
```

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package \
    --destination sim-26.5 --action test --result-name r04f04-scenes-26-x --only-testing VisualCoreScenesTests
```

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
    --scheme VisualCoreRendering-Package \
    --destination sim-27.2 --action test --result-name r04f04-stills-27-x \
    --only-testing VisualCoreRenderingTests/Round4GeometryStillsTests
```

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
    --scheme VisualCoreRendering-Package \
    --destination sim-27.2 --action test --result-name r04f04-curve-frames-27-x \
    --only-testing VisualCoreRenderingTests/CurveBatchRuntimeTests VisualCoreRenderingTests/FamilyBatchFrameTests
```

Before the stills command, delete `docs/architecture/geometry-audit-round4/ios27` in the export and export its absolute
path as `TEST_RUNNER_VC_WRITE_STILLS` in the shell, never in the argv. Expected: five PNGs, five `PROBE still` lines,
0 leaked GPU objects.

```bash
python3 scripts/compare_stills.py --a docs/architecture/geometry-audit-round4/ios27 \
    --b <export>/docs/architecture/geometry-audit-round4/ios27 --limit 0
```

Run it after the five PNGs are copied. Expected: "worst 0/255" over 5 stills.

## API and documents

```bash
python3 scripts/check_public_api.py --update
```

```bash
python3 scripts/check_public_api.py
```

```bash
python3 scripts/check_doc_names.py docs/architecture/geometry-audit-round4.md
```

```bash
python3 scripts/check_documented_api.py --sources Packages/VisualCore/Tests/VisualCoreScenesTests
```

```bash
python3 specs/r04-f04-procedural-surface-ribbon-and-shape/model/audit_round4_geometry.py . \
    --audit docs/architecture/geometry-audit-round4.md
```

Expected: 11 lines added by this gate (2, 7, 1 and 1, one update per lift commit), none removed, 0 undocumented; 58
needs and 54 of 54 declarations.

## Measured values (2026-12-26)

| Check | Result |
|---|---|
| `host-scenes` | 911 tests in 93 suites, 43.1 s |
| `suite-frame`, `suite-edges`, `suite-ticks`, `suite-loft` | 12, 16, 10 and 8 tests; 0.009, 0.023, 0.003 and 0.003 s |
| `scenes-27-x`, `scenes-26-x` | 911 tests in 93 suites each; 27.7 s and 27.8 s |
| `stills-27-x`, `stills-copy-equal` | 5 tests; worst 0/255 over 5 stills |
| `curve-frames-27-x` | 6 XCTest tests, 0 failures |
| `api`, `audit-probe` | 6,571 declarations, 0 undocumented; 58 needs, 54 declarations |
| `script-tests-a`, `-b`, `-c`, `catalog` | not measured yet (T-034, T-038) |

## Reference regression (right after the forwards)

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 \
    reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```

The clone must hold `Harnesses/`; without it the two harness steps fail (first `reference-2-x`). Measured: 3 of 3 steps
(`reference-1`) and 4 of 4 (`reference-2-x-r2`).

## Script tests and close (alone, in this order)

```bash
python3 scripts/test_scripts.py -k '__main__.[A-L]*'
```

```bash
python3 scripts/test_scripts.py -k '__main__.[M-Z]*'
```

```bash
python3 scripts/test_scripts.py -k 'tool_tests_*'
```

```bash
python3 scripts/validate_autocreator.py
```

```bash
python3 scripts/build_catalog.py --check
```
