# Contract: device-rows.json for Erosion Painter (R02-G23-10)

```text
python3 scripts/check_device_rows.py --experience r02-g23.erosion-painter [--root <repo>]
  exit 0 and "device-rows r02-g23.erosion-painter: PASS (8 rows, 12 scenarios)"
  exit 1 and one line per problem: "device-rows r02-g23.erosion-painter: <reason>"
```

The definition is `docs/apps/erosion-painter/device-rows.json` in the schema of feature 310
(`specs/310-aurora-loom-device-automation-preparation/contracts/device-rows.md`); the manifest is
`Packages/ExperiencesRound02/ErosionPainter/scenario-manifest.json`. `release_check.py` step `device-rows-r02-g23`
runs the command above. Self-test reasons: `scenario fixture-level-1-solved not in the manifest`, `scenario
no-such-scenario not in the manifest`, `ERO-D1: missing field pass`, `T-R02G2309-011 not covered by any row`,
`T-R02G2304-012 not covered by any row`.
