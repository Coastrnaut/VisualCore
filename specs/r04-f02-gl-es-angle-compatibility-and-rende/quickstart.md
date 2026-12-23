# Quickstart: R04-F02

No device is used; simulator values are context only. The simulator runs wait on the owner's Developer Tools step.

## Host evidence

```bash
python3 scripts/renderer_requirements_round4.py --check
```

```bash
python3 -m unittest discover -s scripts/tests -p 'test_renderer_requirements_round4.py'
```

```bash
python3 -m unittest discover -s scripts/tests -p test_check_renderer_pins.py
```

```bash
python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round4.json
```

Expected: the table checks with 48 entries, the generator and pin tests pass, and the Round 4 pins report 0
differences.

## Simulator evidence (held until Developer Tools is enabled)

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing VisualCoreRenderingTests/Round4RendererAuditTests --only-testing VisualCoreRenderingTests/Round3RendererAuditTests
```

The same command runs with `--destination sim-26.5`.

Expected: 48 of 48 entries pass on both runtimes, with 32 `PROBE` lines per runtime. Then the audit check:

```bash
python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round4.json --audit docs/architecture/renderer-audit-round4.md --probes-per-runtime 32
```

## Regression

```bash
python3 scripts/check_public_api.py
```

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```
