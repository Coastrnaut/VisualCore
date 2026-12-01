# Feature Specification: UA-F08 — Premium entitlement and the single StoreKit 2 purchase

**Feature Branch**: `194-ua-f08-entitlement-store` (spec directory only; work stays on `main`)

**Created**: 2026-12-01

**Status**: Draft

**Ledger gate**: UA-F08 (migration ledger) · ID namespace FR-U08-###, SC-U08-###, T-U08-###

**Input**: User description: the UA-F08 `/speckit-specify` prompt of Auto-Creator.md section 20
(`docs/catalog/unified-app-features.json`), verbatim in the invocation, with the canonical overrides below.

Canonical overrides:
- **Feature directory and ids:** `specs/194-ua-f08-entitlement-store`; FR-U08-###, SC-U08-###, T-U08-###.
- **Names from the brief:** the module `VisualCoreStore` (new, in `Packages/VisualCoreRendering`), `PurchaseController`,
  `StoreClient` (live and fake), `EntitlementState` (in `VisualCoreExperience`), the local `.storekit` configuration,
  the product id `dev.visualcore.VisualCore.premium`, the launch argument `-uitestEntitlement free|premium|revoked`,
  `scripts/check_release_symbols.py`, Auto-Creator.md section 14 and ADR-0009 D-03 and D-04. Other modules are not
  named.
- **Who the users are:** the player, who buys once (USD 1.99) and owns every premium experience, present and future,
  on every device of their account, offline too, and who is never nagged or misled; the player who has not bought,
  who keeps the whole free library working even when the store is unreachable; and the owner, who must be able to
  submit knowing that exactly one honest product exists and that no flag in the app can unlock it.
- **Premium experiences do not exist yet:** Rounds 3 and 4 are not implemented. The catalog lists 50 premium entries,
  and the debug fixture already has a premium entry. Gating is proven with those entries and with fixture premium
  registrations in tests; every premium experience added later inherits the gate without its own code.
- **Owner rulings that bind this feature:** tests are short; system accessibility audits wait for the device
  campaign; parallel agents draft independent files; no real purchase, Ask to Buy or account sign-in is ever automated.
- **Out of scope:** any second product, server-side receipt validation, accounts. **Device-only items:** the purchase
  sheet, Ask to Buy and restore on a real device with a sandbox account. **Owner-only items:** creating the
  non-consumable in App Store Connect, accepting the Paid Apps agreement, setting the price, deciding Family Sharing,
  providing a sandbox tester.
- **What exists today (read-only audit of 2026-12-01):**
  - No store, entitlement or purchase code exists. The launcher shows a premium tile's tier text ("Premium",
    `ShellModel`'s `isPremium`) and, when one is chosen, a notice (`AppModel.premiumNotice`) and opens nothing.
  - `DebugLaunch`'s fixture catalog (`-vcFixture`) holds five free entries and one premium entry chosen by rule; the
    premium entry has no factory.
  - `scripts/check_release_symbols.py --app <app> --forbid <texts>` scans a built app for forbidden texts; the release
    check runs it on the Release app with the debug and golden symbols.
  - The playbook's StoreKit lessons (archive, playbook of 2026-11-10): the `.storekit` file must not carry a synced
    application id; the app hosting unit tests must not touch StoreKit (detect `XCTestConfigurationFilePath`, use a
    fake store); UI tests not about buying use a fixed fake entitlement, or the real store asks for an Apple Account
    and the run hangs; never make a real Ask to Buy purchase in a test; keep the product request off the launch path.

## Absorbed source requirements

Archived prompt read with `python3 scripts/planning_index.py prompt --feature R02-F27 --stage specify`
(round2.md:1600). Every unique requirement:

| Source | Requirement | Disposition | Reason |
|---|---|---|---|
| R02-F27 | standalone (one-time) purchase | adopted | FR-U08-001: one non-consumable, USD 1.99 (ADR-0009 D-03) |
| R02-F27 | zero IAP | superseded | the one app sells exactly one in-app product (ADR-0009 D-03, C-02) |
| R02-F27 | no ad or network SDK | adopted | FR-U08-020: the Release scan refuses advertising, analytics, tracking and networking |
| R02-F27 | privacy manifest and static analysis | adapted | the privacy manifest is UA-F11's; this feature adds the no-unlock-flag scan (FR-U08-005) |
| R02-F27 | offline | adopted | FR-U08-012, FR-U08-013: verified entitlement works offline; honest locked state otherwise |
| R02-F27 | price range USD 1.99–4.99 | superseded | USD 1.99 exactly (ADR-0009 D-03) |
| R02-F27 | no device before the Round 2 lock | adapted | device-only items wait for ImplementationLock-100 |
| R02-F27 | journeys, acceptance tests, error handling, accessibility | adopted | User Stories 1–5, FR-U08-008 to FR-U08-011, FR-U08-017 |

## Clarifications

### Session 2026-12-01

Answered autonomously under the owner's standing delegation from the code (`AppModel.open`, `ExperienceSession.open`,
`ShellModel`), ADR-0009 D-03 and D-04 and Auto-Creator.md section 14, safest well-supported option each time.

- Q: Where are the two gates, and what decides that an experience is premium? → A: the catalog tier decides (`tier:
  premium` of the catalog entry, already read by `ShellModel`); no experience declares it in code. Gate 1 is the app
  model's open (today it raises the premium notice): without entitlement it shows the paywall and opens nothing. Gate 2
  is the session's open request, which carries the tier and the current entitlement and refuses to activate a premium
  experience without it, so a restored route, the open-experience argument or a scenario run cannot bypass gate 1.
  Impact: FR-U08-006, 007, 018.
- Q: Where does the purchase controller run and when does it start, so that the launcher never waits for the store? → A:
  one main-actor controller owned by the app model; after the first interactive frame it starts a task that reads
  verified current entitlements and then listens to transaction updates for the app's life (cancelled when the
  controller goes away). Until the first answer the state is unknown: premium tiles open the paywall in its loading
  state, free tiles are unaffected. Every update recomputes the state from the full current set (FR-U08-003). Impact:
  FR-U08-002, 014; SC-U08-007.
- Q: How are family sharing, refunds and revocation decided from a transaction? → A: a verified transaction for the
  product with no revocation date unlocks, whether its ownership is purchased or family-shared; a transaction with a
  revocation date, or the disappearance of the product from the current set after it was premium, gives the revoked
  state; an unverified result is ignored. Offline, the store's own cached current entitlements decide (no reachability
  API). Impact: FR-U08-002, 009, 011, 012, 013.
- Q: How do tests and the verification runner get an entitlement without a real store? → A: through the store protocol's
  fake: the unit-test host selects it when `XCTestConfigurationFilePath` is set; UI tests pass `-uitestEntitlement
  free|premium|revoked`; scenario runs pass an entitlement key in the scenario environment, and each premium
  experience's manifest gains the two purchase scenarios `locked-without-entitlement` and `opens-with-entitlement` that
  the premium lock (UA-F12) requires. All of this is compiled only under `DEBUG` or `VISUALCORE_AUTOMATION`. Purchase
  flows are tested in a local store test session with cleared transactions. Impact: FR-U08-015, 016; SC-U08-003, 006.
- Q: Where do the paywall and Restore appear? → A: the paywall is a sheet over the launcher, shown only when a premium
  tile is chosen (it replaces today's premium notice); it shows the store's display price, the one-time statement, Buy,
  Restore and Close, and the purchasing, pending, cancelled, failed and restored states. Settings also has a Restore
  Purchases row. There is no other entry point and no reminder. Impact: FR-U08-010, 017.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A premium experience opens only for an owner (Priority: P1) 🎯

A player who has not bought taps a premium tile: they see what the purchase is and nothing premium opens, by any
path (tile, restored route, launch argument). A player who owns the purchase opens it like any free experience.

**Why this priority**: the gate is the product; without it the purchase means nothing and a premium experience
could open for free.

**Independent Test**: with a fixture premium registration, open it without entitlement through the launcher, a
restored last route and the open-experience argument: each is refused and the session never activates it; with
entitlement it opens.

**Acceptance Scenarios**:

1. **Given** no entitlement, **When** a premium tile is chosen, **Then** the paywall appears and the experience is not
   opened.
2. **Given** no entitlement, **When** a premium experience is requested by a restored route or by the debug open
   argument, **Then** the session refuses to activate it and the catalog is shown.
3. **Given** an entitlement, **When** a premium tile is chosen, **Then** the experience opens.
4. **Given** the store is unavailable, **When** a free experience is opened, **Then** it opens and no store request
   is made.

---

### User Story 2 - Buying once unlocks everything premium (Priority: P1)

From the paywall the player buys the one product; on success every premium experience unlocks at once, including
those added in later updates. A cancelled, pending (Ask to Buy) or failed purchase leaves them locked with an honest
message they can act on.

**Why this priority**: it is the only way the app earns money and must never mislead.

**Independent Test**: in a local store test session with cleared transactions, buy, cancel, fail and leave pending;
each lands in its state, and only a verified purchase unlocks.

**Acceptance Scenarios**:

1. **Given** the paywall, **When** the purchase succeeds and verifies, **Then** the state is premium and every
   premium entry unlocks.
2. **Given** the paywall, **When** the player cancels, **Then** the state is the previous locked state, without an
   error.
3. **Given** a purchase that needs approval, **When** it is pending, **Then** the paywall says it waits for approval;
   **When** the approval arrives, **Then** the state becomes premium without another tap.
4. **Given** a purchase that fails, **When** it fails, **Then** the paywall names the failure plainly and offers to
   try again.
5. **Given** an unverified transaction, **When** it arrives, **Then** nothing unlocks.

---

### User Story 3 - Ownership is restored, shared, revoked and honoured offline (Priority: P1)

A player who reinstalls or uses another device restores the purchase with an explicit button; family-shared
ownership unlocks; a refund or revocation locks again; a player who bought keeps premium offline, and one who never
bought sees an honest locked state offline.

**Why this priority**: ownership must follow the player, not the device, and a refund must not keep the unlock.

**Independent Test**: with the fake store, deliver restore, family-shared, refund and revocation, offline with a
verified entitlement and offline without one; each gives its state.

**Acceptance Scenarios**:

1. **Given** a verified purchase on the account, **When** Restore is pressed, **Then** the state becomes premium.
2. **Given** family-shared ownership, **When** entitlements load, **Then** the state is premium; **When** sharing ends,
   **Then** it locks.
3. **Given** premium, **When** the purchase is refunded or revoked, **Then** the state is revoked and premium
   experiences lock again (an open one is closed to the catalog).
4. **Given** a verified entitlement and no network, **When** the app starts, **Then** premium is unlocked.
5. **Given** no purchase and no network, **When** the paywall is shown, **Then** it says the store is unreachable and
   nothing is broken.

---

### User Story 4 - Nothing in the app can unlock premium except StoreKit (Priority: P2)

No stored flag, setting, file or launch argument in a shipping build can unlock premium; the test-only entitlement
fixture exists only in builds for testing.

**Why this priority**: a flag is a free unlock and a review rejection.

**Independent Test**: a source scan finds no stored unlock flag; a container inventory after a purchase lists no
unlock record; the Release binary contains no fixture symbol or string.

**Acceptance Scenarios**:

1. **Given** the sources, **When** they are scanned, **Then** no defaults key, file or keychain item records an unlock.
2. **Given** a purchase in a test, **When** the app container is listed, **Then** no unlock record is present.
3. **Given** the Release app, **When** it is scanned, **Then** the entitlement fixture and its argument are absent.

---

### User Story 5 - The paywall tells the truth (Priority: P2)

The paywall states that this is one purchase that unlocks the current and future premium experiences, shows the
price from the store, and has Restore and Close; it has no countdown, no repeated prompt and no external payment path.

**Why this priority**: honest copy is a store requirement and a product promise.

**Independent Test**: the paywall's texts and controls are checked against the required statements and forbidden
patterns, at the default and the largest text size.

**Acceptance Scenarios**:

1. **Given** the paywall, **When** it is read, **Then** it states one-time purchase, current and future premium
   experiences, the price and Restore.
2. **Given** the paywall, **When** it is examined, **Then** it has no timer, no pre-selected option, no second
   product and no link to buy elsewhere, and it is shown only when the player chooses a premium experience.

### Edge Cases

- **Store unavailable or slow at launch:** the launcher and free experiences never wait for the store; entitlement
  starts as unknown and premium tiles show the paywall's loading state until the store answers.
- **Unverified or malformed transaction:** never unlocks; the state stays locked.
- **Refund while a premium experience is open:** the session closes it and returns to the catalog with a notice.
- **Purchase interrupted by backgrounding or termination:** the pending transaction is finished when it arrives on
  the next start; nothing unlocks before it verifies.
- **Several updates at once (restore plus family share):** the state is computed from the full current set, never
  from the last event alone.
- **Newer app version adds premium experiences:** they unlock for existing owners without another purchase.
- **Repeated taps on Buy:** while a purchase or restore is in progress, Buy and Restore are disabled, so one tap starts
  at most one purchase.
- **Unit-test host and UI tests:** the unit-test host never touches the live store; UI tests not about buying use the
  fixture; no test makes a real purchase or asks for an account.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-U08-001**: Exactly one product MUST exist: non-consumable, id `dev.visualcore.VisualCore.premium`, USD 1.99, in
  the local store configuration; a test MUST fail if another product, a subscription or a consumable is added, or if
  the configuration carries a synced application id.
- **FR-U08-002**: Entitlement MUST be derived only from verified current entitlements at start and verified
  transaction updates while running; an unverified result MUST never unlock.
- **FR-U08-003**: The entitlement policy MUST be pure, host-testable logic with the states: unknown, free, premium
  (purchased or family-shared), purchasing, pending, cancelled, failed (with a reason), restored and revoked.
- **FR-U08-004**: The purchase controller MUST sit behind a store protocol with a live and a fake implementation; the
  app hosting unit tests MUST use the fake store.
- **FR-U08-005**: No unlock flag MUST be stored anywhere (defaults, file, keychain); a source scan and a container
  inventory MUST prove it (the store framework's own `SKTransactionUpdatesLastChecked` defaults key is allowed and
  named in the inventory's allowance).
- **FR-U08-006**: The launcher MUST refuse to open a premium experience without entitlement and show the paywall.
- **FR-U08-007**: The session MUST refuse to activate a premium experience without entitlement, whatever path asked
  for it (tile, restored route, argument).
- **FR-U08-008**: Free experiences MUST never query the store and MUST work when the store is unavailable.
- **FR-U08-009**: Purchase, cancel, pending with later approval, failure, restore, refund, revocation and
  family-shared ownership and its loss MUST each have a tested state and an accessible presentation.
- **FR-U08-010**: Restore MUST happen only on an explicit button.
- **FR-U08-011**: A refund or revocation while a premium experience is open MUST close it to the catalog.
- **FR-U08-012**: A previously verified entitlement MUST work offline.
- **FR-U08-013**: Without a purchase, offline MUST show an honest locked state, never an error that looks like a bug.
- **FR-U08-014**: Store lookups MUST never block the launcher or the first interactive frame.
- **FR-U08-015**: Tests MUST use a local store test session with cleared transactions for purchase flows, the fake store
  in the unit-test host, and the fixture `-uitestEntitlement free|premium|revoked` in UI tests not about buying; UI
  tests that present the purchase states script the fake with `-uitestPurchaseOutcome
  success|pending|cancel|fail|restore|hold` (`hold` never answers, so the state stays unknown at start and purchasing
  after Buy).
- **FR-U08-016**: The fixture MUST exist only in builds for testing or automation; the Release binary MUST contain no
  fixture symbol or string.
- **FR-U08-017**: The paywall MUST state a one-time purchase that unlocks current and future premium experiences,
  show the store's price, offer Restore and Close, and have no timer, no pre-selected option, no repeated prompt and
  no external purchase path; it MUST appear only when the player chooses a premium experience.
- **FR-U08-018**: Premium experiences added later MUST unlock for existing owners without another purchase and
  without code of their own beyond declaring their tier.
- **FR-U08-019**: The device-only verification (purchase sheet, Ask to Buy, restore with a sandbox account) MUST be a
  tracked task that waits for ImplementationLock-100; the owner-only items MUST be recorded as BLOCKED_OWNER_ACTION
  with exact steps.
- **FR-U08-020**: The Release binary MUST link no advertising, analytics, tracking or networking framework (the
  symbol scan is extended).
- **FR-U08-021**: Every public symbol MUST carry documentation and the API baseline MUST be updated.

### Key Entities

- **Product**: the one non-consumable, its id and price.
- **Entitlement state**: one of the states of FR-U08-003, derived from verified transactions.
- **Store client**: the protocol the controller uses; live (the platform store) and fake (tests).
- **Paywall**: the presentation of the locked, purchasing, pending, failed and restored states.
- **Entitlement fixture**: the test-only override `free | premium | revoked`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-U08-001**: The store configuration test passes with exactly one product and fails for each of: a second
  product, a subscription, a consumable, a synced application id (4 failing cases shown).
- **SC-U08-002**: In 100% of tested paths (tile, restored route, argument), a premium experience without entitlement
  is refused and never activated; with entitlement it opens.
- **SC-U08-003**: Each of the 9 entitlement states has at least one passing test and an accessible presentation
  checked by a UI test.
- **SC-U08-004**: With the store unavailable, all 50 free experiences still open (0 store requests made).
- **SC-U08-005**: The no-unlock-flag scan finds 0 stored unlock records in sources and in the container after a
  purchase.
- **SC-U08-006**: The Release scan finds 0 fixture symbols or strings and 0 advertising, analytics, tracking or
  networking frameworks.
- **SC-U08-007**: The launcher's first interactive frame does not wait for the store (measured: no store call on the
  launch path in tests).
- **SC-U08-008**: Existing tests pass; the reference regression passes 7 of 7.

## Assumptions

- The local store configuration and test sessions are available in the simulator; no real account, sandbox tester or
  network is used in automated tests.
- Prices shown come from the store (the local configuration in tests); the app never hard-codes a price in copy.
- Family Sharing is technically supported; whether it is offered is the owner's App Store Connect choice.
- Premium experiences arrive with Rounds 3 and 4; until then the gate is exercised with catalog premium entries and
  fixture registrations.

## Excluded Scope

- A second product, subscriptions, consumables, trials or timers; server-side validation; accounts.
- Real purchases, Ask to Buy or sign-in in automated tests; any device run before ImplementationLock-100.
- App Store Connect, agreements, price and Family Sharing settings (owner-only).
- Advertising, analytics, tracking or any networking API.
