# Data model: R03-G05-10

## Shared presenter pieces (R03-G04-10's L1 … L11 unchanged, plus the lifts of research.md R2)

The game-independent parts the four earlier presenters, scenario files and tests hold. They carry no game state of
their own: the core stays the only truth, the GL objects stay owned by the game's drawing.

## Spires scenario game (`ColorAlchemySpiresScenarios: ArchivedScenarioGame`, Scene, new)

| Member | Value |
|---|---|
| `Core` | `ColorAlchemySpiresExperienceCore` |
| `experienceID`, `manifestSeed`, `manifestRound` | `r03-g05.color-alchemy-spires`, 0, 3 |
| `plan` | `ArchivedScenarioPlan` with id prefix `R03-G05`, level prefix `cas-`, the 80 seeds of rows S001 … S080 |
| `playthroughLevels`, `idleSteps`, `reentryCycles` | [1, 2, 3], 30, 5 |
| `frameProbes`, `solvedCode` | `BackdropFrameProbes` (two backdrop points, `dark`); `PuzzleCoreParts.solvedCode` ("level-solved") |
| `nudge`, `nudgeBack` | `spire.place [c, k]`, `spire.lift [c]` (c: first open plinth; k: first kind the tray holds) |
| `accessibilityPrelude` | `settings.clues [1]`, `hint.next` |
| injections | kind beyond range `spire.place [c, 6]`; not-whole `spire.place [c, 0.5]`; negative `spire.lift [−1]`; |
| | excess `spire.place [36, 0]` and `spire.lift [n]` (n: the level's cell count) |
| the level moves | witness moves (`ColorAlchemySpiresReplay.actions(for:)`), target build in cell order within the |
| | budget (else the witness's order), sweep, fail, watch, as Archipelago's |

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g05.color-alchemy-spires` |
| core | `ColorAlchemySpiresExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]` (schema 1; live schema 2) |
| openingSeed | 0 (cas-001) |
| scenario manifest | `ColorAlchemySpiresScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `ColorAlchemySpiresExperience.make(id:storage:reduceMotion:reduceFlashing:)` |

State transition: candidate (this feature) → integrated (X-R03-G05 follow-through). Never both.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (the core's 13 declared controls), `experience`, `kind` "game", `round` 3, `scenarios`: 9 standard,
`full-playthrough`, `hero`, `acceptance-01` … `acceptance-80`, `fault-01` … `fault-50` (141). Validation: every
control declared; every digest reached by replay; file < 4 MiB.

## Registration entry (`Catalog/registrations.json`)

`capabilities`, `quality_tiers` `level-0` … `level-3`, `palette` (hex colours from `SpireLook`),
`content` {`catalog_sha256`: curriculum digest, `levels`: 100}, `manifest` path, `permissions` [], `summary` ≤ 300
characters.

## Package manifest (`docs/apps/color-alchemy-spires/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] sorted by path, `curriculum_digest`, `shader_pins` (11 names: vertex,
backdrop-vertex, fragment-0 … fragment-8), `schema`. Differences named `changed`, `missing`, `unlisted`.

## Device row (`docs/apps/color-alchemy-spires/device-rows.json`, schema 1 of feature 310)

`devices` (the R03-G05 device gates with D1, D2, D3), `experience`, `rows` CAS-D1 … CAS-D8 (`id`, `title`,
`devices`, `procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps`, `status` "pending device
campaign"), `scenarios`, `schema`. Forbidden: `result`, measured numbers, any other status.
