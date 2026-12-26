# Quickstart: R03-G21-04 — verify the Phase Garden scene

Run from the repository root. Every command is a row of plan.md §Run-checks; the lead records each through
`python3 scripts/migration_ledger.py run-check --gate R03-G21-04 --name <name> -- <argv>`.

## 1. The model (scratch, before any code)

```bash
python3 -I .autonomy/private/lead-scripts/g2104/run_all.py
shasum -a 256 .autonomy/private/lead-scripts/g2104/out.txt
# 010f56a3f4dad15253d8e8e81389b2264c55a3aca933a764ffea36a44be3e3f7
```

It stops on any failed reproduction (readout `790d7c7b…`, `4630d7a1…`; catalog `4bc24892…`); about 0.3 s. It also
writes `probe.txt`, the 342 lines the phase-2 probe must print (SHA-256
`13dd98039f5d9bc81722b36e5d4dcb46450a8fc052c0c3f65287dce96e0146be`).

## 2. The lifts and the forwarding

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests|SpokeLayoutTests|MeshDialMarkTests'
python3 scripts/check_public_api.py          # +4 / −0 in docs/api/visualcore-public-api.txt; +0 on the adopt branch
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests
```

## 3. The scene

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneProbeTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests \
    --skip PhaseGardenScenePinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests
```

Expected: five `PROBE scene-digest pg-0?1 <hex>` lines from the second command, and in phase 2 the 342 PROBE lines of
`probe.txt`, then `PROBE replay-all-ms <ms>`. The comparison is a shell step on the log of `probe-r2`; it prints
nothing when every line agrees:

```bash
grep -a '^PROBE ' .autonomy/logs/migration/R03-G21-04.probe-r2.log | grep -v '^PROBE replay-all-ms ' \
    | diff - .autonomy/private/lead-scripts/g2104/probe.txt
```

In phase 1 the 8 lines of `probe` equal the first 8 lines of that file. The rule kernel is unchanged:
`timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests` (row 48).

## 4. CI group mirror

Row 21 (group c filter). Above 432 s a recorded warning; above 459 s the move of research D9.

## 5. Simulator and stills (export outside ~/Documents)

Commit; replace the export with `git archive HEAD`; APFS-clone the ANGLE frameworks into it. Warm it up with the
export's `xcodebuild_package.py --action build-for-testing` (a shell step), then run row 23 with
`TEST_RUNNER_VC_WRITE_STILLS` unset. Export it as the absolute path of the export's
`docs/apps/phase-garden/stills/ios27` and run row 24. Copy the PNGs into `docs/apps/phase-garden/stills/ios27`, write
`SHA256SUMS`, check that its five values equal the `PROBE still` hashes of rows 23 and 24, and run row 25. iOS 26.5 is
X-R03-G21's.

## 6. Reference, docs, scripts, close

Rows 29 (repository) and 30 (`<clone>`) run right after the forwarding (lift branch only). At the end: 31, 32 … 34 one
at a time, 35 (may be deferred), 36 … 46, then converge, `planning_index.py build`, row 47 last.

## Measured values (filled at implement)

| Row | Value |
|---|---|
| `host-scene` | — |
| `ci-mirror-c` | — |
| `sim-27-x` | — |
| `compile-time` | — |
