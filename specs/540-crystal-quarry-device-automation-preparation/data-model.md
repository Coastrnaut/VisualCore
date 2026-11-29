# Data model: R02-G24-10

| Entity | Fields | Rules |
|---|---|---|
| Definition | schema, experience, devices, scenarios, rows | sorted keys; schema 1 only; `r02-g24.crystal-quarry` |
| Device | name (D1, D2, D3), ledger (DEV1-R02-G24 …) | equal to the ledger's DEV rows of R02-G24, in order |
| Scenario | name | in the manifest; unique; 12 names |
| Row | see below | see below |
| Covered item | {device} task id or UA-F13 name | each covered by at least one row |

- **Row fields**: id (CQ-D1 … CQ-D8), title, devices, procedure, measurements, pass, gating, covers, owner_steps,
  status. Every field present and non-empty; status "pending device campaign"; no result field (`result`, `results`,
  `value`, `measured`, `measurement_values`); gating a boolean, false only for CQ-D6.
- **Scenarios**: `launch-first-frame`, `input-response`, `completion`, `rejection`, `save-restore`, `reset`,
  `suspend-resume`, `teardown-reentry`, `cancel-prepare`, `full-playthrough`, `hero`, `fixture-level-1-solved`.
- **Covered items**: T-R02G2403-012, T-R02G2404-012, T-R02G2406-011, T-R02G2407-012, T-R02G2408-012,
  T-R02G2409-011 (as the tasks of 531–539 stand at the record); UA-F13 names launch, first-frame, frame-pacing,
  memory, thermal, stress.
- **Rows and coverage**: CQ-D1 launch, first-frame; CQ-D2 frame-pacing, T-R02G2403-012, T-R02G2408-012; CQ-D3
  memory, thermal, stress, T-R02G2408-012; CQ-D4 T-R02G2404-012; CQ-D5 T-R02G2406-011; CQ-D6 (non-gating)
  T-R02G2406-011; CQ-D7 T-R02G2407-012; CQ-D8 T-R02G2409-011. Every row runs on D1, D2, D3 in that order.
