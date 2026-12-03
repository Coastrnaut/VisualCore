# Data model: R03-G01-10

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g01.harmonic-helix` |
| core | `HarmonicHelixExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]`, the `MigrationExample` of `schemaOneExample()` (schema 1; live schema 2) |
| openingSeed | 0 (hh-001) |
| scenario manifest | `HarmonicHelixScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `HarmonicHelixExperience.make(id:storage:reduceMotion:reduceFlashing:)` |

State transition: candidate (this feature) → integrated (X-R03-G01 follow-through). Never both.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (the core's 12 declared controls), `experience`, `kind` "game", `round` 3, `scenarios`: 9 standard,
`full-playthrough`, `hero`, `acceptance-01` … `acceptance-80`, `fault-01` … `fault-50` (141). Each scenario: `name`,
`seed` "0", `entries` (`steps`, `action` {`control`, `values`}, `result` "accepted" or a typed code, optional
`digest`), `expect` (`initialDigest`, `finalDigest`, `outcome` `level-solved`/`level-failed`, `probes`,
`resetDigest`). Validation: every control declared; every digest reached by replay; file < 4 MiB.

## Registration entry (`Catalog/registrations.json`)

`capabilities` (5 strings), `quality_tiers` `level-0` … `level-3`, `palette` (5 hex colours from the look table),
`content` {`catalog_sha256`: curriculum digest, `levels`: 100}, `manifest` path, `permissions` [], `summary` ≤ 300
characters.

## Package manifest (`docs/apps/harmonic-helix/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] sorted by path, `curriculum_digest`, `shader_pins` {name: digest},
`schema`. Validation: recomputed equal; differences named `changed`, `missing`, `unlisted`.

## Device row (`docs/apps/harmonic-helix/device-rows.json`, schema 1 of feature 310)

Top level sorted keys `devices` (DEV1/2/3-R03-G01 with D1, D2, D3), `experience`, `rows`, `scenarios`, `schema`. Row:
`id` HH-D1 … HH-D8, `title`, `devices`, `procedure`, `measurements`, `pass`, `gating`, `covers` (task ids),
`owner_steps`, `status` "pending device campaign". Forbidden: `result`, measured numbers, any other status.
