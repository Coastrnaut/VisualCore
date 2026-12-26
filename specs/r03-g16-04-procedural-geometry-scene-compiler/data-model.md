# Data model: R03-G16-04

| Entity | Fields | Rules |
|---|---|---|
| `VaultPartKind` | vault, gate, lights, targets, clashes | parts in that order; gates in chamber order 1 … n − 1; lights only when an inner chamber is lit; clashes only when a wall clashes |
| `VaultColorRole` | vault, gate, light, target, clash | one role per kind; colours in research D7 |
| `VaultChamberRecord` | chamber, parent, depth, hue, lit | = `readout.chambers[k]` (parent nil for chamber 0, hue `rawValue`, `isLit`); text `<k>:<parent or ->:<depth>:<hue>:<l\|d>` |
| `VaultGateRecord` | gate, shift, filterStart, filterWidth, pinned, blocked | = `readout.gates` of chamber k; blocked iff parent lit and `HueStep(hue).isOnArc(from:width:)`; text `<shift>,<start>,<width>,<0\|1>,<0\|1>` |
| lights record | `[Int]` | the lit inner chambers in order (`ColorVaultsField.lit`); text joined by "," |
| `VaultTargetRecord` | chamber, target, holds | one per inner chamber with `target(of:)` not none; target the stored value (0 … 11, 12 dark); holds = `targetHolds == true`; text `<k>:<target>:<0\|1>` |
| clashes record | `[[Int]]` | the judgement's clashing walls [a, b], a < b (physical judgement for a certified level); text `<a>-<b>` joined by "," |
| `VaultScenePart` | kind, index, role, mesh, records | mesh validates closed; records = the part's record text (research D3) |
| `VaultSceneDetail` | tier, arcSteps, sphereSegments, capsuleSegments, bevelSegments, tubeSides, pathSamples | `table` of 4 rows (research D4) |
| `ColorVaultsSceneError` | tier(Int), setting(reason:), budget(tier:vertices:), mesh(part:reason:) | `reasonCode` "r3-g16.scene"; conforms to `SceneBudgetFailure` |
| `VaultRoom` | chamber, x, z, radius, depth, bottom, top | `layout(_:)` (research D1); radius 4.0 · 0.38^depth |
| `VaultSceneSnapshot` | levelFingerprint, setting, tier, detailTier, parts, chambers, gates, lights, targets, clashes, judgement, vertexCount, drawCalls, boundsCentre, boundsRadius, recordsDigest, digest | immutable; `detailTier ≥ tier`; drawCalls = parts.count (3 … 15 on the curriculum); digest per research D3 |
| `VaultSceneCache` | level, fingerprint, rooms, gateCap, levelMeshes (per row a `LevelEntry` of vault and targets meshes), gateMeshes by `GateKey` (row, gate, hue), gateOrder (per row, oldest first), levelBuilds, gateBuilds | `gateCapacity` 256 gate meshes per row from the public init (≤ 132 reachable), oldest dropped first; the internal `init(level:gateCap:)` seam sets another cap (tests: 4); lights, clashes and records per snapshot |
| `VaultRecords` (internal) | chambers, gates, lights, targets, clashes, judgement | read from the field once per snapshot (`ColorVaultsSceneCompiler.records(_:setting:)`) |
| `VaultPartKey` (internal, iOS) | kind, index | the key of the drawing's `PartMeshDrawing` and of the drawing tests |
| `Mesh.sectorRing` (VisualCoreScenes) | — | research D0; 6 S (2 steps + 2) vertices, S (8 steps + 4) triangles |

State: none persisted. A snapshot is recomputed from (level, setting, tier); the cache only memoizes meshes. Fixture
format (tests only): Swift literals of `ColorVaultsLevel(id:parents:source:shifts:filterStarts:filterWidths:pinned:
targets:budget:certifiedImpossible:)` in `VaultSceneFixtures`, copied from `ColorVaultsTestFixtures.swift` for
`r03-g16-fx-small`, `r03-g16-cx-clash` (and its uncertified twin) and `r03-g16-dozen`, each checked against its pinned
`fingerprint` (copied from `ColorVaultsLevelTests.swift:33`, `:34` and `:38`), plus the rules maximum
`r03-g16-rules-max`; the probe's two piece levels `r03-g16-probe-pieces` and `r03-g16-probe-star`; settings as
`VaultSetting(shifts:)` literals; the stored curriculum through `ColorVaultsCurriculum.load()`. No random draw.
