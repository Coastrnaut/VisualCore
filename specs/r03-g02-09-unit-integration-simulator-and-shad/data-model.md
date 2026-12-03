# Data model: R03-G02-09

## RegressionFailure (VisualCoreExperience)

`level: String` (catalog id or `catalog`), `part: String` (`witness`, `budget`, `fewest`, `target`, `digest`),
`text` = "level <level> <part>". Sorted by level, then part.

## GoldenFrame (VisualCoreExperience)

`key: String` (`<level>-t<tier>` or `hero`), `level: String`, `tier: Int` (0 … tiers − 1), `tick: Int`, `size: Int`.
`GoldenFrameSet.frames(levels:tiers:heroLevel:tick:size:)` (hero key `GoldenFrameSet.heroKey`): level-major, then
the hero at tier 0.
Ripple: `rc-001-t0` … `rc-081-t3`, `hero` (rc-100); tick 0; size 256.

## Golden manifest (fixture)

`{"frames": {key: sha256 hex}, "schema": 1}`: exactly the 21 keys; a missing, extra or malformed entry fails by key.

## Shader source pins (test constant)

Names `vertex`, `fragment-matte`, `fragment-sheet`, `fragment-path`, `fragment-node`, `fragment-ring`,
`fragment-particle` → SHA-256 of the expanded UTF-8 source; `RECORD` until filled from the iOS 27.2 run.

## Session transcript (fixture)

`{"checkpoints": [{"accessibility", "core", "frame", "name"}], "schema": 1}`: 12 entries in the order of
clarification 3.

## Memory cycle (test only)

Cycle index, footprint bytes, and live GPU objects after the warning and after the close; bound 16 × 1,048,576 bytes.
