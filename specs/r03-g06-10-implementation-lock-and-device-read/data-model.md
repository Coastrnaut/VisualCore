# Data model: R03-G06-10

## Shared presenter pieces (R03-G04-10's L1 … L11 unchanged, plus the lifts of research.md R2)

The game-independent parts the five earlier presenters, scenario files and tests hold. They carry no game state of
their own: the core stays the only truth, the GL objects stay owned by the game's drawing.

## Locksmith scenario game (`GradientLocksmithScenarios: ArchivedScenarioGame`, Scene, new)

| Member | Value |
|---|---|
| `Core` | `GradientLocksmithExperienceCore` |
| `experienceID`, `manifestSeed`, `manifestRound` | `r03-g06.gradient-locksmith`, 0, 3 |
| `plan` | `ArchivedScenarioPlan` with id prefix `R03-G06`, level prefix `gl-`, the 80 seeds of rows S001 … S080 |
| `playthroughLevels`, `idleSteps`, `reentryCycles` | [1, 2, 3], 30, 5 |
| `frameProbes` | `BackdropFrameProbes` (backdrop points of class `dark`, chosen from a drawn gl-001 frame) |
| `solvedCode` | `PuzzleCoreParts.solvedCode` ("level-solved") |
| `nudge`, `nudgeBack` | `lock.turn [w0, 1]`, `lock.turn [w0, −1]` (w0: the level's first free wheel) |
| `accessibilityPrelude` | `settings.clues [1]`, `hint.next` |
| injections | wheel beyond range `lock.turn [6, 1]`; not-whole `lock.turn [w0, 0.5]`; negative `lock.turn [−1, 1]`; |
| | direction beyond range `lock.turn [w0, 2]`; excess `lock.turn [n, 1]` (n: the level's wheel count) |
| the level moves | witness turns (`GradientLocksmithReplay.actions(for:)`), the same turns sorted by wheel (they |
| | commute), sweep, fail, watch, as Color Alchemy Spires' |

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g06.gradient-locksmith` |
| core | `GradientLocksmithExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]` (schema 1; live schema 2) |
| openingSeed | 0 (gl-001) |
| scenario manifest | `GradientLocksmithScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `GradientLocksmithExperience.make(id:storage:reduceMotion:reduceFlashing:)` |

State transition: candidate (this feature) → integrated (X-R03-G06 follow-through). Never both.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (the core's 12 declared controls), `experience`, `kind` "game", `round` 3, `scenarios`: 9 standard,
`full-playthrough`, `hero`, `acceptance-01` … `acceptance-80`, `fault-01` … `fault-50` (141). Validation: every
control declared; every digest reached by replay; file < 4 MiB.

## Registration entry (`Catalog/registrations.json`)

`capabilities`, `quality_tiers` `level-0` … `level-3`, `palette` (hex colours from `LockLook`),
`content` {`catalog_sha256`: curriculum digest, `levels`: 100}, `manifest` path, `permissions` [], `summary` ≤ 300
characters.

## Package manifest (`docs/apps/gradient-locksmith/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] sorted by path, `curriculum_digest`, `shader_pins` (14 names: vertex,
backdrop-vertex, fragment-0 … fragment-11), `schema`. Differences named `changed`, `missing`, `unlisted`.

## Device row (`docs/apps/gradient-locksmith/device-rows.json`, schema 1 of feature 310)

`devices` (the R03-G06 device gates with D1, D2, D3), `experience`, `rows` GL-D1 … GL-D8 (`id`, `title`,
`devices`, `procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps`, `status` "pending device
campaign"), `scenarios`, `schema`. Forbidden: `result`, measured numbers, any other status.
