# Data model: R03-G09-10

Dated 2026-12-22. No new persisted game state: the core (R03-G09-08, snapshot schema 2, digest domain
`r03-g09.polar-waveglass.v2`) stays the only truth. Everything below not yet in the tree is a proposal.

## Shared pieces (earlier lifts, plus D1 … D5 of research.md R2)

Game-independent parts of the presenters, scenario files and tests, used unchanged; D1 is a script step (entries
only, no state of its own), D2 and D3 are stateless manifest checks, D4 and D5 are app test helpers. They hold no game
state; GL objects stay owned by the game's drawing.

## Waveglass scenario game (`PolarWaveglassScenarios: ArchivedScenarioGame, ArchivedScenarioMoving`, Scene, new)

| Member | Value |
|---|---|
| `Core` | `PolarWaveglassExperienceCore` |
| `experienceID`, `manifestSeed`, `manifestRound` | `r03-g09.polar-waveglass`, 0, 3 |
| `plan` | `ArchivedScenarioPlan(gameCode: "R03-G09", levelPrefix: "pw", seeds:)`, the 80 seeds of S001 … S080 |
| `playthroughLevels`, `idleSteps`, `reentryCycles`, `inputGap` | [1, 2, 3], 30, 5, 10 (shared defaults) |
| `frameProbes` | `PolarWaveglassFrameProbes.probes` (two backdrop corners, class `dark`) |
| `solvedCode` | `PuzzleCoreParts.solvedCode` ("level-solved") |
| `nudge`, `nudgeBack` | f, the level's first witness move as `polar.<dial> [lens, d]`; f⁻¹ |
| `accessibilityPrelude` | `settings.clues [1]`, `hint.next` |
| injections | zero tick `polar.<d> [l, 2]`; NaN `[l, 0.5]`; negative `[−1, 1]`; excess `[4, 1]`, `[n, 1]` |
| | (`<d>` f's dial, l f's lens, n the open level's lens count) |
| level moves | witness (`entry.moves`), C4-sorted by [lens, dial index] through B3, sweep (B2), open-ended |
| | fail (D1, `leftOpen` = play outcome `.failedCommit`), watch |

The command of a move: `PolarWaveglassPuzzle.Move(variable: PolarVariable(lens: i, dial: d), direction: s)` →
`polar.<d.rawValue> [i, s]`; the inverse keeps the variable and negates the direction. The C4 key is
`[lens, PolarDial index]` with petals 0, amplitude 1, twist 2 (`PolarDial.allCases` order, which is
`PolarWaveglassRim.variables` order within a lens).

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g09.polar-waveglass` |
| core | `PolarWaveglassExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]` (schema 1; live schema 2) |
| openingSeed | 0 (pw-001) |
| scenario manifest | `PolarWaveglassScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `PolarWaveglassExperience.make(id:storage:reduceMotion:reduceFlashing:)` with the system accessibility values |

State transition: candidate (this feature) → integrated (X-R03-G09 follow-through, which also adds the opening seed to
the app model tests' set). Never both. The app model test's synthetic candidate becomes
`r03-g10.standing-wave-garden`.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (14: `polar.petals`, `polar.amplitude`, `polar.twist` and the shared tail of 11), `experience`, `kind`
"game", `round` 3, `scenarios`: 9 standard, `full-playthrough` (pw-001 … pw-003), `hero`, `acceptance-01` …
`acceptance-80`, `fault-01` … `fault-50` (141). Validation: every control declared; every digest reached by replay
twice; file < 4 MiB (Phase Prism's is 363,819 bytes); regeneration byte-identical.

## Registration entry (`Catalog/registrations.json`)

`capabilities` (each at most 40 characters, `build_catalog.py`), `quality_tiers` `level-0` … `level-3`, `palette`
(hex colours from `WaveglassLookTable.standard`), `content` {`catalog_sha256`:
`c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b`, `levels`: 100}, `manifest`
`Packages/ExperiencesRound03/PolarWaveglass/scenario-manifest.json`, `permissions` [], `summary` ≤ 300 characters
(CatalogSearchTests rerun). The fixture copy under `Packages/VisualCore/Tests/VisualCoreExperienceTests/Fixtures/
Catalog/` follows.

## Package manifest (`docs/apps/polar-waveglass/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] of every tracked file under the six target folders (`Core`, `CoreTests`,
`Scene`, `SceneTests`, `Experience`, `ExperienceTests`) and the scenario manifest, sorted by path (74 tracked today,
84 after this feature); `curriculum_digest`; `shader_pins` (19 names of the `pins` table of
`PolarWaveglassGoldenFrameTests`); `schema`. Differences are named `changed`, `missing`, `unlisted`; build products
(`.build`, DerivedData) are never listed.

## Device row (`docs/apps/polar-waveglass/device-rows.json`, schema 1 of feature 310)

`devices` (the R03-G09 device gates with D1, D2, D3), `experience`, `rows` PW-D1 … PW-D8 (`id`, `title`, `devices`,
`procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps`, `status` "pending device campaign"),
`scenarios`, `schema`. Coverage: T-R03G0904-020 (PW-D2), T-R03G0905-020 (PW-D2, PW-D3, PW-D8), T-R03G0906-029
(PW-D4, PW-D5), T-R03G0907-024 (PW-D5, PW-D8), T-R03G0908-023 (PW-D6, PW-D7), T-R03G0909-043 (PW-D2, PW-D3).
Forbidden: `result`, measured numbers, any other status.

## App test subjects (D4, D5)

`CandidateRegistrationChecks.Subject`: raw id, display name and X gate code (the messages' words), the core's
`actionIDs`, `schemaVersion`, opening level id, scenario count (141 for every round-three game), state (`.candidate`
for Polar Waveglass, `.integrated` for the eight earlier games), whether the catalog flags are checked (not for
Harmonic Helix), the schema-1 example and the optional fresh digest at seed 0 (Phase Prism and Polar Waveglass;
nil for the other seven, which do not check it today). `PuzzlePanelUI.Panel`: panel prefix ("pw." for Polar
Waveglass), tile id, display name, status, message, moves and choice element names and the guide text id.
