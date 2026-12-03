# Data model: R03-G01-09

## HelixRegressionFailure (Core)

`level: String` (catalog id, or `catalog`), `part: String` (`witness`, `fewest`, `budget`, `target`, `digest`),
`text` = "level <id> <part>". Sorted by level, then part.

## HelixGoldenFrame (Scene)

`key: String` (`hh-001-t0` … `hh-081-t3`, `hero`), `level: String`, `tier: Int` (0 … 3), `spin: Int` (0),
`size: Int` (256). `HelixGolden.frames` has 21 entries in a fixed order.

## Golden manifest (fixture)

`{"frames": {key: sha256 hex}, "schema": 1}`: exactly the 21 keys; a missing, extra or malformed entry fails by name.

## Session transcript (fixture)

`{"checkpoints": [{"accessibility", "core", "frame", "name"}], "schema": 1}`: 12 entries in order, with the names of
clarification 3.

## Memory cycle (test only)

Cycle index, footprint bytes, and live GPU objects after the warning and after the close.
