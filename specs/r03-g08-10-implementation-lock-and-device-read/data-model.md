# Data model: R03-G08-10

Dated 2026-12-11. No new persisted game state: the core (R03-G08-08, snapshot schema 2) stays the only truth.

## Shared pieces (earlier lifts, plus C1 … C5 of research.md R2)

Game-independent parts of the presenters, scenario files and tests, used unchanged; C1 … C5 are stateless functions
(two test checks, one presenter check, two pure script helpers). They hold no game state; GL objects stay owned by
the game's drawing.

## Prism scenario game (`PhasePrismScenarios: ArchivedScenarioGame, ArchivedScenarioMoving`, Scene, new)

| Member | Value |
|---|---|
| `Core` | `PhasePrismExperienceCore` |
| `experienceID`, `manifestSeed`, `manifestRound` | `r03-g08.phase-prism`, 0, 3 |
| `plan` | `ArchivedScenarioPlan(gameCode: "R03-G08", levelPrefix: "pp", seeds:)`, the 80 seeds of S001 … S080 |
| `playthroughLevels`, `idleSteps`, `reentryCycles` | [1, 2, 3], 30, 5 |
| `frameProbes` | `PhasePrismFrameProbes.probes` (two backdrop corners, class `dark`) |
| `solvedCode` | `PuzzleCoreParts.solvedCode` ("level-solved") |
| `nudge`, `nudgeBack` | f, the level's first witness move as `prism.phase [c, d]` / `prism.harmonic [p, d]`; f⁻¹ |
| `accessibilityPrelude` | `settings.clues [1]`, `hint.next` |
| injections | zero tick `prism.phase [c, 2]`; NaN `[c, 0.5]`; negative `[−1, 1]`; excess `prism.phase [24, 1]`, |
| | `prism.phase [n, 1]`, `prism.harmonic [m, 1]` (n chambers, m packets of the open level) |
| level moves | witness (`entry.moves`), C4-sorted by (kind, index) through B3, sweep (B2), open-ended fail |
| | (C5 + S2, then commit open and one refused move), watch |

The command of a move: `.chamber(c)` → `prism.phase [c, direction]`; `.harmonic(packet: p)` →
`prism.harmonic [p, direction]`; the inverse keeps the variable and negates the direction.

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g08.phase-prism` |
| core | `PhasePrismExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]` (schema 1; live schema 2) |
| openingSeed | 0 (pp-001) |
| scenario manifest | `PhasePrismScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `PhasePrismExperience.make(id:storage:reduceMotion:reduceFlashing:)` with the system accessibility values |

State transition: candidate (this feature) → integrated (X-R03-G08 follow-through, which also adds the opening seed
to the app model tests' set). Never both. The app model test's synthetic candidate becomes `r03-g09.polar-waveglass`.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (13: `prism.phase`, `prism.harmonic` and the shared tail of 11), `experience`, `kind` "game", `round` 3,
`scenarios`: 9 standard, `full-playthrough` (pp-001 … pp-003), `hero`, `acceptance-01` … `acceptance-80`,
`fault-01` … `fault-50` (141). Validation: every control declared; every digest reached by replay twice; file
< 4 MiB; regeneration byte-identical.

## Registration entry (`Catalog/registrations.json`)

`capabilities`, `quality_tiers` `level-0` … `level-3`, `palette` (hex colours from `PrismLookTable.standard`),
`content` {`catalog_sha256`: `eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279`, `levels`: 100},
`manifest` path, `permissions` [], `summary` ≤ 300 characters (CatalogSearchTests rerun).

## Package manifest (`docs/apps/phase-prism/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] of every tracked file under the six target folders (`Core`, `CoreTests`,
`Scene`, `SceneTests`, `Experience`, `ExperienceTests`) and the scenario manifest, sorted by path; `curriculum_digest`;
`shader_pins` (20 names of the `pins` table of `PhasePrismGoldenFrameTests`); `schema`. Differences are named
`changed`, `missing`, `unlisted`; build products (`.build`, DerivedData) are never listed (git-tracked plus untracked
not ignored).

## Device row (`docs/apps/phase-prism/device-rows.json`, schema 1 of feature 310)

`devices` (the R03-G08 device gates with D1, D2, D3), `experience`, `rows` PP-D1 … PP-D8 (`id`, `title`, `devices`,
`procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps`, `status` "pending device campaign"),
`scenarios`, `schema`. Coverage: T-R03G0804-016 (PP-D2), T-R03G0805-020 (PP-D2, PP-D3, PP-D8), T-R03G0806-031
(PP-D4, PP-D5), T-R03G0807-024 (PP-D5, PP-D8), T-R03G0808-023 (PP-D6, PP-D7), T-R03G0809-040 (PP-D2, PP-D3).
Forbidden: `result`, measured numbers, any other status.
