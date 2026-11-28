# Research: R02-G22-10

- **R1 — Form of the contract.** Decision: feature 310's JSON definition plus a written plan, as feature 510 shipped
  them. Rationale: UA-F13's script needs data, the owner needs prose; the check keeps them tied. Alternatives: a new
  format (rejected: one campaign script must read every experience alike).
- **R2 — Coverage source.** Decision: the open `{device}` task lines of `specs/51[1-9]-mycelium-architect-*/tasks.md` plus
  the six UA-F13 measurement names, as the check already computes for R02-G22 (range 511 … 519). Rationale: every
  Mycelium Architect device promise, including R02-G22-06's hearing, feeling and VoiceOver, is a task line
  (T-R02G2206-011); 511, 512 and 515 have none, so no extra items are added to the check's table.
- **R3 — Scenario set.** Decision: 11 standard and game scenarios plus `fixture-level-1-solved`. Rationale: they
  exercise launch, input, persistence, lifecycle and the full game on hardware, and the fixture proves a stored win
  restores on the device; the 80 acceptance rows and `fixture-run-fails`, `fixture-undo-redo` are pure rule
  outcomes proven on host and simulator.
- **R4 — Release step.** Decision: a step `device-rows-r02-g22` after `device-rows-r02-g21`. Rationale: existing step
  names stay stable for their recorded evidence; each experience fails separately.
- **R5 — Row wording.** Decision: MYC-D4 names feature 514's gestures and constants (tap under 10 points and 0.5 s,
  drag from 16 points, a seed set when the cast drag travels at least 0.5 of the board fit scale, double tap within 0.35 s and 22
  points); MYC-D8 follows feature 519's journey (level 1's one-action plan: Direction + to "direction east, 3 of 8",
  Seed, then Run, "Every terminal was reached and opened.", 3 of 3 stars, replay, relaunch). Rationale: the rows describe
  the experience as 514 … 519 leave it, all recorded.
