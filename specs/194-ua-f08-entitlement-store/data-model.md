# Data model: UA-F08

No persisted data: entitlement is recomputed from the store at every start and on every update (FR-U08-005).

## EntitlementState (pure, `VisualCoreExperience`)

| State | Meaning | Unlocks premium |
|---|---|---|
| `unknown` | before the store's first answer | no (paywall loading) |
| `free` | no verified ownership | no |
| `premium(.purchased)` / `premium(.familyShared)` | a verified, unrevoked transaction for the product | yes |
| `purchasing` | a purchase is in progress | no |
| `pending` | waiting for approval (Ask to Buy) | no |
| `cancelled` | the player cancelled | no |
| `failed(reason)` | the purchase failed (`network`, `notAllowed`, `unavailable`, `unknown`) | no |
| `restored` | a restore found the purchase (then premium) | yes |
| `revoked` | refunded, revoked or family sharing ended | no |

Transitions: `unknown → free | premium`; `free → purchasing → premium | pending | cancelled | failed`;
`pending → premium` on approval; any → `revoked` on revocation; `free → restored → premium` on Restore. A
recomputation from the current set always wins over the last event.

## VerifiedTransaction (value)

`productID`, `ownership` (`purchased`, `familyShared`), `revocationDate?`, `isVerified`. Only verified, unrevoked
transactions of `dev.visualcore.VisualCore.premium` count.

## Store configuration (`Store.storekit`)

Exactly one product: type non-consumable, id `dev.visualcore.VisualCore.premium`, price 1.99 (USD storefront), no
subscription groups, no `_applicationInternalID`.

## Entitlement fixture (DEBUG / automation only)

`-uitestEntitlement free | premium | revoked`; `-uitestPurchaseOutcome success | pending | cancel | fail | restore |
hold` scripts the fake's answers so UI tests reach every paywall state; scenario key `VISUALCORE_AUTORUN_ENTITLEMENT =
free | premium`.
