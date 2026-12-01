# Tasks: UA-F08 — Premium entitlement and the single StoreKit 2 purchase

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/store-api.md](contracts/store-api.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate UA-F08 --name <check> -- <command>`. Commit after each
task with its check record (no trailers). Tests are written before the code they prove. Agents draft only their own
files in isolated copies; the lead owns `AppModel.swift`, `ExperienceSession.swift`, `ExperienceOpenRequest.swift`,
`Package.swift`, `project.yml`, `scripts/release_check.py`, `scripts/test_scripts.py`, the API baseline, every build
and every retest. Run `python3 scripts/prepush_scan.py` before committing agent files.

## Phase 1: Setup

- [X] T-U08-001 Baselines before changes: `--name baseline-host -- swift test --package-path Packages/VisualCore`, — Verified 2026-12-01: UA-F08.baseline-host, UA-F08.baseline-app-unit, UA-F08.baseline-scripts exit=0
  `--name baseline-app-unit -- python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27`,
  `--name baseline-scripts -- python3 scripts/test_scripts.py` (alone); research.md §0 re-verified.

## Phase 2: Foundational (policy and store module)

- [X] T-U08-002 [P] Tests first in `Packages/VisualCore/Tests/VisualCoreExperienceTests/EntitlementTests.swift` — Verified 2026-12-01: EntitlementTests 13 tests pass (swift-testing); UA-F08.host-entitlement exit=0
  (agent A): every state of data-model.md and its `unlocksPremium`; a verified, unrevoked purchased or family-shared
  transaction of `dev.visualcore.VisualCore.premium` gives premium; an unverified one, another product id or a
  revoked one does not; a product that disappears after premium gives revoked; recomputation from the full set wins
  over the last event; each test under 10 s.
- [X] T-U08-003 Write `Packages/VisualCore/Sources/VisualCoreExperience/Entitlement.swift` (agent A): `Ownership`, — Verified 2026-12-01: Entitlement.swift installed; UA-F08.host-entitlement exit=0
  `VerifiedTransaction`, `PurchaseFailure`, `EntitlementState`, `EntitlementPolicy` per contracts/store-api.md, `///`
  on every public symbol; `--name host-entitlement -- swift test --package-path Packages/VisualCore --filter
  VisualCoreExperienceTests` (the brief's first evidence command).
- [X] T-U08-004 [P] Tests first in — Verified 2026-12-01: PurchaseControllerTests 15 tests pass on sim-27.2 and sim-26.5 (UA-F08.store-package-27, UA-F08.store-package-26 exit=0)
  `Packages/VisualCoreRendering/Tests/VisualCoreStoreTests/PurchaseControllerTests.swift` (agent B) with
  `FakeStoreClient`: start reads entitlements then follows updates; buy success, pending then approval, cancel, each
  failure reason, restore, refund and family-share loss land in their states; Buy and Restore refuse while busy; the
  controller never calls the client before `start()`.
- [X] T-U08-005 Write `Packages/VisualCoreRendering/Sources/VisualCoreStore/{StoreClient,LiveStoreClient, — Verified 2026-12-01: VisualCoreStore library and test target added; UA-F08.store-package-27 and UA-F08.store-package-26 exit=0
  FakeStoreClient,PurchaseController}.swift` (agent B; `FakeStoreClient` only under `DEBUG || VISUALCORE_AUTOMATION`)
  and the lead adds the `VisualCoreStore` library, target and test target to
  `Packages/VisualCoreRendering/Package.swift`;
  `--name store-package-27` and `--name store-package-26` running `scripts/xcodebuild_package.py --package
  Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2|sim-26.5 --action test
  --only-testing VisualCoreStoreTests`.

## Phase 3: User Story 1 — A premium experience opens only for an owner (P1) 🎯

- [X] T-U08-006 [US1] Tests first: in `Packages/VisualCoreRendering/Tests/VisualCoreExperienceHostTests/` a session open — Verified 2026-12-01: SessionEntitlementGateTests 4 and EntitlementGateTests 7 pass (all 50 free open with the store unavailable, 0 calls; 0 calls before startStore)
  of a premium request without entitlement returns `.refused(.notEntitled)` and prepares nothing, with it opens; in
  `Apps/VisualCore/Tests/Unit/EntitlementGateTests.swift` the app model shows the paywall for a premium tile without
  entitlement, refuses a restored premium route and the open argument, opens with entitlement; with the store
  unavailable (fake reports unavailable) every one of the 50 registered free experiences opens and the fake records 0
  calls (SC-U08-004); building the app model and showing the launcher records 0 store calls until the root view's first
  appearance starts the controller (FR-U08-014, SC-U08-007).
- [X] T-U08-007 [US1] Implement gate 2 in `ExperienceOpenRequest.swift` (`tier`, `entitled`) and — Verified 2026-12-01: gate 2 (ExperienceOpenRequest tier/entitled, .refused(.notEntitled)) and gate 1 (AppModel.open chosen, paywallShown) implemented; UA-F08.app-unit exit=0
  `ExperienceSession.swift` (refusal before preparation), and gate 1 in `Apps/VisualCore/App/AppModel.swift` (the
  controller, `paywall` state replacing `premiumNotice`, every open path passes tier and entitlement); lead.
- [X] T-U08-008 [US1] Integration acceptance: `--name app-unit -- python3 scripts/release_check.py --only — Verified 2026-12-01: UA-F08.app-unit and UA-F08.host-session-gate exit=0
  app-build-for-testing-ios27 app-unit-ios27` and `--name host-session-gate` (the host-session package tests on
  sim-27.2) (SC-U08-002, SC-U08-004).

## Phase 4: User Story 2 — Buying once unlocks everything premium (P1)

- [X] T-U08-009 [P] [US2] `Apps/VisualCore/Resources/Store.storekit` (one non-consumable — Verified 2026-12-01: Store.storekit (one NonConsumable, 1.99, no synced id) and test_store_config.py (5 failing cases) pass; UA-F08.store-config exit=0
  `dev.visualcore.VisualCore.premium`, 1.99, no subscription group, no `_applicationInternalID`) and
  `scripts/tests/test_store_config.py` (agent D; one product, no subscription, no consumable, no synced id, each
  failing case shown) (SC-U08-001).
- [X] T-U08-010 [US2] Tests first in `Apps/VisualCore/Tests/Unit/PurchaseStoreTests.swift`: `SKTestSession` with the — Verified 2026-12-01: PurchaseStoreTests 11 pass in SKTestSession; project.yml carries Store.storekit in the unit-test bundle and the run action only
  configuration, cleared transactions, Ask to Buy enabled where needed: buy succeeds and unlocks; cancel; pending then
  approval (`buyProduct` by the session) unlocks without a tap; a failure; an unverified transaction never unlocks;
  `project.yml` wires the configuration into the scheme's test action (lead); `xcodegen generate`.
- [X] T-U08-011 [US2] Integration acceptance: `--name store-tests -- python3 scripts/xcodebuild_app.py --scheme — Verified 2026-12-01: UA-F08.store-tests and UA-F08.store-config exit=0
  VisualCore --runtime 27.2 --kind phone --action test-without-building --only-testing
  VisualCoreTests/PurchaseStoreTests` (the brief's second evidence command) and `--name store-config -- python3 -m
  unittest discover -s scripts/tests -p test_store_config.py`.

## Phase 5: User Story 3 — Ownership is restored, shared, revoked and honoured offline (P1)

- [X] T-U08-012 [US3] Tests first (in `PurchaseStoreTests` and `PurchaseControllerTests`): restore on the button finds — Verified 2026-12-01: restore, refund, offline with and without a purchase, defaults after purchase (PurchaseStoreTests); family-share loss (PurchaseControllerTests); UA-F08.store-tests-r2 exit=0
  the purchase; family-shared ownership unlocks and its loss revokes; a refund (`refundTransaction` in the session)
  revokes and closes an open premium experience to the catalog; with entitlements cached and the store unreachable the
  state is premium; without a purchase and unreachable the paywall shows the honest offline message; after a session
  purchase the app's defaults domain and container hold no entitlement key beyond `SKTransactionUpdatesLastChecked`
  (SC-U08-005).
- [X] T-U08-013 [US3] Implement the revocation handling in `AppModel.swift` (close an open premium experience) and the — Verified 2026-12-01: AppModel closes an open premium experience on revoked/free (EntitlementGateTests); UA-F08.store-tests-r2 exit=0
  offline messages; `--name store-tests-r2` (the same command as T-U08-011) (SC-U08-003).

## Phase 6: User Story 4 — Nothing can unlock premium except the store (P2)

- [X] T-U08-014 [P] [US4] `scripts/tests/test_store_config.py` gains the source scan (agent D): no `UserDefaults`, — Verified 2026-12-01: UnlockFlagScanTests (no unlock write in VisualCoreStore or Apps/VisualCore/App, 0 findings) and PurchaseStoreTests defaults check; UA-F08.store-config exit=0; inventory rule waits for an observed key (research N3)
  file or keychain write of an entitlement key in `Packages/VisualCoreRendering/Sources/VisualCoreStore` and
  `Apps/VisualCore/App`; the app container inventory allowance names `SKTransactionUpdatesLastChecked`.
- [X] T-U08-015 [US4] `scripts/release_check.py` `RELEASE_FORBIDDEN` gains `uitestEntitlement`, `uitestPurchaseOutcome`, — Verified 2026-12-01: UA-F08.release-r2 exit=0 (0 of 39 forbidden texts; the first run found the fake source file name in the debug map, research N4)
  `FakeStoreClient`, `VISUALCORE_AUTORUN_ENTITLEMENT`; `--name release -- python3 scripts/release_check.py --only
  app-release-build app-release-symbols` (the brief's third evidence command) (SC-U08-005, SC-U08-006).

## Phase 7: User Story 5 — The paywall tells the truth (P2)

- [X] T-U08-016 [P] [US5] `Apps/VisualCore/App/PaywallView.swift`, the Settings Restore row, `AppStrings.swift` copy — Verified 2026-12-01: PaywallView, RestorePurchasesRow, 22 AppStrings keys and catalog entries (premium notice removed); UA-F08.app-ui-paywall exit=0
  (agent C): one-time purchase, current and future premium experiences, the store's price, Buy, Restore, Close; every
  state's presentation with labels and identifiers; no timer, no pre-selected option, no external link.
- [X] T-U08-017 [US5] Fixtures: `DebugLaunch.swift` parses `-uitestEntitlement free|premium|revoked` and — Verified 2026-12-01: EntitlementFixture (-uitestEntitlement, -uitestPurchaseOutcome, VISUALCORE_AUTORUN_ENTITLEMENT), premium fixture factory, purchase scenarios in ScenarioLaunch; EntitlementFixtureTests 5 and ScenarioLaunchTests pass (166/166)
  `-uitestPurchaseOutcome success|pending|cancel|fail|restore|hold` and selects the fake; `ScenarioRequest.swift` and
  `ScenarioLaunch.swift` read `VISUALCORE_AUTORUN_ENTITLEMENT`; the debug premium fixture's manifest gains
  `locked-without-entitlement` and `opens-with-entitlement` (lead, DEBUG/automation only).
- [X] T-U08-018 [US5] Tests first in `Apps/VisualCore/Tests/UI/PaywallUITests.swift` (agent C): the paywall on a premium — Verified 2026-12-01: PaywallUITests 15 pass (all 9 states, largest text) in chunk i4; UA-F08.app-ui-paywall and UA-F08.app-ui-launcher exit=0
  tile, its copy, each of the 9 states reached with the two fixtures (SC-U08-003), Restore in Settings, premium opens
  with `premium`, `revoked` locks again, at the default and the largest text size; a new serial UI chunk in
  `release_check.py` (lead; grep the key first); `xcodegen generate`; `--name app-ui-paywall`.

## Phase 8: Regression, documentation and close

- [X] T-U08-019 `python3 scripts/check_public_api.py --update` and `python3 scripts/check_documented_api.py` — Verified 2026-12-01: baseline +49 declarations (4165, 0 undocumented); UA-F08.public-api exit=0; UA-F08.documented-api-app-r2, -showcase, -interactivedemo, -secondconsumer exit=0
  (`--name public-api`, `--name documented-api`).
- [X] T-U08-020 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-01: UA-F08.script-tests-r2 exit=0 (the first run named the new VisualCoreStore product in the app target list; added)
- [X] T-U08-021 Docs: Auto-Creator.md section 14 "As built by UA-F08", `docs/automatedtesting.md`, README; `--name — Verified 2026-12-01: Auto-Creator.md 14.6 and 22.5, docs/automatedtesting.md, docs/verification/README.md, README; UA-F08.docs and UA-F08.docs-dossiers exit=0
  docs -- python3 scripts/validate_autocreator.py` and `python3 scripts/validate_docs.py`.
- [X] T-U08-022 No Stage One breakage: `--name rendering-27`, `rendering-26`, `experiences`, `host-full`. — Verified 2026-12-01: UA-F08.rendering-27, UA-F08.rendering-26, UA-F08.experiences, UA-F08.host-full exit=0
- [X] T-U08-023 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-12-01: UA-F08.reference-1 exit=0
- [X] T-U08-024 Reference regression chunk 2 (`--name reference-2`). — Verified 2026-12-01: UA-F08.reference-2 exit=0
- [ ] T-U08-025 {device} After ImplementationLock-100: the purchase sheet, Ask to Buy and restore on D1 with a sandbox
  account (SC-U08-003's device part).
- [ ] T-U08-026 {owner} Create the non-consumable `dev.visualcore.VisualCore.premium` in App Store Connect, accept the
  Paid Apps agreement, set the USD 1.99 price, decide Family Sharing and provide a sandbox tester; recorded as
  BLOCKED_OWNER_ACTION with these steps in `docs/release/owner-actions.md`.
- [ ] T-U08-027 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record;
  after the record push, check its CI run with `gh run list`.

## Dependencies and parallel work

001 → {002 → 003, 004 → 005} → 006 → 007 → 008 (US1) → {009, 010 → 011 (US2)} → 012 → 013 (US3) → {014, 015 (US4)}
→ {016, 017, 018 (US5)} → 019 … 024, 027. 025 and 026 stay open. Agents: A (002, 003), B (004, 005 sources), C (016,
018), D (009, 014). MVP: US1 + US2.

Coverage: FR-U08-001 → 009, 011; 002 → 002, 003, 010; 003 → 002, 003; 004 → 004, 005; 005 → 014; 006 → 006, 007;
007 → 006, 007; 008 → 006, 008; 009 → 004, 010, 012, 018; 010 → 016; 011 → 012, 013; 012 → 012; 013 → 012, 013;
014 → 006, 007; 015 → 010, 017, 018; 016 → 015, 017; 017 → 016, 018; 018 → 007; 019 → 025, 026; 020 → 015;
021 → 019.

## Phase 9: Convergence

- [X] T-U08-028 Run the UA-F11 compliance scans on the Release build that now links StoreKit and VisualCoreStore: — Verified 2026-12-01: UA-F08.release-compliance exit=0 (no tracking, advertising or networking framework; privacy manifest valid with StoreKit linked)
  `--name release-compliance -- python3 scripts/release_check.py --only app-release-build app-no-tracking
  app-privacy-manifest` per SC-U08-006, FR-U08-020 (partial)
- [X] T-U08-029 Extend `PurchaseStoreTests` so that after a purchase the app container's files (the debug inventory — Verified 2026-12-01: testAPurchaseStoresNoUnlockFileInTheContainer passes (12 tests); UA-F08.store-tests-r3 exit=0
  reader) hold no entitlement, premium, unlock or purchase record per SC-U08-005 (partial)
- [X] T-U08-030 Record in research.md that `VISUALCORE_AUTORUN_ENTITLEMENT` is read by `EntitlementFixture` (with the — Verified 2026-12-01: research.md N6; validate_docs PASS
  other fixtures) rather than `ScenarioRequest`, and that the purchase scenarios set the entitlement by their name per
  plan: ScenarioRequest touch-point (partial)

## Phase 10: Convergence

- [X] T-U08-031 Rerun the whole app unit suite at the final source (after the purchase scenarios, the fixture tests, — Verified 2026-12-01: UA-F08.app-unit-r2 exit=0 at the final app source (run as converge appended the task; source unchanged since, so not repeated)
  the separate price read and the scripted-store rename): `--name app-unit-r2 -- python3 scripts/release_check.py
  --only app-build-for-testing-ios27 app-unit-ios27` per T-U08-008, SC-U08-008 (partial)
