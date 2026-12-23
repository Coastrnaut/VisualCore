# Quickstart: R03-G19-01 validation

1. Shared pieces: `swift test --package-path Packages/VisualCore --filter 'ShuttleStepTests|BodyContactTests'` —
   `ShuttleStep` refuses bad amplitudes, offsets and outward directions, steps an exact triangle wave (period 4A from
   any start) and never leaves −A … +A; `BodyContact.first` finds shared positions and swaps in pair order and
   ignores a `previous` of another count.
2. Game kernel: `swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests` — ten
   fixed levels round-trip with their pinned fingerprints, at least one refusal per reason code, pendulum ids, the
   action script, runs and judgements against the independent evaluation, undo and restart, certification of
   `r03-g19-fx-small` (4,096 schedules, one synced, shortest 3 edits by 6 sequences), the constraint form against brute
   force and `ProductSearch`, and the three counterexamples reported exactly as the spec writes them.
3. Simulators (after the owner's Developer Tools step): `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing PendulumTimeglassCoreTests` and the same with `sim-26.5`: the pins equal the host's.
4. API: `python3 scripts/check_public_api.py` passes after `--update` with only the `ShuttleStep` and `BodyContact`
   lines added.
