# Quickstart: R03-G21-04 — verify the Phase Garden scene

Run from the repository root. Every command is a row of plan.md §Run-checks; the lead records each through
`python3 scripts/migration_ledger.py run-check R03-G21-04 <name> -- <argv>`.

## 1. The model (scratch, before any code)

```bash
python3 -I .autonomy/private/lead-scripts/g2104/run_all.py
shasum -a 256 .autonomy/private/lead-scripts/g2104/out.txt
# f9c805e4f47c943e26172f78ccd83deb3f31b0569db0de45d4adefa7f3003f10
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

Expected: `PROBE rows_sum vertices=1201391,918839,680367,514175`, `PROBE steps total=311 loop=311 flower=307 trail=311
verdict=193 other=0 …`, 342 PROBE lines in phase 2, five `PROBE scene-digest pg-0?1 <hex>` lines.

## 4. CI group mirror

Row 21 (group c filter). Above 432 s a recorded warning; above 459 s the move of research D9.

## 5. Simulators and stills (export outside ~/Documents)

Commit; replace the export with `git archive HEAD`; APFS-clone the ANGLE frameworks into it; export
`TEST_RUNNER_VC_WRITE_STILLS` as the export's `docs/apps/phase-garden/stills/ios27`; run rows 23 and 24 in parallel,
then 25 and 26; copy the PNGs into `docs/apps/phase-garden/stills/ios27` and `ios26`, write `SHA256SUMS`, run rows
27 … 29.

## 6. Reference, docs, scripts, close

Rows 33 (repository) and 34 (`<clone>`), 35, 36 … 38 one at a time, 39 (may be deferred), 40 … 50, then converge,
`planning_index.py build`, row 51 last.

## Measured values (filled at implement)

| Row | Value |
|---|---|
| `host-scene` | — |
| `ci-mirror-c` | — |
| `sim-27-x` / `sim-26-x` | — |
| `compile-time` | — |
