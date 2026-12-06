# Data model: R03-G07-10

## Shared presenter pieces (R03-G04-10's L1 … L11, R03-G05-10's P1 … P8 and R03-G06-10's Q1 … Q8, S1 … S7)

The game-independent parts the six earlier presenters, scenario files and tests hold, used unchanged (plus any piece
research.md R2 lifts). They carry no game state of their own: the core stays the only truth, the GL objects stay
owned by the game's drawing.

## Fountain scenario game (`BesselFountainScenarios: ArchivedScenarioGame, ArchivedScenarioMoving`, Scene, new)

| Member | Value |
|---|---|
| `Core` | `BesselFountainExperienceCore` |
| `experienceID`, `manifestSeed`, `manifestRound` | `r03-g07.bessel-fountain`, 0, 3 |
| `plan` | `ArchivedScenarioPlan` with id prefix `R03-G07`, level prefix `bf-`, the 80 seeds of rows S001 … S080 |
| `playthroughLevels`, `idleSteps`, `reentryCycles` | [1, 2, 3], 30, 5 |
| `frameProbes` | `BackdropFrameProbes` (backdrop points of class `dark`, chosen from a drawn bf-001 frame) |
| `solvedCode` | `PuzzleCoreParts.solvedCode` ("level-solved") |
| `nudge`, `nudgeBack` | the level's first witness step `fountain.step [s, d, k]` and `[s, d, −k]` (d 0 mode, 1 level) |
| `accessibilityPrelude` | `settings.clues [1]`, `hint.next` |
| injections | slot beyond range `fountain.step [4, 1, 1]`; not-whole `[s, 1, 0.5]`; negative `[−1, 1, 1]`; |
| | direction beyond range `[s, 1, 2]`; excess `[n, 1, 1]` (n: the level's slot count) |
| the level moves | witness steps (`BesselFountainReplay.actions(for:)` as `fountain.step [slot, dial, dir]`), the |
| | same steps stably sorted by (slot, dial) where every step stays legal (else the witness order), |
| | sweep, fail, watch, as Gradient Locksmith's |

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g07.bessel-fountain` |
| core | `BesselFountainExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]` (schema 1; live schema 2) |
| openingSeed | 0 (bf-001) |
| scenario manifest | `BesselFountainScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `BesselFountainExperience.make(id:storage:reduceMotion:reduceFlashing:)` |

State transition: candidate (this feature) → integrated (X-R03-G07 follow-through). Never both.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (the core's 12 declared controls), `experience`, `kind` "game", `round` 3, `scenarios`: 9 standard,
`full-playthrough`, `hero`, `acceptance-01` … `acceptance-80`, `fault-01` … `fault-50` (141). Validation: every
control declared; every digest reached by replay; file < 4 MiB.

## Registration entry (`Catalog/registrations.json`)

`capabilities`, `quality_tiers` `level-0` … `level-3`, `palette` (hex colours from `FountainLook`),
`content` {`catalog_sha256`: curriculum digest
`0fad941534227e9b86996385b464ca28843120f8a57cd9da363c6081f244fbcf`, `levels`: 100}, `manifest` path, `permissions`
[], `summary` ≤ 300 characters.

## Package manifest (`docs/apps/bessel-fountain/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] sorted by path, `curriculum_digest`, `shader_pins` (16 names as keyed in
`BesselFountainGoldenFrameTests.pinnedShaderDigests`: `vertex`, `backdrop-vertex` and the 14
`bessel-fountain-*.frag` names), `schema`. Differences named `changed`, `missing`, `unlisted`.

## Device row (`docs/apps/bessel-fountain/device-rows.json`, schema 1 of feature 310)

`devices` (the R03-G07 device gates with D1, D2, D3), `experience`, `rows` BF-D1 … BF-D8 (`id`, `title`, `devices`,
`procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps`, `status` "pending device campaign"),
`scenarios`, `schema`. Forbidden: `result`, measured numbers, any other status.
