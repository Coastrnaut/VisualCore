# Quickstart: R03-F02

No device is used; simulator values are context only.

## Evidence commands

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing VisualCoreRenderingTests/Round3RendererAuditTests
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-26.5 --action test --only-testing VisualCoreRenderingTests/Round3RendererAuditTests
```

```bash
python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round3.json
```

```bash
python3 -m unittest discover -s scripts/tests -p test_check_renderer_pins.py
```

Expected: every table entry passes on both runtimes; four `PROBE` lines per runtime; the pin check reports 0
differences; the pin tests pass with the four altered cases failing as expected.

## Regression (VisualCore is touched only by tests)

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test
```

```bash
python3 scripts/check_public_api.py
```

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```
