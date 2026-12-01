# Owner actions for the premium purchase (UA-F08)

**Status: `BLOCKED_OWNER_ACTION`** (recorded 2026-12-01 by UA-F08, task T-U08-026). Every step below needs the owner's
Apple account, so the agent does none of them (CLAUDE.md rule 6). The app's code, its local StoreKit configuration
(`Apps/VisualCore/Resources/Store.storekit`, tests and local runs only) and the simulator tests are done. A real
purchase can only be offered after these steps.

## What the app expects

| Item | Value in the app | Source |
|---|---|---|
| Product type | Non-consumable (one-time purchase) | `Store.storekit`, `scripts/tests/test_store_config.py` |
| Product identifier | `dev.visualcore.VisualCore.premium` (placeholder, like the bundle identifier) | `EntitlementPolicy.productID` |
| Price | USD 1.99 | ADR-0009 D-03 |
| What it unlocks | Every premium experience, current and future | spec FR-U08-017, FR-U08-018 |
| Other products | None: no subscription, no consumable, no second product | ADR-0009 D-03 |

## Owner steps (BLOCKED_OWNER_ACTION), in order

1. In App Store Connect, open the VisualCore app record and accept the Paid Apps agreement under Business (banking and
   tax details are part of it).
2. Under In-App Purchases, create one **Non-Consumable** with the product identifier `dev.visualcore.VisualCore.premium`
   and a reference name such as "VisualCore Premium". If the bundle identifier changes from its placeholder, tell the
   agent the final product identifier; the app and the configuration file change together.
3. Set the price to USD 1.99 (the matching price point in the other storefronts).
4. Decide Family Sharing for the product (on or off). The app handles both: family-shared ownership unlocks premium
   and its end locks it again.
5. Add the English display name and description. Suggested: "VisualCore Premium" and "One-time purchase that unlocks
   every current and future premium experience."
6. Add the review screenshot and notes that App Review asks for, and submit the purchase with the next app version.
7. Create a sandbox tester under Users and Access → Sandbox, for the device checks after ImplementationLock-100.

## After the owner steps

The device rows of T-U08-025 (the purchase sheet, Ask to Buy and restore with the sandbox account on D1) run only
after `ImplementationLock-100` is recorded (`python3 scripts/migration_ledger.py guard-device`). No real purchase is
ever made by the agent.
