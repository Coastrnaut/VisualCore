# Quickstart: R03-G21-04 — verify the Phase Garden scene

Run from the repository root. Every command is a row of plan.md §Run-checks; the lead records each through
`python3 scripts/migration_ledger.py run-check --gate R03-G21-04 --name <name> -- <argv>`.

## 1. The model (scratch, before any code)

```bash
python3 -I .autonomy/private/lead-scripts/g2104/run_all.py
shasum -a 256 .autonomy/private/lead-scripts/g2104/out.txt
# 5b3fc9eb6da60f18db5615c324b0f3dfad8ee581a2d1714750fb0d9a8b4867bc
```

It stops on any failed reproduction (readout `790d7c7b…`, `4630d7a1…`; catalog `4bc24892…`); about 0.3 s.

## 2. The lifts and the forwarding

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests|SpokeLayoutTests|MeshDialMarkTests'
python3 scripts/check_public_api.py                       # +4 / −0 in docs/api/visualcore-public-api.txt
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests
```

## 3. The scene

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneProbeTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests \
    --skip PhaseGardenScenePinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenSceneTests
```

Expected: `PROBE rows_sum vertices=1201391,941759,680367,529455`, `PROBE steps total=311 loop=311 flower=307 trail=311
verdict=193 other=0 …`, 342 PROBE lines in phase 2, five `PROBE scene-digest pg-0?1 <hex>` lines.

## 4. CI group mirror

Row 21 (group c filter). Above 432 s a recorded warning; above 459 s the move of research D9.

## 5. Simulator and stills (export outside ~/Documents)

Commit; replace the export with `git archive HEAD`; APFS-clone the ANGLE frameworks into it. Run row 23 with
`TEST_RUNNER_VC_WRITE_STILLS` unset. Export it as the absolute path of the export's
`docs/apps/phase-garden/stills/ios27` and run row 24. Copy the PNGs into `docs/apps/phase-garden/stills/ios27`, write
`SHA256SUMS`, check that its five values equal the `PROBE still` hashes of rows 23 and 24, and run row 25. iOS 26.5 is
X-R03-G21's.

## 6. Reference, docs, scripts, close

Rows 29 (repository) and 30 (`<clone>`), 31, 32 … 34 one at a time, 35 (may be deferred), 36 … 46, then converge,
`planning_index.py build`, row 47 last.

## Measured values (filled at implement)

| Row | Value |
|---|---|
| `host-scene` | — |
| `ci-mirror-c` | — |
| `sim-27-x` | — |
| `compile-time` | — |
