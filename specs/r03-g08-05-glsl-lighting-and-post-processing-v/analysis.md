# Analysis: R03-G08-05 — Phase Prism look (2026-12-10)

`/speckit-analyze` cross-checked spec, plan, research, data model, contract, quickstart, both checklists and tasks
against the source, read-only: `Packages/ExperiencesRound03/Package.swift` (the PhasePrismScene and
PhasePrismExperience targets, the BesselFountain targets' look dependencies), `PhasePrismScene.swift`
(`PrismSceneSnapshot` records, `PrismSceneDetail.table`), `PhasePrismSceneCompiler.swift` (merge orders of the chamber,
source, light, rings and cages parts), `PhasePrismLevel.swift` (rule ranges), `PhasePrismCurriculum.swift` and its
resource (palette per entry; no `certifiedImpossible` entry; 80 entries with traps), and the shared `LitShading`,
`GlassShading`, `VertexCode`, `TravellingWave`, `RadialGradient`, `RadialBackdropFrame`, `GlowSetting`,
`EffectGraphValidation`, `LookConstant`, `LookEncoding`, `LitPartDrawing`, `StillProbe`, `ParityRun`, `FlashCounter`,
`ProjectedCoverage.glowBand`, `Mesh.subMesh(triangles:)` and `scripts/compare_stills.py`.

## Findings

| ID | Category | Severity | Location | Summary | Resolution |
|---|---|---|---|---|---|
| A1 | Inconsistency | HIGH | spec §Limits, §Part codes, clarification 1; plan; data model; contract; tasks T-009, T-011 | Ring, cage and chamber limits (10, 6, 9) were curriculum maxima; the rules allow 3 packets × 8 beads = 24 rings, 12 traps and 24 chambers (`PhasePrismLevel.packetRange`, `beadRange`, `maxTraps`, `chamberRange`), so a valid level would overflow the arrays and the ring scale 16 | Arrays sized to the rules maxima (rings 24, cages 12, dials 24); ring scale 32, cage scale 16; uniform budget 84 vectors < 224 |
| A2 | Underspecification | MEDIUM | spec Key Entities; research D2; contract; tasks T-010, T-011 | The palette lives on the curriculum entry (`PhasePrismCurriculum` entry `palette`), not on the level or snapshot, so `PrismStateUniforms(snapshot:level:)` could not derive it | `PrismPalette(name:)` (quartz for an unknown name) passed to `PrismStateUniforms(snapshot:level:palette:)` and the drawing |
| A3 | Inconsistency | LOW | tasks T-016; quickstart | `compare_stills.py` takes `--dir <folder holding ios27/ and ios26/>`, not two positional folders | Both now use `--dir docs/apps/phase-prism/stills-lit` |

No constitution conflict. Coverage: 12 of 12 FR and 8 of 8 SC have tasks (tasks.md §Traceability); no unmapped task.
Ambiguities 0, duplications 0, critical issues 0. A re-run after the fixes found no further blocker.

## Unique mechanic and shader signature

Mechanic: coherent packets of integer harmonic h cross chambers whose dials add a quarter-turn phase, the seen phase
(h · arm + dial) mod 4 splits each packet's exact intensity n ÷ 4^k across the lanes, and every packet must reach its
beads at full intensity while leaving the traps dark (R03-G08-01). Signature: beads of emissive light whose
brightness and size both follow √(n ÷ 4^k), one colour per packet at its own depth, glass chambers whose thin-film
colour names their dial, gold rings that light only at full intensity, red cages on lit traps, a shimmer travelling
down each packet's path and a blaze of every packet when solved, over a palette-tinted violet backdrop. No other
experience lights beads by exact interference intensities.

## Stale assumptions to verify before execution

- The bevelled box and capsule vertex counts per detail row (T-002 probe); spheres 4s² + 1 and bands 5 (s + 1).
- Every sphere of one light part has the same count (one detail row per snapshot) — true by the compiler's single
  `detail` argument.
- The R03-G08-04 cache rebuilds light parts per snapshot and keeps frame, rings and cages per row (plan §Update).
- The five still levels are not `certifiedImpossible` (no curriculum entry is) and their targets solve.
- At least one curriculum start setting leaves a ring dim (T-010 counts); a lit-trap start may not exist
  (clarification 4 fallback).
