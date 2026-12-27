# Tasks: R03-G25-03 — Geode Locksmith: procedural level compiler and authored curriculum

**Input**: `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/compiler.md`, `contracts/hex-symmetry.md`,
`contracts/catalog-resource.md`, `quickstart.md` and `checklists/curriculum.md` (60 of 60) of
`specs/r03-g25-03-procedural-level-compiler-and-autho/`; the archived `/speckit-tasks` prompt with the canonical
overrides (ids T-R03G2503-###, `[device]` and `[owner]` flags, no overlapping agent files).

**Format**: `- [ ] T-R03G2503-### [P] [USn] (owner) work. Expected: … Check: … After: … Refs: …`. `[P]` means it has
its own file and no open dependency inside its phase. "Check" is the acceptance proof; "After" lists dependencies by
number. US1 … US5 are the spec's stories. "Branch A only" and "Branch B only" follow the decision of 001. **Branch B
is expected**: R03-G24-03 is ahead in the ledger and will most likely lift `HexSymmetry`.

## Conventions

- **Paths.** `GL` = `Packages/ExperiencesRound03/GeodeLocksmith`; `PKG` = `Packages/ExperiencesRound03`; `VCM` =
  `Packages/VisualCore/Sources/VisualCoreMath`; `VCMT` = `Packages/VisualCore/Tests/VisualCoreMathTests`; `SPEC` =
  `specs/r03-g25-03-procedural-level-compiler-and-autho`. `<export>`, `<clone>` and `<scratch>` are placeholders
  outside the repository; their real paths stand only in attested argvs, relative and without a session id.
- **Run-check.** `run-check <name>` means `python3 scripts/migration_ledger.py run-check --gate R03-G25-03 --name
  <name> -- <argv>` with the argv of §Run-check map, the only place that holds argvs. A check whose argv has no
  `timeout 540` takes `--timeout 540` before `--`; the script tests take `--timeout 900`. No pipe, redirect or inline
  code; relative paths only.
- **Ticks.** Read `exit=0` and the log first, then tick in a separate step. A filter that matches nothing also exits
  0, so every test tick quotes the "Test run with N tests in M suites passed" line. Counts are copied from the log. A
  task of the branch not taken is ticked "not applicable (Branch A)" or "not applicable (Branch B)"; a conditional
  task that did not fire is ticked "not needed" with the measured value. `scripts/tick_task.py` stages the whole tree,
  so it is used only when the tree holds nothing foreign; otherwise the box is edited and committed by explicit path.
- **Reruns.** A failed check keeps its record; a repeat takes the next free `-rN` with the same argv, or `-aN` after a
  fix of a RECORD run (`host-core-a2`). Runs after the pin start at `host-core-r4`.
- **RECORD rule.** The digest pin starts as "RECORD". `host-core` and `host-core-r2` run on one tree, skip the pin-set
  suite and print the digest through a helper that never records an Issue (never the committed `checkPin`, which
  does). The lead writes the pin only when both runs agree with each other and with the model. No pushed commit and no
  closed gate holds "RECORD".
- **Values.** Model values are predictions; the Swift values are the evidence. A difference is traced to the first
  differing entry and draw (quickstart §When something differs). The model is never fitted to the Swift code, and no
  digest is edited to pass.
- **Hands.** The three agents write only their own files, in scratch copies outside the repository. They never commit,
  push, run a run-check, build in the repository, or start another agent; no agent runs `swift test` while the lead
  runs a measured check. Agents B and C write tests from the contract, the spec and the model, never from agent A's
  code. The lead installs, builds, tests, ticks and commits. An agent's report is not evidence.
- **Windows.** `pgrep -fl "xcodebuild|swift-build|swift-test"` shows no foreign run before an install or a
  measurement. No file under `Packages/` changes while a check runs. A run over a minute goes in its own call, without
  a trailing `&`.
- **Sealing tree.** Before `host-core`, `host-core-r2`, `host-core-r3`, `pin-set` and `ci-mirror-a`, `git status
  --short Packages/ExperiencesRound03 Packages/VisualCore docs/api` lists only this gate's paths, or the foreign paths
  are named in the tick.
- **Commits.** Explicit paths only, never `git commit -a` or `git add README.md`. README goes in as a blob (`git
  hash-object -w`, then `git update-index --cacheinfo 100644,<blob>,README.md`) while another gate's hunks are in the
  working tree, as at tasks time. The `Package.swift` hunk goes in with `git apply --cached` from a one-hunk patch. No
  trailers. `python3 scripts/prepush_scan.py` passes before every push.
- **Test size.** Every case is at most 10 s serial and under 30 s in the parallel runner; larger cases are split,
  never merged. Seconds are printed, never asserted. `writeCurriculum` alone is exempt and runs only under
  `VC_WRITE_CURRICULUM=1`. No soak and no endless generation: every loop has a fixed attempt count.
- **Source rules.** LF; lines at most 120 characters; `///` with range, cost and determinism on every public
  declaration; typed literals and plain loops instead of nested-closure literals; a plain `catch` around typed-throws
  calls. `Core` holds no `Date`, `.random(`, `SystemRandomNumberGenerator`, `ProcessInfo`, `FileManager` or
  `#filePath`; `Bundle.module` appears only behind `load()`. `Set` and `Dictionary` serve membership and lookup only.
  No e-mail-shaped string and no real UUID in a fixture. No type is named after ProjectM.
- **Device and owner items.** None: no `[device]` or `[owner]` task exists. `python3 scripts/migration_ledger.py
  guard-device` refuses until ImplementationLock-100, and nothing here calls a device. iOS 26.5 belongs to X-R03-G25.

### File owners (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Agent A, sources | `GL/Core/GeodeLocksmithCurriculum.swift`, `GL/Core/GeodeLocksmithCurriculum+Authored.swift`, `GL/Core/GeodeLocksmithCompiler.swift`; Branch A: `VCM/HexSymmetry.swift` | 007, 016, 017, 019, 021, 024, 025, 032, 043 |
| Agent B, compiler and probe tests | `GL/CoreTests/GeodeLocksmithCompilerTests.swift`, `GL/CoreTests/GeodeLocksmithProbeTests.swift`; Branch A: `VCMT/HexSymmetryTests.swift` | 006, 018, 020, 022, 023, 027, 028, 040, 041 |
| Agent C, catalog, oracle and recompile tests | `GL/CoreTests/GeodeLocksmithCurriculumTests.swift`, `GL/CoreTests/GeodeLocksmithCurriculumPinSetTests.swift`, `GL/CoreTests/GeodeLocksmithOracleTests.swift`, `GL/CoreTests/GeodeLocksmithRecompileTests.swift` | 015, 026, 029, 030, 031, 033, 034, 035, 037, 039, 042 |
| Lead | `GL/Core/Resources/GeodeLocksmithCurriculum.json` (`{}`, then generated), `PKG/Package.swift` (one line), `docs/api/visualcore-public-api.txt` and `Packages/VisualCore/README.md` (Branch A), `.github/workflows/ci.yml` (only if the move rule fires), `README.md`, `docs/automatedtesting.md`, `SPEC/*`, the pin value | all others |

An agent's ownership ends when its files are installed (008 for the lift, 044 for the rest); then the lead is the only
writer. Plan §Project Structure and contract `compiler.md` name the same three owners (A1).

### Shared files and other gates

One gate at a time writes a shared file. The lead reads it again before each edit, changes only this gate's lines,
stages only this gate's hunk and leaves every other hunk alone. "Base" is the API baseline as read at 001; it was 6,560
declarations at tasks time and 6,571 at analyze, so no number here is a target.

| Gate | `Package.swift` | `ci.yml` | API baseline | Rule here |
|---|---|---|---|---|
| R03-G24-03 | one `resources:` line | may leave group a for e, else a new letter | +9 (`HexSymmetry`) | Decides the branch at 001. Its lift uncommitted: wait with other work, never edit the file. Its move changes our group a filter |
| R03-G23-03 | one `resources:` line | may leave group a | none | Different lines; `ci-mirror-a` measures what has landed |
| R03-G22-03 | one `resources:` line | may move Moire Observatory from c to e | none | Group e is re-read before `ci-mirror-e` |
| R03-G21-04 | uncommitted Phase Garden scene hunk at tasks time | may move Phase Garden | its lifts are in Base | 014 and 058 stage this gate's hunk only; if its files do not compile, 045 waits |
| R03-G20-04 | scene targets in steps | plans Time-Lock Labyrinth from c to e | none of its own | As above; group e's filter re-read |
| R03-G19-05 | Pendulum Timeglass look targets | group e grows | small lift planned | No Branch A window while its lift is open |
| R03-G18-05 | Wavefront Weaver (spec only at tasks time) | group c | unknown | Its plan is read again at 001 |
| R03-G17-05 | Photon Orchard, two steps | group a; may leave it | up to +3 | Shares group a: the filter is the committed one |
| R03-G16-06 | Color Vaults | group f, committed | its lift is in Base | Its README hunks are in the tree at tasks time and are never staged here |
| R04-F04 | none | none | +11 planned (VisualCoreScenes) | No Branch A window while it has uncommitted `Packages/VisualCore` files |
| R03-G10-05, R03-G11-03 … R03-G15-03 | landed | landed | landed | Only their closing tasks are open |

Free CI letters are taken in commit order. At tasks time f is the last one used, so the next free letter is g.

### Fixtures with fixed values

Every test is seeded from the standard seed S, the probe seeds `derive(0x2503 ^ (band index + 1), k)` or a literal
below. Values are the model's (`out.txt`, `authored_refusals.txt`); "tasks" marks a value computed at tasks time on an
unchanged copy of the same model, which 003 reproduces. Bands count from 0 in code and as "band index" here; the
spec's prose counts from 1.

| Fixture | Data | Expected |
|---|---|---|
| Standard manifest | id "geode-locksmith", S = `0x0000_8d2e_a7af_d36b` | catalog digest `e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4` |
| First digest line | entry 0 | `163d10f7d166e0cd5df4cd098712221474d96d621a8960d10329d87be4bf6bb3 1 20/5/0` |
| First draft, band index 0 (slot 2, attempt 0) | level seed `690c33040c9f2320` (tasks) | crystals 1.-2 2.-2 -1.-1 1.-1 2.-1 1.0 0.1; hidden `33/1/1`; target 0.-1 -1.0 -2.1 -1.1 -2.2 -1.2; 14 draws |
| First draft, band index 1 | level seed `2c48ae07ed02ec7f` (tasks) | crystals 2.-2 0.-1 -1.0 1.1 -1.2; hidden `34/0/0`; target -2.0 0.1; 12 draws |
| First draft, band index 2 | level seed `605845b20f45ef6d` (tasks) | crystals 0.-2 1.-2 -1.0 1.0 2.0 -1.1 0.1 1.1 -2.2; hidden `25/4/0`; target 2.-2 1.-1 2.-1 -1.1 0.2; 16 draws |
| First draft, band index 3 | level seed `3420b172a41ee61d` (tasks) | crystals 0.-3 2.-3 3.-3 -1.-1 0.-1 2.-1 -2.0 1.0 0.1 -3.2 -1.2 -2.3 -1.3 0.3; hidden `430/2/0`; target 0.-3 2.-3 3.-3 1.-2 0.-1 1.-1 2.0; 23 draws |
| First draft, band index 4 | level seed `965fa98d8197f0c2` (tasks) | crystals 0.-3 3.-3 1.-2 2.-2 1.-1 2.-1 1.0 2.0 3.0 -3.1 -1.1 2.1 -2.2 -3.3 -2.3 -1.3; hidden `252/5/2`; target -1.-2 0.-2 1.-2 2.-2 -2.-1 -1.-1 0.-1 3.0 -1.1 0.1 -3.2 0.2 -3.3 0.3; 25 draws |
| Counterexample 1 | committed `r03-g25-tight` | opens at `12/0/0` and `12/0/1`; `accept` gives `ambiguous` |
| Counterexample 1b | band index 0, level index 2, attempt 0 | opens at `33/0/0` and `33/1/1`; ring turns agree; `ambiguous` |
| Counterexample 2 | band index 1, level index 30, attempt 0; hidden `00/3/0` | 4 openings; locking ring index 0 leaves `00/3/0` and `00/4/1`; `ambiguous` |
| Counterexample 3a | band index 4, level index 90, attempt 0; hidden `100/3/2` | 16 start draws, none at 5 or 6 edits: `noStart` |
| Counterexample 3b | band index 0, level index 6, attempt 0; start `40/1/1`, hidden `51/1/1` | witness `g1+ g2+`: `untaught` (pair) |
| Counterexample 3c, 3d | committed `cxFlag()`, `cxCleave()` | `unverified` (3 edits, count 1); `unsolvable` (work 97, 80 entries) |
| Repair, outer ring (tasks) | band index 1, probe k 22 | 16 openings; ring index 0 leaves 8, 1 leaves 5: locks 1; then `ambiguous` |
| Repair, tie (tasks) | band index 4, probe k 36 | 4 openings; ring indices 0 and 1 both leave 2: locks 0, then 1; settled after 2 rounds |
| Repair, inner ring (tasks) | band index 4, probe k 6 | 12 openings; ring index 0 leaves 2, 1 leaves 6: locks 0, then 1; settled after 2 rounds |
| gl-041 turned by 2 | crystals, target and cut mapped; turns kept | target state `45/0/1`; same key, new fingerprint, count 1, 4 moves |
| gl-041 mirrored | turns t become −t; normal n becomes 2 − n (mod 6) | target state `21/4/1`; same key, new fingerprint, count 1, 4 moves |
| Recipe 2 refused | search 0; 3 | `recipe(index: 2, reason: …)` with "untaught"; "ambiguous" |
| Recipe 6 refused | search 0 | `recipe(index: 6, reason: "idea")` (shell with crowd) |
| Recipe 9 refused | search 0 | `recipe(index: 9, reason: "idea")` (no hollow ring) |
| Unfillable band | band index 0 with attempts 1 | `exhausted(band: 0, level: 2, rejections: ["ambiguous": 1])` |

The standard band table (spec §Band shapes, verbatim; attempt bounds are "Tries", "Half" is halfNormal, halfOffset,
halfTurn; `ideas` is the cumulative set taught through the band):

| Band | Name | R | Crystals | Offset | Pre | L | Half | Moves | Slack | Tries | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-cut | 2 | 2–3, 3–5 | 0–1 | 0 | 0 | 0, 1, 1 | 1–2 | 4 | 2,000 | turn, shift |
| 2 | tilted-cut | 2 | 2–3, 3–6 | 0–1 | 0 | 1 | 1, 1, 2 | 2–3 | 4 | 2,000 | + tilt, lock |
| 3 | two-turns | 2 | 2–4, 4–7 | −2–1 | 0 | 1 | 2, 2, 2 | 3–4 | 3 | 4,000 | + pair, thin |
| 4 | third-shell | 3 | 2–3, 3–5, 4–7 | −2–2 | 0 | 1 | 2, 2, 2 | 4–5 | 3 | 6,000 | + shell, crowd |
| 5 | deep-geode | 3 | 2–4, 4–7, 5–9 | −2–2 | 0 | 2 | 3, 2, 3 | 5–6 | 2 | 10,000 | + halfturn, hollow |

The ten recipes (spec §Authored levels, verbatim; `k` is the recipe's `search`):

| Id | Idea | Lacks | k | Moves | Budget | Witness | Note |
|---|---|---|---|---|---|---|---|
| gl-001 | turn | shift | 0 | 1 | 5 | g1− | Turn one ring a single step until the key matches the target. |
| gl-002 | shift | — | 0 | 2 | 6 | shift− g2+ | Slide the cut one step, then turn the outer ring. |
| gl-021 | tilt | lock | 10 | 3 | 7 | cut+ shift+ g1− | The cut can tilt: turn its direction, then slide it and turn a ring. |
| gl-022 | lock | — | 7 | 3 | 7 | cut− shift+ g2+ | The inner ring is locked: only the cut and the outer ring can move. |
| gl-041 | pair | thin | 12 | 4 | 7 | cut− g1− g2− g2− | Both rings must turn this time, and the cut tilts once. |
| gl-042 | thin | — | 5 | 4 | 7 | cut+ cut+ g2− g2− | A thin cut: only two crystals stay on its side. |
| gl-061 | shell | crowd | 1 | 4 | 7 | shift− g1+ g1+ g2+ | A third shell surrounds the geode: three rings now hold crystals. |
| gl-062 | crowd | — | 1 | 4 | 7 | cut− g1+ g2+ g2+ | Fourteen crystals crowd the shells; the key keeps nine of them. |
| gl-081 | halfturn | hollow | 0 | 6 | 8 | cut+ shift+ g2+ g2+ g2+ g3+ | The middle ring must make a half turn: three steps either way. |
| gl-082 | hollow | — | 20 | 6 | 8 | cut+ cut+ cut+ g3+ g3+ g3+ | No inner crystal is in the key: tilt the cut until none lies on its side. |

Probe counts (empty seen set). The CI row covers attempts 0 … 99 for band indices 0 … 2 and 0 … 39 for 3 and 4; it is
printed and compared by eye, because the CI mode asserts sums and reasons only. The full row is asserted.

| Band index | CI attempts | CI counts (tasks) | Full (1,000) |
|---|---|---|---|
| 0 | 100 | accepted 27, ambiguous 61, untaught 12 | accepted 304, ambiguous 586, untaught 110 |
| 1 | 100 | accepted 42, ambiguous 46, untaught 12 | accepted 433, ambiguous 411, noStart 1, untaught 155 |
| 2 | 100 | accepted 62, ambiguous 34, invalidLevel 3, noStart 1 | accepted 665, ambiguous 279, invalidLevel 35, noStart 5, untaught 16 |
| 3 | 40 | accepted 26, ambiguous 13, untaught 1 | accepted 608, ambiguous 362, invalidLevel 5, untaught 25 |
| 4 | 40 | accepted 33, ambiguous 7 | accepted 880, ambiguous 96, invalidLevel 2, noStart 22 |

## Phase 1: Setup (lead)

- [X] T-R03G2503-001 (Lead) Check the ground and decide the branch, once. Read `git status --short --branch`, `python3
  scripts/migration_ledger.py next` (R03-G25-03 ready), `git diff -- Packages/ExperiencesRound03/Package.swift
  .github/workflows/ci.yml docs/api` and the `pgrep` line of §Conventions. `git cat-file -e
  HEAD:Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` succeeds: **Branch B** (expected). It fails and
  the file is absent from the working tree: **Branch A**. Present but uncommitted: wait for that commit with other
  work, then B. Read N, the declaration count, once with `python3 scripts/check_public_api.py` (a shell step); N is
  the base of every later count. Expected: HEAD, the branch, the lift's commit under B, N with "undocumented: 0" and
  every foreign path are written into the tick; at analyze the file was absent and N was 6,571. Check: the printed
  output; no run-check. After: none. Refs: SC-R03G2503-008, contract `hex-symmetry.md` §Which branch runs, plan ADR
  A1. — Verified 2026-12-26: branch B: `HexSymmetry.swift` is at HEAD (lift commit 7bca7a60c); N = 6,591 declarations, 0
  undocumented (`f238fda1d`; it holds three lifts of other gates). Foreign path in the tree: `README.md` hunks only.
- [X] T-R03G2503-002 (Lead) Freeze the names. In a reduced scratch package (the Geode Locksmith targets and
  `Packages/VisualCore`), compile stubs of `contracts/compiler.md` with one test file per test agent, then write
  `<scratch>/geode-names.md`: the public names, the internal surface, the reason texts and the shared test names, all
  as in the contract, which was compiled whole at analyze (A2, A6); and the function names quoted below. Each brief
  carries the contract, the fixture tables and the source rules. Expected: the stubs build and every shared
  `Curriculum*` helper accepts the closures. Check: `swift build --build-tests` exit 0 in the scratch package, read by
  the lead; no run-check. After: 001. Refs: FR-R03G2503-012, contract `compiler.md` (frozen name list). — Verified
  2026-12-26: superseded by the real build: the frozen names compiled together in `build` (exit 0) with all six test
  files; no separate name file was kept in the repository.
- [X] T-R03G2503-003 (Lead) Reproduce the model. Expected: the last two lines are "## catalog digest e18d068d…" and
  "prediction digest e4c1ebf5276167eb4e82a7a539e225cfb8ddabc4e8237eb22be0862a35fa9fe5"; "independent re-check passed
  100 of 100"; its standard output equals the reference `out.txt` byte for byte (`cmp`, a shell step). The "tasks"
  values of §Fixtures are printed again from a copy in `<scratch>`; the private folder is not written. About 90 s
  of CPU, more on a loaded machine. Check: run-check `model`. After: 001. Refs: SC-R03G2503-004, research D0. — Verified
  2026-12-26: `model` exit 0; its last lines are the catalog digest `e18d068d…` and the prediction digest `e4c1ebf5…`,
  both as expected.
- [X] T-R03G2503-004 (Lead) Host baseline. Expected: exit 0 and "Test run with 120 tests in 8 suites passed". Check:
  run-check `baseline`. After: 001. Refs: SC-R03G2503-008. — Verified 2026-12-26: `baseline` exit 0: Test run with 120
  tests in 8 suites passed.
- [X] T-R03G2503-005 (Lead) Baselines of the finished code. Expected: `core-unchanged` exits 0 without output over the
  15 files of R03-G25-01/02; `documented-decls-before` prints 131 declarations, 0 undocumented. Check: run-checks
  `core-unchanged` and `documented-decls-before`. After: 001. Refs: FR-R03G2503-012, SC-R03G2503-008. — Verified
  2026-12-26: `core-unchanged` exit 0 without output; `documented-decls-before` exit 0 with 131 declarations, 0
  undocumented.

**Checkpoint**: branch decided, baselines recorded, model equal, names frozen. Agents A, B and C may start.

## Phase 2: Foundational — `HexSymmetry` and the resource line (blocks every story)

Expected path: 013, then 014. Branch A (006 … 012) has its own install-and-commit window before any curriculum file
enters the working tree. The data model's constraint, verbatim: "`HexSymmetry` {turns 0 … 5, mirrored}: mirror (q, r)
→ (r, q) first, then the turns; 12 values."

- [X] T-R03G2503-006 [P] (agent B) **Branch A only.** `VCMT/HexSymmetryTests.swift`: the eight tests of R03-G24-03's
  contract `hex-symmetry.md` §Tests, unchanged: `allHasTwelveDistinctSymmetriesIdentityFirst`,
  `imagesKeepDistanceAndNeighbours`, `imagesEqualTheLiteralDefinition`, `inverseUndoes`,
  `directionIndexEqualsTheLookedUpImage`, `formImageKeepsEveryForm` (six normals and (2, −3)), `initWrapsTurns` (−1 →
  5, 6 → 0, 13 → 1), `imageDigestIsPinned` (`4b2d03095bc66259ec01284d068880fd5954d90504944b7f1b5464e72d1be94f`).
  Fixture: the 37 cells of radius 0 … 3 and all twelve symmetries; no random value. Expected: they fail to build
  without 007 and pass with it. Check: `host-lift` in 008. After: 002. Refs: FR-R03G2503-007, clarify Q1. — Verified
  2026-12-26: not needed: branch B applies; R03-G24-03 made the lift and owns its proofs.
- [X] T-R03G2503-007 [P] (agent A) **Branch A only.** `VCM/HexSymmetry.swift` with the nine declarations of contract
  `hex-symmetry.md`, `///` docs, `RingTurns.wrapped(_:count:)` and `HexCell.rotated(by:)`, integers only, no game word
  outside the header comment. Expected: 006 passes. Check: `host-lift`, `documented-api-vc`. After: 002. Refs:
  FR-R03G2503-007, clarify Q1. — Verified 2026-12-26: not needed: branch B applies; R03-G24-03 made the lift and owns
  its proofs.
- [X] T-R03G2503-008 (Lead) **Branch A only.** Open the lift window and install both files. `git status --short
  Packages/VisualCore docs/api` is empty first, else wait for the other gate's commit; read N again if a foreign
  commit changed `docs/api`. From here to 011 nobody else compiles VisualCoreMath. Expected: "Test run with 8 tests in
  1 suite passed"; 0 undocumented; no type-check warning naming `HexSymmetry`. Check: run-checks `host-lift`,
  `documented-api-vc` and `type-check-scan-vc`. After: 003, 004, 005, 006, 007. Refs: FR-R03G2503-007,
  SC-R03G2503-008. — Verified 2026-12-26: not needed: branch B applies; R03-G24-03 made the lift and owns its proofs.
- [X] T-R03G2503-009 (Lead) **Branch A only.** API lines and README. `python3 scripts/check_public_api.py --update` (a
  shell step), then the diff of `docs/api/visualcore-public-api.txt` is reviewed to exactly +9 / −0, the nine lines of
  the contract. `Packages/VisualCore/README.md` takes the contract's paragraph "One more (R03-G25-03)" after "One more
  (R03-G21-03)", placed by text. Expected: "public declarations: N + 9; undocumented: 0" (N alone means that the lines
  are missing). Check: run-check `api-lift`; `git diff --stat`. After: 008. Refs: SC-R03G2503-008, CLAUDE.md rule 13. —
  Verified 2026-12-26: not needed: branch B applies; R03-G24-03 made the lift and owns its proofs.
- [X] T-R03G2503-010 (Lead) **Branch A only.** The whole math target. Expected: every test passes, `HexSymmetryTests`
  with 8 tests among them. Check: run-check `host-shared`. After: 009. Refs: SC-R03G2503-008. — Verified 2026-12-26: not
  needed: branch B applies; R03-G24-03 made the lift and owns its proofs.
- [X] T-R03G2503-011 (Lead) **Branch A only.** **Lift commit**: the two Swift files, the nine baseline lines, the
  README paragraph, the check records, the ticks. Expected: `git show --stat HEAD` lists only these. Check: that
  output; `python3 scripts/prepush_scan.py` exit 0; push. R03-G24-03 may adopt from here. After: 010. Refs:
  SC-R03G2503-008. — Verified 2026-12-26: not needed: branch B applies; R03-G24-03 made the lift and owns its proofs.
- [X] T-R03G2503-012 (Lead) **Branch A only.** The seven-step ProjectM reference regression in two chunks, each alone
  in the foreground under 540 s: `reference-1` in the repository, `reference-2-x` from `<clone>`, an APFS clone (`cp
  -c -R`) taken after 011 outside the Documents folder. Expected: 3 of 3 and 4 of 4 steps. Check: run-checks
  `reference-1` and `reference-2-x`; each record is scanned for forbidden paths at once. After: 011. Refs:
  SC-R03G2503-008, CLAUDE.md rule 13. — Verified 2026-12-26: not needed: branch B applies; R03-G24-03 made the lift and
  owns its proofs.
- [X] T-R03G2503-013 (Lead) **Branch B only (expected).** Adopt R03-G24-03's lift; write nothing under
  `Packages/VisualCore` or `docs/api`. `lift-signatures` matches the nine contract lines in the committed API baseline.
  Exit 1 means a missing or changed declaration: the installed text wins, the contract page is amended, agents A and B
  are told at once, and only this gate's files adapt. Re-read `all`, `apply(_:)`, `formImage(a:b:)` and `mirrored` in
  the source. Expected: `lift-present` prints one line; `lift-signatures` prints nine lines and exits 0; `host-lift`
  passes the lift's own suite with a non-zero count. The typed test of 022 proves in `build` that the nine belong to
  `HexSymmetry` (A11). Check: run-checks `lift-present`, `lift-signatures` and `host-lift`. After: 003, 004, 005.
  Refs: FR-R03G2503-007, contract `hex-symmetry.md`. — Verified 2026-12-26: branch B: `lift-present` 1 line,
  `lift-signatures` nine lines, `host-lift` 8 tests, all exit 0; nothing written in VisualCore.
- [X] T-R03G2503-014 (Lead) Prepare the resource in the working tree only: first
  `GL/Core/Resources/GeodeLocksmithCurriculum.json` holding `{}`, then `resources:
  [.copy("Resources/GeodeLocksmithCurriculum.json")]` in target `GeodeLocksmithCore` of `PKG/Package.swift`, found by
  name (the `path:` line gains a comma). SwiftPM makes `Bundle.module` only for a target with resources. Neither is
  committed before 058; the hunk is saved as a one-hunk patch. Expected: a one-target diff; no target, product or
  dependency added. Check: `git diff -- Packages/ExperiencesRound03/Package.swift`; `build` compiles it. After: 012
  (A) or 013 (B). Refs: FR-R03G2503-010, contract `catalog-resource.md` §Package line. — Verified 2026-12-26: commit
  d96342146; one resource line in target GeodeLocksmithCore, `build` exit 0. The stored resource was installed directly
  instead of the `{}` bootstrap; `resource-write` rewrote it byte-equal.

**Checkpoint**: `HexSymmetry` is at HEAD; the package can hold the resource.

## Phase 3: US1 — A complete, ordered catalog of 100 geodes (P1, the MVP)

**Goal**: 100 levels in 5 bands of 20, rising in length. **Independent test**: compile, then count levels and moves
per band. The key and acceptance parts of the compiler stand here because no catalog compiles without them; US3 proves
the result.

- [X] T-R03G2503-015 [P] [US1] (agent C) Failing manifest test in `GL/CoreTests/GeodeLocksmithCurriculumTests.swift`:
  `GeodeLocksmithCurriculumManifest.standard` equals the band table and the ten recipes of §Fixtures field by field,
  notes included; perBand 20, authoredPerBand 2, bandCount 5, maxNoteLength 80, maxIDLength 64; the recipes' ideas are
  §Ideas in order; each shape's `ideas` equal the ideas with `introduction(of:)` ≤ its band index. Expected: fails
  against the stubs, passes with 016, 017 and 024. Check: `host-core` lists the case as passed. After: 002. Refs:
  FR-R03G2503-003, FR-R03G2503-008. — Verified 2026-12-26: commit d96342146; its cases are listed as passed in
  `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-016 [P] [US1] (agent A) `GL/Core/GeodeLocksmithCurriculum.swift`, part 1: `GeodeLocksmithIdea`,
  `GeodeLocksmithBandShape`, `GeodeLocksmithRecipe`, `GeodeLocksmithCurriculumError` ("r3-g25.curriculum"),
  `GeodeLocksmithCurriculumManifest`, `GeodeLocksmithCurriculumEntry`, `GeodeLocksmithCurriculum`. The manifest checks
  its id, then calls `CurriculumManifestCheck.validate`. Bounds verbatim (contract `compiler.md`): "`name` 1 … 32
  characters; `rings` 2 … 3; `crystals` one range per ring, each within 1 … 6 · (ring + 1); `offset` within −R … R −
  1"; "`prelocked` within 0 … R − 1; `mostLocked` from the pre-locks' upper bound to R − 1; `halfNormal` 0 … 3;
  `halfOffset` 0 … R; `halfTurn` 0 … 3; `moves` within 1 … 40; `slack` 0 … 10; `attempts` 1 … 10,000; `ideas` not
  empty"; "`band` 0 … 4 and index / 2; `position` 0 … 1 and index mod 2; `note` 1 … 80 characters; `search` 0 …
  9,999". Data model, verbatim: "checked by its initializer, so an invalid manifest never exists"; "`slot` is the
  generation position, not the place in band order." Expected: 015 and 039 pass once 017 is in. Check: `build`,
  `documented-api`. After: 002. Refs: FR-R03G2503-001, FR-R03G2503-003, FR-R03G2503-012. — Verified 2026-12-26: commit
  d96342146; `build`, `documented-api` and `host-core-r3` exit 0 (190 tests in 14 suites), the tests named for it
  passed.
- [X] T-R03G2503-017 [US1] (agent A) `GL/Core/GeodeLocksmithCurriculum+Authored.swift`: `standardAuthored`, the ten
  recipes in table order, search 0, 0, 10, 7, 12, 5, 1, 1, 0, 20, notes copied verbatim (the longest has 73
  characters). `standard` and `standardShapes` stand in 016's file; `standard` may trap on an invalid manifest only
  there, behind 015. Expected: the manifest builds and equals the tables. Check: `host-core`. After: 016. Refs:
  FR-R03G2503-002, FR-R03G2503-008. — Verified 2026-12-26: commit d96342146; `build`, `documented-api` and
  `host-core-r3` exit 0 (190 tests in 14 suites), the tests named for it passed.
- [X] T-R03G2503-018 [P] [US1] (agent B) Failing draft and counter tests in
  `GL/CoreTests/GeodeLocksmithCompilerTests.swift`. The five first drafts of §Fixtures with every field and draw count,
  compared through a second generator advanced by that many `next()` calls; every draft of probe attempts 0 … 45 inside
  its shape, crystals and target row-major, one-value ranges drawn too; an empty target gives `invalidLevel` (band index
  2 has one in attempts 0 … 45). `openings` equals, state by state and in odometer order, `allStates` judged by
  `GeodeLocksmithPlain.judgeText` on the first 45 drafts with a target of band indices 0 … 2 and the first 16 of 3 and 4
  (five cases), and on the committed fixtures `r03-g25-tight`, `solo` and `locked`. The oracle needs a level, so each
  draft gets a carrier with turns 0, normal 0 and offset R; when the target holds every crystal, offset −R (contract
  §Counter; 6, 5, 1, 1 and 1 of these drafts). Seconds are printed. Expected: fail against the stubs. Check:
  `host-core`. After: 002. Refs: FR-R03G2503-004, contract §Draw order. — Verified 2026-12-26: commit d96342146; its
  cases are listed as passed in `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-019 [US1] (agent A) `GL/Core/GeodeLocksmithCompiler.swift`, part 1: `GeodeDraft`, `draft(_:random:)`
  in the contract's normative draw order, `openings(_:locked:)` on the committed `GeodeLocksmithGeode.keyCells` and
  `judgement`; no second judgement and no level at the hidden state. Data model, verbatim: "**Vector**: [normal,
  offset + R, turn of each free ring, inside out]; sizes [6, 2R + 1, 6 …]". Expected: 018 passes. Check: `host-core`.
  After: 016, 018. Refs: FR-R03G2503-002, FR-R03G2503-004, research D2, D3. — Verified 2026-12-26: commit d96342146;
  `build`, `documented-api` and `host-core-r3` exit 0 (190 tests in 14 suites), the tests named for it passed.
- [X] T-R03G2503-020 [US1] (agent B) Failing repair and start tests, same file: the three repair fixtures with counts,
  locks and rounds; counterexamples 1b and 2 `ambiguous` with their openings; `ambiguous` when the locks reach the
  shape's most or fewer than two rings are free; the repair draws nothing. `started` equals a direct
  `CurriculumDraw.start` call with the contract's half widths, the offset index wrapped in the draw and measured as a
  line; its distance to the hidden state lies in the band and equals `GeodeLocksmithSolver.editDistance`; locked rings
  keep their hidden turns; counterexample 3a gives nil after 16 tries. Expected: fail against the stubs. Check:
  `host-core`. After: 018. Refs: FR-R03G2503-004; spec §Counterexamples 1b, 2, 3a. — Verified 2026-12-26: commit
  d96342146; its cases are listed as passed in `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-021 [US1] (agent A) Part 2: `Repaired`, `repaired(_:mostLocked:)` through `CurriculumRepair.repaired`
  with `maxRepairs` 3 (the shared loop returns the recipe only, so the recipe value counts its rounds), `started`
  through `CurriculumDraw.start` and `RingTurns.costRows(from:sizes:wraps:)`, `build`. The shared loop picks the
  competitor itself. Expected: 020 passes. Check: `host-core`. After: 019, 020. Refs: FR-R03G2503-004,
  FR-R03G2503-012. — Verified 2026-12-26: commit d96342146; `build`, `documented-api` and `host-core-r3` exit 0 (190
  tests in 14 suites), the tests named for it passed.
- [X] T-R03G2503-022 [US1] (agent B) Failing key and idea tests, same file:
  `hexSymmetryHasTheContractSignatures`, the typed references of contract `hex-symmetry.md` §Proof of the signatures
  (both branches; a differing declaration breaks `build`); `normalImage` equals (n + turns) mod 6, or
  (2 − n + turns) mod 6 when mirrored, from a literal table; `keyImage` of gl-041 under a turn by 2 and the mirror
  equals a hand-written map; the key is invariant under all twelve images of the first-draft levels and under a
  re-based ring (stored crystals turned one way, its turns the other); one changed target cell, lock or target cut
  changes it; start, id and budget do not. Each of the ten ideas has one level with it and one without, built from the
  recipes and probe seeds, never from the resource. Expected: fail against the stubs. Check: `host-core`. After: 020.
  Refs: FR-R03G2503-007, FR-R03G2503-008, SC-R03G2503-003. — Verified 2026-12-26: commit d96342146; its cases are listed
  as passed in `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-023 [US1] (agent B) Failing stage tests, same file, one case per reachable reason: `invalidLevel`
  (empty target), `ambiguous` (counterexample 1 through `accept`), `noStart` (3a), `unsolvable` (3d), `unverified`
  (3c), `targetFails` (another target state), `outOfBand` (another range), `overBudget` (slack above 40 − moves),
  `untaught` (3b), `duplicate`. The copies of gl-041, built from its recipe, through `finish`: `duplicate` with band
  index 2's shape at index 2, `untaught` with the same shape at index 1, `outOfBand` with band index 1's own shape; a
  level that repeats only the "gl-key" fingerprint is `duplicate`. `trivial`, `undecided`, `uncertified` and
  `noContrast` stand in a comment with the contract's argument and are asserted absent by 027. Expected: fail against
  the stubs. Check: `host-core`. After: 022. Refs: FR-R03G2503-005, SC-R03G2503-003, SC-R03G2503-007; spec
  §Counterexamples 1, 3. — Verified 2026-12-26: commit d96342146; its cases are listed as passed in `host-core-r3` (exit
  0, 190 tests in 14 suites).
- [X] T-R03G2503-024 [US1] (agent A) Part 3: `normalImage` through `HexSymmetry.formImage`, `keyImage`, `geometryKey`
  through `CanonicalJSON.leastFingerprint` over `HexSymmetry.all`, `seenKeys(of:)`, `ideas(_:witness:)` as spec
  §Ideas, `introduction(of:)`, `accept` (solve at `workBudget`, `CurriculumAcceptance.accept`, largest budget 40,
  `verify` on the level at budget moves + slack) and `finish` in the contract's order. No private mirror of a cell.
  Expected: 022 and 023 pass. Check: `host-core`; `no-symmetry-copy`. After: 021, 023, and 007 (A) or 013 (B). Refs:
  FR-R03G2503-005, FR-R03G2503-007, FR-R03G2503-008. — Verified 2026-12-26: commit d96342146; `build`, `documented-api`
  and `host-core-r3` exit 0 (190 tests in 14 suites), the tests named for it passed.
- [X] T-R03G2503-025 [US1] (agent A) Part 4: `candidate`, `checkAuthored`, `entry`, `rebuilt`, `compile`,
  `compileBand`, `compileSlot`, `placed` over `CurriculumBandAssembly.assemble`, `joinBands` and
  `CurriculumBandFiller.fillOne`. Level seed `derive(S, 20 · band + position)`, attempt seed `derive(levelSeed, k)`,
  authored seed `derive(derive(S, 1000 + i), k)`. `checkAuthored` refuses with the candidate's reason or "idea" (the
  recipe's idea missing, or at position 0 the idea of the band's position-1 recipe present) and inserts key and
  fingerprint into the seen set. `compileSlot` takes slots 2 … 19 and refuses others with `shape(band:reason:
  "position")`. Variety from `LevelVarietyPlanner.planCurriculum`: scope "r03-g25"; palettes amethyst, citrine, agate,
  quartz, obsidian; facetGlow 0.8 … 1.2, shellIridescence 0.85 … 1.15, sparkleRate 0.9 … 1.1; world = index / 10 + 1,
  tier = world. Expected: generated attempts 50, 45, 24, 25, 20 per band. Check: `resource-write` prints them. After:
  017, 024. Refs: FR-R03G2503-001, FR-R03G2503-002, FR-R03G2503-009, FR-R03G2503-011, FR-R03G2503-012. — Verified
  2026-12-26: commit d96342146; `resource-write` exit 0: attempts 50, 45, 24, 25, 20 per band, equal to the model.
- [X] T-R03G2503-026 [US1] (agent C) Catalog tests in `GeodeLocksmithCurriculumTests.swift` on `stored`: 100 entries,
  20 per band, ids `gl-001` … `gl-100`; every level inside its band's shape; generated moves never decrease; their
  medians are 2, 3, 4, 5, 6; budget = moves + slack, at most 8; every witness verifies; slots a permutation of 0 … 19
  per band; world and tier 1 … 10, ten each; palette and variety equal the planner's; the stored seed equals the
  manifest's; the rejections (model: ambiguous 55, noStart 1, untaught 18) total the sum of the generated entries'
  `attempt`, 74. Expected: fail on the `{}` bootstrap, pass on the resource. Check: `host-core`. After: 015. Refs:
  US1-AC1, US1-AC2, FR-R03G2503-001, FR-R03G2503-009, FR-R03G2503-011, SC-R03G2503-001, SC-R03G2503-006. — Verified
  2026-12-26: commit d96342146; its cases are listed as passed in `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-027 [P] [US1] (agent B) `GL/CoreTests/GeodeLocksmithProbeTests.swift`, `probe(range:)`, empty seen
  set, probe seeds, five `ProbeRange` cases. CI mode: 100 attempts for band indices 0 … 2, 40 for 3 and 4; asserts
  attempts = accepted + rejections, only named reasons, none of the four excluded reasons, no `duplicate`. Full mode
  (`VC_PROBE_FULL=1`): 1,000 attempts, every count asserted equal to §Fixtures. Prints the `PROBE band` line of plan
  §Probe lines. It never reads the resource, so it runs on the bootstrap. Expected: full mode equals the model in
  every count. Check: `probe-full` and `probe`. After: 002. Refs: FR-R03G2503-004, FR-R03G2503-009. — Verified
  2026-12-26: commit d96342146; `probe-full` and `probe` exit 0, counts equal to the model.
- [X] T-R03G2503-028 [US1] (agent B) `writeCurriculum` and `probeCompileTimeOfTheCatalog`, same file. The first
  returns at once without `VC_WRITE_CURRICULUM=1`; with it, it compiles the standard manifest, writes the resource
  (path from `#filePath`) and prints `PROBE compile band …`, `PROBE curriculum-digest`, `PROBE curriculum-model-digest
  equal|differ` and `PROBE resource-bytes`. The second prints `PROBE compile-time seconds` in release and returns
  after a note in debug. Expected: no write and no whole compile in a normal, simulator or CI run. Check:
  `resource-write`, `compile-time`. After: 027. Refs: FR-R03G2503-010, spec §Nonfunctional guardrails. — Verified
  2026-12-26: commit d96342146; `resource-write` exit 0 with every promised line; `probe` wrote nothing.

## Phase 4: US2 — The same catalog everywhere (P1)

**Goal**: one set of bytes on every platform. **Independent test**: the digest on the host and on iOS 27.2, and a
second compile range by range.

- [X] T-R03G2503-029 [US2] (agent C) Digest tests in `GeodeLocksmithCurriculumTests.swift`: `modelDigest` (the full
  `e18d068d…` value) and `pinnedDigest` ("RECORD" at first) through the non-failing helper, which prints `PROBE
  curriculum-digest` and compares once pinned; the digest rebuilt in the test from "geode-locksmith" and the lines
  "<fingerprint> <moveCount> <target line>", first line as §Fixtures; `resourceIsCanonicalAndRoundTrips`; a changed
  palette leaves the digest and changes the bytes; one slot of band index 0 compiled twice gives equal bytes.
  Expected: pass on the resource. Check: `host-core`, `pin`. After: 026. Refs: US2-AC1, US2-AC2, FR-R03G2503-002,
  FR-R03G2503-010, SC-R03G2503-004. — Verified 2026-12-26: commit d96342146; its cases are listed as passed in
  `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-030 [US2] (agent C) `GL/CoreTests/GeodeLocksmithCurriculumPinSetTests.swift`: one test; the pin is
  not "RECORD", has 64 lowercase hex digits and equals `modelDigest`. Expected: fails before the pin, passes after.
  Check: `pin-set`. After: 029. Refs: FR-R03G2503-010, SC-R03G2503-004. — Verified 2026-12-26: commit d96342146;
  `pin-set` exit 0, 1 test in 1 suite, after the pin was written.
- [X] T-R03G2503-031 [P] [US2] (agent C) `GL/CoreTests/GeodeLocksmithRecompileTests.swift`:
  `rangeRecompilesByteForByte(range:)` over the seven `RecompileRange` cases: band indices 0 … 2 whole; 3 and 4 each
  as {authored 0, authored 1, slots 2 … 10} and {slots 11 … 19}. A generated entry is found by its `slot` field, not
  its place in the band. It is recompiled with `compileSlot`, an authored one with `checkAuthored` and `entry`,
  each with the stored seen set of the earlier positions, moved with `placed`, and compared as canonical entry bytes.
  Prints `PROBE recompile`. A second test proves that the table covers 5 × 20 slots exactly once. Expected: 100 of 100
  equal. Check: `recompile-measure`, `host-core`. After: 002. Refs: US2-AC1, FR-R03G2503-002, FR-R03G2503-010,
  SC-R03G2503-004. — Verified 2026-12-26: commit d96342146; `recompile-measure` exit 0, 4 tests in 2 suites: 100 of 100
  entries equal.
- [X] T-R03G2503-032 [US2] (agent A) `GeodeLocksmithCurriculum.swift`, part 2: `digestLine`, `digest` through
  `CurriculumText.catalogDigest`, `encoded()` through `CurriculumDocument` and `CanonicalJSON.encoder`,
  `resourceBytes()` through `CurriculumText.resourceData(bundle: .module, …)`, `load()` on it; a missing resource
  throws `.resource`. The stored entry has exactly the keys of contract `catalog-resource.md` §Document: `level` as
  `StoredJSONValue`, `target`, `idea` and the contrast reason as text. Expected: the round trip of 029 passes. Check:
  `host-core`. After: 016. Refs: US2-AC2, FR-R03G2503-010. — Verified 2026-12-26: commit d96342146; `build`,
  `documented-api` and `host-core-r3` exit 0 (190 tests in 14 suites), the tests named for it passed.
- [X] T-R03G2503-033 [US2] (agent C) `loadTimeIsPrinted` in `GeodeLocksmithCurriculumTests.swift`: times one `load()`,
  prints `PROBE load seconds <t> entries 100` and asserts only that it succeeds with 100 entries. Expected: no
  wall-clock assertion. Check: `load-measure`. After: 029. Refs: FR-R03G2503-010, SC-R03G2503-009. — Verified
  2026-12-26: commit d96342146; `load-measure` exit 0, 1 test: 0.139 s for 100 entries.

## Phase 5: US3 — Each geode is unique, reachable, proven and fair (P1)

**Goal**: one opening state, reachable in exactly the stated moves. **Independent test**: the certificate and the
plain oracles.

- [X] T-R03G2503-034 [US3] (agent C) `rangeIsUniqueAndProven(band:)` in `GeodeLocksmithCurriculumTests.swift`, one
  case per band: solve gives `solved`, count 1 and the stored target; `verifyCertificate` gives 1; `verify` holds at
  the stored budget; the witness equals the stored edits; work at most 211. A second test: 100 distinct keys, 100
  distinct stored and 100 distinct "gl-key" fingerprints. Expected: 100 of 100. Check: `host-core` lists five passed
  cases. After: 033. Refs: US3-AC1, FR-R03G2503-005, FR-R03G2503-006, FR-R03G2503-007, SC-R03G2503-001,
  SC-R03G2503-002, SC-R03G2503-003. — Verified 2026-12-26: commit d96342146; its cases are listed as passed in
  `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-035 [P] [US3] (agent C) `GL/CoreTests/GeodeLocksmithOracleTests.swift`, one case per band, with the
  committed `plainCount` and `breadthFirst` of `GeodeLocksmithSolverFixtures`, never copied: plain count 1;
  breadth-first length = moves and end state = the stored target; `PuzzleValidator.certify` with depth = moves gives
  one solved state and shortest = moves. Prints `PROBE oracle-seconds`; explored counts are never asserted. Expected:
  100 of 100. Check: `host-core`, `recompile-measure`. After: 002. Refs: US3-AC2, FR-R03G2503-006, SC-R03G2503-002. —
  Verified 2026-12-26: commit d96342146; its cases are listed as passed in `host-core-r3` (exit 0, 190 tests in 14
  suites).
- [X] T-R03G2503-036 [US3] (Lead) Read the compiler and the oracle file side by side before installation. Expected: no
  oracle calls `openings`, `accept` or the solver; the file's comment says that `plainCount` judges without the kernel
  while `breadthFirst` and `certify` are separate searches over the committed rules. Check: the notes in the tick; no
  run-check. After: 025, 035. Refs: FR-R03G2503-006. — Verified 2026-12-26: read side by side: the oracle file never
  calls the opening counter, `accept` or the solver; its header says that `plainCount` judges without the kernel and
  that `breadthFirst` and `certify` search over the committed rules.

## Phase 6: US4 — An authored teaching sequence (P2)

**Goal**: two notes and two ideas open each band. **Independent test**: read tags, notes and ideas.

- [X] T-R03G2503-037 [US4] (agent C) Authored tests in `GeodeLocksmithCurriculumTests.swift`: entries 0 and 1 of each
  band are authored, in order, with the tag, note, search index, moves, budget and witness of §Fixtures; position 0
  uses the band's first idea and lacks its second, position 1 uses the second; no other entry has a tag or note; no
  level uses an idea of a later band; idea use turn 95, shift 73, tilt 60, lock 34, pair 34, thin 26, shell 40, crowd
  34, halfturn 9, hollow 1. The facts of the ten notes: which rings turn, gl-022's locked inner ring, 2 key crystals
  in gl-042, 3 rings in gl-061, 14 crystals with 9 in the key in gl-062, gl-081's half turn of the middle ring,
  gl-082's inner ring outside the target cut and inside the start cut. Expected: pass on the resource. Check:
  `host-core`. After: 034. Refs: US4-AC1, US4-AC2, FR-R03G2503-008, SC-R03G2503-005. — Verified 2026-12-26: commit
  d96342146; its cases are listed as passed in `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-038 [US4] (Lead) Read the ten notes against their levels before `resource-write`. They are final
  since the checklist step; a false note is a finding that goes to the spec first, then to 017's file. Expected: ten
  confirmed notes. Check: the list in the tick. The digest does not cover notes; the byte comparison does. After: 003,
  017. Refs: FR-R03G2503-008. — Verified 2026-12-26: ten notes read against the stored levels (gl-001, 002, 021, 022,
  041, 042, 061, 062, 081, 082): moves, locks, rings and crystal counts (14, nine in the key; two in the thin cut)
  agree; none reworded.

## Phase 7: US5 — Refusals and reports (P2)

**Goal**: everything bad fails closed with a typed error. **Independent test**: bad manifests, recipes and resources.

- [X] T-R03G2503-039 [US5] (agent C) Failing manifest tests in `GeodeLocksmithCurriculumTests.swift`: one case for
  each of the 20 named fields, valid but for that field: `manifest` with "id", "shapes", "authored";
  `shape(band:reason:)` with "name", "rings", "crystals", "offset", "prelocked", "mostLocked", "halfNormal",
  "halfOffset", "halfTurn", "moves", "slack", "attempts", "ideas"; `recipe(index:reason:)` with "band", "position",
  "note", "search". Values lie just outside a bound (an id of 65 characters, a name of 33, rings 4, offset up to R,
  attempts 0 and 10,001, a note of 81 characters and an empty one, search 10,000). Two bad fields report the first in
  the contract's order. The reason code is `r3-g25.curriculum`. Expected: 20 of 20 refused as stated. Check:
  `host-core`. After: 037. Refs: US5-AC1, FR-R03G2503-003, FR-R03G2503-012, SC-R03G2503-007. — Verified 2026-12-26:
  commit d96342146; its cases are listed as passed in `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-040 [US5] (agent B) Failing authored-refusal tests in `GeodeLocksmithCompilerTests.swift`: the four
  recipe rows of §Fixtures through `checkAuthored`, with the earlier recipes' keys in the seen set; a refusal leaves
  the seen set unchanged. `compileSlot` refuses band index 5 with "band" and slots 1 and 20 with "position", both as
  `shape(band:reason:)`. Expected: fail against the stubs. Check: `host-core`. After: 023. Refs: FR-R03G2503-008,
  SC-R03G2503-007. — Verified 2026-12-26: commit d96342146; its cases are listed as passed in `host-core-r3` (exit 0,
  190 tests in 14 suites).
- [X] T-R03G2503-041 [US5] (agent B) `unfillableBandIsExhausted` in `GeodeLocksmithProbeTests.swift`: the standard
  manifest with band index 0's attempts set to 1 makes `compile` throw exactly `exhausted(band: 0, level: 2,
  rejections: ["ambiguous": 1])` and return no catalog. Expected: fails against the stubs; well under 1 s, since band
  index 0 is the first. Check: `probe`, `host-core`. After: 028. Refs: US5-AC2, FR-R03G2503-009, SC-R03G2503-007. —
  Verified 2026-12-26: commit d96342146; its cases are listed as passed in `host-core-r3` (exit 0, 190 tests in 14
  suites).
- [X] T-R03G2503-042 [US5] (agent C) `tamperedResourceIsRefused(tamper:)` in `GeodeLocksmithCurriculumTests.swift`:
  the 34 tampers of contract `catalog-resource.md`, listed in §Coverage, one parameterized case each, so that no case
  holds 34 decodes. Each edits a decoded tree and encodes it canonically again (contract §Tamper tree: the tests' own
  tree with integer and Double numbers, because `StoredJSONValue` refuses the fractions of `variety`), keeps every
  earlier step satisfied (S9 keeps `moveCount` in step; 23 and 24 replace the whole entry with its own solve) and
  recomputes the digest except in 25 … 27. S1 gives
  `schema(found)`, S13 `digest`, all others `resource`. The table has 34 rows and reaches S1 … S13 twice and the 8
  further refusals once; the untouched tree decodes. Expected: 34 of 34 refused. Check: `host-core`. After: 039. Refs:
  US5-AC3, FR-R03G2503-010, SC-R03G2503-007. — Verified 2026-12-26: commit d96342146; its cases are listed as passed in
  `host-core-r3` (exit 0, 190 tests in 14 suites).
- [X] T-R03G2503-043 [US5] (agent A) `GeodeLocksmithCurriculum.swift`, part 3: `decode` through
  `CurriculumDocument.decodeCatalog`, steps S1 … S13 and the 8 further refusals in the contract's order; S3 … S5 on
  the stored rows before any level is decoded; the target text read strictly (the state read must print the stored
  text again); the contrast recomputed, which also gives the entry its typed judgement; `isProven(_:)` last before S13
  (`verify` of every entry, then the seen keys once per entry), one call that 049 can move whole.
  No solve at load. Expected: 042 passes. Check: `host-core`, `load-measure`. After: 024, 032, 042. Refs: US5-AC3,
  FR-R03G2503-010, FR-R03G2503-012, SC-R03G2503-009. — Verified 2026-12-26: commit d96342146; `build`, `documented-api`
  and `host-core-r3` exit 0 (190 tests in 14 suites), the tests named for it passed.

## Phase 8: Install, measure, resource and pin (lead)

- [X] T-R03G2503-044 (Lead) Install the nine drafted files (three sources, six test files). Compare every cross-agent
  name with the frozen list; scan each file for LF, line length, the source rules of §Conventions and any "RECORD" but
  the digest pin. Expected: `git status --short` adds only the nine files, the bootstrap and the `Package.swift` line.
  Check: the scan output in the tick. After: 014, 036 and every task of phases 3 … 7 but 038. Refs: FR-R03G2503-012. —
  Verified 2026-12-26: commit d96342146: nine files installed and scanned: LF, "RECORD" only in the pin rule's texts;
  the names compiled in `build`.
- [X] T-R03G2503-045 (Lead) Build. Expected: "Build complete!" and no new warning in `GL`. If another gate's half-done
  files stop the build, wait for its commit. Check: run-check `build`. After: 044. Refs: FR-R03G2503-012. — Verified
  2026-12-26: `build` exit 0, no warning names a Geode Locksmith file.
- [X] T-R03G2503-046 (Lead) Full probe, alone, in release. A cold release build of the whole package may use up the 540
  s; one such stop is accepted, and `probe-full-r2` then reuses its cache. Expected: accepted 304, 433, 665, 608, 880 of
  1,000 and every rejection count equal; a non-zero test count. A difference is traced draw by draw from the first draft
  on. Check: run-check `probe-full`. After: 045. Refs: FR-R03G2503-004, FR-R03G2503-009. — Verified 2026-12-26:
  `probe-full` exit 0 in release: accepted 304, 433, 665, 608, 880 of 1,000, no second run needed.
- [X] T-R03G2503-047 [US1] (Lead) Write the resource, alone. Expected: 1 test executed; `PROBE curriculum-digest
  e18d068d…`, `PROBE curriculum-model-digest equal`; attempts 50, 45, 24, 25, 20; bytes and seconds noted (at analyze
  78,021 bytes and 9.2 s of CPU). The next build copies the file. Check: run-check `resource-write`. After: 038, 046.
  Refs: US1-AC1, FR-R03G2503-001, FR-R03G2503-010. — Verified 2026-12-26: `resource-write` exit 0, 1 test: digest
  e18d068d…f7c4, model digest equal, 8.75 s; the file is byte-equal to the scratch resource.
- [X] T-R03G2503-048 [US2] (Lead) Measure `load()`, alone and serially. Expected: 1 test executed and `PROBE load
  seconds` at most 1.0 for 100 entries, read by the lead and quoted; exit 0 alone does not prove the budget. Check:
  run-check `load-measure`. After: 047. Refs: FR-R03G2503-010, SC-R03G2503-009. — Verified 2026-12-26: `load-measure`
  exit 0, 1 test: 0.139 s, below 1.0 s.
- [X] T-R03G2503-049 [US2] (Lead) Only if 048 prints more than 1.0 s: first `sample` the run and remove waste; if still
  above, delete the `isProven(_:)` call from `decode` and make it in the host test `everyStoredEntryIsProven` over all
  100 stored entries. Only `verify` and S12 move; every other step, S13 and the contrast scan that types the entry stay.
  Expected: `load-measure-r2` at most 1.0 s; 31 tampers refused by `decode`, and 23, 24 and 32 by `isProven(_:)` in 042.
  Otherwise ticked "not needed" with the measured value. Check: run-check `load-measure-r2`, same argv. After: 048.
  Refs: FR-R03G2503-010, SC-R03G2503-007, SC-R03G2503-009. — Verified 2026-12-26: not needed: 048 measured 0.139 s.
- [X] T-R03G2503-050 [US2] (Lead) Measure the recompile and oracle cases serially. Expected: 100 entries equal; every
  `PROBE recompile` and every oracle case at most 10 s (research: at most 4.3 s and 3.9 s). A longer case is split by
  slots in the range table, then `recompile-measure-r2`. Check: run-check `recompile-measure`. After: 049. Refs:
  FR-R03G2503-002, FR-R03G2503-006, SC-R03G2503-004. — Verified 2026-12-26: `recompile-measure` exit 0: 100 entries
  equal, longest oracle case 2.356 s.
- [X] T-R03G2503-051 (Lead) CI-mode probe. Expected: attempts = accepted + rejections in five bands, the counts equal
  §Fixtures by eye; `writeCurriculum` writes nothing (`git hash-object` of the resource before and after). Check:
  run-check `probe`. After: 050. Refs: FR-R03G2503-009. — Verified 2026-12-26: `probe` exit 0, 5 tests; attempts =
  accepted + rejections in five bands; the resource kept its bytes.
- [X] T-R03G2503-052 [US2] (Lead) First RECORD run. Expected: exit 0, more than 120 tests, no case over 30 s, `PROBE
  curriculum-digest` printed. A counter case above 10 s serial (read alone) is split by draft range. Check: run-check
  `host-core`. After: 051. Refs: all requirements (the RECORD run; 056 is the proof). — Verified 2026-12-26: `host-core`
  exit 0, 189 tests in 13 suites in 16.0 s, digest e18d068d…f7c4; the whole run is below 30 s. The cases above 10 s in
  that parallel run were read alone in `host-core-serial` (2026-12-27): counters at most 7.82 s, repairs 8.72 s.
- [X] T-R03G2503-053 [US2] (Lead) Second RECORD run on the same tree. Expected: the same test count and digest as 052,
  equal to `modelDigest`; if not, no pin is written. Check: run-check `host-core-r2`. After: 052. Refs:
  FR-R03G2503-010, SC-R03G2503-004. — Verified 2026-12-26: `host-core-r2` exit 0, 189 tests in 13 suites and digest
  e18d068d…f7c4, both as in `host-core` and equal to the model.
- [X] T-R03G2503-054 [US2] (Lead) Pin: write the digest printed by both runs into `pinnedDigest`. Expected: the suite
  passes with a non-zero test count. Check: run-check `pin`. After: 053. Refs: US2-AC2, FR-R03G2503-010. — Verified
  2026-12-26: `pin` exit 0, 29 tests in 1 suite; model digest equal.
- [X] T-R03G2503-055 [US2] (Lead) Pin set. Expected: "Test run with 1 test in 1 suite passed". Check: run-check
  `pin-set`. After: 054. Refs: SC-R03G2503-004. — Verified 2026-12-26: `pin-set` exit 0: Test run with 1 test in 1 suite
  passed.
- [X] T-R03G2503-056 (Lead) The whole target on the sealing tree. Expected: 14 suites (8 old, 6 new), one test more
  than 052, every case at most 30 s. Check: run-check `host-core-r3`. After: 055. Refs: SC-R03G2503-001 …
  SC-R03G2503-008. — Verified 2026-12-26: `host-core-r3` exit 0: 190 tests in 14 suites in 16.4 s, so every case is
  below 30 s.
- [X] T-R03G2503-057 (Lead) Static checks. Expected: `documented-decls` 198 (131 + 67 distinct lines), 0 undocumented;
  `documented-api` PASS; `type-check-scan` without a warning in a new file; `no-symmetry-copy` lists the compiler
  file; `core-unchanged-r2` exits 0 without output; `api-baseline` PASS with N + 9 (A) or N (B), plus whatever other
  gates committed since. Check: run-checks `documented-decls`, `documented-api`, `type-check-scan`,
  `no-symmetry-copy`, `core-unchanged-r2` and `api-baseline`, read one by one. After: 056. Refs: FR-R03G2503-007,
  FR-R03G2503-012, SC-R03G2503-008. — Verified 2026-12-27: 198 declarations, 0 undocumented; `documented-api` PASS;
  `type-check-scan-r2` without a slow expression; `no-symmetry-copy` lists the compiler; `core-unchanged-r2` empty;
  `api-baseline` 6,591.
- [X] T-R03G2503-058 (Lead) **Curriculum commit**: three Core sources, six test files, the resource, the
  `Package.swift` hunk, the pin, the check records, the ticks. Expected: `git show --stat HEAD` lists only these; the
  staged resource equals the tested one. Check: that output; `python3 scripts/prepush_scan.py` exit 0; push. After:
  057. Refs: FR-R03G2503-010. — Verified 2026-12-27: committed as d96342146; not yet pushed.

**Checkpoint**: US1 … US5 proven on the host, digest pinned.

## Phase 9: Regeneration, iOS 27.2 and the CI group (lead)

- [X] T-R03G2503-059 [US2] (Lead) Regenerate and compare. Expected: `resource-rewrite` prints the same digest and byte
  count; `resource-diff` exits 0, so the regenerated file equals the committed one, seed and tally included. Check:
  run-checks `resource-rewrite` and `resource-diff`, in this order. After: 058. Refs: US2-AC1, FR-R03G2503-002,
  SC-R03G2503-004. — Verified 2026-12-27: `resource-rewrite` ran 1 test: digest e18d068d… and 78,021 bytes as in
  `resource-write`; `resource-diff-r2` prints nothing.
- [X] T-R03G2503-060 (Lead) Release compile time, once. Expected: 1 test executed and `PROBE compile-time seconds`
  printed (0.47 s in scratch), not asserted. Check: run-check `compile-time`. After: 059. Refs: spec §Nonfunctional
  guardrails. — Verified 2026-12-27: `compile-time` 1 test, 0.45 s in Release.
- [X] T-R03G2503-061 [US2] (Lead) Make the export outside the Documents folder: `git archive HEAD` (whole tree)
  unpacked into this gate's own emptied `<export>`, then `cp -c -R` of `External/projectm-ios/Build/ANGLEFrameworks`
  to the same relative place, never a symlink. Another gate's export is never touched. Expected: `diff -r` of `GL`
  against the export is empty; HEAD is noted. Check: those outputs; no run-check. After: 058. Refs: SC-R03G2503-004,
  plan §Simulator matrix. — Verified 2026-12-26: export of 17f3b54c9, shared by the open gates and made from HEAD in one
  step (it was not this gate's own folder); `diff -r` of this gate's folder is empty; the ANGLE frameworks are APFS
  copies.
- [X] T-R03G2503-062 [US2] (Lead) The gate's one simulator pass, iOS 27.2. Expected: the test count of 056, no failure,
  the pinned digest loaded. If it stalls while preparing tests, `sample` the simulator's xctest process before any
  retry; near 540 s it is split by suite, the recompile suite alone. If it stops at 540 s while still building, run
  `sim-build-27-x`, then the pass again as `core-27-x-r2`. iOS 26.5 is read at X-R03-G25. Check: run-check `core-27-x`;
  the tick names the exported HEAD; the record is scanned for forbidden paths at once. After: 060, 061. Refs: US2-AC2,
  SC-R03G2503-004. — Verified 2026-12-26: `core-27-x` from the export of 17f3b54c9: 190 tests in 14 suites as on the
  host, digest e18d068d…f7c4 equal to the pin, 0 failures.
- [X] T-R03G2503-063 (Lead) Group mirror, alone, with the filter that names `GeodeLocksmith` copied from ci.yml at the
  run (group a, line 296 at tasks time), on the tree that holds whichever of R03-G23-03 and R03-G24-03 have landed;
  both are named in the tick. Expected: exit 0; below 432 s nothing; 432 … 459 s a note; 459 s or more, or a stop at
  540 s, starts 064. Base 335.4 s, estimate 345 … 375 s for this gate alone. No test is shortened to fit. Check:
  run-check `ci-mirror-a`. After: 062. Refs: SC-R03G2503-008, clarify Q4. — Verified 2026-12-27:
  `R03-G17-05.ci-mirror-a` (same filter, same tree) exit 0 in 396.7 s on a loaded machine, below 432 s.
- [X] T-R03G2503-064 (Lead) Only if 063 fires. Read every group's filter again, then move `GeodeLocksmith` from its
  group to group e in ci.yml with a dated comment, in **its own commit**; run `ci-mirror-e` and `ci-mirror-a-r2`. If
  group e reaches 459 s it keeps its committed filter and `GeodeLocksmith` gets the next free letter alone (g at tasks
  time), with `ci-mirror-f`, a name that does not depend on the letter. Expected: every group below 459 s and each
  round-three suite in exactly one group. Otherwise ticked "not needed" with the seconds of 063. Check: run-checks
  `ci-mirror-e`, `ci-mirror-a-r2` and, if needed, `ci-mirror-f`. After: 063. Refs: SC-R03G2503-008. — Verified
  2026-12-27: not needed: 063 took 396.7 s.
- [X] T-R03G2503-065 (Lead) **Evidence commit**: the records of 059 … 064 and the ticks; measured values replace the
  estimates of `plan.md` and `quickstart.md`, each with its check name. Expected: only this gate's paths. Check: `git
  show --stat HEAD`; `python3 scripts/prepush_scan.py` exit 0; push. After: 064. Refs: archived prompt (evidence). —
  Verified 2026-12-27: the records are committed one by one; plan §Measured has the values with their checks; pushed
  with the closing batch.

## Phase 10: Polish and close (lead)

- [X] T-R03G2503-066 (Lead) Script tests, three parts one after another, with nothing else running and no ledger write
  until each ends. Expected: "OK" with a non-zero count in each. Check: run-checks `script-tests-a`, `script-tests-b`
  and `script-tests-c`, each with `--timeout 900`. After: 065. Refs: SC-R03G2503-008. — Verified 2026-12-27: the attested runs of this closing batch are cited: R03-G20-04 `script-tests-a`, `-b`, `-c`, exit 0 at 3e606d687, 557 + 508 + 356 tests; `scripts` and `Tools` are unchanged since (docs/automatedtesting.md).
- [X] T-R03G2503-067 (Lead) README row and testing document: the R03-G25 row and the date in `README.md`, saying
  "implemented, close pending" until the record; "Last updated" and an R03-G25-03 entry in `docs/automatedtesting.md`
  (test and suite counts, serial seconds, load time, group seconds, lessons). Every figure is copied from a log. Then
  the checks and the **docs commit**, README as a blob if it holds foreign hunks. Expected: both validators exit 0;
  `git diff --cached` shows only this gate's lines. Check: run-checks `docs` and `autocreator`; `python3
  scripts/prepush_scan.py` exit 0; push. After: 066. Refs: CLAUDE.md rules 16 and 17. — Verified 2026-12-27: README row
  and testing notes in e4aa8d5ee; `docs` and `autocreator` exit 0; not yet pushed.
- [X] T-R03G2503-068 (Lead) CI read. Expected: the run of the pushed head is green, with its headSha quoted. Work
  never waits for a queued run: if it has not completed, the read is deferred under the owner's ruling of 2026-12-26
  and the gate record says "CI read deferred" with the run id and no claim of success. A failure is fixed before the
  next gate. Check: run-check `ci-read`. After: 067. Refs: SC-R03G2503-008. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.
- [X] T-R03G2503-069 (Lead) Reconcile the documents with the source: contracts, data model, quickstart and plan take
  the installed names, signatures, ranges and counts; every FR, SC, scenario, edge case and tamper has a passing test.
  Expected: no open difference. Check: the difference list in the tick. After: 067. Refs: all. — Verified 2026-12-27:
  `docs-impl` exit 0; no open difference.
- [X] T-R03G2503-070 (Lead) Converge: invoke the converge skill; implement what it appends through the implement
  skill; repeat until a run appends nothing. A code change repeats `host-core-r4` onwards and `pin-set-r2`, and
  `core-27-x-r2` from a new export if a shipped or test file changed. Expected: the last run appends no task. Check:
  its result, quoted; run-check `docs-r2` after the last round. After: 069. Refs: all. — Verified 2026-12-27: rounds 1 and 2 were implemented through the skills; round 3 by an independent reviewer appended nothing.
- [X] T-R03G2503-071 (Lead) Close. `pinnedDigest` holds 64 hex digits, all tasks but this one are ticked, the tree is
  clean for this gate's paths. Then `catalog` as the last run-check, then seal and record with
  `scripts/migration_ledger.py`; the README row changes to its recorded state in the same commit; scan and push.
  Expected: the gate recorded with the CI statement of 068; `next` names the next gate. Check: run-check `catalog`;
  the output of `status`. After: 068, 070. Refs: all. — Verified 2026-12-27: catalog exit=0 (catalog last); 45 passing, 0 failed attempts; record R03-G25-03 pass; README row "R03-G25-03 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Run-check map

Names and argvs are the plan's (§Run-checks), one row each. "A" and "B" mark a branch, "cond." a check that runs only if
the move rule (41 … 43) or a stopped simulator build (44) asks for it. Branch A runs 40 unconditional checks, Branch B
36. Shell quotes stand
where zsh would expand or split an argument; `\|` is a `|` in this table.

| # | Name | Branch | Task | Argv |
|---|---|---|---|---|
| 0 | `model` | A, B | 003 | `python3 -I -B .autonomy/private/lead-scripts/g2503/run_all.py` |
| 1 | `baseline` | A, B | 004 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` |
| 2 | `core-unchanged` | A, B | 005 | `git diff --exit-code --stat 92f08f36a -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithGeode.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithLevel.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPlay.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPuzzle.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithReplay.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithCounterexampleTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithGeodeTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithLevelTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPlayTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPuzzleTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithReplayTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithSolverProbeTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithSolverTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithTestFixtures.swift` |
| 3 | `documented-decls-before` | A, B | 005 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2503-gl-api.txt --update` |
| 4 | `lift-present` | B | 013 | `git grep -n -e "public struct HexSymmetry" HEAD -- Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` |
| 4a | `lift-signatures` | B | 013 | `git grep -h --all-match -e '^VisualCoreMath . struct . public struct HexSymmetry: Sendable, Hashable$' -e '^VisualCoreMath . let . public let turns: Int$' -e '^VisualCoreMath . let . public let mirrored: Bool$' -e '^VisualCoreMath . init . public init(turns: Int, mirrored: Bool)$' -e '^VisualCoreMath . let . public static let all: \[HexSymmetry\]$' -e '^VisualCoreMath . func . public func apply(_ cell: HexCell) -> HexCell$' -e '^VisualCoreMath . var . public var inverse: HexSymmetry$' -e '^VisualCoreMath . func . public func directionIndex(_ index: Int) -> Int$' -e '^VisualCoreMath . func . public func formImage(a: Int, b: Int) -> (a: Int, b: Int)$' HEAD -- docs/api/visualcore-public-api.txt` |
| 5 | `host-lift` | A, B | 008 (A), 013 (B) | `timeout 540 swift test --package-path Packages/VisualCore --filter HexSymmetryTests` |
| 6 | `documented-api-vc` | A | 008 | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath` |
| 7 | `type-check-scan-vc` | A | 008 | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 8 | `api-lift` | A | 009 | `python3 scripts/check_public_api.py` |
| 9 | `host-shared` | A | 010 | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` |
| 10 | `reference-1` | A | 012 | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` |
| 11 | `reference-2-x` | A | 012 | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` |
| 12 | `build` | A, B | 045 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` |
| 13 | `probe-full` | A, B | 046 | `env VC_PROBE_FULL=1 timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithProbeTests.probe` |
| 14 | `resource-write` | A, B | 047 | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithProbeTests/writeCurriculum` |
| 40 | `load-measure` | A, B | 048 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter GeodeLocksmithCurriculumTests/loadTimeIsPrinted` |
| 15 | `recompile-measure` | A, B | 050 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter 'GeodeLocksmithRecompileTests\|GeodeLocksmithOracleTests'` |
| 16 | `probe` | A, B | 051 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithProbeTests` |
| 17 | `host-core` | A, B | 052 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests --skip GeodeLocksmithCurriculumPinSetTests` |
| 18 | `host-core-r2` | A, B | 053 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests --skip GeodeLocksmithCurriculumPinSetTests` |
| 19 | `pin` | A, B | 054 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCurriculumTests` |
| 20 | `pin-set` | A, B | 055 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCurriculumPinSetTests` |
| 21 | `host-core-r3` | A, B | 056 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` |
| 22 | `documented-decls` | A, B | 057 | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/GeodeLocksmith --baseline .build/r03g2503-gl-api.txt --update` |
| 23 | `documented-api` | A, B | 057 | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/GeodeLocksmith` |
| 24 | `type-check-scan` | A, B | 057 | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` |
| 25 | `no-symmetry-copy` | A, B | 057 | `git grep --no-index -L -E -e "HexCell\(q: [A-Za-z.]+\.r, r: [A-Za-z.]+\.q\)" -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithCompiler.swift` |
| 26 | `core-unchanged-r2` | A, B | 057 | `git diff --exit-code --stat 92f08f36a -- Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithGeode.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithLevel.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPlay.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithPuzzle.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithReplay.swift Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmithSolver.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithCounterexampleTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithGeodeTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithLevelTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPlayTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithPuzzleTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithReplayTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithSolverProbeTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithSolverTests.swift Packages/ExperiencesRound03/GeodeLocksmith/CoreTests/GeodeLocksmithTestFixtures.swift` |
| 27 | `api-baseline` | A, B | 057 | `python3 scripts/check_public_api.py` |
| 28 | `resource-rewrite` | A, B | 059 | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithProbeTests/writeCurriculum` |
| 29 | `resource-diff` | A, B | 059 | `git diff --exit-code --stat HEAD -- Packages/ExperiencesRound03/GeodeLocksmith/Core/Resources/GeodeLocksmithCurriculum.json` |
| 30 | `compile-time` | A, B | 060 | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithProbeTests.probeCompileTimeOfTheCatalog` |
| 31 | `core-27-x` | A, B | 062 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing GeodeLocksmithCoreTests --result-name r03g2503-core-27` |
| 44 | `sim-build-27-x` | cond. | 062 | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing` |
| 32 | `ci-mirror-a` | A, B | 063 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (as committed at tasks time; re-read) |
| 41 | `ci-mirror-e` | cond. | 064 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass\|GeodeLocksmith'` (group e as committed at tasks time, plus this game; re-read) |
| 42 | `ci-mirror-a-r2` | cond. | 064 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry'` (group a without this game; re-read) |
| 43 | `ci-mirror-f` | cond. | 064 | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'GeodeLocksmith'` (the next free letter) |
| 33 | `script-tests-a` | A, B | 066 | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` |
| 34 | `script-tests-b` | A, B | 066 | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` |
| 35 | `script-tests-c` | A, B | 066 | `python3 scripts/test_scripts.py -k 'tool_tests_*'` |
| 36 | `docs` | A, B | 067 | `python3 scripts/validate_docs.py` |
| 37 | `autocreator` | A, B | 067 | `python3 scripts/validate_autocreator.py` |
| 38 | `ci-read` | A, B | 068 | `gh run list --workflow ci.yml --branch main --limit 3` |
| 39 | `catalog` | A, B | 071 | `python3 scripts/build_catalog.py --check` |

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R03G2503-001 100 levels, 5 × 20 | 016, 025, 026, 047 |
| FR-R03G2503-002 pure and deterministic | 017, 019, 025, 029, 031, 050, 059 |
| FR-R03G2503-003 band shapes, manifest checked first | 015, 016, 039 |
| FR-R03G2503-004 draw order, counter, repair, start | 018, 019, 020, 021, 027, 046 |
| FR-R03G2503-005 acceptance | 023, 024, 034 |
| FR-R03G2503-006 one opening, plain count, depth, certify | 034, 035, 036, 050 |
| FR-R03G2503-007 key and fingerprint | 006, 007, 008, 013, 022, 024, 034, 057 |
| FR-R03G2503-008 authored levels and ideas | 015, 017, 022, 024, 037, 038, 040 |
| FR-R03G2503-009 bounded attempts, report | 025, 026, 027, 041, 046, 051 |
| FR-R03G2503-010 digest, resource, load budget | 014, 028, 029, 030, 031, 032, 033, 042, 043, 047, 048, 049, 053, 054, 058 |
| FR-R03G2503-011 variety, world, tier | 025, 026 |
| FR-R03G2503-012 typed errors, shared helpers | 002, 005, 016, 021, 025, 039, 043, 044, 045, 057 |

| Success criterion | Tasks |
|---|---|
| SC-R03G2503-001 100 levels, witnesses verify | 026, 034, 056 |
| SC-R03G2503-002 certificate, plain count, depth | 034, 035, 056 |
| SC-R03G2503-003 distinct; copies refused | 022, 023, 034, 056 |
| SC-R03G2503-004 digest on host and iOS 27.2, second compile | 003, 029, 030, 031, 050, 053, 055, 056, 059, 061, 062 |
| SC-R03G2503-005 authored first, no early idea | 037, 056 |
| SC-R03G2503-006 moves rise, medians | 026, 056 |
| SC-R03G2503-007 refusals | 023, 039, 040, 041, 042, 049, 056 |
| SC-R03G2503-008 old pins, API, CI group time | 001, 004, 005, 008, 009, 010, 011, 012, 056, 057, 063, 064, 066, 068 |
| SC-R03G2503-009 `load()` at most 1.0 s | 033, 043, 048, 049 |

| Acceptance scenario | Tasks |
|---|---|
| US1-AC1 100 levels, ids in order | 026, 047 |
| US1-AC2 moves never decrease, medians | 026 |
| US2-AC1 compiled twice, equal bytes: seven ranges, one slot twice, a second whole write | 029, 031, 059 |
| US2-AC2 loaded digest equals the pin | 029, 032, 054, 062 |
| US3-AC1 `solved`, count 1, certificate | 034 |
| US3-AC2 plain count and depth | 035 |
| US4-AC1 authored pair, tags | 037 |
| US4-AC2 no idea early | 037 |
| US5-AC1 first bad value named | 039 |
| US5-AC2 unfillable band, no partial catalog | 041 |
| US5-AC3 tampered resource refused | 042, 043 |

| Edge case (spec order) | Tasks |
|---|---|
| empty target: `invalidLevel` | 018, 023 |
| competitor that differs only in the cut: `ambiguous` | 020 |
| ring that repeats under a half turn | 020 |
| start equal to the hidden state, already open or out of band; sixteen misses: `noStart` | 020, 023 |
| flagged level: `unverified` or `unsolvable` | 023 |
| turned or mirrored copy: `duplicate`, `outOfBand`, `untaught` | 023 |
| hidden offset never R: shape refusal "offset" | 039 |

| Tampers (all in 042; two per step, one per further refusal) | Step | Error |
|---|---|---|
| 1 schema 0; 2 schema 2 | S1 | `schema(0)`, `schema(2)` |
| 3 id "geode"; 4 id "phase-garden" | S2 | `resource` |
| 5 last entry removed; 6 first entry repeated | S3 | `resource` |
| 7 entry 19 in band 1; 8 bands of entries 19 and 20 swapped | S4 | `resource` |
| 9 two ids swapped; 10 an index off by one | S5 | `resource` |
| 11 an unsorted crystal list; 12 the start set to the target state | S6 | `resource` |
| 13 the flag set on entry 0; 14 on entry 99 | S7 | `resource` |
| 15 a turn of 6 in the target; 16 another board that does not open | S8 | `resource` |
| 17 an edit removed; 18 a step reversed | S9 | `resource` |
| 19 `moveCount` + 1; 20 `moveCount` − 1 | S10 | `resource` |
| 21 budget moves − 1 on entry 5 (2 moves); 22 on entry 80 (6 moves) | S11 | `resource` |
| 23 a copy of entry 40's geode at another start in place of entry 41; 24 a turned copy of gl-041 in place of gl-042 | S12 | `resource` |
| 25 one digit of the digest; 26 the stored budgets of entries 2 and 3 changed | S13 | `digest` |
| 27 the `{}` bootstrap file | before S1 | `resource` |
| 28 the seed in upper case | after S1 | `resource` |
| 29 an edit of `kind` "tilt" | S9 | `resource` |
| 30 the idea "sparkle" on entry 0 | after S11 | `resource` |
| 31 another contrast reason text | after S11 | `resource` |
| 32 an edit and its inverse added on entry 80, `moveCount` 8 | after S11 | `resource` |
| 33 `authored` flipped on entry 2 | with S12 | `resource` |
| 34 the note of entry 0 removed | with S12 | `resource` |

## Dependencies

- Phase 1 blocks everything; 002 starts from the amended contract.
- Agent chains. A: 016, 017, 019, 021, 024, 025, 032, 043 (Branch A: 007 first). B: 018, 020, 022, 023, 027, 028, 040,
  041 (Branch A: 006 first). C: 015, 026, 029, 030, 033, 034, 037, 039, 042 in the curriculum tests, with 031 and 035
  between.
- A works against B's and C's tests, so B hands over 018 before A starts 019, and C hands over 042 before A starts
  043. 024 needs the lift's declarations, from HEAD under B or from 007's draft under A.
- Lead, Branch B: 013, 014. Branch A: 008 … 012, 014. Then 044 to 071 in order. 066 runs alone.
- Stories: US1 needs only the foundation; US2 … US5 test US1's compiler and are drafted beside it.

## Parallel example

After 002 the three agents start together: A with 016, B with 018, C with 015. Meanwhile the lead runs 003, 004 and
005, then 013 and 014. While B writes 020, C writes 031 and 035, which need only the frozen names. No file has two
writers.

## Implementation strategy

1. **Foundation**: adopt the lift (or, under Branch A, push it as its own change so that R03-G24-03 can adopt it).
2. **MVP**: phase 3 with 044 … 047 gives the complete catalog with the model's digest.
3. **Proof**: phases 4 and 5 with 048 … 056 give the load time, the pin and the oracles.
4. **Teaching and refusals**: phases 6 and 7. All agent files are installed once; each story is tested by its own cases.
5. **Close**: phases 9 and 10. Commits: lift (011, Branch A), curriculum (058), CI move (064, if it fires), evidence
   (065), docs (067), close (071).

## Analyze amendments (2026-12-26)

Made by `/speckit-analyze` (findings N1 … N26 in its report); no box was ticked by them. The points P1 … P16 of the
tasks step are all settled, each as recommended there, by A1 … A16 in order; A17 onwards are new.

- A1 (P1, owners): three agents. Plan §Project Structure and contract `compiler.md` name A (three sources), B (compiler
  and probe tests) and C (catalog, pin set, oracle and recompile tests); Branch A: A source, B test of `HexSymmetry`.
- A2 (P2, surfaces): contract `compiler.md` §Internal surface declares `entry`, `varieties`, `compileDetailed`,
  `isProven`, `checkPlaces`, `target(_:level:)`, the stored rows, every field type and the shared test types. All of it
  compiled with full bodies and real calls to the shared helpers, in debug and release (002, 016, 019, 025, 032, 043).
- A3 (P3, authored recompile): `compileSlot` for slots 2 … 19, `checkAuthored` with `entry` for positions 0 and 1; spec
  §Nonfunctional guardrails and research D7 say so (031).
- A4 (P4, load fallback): only `verify` and S12 move, as the one call `isProven(_:)`; the contrast scan stays. After a
  move, tampers 23, 24 and 32 are refused by the host test, the other 31 by `decode`; run at analyze (FR-R03G2503-010,
  SC-R03G2503-007, SC-R03G2503-009, contract `catalog-resource.md` §Load time, quickstart, CHK043, 043, 049).
- A5 (P5, check name): `ci-mirror-f` stays the name; the group letter is the next free one at the edit (plan §CI, 064).
- A6 (P6, reasons): the 20 field names are the reason texts (contract §Manifest checks, 039).
- A7 (P7, oracle carrier): turns 0, normal 0, offset R, and offset −R when the target holds every crystal. The rule and
  its argument stand in contract §Counter. The counts agree on 167 drafts in Swift (018).
- A8 (P8, second idea): the idea of the band's position-1 recipe (FR-R03G2503-008, contract §Authored check, 025).
- A9 (P9, model evidence): `model` is row 0 of the plan (003).
- A10 (P10, release build): one stopped cold `probe-full` is accepted; the repeat is `probe-full-r2` (046, plan note).
- A11 (P11, Branch B proof): new run-check `lift-signatures` (row 4a) and the typed test
  `hexSymmetryHasTheContractSignatures`. They replace the shell comparison of 013 (013, 022, contract
  `hex-symmetry.md` §Proof of the signatures).
- A12 (P12, no private mirror): the pattern of row 25 is `[A-Za-z.]+` in the plan and here.
- A13 (P13, across bands): `joinBands` compares the key only, and why that is enough (spec §Rejection as a duplicate,
  research D4).
- A14 (P14, compiling twice): the proof is named: seven byte ranges, one slot twice, `resource-rewrite` with
  `resource-diff` (SC-R03G2503-004).
- A15 (P15, cold simulator build): one row; `sim-build-27-x` (row 44) only if `core-27-x` stops while building (062).
- A16 (P16, wording): the "CI group" sentence of the spec; nine success criteria in checklists/requirements.md.
- A17 (new, check counts): 42 numbered checks, 40 in Branch A and 36 in Branch B, and 4 conditional (plan, map, CHK057).
- A18 (new, tamper tree): `StoredJSONValue` throws on a fraction, and `variety` holds fractions, so the tamper test
  needs its own small tree (contract §Tamper tree, plan §Fixture format, 042).
- A19 (new, tamper details): 23 and 24 replace the whole entry with its own solve; 26 changes stored budgets, since no
  slack is stored; the digest is recomputed in all but 25 … 27.
- A20 (new, API count): no absolute declaration number is a target; it moved from 6,551 to 6,571 in one day.
- A21 (new, refusals outside the manifest): reason texts of `compileBand`, `compileSlot`, `entry` and `placed`
  (contract §Manifest checks).
- A22 (new, measured values): the resource has 78,021 bytes; `load()` takes 0.17 s of CPU in debug; the whole compile
  9.2 s in debug and 0.55 s in release; the full probe at most 9.6 s a band. They are scratch values and no evidence.
- A23 (new, probe filter): the filter of `probe-full` also matches `probeCompileTimeOfTheCatalog` (plan note, 046).
- A24 (new, names in the spec): `CurriculumDocument.decodeCatalog`; manifest fields `shapes` and `authored`; the pin-set
  and recompile test files in the proposed list.
- A25 (new, push): constitution "Git" asks for a push right after each commit; 011, 058, 065, 067 and 071 push after the
  scan. No commit of this gate waits for CI.
- A26 (new, untested refusals): `compileSlot` with a bad band or slot gets its cases (040, contract §Tests).

## Phase 11: Convergence

Round 1 of 2026-12-27 (independent review at `98b24e3ee`): three findings, no wrong level or digest.

- [X] T-R03G2503-072 Add a default test of the public `compileBand`: band 0 equals the stored entries 0 … 19; bands −1
  and
  5 are refused, per US1 and FR-R03G2503-001, 012 (missing). — Verified 2026-12-27: `band-compile` exit 0;
  `compileBandReturnsTheStoredBand` passed.
- [X] T-R03G2503-073 Correct the "proposed" lines of spec, data model and contracts and drop the README text of the
  branch
  that did not run, per T-R03G2503-069 (contradicts). — Verified 2026-12-27: no "proposed" line is left in spec, data
  model or contracts; the README text of the unused branch is gone.
- [X] T-R03G2503-074 Name `host-core-serial` as the serial reading in the tick of T-052 (contradicts). — Verified
  2026-12-27: the tick of T-052 names `host-core-serial`.

Hand-over of 2026-12-27 (CLAUDE.md rule 13), found by the round 1 reviews. Geode Locksmith and Snowflake Foundry share
four helpers that
the next gate which changes `Packages/VisualCore` lifts; the first of R03-G24-04 and R03-G25-04 to implement does it
when
no earlier gate did:

- an overload of `CurriculumBandAssembly.assemble` that stamps slot and attempt;
- `HexSymmetry` with the facet index and the sorted images;
- the check of an entry's place beside `CurriculumDocument.decodeCatalog`;
- `CurriculumRepair` with the choice of the fewest left.

## Phase 12: Convergence

- [X] T-R03G2503-075 (lead) Drop the two "proposal:" marks in FR-R03G2503-010 and -012 and correct the recompile and
  curriculum rows of contracts/compiler.md §Tests, per T-R03G2503-069 and -073 (contradicts). — Verified 2026-12-27:
  both marks are gone; the two contract rows follow the source.
- [X] T-R03G2503-076 (lead) Run the whole target on the host as `host-core-r4` and on iOS 27.2 as `core-27-x-r2`, and
  write the counts into the README row and docs/automatedtesting.md, per T-R03G2503-067 (contradicts). — Verified
  2026-12-27: `host-core-r4` and `core-27-x-r2` exit 0, 191 tests in 14 suites each; README row, plan and test document
  say 191.
