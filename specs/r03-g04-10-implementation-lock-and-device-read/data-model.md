# Data model: R03-G04-10

## Shared presenter pieces (lifted at plan; research.md R2)

The game-independent parts the three earlier presenters and entry points hold (research.md R2 lists each lift, its
module and what a game supplies). They carry no game state of their own: the core stays the only truth, the GL
objects stay owned by the game's drawing.

## Archipelago scenario game (`HarmonicArchipelagoScenarios: ArchivedScenarioGame`, Scene, new)

| Member | Value |
|---|---|
| `Core` | `HarmonicArchipelagoExperienceCore` |
| `experienceID`, `manifestSeed`, `manifestRound` | `r03-g04.harmonic-archipelago`, 0, 3 |
| `plan` | `ArchivedScenarioPlan` with id prefix `R03-G04`, level prefix `ha-`, the 80 seeds of rows S001 … S080 |
| `playthroughLevels`, `idleSteps`, `reentryCycles` | [1, 2, 3], 30, 5 |
| `frameProbes`, `solvedCode` | `HarmonicArchipelagoFrameProbes.probes` (two backdrop points, `dark`); the core's solved code |
| `nudge`, `nudgeBack` | `island.tunePhase [a, 1]`, `island.tunePhase [a, −1]` (a: first adjustable island) |
| `accessibilityPrelude` | `settings.clues [1]`, `hint.next` |
| injections | zero tick `island.tunePhase [a, 0]`; NaN `island.tunePhase [a, 0.5]`; negative `island.setPhase [a, −1]`; |
| | excess `island.setMode [8, 0]` and `island.tunePhase [n, 1]` (n: the level's island count) |
| the level moves | witness tunes (`HarmonicArchipelagoReplay.tuneActions(for:)`), set-to-target |
| | (`HarmonicArchipelagoReplay.setActions`), sweep, fail, watch, as Prism's |

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g04.harmonic-archipelago` |
| core | `HarmonicArchipelagoExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]` (schema 1; live schema 2) |
| openingSeed | 0 (ha-001) |
| scenario manifest | `HarmonicArchipelagoScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `HarmonicArchipelagoExperience.make(id:storage:reduceMotion:reduceFlashing:)` |

State transition: candidate (this feature) → integrated (X-R03-G04 follow-through). Never both.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (the core's 15 declared controls), `experience`, `kind` "game", `round` 3, `scenarios`: 9 standard,
`full-playthrough`, `hero`, `acceptance-01` … `acceptance-80`, `fault-01` … `fault-50` (141). Validation: every
control declared; every digest reached by replay; file < 4 MiB.

## Registration entry (`Catalog/registrations.json`)

`capabilities`, `quality_tiers` `level-0` … `level-3`, `palette` (hex colours from `HarmonicArchipelagoLook`),
`content` {`catalog_sha256`: curriculum digest, `levels`: 100}, `manifest` path, `permissions` [], `summary` ≤ 300
characters.

## Package manifest (`docs/apps/harmonic-archipelago/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] sorted by path, `curriculum_digest`, `shader_pins` (5 names: vertex,
fragment-island, fragment-membrane, fragment-stone, fragment-storm), `schema`. Differences named `changed`,
`missing`, `unlisted`.

## Device row (`docs/apps/harmonic-archipelago/device-rows.json`, schema 1 of feature 310)

`devices` (DEV1/2/3-R03-G04 with D1, D2, D3), `experience`, `rows` HA-D1 … HA-D8 (`id`, `title`, `devices`,
`procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps`, `status` "pending device campaign"),
`scenarios`, `schema`. Forbidden: `result`, measured numbers, any other status.
