# Quickstart: R03-G22-04 — verify the Moire Observatory scene

Run from the repository root. Row numbers are those of plan.md §Run-checks; the lead records each row through
`python3 scripts/migration_ledger.py run-check --gate R03-G22-04 --name <name> -- <argv>`.

## 1. The model

```bash
python3 -I -B .autonomy/private/lead-scripts/g2204/run_all.py
```

Expected last lines, after about 20 s:

```text
probe lines 354, SHA-256 29ae04731107f0055b7eae352e2c298c1396d50f436cf92a42f37438b1130ed4
PASS 80 FAIL 0 DIFF 15
```

Without `--write` nothing is stored; with it `out.txt` and `probe.txt` beside the script are replaced. The 15 DIFF
lines are the figures of research §2.

## 2. The star outline and its callers

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter MeshOutlineStarTests
python3 scripts/check_public_api.py --update
python3 scripts/check_public_api.py
git diff --numstat c74441056 -- docs/api/visualcore-public-api.txt
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardSceneTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests
```

Expected: the last API command prints 1 added and 0 removed; both games pass with unedited pins. Then row 14, the
clone's refresh, rows 14a and 14b (no output means equal) and row 15. Then the pre-push scan and the first push.

## 3. The scene

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneProbeTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests \
    --skip MoireObservatoryScenePinSetTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySceneTests
```

The first command runs twice: before the compiler exists (row 19, 8 lines) and after the pins (row 24, 354 lines). The
second prints five lines `PROBE scene-digest mo-0?1 <hex>`. They are pinned after two agreeing runs with
exit 0. Compare the probe with the model in a shell step; no output means equal:

```bash
grep -a '^PROBE ' .autonomy/logs/migration/R03-G22-04.probe-r2.log \
    | grep -v -e '^PROBE compile-ms ' -e '^PROBE scene-digest ' | sort > <scratch>/swift-probe.txt
sort .autonomy/private/lead-scripts/g2204/probe.txt | diff <scratch>/swift-probe.txt -
```

## 4. CI group

After the experience is committed, row 27 with the filter that ci.yml holds at that moment. Above 432 s: a recorded
warning. Above 459 s: the move to group h with rows F1 and F2. Nothing is pushed yet.

## 5. Simulator and stills

Export the commit, clone the ANGLE frameworks, warm up. Only when that exits 0: `python3 scripts/prepush_scan.py`, read
it, push. Then rows 28a, 29, 30 and 31 (plan §Simulator route). Look at the
stills for the three points of the pre-mortem. iOS 26.5 is X-R03-G22's.

## 6. Close

Rows 32 … 51, converge until nothing is appended, `python3 scripts/planning_index.py build`, row 52 last, seal, and
record after R03-G22-03 is recorded.

## Measured values (filled at implement)

| Value | Result |
|---|---|
| Scene digests mo-001, mo-021, mo-041, mo-061, mo-081 | `1341ed16…`, `9065bf95…`, `7b2ac1d4…`, `0cd6628b…`, `e93f2801…`; equal in `host-scene`, `host-scene-a2`, `host-scene-r2` |
| Tests in the scene suites, seconds | 40 tests in 2 suites, 120.9 s; with the pins 41 tests in 3 suites, 114.0 s |
| Probe lines equal to the model | 354 of 354 on macOS (`probe-r2`) and on iOS 27.2 (`sim-27-x`) |
| Group g, seconds | 277.5 (38, 165, 41 and 175 tests); no move |
| Digests on iOS 27.2 | equal the five pins; 41 scene and 4 still tests |
| Coverage of the stills (outline; `PROBE still-coverage`), pixels that change without a kind (`still-without`) | drawn 100 %, stray 0 % in all five; `grating` 463 … 869 (mo-081: see the log), least 18 (`stars` at mo-081) |
| Public declarations | 289, 0 undocumented |
| Compile time of mo-082's target and the records digest, release | 21.609 ms (limit read against: 50 ms; estimate 15 ms); the records digest holds in release |
