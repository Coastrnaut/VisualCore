# Implementation Plan: UA-F08 — Premium entitlement and the single StoreKit 2 purchase

**Branch**: `194-ua-f08-entitlement-store` (spec directory only; work on `main`) | **Date**: 2026-12-01 | **Spec**:
[spec.md](spec.md)

**Input**: Feature specification from `specs/194-ua-f08-entitlement-store/spec.md` (five clarifications, binding).

## Summary

Add the one premium purchase. A pure entitlement policy in `VisualCoreExperience` turns verified transactions into one
of nine states; a new `VisualCoreStore` module wraps StoreKit 2 behind a `StoreClient` protocol (live and fake) with a
main-actor `PurchaseController`; the app model gates premium experiences at open (paywall) and the session gates them
at activation; a paywall sheet and a Settings Restore row present every state; a local `Store.storekit` holds exactly
one non-consumable; fixtures for tests and scenario runs exist only in debug and automation builds. Audit:
[research.md](research.md) §0. Data: [data-model.md](data-model.md). Contract:
[contracts/store-api.md](contracts/store-api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), Python 3 for the release-check and scan additions.
**Primary Dependencies**: StoreKit 2 (`Product`, `Transaction.currentEntitlements`, `Transaction.updates`,
`AppStore.sync`), StoreKitTest (`SKTestSession`) in app tests only; the existing VisualCore packages.
**Storage**: none for entitlement (recomputed); `Apps/VisualCore/Resources/Store.storekit` (tests and local runs only).
**Testing**: host `swift test` for the policy; package tests of `VisualCoreStore` with the fake on the iOS 27.x and
26.5 simulators; app unit tests `PurchaseStoreTests` (SKTestSession) and gate tests; app UI tests for the paywall
states and gates with `-uitestEntitlement`.
**Target Platform**: iOS 26+ app; host macOS for the pure policy.
**Performance Goals**: no store call before the first interactive frame (SC-U08-007).
**Constraints**: no stored unlock flag; no networking API; no real purchase in tests; tests short.
**Scale/Scope**: one product; 50 premium catalog entries gated (none registered yet).

## Constitution Check

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No renderer change. | PASS |
| II App-neutral public API | New public API is app-neutral (entitlement policy, store client); documented; API baseline updated. | PASS |
| II-a Preserve the reference | `External/projectm-ios` untouched; reference regression in two chunks. | PASS |
| III GPU lifecycle and threads | Controller is `@MainActor`; the updates task is owned and cancelled by it; the session gate runs before preparation. | PASS |
| IV Host-testable, test-first | The policy is pure and tested first on the host. | PASS |
| V Implementation before devices | Device purchase checks are a `{device}` task after ImplementationLock-100. | PASS |
| VI Evidence over assertion | Purchase flows proven in SKTestSession; Release scan proves no fixture. | PASS |
| VII Native, accessible UI | Paywall states have labels and identifiers; system audits wait for devices. | PASS |
| VIII Public APIs, privacy, truthful capabilities | StoreKit public API only; no stored flag; no networking. | PASS |
| IX Bounded untrusted input | Unverified transactions are ignored; failures map to bounded reasons. | PASS |
| X Licensing and provenance | No new content. | PASS |
| XI One app, stable identity | One bundle id; the product id is fixed. | PASS |
| XII One purchase, no advertising | Exactly one non-consumable; tests fail on any other product; no ads. | PASS |
| XIII Code-driven visuals | Paywall uses system controls and the existing accent; no assets. | PASS |

Post-design re-check: unchanged, all PASS.

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreExperience/Entitlement.swift        new     EntitlementState, policy, values
Packages/VisualCore/Tests/VisualCoreExperienceTests/EntitlementTests.swift new     the nine states, ownership, revocation
Packages/VisualCoreRendering/Package.swift                                 modify  library and target VisualCoreStore (+tests)
Packages/VisualCoreRendering/Sources/VisualCoreStore/StoreClient.swift     new     protocol, PurchaseOutcome
Packages/VisualCoreRendering/Sources/VisualCoreStore/LiveStoreClient.swift new     StoreKit 2
Packages/VisualCoreRendering/Sources/VisualCoreStore/ScriptedStore.swift   new     FakeStoreClient, DEBUG || VISUALCORE_AUTOMATION
Packages/VisualCoreRendering/Sources/VisualCoreStore/PurchaseController.swift new  @MainActor @Observable
Packages/VisualCoreRendering/Tests/VisualCoreStoreTests/*.swift            new     controller with the fake
Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/ExperienceOpenRequest.swift modify  tier, entitled
Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/ExperienceSession.swift     modify  refuse not entitled
Packages/VisualCore/Sources/VisualCoreExperience/ScenarioRequest.swift     modify  entitlement key (automation)
Apps/VisualCore/Resources/Store.storekit                                   new     one non-consumable
Apps/VisualCore/App/AppModel.swift                                         modify  controller, gate 1, paywall state
Apps/VisualCore/App/PaywallView.swift                                      new     sheet with every state
Apps/VisualCore/App/SettingsView.swift, RootView.swift, AppStrings.swift   modify  Restore row, sheet, copy
Apps/VisualCore/App/DebugSupport/DebugLaunch.swift                         modify  -uitestEntitlement, fake selection
Apps/VisualCore/App/Automation/ScenarioLaunch.swift                        modify  entitlement for scenario runs
Apps/VisualCore/Tests/Unit/PurchaseStoreTests.swift                        new     SKTestSession flows, config test
Apps/VisualCore/Tests/Unit/EntitlementGateTests.swift                      new     both gates, free never queries
Apps/VisualCore/Tests/UI/PaywallUITests.swift                              new     states, gates, Restore
project.yml                                                                modify  VisualCoreStore product, StoreKit config
scripts/release_check.py                                                   modify  forbidden fixture texts, UI chunk
scripts/tests/test_store_config.py                                         new     one product, no synced id, no flag scan
docs/api-baseline (via check_public_api.py --update)                       modify
Auto-Creator.md §14, docs/automatedtesting.md, README.md                   modify
```

**Dependency direction**: app → `VisualCoreStore` → `VisualCoreExperience` (policy); `VisualCoreExperienceHost` →
`VisualCoreExperience`; the policy depends on nothing platform-specific.

**Lifecycle and threads**: `PurchaseController` is main-actor; `start()` is called from the root view after the first
frame and starts one task (entitlements, then updates) held by the controller and cancelled in `deinit`; purchase and
restore are main-actor async calls; the session gate is checked synchronously at the top of `open`.

**Schemas**: none persisted; the `.storekit` file follows Xcode's configuration format (version as Xcode writes it).

## Tests by layer

- **Host:** `EntitlementTests` (policy).
- **Package (iOS 27.x and 26.5 simulators):** `VisualCoreStoreTests` with the fake client; the session gate test in
  `VisualCoreExperienceHostTests`.
- **App unit:** `PurchaseStoreTests` (SKTestSession, cleared transactions, configuration test) and
  `EntitlementGateTests`.
- **App UI:** `PaywallUITests` with `-uitestEntitlement free|premium|revoked`.
- **Scripts:** `scripts/tests/test_store_config.py`, release forbidden texts.

## Commands

quickstart.md. Gate evidence: `host-entitlement`, `store-package-27`, `store-package-26`, `app-unit`, `app-ui-paywall`,
`release`, `store-config`, `public-api`, `documented-api`, Stage One runs, `reference-1`, `reference-2`, `script-tests`.

## Rollback

Revert the commits: the gate falls back to the premium notice; no data is stored, so nothing migrates back.

## Parallel work

Agents in isolated copies: A the policy and its host tests; B `VisualCoreStore` and its package tests; C the paywall,
Settings row and UI tests; D the scripts tests and `.storekit` file. The lead owns `AppModel`, the session gate,
`project.yml`, `release_check.py`, `Package.swift`, every build and the API baseline.

## Complexity Tracking

None.
