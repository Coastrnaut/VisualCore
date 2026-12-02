# Quickstart: R03-F05

```bash
swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing VisualCoreRenderingTests/SurfaceShaderParityTests
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-26.5 --action test --only-testing VisualCoreRenderingTests/SurfaceShaderParityTests
```

Expected: the twin's range and value tests pass on the host; GPU and CPU agree within 2 per byte on both runtimes; all
8 variant combinations compile and link on both runtimes.

```bash
python3 scripts/check_public_api.py --update
```

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```
