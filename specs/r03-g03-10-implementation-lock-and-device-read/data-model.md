# Data model: R03-G03-10

## Archived scenario game (`ArchivedScenarioGame`, VisualCoreExperience, new protocol)

| Member | Meaning |
|---|---|
| `Core` | the game's `ExperienceCore` |
| `experienceID`, `manifestSeed` (0), `manifestRound` (3) | the manifest's identity |
| `plan` | the game's `ArchivedScenarioPlan` (nil fails the manifest) |
| `playthroughLevels` ([1, 2, 3]), `idleSteps` (30), `reentryCycles` (5) | the shared shape |
| `frameProbes`, `solvedCode` | the hero and Graphics probes; the solved outcome code |
| `opening(id:)` | a `ScenarioScript<Core>` on the fresh opening, or nil |
| the level moves | `open`, `win(_:firstSteps:gap:)`, `reach`, `playInput`, `playRejections`, `fail`, `watch`, |
| | `sweep(firstSteps:)`, `setToTarget`: each on a script |
| `nudge`, `nudgeBack` | one accepted move and its inverse (control, values) |
| `accessibilityPrelude` | the entries before the Accessibility win |
| the injections | `zeroTickInjections`, `nanInjections`, `negativeInjections`, `excessInjections(script)`: refused; |
| | the first spends the case's ticks, the rest one step each |

## Archived scenario builder (`ArchivedScenarioBuilder<Game>`, VisualCoreExperience, new)

`manifest(for:)` → `ScenarioManifest?` (nil for another id, a nil plan, a broken script or an invariant that does not
hold); `scenarios()`; the standard, acceptance and fault parts. Order and names exactly as both earlier games.

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g03.prism-symphony` |
| core | `PrismSymphonyExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]` (schema 1; live schema 2) |
| openingSeed | 0 (ps-001) |
| scenario manifest | `PrismSymphonyScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `PrismSymphonyExperience.make(id:storage:reduceMotion:reduceFlashing:)` |

State transition: candidate (this feature) → integrated (X-R03-G03 follow-through). Never both.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (the core's 13 declared controls), `experience`, `kind` "game", `round` 3, `scenarios`: 9 standard,
`full-playthrough`, `hero`, `acceptance-01` … `acceptance-80`, `fault-01` … `fault-50` (141). Validation: every
control declared; every digest reached by replay; file < 4 MiB.

## Registration entry (`Catalog/registrations.json`)

`capabilities`, `quality_tiers` `level-0` … `level-3`, `palette` (hex colours from the look table), `content`
{`catalog_sha256`: curriculum digest, `levels`: 100}, `manifest` path, `permissions` [], `summary` ≤ 300 characters.

## Package manifest (`docs/apps/prism-symphony/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] sorted by path, `curriculum_digest`, `shader_pins` (5 names: vertex,
fragment-voice, fragment-prism, fragment-ring, fragment-link), `schema`. Differences named `changed`, `missing`,
`unlisted`.

## Device row (`docs/apps/prism-symphony/device-rows.json`, schema 1 of feature 310)

`devices` (DEV1/2/3-R03-G03 with D1, D2, D3), `experience`, `rows` PS-D1 … PS-D8 (`id`, `title`, `devices`,
`procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps`, `status` "pending device campaign"),
`scenarios`, `schema`. Forbidden: `result`, measured numbers, any other status.
