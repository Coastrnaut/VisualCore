# Quickstart: R03-F03

## Evidence commands

```bash
swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreMathTests
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-26.5 --action test --only-testing VisualCoreMathTests
```

Expected: the golden path hash and the 64-cut polytope hash pass on the host and both simulators; bounds hold; every
refusal case throws its error.

## When VisualCore changes

```bash
python3 scripts/check_public_api.py --update
```

```bash
python3 scripts/check_documented_api.py --sources Apps/VisualCore
```

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```
