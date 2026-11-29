# Research: R02-G23-04

- **R1 Reverse painter's order for picking.** Decision: gauge, clouds, cells, in that priority (the reverse of feature
  523's order: cells, outlets, clouds, gauges), through the drawn camera with the orbit. Rationale: the target drawn
  last is what the finger sees; feature 514. The actions bars and the pip row are empty space.
- **R2 Cells by their projected tops.** Decision: each cell's top square at z(shown height) is projected and tested,
  cells in the reverse of their drawing order. Rationale: the table-land has relief up to 1.28 world units, so casting
  onto z = 0 (feature 514's rule for a flat board) would pick the cell behind a tall mesa; projecting the drawn tops
  picks what is seen, exactly and in O(cells).
- **R3 Four tools, four buttons.** Decision: the tool (raise, lower, spillway, rain) is presentation state chosen by
  four buttons. Rationale: a segmented picker's segments ignored interface-test taps at R02-G21-09.
- **R4 Previews by the kernel's own rule.** Decision: `ErosionPainterPlay.changed` and `ErosionPainterErosion.report`
  compute the ghost; a cloud move applies the clear then the rain in turn; nothing is duplicated. Rationale: a ghost
  that disagreed with the run would mislead.
- **R5 Cloud move as two kernel actions.** Decision: a cloud drag sends `cell.clear` then `cell.rain`, previewed
  together and sent only when both are accepted (two actions left). Rationale: the kernel has no move action and the
  spec forbids new kernel actions; previewing both keeps the gesture all-or-nothing.
- **R6 Constants equal feature 514's.** Decision: tap 10 points and 0.5 s, drag 16 points, double tap 0.35 s and 22
  points, orbit 90° / 60° per view size, yaw ±60°, pitch −20° … +35°, allowance 12 points. Rationale: every round-two
  game feels the same.
- **R7 Presentation state is not saved.** Decision: tool, preview, inspection, orbit and shown epoch reset at opening,
  next level, reset and restore; snapshot schema stays 1. Rationale: no migration for presentation.
