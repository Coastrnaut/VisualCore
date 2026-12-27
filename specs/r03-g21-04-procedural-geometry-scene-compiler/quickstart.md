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
python3 scripts/check_public_api.py          # +4 / −0 in docs/api/visualcore-public-api.txt (commit f622e65c3)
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

Row 21 (group c's committed filter, ci.yml:316, without `TimeLockLabyrinth` since `5063511ad`). Above 432 s a
recorded warning; above 459 s the move of research D9.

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

From the run-check records (2026-12-26; `elapsed_seconds`, each exit 0 unless noted; counts as logged). "after
<check>" marks a figure whose check has no record yet.

| Check | Measured |
|---|---|
| `host-shared` / `host-shared-r2` | 10.4 s / 11.1 s; 11 tests in 2 suites |
| `host-visualcore-scenes` | 45.2 s; 858 tests in 87 suites |
| `api` | "public declarations: 6560; undocumented: 0" |
| `type-check-scan-vc` | 17.4 s; no slow expression |
| `pt-unchanged` | 192.1 s; 34 tests in 3 suites (five pins unchanged) |
| `pt-forwards` / `documented-decls-pt` | 2 / 281 declarations, 0 undocumented |
| `reference-1` / `reference-2-x` | 36.5 s (3 of 3 steps) / 54.5 s (4 of 4 steps) |
| `probe` (phase 1) | 21.7 s; 1 test; 8 lines equal to the model |
| `build-scene-c` | 5.8 s (`build-scene` and `build-scene-b` failed, exit 1) |
| `host-scene` | `host-scene-b` 129.9 s, 37 tests in 2 suites (the first run, `host-scene`, failed, exit 1) |
| `host-scene-a2` | `host-scene-a2-b` 122.7 s, 37 tests in 2 suites (`host-scene-a2` failed, exit 1) |
| `host-scene-r2` / `pin-set` | 136.7 s, 38 tests in 3 suites / 10.6 s, 1 test |
| `probe-r2` (phase 2) | 128.4 s, 3 tests; 342 lines equal to `probe.txt`; `PROBE replay-all-ms` 12,557.5 |
| `host-core` | 40.5 s; 165 tests in 14 suites |
| Pinned scene digests | pg-001 `b978d477…`, pg-021 `df69d7b2…`, pg-041 `b0967088…`, pg-061 `4539316c…`, pg-081 `e1a38993…` (research D11) |
| CI group | c 455 s before the move; g 150 s after it |
| `build-experience` | 9.6 s |
| `sim-27-x` | 160.1 s; 38 tests in 3 suites and 3 in 1; five digests equal to the host |
| `stills-27-x` / `stills-copy-equal-27` | 21.9 s, 3 tests / worst 0/255 over 5 stills |
| `documented-decls` | 286 declarations, 0 undocumented |
| `type-check-scan-r2` | from removed module folders; no slow expression |
| `compile-time` (release, pg-096) | 12.390 ms (limit 50) |
| Scene digests and stills on iOS 26.5 | after X-R03-G21 |
