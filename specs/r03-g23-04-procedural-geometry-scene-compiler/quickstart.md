# Quickstart: R03-G23-04 — verify the Aurora Geode scene

Run from the repository root. Every command is a row of plan.md §Run-checks; the lead records each one through
`python3 scripts/migration_ledger.py run-check --gate R03-G23-04 --name <name> -- <argv>`.

## 1. The model (scratch, before any code)

`<scratch>` is any folder outside the repository. A run in place would rewrite the stored outputs.

```bash
cp -R .autonomy/private/lead-scripts/g2304 <scratch>/g2304
python3 -I -B <scratch>/g2304/run_all.py
shasum -a 256 <scratch>/g2304/out.txt <scratch>/g2304/probe.txt
# 32f34b407d8f9007beb610780080a332346c82aa6dab4d5724726411f0c62cc5  out.txt
# 04f7d115af2a4c421bb7db7c533ab189ea1bb36c61ed54524022f05b1256d60e  probe.txt
```

About 5 s; it ends with `RESULT 89 passed, 0 failed, 3 spec figures differ` and exits 1 on any failure. It stops
before predicting if a committed pin does not reproduce.

## 2. Phase 1: pieces and rules bound

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneProbeTests
```

The 8 `PROBE piece` and `PROBE rules_bound` lines equal the first 8 lines of `probe.txt`.

## 3. The scene

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests \
    --skip AuroraGeodeScenePinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests
```

The first command prints five `PROBE scene-digest ag-0?1 <hex>` lines. Run it twice; write the pins only when both runs
exit 0 and agree. Read the number of tests in each log (37, 38 and 176; a filter that matches nothing also exits 0).
Then `probe-r2`, and compare its log with the model (nothing is printed when all 341 lines agree):

```bash
grep -a '^PROBE ' .autonomy/logs/migration/R03-G23-04.probe-r2.log | grep -v '^PROBE replay-ms ' \
    | diff - .autonomy/private/lead-scripts/g2304/probe.txt
```

## 4. No shared change

```bash
git diff --exit-code --stat '<scene commit>^' '<scene commit>' -- \
    Packages/VisualCore Packages/VisualCoreRendering docs/api
python3 scripts/check_public_api.py
```

The same `git diff` for the experience commit and for every later code commit of this gate. A diff over a range of
commits is not used: other gates change these folders at the same time.

## 5. CI mirror

Row 17 with group a's filter as it stands in `.github/workflows/ci.yml`. At most 432 s: continue. Above it, or stopped
at 540 s: run `ci-mirror-h` and `ci-mirror-a-r2`, make the edit of plan.md §CI (with its rule above 459 s) and commit
it. Nothing is pushed yet.

## 6. Simulator and stills

Commit; replace the export with `git archive HEAD`; APFS-clone the ANGLE frameworks into it; warm it up with
`--action build-for-testing`. Only when that exits 0: `python3 scripts/prepush_scan.py`, read it, first push. Run
`sim-27` with `TEST_RUNNER_VC_WRITE_STILLS` unset. Export the variable in the shell as
the absolute path of the export's `docs/apps/aurora-geode/stills/ios27` and run `stills-27`. Then:

```bash
cd docs/apps/aurora-geode/stills/ios27 && shasum -a 256 *.png > SHA256SUMS && cd -
python3 scripts/compare_stills.py --a docs/apps/aurora-geode/stills/ios27 \
    --b <export>/docs/apps/aurora-geode/stills/ios27 --limit 0
```

The five sums equal the `PROBE still` hashes of `sim-27` and `stills-27`; their
`PROBE still-coverage` lines give the coverage. Look at the five pictures: a ring on the bed,
a curtain at every lit band, a corner bead at every spill. Do not look for every badge: 13 of 47 are more than half
hidden behind lit curtains, at least one in each still, and that is no fault of this gate (plan R1, R03-G23-05). No
still shows the dark frame or the stray diamond, since all five scenes are solved.

## 7. Close

Rows 21 … 26, script tests one at a time, `ci-read`, converge until nothing is appended, `ag-core-unchanged-r2`,
`planning_index.py build`, `catalog` last, seal, record.

## Measured values (filled at implement)

| Check | Value |
|---|---|
| `probe` (phase 1), `probe-r2`, `PROBE replay-ms` | 8 and then 341 lines equal the model's `probe.txt`; 17,943.5 ms for the replay in debug |
| `host-scene`, `host-scene-a2`, `host-scene-r2`, `pin-set` | exit 0 with 37, 37, 38 (`host-scene-r3`) and 1 tests, 72 … 75 s; `host-scene-r2` exit 1 (amendment A3) |
| Scene digests ag-001, ag-021, ag-041, ag-061, ag-081 (debug) | `74abd9b3…`, `6da781a5…`, `c69a0b48…`, `435a7047…`, `924c564b…`; equal on macOS and iOS 27.2 |
| Every part closed by the shared validation | yes: all parts of the 800 focus and 20 fixture scenes, `host-scene` |
| `host-core` | exit 0, 176 tests in 15 suites |
| Group a; group h and group a after a move | a 455 s; after the move h 132 s and a 337 s |
| `sim-27`, `stills-27`; still hashes and coverage | `sim-27` exit 65 (A1); `sim-27-r2` and `stills-27` exit 0: 38 + 3 tests, 100 % drawn, 0 % stray; hashes in `SHA256SUMS` |
| `documented-decls` (expected 271) | 271, 0 undocumented |
| Slow expressions | none; `type-check-scan-r2` compiled every file again |
| Compile time of ag-077's target on tier 0, records digest (release) | 17.0 ms; `d94f22a1…` holds in release |
| iOS 26.5 digests and stills, runtime comparison | after X-R03-G23 |
