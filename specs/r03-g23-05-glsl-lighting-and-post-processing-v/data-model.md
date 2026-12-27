# Data Model: R03-G23-05 — Aurora Geode look

All types are implemented (3bf37e8aa, 49c58d839, 5baf94836), immutable values unless marked; declarations in
[contracts/look.md](contracts/look.md) and
[contracts/shaders.md](contracts/shaders.md). Nothing here is persisted. The only stored artifacts are five PNGs and
`SHA256SUMS`.

## Entities

| Entity | Fields | Rules |
|---|---|---|
| `AuroraGeodePalette` | amethyst, citrine, quartz, tourmaline, obsidian | encoding order; an unknown name is obsidian |
| `AuroraGeodeVariety` | causticGlow, facetSheen, shimmerPace | 0.8 … 1.2, 0.85 … 1.15, 0.9 … 1.1; neutral (1, 1, 1) |
| `AuroraGeodeLook` | tier, light, 29 numbers, 5 palettes, 5 backdrops, glow | ranges and refusal order in contracts/look.md |
| `AuroraGeodeLookTable` | looks (4) | count equals `AuroraGeodeSceneDetail.table.count` |
| `AuroraGeodeDrawKind` | ground … curtains | 10 kinds; `aurora` parts of the scene become `marks` and `curtains` |
| `AuroraGeodeLane` | facet, band | code 3k + b, 0 … 23 |
| `AuroraGeodePartCodes` | runs, coded copies, order | scale 64; run totals equal the part's vertex count |
| `AuroraGeodeStep` | blend | older 0, newer 1; r, m, g derived |
| `AuroraGeodeLightPose` | x, z, cosine, sine, growth, newer | unchanged light: (its place, 1, 0, 1, true) |
| `AuroraGeodeStateUniforms` | lanes, shares, poses, paths, facets, rods, homes, verdict | from records, level and step only |
| `AuroraGeodeVerdictState` | kind (none, ring, frame, plate), lane, share, centre x, z | share 1 at rest and for an equal verdict in both snapshots; kind none at share 0 |
| `AuroraGeodeLitDrawing` (class, main actor) | scene cache, coded copies, states, look, beat, step, camera, reasons | owns every GPU object through the shared lifecycle |

## Derived values

| Value | Formula | Bounds |
|---|---|---|
| N | max(20, round(transitionFrames ÷ shimmerPace)), or 0; a given length of 1 … 19 cuts | 22 … 27 |
| beat period | round(beatPeriod ÷ shimmerPace) | 218 … 267; stored 218 … 266 |
| r, m, g | windows of p: 1 − (0 … 0.25), (0.25 … 0.75), (0.75 … 1) | r and g never both above 0 |
| rod length | 0.45 + (full − 0.45) · growth | 0.45 … full; full at least 0.7071 |
| curtain opacity | (0.10 + 0.80 (1 − v)^2.5) · shimmer gain · weight | 0 … 0.90 |
| badge level | 0.25 + (0.70 · breath − 0.25) · w | 0.25 … 0.735 |
| slab cap (R2) | 0.04 + 0.06 · t · line | 0.04 … 0.10 |
| ring level | 0.05 + (0.66 · breath − 0.05) · share | 0.05 … 0.693 |
| bead scale, trace weight | changed light: r while p < 0.5, then g; else 1 | 0 … 1 |

## State of a lane

| Aurora older | Aurora newer | Target | Curtain | Badge |
|---|---|---|---|---|
| yes | yes | yes | matched, weight 1 | lit 1 |
| yes | yes | no | stray, weight 1 | none |
| yes | no | yes / no | matched / stray, weight r | lit r / none |
| no | yes | yes / no | matched / stray, weight g | lit g / none |
| no | no | yes | none | dark |
| no | no | no | none | none |

## Relationships and lifetime

A snapshot belongs to the scene cache; the drawing holds at most two (older, newer). Coded copies are keyed by the
scene's part key; the union parts by both aurora masks and the curtain permutation. A new request ends a running step at
the snapshot it was going to (the older one in an undo), then starts the new one. All copies and GPU objects go on
`releaseGPU`.
