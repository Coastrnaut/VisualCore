# Data model: R03-G02-10

## Archived scenario plan (`ArchivedScenarioPlan`, VisualCoreExperience)

| Field | Value |
|---|---|
| gameCode | "R03-G02" (Helix "R03-G01"); `^R\d{2}-G\d{2}$` |
| levelPrefix | "rc" (Helix "hh"); 1 … 8 lowercase letters |
| seeds | exactly 80 strings of 12 lowercase hex (rows S001 … S080, verbatim from the archive) |

Derived (static, the same for every round-three game): 12 `conditions`, 25 `faultKinds`, `acceptanceRows` 80,
`faultCases` 50, `reachableLevels` 5; row r: condition (r − 1) mod 12, archived level (13 · r) mod 100 + 1, config
group r mod 8, analog level (r − 1) mod 5 + 1; case f: kind (f − 1) mod 25, archived level (17 · f) mod 100 + 1,
ticks 9 · f, quality f mod 3. Titles: "<gameCode>-S<rrr> <condition>: archived level <lll>, seed <s>, config group
<g>; runs on <prefix>-<nnn>" and "F<fff> <kind>: archived level <lll> after <t> fixed ticks, quality <q>; runs on
<prefix>-<nnn>". Validation: `init?` returns nil for a malformed code, prefix or seed list.

## Scenario script (`ScenarioScript<Core>`, VisualCoreExperience)

`id`, `core`, `step` (engine step index), `entries` ([ScenarioStep]), `recordsDigests` (Bool), `broken` (Bool).
Transitions: `send` (run steps, validate against `Core.controls`, apply, record result and digest, compare with the
expectation), `idleUnchanged` (steps, no action, digest must not move), `refusedInjection` (refused, digest kept).
Output: `spec(_:seed:initial:probes:)` → nil when broken or a digest cannot be written.

## Candidate registration (`ExperienceRegistration`, app)

| Field | Value |
|---|---|
| id | `r03-g02.ripple-clockwork` |
| core | `RippleClockworkExperienceCore.self` |
| examples | `[schemaOneMigrationExample()]` (schema 1; live schema 2) |
| openingSeed | 0 (rc-001) |
| scenario manifest | `RippleClockworkScenarios.manifest(for: id)` (DEBUG or VISUALCORE_AUTOMATION only) |
| make | `RippleClockworkExperience.make(id:storage:reduceMotion:reduceFlashing:)` |

State transition: candidate (this feature) → integrated (X-R03-G02 follow-through). Never both.

## Scenario manifest (`ScenarioManifest` schema 1)

`controls` (the core's 14 declared controls), `experience`, `kind` "game", `round` 3, `scenarios`: 9 standard,
`full-playthrough`, `hero`, `acceptance-01` … `acceptance-80`, `fault-01` … `fault-50` (141). Validation: every
control declared; every digest reached by replay; file < 4 MiB.

## Registration entry (`Catalog/registrations.json`)

`capabilities`, `quality_tiers` `level-0` … `level-3`, `palette` (hex colours from the look table), `content`
{`catalog_sha256`: curriculum digest, `levels`: 100}, `manifest` path, `permissions` [], `summary` ≤ 300 characters.

## Package manifest (`docs/apps/ripple-clockwork/package-manifest.json`, schema 1)

`experience`, `files` [{`path`, `sha256`}] sorted by path, `curriculum_digest`, `shader_pins` (7 names),
`schema`. Differences named `changed`, `missing`, `unlisted`.

## Device row (`docs/apps/ripple-clockwork/device-rows.json`, schema 1 of feature 310)

`devices` (DEV1/2/3-R03-G02 with D1, D2, D3), `experience`, `rows` RC-D1 … RC-D8 (`id`, `title`, `devices`,
`procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps`, `status` "pending device campaign"),
`scenarios`, `schema`. Forbidden: `result`, measured numbers, any other status.
