# Data model: R03-G16-03 — Color Vaults curriculum

| Entity | Fields | Rules |
|---|---|---|
| `VaultIdea` | `hue`, `wrap`, `nest`, `pinned`, `pair`, `shade`, `clash`, `leak`, `trio`, `crowd` | introduced at band indices 0, 0, 1, 1, 2, 2, 3, 3, 4, 4 (bands 1 … 5 in prose); use as in spec §Ideas |
| `VaultRecipe` | parents, source, filterStarts, filterWidths, pinned, target, targets, start, slack, idea?, note? | one entry per chamber (entry 0: parent −1, shift 0, filter 0/0, target −1); target: one shift 0 … 11 per chamber, entry 0 = 0 (checked without `isBoard`, so a pinned mismatch is "pinned"); pinned start = target; builds a level R03-G16-01 accepts (start does not solve); the target solves; slack 0 … 10; idea non-nil ("idea"); note 1 … 80 characters |
| `VaultBandShape` | name, chambers, turnable, widths, targets, mostTargets, dark, moves, slack, ideas, attempts | ranges within R03-G16-01; turnable 1 … 4 and ≤ chambers.lowerBound − 1; targets 1 … mostTargets ≤ 11; moves within 1 … 24; attempts 1 … 10,000 |
| `VaultCurriculumManifest` | id, seed, shapes (5), authored (10) | standard: "color-vaults", 0x0000cbccb57a181b |
| `VaultCurriculumEntry` | index, band, world, tier, slot, attempt, authored, level, target, turns, moveCount, solutionCount, work, repairs, contrast?, idea?, note?, palette, variety | world = index / 10 + 1, tier = world; band = index / 20 (0 … 4); moveCount = turns.count; budget = moveCount + slack |
| `VaultCurriculumError` | manifest, shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema, digest, resource | reason code "r3-g16.curriculum" |
| `ColorVaultsCurriculum` | id, seed, entries (100), rejections | digest over `<fingerprint> <moveCount> <target.line>` per entry |

State transitions: none (immutable values). The candidate pipeline: draft (tree, filters, target) → twin-free →
targeted → repaired → started → level → accepted → taught → unseen → entry; each arrow may reject with the reasons of
spec clarify Q2 (`twin`, `dark`, `crowded`, `targetFails`, `invalidLevel`, `ambiguous`, `noCandidate`, the shared
acceptance verdicts, `turnsMismatch`, `untaught`, `duplicate`).

Stored entry (clarify Q4): `attempt`, `authored`, `band`, `contrast` ({`reason`, `turn`: [gate id, ±1]}), `idea` and
`note` (absent when nil), `index`, `level` (canonical level JSON object), `moveCount`, `palette`, `repairs`, `slot`,
`solutionCount`, `target` ({"shifts": […]}), `tier`, `turns` (rows [gate id, ±1]), `variety`, `work`, `world`.
Document: `digest`, `entries`, `id`, `rejections`, `schema` (1), `seed` (16 lowercase hex digits).
