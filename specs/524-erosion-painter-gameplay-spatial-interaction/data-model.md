# Data model: R02-G23-04

| Entity | Fields | Rules |
|---|---|---|
| `ErosionPainterTool` | raise, lower, spillway, rain | presentation; default raise |
| `ErosionPainterPickTarget` | empty, gauge, cloud(cell, fixed), cell(column, row) | reverse painter's order |
| `ErosionPainterGestureController` | state (idle, cellPress, cloudPress, cloudDrag, gaugePress, scrub, emptyPress, orbiting, cancelled), target, start and last points, press time, last tap time and place | only event timestamps read |
| `ErosionPainterGestureAction` | send(adapter control, values), showEpoch(epoch), inspect(cell?), preview([action]), clearPreview, orbit(yaw, pitch), resetView, explain(text) | kernel actions only while playing |
| `ErosionPainterViewOrbit` | yaw, pitch | yaw ±60°, pitch −20° … +35°; camera re-fitted with ≥ 5 % margin |
| `ErosionPainterPreview` | actions (one, or clear and rain), previewed report and verdict, or refusal | never in the digest |
| Snapshot additions | tool, preview, inspected cell, orbit | presentation only; schema stays 1 |
