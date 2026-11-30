# Quickstart: R02-G25-09

R02-G25-08 is recorded (`python3 scripts/migration_ledger.py status`).

```bash
swift test --package-path Packages/ExperiencesRound02 \
  --filter 'StarlightSurveyorsSchemaExampleTests|StarlightSurveyorsIdentifierTests'
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package \
  --destination sim-27.2 --action test --only-testing StarlightSurveyorsExperienceTests
```

```bash
grep -n '"h4"' scripts/release_check.py && xcodegen generate --spec project.yml
```

```bash
python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27
```

```bash
python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-h4
```

```bash
python3 scripts/release_check.py --only app-release-build app-release-symbols
```

```bash
python3 scripts/starlight_surveyors_regression.py
```

```bash
python3 scripts/test_scripts.py
```

Expected: every command exits 0 (the grep finds the new `"h4"` entry in `UI_CHUNKS` and in `SERIAL_CHUNKS`); the
interface tests win level 1 with three stars, keep progress over a relaunch and replay the win to "Step 5 of 5"; the
app unit tests restore both examples to their pinned digests and find the candidate unavailable without
`-vcCandidates`; the symbol check finds no `StarlightSurveyorsGolden` or `acceptanceScenarios`; the regression prints
`starlight-surveyors-regression: PASS` for all 100 levels.
