# Contract: device-rows.json for Starlight Surveyors (R02-G25-10)

```text
python3 scripts/check_device_rows.py --experience r02-g25.starlight-surveyors [--root <repo>]
  exit 0 and "device-rows r02-g25.starlight-surveyors: PASS (9 rows, 12 scenarios)"
  exit 1 and one line per problem: "device-rows r02-g25.starlight-surveyors: <reason>"
```

The definition is `docs/apps/starlight-surveyors/device-rows.json` in the schema of feature 310
(`specs/310-aurora-loom-device-automation-preparation/contracts/device-rows.md`); the manifest is
`Packages/ExperiencesRound02/StarlightSurveyors/scenario-manifest.json`. `release_check.py` step `device-rows-r02-g25`
runs the command above. Self-test reasons: `scenario fixture-level-1-solved not in the manifest`, `scenario
no-such-scenario not in the manifest`, `STS-D1: missing field pass`, `T-R02G2509-013 not covered by any row`,
`T-R02G2505-011 not covered by any row`.
