# Data model: R02-G24-04

| Entity | Fields | Rules |
|---|---|---|
| `CrystalQuarryPickTarget` | empty, lifted(cell), gem(node, cell), cell(cell) | reverse painter's order; allowance 12 points for gems |
| `CrystalQuarryStroke` | start cell, segment in lattice coordinates (clipped to the slab), direction or ambiguous, plane or missing | θ = atan2(−Δr, Δc) folded to [0°, 180°); band 5°; nearest k − 0.5, ties to lower k |
| `CrystalQuarryGestureController` | state (idle, piecePress, gemPress, bedrockPress, stroke, emptyPress, orbiting, cancelled), target, start and last points, press time, last tap time and place | only event timestamps read |
| `CrystalQuarryGestureAction` | send(adapter control, values), inspect(cell?), preview([action]), clearPreview, orbit(yaw, pitch), resetView, explain(text) | kernel actions only while playing |
| `CrystalQuarryViewOrbit` | yaw, pitch | yaw ±60°, pitch −20° … +35°; camera re-fitted with ≥ 5 % margin at aspects 0.4 … 2.5 |
| `CrystalQuarryPreview` | actions (split with optional select, or lift, or unlift), split record (cost, energy before, crossed seams), previewed report and verdict, or refusal (reason code and words) | never in the digest |
| Snapshot additions | preview, inspected cell, orbit | presentation only; schema stays 1 |
