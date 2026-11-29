# Research: R02-G24-04

- **R1 Reverse painter's order for picking.** Decision: lifted pieces, gems, cells, in that priority (the reverse of
  feature 533's order: remaining pieces, seams, gems, plane lines, lifted pieces, gauges), through the drawn camera
  with the orbit. Rationale: the target drawn last is what the finger sees; feature 524. The gauge plate, pips and
  actions bars are empty space; seams and plane lines are not targets (they are thin and lie on cells).
- **R2 Cells by their projected front faces.** Decision: each cell's front-face square on y = −0.2 is projected and
  tested; lifted pieces at their drawn height (0.05 while playing, up to 0.45 after a commit). Rationale: the slab is a
  flat vertical face, so the projected square is exact and O(cells).
- **R3 Directions and planes in lattice coordinates.** Decision: finger points are cast onto y = −0.2 and converted to
  fractional cell-centre coordinates; the angle and the nearest plane are computed there (clarification Q2).
  Rationale: on screen, an orbit skews the slab, so a screen-space angle would change with the view; in lattice
  coordinates the cells are square and the kernel's plane rule (value = k − 0.5) applies directly.
- **R4 Ambiguity band of 5°.** Decision: within 5° of a sector boundary nothing is previewed or sent. Rationale: a
  stroke near 22.5° could mean horizontal or rising; refusing it is safer than guessing, and 35° of each 45° sector
  stays decisive.
- **R5 Split the start cell.** Decision: the split cell is the cell picked at touch-down. Rationale: the finger lands
  on the piece the player means; the midpoint may lie in a neighbouring piece.
- **R6 Previews by the kernel's own rule.** Decision: the preview applies `select` (when needed) and `split`, or
  `lift`/`unlift`, to a copy of the play with `CrystalQuarryPlay.apply`; nothing is duplicated. Rationale: a ghost
  that disagreed with the commit would mislead.
- **R7 Stroke as up to two kernel actions.** Decision: a stroke sends `plane.select` then `cell.split`, previewed
  together and sent only when both are accepted (the select is free, the split needs one action left). Rationale: the
  kernel has no combined action and the spec forbids new kernel actions; previewing both keeps the gesture
  all-or-nothing; undo takes them back one record at a time.
- **R8 Constants equal feature 524's.** Decision: tap 10 points and 0.5 s, drag 16 points, double tap 0.35 s and 22
  points, orbit 90° / 60° per view size, yaw ±60°, pitch −20° … +35°, allowance 12 points. Rationale: every round-two
  game feels the same.
- **R9 Presentation state is not saved.** Decision: preview, inspection and orbit reset at opening, next level, reset
  and restore; snapshot schema stays 1. Rationale: no migration for presentation.
