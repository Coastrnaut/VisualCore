# Quickstart: R04-F03

No device is used: the kernels are pure CPU math, proven on the host and the two simulator runtimes. Every command
runs through `python3 scripts/migration_ledger.py run-check --gate R04-F03 --name <name> -- <command>`. The names are
in [plan.md](plan.md) § Tests by layer and commands.

## Model (predictions)

```bash
python3 specs/r04-f03-mathematical-kernels-and-bounded-nu/model/r04f03_model.py
```

Expected: the R03-F03 layout cross-check prints `equals committed: True`. Then the four hashes and the prediction
digest `0f2b5cce50bda032e7582e29ec239a3dc89c85260a65c95f79e6b5419e8dc607`.

## Host evidence

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
```

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests
```

```bash
timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100
```

Expected:

- Golden hashes:
  - K1 `1318680e…3159bf90`;
  - K2 `d5bc8cb9…1e84f38a4`;
  - K3 `0fc25e23…5c64df11f`;
  - K4 `bc34a340…4e43562a`.
- R03-F03's 64-cut hash is unchanged.
- At least 13 refusal cases throw their typed errors.
- The type-check scan prints no warning for the new tests.

## Simulator evidence (iOS 27.2 and 26.5, run in parallel)

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --result-name r04f03-math-27 --only-testing VisualCoreMathTests --only-testing VisualCoreScenesTests
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-26.5 --action test --result-name r04f03-math-26 --only-testing VisualCoreMathTests --only-testing VisualCoreScenesTests
```

If the test runner times out while preparing, check whether simulator processes can read ~/Documents (`sample` the
simulator's `xctest`); if not, run the same commands from a `git archive` of HEAD outside ~/Documents, as on
2026-12-26.

Expected: the same committed hashes pass on both runtimes. They are the same constants as on the host, so passing on
all three platforms proves SC-R04F03-001 … 004.

## When VisualCore changes

```bash
python3 scripts/check_public_api.py --update
```

```bash
python3 scripts/check_public_api.py
```

```bash
python3 scripts/check_documented_api.py --sources Apps/VisualCore
```

```bash
python3 scripts/check_doc_names.py docs/architecture/math-audit-round4.md
```

```bash
timeout 540 swift test --package-path Packages/VisualCore
```

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```

## Script tests and documents (run alone, never beside a run-check that writes the ledger)

```bash
python3 scripts/test_scripts.py -k '__main__.[A-L]*'
```

```bash
python3 scripts/test_scripts.py -k __main__.[M-Z]*
```

```bash
python3 scripts/test_scripts.py -k tool_tests_*
```

```bash
python3 scripts/validate_autocreator.py
```

```bash
python3 scripts/build_catalog.py --check
```
