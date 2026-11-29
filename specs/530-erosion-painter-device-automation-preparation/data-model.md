# Data model: R02-G23-10

| Entity | Fields | Rules |
|---|---|---|
| Definition | schema, experience, devices, scenarios, rows | sorted keys; schema 1 only; `r02-g23.erosion-painter` |
| Device | name (D1, D2, D3), ledger (DEV1-R02-G23 …) | equal to the ledger's DEV rows of R02-G23, in order |
| Scenario | name | in the manifest; unique; 12 names |
| Row | see below | see below |
| Covered item | {device} task id or UA-F13 name | each covered by at least one row |

- **Row fields**: id (ERO-D1 … ERO-D8), title, devices, procedure, measurements, pass, gating, covers, owner_steps,
  status. Every field present and non-empty; status "pending device campaign"; no result field (`result`, `results`,
  `value`, `measured`, `measurement_values`); gating a boolean, false only for ERO-D6.
- **Covered items**: T-R02G2303-012, T-R02G2304-012, T-R02G2306-011, T-R02G2307-012, T-R02G2308-012,
  T-R02G2309-011; UA-F13 names launch, first-frame, frame-pacing, memory, thermal, stress.
