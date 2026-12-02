# Quickstart: R03-F04

```bash
swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreScenesTests
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-26.5 --action test --only-testing VisualCoreScenesTests
```

Expected: the polytope, chamfer, edge-tube and harmonic-ribbon meshes validate and match their committed digests on all
three platforms; refusals throw.

```bash
python3 scripts/check_public_api.py --update
```

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```
