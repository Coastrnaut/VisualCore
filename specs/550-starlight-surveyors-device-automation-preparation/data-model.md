# Data model: R02-G25-10

| Entity | Fields | Rules |
|---|---|---|
| Definition | schema, experience, devices, scenarios, rows | sorted keys; schema 1 only; `r02-g25.starlight-surveyors` |
| Device | name (D1, D2, D3), ledger (DEV1-R02-G25 …) | equal to the ledger's DEV rows of R02-G25, in order |
| Scenario | name | in the manifest; unique; 12 names |
| Row | see below | see below |
| Covered item | {device} task id or UA-F13 name | each covered by at least one row |

- **Row fields**: id (STS-D1 … STS-D9), title, devices, procedure, measurements, pass, gating, covers, owner_steps,
  status. Every field present and non-empty; status "pending device campaign"; no result field (`result`, `results`,
  `value`, `measured`, `measurement_values`); gating a boolean, false only for STS-D6.
- **Scenarios**: `launch-first-frame`, `input-response`, `completion`, `rejection`, `save-restore`, `reset`,
  `suspend-resume`, `teardown-reentry`, `cancel-prepare`, `full-playthrough`, `hero`, `fixture-level-1-solved`.
- **Covered items**: T-R02G2503-012, T-R02G2504-012, T-R02G2505-011, T-R02G2506-011, T-R02G2507-013, T-R02G2508-012,
  T-R02G2509-013 (as the tasks of 541–549 stand at the record); UA-F13 names launch, first-frame, frame-pacing,
  memory, thermal, stress.
- **Rows and coverage**: STS-D1 launch, first-frame; STS-D2 frame-pacing, T-R02G2503-012, T-R02G2508-012; STS-D3
  memory, thermal, stress, T-R02G2508-012; STS-D4 T-R02G2504-012; STS-D5 T-R02G2506-011; STS-D6 (non-gating)
  T-R02G2506-011, T-R02G2505-011; STS-D7 T-R02G2507-013; STS-D8 T-R02G2509-013; STS-D9 T-R02G2505-011. Every row runs
  on D1, D2, D3 in that order.
