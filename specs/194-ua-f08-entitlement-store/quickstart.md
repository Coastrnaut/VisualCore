# Quickstart: UA-F08

No real purchase, Ask to Buy or account sign-in runs; no device is used.

## Evidence commands of the brief

```bash
swift test --package-path Packages/VisualCore --filter VisualCoreExperienceTests
```

```bash
python3 scripts/xcodebuild_app.py --scheme VisualCore --runtime 27.2 --kind phone --action test-without-building --only-testing VisualCoreTests/PurchaseStoreTests
```

```bash
python3 scripts/release_check.py --only app-release-build app-release-symbols
```

Expected: the policy tests (all nine states, ownership, revocation, unverified) pass on the host; `PurchaseStoreTests`
(SKTestSession with `Store.storekit`, cleared transactions: buy, cancel, pending then approve, fail, refund, restore;
and the configuration test with exactly one non-consumable) pass on the iOS 27.x simulator; the Release scan finds no
fixture symbol or string.

## The gates and UI

```bash
python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27
```

```bash
python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-<paywall chunk>
```

Expected: a premium entry without entitlement shows the paywall and never opens (tile, restored route, argument);
with `-uitestEntitlement premium` it opens; `revoked` locks it again; all paywall states are accessible.

## When VisualCore changes

```bash
python3 scripts/check_public_api.py --update
```

```bash
python3 scripts/check_documented_api.py
```

```bash
python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean
```

```bash
python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
```
