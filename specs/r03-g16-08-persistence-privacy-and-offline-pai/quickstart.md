# Quickstart: R03-G16-08

All commands run from the repository root. Evidence runs go through `migration_ledger.py run-check` (plan,
"Run-checks").

```bash
# The planning model (about 1 second; prints 131 PROBE lines and rewrites probe.txt beside the script)
python3 -I -B <model>/run_all.py .

# The lifts and their adopter
swift test --package-path Packages/VisualCore --filter 'PlayRestoreCheckTests|PuzzleSavePartsTests'
swift test --package-path Packages/VisualCore \
  --filter 'PuzzleSessionTests|PuzzleCorePartsTests|PuzzleExperienceCoreTests'
swift test --package-path Packages/ExperiencesRound03 \
  --filter 'PolarWaveglass(PlayRestore|Play|Save|ExperienceCore)Tests'

# Color Vaults persistence
swift test --package-path Packages/ExperiencesRound03 --filter 'ColorVaults(Solutions|PlayRestore|PrivacyAudit)Tests'
swift test --package-path Packages/ExperiencesRound03 --filter 'ColorVaults(Save|ExperienceCore)Tests'

# Public API
python3 scripts/check_public_api.py
```

A filter that matches nothing exits 0, so read the number of tests in the output.

What to see:

- 14 lines `PROBE save-digest`, 14 lines `PROBE state-digest`, equal to data-model.md.
- `PROBE save-size` with the built save (model: 56,642 bytes) and the upper bound (model: 59,234), each at most 65,536.
- `PROBE completion solved=100 kept=100 replayed=100`.
- On iOS 27.2 four stills in two equal pairs under `docs/apps/color-vaults/stills-persistence/ios27/`.

Simulator tests run only from a `git archive` export outside the Documents folder. No device is used.
