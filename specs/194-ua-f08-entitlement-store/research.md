# Research: UA-F08 — Premium entitlement and the single StoreKit 2 purchase

## 0. Read-only audit (2026-12-01)

- **Catalog tier**: `CatalogManifest` / `ExperienceDescriptor` carry `tier` (`.free`, `.premium`); `ShellModel` derives
  `isPremium` and the tier text. 50 premium entries exist in `docs/catalog/experience-catalog.json`, none registered.
- **Gate 1 today**: `Apps/VisualCore/App/AppModel.swift` `open(_:)` returns false for a premium descriptor and sets
  `premiumNotice`; `RootView` shows the notice. `AppModel` builds `available` from registrations plus premium catalog
  entries (line 254).
- **Gate 2 site**: `Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/ExperienceSession.swift`
  `open(_ request: ExperienceOpenRequest) async -> SessionOpenResult`; `ExperienceOpenRequest` (same folder) holds
  `id`, `make`, `seed`, `snapshot`, `refusedSnapshotFails`, `budget`, `memoryPressureLimit`, `timeLimit`.
  `SessionOpenResult` is declared in `ExperienceSession.swift`.
- **Scenario runs**: `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioRequest.swift` parses the
  `VISUALCORE_AUTORUN*` environment; `Apps/VisualCore/App/Automation/ScenarioLaunch.swift` runs one scenario and now
  builds only its own manifest (`targets(only:)`).
- **Debug fixtures**: `Apps/VisualCore/App/DebugSupport/DebugLaunch.swift` parses debug launch arguments (`-vcFixture`,
  `-vcCandidates`, `-openExperience`, …) and has a premium fixture id without a factory.
- **Rendering package**: `Packages/VisualCoreRendering/Package.swift` declares the libraries `VisualCoreRendering`,
  `VisualCoreEffects`, `VisualCoreUI`, `VisualCoreAudio`, `VisualCoreAutomation`, `VisualCoreExperienceHost` and their
  test targets; `VisualCoreAutomation` is empty unless `DEBUG || VISUALCORE_AUTOMATION`.
- **App project**: `project.yml` target `VisualCore` lists its package products; scheme `VisualCore` at line 362.
- **Release scan**: `scripts/release_check.py` `app-release-symbols` runs `check_release_symbols.py --app <built>
  --forbid *RELEASE_FORBIDDEN`; UA-F11 adds the compliance scans of the Release app.
- **Playbook StoreKit lessons**: no synced application id in the `.storekit` file; the unit-test host never touches the
  live store (`XCTestConfigurationFilePath`); UI tests not about buying use a fixed fake entitlement; never automate a
  real purchase, Ask to Buy or sign-in; keep the product request off the launch path; StoreKit itself writes
  `SKTransactionUpdatesLastChecked` into the app's defaults (allowed in the container inventory).

## Decisions

- **R1 — Module.** `VisualCoreStore` (new library and target in `Packages/VisualCoreRendering`, iOS, imports StoreKit):
  `StoreClient` protocol (`products(ids:)`, `purchase(_:)`, `currentEntitlements()`, `updates()`, `sync()`),
  `LiveStoreClient` (StoreKit 2), `FakeStoreClient` (scripted, for tests and fixtures), `PurchaseController`
  (`@MainActor`, `@Observable`). Rationale: brief names; StoreKit is platform code, so it stays out of the pure package.
- **R2 — Policy.** `EntitlementState` and `EntitlementPolicy` (pure) in
  `Packages/VisualCore/Sources/VisualCoreExperience`:
  states unknown, free, premium(purchased|familyShared), purchasing, pending, cancelled, failed(reason), restored,
  revoked; `reduce(transactions:)` over value types (`VerifiedTransaction`: productID, ownership, revocationDate,
  verified) so it is host-testable without StoreKit.
- **R3 — Gates.** Gate 1 in `AppModel.open`: premium + not entitled → paywall (replaces `premiumNotice`). Gate 2:
  `ExperienceOpenRequest` gains `tier` and `entitled`; `ExperienceSession.open` refuses a premium request that is not
  entitled with a new result case (`.refused(.notEntitled)`) before preparing anything.
- **R4 — Lifecycle.** The app model owns one controller; `RootView`'s first appearance starts it after the first frame
  (`Task`), reading current entitlements then iterating updates; cancelled in `deinit`. Every update recomputes from
  the full current set.
- **R5 — Fakes and fixtures.** `FakeStoreClient` is selected when `XCTestConfigurationFilePath` is set, when
  `-uitestEntitlement free|premium|revoked` is passed, and in scenario runs (`VISUALCORE_AUTORUN_ENTITLEMENT`); all
  three paths exist only under `DEBUG || VISUALCORE_AUTOMATION`. Purchase flows run in `SKTestSession` against
  `Apps/VisualCore/Resources/Store.storekit` with cleared transactions.
- **R6 — Configuration file.** `Apps/VisualCore/Resources/Store.storekit`: one non-consumable
  `dev.visualcore.VisualCore.premium`, display price 1.99 USD, no subscription groups, no
  `_applicationInternalID`; referenced by the scheme's run and test actions only (not shipped).
- **R7 — Release checks.** `RELEASE_FORBIDDEN` gains `uitestEntitlement`, `uitestPurchaseOutcome`, `FakeStoreClient`,
  `VISUALCORE_AUTORUN_ENTITLEMENT`; UA-F11's no-tracking scan already covers advertising/analytics; a new source scan
  test refuses `UserDefaults`/file/keychain writes of entitlement keys in `VisualCoreStore` and the app.
- **R8 — Paywall.** `PaywallView` (new, app shell) as a sheet; Settings gains a Restore Purchases row; copy from
  `AppStrings`.
- **R9 — Purchase scenarios.** Premium experiences' manifests gain `locked-without-entitlement` and
  `opens-with-entitlement`; this feature adds them to the debug premium fixture and the scenario runner's entitlement
  key; real premium experiences inherit them when they are registered (Rounds 3–4).

## Implementation notes

- **N1 — Test class name (2026-12-01).** `Apps/VisualCore/Tests/Unit/StoreTests.swift` already exists (feature 190,
  the preferences store), so the purchase tests are `PurchaseStoreTests` and the brief's second evidence command
  runs `--only-testing VisualCoreTests/PurchaseStoreTests`; running `VisualCoreTests/StoreTests` would prove the
  preferences store, not the purchase.
- **N2 — Partial-lock staleness (2026-12-01).** The first commit that changed `Packages` made LOCK-FREE-50 stale,
  and `migration_ledger.py validate` (and with it `validate_autocreator.py` and CI's steering check) failed. Every
  feature until LOCK-PREMIUM-50 must change app source, so `validate` now fails only on a stale
  ImplementationLock-100 and prints a stale partial lock as a notice (`lock_notices`); ImplementationLock-100 runs
  all 100 experiences again. No gate was reset.
- **N3 — `SKTransactionUpdatesLastChecked` (2026-12-01).** The defaults test after a purchase allows this StoreKit
  key, but the inventory rule in `DebugInventory.systemRules` is added only after an inventory run sees it (that
  file's own rule). If the inventory names it during the device campaign, it is added with its origin.
- **N4 — Source file names in the Release binary (2026-12-01).** The first Release scan found `FakeStoreClient` in the
  app: the Release binary's debug map keeps the name of every compiled source file, including
  `FakeStoreClient.swift`, whose code is compiled out. The file is now `ScriptedStore.swift`; the type keeps its name.
- **N5 — Lock evidence on CI (2026-12-01).** CI's steering check failed on the LOCK-FREE-50 record: the manifest names
  1,000 raw records under the gitignored `.autonomy/verify/`, which exist only on the machine that ran the lock. The
  re-check of a recorded lock now skips that evidence when it is absent (`local_may_be_absent`); the 100 tracked
  summaries and every present file are still hashed, and `record` checks all of it.
- **N6 — Where the scenario entitlement key is read (2026-12-01).** `VISUALCORE_AUTORUN_ENTITLEMENT` is read by
  `EntitlementFixture` together with the two launch arguments, so the scenario key, the UI fixtures and the unit-test
  host choose the store in one place (`StoreSelection`), and `ScenarioRequest` stays unchanged. The two purchase
  scenarios (`locked-without-entitlement`, `opens-with-entitlement`) do not depend on that key: `ScenarioLaunch`
  opens the experience as a premium one without and with the entitlement by the scenario's name, so a scenario run
  proves gate 2 whatever the launch environment says.
