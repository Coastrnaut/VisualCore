# Quickstart: R02-G22-09

R02-G22-08 is recorded (`python3 scripts/migration_ledger.py status`).

```bash
swift test --package-path Packages/ExperiencesRound02 --filter 'MyceliumArchitectSchemaExampleTests|MyceliumArchitectIdentifierTests'
```

```bash
python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package \
  --destination sim-27.2 --action test --only-testing MyceliumArchitectExperienceTests
```

```bash
grep -n '"e4"' scripts/release_check.py && xcodegen generate --spec project.yml
```

```bash
python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27 app-ui-ios27-e4
```

```bash
python3 scripts/release_check.py --only app-release-build app-release-symbols
```

```bash
python3 scripts/mycelium_architect_regression.py
```

Expected: every command exits 0 (the grep finds exactly the one new `"e4"` entry); the interface tests win level 1,
keep progress over a relaunch and replay the win.
