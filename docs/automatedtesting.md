# Automated testing in VisualCore

How VisualCore's code is tested automatically, how a test run becomes evidence for a gate, and what was learned while
building the experiences. This file is kept current: every gate that changes a test tool, a test rule or teaches a
new lesson updates it (CLAUDE.md, section 4). Older simulator-specific lessons from the first app campaign are in
[testing/simulator-test-lessons.md](testing/simulator-test-lessons.md); they still apply.

Last updated: 2026-12-27 (touch input of R03-G20-06 and the scene of R03-G24-04; the Round 4 shader pieces of R04-F05; the regression suites of R03-G16-09; touch input of R03-G17-06, R03-G18-06, R03-G19-06 and
R03-G21-06; the scene of R03-G25-04; the looks of R03-G20-05 … R03-G23-05; the looks of R03-G17-05, R03-G18-05 and R03-G19-05, the curricula of R03-G24-03 and R03-G25-03; R03-G16-08 Color Vaults saves and two shared lifts; R04-F04 Round 4 geometry audit and four mesh builders;
R04-F03 Round 4 math audit and four exact kernels with model-equal replay hashes; R03-G16-03,
R03-G17-03, R03-G20-03 and R03-G21-03 curricula, R03-G20-03 with the `CellGrid.stepImage` and `ShuttleStep.starts`
lifts, R03-G21-03 with `IndexPermutations`; R03-G19-02, R03-G20-02, R03-G21-02, R03-G22-02, R03-G23-02, R03-G24-02 and
R03-G25-02 solvers, two block-search lifts and the unit-cost dial search; R03-G16-04, R03-G17-04, R03-G18-04 and
R03-G19-04 scenes, `Mesh.sectorRing`, `MeshOutline.hueGlyph`, `LatticeLayout` and `MeshOutline.glyphShape`; R03-G16-06's
touch input, R03-G20-04's, R03-G21-04's, R03-G22-04's and R03-G23-04's scenes with `Mesh.beads` and `MeshOutline.star`, R03-G22-03's and
R03-G23-03's curricula; R03-G16-07's marks and guide; R03-G16-05's
GLSL look and `LitShading.lamp`; Polar Waveglass and Color Vaults in CI group d, Photon Orchard, Snowflake
Foundry and Geode Locksmith in group a, Pendulum Timeglass and Time-Lock Labyrinth in group e, Aurora Geode in group h (132 s); on 2026-12-26 group a took 337 s, d 329 s,
e 290 s and f 94 s; group c reached 455 s, so Phase Garden and Moire Observatory moved to a new group g; then c 315 s and g 150 s, 277 s with Moire Observatory's scene; on 2026-12-27
Moire Observatory moved to a new group i, R03-G22-06, and Snowflake Foundry from a to h, R03-G24-04; that day's mirrors:
a 355 s, c 350 s, f 102 s, h 249 s, i 183 s).
games with unchanged pins, reason-coded catalog errors, witness-built save states; R03-G05-06: shared carry flow, selection highlight, input ranges and input host adopted by
four games with unchanged probes, a test entry with touch keys, a fixture of named parts; R03-G05-05: lit-game lifts with byte-equal probes, sheen at the edges; shared radial gradient and flash counter, disc codes in uv.x, hue by chroma angle, a
probe of the class constants first; R03-G05-04: five shared scene helpers proven byte-identical by four pinned scene digests, a
vertex probe before the detail rows, a stock bound on the largest board; R03-G05-03: shared curriculum helpers proven byte-identical by four stored curricula, a
fifth stored curriculum; R03-G05-02: shared bounded stacks, a monotone tray checked at every depth, lifts-first witnesses, noContrast only from a solving start; R03-G05-01: shared cell grid adopted by Colorfall Canyons, a fifth core target, pins predicted by an independent model; R03-G04-10: presenter lifts adopted game by game before the fourth candidate; R03-G04-08: shared core parts lifted before the fourth save, blocked save states
found in the catalog, pins mandatory once set; R03-G04-07: aspect-aware first view, shared clue-uniform writer, clause helpers,
pinned progress digests; R03-G04-06: shared applied count, selection uniform, quiet time outputs, portrait
framing probe; R03-G04-05: shared look encoding and travelling wave, interference in uv.x, class order
before the glow, a lift-spread rule for thirds; R03-G04-04: shared membrane strip, seam-duplicated rings, the sweep checks every stored
level; R03-G04-03: shared curriculum text, a solve probe before the shapes, a screened brute
force and certify for the class limit; R03-G04-02: shared ring turns, solver constraints from the judge's tick code, the set
count behind the play check; R03-G04-01: a fourth core target, the shared standing mode and course judgement adopted with pins unchanged; R03-G03-10: shared scenario builder, script-read nudges, pinned products and registered ids before the app run; R03-G03-09: six regression lifts, serial timing of the 10 s bound, RECORD fails closed; R03-G03-08: lifted save parts, merge and watching; R03-G03-07: shared hue clue and its GLSL twin, stills env outside argv, celebration writer; R03-G03-06: shared twist flow, highlight hue read on the lift; R03-G03-05: shared hue parity and lit part drawing, hue in uv.x, the retire bound in a rebuild count, fit before the encoding; R03-G03-04: shared coverage mask and part drawing, welded tubes, keyed turn; R03-G03-03: shared band filler and stored JSON value, write-then-pin resource, tune the manifest for the class limit, zsh loops; R03-G03-02: shared product search, certificates and replay chain, one name per run-check; R03-G03-01: shared hue kernel, RECORD pins, typed array before `#expect`; X-R03-G02: one case per shared state; R03-G02-10: shared scenario plan and script, probes chosen from a drawn frame; R03-G02-08: shared persistence pieces, aided flag, worst-case save; R03-G02-06: package test ids, still hue reading; UA-F08: purchase tests, entitlement fixtures, partial-lock notice; R03-F02: renderer audit; R03-F03: math kernels; R03-F04: geometry; R03-F05: surface shading; R03-F06: batching and picking; R03-F07: level generation and proofs; R03-F08: touch, camera and accessibility; R03-G01-01: round-three game Cores; R03-G01-02: solver brute force and replay digests; R03-G01-03: stored curriculum resource; R03-G01-04: GL stills with a CPU coverage reference; R03-G01-05: shader twin parity, GL-mask still statistics, WCAG flash count; R03-G01-08: checked-state restore, kept-solution replay, privacy audit; R03-G01-09: golden frames, shader pins,
session transcript, regression command; R03-G01-10: scenario manifest, package hashes, device-claim scan; R03-G02-01: a second round-three core target; R03-G02-02: brute-force cost in debug builds; R03-G02-03: per-band curriculum check; R03-G02-04: loop period, mesh-sweep cost; R03-G02-05: shared lighting parity, encoded peak measure, one flash limiter).

## 1. What is tested, and where

| Layer | What it covers | Where the tests live | How they run |
|---|---|---|---|
| VisualCore host tests | Pure Swift framework code: math, simulation, scenes, persistence, the experience contract | `Packages/VisualCore/Tests` (Swift Testing) | `swift test --package-path Packages/VisualCore [--filter <Suite>]` on the Mac |
| Rendering and host tests | GPU code on the OpenGL ES → ANGLE → Metal path, the experience shell, session and host view (including the canvas overlay slot, `CanvasOverlayTests`) | `Packages/VisualCoreRendering/Tests` | `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing <Target/Class …>` |
| Experience core tests | Each experience's GPU-free rules (state, codecs, catalogs, solvers, fixtures) | `Packages/Experiences*/<Experience>/CoreTests` (Swift Testing) | `xcodebuild_package.py --package Packages/ExperiencesCreative --scheme ExperiencesCreative-Package --destination sim-27.2 --action test --only-testing <Experience>CoreTests` |
| Experience tests | The adapter core, scenario manifest, presenter (real frames read back on the simulator), controls and session | `Packages/Experiences*/<Experience>/ExperienceTests` (XCTest and Swift Testing) | the same command with `<Experience>ExperienceTests` |
| App unit and UI tests | The one app: registry, catalog, store, launch, per-experience UI flows | `Apps/VisualCore/Tests/Unit`, `Apps/VisualCore/Tests/UI` | `scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27 [app-ui-ios27-<chunk>]` (wraps `scripts/xcodebuild_app.py`) |
| Verification runner | Every experience's scenario manifest played in the real app: launch, input, completion, rejection, save/restore, reset, suspend/resume, teardown/re-entry, cancelled preparation, fixtures | `docs/verification/<id>/summary-<runtime>.json` (results) | `scripts/verify_experiences.py --only <id> --runtime 27 [26]` |
| Lock run (UA-F12) | One commit rebuilt from nothing: every piece of a lock set (host, package, rendering, app build, scenario halves, app unit, UI chunks, audits, release) rerun fresh, each under 540 s | `docs/verification/lock-*.json`, `implementation-lock-100.json` (manifests, schema 1) | `scripts/verify_experiences.py --lock <set> --plan / --piece <name> / --next / --manifest` |
| Repository checks | Steering documents, docs, contracts, packages, public API, licences, privacy, release copy | `scripts/` | `validate_autocreator.py`, `validate_docs.py`, `check_app_contract.py`, `check_experience_packages.py`, `check_public_api.py`, `check_documented_api.py --sources <dir>`, `test_scripts.py` |
| ProjectM reference regression | The seven-step reference regression of the pinned submodule | `External/projectm-ios` (read-only) | in two chunks, only at X gates |

Simulators are chosen by runtime (`sim-27.2`, `sim-26.5`), never by an identifier from an old log. Simulator results
are never device evidence; device runs wait for `ImplementationLock-100`.

## 2. From a run to evidence

1. **Every evidence command runs through an attested check:**
   `python3 Tools/python/desktop_runbook.py run-check --stage <gate> --timeout 600 --name <check> -- <command>`
   (legacy gates) or `python3 scripts/migration_ledger.py run-check --gate <X-…> --name <check> --timeout 600 -- <command>`
   (unified-app gates). It writes the log to `.autonomy/logs/<gate>.<check>.log` and an attestation with the exit code
   to `.autonomy/checks/<gate>.<check>.json`.
2. **Read `exit=` before using a check.** A failed check is kept, never overwritten; the rerun gets a new name
   (`<check>-2`). A task is ticked only after its proof passed, with `scripts/tick_task.py`, which appends
   `— Verified <date>: <evidence>` and commits.
3. **Seal and record:** `desktop_runbook.py seal --stage <gate>` collects the passing attestations (failed attempts are
   listed as skipped) into `.autonomy/evidence/<gate>.json`; `record` verifies them and passes the gate.
4. **Push** only through `python3 scripts/prepush_scan.py --push`, which scans outgoing commits for device
   identifiers, team ids and secrets. CI (`.github/workflows`) then reruns the repository and package checks; it is
   checked with `gh run list --workflow ci --limit 2` and never waited on.

## 3. The rules every test follows

- **Short tests.** Each test well under 10 s (UI tests under 60 s); no soak, endurance or long replay runs. Measure a
  short run and bound the rest by arithmetic; long-duration measurements belong to the device campaign.
- **No wall-clock assertions.** CI runners are about three times slower than the reference Mac. Anything timed takes an
  injected clock (for example an announcement limiter) or is asserted only by count and arithmetic.
- **Game Cores run on the host.** `swift test --package-path Packages/ExperiencesRound02` runs the round-two games'
  pure Cores (rules, levels, solvers) on macOS in seconds, locally and on CI; their Experience targets (UIKit, GL) are
  tested on the simulator from each game's renderer feature on.
- **Round-three game Cores** (R03-G01-01, 2026-12-03). `swift test --package-path Packages/ExperiencesRound03` runs
  them on the host (CI job `round03-host-tests`, two halves by game since R03-G07-04, three parts since R03-G09-04,
  four since R03-G14-03 with group d for the stored curricula of Spectrum Garden, Surface Sonata and, since R03-G15-03,
  Interference Orchard; nine groups, a to i, since R03-G22-06, where Moire Observatory alone is group i);
  on the simulators the package's
  scheme is `ExperiencesRound03` while it has one product (`--only-testing HarmonicHelixCoreTests`), and becomes `ExperiencesRound03-Package` only once it
  has several. Pinned fingerprints and trace hashes are recorded after two agreeing host runs and, where possible,
  cross-checked against an independent model of the integer kernel.
- **Package test ids and swift-testing** (R03-G02-06, 2026-12-03). `scripts/xcodebuild_package.py
  --only-testing` takes several ids after one flag (`--only-testing A/B C/D`); a repeated flag used to replace the
  first, so a run quietly covered one class (it slipped again at R03-G05-05), and since R03-G05-05 a repeated flag adds
  its ids. It refuses a method id: a swift-testing method needs its
  trailing `()`, so run the whole suite instead (a filter without `()` runs 0 tests and exits 0, so read
  `Test run with N tests` before ticking). A shared still asserted against a twin-measured hue bound may fail through
  glow and blends; assert what the still can show (the hue moving towards the role) and keep the bound on the twin.
- **A second core target in the round-three package** (R03-G02-01, 2026-12-03). Ripple Clockwork's rules are the
  target `RippleClockworkCore` (tests `RippleClockworkCoreTests`): `swift test --package-path
  Packages/ExperiencesRound03 --filter RippleClockworkCoreTests` on the host, and on the simulators
  `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2 --action test --only-testing RippleClockworkCoreTests` (and sim-26.5). Its judgements are
  checked against a dense brute force written in the test (1/8-tick samples, exact `Int64` distances); a chord
  soundness test samples the curve at 1/64 tick and must ask for the next sub-tick at depth 0 (tick + 1), since a
  depth-0 tick has no sub-tick 1.
- **Shared hue parity, a shared lit part drawing and a hue carried in uv.x** (R03-G03-05, 2026-12-04).
  `VisualCoreParameters/HueWheel.swift` (`HueWheelTests`, host) and `vc/hue.glsl` (`HueParityTests`, simulator:
  `--only-testing VisualCoreRenderingTests/HueParityTests`) prove the wheel and its GLSL twin within 1/255 on both
  runtimes; `LitPartDrawingTests` covers the keyed lit drawing. Prism Symphony carries each voice vertex's fractional
  hue step ÷ 12 in uv.x, so the shader colours by the shared wheel and the host twin `PrismShading.shade` is compared
  cell by cell (`PrismSymphonyLookParityTests`, 11 cases, worst 1/255). A rebuild count after several detail changes
  must allow for the shared retire bound: more than 16 superseded renderers release everything at the next sync, and
  the draw syncs once more in the same frame, so the frame that crosses the bound rebuilds the changed parts and then
  every part and program once. A plain channel clamp of a bright emitter turns its HSV hue (a blue voice read 22° off);
  fit the colour towards its own grey before the encoding, which keeps hue and luminance. `swift-testing` ids are not
  accepted by `xcodebuild_package.py --only-testing`; run the whole class.
- **A shared twist flow and a highlight hue read on the lift** (R03-G03-06, 2026-12-04).
  `VisualCoreScenes/TwistControlGesture.swift` (`TwistControlGestureTests`, host) holds the pointer flow Ripple
  Clockwork and Prism Symphony share; Ripple's interaction digest stays pinned as proof of the adoption. Prism's input
  view is tested against its pure controller through `send(_:)`, `perform(_:)` and `performAccessibility(id:action:)`
  (`PrismSymphonyInputTests`, simulator), the highlight twin cell by cell (`PrismSymphonyLookParityTests`, worst 1/255)
  and the selection stills under `TEST_RUNNER_VC_WRITE_STILLS` (`docs/apps/prism-symphony/stills-input/`, identical on
  both runtimes). The hue of a highlighted glass pixel is not the role hue: the pixel also holds the thin film and the
  specular (21–27° off). Measure the hue of the lift instead, the mean linear colour with the highlight minus the mean
  without it (4–8°); a part whose highlight only adds colour keeps the lit-pixel check (the ring, 3–4°). A stills folder
  may hold a `SHA256SUMS` file (`shasum -a 256 *.png`); `scripts/compare_stills.py` then also fails when a compared PNG
  is missing from it or differs.
- **A shared coverage mask, a shared part drawing and welded tubes** (R03-G03-04, 2026-12-03).
  `VisualCoreScenes/ProjectedCoverage.swift` (`ProjectedCoverageTests`, host) is the CPU still reference that Ripple
  Clockwork, Harmonic Helix and Prism Symphony stills now share; its dilation and erosion are separable, since the lit
  stills grow 1,290-cell masks by 16. `VisualCoreRendering/PartMeshDrawing.swift` (`PartMeshDrawingTests`, simulator:
  `--only-testing VisualCoreRenderingTests/PartMeshDrawingTests`, the target name is required in that package) is
  proven again through Ripple's geometry drawing. Mesh validation welds equal positions, so capped tubes merged into
  one part must never share an end point or a start direction: two bridges from one centre, or an A–C link through
  the middle lane's midpoint, gave non-manifold edges; the 800-scene sweep (100 levels × start and target × 4 tiers,
  one `PrismSceneCache` per level, about 13 s) and six hand-built edge levels catch it. A regular n-gon turned by
  2π i ÷ n is identical, so a turn test needs a keyed outline; the tests check the key vertex.
- **A shared band filler, a shared stored JSON value and a third stored curriculum** (R03-G03-03, 2026-12-03).
  `VisualCoreSimulation/CurriculumBandFiller.swift` and `StoredJSONValue.swift` are tested by
  `CurriculumBandFillerTests` (a recording closure proves the per-level and per-attempt seeds) and
  `StoredJSONValueTests`. A lifted helper is proven by its adopters: Ripple Clockwork fills its bands through the
  filler, and Ripple and Harmonic Helix store their curricula with the shared JSON value, with every per-band
  byte-equality test and pinned digest unchanged (`--filter "HarmonicHelixCoreTests|RippleClockworkCoreTests"`).
  Prism Symphony's `PrismSymphonyCurriculum.json` is written with `VC_WRITE_CURRICULUM=<path>` (the write run's
  resource loads fail by design, since the bundle still holds the old file), then pinned after a second run agrees.
  A suite above the 30 s class limit is tuned in the manifest, never in the checks: band 5's lists of 6 (46,656
  settings) took 49.6 s, lists of 5 (15,625) take 24.9 s. In zsh `set -- $n` does not split a string, so a loop over
  run-check argument strings runs nothing; write each run-check out.
- **A shared product search, refutation certificate and replay chain** (R03-G03-02, 2026-12-03).
  `VisualCoreSimulation/ProductRefutation.swift` (`ProductSearch`, `RefutationChecker`) and `FingerprintChain.swift`
  are tested by `ProductRefutationTests` and `FingerprintChainTests` (`swift test --package-path Packages/VisualCore
  --filter VisualCoreSimulationTests`; simulators with `--only-testing VisualCoreSimulationTests`). A game solver on the
  search is proven three ways: equal to a brute force over every setting with the public judge only, equal to its own
  plain enumeration (every constraint checked at the full depth), and by its certificate re-checked from the level
  alone with tampered copies refused. Harmonic Helix and Ripple Clockwork moved their replay digests onto the chain
  with every pinned digest unchanged (`--filter "HarmonicHelixCoreTests|RippleClockworkCoreTests"`), and their package
  manifests were rewritten with `check_package_manifest.py --experience <id> --write`. A run-check name is used once:
  after a "RECORD" run, the pinned rerun takes a new name (`host-core-r3`).
- **A fourth core target, shared standing waves and a shared course judgement** (R03-G04-01, 2026-12-04).
  - Harmonic Archipelago's rules are the target `HarmonicArchipelagoCore` (tests `HarmonicArchipelagoCoreTests`, filter
    `HarmonicArchipelagoCoreTests`).
  - `GridPoint`, `StandingMode` and `PolylineCourse` moved into VisualCoreMath. Their suites are `GridPointTests`,
    `StandingModeTests` and `PolylineCourseTests`; on the simulators run them with `--only-testing
    VisualCoreMathTests/<suite>`.
  - Harmonic Helix and Ripple Clockwork adopted them. The proof that nothing changed is their unchanged pins
    (`--filter "HarmonicHelix|RippleClockwork"`), plus `check_package_manifest.py --since <base> --allow <files>`,
    which names exactly the adopted files.
  - Deleting a type that a module declared can break files that never imported its new home module, the tests
    included. Grep the users and add the import, as `RippleClockworkSolver.swift` and its tests needed.
  - A canonical JSON literal in a test must itself be in sorted key order ("bridges" sorts before "budget").
- **One hue-clue writer, clue variant programs and a hint proof by first moves** (R03-G05-07, 2026-12-05).
  - `HueClueUniformsTests` (VisualCoreRendering, both simulators, `--only-testing
    VisualCoreRenderingTests/HueClueUniformsTests`) pin the six writes and the fail-closed switch. Prism Symphony's
    look parity, lit still, guide and golden frame suites on sim-27.2 prove its delegation changed no frame.
  - Spires draws clues with two more program classes (7 and 8, `#define CAS_CLUE`) instead of a runtime branch in the
    base beam program, so classes 0 … 6 are unchanged after preprocessing; one pass of the Spires look parity, lit
    still, still and input suites on sim-27.2 proves the R03-G05-05/06 stills byte-identical.
  - `ColorAlchemySpiresFeedbackTests` print `PROBE hint-solves 100/100`: from each level's start, follow the level-2
    hint's move and ask again until the hint says ready, then check. A hint by first witness move never meets a
    `trayEmpty` refusal, which a whole-plinth target could.
  - `ColorAlchemySpiresFirstViewTests` print `PROBE first-view 200/200` (every base top and tray pad 22 points inside
    in both phone orientations). A new cell value clause is pinned twice: the interaction test's reference builds it
    by its own hue walk, and the first-view test pins four hand-computed values.
  - A wording two modules need has one owner: the cell name lives in Core (`SpireGuideFeedback.cellName`) and the
    Scene label delegates, because the Core target cannot import Scene.
  - A sentence several games show lives once in `GuideSentences` (VisualCoreSimulation, which every Core and Scene
    target can import); `GuideSentencesTests` pin the bytes, and each game's own feedback and clue suites, unchanged,
    prove the delegation kept its wording.
- **A shared load-once catalog cache and a restore check by drive tree** (R03-G06-08, 2026-12-06).
  - `BundledCatalogCacheTests` (VisualCore host, `--filter BundledCatalogCacheTests`) pin the load-once rule: one
    loader call over three reads, the same typed failure on every read, first-match level lookup. The five adopters'
    unchanged suites (`adopt-a`: Helix, Ripple, Prism; `adopt-b`: Archipelago, Spires) and their rewritten package
    manifests are the proof that every save byte, digest, refusal code and control list stayed the same.
  - Gradient Locksmith's persistence suites (`--filter
    'GradientLocksmith(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`, host and both
    simulators) accept every offset setting the drive tree reaches by budget-bounded free-wheel turns on gl-081 and
    gl-082 (`PROBE drive-tree-offsets`, 649 and 1,665 settings) and refuse each with a geared follower bumped one step.
  - The 12 saved states are built from catalog witnesses and named turns only; their save and state digests were
    pinned after two agreeing host runs, and the pins test fails on an empty pin, so a skipped comparison cannot pass.
  - `PROBE offline-completion 100/100 bytes=39908` and `PROBE worst-case-save bytes=55500` (800 kept actions at their
    longest form) are printed, not timed on CI. `GradientLocksmithPersistenceStillTests` (simulator) prove the restored
    gl-081 and the last watched step of gl-041 byte-equal to their directly drawn frames.
  - A control count in a plan is checked against the shared tail: `PuzzleCoreParts.tailControls` gives 11 ids, so a
    game with one game control has 12 (the research said 13 while listing 12).
- **The sixth candidate and fifteen lifts adopted by five games** (R03-G06-10, 2026-12-06).
  - A read-only copy check of the five earlier games' presenter, scenario and test files found fifteen repeated
    pieces (Q1 … Q8 in the presenters, S1 … S7 in the scenarios and test files); each was lifted with its own tests
    first, then adopted by one game at a time: its manifest regenerated and `git diff --exit-code`, its presenter
    and fault suites on iOS 27.2 and 26.5 through its regression script, its package manifest `--write` and the
    `--since HEAD --allow <adopted files>` delta, one commit per game.
  - An adoption may add a file (each game's empty `PuzzleTutorialText` conformance). The delta check accepts
    `unlisted <path>` of an allowed path as well as `changed <path>`; stage the new file before `--write`, since the
    manifest lists tracked files only.
  - Two agents drafted the same shared test helper enum in two files; merge them into one file
    (`GradientLocksmithShellTest.swift`) before the first build, and prefer the helper that calls code the test
    target can see (a constrained `ScenarioScript` extension's static is not a member of the scenario enum).
  - `xcodebuild` refuses an existing `-resultBundlePath`: give every attempt its own `--result-name`.
  - A scene test that does not touch the adoption timed out at 180 s under a load average of 10 (several agents and
    a host build running); the same run passed on a rerun with the load gone. Read the failing test's name before
    suspecting the change.
- **A sixth game's regression and the shared memory frame** (R03-G06-09, 2026-12-06).
  - A read-only copy check of the five earlier games' regression files found the memory frame (`frame(_:_:)`: read
    the footprint, record, print `PROBE memory`, stop early or summarize) word for word in all five; it is now
    `FootprintCycles.recordMessages` (VisualCoreTestSupport, `FootprintCyclesRecordMessagesTests`), and the five
    memory suites adopt it with the same 12-cycle `PROBE memory` lines on iOS 27.2 and 26.5.
  - Gradient Locksmith's regression (`python3 scripts/gradient_locksmith_regression.py`, parts host, sim27, sim26,
    memory, stills) replays all 100 witnesses inside their budgets, names each catalog and geometry alteration, pins
    21 golden frames and 14 shader sources (part and backdrop vertex stages, twelve fragment classes), keeps 36
    per-tier parity grids within their twin, runs a 12-checkpoint session (drag, VoiceOver adjust, check, undo,
    solve, save, restore, watch) and 12 open-close cycles with a flat footprint; the stills of both runtimes differ by
    0/255.
  - A test that needs a twist against the ring's sense passes `direction: -1` to `ScenePointerScript.twist` (lifted
    in this feature) instead of mirroring the loop in a test file.
  - `run-check` takes one name per attempt: a rerun after a fix (here the stills, first written with a relative
    `TEST_RUNNER_VC_WRITE_STILLS` into the simulator's own data folder) gets a new name, and the failed attempt stays
    on record. Export the absolute stills path before `run-check`, so the attested argv carries no `/Users/` path.
- **A seventh candidate and the shared include that moved under older pins** (R03-G07-10, 2026-12-06).
  - Gradient Locksmith's `shaderSourcesMatchTheirPins` and `goldenAlterationsAreNamed` failed after R03-G07-06
    extended the shared `vc/highlight.glsl`: its pins hash the expanded sources, so a change to a shared include
    stales every includer's pins while their golden frames stay byte-equal. Re-pin from the failing run's
    `PROBE shader-digest` lines and rerun every includer's regression (`--only sim27`, `--only sim26`) after any
    edit to a file under `vc/`.
  - A commit message says "pass" only after the run-check printed `exit=0`; the one slip here is logged in the
    implement amendment log (I5) and corrected by the next commit.
  - Script test classes run through `python3 scripts/test_scripts.py <Class.method>`; `python3 -m unittest
    test_scripts.…` from the repository root cannot import the module.
  - A new experience's three products must be added to `UnifiedAppTargetTests`' linked-products list in
    `scripts/test_scripts.py`, or the script tests fail once `project.yml` links them.
  - `check_package_manifest.py` accepts dotted pin names (`bessel-fountain-crowns.frag`); a manifest row lists every
    pin the game's golden test declares.
- **A seventh game's regression with nothing new to share** (R03-G07-09, 2026-12-06).
  - Bessel Fountain's regression (`python3 scripts/bessel_fountain_regression.py`, parts host, sim27, sim26, memory,
    stills) replays and re-solves all 100 witnesses (`PROBE regression band=<b> levels=20 failures=0`), names each
    catalog alteration (bf-037 budget 8 → 4 gives `budget` and `witness`; the layout alteration is found by search,
    `PROBE geometry-alteration bf-001 crown-up-0`), pins 21 golden frames and 16 expanded shader sources, keeps 48
    class × tier parity grids within 2/255, runs a 12-checkpoint session and 12 open-close cycles (+98,304 bytes,
    flat from cycle 4); the stills of both runtimes differ by 0/255.
  - A drag against the solving direction on a dial without a twist ring uses `ScenePointerScript.drag` with a
    negative step: `twist` ignores its direction when there is no ring.
  - The copy check of the six earlier games' regression files found only import lists and session-host constants in
    common, so no shared file changed and no earlier game was rerun beyond `--only host`.
  - Pin names may be the shader file names (`bessel-fountain-crowns.frag`); a pin starts as "RECORD" and the write
    run's `PROBE shader-digest` lines fill it.
- **A crystal that comes back exactly, and a commit that enters no history** (R03-G08-08, 2026-12-11).
  - A closed-form restore check is proved against a breadth-first enumeration, not trusted: for pp-001 … pp-004,
    pp-081 and two synthetic levels built through the decoder, every (setting, moves) pair is valid exactly when a
    play of ±1 dial turns reaches it (`PROBE restore-enumeration`, at most 8,448 pairs, under a second). The parity
    rule (an odd slack only on a ring of 3) was found by the plan and is what the enumeration checks.
  - A shared trace must match the play's own history: Phase Prism's commit records nothing, so a dial step, a failed
    check and an undo lost the kept solution until the lift L2 (`TraceableAction.commitEntersHistory`, default true,
    proved unchanged for the seven earlier games by their save, core and solutions suites, `adopters-l2`). An agent's
    test written from the play's rules, not from the shared code, found it.
  - Measure the largest honest save before deciding on a limit: `PROBE worst-case-save bytes=38835` (741 actions)
    stays under the shared 65,536, so Phase Prism declares no limit of its own.
  - The lift L1 (`PuzzleMoveResult.init(_:_:reason:solved:)`, `PuzzleMoveResultTests`) replaced six identical
    `perform(_:on:)` bodies; the six games' save and core suites with no test file changed (`adopters-a`,
    `adopters-b`) are the proof. Phase Prism's persistence suites: `--filter
    'PhasePrism(Solutions|PlayRestore|PrivacyAudit|Save|ExperienceCore)Tests'` on the host, plus
    `PhasePrismPersistenceStillTests` on both simulators.
  - Simulator result bundles are named per gate (`--result-name g0808-persist-27`): a name used by an earlier gate
    makes xcodebuild stop at once with exit 64.
- **An eighth game's regression and two lifts proven by the adopters' probes** (R03-G08-09, 2026-12-11).
  - Phase Prism's regression (`python3 scripts/phase_prism_regression.py`, parts host, sim27, sim26, memory, stills)
    replays and re-solves all 100 witnesses (`PROBE regression band=<b> levels=20 failures=0`, `PROBE core-witness
    solved=100/100`), names each catalog alteration (pp-037 budget 7 → 3 gives `budget` and `witness`; the layout
    alteration is found by search and pinned: pp-021 with trap 0 removed names `fewest`, `moves`, `target` and
    `unique`), pins 21 golden frames and 20 expanded shader sources, keeps 32 class × tier parity pairs within 2/255,
    runs a 12-checkpoint session and 12 open-close cycles (+131,072 bytes); the stills of both runtimes differ by 0/255.
  - The copy check of Bessel Fountain's regression files found two pieces a fourth game would copy: lift Q1
    (`ParityGrid.pair`, `everyPair`, `pairs`, `tierCases`, the class × tier bookkeeping) and lift Q2
    (`GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` and `programs(count:name:)`). Color Alchemy Spires,
    Gradient Locksmith and Bessel Fountain adopted them with every `@Test`, `#expect` and PROBE line byte-equal. The
    proof is a baseline run of the six suites on the unchanged tree (`adopters-before-sim27`, `-sim26`): after the
    adoption the 191 `PROBE look-parity` lines are equal as sorted sets on both runtimes, and every golden and shader
    pin still matches. Sealed logs of an earlier gate are no baseline: the suites and shared includes changed since.
  - A one-vertex function forwarding to an array-of-closures form needs `withoutActuallyEscaping`: an element of an
    array is an escaping closure, the parameter is not.
  - A new coverage test (`classTierGridsMatchTheTwin`) compares the listed pairs with `everyPair(slots: 0 ..< 8,
    tierCount: 4)`; the backdrop grids are skipped through a nil slot, so its slot (32) never enters the set.
  - Stills are written only through an exported `TEST_RUNNER_VC_WRITE_STILLS`, never in the argv, so no absolute path
    reaches an attestation. The write runs of the manifest and the transcript (`TEST_RUNNER_VC_WRITE_GOLDENS=1`) are
    not attested.
  - The session's `undo` checkpoint is pinned from the first run: after a failed check, undo returns to phase 0 with
    one move spent, because a commit records no history.
- **An eighth candidate, five copy-check lifts and a play that takes one action per tick** (R03-G08-10, 2026-12-11).
  - The copy check of Phase Prism's planned presenter, scenario and test files against the seven earlier games found
    five pieces it would copy: C1 `ArchivedScenarioChecks.compatibilityRows`, C2 `rejectionCarries`, C3
    `PresenterChecks.witnessWin`, C4 `ScenarioScript.stablySorted` and C5 `firstUnsolvedPair`. Gradient Locksmith and
    Bessel Fountain adopted them one game at a time; each adoption is proven by its scenario manifest rewritten
    byte-identical and its presenter PROBE lines equal, as sorted sets, to a baseline run of the unchanged tree on
    both runtimes (`adopters-before-sim27`, `-sim26`), and the seven earlier manifests are regenerated with 0 bytes
    of difference.
  - Phase Prism has no `level-failed`: its Failure rows are open-ended (the first unsolved (f, f⁻¹) pair, the rest
    of the budget alternated, the commit accepted and open, the pair's move refused `budgetExhausted`), never
    `failOnFirstUnsolvedPair` or `spendAndFail`.
  - Phase Prism's play refuses an action whose tick is not above its last (`staleTick`), and the shared shell kit
    sent several actions within one engine step: 23 of 29 presenter and fault tests failed on both runtimes. Lift C6,
    `ExperienceShellKit(actionGap:)`, runs that many steps before each action the kit sends; `kit.step(shell)` goes
    before a panel press or a port send, and `ExperiencePortForwarder.beforeEach` and `FaultChecks.pointerActions(…,
    beforeEach:)` step per action and per event. `ExperienceShell.run(steps:)` refreshes the port's summary without a
    new revision, so the one-revision-per-action checks hold. Every earlier game keeps the gap 0; its presenter
    suites and PROBE lines are unchanged (`c6-earlier-sim27`).
  - The `pins` table row of `check_package_manifest.py` reads a table named `pins` (Phase Prism's golden test), not
    `pinnedShaderDigests`; the mixin's table name comes from the row, and a local `let pins` decoy is not read.
  - The synthetic candidate of `AppModelTests` moves to the next unbuilt id (`r03-g09.polar-waveglass`) when a real
    game becomes the candidate.
  - `build_catalog.py` refuses a registration capability over 40 characters; the package-manifest row tests pass only
    after `--write` has created the stored manifest, so run them after it.
- **A shared cyclic profile and a ninth core target** (R03-G09-01, 2026-12-11).
  - Polar Waveglass's rules are the target `PolarWaveglassCore` (tests `PolarWaveglassCoreTests`, filter
    `PolarWaveglassCoreTests`; 61 tests in 5 suites, under a second on the host). It joins half b of the
    round-three host tests in CI.
  - `CyclicProfile` (VisualCoreMath, suite `CyclicProfileTests`, 8 tests) takes its cosine table from
    `HarmonicKernel` and rounds the Q30 product in integers; its tests bound entries near a rounding tie instead of
    matching `Double` there (scale 1 at 60° sits on 0.5, where the CORDIC error picks the side).
  - `ProductSearch.run` counts a full prefix with no violated constraint as a solution, so a prefix judgement must
    number every failure (gates, then the stray-crest rule, then shards), not only the ones it can prune early;
    analyze found this before any code was written.
  - All twelve hashes were predicted by an agent's Python model, matched the first host run, and were pinned only
    after a second host run printed the same values; the replay chain was pinned on two agreeing runs alone.
- **A per-game save limit and a fountain that comes back** (R03-G07-08, 2026-12-06).
  - `PuzzleSaveLimitTests` (VisualCore host, with `PuzzleSaveTests`, `PuzzleSavePartsTests` and `PuzzleSessionTests`)
    pin the limit `PuzzleGame.maxSaveBytes`: two private test games, one with the default 65,536 and one declaring
    131,072; 65,537 and 131,073 raw bytes are `tooLarge` before parsing, and a padded save of about 70,000 bytes
    decodes only under the larger limit. The six earlier games' save and core suites (`earlier-a`, `earlier-b`),
    with no test file changed, are the proof that their boundary stayed at 65,536.
  - Measure the largest honest save before raising a limit: Bessel Fountain prints `PROBE worst-case-save
    bytes=68831` (801 kept actions at their longest form), above 65,536, so the game declares 131,072.
  - Fountain's persistence suites (`--filter
    'BesselFountain(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`, host and both simulators)
    accept every one-step neighbour of bf-081's and bf-084's start that the play accepts, and find the lid-contact
    state by search (bf-082 after 9 witness steps, `blocked lidContact 0 0`), because no catalog contrast gives one.
  - The 24 save and state digests were pinned after two agreeing host runs; the pins tests fail on a "PIN"
    placeholder, so a skipped comparison cannot pass. `PROBE offline-completion 100/100 bytes=48678` is printed,
    not timed on CI.
  - `ActionTrace.solution` does not judge a solve (its caller does); a test that expects nil before a solve must
    give a moves count the trace did not see.
  - A stills directory for a simulator run is an absolute path in `TEST_RUNNER_VC_WRITE_STILLS` (the runner does not
    run in the repository); it lives in the environment, not in the run-check argv, so no `/Users/` path reaches the
    evidence.
- **A ninth candidate in the app on five lifts, two of them app-test helpers** (R03-G09-10, 2026-12-22).
  - D1 `ScenarioScript.failOpenOnFirstUnsolvedPair` and D2/D3 `ArchivedScenarioChecks.openFailureRows` /
    `injectionResults` were lifted from Phase Prism and proven by its scenario manifest regenerating byte-identical
    (sha256 equal before and after), its 14 scenario-test names and 13 issue-text templates unchanged (compared as
    sets with each interpolation replaced), and its presenter and fault suites giving 29 tests and the same four
    sorted PROBE lines on iOS 27.2 and 26.5 before and after. The eight earlier manifests regenerate with 0 bytes of
    difference.
  - D4 `CandidateRegistrationChecks` and D5 `PuzzlePanelUI` live in the app's unit and UI test targets, not in a
    package (no API baseline). The eight games' candidate and UI tests adopted them with the `func test…` listing
    byte-equal and the counts equal (56 unit, 4 + 4 UI); a test's message is unchanged but a failure now points at
    the helper's line.
  - The synthetic candidate of `AppModelTests` moved to `r03-g10.standing-wave-garden`, since
    `r03-g09.polar-waveglass` is now a real candidate.
  - Two agents' drafts disagreed on one name (the shell kit `PolarShellTest` against `PolarWaveglassShellTest`); the
    first iOS compile found it. A presenter-level "setup fails" test was left to the fault suite
    (`FaultChecks.shaderFallbackAndRetry`), as in Phase Prism: the lit drawing's seam falls back, it never throws.
  - A UI chunk was lost once to a SimRenderServer crash (CoreSimulator's host render service) five seconds into a
    test: the runner restarted with 0 tests. Read the crash report's process before blaming the test; rerun the
    chunk under a new name.
  - The script tests ran in three disjoint parts (`[A-L]*`, `[M-Z]*`, `tool_tests_*`), each alone.
- **A tenth core target on a lifted interval-mode sampler, pins predicted before the build** (R03-G10-01,
  2026-12-22).
  - A copy check of the nine round-three cores found no helper mapping a position in an interval of any length to a
    sine-table index (`StandingMode` takes 8, 16 or 32 segments only), so `IntervalModes` (sine table as the
    `CyclicProfile` cosine table a quarter turn later, `GridPoint.roundedQuotient` phase index, sample) was lifted
    with 8 `IntervalModesTests`; the phase index is checked against exact rational ties computed in integers, not
    `Double` rounding.
  - The reflection S[h − k] = S[k] compares two different CORDIC paths, so it is exact only while every entry is far
    from a rounding tie (nearest 2.8 · 10⁻⁵ for the tested steps and scales, above the 1.5 · 10⁻⁵ CORDIC bound); the
    half-turn sign flip is exact by construction.
  - All 10 level fingerprints, the readout hash, the 675-board judgement digest and the 73-action replay chain were
    predicted by independent Python models before the first build, and the first host run printed exactly those
    values; the only first-run failure was a test's own wrong count (a level with fixed walls but three-entry mode
    lists has 27 settings, not 1).
  - The prefix judgement in garden order (`bed0.mode`, `wall0.position`, `bed1.mode`, …) judges a seed only when the
    walls up to the first at or right of it and its bed's mode are decided; soundness is checked by brute force over
    every completion of every partial assignment of three levels.
  - `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests` (65 tests) and
    `swift test --package-path Packages/VisualCore --filter IntervalModesTests`; CI runs the target in round-three
    group c.
- **A thirteenth core target on two lifted pieces, pins agreed by two agents before the build** (R03-G13-01,
  2026-12-22).
  - The copy check found that Color Alchemy Spires keeps the neighbour pairs inside one cell set while Spectrum Garden
    needs the pairs between two, and that four games each declare a ±1 dial step of their own, so
    `CellGrid.pairs(between:and:)` and `DialTurn` were lifted into VisualCoreMath with 9 tests: the pairs against an
    independent brute force over every subset pair of 2 × 2, every disjoint pair of 2 × 3 and 300 drawn pairs on
    6 × 6; the dial step's ±1 rule, hashing, JSON round trip and refusal of any other direction on decoding.
  - Four agents drafted the kernel and its tests against the contract (one writer per file); two of them predicted
    the same four level fingerprints independently. The first build stopped on one missing helper in a `describe`
    text; after it, the only 13 issues were the deliberate "RECORD" pins, every printed value (10 level
    fingerprints, the readout hash, the 1,728-setting judgement digest and the 72-action replay chain) equal to the
    Python prediction. `PuzzleValidator` saturates its solved-state and shortest-path counts at 2, so the tests
    count the 10 shortest sequences and the 12 solving settings of the wrap counterexample by their own search.
  - `swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenCoreTests` (57 tests) and
    `swift test --package-path Packages/VisualCore --filter 'CellGridPairsBetweenTests|DialTurnTests'`; CI runs the
    target in round-three group c.
- **A twenty-fifth core target and the hexagonal cell lifted, all 23 predicted pins equal on the first build**
  (R03-G25-01, 2026-12-23).
  - Geode Locksmith turns nested hexagonal rings of crystals about a core and cuts them with one lattice half-plane;
    the key (the crystals on the cut's side) must equal a hidden target exactly. The cut is decided only by
    `HalfSpace.isStrictlyInside`. Geode Locksmith is the second game on the axial lattice, so Snowflake Foundry's
    cell was lifted into VisualCoreMath as `HexCell` (text, distance, sixth-turns, neighbours, rings, row-major
    order); `SnowflakeFoundryCell` is now an alias and its 71 tests and 22 pins are unchanged.
  - Five agents drafted the shared cell, the kernel and their tests (one writer per file) against a binding brief,
    every literal printed by the lead's Python model. The first build compiled and its only 29 issues were the
    deliberate "RECORD" pins: 10 fingerprints, 3 readout hashes and 10 judgement digests equal to research S7, the
    validator's 260 explored states equal to the model, and the replay chain and four search work counts read from
    the run; a second run confirmed them all.
  - `swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests` (70 tests) and
    `swift test --package-path Packages/VisualCore --filter HexCellTests` (9 tests); CI runs the game target in
    round-three group c and the cell in the VisualCore job.
- **A twenty-fourth core target on the shared pieces alone, all 22 predicted pins equal on the first build**
  (R03-G24-01, 2026-12-23).
  - Snowflake Foundry grows ice on a hexagonal lattice inside a six-sided mould; the mould is decided only by the
    `HalfSpace.isStrictlyInside` query lifted at R03-G23-01, so VisualCore is unchanged and no API, baseline or
    reference run was due.
  - Four agents drafted the kernel and its tests (one writer per file) against a binding brief of fixture signatures,
    every literal printed by the lead's Python model. The first build compiled and its only 28 issues were the
    deliberate "RECORD" pins: 10 fingerprints, two readout hashes and ten judgement digests equal to research S7, the
    validator's 473 explored rules equal to the model, the four search work counts equal to the agents' model, and
    the replay chain read from the run; a second run confirmed them all.
  - The fixture has one solving rule reached by 24 shortest sequences, so it is certified with uniqueness `.goal`;
    `.solution` reports `notUnique`. The constraint form runs a three-valued growth (ice, empty, unknown) over the
    free dials and is checked for soundness on every prefix by brute force in the tests.
  - `swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` (71 tests); CI runs
    the target in round-three group c.
- **A twenty-third core target and one lift, all 21 predicted pins equal on the first build** (R03-G23-01,
  2026-12-23).
  - The copy check found that the crystal games that follow (Snowflake Foundry, Geode Locksmith and two more) share
    the state model n·x ≤ d, so the exact ray query was lifted into VisualCoreMath as an extension of the existing
    `HalfSpace`: `slack(at:)` in `Int128`, `isStrictlyInside(_:planes:)` and `firstExits(from:along:planes:)`, which
    compares the exit fractions by cross-multiplication and reports every plane of a tie (a corner). Its 10 tests
    include a 392-case brute force against hand-written fractions on an octagon; the VisualCore host run and the
    reference chunk 1 passed on the changed sources.
  - Five agents drafted the lift and the kernel's files (one writer per file) against the contract, every literal
    printed by the lead's Python model. The first build compiled and its only 27 issues were the deliberate "RECORD"
    pins; all 21 predicted values (10 fingerprints, two readout hashes, nine judgement digests) and the validator's
    2,764 explored settings equalled the predictions, and the replay chain and four search work counts were read from
    the run and confirmed by a second.
  - The fixture has two mirror solutions, so it is certified with uniqueness `.none`; `.goal` reports `notUnique`.
  - `swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` (70 tests) and
    `swift test --package-path Packages/VisualCore --filter HalfSpaceRayTests`; CI runs the target in round-three
    group c.
- **A twenty-second core target on the shared pieces alone, 23 of 24 pins equal to the predictions on the first build**
  (R03-G22-01, 2026-12-23).
  - The copy check found nothing a second game would copy (no other core lights points by a linear congruence), so
    VisualCore is unchanged and no baseline or reference run was repeated; the kernel reads `RingTurns`,
    `ReachableDigest`, `ProductSearch` and the puzzle contract from VisualCore.
  - Four agents drafted the kernel and its tests (one writer per file), each checking its literals against the lead's
    Python model. One agent found a wrong literal in the brief and the data model (the tight level's `1/0,1/2` reads
    `strays:2`, not `strays:1`), corrected before the first build; another found that the model's constraint 2
    counted stars minus targets instead of the contract's strays, so the model was aligned with the contract.
  - The first build compiled; besides the deliberate "RECORD" pins its one failure was a counterexample test that
    expected a full prefix to violate only its first failing constraint, while the contract says every failing one.
    The test now reads each condition from the independent stars. Every printed value (10 fingerprints, two readout
    hashes, nine judgement digests, the validator's 768 explored settings) equalled the prediction; the replay chain
    and the fixture search's work (353) were read from the run.
  - `swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` (69 tests); CI runs the
    target in round-three group c.
- **A twenty-first core target on the shared pieces alone, all 21 pins equal to the predictions on the first build**
  (R03-G21-01, 2026-12-23).
  - The copy check found nothing a second game would copy (Spectrum Garden's blooms are static), so VisualCore is
    unchanged and no baseline or reference run was repeated; the kernel reads `RingTurns`, `ReachableDigest`,
    `ProductSearch` and the puzzle contract from VisualCore.
  - The analyze step's name check found that `GardenJudgement` and `GardenReadout` were already public types of
    Spectrum Garden, so the contract's result types were renamed (`BloomJudgement`, `BloomReadout`, `BloomTick`,
    `GustEdit`) before any code was drafted: grep new public names against every core before drafting.
  - Four agents drafted the kernel and its tests (one writer per file), each checking its counts with its own Python
    replica of the data model. The first build compiled; besides the deliberate "RECORD" pins its one failure was a
    hand-written breadth-first order in a test, traced and corrected (the kernel's digest equalled the model's). Every
    printed value (10 fingerprints, two readout hashes, nine judgement digests, the validator's 694 and 4,096 explored
    loops) equalled the prediction; the replay chain and the fixture search's work (5,033) were read from the run.
  - `swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenCoreTests` (67 tests); CI runs the
    target in round-three group c.
- **A twentieth core target on the shared pieces alone, all 20 pins equal to the predictions on the first build**
  (R03-G20-01, 2026-12-23).
  - The copy check found nothing a second game would copy, so VisualCore is unchanged and no baseline or reference
    run was repeated; the kernel reads `ShuttleStep`, `BodyContact`, `CellGrid` and `RingTurns` from VisualCoreMath.
  - Four agents drafted the kernel and its tests against the contract (one writer per file); a binding-points message
    from the lead settled the questions the drafts raised (row shape of `steps`, gate ids of locked gates, the
    constraint form when no decision tick exists). The first build compiled; its only 20 issues were the deliberate
    "RECORD" pins, and every printed value (10 level fingerprints, two readout hashes, three judgement digests, the
    80-action replay chain and the validator's 299 and 2,510 explored pattern sets) equalled the prediction. The
    fixture search's work count differed from an agent's replica built on an older bound; it was traced (the kernel
    also refutes prefixes already stranded) and read from the run, not pinned blindly.
  - `swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthCoreTests` (65 tests); CI runs
    the target in round-three group c.
- **A nineteenth core target on two lifted types, all 17 pins equal to the predictions on the first build**
  (R03-G19-01, 2026-12-23).
  - The copy check found no integer triangle-wave shuttle and no pairwise contact scan among moving bodies, and
    Time-Lock Labyrinth (R03-G20) would copy both, so `ShuttleStep` and `BodyContact.first(previous:current:)` were
    lifted into VisualCoreMath with 14 tests: every start for amplitude 1 … 6 against a triangle wave written in the
    test, the refusals and `Int.max`/`Int.min` cases, JSON round trips, pair order and shared-before-swap, and 1,000
    seeded position pairs against a plain scan.
  - Four agents drafted the kernel and its tests against the contract (one writer per file) and recomputed every count
    with the independent Python model first, including the 79-action replay chain and a Python port of the
    validator. The first build compiled; its only 17 issues were the deliberate "RECORD" pins, and every printed value
    (10 level fingerprints, two readout hashes, three judgement digests, the replay chain and the validator's 2,510
    explored schedules at maxLength 6) equalled the prediction and was pinned after two agreeing runs.
  - `swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassCoreTests` (65 tests) and
    `swift test --package-path Packages/VisualCore --filter 'ShuttleStepTests|BodyContactTests'`; CI runs the target
    in round-three group c.
- **An eighteenth core target on one lifted function, all 16 predicted pins matched on the first build** (R03-G18-01,
  2026-12-23).
  - The copy check found Interference Orchard's private table index k · d + 2 · phase, the arithmetic a second wave
    game would copy, so `CyclicProfile.travelIndex(waveNumber:distance:offset:)` was lifted into VisualCoreMath with
    4 tests: a 16,767-triple sweep against the plain product and sum, the overflow cases, 1,000 seeded triples and the
    wrapped index read in the literal cosine table. Interference Orchard is left unchanged while its gate waits.
  - Four agents drafted the kernel and its tests against the contract (one writer per file) and checked every count
    with the independent Python model first, including the 111-action replay chain. The first build stopped on one
    test expression the type checker could not finish (`(1 * 2 * 3 * 4) / (2 * 2) == 6` inside `#expect`; split into a
    typed constant). The second found one false failure: a colour-word check matched "red" inside "anchored", so it now
    compares whole words. Every value (10 level fingerprints, two readout hashes, the 3,264- and 144-state judgement
    digests, the replay chain and the validator's 2,680 explored states at maxLength 10) equalled the prediction and
    was pinned after two agreeing runs.
  - `swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests` (67 tests) and
    `swift test --package-path Packages/VisualCore --filter CyclicProfileTravelTests`; CI runs the target in
    round-three group c.
- **A seventeenth core target on two lifted pieces, all 15 predicted pins matched on the first build** (R03-G17-01,
  2026-12-23).
  - The copy check found no integer six-axis direction type and no one-cell step inside a three-dimensional box (only
    scene vectors and two-dimensional grids), so `LatticeAxis` and `GridPoint.stepped(along:)`/`isInside(size:)` were
    lifted into VisualCoreMath with 11 tests: every dial turn −13 … 13 against its own modulo, 2,058 steps and the
    overflow cases, 74,088 box tests against a plain comparison and 100 seeded walks.
  - Four agents drafted the kernel and its tests against the contract (one writer per file) and checked every count
    with the independent Python model first. The first build compiled; besides the 16 deliberate "RECORD" pins it
    found one real fault (a beam description read "final hue hue 3"), fixed in the source. Every predicted value
    (10 level fingerprints, two readout hashes, the 216- and 1,296-setting judgement digests and the validator's 216
    explored settings at maxLength 10) equalled the prediction; the 91-action replay chain, which had no prediction,
    was pinned once a second run reproduced it.
  - `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests` (67 tests) and
    `swift test --package-path Packages/VisualCore --filter 'LatticeAxisTests|GridPointLatticeTests'`; CI runs the
    target in round-three group c.
- **A sixteenth core target on two lifted pieces, all 13 predicted pins matched on the first build** (R03-G16-01,
  2026-12-23).
  - The copy check found no arc test on the hue ring and no neighbour pairs of a tree, so
    `HueStep.isOnArc(from:width:)` and `DriveTree.adjacentPairs()` were lifted into VisualCoreMath with 8 tests: the
    arc test against its own modulo for every hue, start and width −1 … 13 (2,160 cases), the pairs against a plain
    parent and sibling loop on 100 drawn forests with every link sign flipped (1,187 pairs), roots never paired.
  - Four agents drafted the kernel and its tests against the contract (one writer per file) and checked every count
    with the independent Python model first. The first build compiled; its only 14 issues were the deliberate
    "RECORD" pins, and every predicted value (10 level fingerprints, the solution's readout hash, the 1,728-setting
    judgement digest, the validator's 1,174 explored settings at maxLength 10) equalled the prediction. The 88-action
    replay chain, which had no prediction, was pinned once a second run printed the same value.
  - `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaults` (68 tests) and
    `swift test --package-path Packages/VisualCore --filter 'HueStepArcTests|DriveTreeAdjacencyTests'`; CI runs the
    target in round-three group c.
- **A fifteenth core target on two lifted pieces, all 14 pins predicted before the build** (R03-G15-01, 2026-12-23).
  - The copy check found the Manhattan distance written by hand (Chrono Constellator) or kept internal (`GridGraph`)
    and no table sum at arbitrary indices, so `CyclicProfile.weightedSum(table:weights:indices:)` and
    `GridPoint.manhattanDistance(to:)` were lifted into VisualCoreMath with 9 tests: the sum against a plain loop on 200
    drawn term lists and against `harmonicSum` when the indices are f · x + o, the distance against its own absolute
    sum on 300 drawn pairs (symmetry, zero only for equal points, the triangle inequality), every overflow refused.
  - Four agents drafted the kernel and its tests against the contract (one writer per file) and checked every count
    with the independent Python model first. The first build compiled, and its only 14 issues were the deliberate
    "RECORD" pins; every printed value (10 level fingerprints, the solution's readout hash, the 2,304-setting judgement
    digest, the validator's 1,152 explored settings at maxLength 8) equalled the prediction, and the 85-action replay
    chain, which had no prediction, was pinned from that run and equalled by the second, which passed with all pins.
  - `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests` (70 tests) and
    `swift test --package-path Packages/VisualCore --filter 'CyclicProfileWeightedSumTests|GridPointDistanceTests'`;
    CI runs the target in round-three group c.
- **A fourteenth core target on two lifted pieces, model corrections found before the build** (R03-G14-01,
  2026-12-22).
  - The copy check found the summed table profile written by hand in Polar Waveglass and Sinewave Sculptor and no
    descent on a ring (only ErosionMask's 8-neighbour grid), so `CyclicProfile.harmonicSum` and
    `CyclicProfile.descent` (`CyclicDescent`) were lifted into VisualCoreMath with 14 tests: the sum against a plain
    loop on 200 drawn term lists with every overflow refused, the descent against an independent drop walk on 300
    drawn profiles at every start (a teeter only at the start, since a moved bead always has a higher neighbour).
  - Four agents drafted the kernel and its tests against the contract (one writer per file); their Python models
    corrected two plan values before the build: the nearest collision-free setting of cx-clash is 2 steps away, not 3,
    and `FairnessBudget(maxLength: 8)` explores the 1,004 settings within 8 steps, not all 2,304 (maxLength is the
    validator's search depth). The only issues of the first build were the 13 deliberate "RECORD" pins, every printed
    value (10 level fingerprints, the readout hash, the 2,304-setting judgement digest, the 82-action replay chain)
    equal to the prediction where one was made; the second run passed with all pins.
  - `swift test --package-path Packages/ExperiencesRound03 --filter SurfaceSonataCoreTests` (64 tests) and
    `swift test --package-path Packages/VisualCore --filter 'CyclicProfileHarmonicSumTests|CyclicProfileDescentTests'`;
    CI runs the target in round-three group c.
- **A twelfth core target on two lifted pieces, 13 pins predicted by two agents** (R03-G12-01, 2026-12-22).
  - A copy check of the eleven round-three cores and VisualCore found no multiset arrangement count and no
    connectivity test of a cell subset, so `TileArrangements.count(of:limit:)` and `CellGrid.isConnected(_:)` were
    lifted with 9 tests: the count against enumerating the permutations of all 165 multisets of up to 8 items over 3
    values, the 18 + 18 case (9,075,135,300 with `Int.max`) and 200 drawn lists at three limits; the connectivity
    against an independent flood over every subset of the 2 × 2 … 3 × 3 grids and 300 drawn subsets of 6 × 6. Each
    binomial step is reduced by a greatest common divisor first, so no intermediate passes the limit or overflows.
  - Four agents drafted the kernel and its tests against the contract (one writer per file); two of them predicted
    the same fixture fingerprint independently. The first build compiled; its only 13 issues were the deliberate
    "RECORD" pins, and every printed value (10 level fingerprints, the readout hash, the 720-arrangement judgement
    digest and the 82-action replay chain) equalled the Python prediction. The pins were set and the second run
    passed. The search through `ProductSearch` is asserted by its work count (313 nodes on the fixture, 2,010 on the
    parity counterexample), not by timing.
  - `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests` (59 tests) and
    `swift test --package-path Packages/VisualCore --filter 'TileArrangementsTests|CellGridRegionTests'`; CI runs the
    target in round-three group c.
- **An eleventh core target on two lifted pieces, pins predicted before the build** (R03-G11-01, 2026-12-22).
  - A copy check of the ten round-three cores and VisualCore found no integer segment–box contact test (the course
    and ray helpers use `Double`) and no in-order matcher of targets on a cycle, so `GridBox2` and `CyclicOrder` were
    lifted with 15 tests: `meetsSegment` against an exact Liang–Barsky clipping in integer fractions written in the
    test (6,561 grid segments × 6 boxes and 500 drawn ones), `CyclicOrder.match` against a brute force over every
    count 1 … 8 and 300 drawn predicate tables. The corner sides are decided by comparing two products, never by
    their difference, which could pass 2^63 at the coordinate limit.
  - Four agents drafted the kernel and its tests in parallel against the contract (one writer per file); the first
    build compiled and 64 of 65 tests passed, the 65th being the deliberate failure of an unpinned replay chain.
    All 10 level fingerprints, the readout hash and the 576-setting judgement digest printed by that run equalled
    the Python predictions; the pins were set and the second run passed. A pin left at "RECORD" fails.
  - The plan predicted 636 refuted prefixes of 709; the right count is 637, because the one setting that touches the
    void is refuted at its full prefix too. Two independent models found it before the build.
  - `swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorCoreTests` (65 tests) and
    `swift test --package-path Packages/VisualCore --filter 'GridBox2Tests|CyclicOrderTests'`; CI runs the target in
    round-three group c.
- **A ninth game's regression and two lifts proven by six adopters' probes** (R03-G09-09, 2026-12-22).
  - Polar Waveglass's regression (`python3 scripts/polar_waveglass_regression.py`, parts host, sim27, sim26, memory,
    stills) replays and re-solves all 100 witnesses (`PROBE regression band=<b> levels=20 failures=0`, `PROBE
    core-witness solved=100/100`), names each catalog alteration (pw-037 budget 7 → 3 gives `budget` and `witness`;
    the layout alteration is found by search and pinned: pw-037 with gate 1 widened by one crest names only
    `unique`), pins 21 golden frames and 19 expanded shader sources, keeps 44 class × tier parity pairs within 2/255,
    runs a 12-checkpoint session and 12 open-close cycles (+49,152 bytes); the stills of both runtimes differ by 0/255.
  - Lift R1 `PuzzleSessionTestHosting.moves(fromOutput:)` replaced a copied `actions(of:from:)` in six session suites;
    lift R2 `GoldenFrameSuite.drawingProblems(label:frame:state:)` with `GoldenDrawingState` replaced four copied
    drawing checks (Color Alchemy Spires passes no celebration factor). The proof is the ten suites run on the
    unchanged tree first (`adopters-before-sim27`, `-sim26`): after the adoption the 164 PROBE lines are equal as
    sorted sets on both runtimes.
  - An agent's offline Python model of the rim predicted the layout alteration (pw-037, gate 1, `unique` only) before
    the first run; the test pins what the run printed.
  - `#expect`'s message is a `Comment`, not a `String`: a message built with `+` does not compile on the simulator
    (the host build skips `#if os(iOS)` files), so build the text in a local `let` first.
  - The script tests now take about 546 s for 1,350 tests; the next gate splits them if they approach the 590 s
    limit of a run-check.
  - Hosted CI could not run here: GitHub's macOS arm64 runners were short of capacity, and jobs ended `cancelled`
    with "not acquired by Runner of type hosted" and no steps (no `ci` success since 2026-12-11). A cancelled job
    with no runner is not a test result. `ci_hosted_status.py` (run-check `ci-hosted-status`) lists every job's
    runner, step count and annotations and fails only on a job that failed with steps. The gate rests on CI's jobs
    run locally (`ci-local-a/b/c`, `vc-host-all`, both runtimes' suites); a later run that gets runners is checked
    with `gh run list` between steps.
- **Three lit looks with a CPU twin each, a glow band that needs the right picture size, and two hexagonal curricula**
  (R03-G17-05, R03-G18-05, R03-G19-05, R03-G24-03, R03-G25-03, 2026-12-27).
  - Looks, host: `--filter PhotonOrchardSceneTests` (71 tests), `WavefrontWeaverSceneTests` (71) and
    `PendulumTimeglassSceneTests` (75). Each look digest was predicted by an independent model and confirmed by
    two agreeing runs; in Photon Orchard and Wavefront Weaver the pin was written between them, so the second run
    confirmed it instead of preceding it. On iOS 27.2 the same look suites run again, with parity of the shaders and their twin, flash safety
    and five lit stills per game (`stills-lit/ios27`), through the export outside the Documents folder.
  - The glow band, the light in the 4 pixels around a glowing part, depends on the picture size. Pendulum Timeglass
    missed 0.02 at 512 px on four levels and reaches at least 0.0223 at 1,024 px, so it is judged there. Photon Orchard
    missed it on po-081 (0.0198) and got a glow of 1.1 on tier 0 (0.0218). Both failed runs stay on record.
  - Curricula: `--filter SnowflakeFoundryCoreTests` (182 tests in 14 suites) and `GeodeLocksmithCoreTests` (191 in
    14). The catalog digests equal an independent model's, and iOS 27.2 repeats both bundles. Loading 100 levels takes
    0.39 s and 0.14 s when run alone.
  - Parallel suite times are no serial readings: a case that shows 30 s beside 13 other suites is measured again with
    `--no-parallel` before it is split.
  - CI mirrors on a loaded machine (2026-12-27): group a 397 s, c 342 s, e 454 s. They are upper bounds; group e is
    above the 432 s warning and is measured again when Time-Lock Labyrinth's look joins it.
- **Four lit looks proven by a CPU twin, and three tests that were wrong while the drawing was right**
  (R03-G20-05, R03-G21-05, R03-G22-05, R03-G23-05, 2026-12-27).
  - Host: `--filter TimeLockLabyrinthSceneTests` (62 tests), `PhaseGardenSceneTests` (63), `MoireObservatorySceneTests`
    (67) and `AuroraGeodeSceneTests` (74). Each look digest was predicted by an independent model and pinned after two
    agreeing runs. On iOS 27.2 the look suites run again, with parity, flash safety and five lit stills per game.
  - Parity frames are drawn at the screen's scale: a view of 64 points has more than 64 pixels. A test that needs one
    value per cell reads `floor(gl_FragCoord.xy * 64.0 / u_resolution)` and never assumes one pixel per cell.
  - The centre of area is a poor measure for a piece made of far-apart islands: one flipped edge pixel of 16 moved it by
    0.9 px. Moire Observatory compares pixel by pixel instead: a pixel that differs must touch the twin's outline.
  - A ring of samples must lie inside the shape it samples. Aurora Geode's triangle signs failed on 3 of 48 until the
    samples moved to 64 equal parts of the triangle.
  - A refresh of the export deletes the stills in it. Copy them out before the next refresh.
  - Two opposite steps in a row can flash. Time-Lock Labyrinth counts 4 flashes without rest and 3 with 6 resting
    frames, so the pace belongs to the input gate and is counted again there.
  - CI mirrors (2026-12-27): group h 150 s of tests, group g 333 s and group e 323 s from start to end with
    their two looks each. Group e is below the warning again.
- **A judged play whose last tick is known, guide records behind a switch, and a type scan that scanned nothing**
  (R03-G16-08, 2026-12-27).
  - Two shared lifts came first: the restore check accepts an optional last tick, and `recordsGuide` (off by default)
    lets a game record the seen card and tutorial step. Polar Waveglass adopted the tick in its two sources (79 tests,
    both pin tables equal); the other eight games stay unedited, and all nine pass (`nine-host-a`, `nine-host-b`).
  - Persistence suites: `--filter 'ColorVaults(Solutions|PlayRestore|PrivacyAudit|Save|ExperienceCore)Tests'` on the
    host (23 + 38 tests). 14 save and 14 state digests were pinned after `cv-save-1` and `cv-save-2` agreed on all 28
    and equalled the independent model; iOS 27.2 repeats them (`persist-27-r2`, 59 tests in 5 suites).
  - Size: a built save of all 100 kept solutions is 56,642 bytes, the arithmetic bound 59,234, the limit 65,536;
    encode, strict decode and restore together take 39 … 91 ms on the host.
  - Pictures: a restored vault and a watched solution equal the plain play byte for byte (`stills-persistence/ios27`).
  - Read a scan's object count, not only its exit code: the first `type-scan-cv` exited 0 after the build folders had
    been removed at a path that no longer exists, so no Color Vaults file was compiled. The folders of
    `.build-typecheck` lie at the repository root; `type-scan-cv-r2` counts new object files.
  - Script tests: one attested run per closing batch is cited by the sibling gates of that batch while the scripts
    tree is unchanged.
- **A disk that comes back exactly, a tick that may be absent, and a parity rule shared by two games** (R03-G09-08,
  2026-12-22).
  - The walk-parity rule of Phase Prism's restore check was lifted as `RingTurns.holds(moves:sizes:distances:)` (L1),
    proved against a breadth-first walk enumeration over 54 ring lists (`RingTurnsHoldsTests`, under a second) and
    adopted by Phase Prism with every proof, pin and its package manifest unchanged (`adopter-prism`,
    `manifest-prism`). A quick Python model of the rule against the walks ran before the Swift test was written.
  - Polar's play has no tick before its first action, so the save writes `"lastTick":null`; the restore accepts `null`
    only at 0 moves and `open`. The closed form is proved against the enumeration on the 10 smallest catalog levels,
    pw-001, pw-021 and two synthetic levels (`PROBE restore-enumeration`, at most 1,152 pairs).
  - The stray-crest state comes from R03-G09-07's scan (`PROBE stray-case pw-025 strayCrest:1,135`); the scene
    fixture stores the step as data and a CoreTests test reads it through `#filePath` and compares it with the scan,
    so the scan is not copied into a second test target.
  - Largest honest save measured, not estimated: `PROBE worst-case-save bytes=51747 kept-bound=52776` (825 actions,
    an odd slack spent once round a 3-entry dial), under the shared 65,536.
  - Polar's persistence suites: `--filter 'PolarWaveglass(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)
    Tests'` on the host (save and state digests pinned after `polar-host` and `polar-host-2` agreed on all 28), plus
    `PolarWaveglassPersistenceStillTests` on both simulators (`g0908-persist-27`, `g0908-persist-26`).
- **A count phrase lifted from seven games, a gate hint instead of a value, and a whole guide on the host first**
  (R03-G09-07, 2026-12-22).
  - `GuideSentencesTests` (VisualCoreSimulation, host) pin `GuideSentences.counted(_:_:plural:)`. Seven games build
    their hint step counts with it; their Core bundles (`--filter "(…)CoreTests"`, 1,336 tests) are the proof, and
    their package manifests are rewritten in the same commit.
  - A filter over seven games' whole bundles passed 540 s on this machine; a change that touches only Core files is
    proven by the Core bundles alone, and the scene and experience bundles run later in the ci-local halves.
  - Every guide piece (progress, tutorial, feedback, clues, comfort, gate hints, first view) compiled and passed on
    the first host run except the six progress digests, which fail on 64 zeros until pinned; an agent's Python model
    had predicted all six, so the first run and the model agreed before the second run confirmed them.
  - The gate hint reads the snapshot record (no crest, below, above the window) and goes into the element's `hint`;
    the R03-G09-06 interaction suite runs unedited with its digest unchanged.
- **Clue variants of a lit program, a ring hint instead of a value, and digests pinned from an independent
  model** (R03-G08-07, 2026-12-11).
  - `ClueShapeWordsTests` (VisualCoreParameters, host) pin `ClueShape.spokenName` and `SurfaceClueMark(shape:pattern:)`;
    Bessel Fountain and Harmonic Archipelago drop their own shape-word tables, and their unchanged suites
    (`--filter "BesselFountain|HarmonicArchipelago"`, 665 tests) are the proof.
  - A shortfall that a sealed suite reads in an element's value goes into the element's `hint` instead; grep every
    sealed suite (host and simulator) for equality on a value before appending to it.
  - Appending program classes breaks a sealed suite that counts them (`Set(programOrder) == Set(0...10)`): edit
    that one assertion, record it as an implement amendment, leave every other assertion as it was. A Swift Testing
    comment must be one string literal: `"a" + "b"` does not convert to `Comment?` and fails only the simulator build.
  - Progress digests were computed by an agent's Python model of the canonical bytes before the first build; the host
    run printed the same six values, which were then pinned (the suite fails on 64 zeros).
  - A guide run with `TEST_RUNNER_VC_WRITE_STILLS` set to the runtime folder also re-renders the lit and input stills;
    `cmp` against the sealed folders (14 of 14 the same) is the clues-off proof, after which the copies are removed.
- **A shared surface clue mark, crown directions in VoiceOver only, and a hint proof on fountains** (R03-G07-07,
  2026-12-06).
  - `SurfaceClueMarkTests` (VisualCoreParameters, host) pin the lifted mark and `CluePattern.spokenName`. Harmonic
    Helix, Ripple Clockwork and Harmonic Archipelago adopt it by `typealias`; their unchanged suites
    (`--filter "HarmonicHelix|RippleClockwork|HarmonicArchipelago"`, 779 tests) are the proof.
  - Read what a pinned digest hashes before claiming it would move: R03-G07-06's interaction digest hashes transcript
    names, fingerprints and replay digests, not announcements. A wording change to the tap reading would instead
    break the reading tests' suffix checks. The crown direction therefore goes into the VoiceOver element value
    (`crownAccessibilityValue`). The host suite checks it with `contains`, but the simulator `BesselFountainInputTests`
    checks it with equality, so their crown reference moved to the new value. Grep every suite, including the
    simulator suites, before claiming that a value has no exact pin.
  - A guide run with `TEST_RUNNER_VC_WRITE_STILLS` also re-renders the lit and input stills into the same folder.
    Comparing them with the sealed folders (`cmp`, 14 of 14 the same on both runtimes) is the clues-off proof. Only
    the five guide stills stay in `stills-guide/<runtime>`.
  - `BesselFountainFeedbackTests` print `PROBE hint-solves 100/100` and `PROBE hint-targets 100/100`. From each
    start, follow the level-2 hint's step and ask again until ready, then check. The level-3 hint must equal the
    witness target of its slot.
  - Spoken heights use the shared `SceneAnnouncements.decimal`, which rounds ties to even: 640 ÷ 1,024 = 0.625 speaks
    as "0.62". The test's independent formatter does the same, and spec examples avoid ties.
  - `BesselFountainFirstViewTests` print `PROBE first-view 200/200`. Every crown sleeve (4 directions), plinth top
    and pump tile stays 22 points inside both phone aspects.
  - `BesselFountainCluesTests` print `PROBE bf-clue-states`, `bf-settings-sweep` and `bf-flash-trace`. The reduced
    celebration is never clipped (maximum difference 0) by the 0.3/s flash limiter.
  - The clue variants (program classes 10 … 13) keep classes 0 … 9 byte-identical. `BesselFountainLookParityTests`
    now expect 14 programs in `programOrder`.
- **A shared hint route, a shared card-notes loader, and a hint proof on geared locks** (R03-G06-07, 2026-12-06).
  - `GuideHintRouteTests` and `LevelProgressCardNotesTests` (VisualCoreSimulation, host) pin the route's order (ladder
    level, ended play, one solve, cost against the moves left) and the notes by catalog index. The five adopters'
    unchanged feedback, tutorial and progress suites (`--filter "HarmonicHelix|RippleClockwork|PrismSymphony"` and
    `"HarmonicArchipelago|ColorAlchemySpires"`) are the proof that each maps the route back onto its own hint enum.
  - Shell variables are not word-split in zsh: `R="python3 … run-check …"; $R --name x` runs nothing and exits 0.
    Write each run-check command out, or loop over names with the command written in the loop body.
  - `run-check` refuses a repeated attempt name and a shell wrapper (`sh -c`): run a loop of checks as separate
    run-checks with their own names (`manifest-<game>`), and rerun a check under a new name (`core-host-2`).
  - Progress digests: the fixture carries "TBD-LEAD" until a host run prints the six digests; they are pinned only
    when they equal an independent SHA-256 of the canonical strings, and a second host run passes with them.
  - `GradientLocksmithFeedbackTests` print `PROBE hint-solves 100/100`: from each start, follow the level-2 hint's
    turn and ask again until ready, then check. The witness turns free wheels in wheel order the shorter way, so its
    first turn is always applicable; geared wheels are never named.
  - The clue darkening multiplies the linear colour after the class cap and before the fit, on the GPU (programs
    8 … 11, `#define LOCK_CLUE`) and in the CPU twin `LockShading.linear(…, clueCoverage:)` alike.
- **Shared twist-control lifts and a generic scene interaction view** (R03-G06-06, 2026-12-05).
  - The eight VisualCoreScenes lifts (`RingTwistCameraTests`, `SteppedCommitWrapTests`, `SceneSelectionCycleTests`,
    `SceneAnnouncementsLevelEndedTests`, `SceneInputRangesRefusalTests`, `ScenePickerTouchPickTests`,
    `SphereFramingReframedTests`, `SelectionHighlightCoverageTests`) run on the host; `HighlightUniformsTests`,
    `SceneInteractionViewTests` and the `vc_highlightCovered` parity run on the simulator.
  - Adoption proof: the five adopting games' host scene suites with every interaction digest unchanged, then one
    simulator pass of their Input, Interaction and LookParity classes per runtime.
  - Gradient Locksmith's 39 interaction transcripts (`SceneTests/Fixtures/interaction-transcripts.json`) name parts
    like Color Alchemy Spires' and are pinned by one interaction digest; a placeholder digest is replaced by the
    computed value only after the transcripts pass, and the second run proves it.
  - A highlight drawn by variant programs keeps the unselected lit stills byte-equal; the selection stills measure a
    pin over the glass block it stands on (only metal, other pins and other parts exclude it), as the lit still test's
    dim-peg rule does. Excluding the glass too left two of three levels with no measurable pin.
  - An `#expect` comment must be one string literal or interpolation: a `+` concatenation is a `String`, not a
    `Comment`, and the test target does not compile.
  - A mutating call inside `#expect` or `#require` does not compile (the macro passes the value as an immutable
    `$0`): assign the result to a local first.
  - Still suites join the memory suites in running apart: a run of the six games' whole ExperienceTests targets fails
    `releaseAndRebuild` with `.readback` in every still suite (and the presenter suites when a memory suite is in the
    run), while each passes alone. A whole-game simulator pass is three runs: every class but the still and memory
    suites, the still suites, the memory suites.
- **A second convergence round of test-kit and touch lifts** (R03-G06-06 round 2, 2026-12-05). Five more copies
  became shared: `CodedPartCache` (lit drawings), `TwistTouchHandling` (touch wrappers), `PuzzleSessionTestHosting`
  (session tests), `FaultChecks.doubleTapDuringDrag` (F015) and the `SceneAccessibilityProbe` frame and parity checks.
  Lessons: VisualCoreRendering tests never run under host `swift test` (the ANGLE xcframeworks have no macOS slice), so
  a new VisualCoreRendering suite is checked with `xcodebuild_package.py --only-testing <Target>/<Suite>` on both
  simulators; a test file cannot call `Mesh`'s memberwise initializer (internal), use `Mesh.plane()` and mutate the
  public arrays; when a type conforms to two protocols that both give a default for the same requirement
  (`reframe(viewport:)`), the conformance is ambiguous and the type must declare the member itself.
  Round 3 shared the per-control element check, the camera-drag and Reset-view check, the accessibility summary, the
  pick-point search, the highlight-parity readback and the F011 body: a shared check returns its failure texts and the
  game records them, so a kit needs no Testing import and its own tests can compare the texts.
  Round 4 added `PickableSampling.gridPoint` (the empty-point search) and `checkOrbitDrag` (orbit-only drags).
- **A shared carry flow, selection highlight, input ranges and input host** (R03-G05-06, 2026-12-05).
  - `CarryGesture` (`--filter CarryGestureTests`, 16 tests), `SelectionHighlight` and `SceneInputRanges` (`--filter
    "SelectionHighlightTests|SceneInputRangesTests"`) run on the host; `SceneInputHost` runs on the simulator
    (`--only-testing VisualCoreUITests/SceneInputHostTests VisualCoreUITests/SceneInputBridgeTests`). Its internal
    test entry takes a key per synthetic touch, because pointer ids persist only for a touch identity across calls.
  - Adoption proof for a lift that four shipped games take: the ci-local-b host filter and one simulator pass of the
    four games' LookParity, Input, Session, Guide and Fault classes (20 suites), with every PROBE line of the pass
    found verbatim in an earlier log. Count the suites in the log (`grep -c "✔ Suite"`): a pass of Swift Testing
    suites prints `Executed 0 tests` for XCTest even when all suites ran.
  - Color Alchemy Spires' interaction transcripts (`SceneTests/Fixtures/interaction-transcripts.json`, 40) name parts
    ("cell 7", "slot 2", "beam 1") instead of coordinates; the test resolves each to a projected triangle centroid that
    an independent brute-force pick agrees on, so a framing change does not break the fixture. The expected
    fingerprints come from a fresh play replaying the expected actions, so the fixture stores no hashes; only the
    replay digest is pinned (after two agreeing host runs).
- **A shared vertex code and its GLSL twin; masks for parts that stand on others** (R03-G06-05, 2026-12-05).
  - `VisualCoreScenes/VertexCode.swift` (`--filter VertexCodeTests`) writes per-vertex codes into uv.x in runs,
    reads them back and fixes the arcs of capped tubes; its twin `vc/code.glsl` (`vc_vertexCode`) is checked by
    `VertexCodeParityTests` on both runtimes (`PROBE code-parity 0`). Color Alchemy Spires adopted both: its five lit
    stills stayed byte-identical on iOS 27.2 and 26.5 and only its nine fragment shader pins moved.
  - Gradient Locksmith's host look tests (`--filter GradientLocksmithLookTests`) sweep all 200 curriculum scenes for
    codes, hues and pin states; its GPU tests (`GradientLocksmithLookParityTests`, `GradientLocksmithLitStillTests`)
    run on both runtimes. A part that stands on another (a peg head or a handle on a glass block) is never
    `exclusive(depth:)`: measure the cells no layer but the one under it covers, or the class reads as absent or as
    two highlight pixels. A class mean is compared only over at least 30 pixels; a thin band (a held ring at 256 px)
    is not eroded.
  - Stills are written with `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell as an absolute path, so the attested
    argv stays relative and free of user paths.
  - Three copy-check rounds lifted every body the two lit games shared into VisualCore. A lift keeps the games'
    arithmetic term by term, so it is proven by byte-equal stills and golden frames on both runtimes, not by new
    tolerances; only shader-text pins move. `vc/glass.glsl` is checked against `GlassShading` by
    `GlassParityGPUTests` (2/255). A Swift multi-line string ends in one newline after its last line, and
    `white + (colour − white) · 1` may differ from `colour` in the last place: test such lifts with a tolerance or
    against the original expression.
- **A shared radial gradient and flash counter, disc codes in uv.x, hue read by chroma angle** (R03-G05-05,
  2026-12-05).
  - `VisualCoreParameters/RadialGradient.swift` (`--filter RadialGradientTests`) and its GLSL twin `vc/radial.glsl`
    (`--only-testing VisualCoreRenderingTests/RadialParityTests VisualCoreRenderingTests/ShaderBundleTests`, both
    runtimes, worst 1/255) draw the backdrop. `VisualCoreTestSupport/FlashCounter.swift` (`--filter
    FlashCounterTests`) is the one flash count, window count, region means and sRGB decode table of the lit still
    tests; the four earlier games forward to it and print the same flash probes as at their records.
  - A probe test of the class formulas on the shared functions (`ColorAlchemySpiresLookProbeTests`) ran before any
    agent drafted the look, so the albedos and caps were fixed once and the drafts agreed with them.
  - Color Alchemy Spires carries each glass disc's kind as a code ÷ 8 in uv.x of a mesh copy and each beam vertex's
    arc fraction in uv.y; `ColorAlchemySpiresLookTests` (host, 27 tests, 200-scene sweep) derive the expected codes
    independently from the shared shapes' vertex counts, and a vertex in no band refuses the part instead of taking
    code 0. `ColorAlchemySpiresLookParityTests` (28 cases) prove the GLSL twin on both runtimes (worst 1/255).
  - Read a colour's hue by the angle of its chroma vector c − mean(c), not by distance in rgb ÷ (r + g + b): the
    luminance-preserving fit mixes bright beams towards grey, which keeps the chroma direction exactly but pulls the
    normalised rgb towards white, and 20 of 55 segments then read a paler neighbour (implement-log I4).
  - `scripts/xcodebuild_package.py --only-testing` now adds the ids of a repeated flag; a repeated flag used to keep
    only the last, and a radial run quietly tested the bundle list alone.
  - Convergence round 1 lifted the lit games' repeated pieces: `LitProgramUniforms`, `LitDrawingLifecycle`, the
    `EffectScene` glow wiring and memory release (`--only-testing VisualCoreRenderingTests/LitProgramUniformsTests
    VisualCoreRenderingTests/LitDrawingLifecycleTests VisualCoreEffectsTests/EffectSceneGlowTests
    VisualCoreEffectsTests/EffectSceneMemoryTests`), the look encoding fields, `LightPlane` and `ParityGrid` tables
    (host), `ParityRun` and `StillProbe` (simulator) and `ProjectedCoverage` layers (host). The proof that nothing
    moved is every earlier `PROBE` line (parity, lit still, glow band, flashes) found byte-equal in older evidence,
    plus unchanged look digests and shader pins.
  - A first GPU check is worth more than a twin: the disc-tint check (T-038) failed at tier 0 because the sheen,
    weighted by (1 − cosθ), lit the whole disc orange; printing the measured means at tier 0 and tier 3 found the cause
    in one run, and the sheen now uses (1 − cosθ)^8 (implement-log I7).
  - Run a game's memory suite apart from its presenter and still suites (`.readback` otherwise), and in zsh expand an
    id list with `${=ids}` (a plain `$ids` or `$R` is one word). `xcodebuild_package.py --only-testing` takes
    Target/Class ids only, so a Swift Testing function runs through its class.
- **Five shared scene helpers, a fifth geometry scene, and a vertex probe before the rows** (R03-G05-04, 2026-12-05).
  - `MeshError.summary`, `BatchPlanError.summary`, `MeshReport.firstLine`, `MeshBounds.sphere(enclosing:)` and
    `Mesh.laidFlat()` are lifted into VisualCoreScenes (suite `SceneMeshTextTests`, `--filter SceneMeshTextTests`).
    The four earlier scene compilers forward to them; their pinned scene digests and refusal texts prove the lift
    byte-identical (`--filter "HarmonicHelixSceneTests|RippleClockworkSceneTests|PrismSymphonySceneTests|
    HarmonicArchipelagoSceneTests"`, about 4.5 min), and their package manifests are rewritten in the same commit.
  - A lift is byte-identical only if its arithmetic order is the copy's: `MeshBounds.sphere` keeps the copies'
    min/max box, `(lo + hi) / 2` and largest-distance loop verbatim.
  - `ColorAlchemySpiresSceneProbeTests` prints `PROBE scene-vertices <row> <count>` for the largest shape before the
    detail rows are fixed (13,932 at row 0 against tier 3's 39,321).
  - `ColorAlchemySpiresSceneTests` sweeps 800 scenes once (one `SpireSceneCache` per level, in parallel) in about
    8 s and checks every part against the geometry rules independently of the compiler: disc glyph sides, slot
    heights, beam ring centres on the line (deviation 2.2e-16), tray discs equal to `trayLeft`, beam hues equal to the
    judge's trace.
  - A hand-built "largest" level must still pass the level's own validation: tray counts bound the plinths' discs at
    54, so a 6 × 6 board three high is 18 plinths and 18 fixed spires (implement-log I4).
  - `ColorAlchemySpiresStillTests` (simulator) draws 5 stills at 256 × 256 (drawn 1.0, stray 0.0) with equal SHA-256
    on iOS 27.2 and 26.5.
  - The whole ExperiencesRound03 host pass (`swift test --package-path Packages/ExperiencesRound03`) now takes about
    540 s with five games' scenes; the next gate splits it by game with `--filter` before it reaches the limit.
- **Shared curriculum helpers, a fifth stored curriculum, and a probe before the shapes** (R03-G05-03, 2026-12-04).
  - The helpers every curriculum copied are lifted into VisualCoreSimulation (suite `CurriculumHelpers`, filter
    `CurriculumHelpers`): `CurriculumText.levelID`, `isWithin`, `resourceData`, `LevelVarietyPlanner.planCurriculum`
    and `SeededRandom.partialShuffle`. Each adopting game keeps a one-line forward, and its stored curriculum and
    pinned digest prove the lift byte-identical (`--filter "HarmonicHelixCoreTests|RippleClockworkCoreTests|
    PrismSymphonyCoreTests|HarmonicArchipelagoCoreTests"`).
  - `resourceData` is tested without a bundled resource: the test writes `<name>.json` into a fresh temporary
    directory and opens it with `Bundle(path:)`.
  - Lift only a helper whose draws are identical. Binary Gardens' `partialShuffle` maps indices with
    `index(below:)`, not `int(_:)`, so it keeps its own.
  - `ColorAlchemySpiresProbeTests` prints the solver work and certificate size per band shape before any shape is
    fixed. Its first run showed that three disc kinds at two heights exceed the certificate limit, so bands 4–5 were
    narrowed in the spec before any compiler code was written.
  - The curriculum (`ColorAlchemySpiresCompilerTests`, `ColorAlchemySpiresCurriculumTests`) compiles each band once
    per process, about 1.3–3.9 s per band and 6 s for all 100 levels. The resource is written with
    `VC_WRITE_CURRICULUM=<absolute path>`; the digest was pinned after the writing run and two host runs agreed.
  - Before the resource exists the file holds `{}`, and every catalog test fails with `.resource`. That run shows
    only that the bands compile; it is not evidence for the catalog.
  - `check_documented_api.py` takes one `--sources` directory per run, so a check over two directories is two
    run-checks.
- **Shared bounded stacks and a solver with a monotone global constraint** (R03-G05-02, 2026-12-04).
  - `BoundedStacks` (VisualCoreMath, suite `BoundedStacksTests`) ranks every stack of 0 … H symbols and plans
    push/pop edits; it is checked against a brute-force listing (alphabets 1 … 6, heights 0 … 3) and a breadth-first
    edit search. Color Alchemy Spires' solver values each plinth by a rank (`--filter ColorAlchemySpiresCoreTests`;
    suites `ColorAlchemySpiresConstraintTests`, `ColorAlchemySpiresSolverTests`, `ColorAlchemySpiresReplayTests`).
  - A global constraint can still be decided early when it is monotone: the tray is checked at every depth on the
    assigned plinths alone, with unassigned plinths read as empty. Reading them at their start stacks would count
    their discs against the tray and make a dead end unsound.
  - A witness built from per-plinth edits must lift everywhere before it places anywhere, or the tray refuses a disc
    still held by a later plinth; the tests replay every witness through the puzzle contract move by move.
  - From a level's own start, undoing the witness's last move is always accepted and never solves, so `noContrast`
    can only be shown from a solving start (`trivial`).
  - An agent hand-derived exact work counts (cas-10-impossible: 211 nodes, 106 entries) and the first host run
    matched them; the replay digest still needed two agreeing runs before it was pinned.
- **A shared build-and-name step, an annular outline, and a sixth geometry scene** (R03-G06-04, 2026-12-05).
  - `SceneMeshBuild.meshed`/`closed` (with the protocol `SceneMeshFailure`), `MeshOutline.annularSector` and
    `Mesh.flatPrism` are lifted into VisualCoreScenes (suite `SceneMeshBuildTests`, `--filter SceneMeshBuildTests`).
    The five earlier scene compilers forward to them; their pinned digests and refusal texts prove the lift
    byte-identical (`host-adopt`), and their package manifests are rewritten in the same commit.
  - `GradientLocksmithSceneProbeTests` prints `PROBE scene-vertices <row> <count>` for the largest lock before the
    detail rows are fixed (13,098 at row 0 against tier 3's 39,321, strictly falling over the four rows).
  - `GradientLocksmithSceneTests` sweeps 800 scenes once in parallel (about 15 s on the host, 21 s on the simulator)
    and checks every part against the geometry rules independently of the compiler; five scene digests are pinned
    and equal on the host and the iOS 27.2 and 26.5 simulators.
  - Geometry checks must not lean on vertex centroids: a wide annular wedge (3 sectors) has its centroid inside the
    inner radius, and duplicated seam vertices bias a sphere's centroid. The block check bounds the radius by both
    ends instead, and the rotation check splits the free wheel's handle off by height and matches its top pole.
  - `GradientLocksmithStillTests` (simulator) draws 5 stills at 256 x 256 (drawn 1.0, stray 0.0) with equal SHA-256
    on iOS 27.2 and 26.5; `updateRebuildsOnlyChangedParts` turns one free wheel and expects one wheel rebuilt.
  - Converge's copy check found the detail-row fallback loop in all six round-three scene compilers;
    `SceneRowPlan.firstFitting` with `SceneBudgetFailure` (suite `SceneRowPlanTests`, `--filter SceneRowPlanTests`)
    replaced it, and the six games' pinned digests and refusal texts proved the behaviour identical
    (`--filter SceneTests` over ExperiencesRound03).
- **A shared stored-catalog envelope and a sixth stored curriculum** (R03-G06-03, 2026-12-05).
  - `CurriculumDocument` (VisualCoreSimulation, suite `CurriculumDocument`, `--filter CurriculumDocumentTests`) is
    checked against a hand-written byte string and each refusal; the five earlier curricula's own byte-equality and
    pinned-digest tests prove the adoption (`host-adopt`: five runs, 830 tests).
  - Gradient Locksmith's compiler and catalog are the suites `GradientLocksmithCompilerTests` and
    `GradientLocksmithCurriculumTests`; `VC_WRITE_CURRICULUM=<path>` writes a fresh
    `GradientLocksmithCurriculum.json` instead of comparing. The planning probe (`GradientLocksmithProbeTests`)
    prints the solver's figures per band shape.
  - The probe ran before the shapes were fixed and kept all five (largest certificate 201 entries); the whole
    catalog compiles in about 2 s, so no band is split across test classes.
  - Two agents modelled the rules in Python before the first build; every fixture held on the first run. The
    curriculum agent kept editing after its files appeared, so the lead compared the installed copies with the
    drafts before pinning.
  - Converge's copy check then found the manifest validation order in all six curricula and the digest-lines loop in
    all six; `CurriculumManifestCheck` and `CurriculumText.catalogDigest(id:entries:line:)` (suite
    `CurriculumManifestCheckTests`) replaced them, and the unchanged refusal tests and pinned digests of all six games
    proved the behaviour identical. Enum cases satisfy the protocol's static requirements, so no game wrote a mapping.
  - The second converge pass found the band-fill error mapping (four compilers) and the stored-level decode (six
    curricula); `CurriculumBandFiller.fill(…, as:)` with `CurriculumFillFailure` (suite `CurriculumBandFiller
    mapped to a game error`) and `StoredJSONValue(trustedJSON:)` replaced them, again with every pin unchanged.
- **A shared replay loop and a solver over geared wheels** (R03-G06-02, 2026-12-05).
  - `PuzzleReplay` (VisualCoreSimulation, suite `PuzzleReplayTests`, `--filter PuzzleReplayTests`) is checked on a
    toy counter play and toy puzzle rules: the digest equals a `FingerprintChain` built by hand, and a move replay
    stops at the first move that is not listed or is refused. Gradient Locksmith's replay uses it (suites
    `GradientLocksmithSolverTests` and `GradientLocksmithReplayTests` under `--filter GradientLocksmithCoreTests`).
  - Geared wheels are never search variables: a setting is built from the free wheels' values through the lock's
    own prefix rule, and the brute force enumerates only those settings, so a solver that searched a follower or left
    it at its start would disagree with it on gl-04-gear-against and gl-05-chain.
  - A test file's fixtures were `fileprivate`; the lead widened the enum to internal instead of copying the levels,
    keeping the members typed by the file's private model `fileprivate`, and reran the unchanged suite first.
  - One `#expect` comparing a modular-arithmetic literal could not be type-checked in reasonable time; a named
    `let` fixed it. Scan new test files with `-warn-long-expression-type-checking` before CI does.
  - An agent's Python model again predicted every work count and certificate before the first build; the replay
    digest was pinned after two agreeing host runs.
- **A shared cheapest-solution keeper and contrast search** (R03-G07-02, 2026-12-06).
  - `CheapestSolution` and `PuzzleContrast` (VisualCoreSimulation, suites `CheapestSolutionTests` and
    `PuzzleContrastTests`, filter `'CheapestSolutionTests|PuzzleContrastTests'`) lift the private `Tracker` and the
    contrast loop the round-three solvers repeated. Bessel Fountain's solver (`BesselFountainSolverTests`,
    `BesselFountainReplayTests`; 104 tests in 7 suites, under two seconds on the host) uses both.
  - A mutating call inside `#expect` does not compile (`'$0' is immutable`); bind the result with `let`, then expect
    it. The agent's stand-in `#expect` hid this, so a scratch compile with a stand-in macro is no proof.
  - The witness steps must respect a shared resource (the pump): lowering steps of every slot come before any raising
    step. A test replays a naive slot-order path and expects the puzzle to refuse it, which proves the order matters.
  - Two agents' Python models predicted every certificate, work count and named witness before the first build; the
    only open item on the first full run was the "RECORD" digest pin.
- **A shared height ramp and a seventh lit look** (R03-G07-05, 2026-12-06).
  - `MeshHeightRamp` (VisualCoreScenes, suite `MeshHeightRampTests`, 8 tests) writes a vertex's normalised height
    into uv.x. Ripple Clockwork's inline loop was replaced by it; the adoption was proven by its host suite, its scene
    digests and its five lit stills, all byte-equal on iOS 27.2 and 26.5.
  - The probe (`BesselFountainLookProbeTests`) evaluates the class formulas on the shared shading functions before any
    look code. The still runs later raised two of its constants (glowBase 0.15, risingGain 4.0), so the probe was
    rerun with them (`probe-2`) and the look digest re-pinned. A probe fixes an order, not a visual strength: measure
    the glow band on real frames before pinning.
  - `BesselFountainLookTests` (28 tests, about 6 s) checks the CPU twin and the codes over the 200 curriculum scenes.
    `BesselFountainLookParityTests` and `BesselFountainLitStillTests` (18 tests on both runtimes, about 25 s) check GPU
    parity (worst 1/255) and the five stills in `docs/apps/bessel-fountain/stills-lit/ios27` and `ios26` (0/255
    apart).
  - Still measures learned on the first runs:
    - A glow band "outside every part" is empty around a sheet that sits in a basin. Measure it outside the glow
      sources' silhouettes only.
    - Compare heights on a frame drawn with the ripple and rhythm amplitudes at 0, since a ripple crest can light a
      trough.
    - Compare a ring only over at least 4 pixels. The centre fan covers about one.
    - A touched slab shows amber only where the water stays below its top face.
- **A shared closed band and a seventh scene compiler** (R03-G07-04, 2026-12-06).
  - `Mesh.band` (VisualCoreScenes, suite `MeshBandTests`, 7 tests) is the closed solid of revolution of a rectangle; a
    band profile repeats its first point and validates closed after the position weld. The probe
    (`BesselFountainSceneProbeTests`) built the rules-maximum scene from shapes alone before any compiler code: 20,402
    vertices at row 0, far below tier 3's 52,428.
  - `BesselFountainSceneTests` (19 tests, about 46 s on the host) sweeps 800 scenes once and checks every part against
    geometry the test computes itself; five scene digests are pinned after two agreeing host runs.
  - Shapes merged into one part must never share a wall ring: two lids of one ceiling over overlapping rings (bf-064,
    bf-085) would weld into edges of four triangles, so such lids share one slab over their union. A shared pole
    without a shared edge (plinth top, column bottom) is accepted by the validation.
  - A bevelled box's vertex mean is not its centre (its grid is not symmetric in vertex count); check a tile's place
    by its bounding-box midpoint.
  - With the scene suites CI's `round03-host-tests` took 36 min of its 45 (80 %), so it runs as two halves by game,
    the same filters as the local `ci-local-a` and `ci-local-b` runs; a new round-three game joins one half's filter.
- **A shared band assembly and a seventh stored curriculum** (R03-G07-03, 2026-12-06).
  - `CurriculumBandAssembly` (VisualCoreSimulation, suite `CurriculumBandAssemblyTests`, 8 tests) is the band
    assembly five compilers copied: band and authored-count guards, the authored levels through the game's check
    with a shared `seen` set, then the filler. Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago, Prism
    Symphony and Ripple Clockwork adopt it; their core suites (`host-adopt`) prove every stored curriculum and pinned
    digest unchanged.
  - Bessel Fountain's compiler and catalog are the suites `BesselFountainCompilerTests` (16 tests) and
    `BesselFountainCurriculumTests` (27 tests); `VC_WRITE_CURRICULUM=<path>` writes a fresh
    `BesselFountainCurriculum.json` instead of comparing. The planning probe (`BesselFountainProbeTests`) measured
    the band shapes first; a first probe run showed profile twins no crown separates, and two generator rules
    (disjoint adjustable mode lists, nonzero full and fixed target levels) removed them before any code was written.
  - All 100 levels are brute-forced with the public judgement (largest space 1,372 settings) and every certificate
    is re-checked; the whole catalog compiles in under half a second on the host.
  - A resource written in the same run that loads it fails every load test: the bundle was built from the `{}`
    placeholder. Write first, then run again to compare.
- **Phase Prism interaction and seven lifts** (R03-G08-06, 2026-12-10).
  - `PhasePrismInteractionTests` (29 tests, about 35 s on the host) drives 38 pointer transcripts from
    `PhasePrism/SceneTests/Fixtures/interaction-transcripts.json` through the controller and pins an interaction
    digest; picking is checked against an independent ray test on 64 lattice points of pp-021, pp-041 and pp-081.
    `PhasePrismInputTests` and the highlight cases of `PhasePrismLookParityTests` run on both simulator runtimes.
  - The lifts (reframe, `resetView()` returning a moved flag, history titles, code-range bounds, `SceneTestGeometry`,
    `saturatedIfWhite`) were adopted by seven games; each game's host suites (`adopt-host-a`, `adopt-host-b`) and
    input tests on iOS 27.2 passed unchanged.
  - Lessons:
    - A new GLSL helper goes in a new include file (`vc/saturate.glsl`): editing a shared include changes the
      expanded source of every includer and stales other games' shader pins. Only the adopter's own highlight
      programs were re-recorded (a "RECORD" pin prints the value on the simulator and fails closed).
    - A counterexample named by the spec must be found, not assumed: two packets light the same facet on no level's
      start in pp-061 or pp-081; the depth-pick test searches every multi-packet level at its start and target
      settings and found pp-069.
    - A near-grey role colour (frosted glass) has no stable hue; check its highlight by saturation, not hue.
    - Read the attestation's `exit_code`: the run-check line printed through a pipe ends with the pipe's exit.
- **An eighth lit look with no shared change** (R03-G08-05, 2026-12-10).
  - The probe (`PhasePrismLookProbeTests`, 2 tests) measures the vertex count of each shape the scene compiler merges
    per detail row (the part-code run lengths) and the class order on the shared shading functions before any look
    code. Its first run added a glass cap (0.12): a full film otherwise outshone a magenta source.
  - `PhasePrismLookTests` (26 tests, about 16 s) checks the CPU twin, the exact facet intensities n ÷ 4^k and the part
    codes over the 200 curriculum scenes, the state uniforms, the glow graphs, the shimmer step and the refusals.
    `PhasePrismLookParityTests` and `PhasePrismLitStillTests` (18 tests on both runtimes, about 40 s) check GPU parity
    and the five stills in `docs/apps/phase-prism/stills-lit/ios27` and `ios26`.
  - Lessons from the first runs:
    - Two emissive classes that both pass linear luminance 1 are fitted to white and cannot keep an order in a still.
      Keep the brightest class's whole colour below 1, and the next class below it.
    - A glow threshold sees the whole colour (lit, specular and emission), not the emission alone. Check "stays below
      the glow" on the face-on colour at the largest shimmer gain.
    - Uncoded vertices (code 0) must have one class on CPU and GPU; here both draw them as metal.
- **Polar Waveglass interaction and a code-split pick lift** (R03-G09-06, 2026-12-11).
  - `PolarWaveglassInteractionTests` (30 tests, about 29 s on the host) drives 43 pointer transcripts from
    `PolarWaveglass/SceneTests/Fixtures/interaction-transcripts.json` through the controller and pins an interaction
    digest; picking is checked against an independent ray test on 64 lattice points of pw-001, pw-041 and pw-081, and
    all 50 PROBE lines are equal on the host and both simulator runtimes. `PolarWaveglassInputTests` and the 13
    highlight cases of `PolarWaveglassLookParityTests` run on iOS 27.2 and 26.5 (22 tests, about 45 s).
  - The lift `PickShape.codedBox` / `codedMesh` (`PickShapeCodesTests`, 5 tests) replaced Phase Prism's private body;
    its interaction digest and input stills stayed unchanged.
  - Lessons:
    - Measure a screen extent at the camera the controller uses: the planning probe read the compiler's camera, but
      the portrait framing pulls back, so every twist ring fell below the touch radius and the sweep took its
      fallback until the player zooms in.
    - Test a highlight bound only on the classes a highlighted part draws: the disk's raised cap uncovered its film
      colour, which is no role colour, and the disk is never highlighted.
    - A test file drafted against a contract fails to compile on the first device run when the code adds a case or a
      parameter; give the test agent the implemented signatures before the simulator run.
- **A ninth lit look with no shared change** (R03-G09-05, 2026-12-11).
  - The probe (`PolarWaveglassLookProbeTests`, 2 tests) measured the run lengths and the class order on the shared
    shading functions before any look code. Its first run failed three checks: the unsolved rim's face-on colour
    passed the glow threshold, the ember rim could not stay above a holding gate when solved, and the pointer lifted
    the lens mask above the disk. Run 2 tuned rimBase, rimSpan, solvedGain, gateCore, pointerCore, a lens cap and the
    ember colour.
  - `PolarWaveglassLookTests` (27 tests, about 21 s) checks the CPU twin, the exact radii and ρ over the 200
    curriculum scenes, the part codes, the state uniforms, the glow graphs, the shimmer step and seam, and the
    refusals. `PolarWaveglassLookParityTests` and `PolarWaveglassLitStillTests` (17 tests on both runtimes, about 30 s)
    check GPU parity (56 grids, the GLSL `pw_rho` among them) and the five stills in
    `docs/apps/polar-waveglass/stills-lit/ios27` and `ios26`.
  - Lessons from the first runs:
    - A travelling wave whose position is an angle must close on itself: with θ ÷ 2π as the position, a wavelength
      that does not divide the turn jumps where θ wraps (0.22 in gain at spoke 0). Round the wavelength to whole
      waves per turn and assert the seam.
    - An order between neighbours that differ by one radius unit cannot survive a shimmer. Assert it only where the
      gains differ by more than the shimmer's own swing, and print the rest.
    - A parity fragment must include every source its program does (here the ρ function sits apart from the shading
      function), and it must bind the palette's backdrop uniforms itself, not only the rim colour.
- **A ninth scene compiler and a lifted polar outline** (R03-G09-04, 2026-12-11).
  - `MeshOutline.polar` (VisualCoreScenes) came from Harmonic Archipelago's crown loop. Its spoke points use the
    crown's expression term for term, so the crown adopts it with every pinned Harmonic Archipelago digest unchanged
    (306 tests); `MeshOutlinePolarTests` (5 tests) reproduce the crown's loop literally and compare bits.
  - The probe (`PolarWaveglassSceneProbeTests`) counted the rules maximum from the shared shapes first: 17,333
    vertices at row 0 and 4,447 at row 3; the largest curriculum scene is pw-095 (18,838 at row 0).
  - `PolarWaveglassSceneTests` (22 tests, about 70–85 s on the host) sweep 800 scenes once. Sub-shapes of a merged
    part are told apart by height (crest beads are the only rim vertices above z 0.085), by runs of one capsule's or
    band's vertex count (posts, bands) and by a band's depth (0.09 + 0.0005 · shard).
  - Check a fixture's arithmetic against the rule table: two equal lenses cancel with twists 12 apart (the table's
    half period), not 12 ÷ petals; the test computes the flat rim rather than assuming it.
  - Half b of CI's `round03-host-tests` had taken 32 of its 45 minutes; with these suites the local half b passed 560 s,
    so CI runs three parts: a, b (Harmonic Helix, Prism Symphony, Ripple Clockwork) and c (Phase Prism, Polar
    Waveglass), as the local `ci-local-b1` and `ci-local-b2` runs.
  - The digest a stand-in drafting copy of the shared outline produced equalled the real one: drafting against the
    contract's exact operator order paid off.
- **An eighth scene compiler with no shared change** (R03-G08-04, 2026-12-10).
  - The probe (`PhasePrismSceneProbeTests`) counted the rules-maximum scene from the shared shapes before any compiler
    code: 60,318 vertices at row 0 and 16,074 at row 3; it also named the largest curriculum scene (pp-093, 20,458).
  - `PhasePrismSceneTests` (21 tests, about 60 s on the host) sweeps 800 scenes once; light beads are found by cutting
    a merged part into runs of one sphere's vertex count and matching each run's bounding-box midpoint to an expected
    facet. Five scene digests are pinned after two agreeing host runs.
  - A shared sphere has 4s² + 1 vertices (its poles are single points), not (2s + 1)²; count with the builder.
  - Check a claimed extreme against the rules before making it a fixture: the "1/4^8" dim facet the spec named cannot
    be reached by unit quarter-turn chambers; a seeded search (seed 7, 40,000 crystals) found 1/64, which is the
    fixture.
  - The digest ends with the judgement line, so a `certifiedImpossible` level does not digest like its physical twin.
- **A shared acceptance verdict and an eighth stored curriculum** (R03-G08-03, 2026-12-10).
  - `CurriculumAcceptance` (VisualCoreSimulation, suite `CurriculumAcceptanceTests`, 12 tests) is the check chain
    after a curriculum solve that five compilers copied: kind, certificate, uniqueness, target, move band, budget,
    contrast, then the replay at most once. Color Alchemy Spires, Harmonic Archipelago, Prism Symphony, Gradient
    Locksmith and Bessel Fountain adopt it; their core suites (`host-adopt`, 210 tests) prove every stored curriculum
    and pinned digest unchanged. Three of them map a thrown solver error to `undecided`, kept as it was.
  - Phase Prism's compiler and catalog are the suites `PhasePrismCompilerTests` and `PhasePrismCurriculumTests`
    (27 tests); `VC_WRITE_CURRICULUM=<path>` writes a fresh `PhasePrismCurriculum.json`. Write first, then run again
    to compare (the bundle of the writing run still holds the `{}` placeholder).
  - `PhasePrismProbeTests` runs the compiler's own candidate step per band shape and prints `PROBE` lines (attempts,
    rejections by reason, work, certificate and space); it replaced a planning probe that ran on a Python model of
    the light rule, whose band figures it confirmed.
  - The four twin-exclusion rules (no stacked dials, no dark dial, no dial below every judged facet, a harmonic dial
    seen through a fixed odd-arm chamber) were found on the Python model before any Swift: without them three of
    four band-3 drafts had several solving settings that no added bead or trap can separate.
  - The whole catalog compiles in about 18 s on the host (the 3-packet band 16 s); the curriculum suite takes 31 s
    with the brute force of every level of at most 4,096 settings.
- **A shared start draw and a ninth stored curriculum** (R03-G09-03, 2026-12-11).
  - `CurriculumDraw` (VisualCoreSimulation, suite `CurriculumDrawTests`, 9 tests) is the start draw over
    domain-index vectors and the competitor pick that Phase Prism's compiler held privately. A reference copy of
    Phase Prism's old loop inside the test compares 1,000 seeded cases, results, generator states and the number of
    random calls; Phase Prism forwards to it and its core suite (`phase-prism-unchanged`, 210 tests) keeps the stored
    curriculum, its digest and its core `PROBE` lines unchanged.
  - Polar Waveglass's compiler and catalog are the suites `PolarWaveglassCompilerTests` (27 tests) and
    `PolarWaveglassCurriculumTests` (25 tests); `VC_WRITE_CURRICULUM=<path>` with the filter
    `PolarWaveglassCurriculumTests/writeFreshCatalogWhenAsked` writes a fresh `PolarWaveglassCurriculum.json`
    (write first, then run again to compare). The whole catalog compiles in about 2 s; the core suite of 159 tests
    takes under 6 s.
  - `PolarWaveglassProbeTests` prints one `PROBE` line per band from the compiler's own candidate step.
  - Lesson: a success criterion on the move medians across bands depends on the seed. The first seed tied bands 1
    and 2; trying a fixed family of seeds in order and keeping the first that passes (the rule written in research
    §Tuning) fixed it without touching a check. Choose the seed before the digest is pinned, never after.
- **A hue-ring solver with no shared change** (R03-G13-02, 2026-12-25).
  - `SpectrumGardenSolver` is the first solver written straight onto `CheapestDialSearch.run` (sizes all 12, every
    dial a ring), so no VisualCore line changed. `SpectrumGardenSolverTests` (24 tests) and
    `SpectrumGardenReplayTests` (22 tests) bring `SpectrumGardenCoreTests` to 103 tests in 7 suites, about 16 s on the
    host (`host-core-r3`); almost all of it is the brute force of the two 248,832-setting fixtures, computed once.
  - An independent Python model predicted every node count, certificate size and contrast of the 10 fixed levels, the
    three counterexamples, `r03-g13-cx-still` and 20 small levels; all matched on the first run.
  - Lesson: a test that adds the contrast turn after the witness must expect a `budgetExhausted` refusal when the
    witness already spends the level budget, not merely "not solved"; the first run failed exactly there.
  - The replay digest of the 20-action list was pinned by the RECORD rule after two agreeing host runs.
- **A line-and-ring solver with no shared change** (R03-G14-02, 2026-12-25).
  - `SurfaceSonataSolver` runs `CheapestDialSearch.run` over two entries per turnable patch: a frequency line of 4
    (`wraps` false, the first solver to use a non-wrapping entry) and a phase ring of 12; the membrane judges only full
    vectors, converted as 12 · e₂ᵢ + e₂ᵢ₊₁. No VisualCore line changed. `SurfaceSonataSolverTests` (24 tests) and
    `SurfaceSonataReplayTests` (21 tests) bring `SurfaceSonataCoreTests` to 109 tests in 7 suites, about 3 s on the
    host (`host-core-r3`); the three-patch `trio` (110,592 settings, 122,357 nodes) is solved once in about 2.5 s.
  - An independent Python model predicted every node count, certificate size, dead-end split, target, turn list and
    contrast of the 10 fixed levels, the counterexample and keeper levels, `r03-g14-cx-still` and the 20 seeded
    `sf-*` levels; all matched on the first run.
  - The replay digest of the 20-action list was pinned by the RECORD rule after two agreeing host runs.
- **Six shader pieces for Round 4, each with a CPU twin and one digest over 264 twin values** (R04-F05, 2026-12-27).
  - The audit maps 37 shading needs of 25 games to declarations by file and line; a copy with one wrong line number
    makes `audit-probe` exit 1.
  - Parity on iOS 27.2 and 26.5 (`parity-27-x`, `parity-26-x`, 38 tests each): at most 1 of 255 per channel, limit 2.
    The twin digest was read on the macOS host and on iOS 27.2 (`twins-27-x`, 161 tests), not on iOS 26.5.
  - A filter names suites, not files. Six files here hold a second suite (`LitProgramTableGPUTests`, the
    `…PresenterMemoryTests`), which the planned filter left out. Compare the run's count with the count of the files.
  - Still tests measure a mask from the CPU twin and a control: the mask of the wrong pose must fail the same measure.
    A six-sided prism was no use, because its outline looks almost the same twisted or not.
  - After the drawing began to keep renderers, seven recorded games ran again: input, lit pictures, marks and failure
    seams, and nine stored pictures were equal byte for byte.
- **Four shared mesh builders for Round 4; older builders forward to them only after their digests were pinned**
  (R04-F04, 2026-12-26).
  - Audit first: 58 geometry needs of 25 games, of which 12 needed something new. `audit-probe` compares every cited
    file and line with the sources (150 entries), and a copy with one wrong line number makes it exit 1.
  - `Mesh.capsule` and the edge tubes now forward to the new code. Their digests were pinned before the change
    (`capsule-pins`), then read again after it, together with the scene digests of 15 Round 3 games (`scene-pins`).
  - `CurveSamples` and the tick ribbon share one rule for dropping repeated points, moved into one helper by its own
    step (`runs-helper`) with every ribbon pin equal.
  - Rows such as `git diff --exit-code` or a filtered test run can pass without proving anything. Their commit base or
    their test count is therefore read and quoted in each tick.
  - Simulator through the export: `scenes-27-x` and `scenes-26-x` (911 tests in 93 suites each), `stills-27-x` (5
    tests, stills of 64 x 64 in `docs/architecture/geometry-audit-round4/ios27`), `curve-frames-27-x` (6 tests).
  - The still camera looks from yaw -0.6 and pitch 0.35 at three times the bounds radius. A flat facet seen almost from
    the side covers few pixels (62 for the wedge edges), so the covered count is predicted before the run.
  - A trimmed clone for the reference regression must hold `Harnesses/` and `Apps/`; without them two steps fail.
- **Four shared exact kernels for Round 4, each proven against an independent model before any game uses it**
  (R04-F03, 2026-12-26).
  - Audit first: the 51 math needs of the 25 Round 4 games were mapped to existing declarations by file and line; only
    5 needs (4 kernels) were new. `check_doc_names.py` proves every cited name exists, but it does not check line
    numbers: after an edit moves a declaration, recheck the citations (the `hash()` citation moved from :261 to :267).
    Run `audit-names` only after the API baseline update, since the new kernel names are not in the baseline before.
  - A stdlib Python model predicted every fixture value and replay hash before any Swift was written. It first
    reproduced R03-F03's committed 64-cut hash, which proves the shared byte layout; then four agents, tests first,
    matched all four hashes on the first host run (K1 `1318680e…`, K2 `d5bc8cb9…`, K3 `0fc25e23…`, K4 `bc34a340…`).
  - A public helper added by an access edit needs its baseline line in the same commit (`canonicalBytes()`, +1);
    the baseline stores unique normalized lines, so 32 new declarations gave +26 lines, not +32.
  - Measure suite times alone (`--no-parallel --filter <Suite>`): the K3 suite showed 4.4 s inside the parallel
    package run but 0.76 s alone; two 2,048² masks take 0.23 s after the agent moved the two transform passes to
    unsafe buffer pointers (9.6 s in debug before). Times are printed, never asserted.
  - The K4 grid of 1,296 total-internal-reflection verdicts is computed in the test with the exact integer test and
    compared with the reference, not stored as 1,296 literals.
- **A twenty-first stored curriculum on a VisualCoreMath permutation lift, equal to its Python model on the first full
  compile** (R03-G21-03, 2026-12-26).
  - Lift first, in its own install-and-commit window: `IndexPermutations.all(count:)` and `next(after:)` (every order
    of 0 ..< n in ascending lexicographic order; the next order of a multiset), 3 tests against brute force
    (`host-vc`), API baseline +3 (6,525), the whole `VisualCoreMathTests` (515 tests, `host-vc-math`) and the
    reference regression in two chunks after the lift commit. Its two private copies, in Wavefront Weaver's and Neon
    Mosaic Route's tests, were replaced by calls and both suites stayed at 31 and 25 tests (`ww-unchanged`,
    `nmr-unchanged`); the third copy, VisualCore's own `TileArrangementsTests` oracle, was kept on purpose.
  - Phase Garden's compiler, curriculum, 10 authored recipes, probe, oracle and recompile tests, drafted by nine agents
    against the contracts and integrated by the lead: `PhaseGardenCoreTests` grows by 51 tests in 6 suites to 165
    tests in 14 suites, 27.1 s on the host (`host-core-r3`) and 53.8 s and 54.3 s on the iOS 27.2 and 26.5 simulators.
  - The Swift port reproduced the model on the first run: `probe-full` (1,000 attempts per band; accepted 248, 437,
    123, 43, 5) equals the model in every count, reason, move, repair round and counter run, and the write path
    printed `equal` against the model digest (`4bc24892…`, 66,233 bytes, 144.7 s, of which the compile 74.4 s).
  - One test-side miss: a draft whose every loop syncs inside a horizon shorter than the loop has no level with an
    unsynced start, so the test's plain-enumeration carrier was nil (3 of the 140 drafts of 7 counter cases); the compiler already
    rejected those drafts `blocked`, and the test now asserts that instead of requiring a carrier.
  - Measure the recompile before fixing its table: `recompile-measure` runs with `--no-parallel` so its seconds are
    serial; the provisional table had one case at 10.9 s and one at 9.7 s, split into 16 cases, the longest 9.6 s
    serial (one slot, s17) and 21.7 s under the parallel runner. The oracles run in 8 proof ranges.
  - CI: `ci-mirror-c` took 397.6 s with Phase Garden's new suites (base 350.2 s), below the 432 s warning, so Phase
    Garden stays in group c.
- **A twentieth stored curriculum on two VisualCoreMath lifts, equal to its Python model on the first full compile**
  (R03-G20-03, 2026-12-26).
  - Lift first, in its own install-and-commit window: `CellGrid.stepImage(axis:sign:under:)` (the axis and sign of a
    unit step after any of the eight grid symmetries) and `ShuttleStep.starts(amplitude:standingAt:afterTicks:)`
    (every shuttle start that stands on an offset after n steps), 6 tests in 2 suites against 4,480 commuting cell
    maps and 1,535 brute-force starts (`host-vc`), API baseline +2 (6,522), the whole `VisualCoreMathTests` (512
    tests, `host-vc-math`) and the reference regression in two chunks after the lift commit.
  - Time-Lock Labyrinth's compiler, curriculum, 10 authored recipes, probe and oracle tests, drafted by eight agents
    against the contracts and integrated by a ninth in a scratch copy: `TimeLockLabyrinthCoreTests` grows by 60 tests
    in 5 suites to 173 tests in 13 suites, 36.8 s on the host (`host-core-r3`) and 57.9 s and 40.7 s on the iOS 27.2
    and 26.5 simulators (`core-27`, `core-26`).
  - No level exists at the hidden patterns (the initializer refuses an escaping start), so the compiler judges any
    pattern set on the recipe's closed level (every free gate closed), which can never escape; 176 sampled drafts and
    122 repaired recipes built theirs and none escaped, and the guard reason `closed` was never met.
  - The exact counter (one judgement per timeline, at most 125) equals the R03-G20-02 solver in count and competitor
    on 200 probe levels (40 per band, the last band in two cases of 20) and on all 100 stored levels.
  - The probe has two modes: the CI mode compiles each band's generated positions 2 … 5 through `compileSlot` and
    compares them with the stored entries (6 cases, 4.2 s); `VC_PROBE_FULL=1` runs the 1,000-attempt grounding
    (`probe-full`, accepted 143, 38, 93, 36, 18, every count equal to the model; the last band in four ranges of 250).
  - The write path (`VC_WRITE_CURRICULUM=1`) printed `equal` against the model digest (digest `1923e77f…`, 75,751
    bytes, 22.4 s, 20.1 s of it the last band, 2.8 times the model's); two agreeing host runs skipping the pin set,
    then the pin and `pin-set`. The last band compiles in over 20 s, so its recompilation runs as five slot ranges
    through `compileSlot`, bands 1 … 4 whole.
  - The decoder is proven by 30 tampered copies, each with an untampered sibling that decodes; the P1 tamper entry is
    found from the resource (tl-021, as the model).
  - CI: after R03-G19-04 moved Pendulum Timeglass to group e, `ci-mirror-c` took 350.2 s with the 8 remaining games,
    so Time-Lock Labyrinth stays in group c.
  - Lesson: two agents drafting against one reason list can still disagree on stage order; the spec's order decides.
    `accept` judges the target before solving, so cx-swap's target "00" is `targetFails` there and `unsolvable` only in
    the counter's pre-check; one draft expected `unsolvable` from `accept`, and integration changed the test, not the
    compiler.
  - Lesson: a case's own printed seconds under the parallel runner are not a serial figure, and the 30 s rule holds
    under the parallel runner. The oracle case for the last band's slots 16 … 19 took 12.8 s serially but printed
    32 … 39 s on the host, simulators and mirror while the whole target ended in 36.8 s; it was split into 16 … 17 and
    18 … 19 (at most 26.3 s). Bound a case by its own line, not by the run's total.
- **A nineteenth stored curriculum, equal to its Python model on the first full compile** (R03-G19-03, 2026-12-25).
  - Pendulum Timeglass's compiler, curriculum, 10 authored recipes and probe, drafted by three agents (A compiler, B
    curriculum, C the lead's probe) after an analyze round of 19 findings: `PendulumTimeglassCoreTests` grows to 168
    tests in 10 suites, 39.6 s on the host (`host-core-r3`) and 44.9 s and 46.4 s on the iOS 27.2 and 26.5 simulators
    (`core-27`, `core-26`); the group-c mirror takes 348.3 s of the 459 s budget, so no group move.
  - The probe level may not exist: a probe start that synchronizes is refused by the level initializer
    (`startSolved`), so the draft run, the judgement, the domain vectors and the first listed toggle have level-free
    twins (`draftPositions`, `draftJudge`, `goal`, `values`, `schedule(_:values:)`, `firstToggle`), each checked
    against `PendulumTimeglassRun` and the plain test oracles wherever the probe level builds, on every probe draft
    and every stored level.
  - The probe has two modes: the CI mode stops each band at 20 accepted (56, 128, 539, 213, 546 attempts, as the
    model); `VC_PROBE_FULL=1` runs the 1,000-attempt grounding (`probe-full`, accepted 404, 135, 43, 106, 32). Both
    re-run the candidate's stages one by one on the candidate loop's own drafts and replay every repair round.
  - The write path (`VC_WRITE_CURRICULUM=1`) printed `equal` against the model digest and every curriculum line
    (digest `1a6bfd92…`, 65,804 bytes, 7.2 s, 6.5 s of it band 5); two agreeing host runs, then the pin.
  - The whole-catalog proof re-solves all 100 levels, re-checks each certificate and counts every schedule by brute
    force (196,864 in band 5) in 27.5 s for five parallel band cases; every unreachable rejection reason has a test
    that asserts its argument.
  - The decoder is proven by 36 tampered copies, each with an untampered sibling that decodes; the P1 tamper (a move
    row of a locked pendulum) takes the first stored entry with a locked pendulum and a move row from the resource.
  - Lesson: name a tamper's target by a rule the test evaluates on the resource, not by a remembered index; the spec
    named pt-023, the rule found pt-021 (authored 3), and only the printed `PROBE curriculum-p1-entry` showed it.
- **An eighteenth stored curriculum, equal to its Python model on the first full compile** (R03-G18-03, 2026-12-25).
  - Wavefront Weaver's compiler, curriculum, 10 authored recipes and probe, drafted by three agents (A compiler, B
    curriculum, C the lead's probe) after an analyze round of 21 findings: `WavefrontWeaverCoreTests` grows to 168
    tests in 10 suites, 12.6 s on the host and on the iOS 27.2 and 26.5 simulators (`host-core-r3`, `core-27`,
    `core-26`); the group-c mirror takes 357.4 s of the 459 s budget.
  - The probe has two modes: the CI mode stops each band at 20 accepted (28, 73, 78, 165, 545 attempts, as the model);
    `VC_PROBE_FULL=1` runs the 1,000-attempt grounding (`probe-full`). Both check the pair rule, node helper, first
    move, walk and distance guard on the candidate loop's own drafts, not on a separate sample.
  - The write path (`VC_WRITE_CURRICULUM=1`) prints `equal` or `differ` against the model digest and every curriculum
    line, so a draw-order slip is found by diffing lines; here every value was `equal` (digest `83abe769…`, 72,707
    bytes), then two agreeing host runs and the pin.
  - The decoder is proven by 31 tampered copies, each with an untampered sibling that decodes (W2 on a dial's phase
    + 1 mod 12, W3 on two gliders of different phases, the budget tamper on an entry with at least two moves).
  - Lesson: agents that draft in parallel against a contract can still name each other's fixtures wrongly (a static
    `let` called as a function, `[Int]?` returned as a state); read every cross-agent name before the first build.
- **A seventeenth stored curriculum and a box-lattice symmetry lift, green on the first run** (R03-G17-03, 2026-12-25).
  - `LatticeSymmetry` (VisualCoreMath): the 8, 16 or 48 symmetries of a box lattice in lexicographic order, with cell
    and axis maps; 13 tests over 14 boxes (140 cases), checked against the test's own formulas (`host-math`,
    `host-vc`, `vc-27`, `vc-26`); API baseline +7 lines. Photon Orchard's geometry key reads it.
  - Photon Orchard's compiler, curriculum, 10 authored recipes and probe, drafted by three agents from the committed
    Color Vaults files after two analyze rounds that applied the Color Vaults lessons up front: installed unchanged,
    they built and passed on the first run. `PhotonOrchardCoreTests` grows to 159 tests in 10 suites, 14 s on the host
    and about 19 s on the iOS 27.2 and 26.5 simulators (`host-core-r3`, `core-27`, `core-26`).
  - The bands fill in 20 to 33 attempts with medians rising 1.0, 3.0, 4.0, 4.5, 7.0; the full compile takes 3.81 s; the
    resource (74,117 bytes, digest `135b76fe…`) was pinned after two agreeing host runs.
  - The probe also drafts 20 recipes per band and checks every beam's walk against the field's trace and an independent
    plain trace (`confirmWalk`), so generation and play cannot disagree on a path.
  - Lesson: the probe prints its bands as they finish, not in band order; read the shape names before judging medians.
- **A sixteenth stored curriculum; the idea gate before the duplicate check** (R03-G16-03, 2026-12-25).
  - Color Vaults' compiler, curriculum, 10 authored recipes and probe, drafted by two agents from Interference
    Orchard's files with no VisualCore change: `ColorVaultsCoreTests` grows to 161 tests in 10 suites, 7 s on the host
    and 8.5 s on the iOS 27.2 and 26.5 simulators (`host-core-r4`, `core-27`, `core-26`). The bands fill in 21 to 68
    attempts; the full compile takes 1.38 s and the resource (66,954 bytes, digest `933083ea…`) was pinned after two
    agreeing host runs.
  - Lesson: a relabelled or wholly changed copy of an authored level can teach fewer ideas than the band needs, and the
    contract's order refuses it `untaught` before the duplicate check is reached; only the rotated and reflected copies
    are refused `duplicate`. The first two host runs failed on this; tests now read the taught ideas first.
  - Lesson: in Swift `==` binds tighter than `&&`, so `taught == !a && b` compared the wrong things (`host-core-r3`).
  - CI: with Color Vaults and Pendulum Timeglass the local group c mirror reached 472 s, over the 450 s move line.
    Its heaviest game was Polar Waveglass (scene, look and interaction suites, about 105 s), not a curriculum, so
    Polar Waveglass moved to group d (`ci-mirror-d` 324 s, `ci-mirror-c-r3` 297 s locally).
- **A GLSL look with a lifted lamp term, its CPU twin and lit stills** (R03-G16-05, 2026-12-26).
  - Lift: `LitShading.lamp` (VisualCoreShaderSource, 4 tests in `LitLampTests`) and its GLSL twin `vc_litLamp` in
    `vc/lamp.glsl`; `host-rendering-parity` and `-26` print `PROBE lamp-parity 0`. `ShaderProgram` gains
    `setIfPresent(_:vec2Floats:)` and `(_:vec4Floats:)`. Polar Waveglass's CPU twin adopts the lamp (7 sites) with
    its look digest unchanged (`pw-unchanged` 31 tests, `pw-sim-27`/`-26`, `pw-stills-27`/`-26` at 0/255), and its
    package manifest is rewritten in the same commit (`manifest-pw-write`, then `manifest-pw`).
  - The class values came from a probe run once before the look existed (`ColorVaultsLookProbeTests`, run lengths
    per class); they were recorded in research, not tuned afterwards.
  - Scene: `VaultLookTable`, `VaultShading` and `VaultPartCodes` (32 look tests in 2 suites). RECORD path:
    `host-look` and `host-look-a2` printed the same `PROBE cv-look-digest`; pinned in `ColorVaultsLookPinTests`, then
    `host-look-pin`. `sim-27` and `sim-26` print the same digest and `PROBE uniform-vectors` per program (at most 44;
    the largest is the vault at 41).
  - Parity: `ColorVaultsLookParityTests` (6 tests) draws 12 surface grids (the tube at two beats), 5 backdrop grids
    and 12 zero-vector grids and compares them with the CPU twin within 2/255.
  - Lit stills: `ColorVaultsLitStillTests` alone per runtime with `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell
    (`stills-27`, `stills-26`); the `SHA256SUMS` files are written by hand with `shasum -a 256` and read by
    `compare_stills.py` (`stills-compare-sums`, worst 0/255).
  - CI: `ci-mirror-d` took 442.8 s locally, inside the 432 … 459 s warning band, so nothing moved; the next group-d
    feature measures the group before adding suites.
- **A command must end the sweep it interrupts; eight recorded games repaired** (R03-G17-06, 2026-12-27).
  - Defect: a key pressed during a drag left the drag alive, so the finger went on turning. `repair-red` shows the new
    test failing on the old code, `repair-green` passing on the shared `TwistControlSession.endForCommand()`. Eight
    recorded games adopted it; their interaction digests are unchanged (`repair-pin-<game>`), as are their scenes
    (`repair-scenes-1` … `-3`). A repair of recorded games lists each game, its pin and its package manifest.
  - Photon Orchard: `PhotonOrchardInteractionTests` has 41 tests. Pin rule: two agreeing host runs that also equal an
    independent Python model, then the pin, then a third run that asserts it (`interaction-host-1` … `-3`).
  - iOS 27.2 from the export: `sim-27-lit` 23 tests, `sim-27-r2` 41 and 17 tests, `sim-27-pacing` 1 test: at most 3
    flashes in any 60 frames. That test also prints the swing, 0.59, so a count over a still picture cannot pass.
  - Lesson: `sim-27` failed one of 17 tests, because a piece cut from a merged part keeps all vertices of that part.
    Count the vertices that the triangles of a piece use.
- **A pacer for drawn states, and a carry over a lattice** (R03-G18-06, 2026-12-27).
  - `DrawnStatePacer`, `CarrySession` and `SceneAnnouncements` were lifted into the shared packages in a commit of
    their own; the reference regression passed on it before a game used them.
  - Wavefront Weaver: `reach-host` 15, `twin-host` 7, `interaction-host-1` … `-4` 47 tests, pinned by the same rule.
  - iOS 27.2 from the export: `sim-27-lit-x` 9 and 13 tests; `sim-27-x` 47 controller tests with the host's digest, 13
    input, 7 parity and 3 Spires tests. Two drawn states are at least 10 frames apart, with at most 3 flashes in any 60.
  - The three selection pictures per level are looked at beside the unselected ones. A number can pass while the
    selected thing is still hard to find.
- **A time line that is scrubbed, and a pacer for ticks and cuts** (R03-G19-06, 2026-12-27).
  - Pendulum Timeglass: `interaction-host-1` … `-4` 43 tests each, pinned by two agreeing runs that equal the model.
  - iOS 27.2 from the export: `sim-27-r2` repeats the 43 controller tests with the host's digest. `sim-27-pacing-r3`
    counts at most 3 flashes in any 60 frames, with a rest of 6 frames before time turns round and 10 between cuts.
  - The model prints swings and flashes side by side; two swings make one flash. Read the column before comparing.
- **Lit flowers and gust slots; compare every printed line** (R03-G21-06, 2026-12-27).
  - Host: `interaction-host-3` 47 tests, `pacing-host` 9, `host-scene-all` 128 tests in 9 suites.
  - iOS 27.2 from the export: `sim-27-base` 10, `sim-27-lit` 19, `sim-27-pacing` 2, `sim-27-r2` 47 and 17 tests.
  - `sim-27` failed 1 of 17: a test expected the flat fallback only after frame 0. The host sets the drawing up when it
    is made, so the fallback is known before the first frame.
  - Lesson: a comparison of `PROBE interaction` lines compared zero lines and passed. Compare all `PROBE` lines and
    print how many there were.
- **A time machine with doors, and a rule that changes with the zoom** (R03-G20-06, 2026-12-27).
  - Time-Lock Labyrinth, host: `interaction-host-3` 48 tests, `host-scene-all` 144 tests in 10 suites (138 s).
  - iOS 27.2 from the export: `sim-27-base` 15, `sim-27-lit` 26, `sim-27-pacing` 2, `sim-27` 48 and 18 tests; its `PROBE`
    lines equal the third host run. Nine stills with a chosen slot and a lit gate.
  - Lesson: flash series were counted at the first view only. A model at nearer cameras found 5 flashes in Pendulum
    Timeglass and 4 here for steps that give 3 at the first view. A flash bound names its camera range.
- **Six dials round a mould** (R03-G24-04, 2026-12-27).
  - Snowflake Foundry: `sim-27` 44 scene and 4 picture tests on iOS 27.2 with the five digests of the host; all of the
    picture covered, 0 % stray. Five stills in `docs/apps/snowflake-foundry/stills/ios27`.
  - CI group h (`AuroraGeode|SnowflakeFoundry`): `ci-mirror-h` 476 tests in 249 s.
- **A scene compiler checked value by value** (R03-G25-04, 2026-12-27).
  - Geode Locksmith: `host-scene-r2` 27 tests; `probe-r2` 341 printed values equal the independent model; `sim-27` 27 and
    4 tests with the same 341 values. `stills-27` draws nine pictures that were looked at.
  - `compile-time` 10.3 ms for the largest level in release. `type-check-scan` found one expression of 114 ms in a test;
    a loop replaced it, and `type-check-scan-r2` is clean.
- **Touch, keys and a highlight on a lit game; frames are drawn at display scale** (R03-G16-06, 2026-12-26).
  - Host: `ColorVaultsInteractionTests` (39 tests) prints `PROBE cv-interaction-digest`; the simulator prints the same
    digest. Ten `PROBE` lines are compared between host and simulator. Four of them print a dictionary, whose order
    Swift changes per process, so their entries are sorted before the comparison; new probes print sorted lists.
  - Simulator from a `git archive` export outside ~/Documents: `sim-build-27-x` (build only), then `sim-27-x-r2` with
    `ColorVaultsInputTests` (9) and `ColorVaultsHighlightParityTests` (5): highlight parity at most 1/255 on 11 grids,
    44, 32 and 31 uniform vectors for the three variant programs, nine stills, five older lit stills unchanged.
  - Lesson: `sim-27-x` failed because one test expected a 64 × 64 frame. A hosted view is drawn at display scale (3 on
    this simulator, 192 × 192 pixels). Tests read `frame.width`; only `RenderHost.renderOffscreen` keeps exact sizes.
  - `check_documented_api.py` on the drawing found `LitBackdropProgram`, in use since R03-G16-05, in no README. A gate
    that adds a shared type runs this check on its first consumer.
- **A scene compiler over the bead and spoke lifts** (R03-G21-04, 2026-12-26).
  - VisualCoreScenes gains `Mesh.beads` and `SpokeLayout.point` (API baseline 6,560 declarations;
    `host-visualcore-scenes` 858 tests in 87 suites). Pendulum Timeglass forwards its echo beads and dial pointer to
    them; `pt-unchanged` (34 tests in 3 suites) keeps its five digests.
  - Phase Garden's scene: seven part kinds; RECORD path (`host-scene-b`, `host-scene-a2-b`, five agreeing
    `PROBE scene-digest` values, pinned, `host-scene-r2` with 38 tests in 3 suites, `pin-set`). Two early runs failed
    and stay on record; the reruns carry `-b`. The probe's 342 promised lines equal the Python model's.
  - Mesh digests are values of the debug build: the optimiser changes the last bit of some sines. Pins are compared
    only in debug.
  - Simulator from the export: `sim-27-x` (38 + 3 tests) and `stills-27-x`; five stills in
    `docs/apps/phase-garden/stills/ios27`. iOS 26.5 follows at X-R03-G21.
- **A scene compiler that draws time as height; the scene suites move the game to CI group e** (R03-G20-04, 2026-12-26).
  - Time-Lock Labyrinth's scene has eleven part kinds; RECORD path (`host-scene`, `host-scene-a2`, five agreeing
    `PROBE scene-digest` values, pinned, `host-scene-r2` with 37 tests in 3 suites, `pin-set`). It uses the bead and
    spoke builders of R03-G21-04 and lifts nothing.
  - The 343 probe lines without times are equal on the host and iOS 27.2 (`sim-27`, 37 + 3 tests in the export). The
    longest simulator test took 93.7 s, because it waits for a walk that several tests share.
  - `stills-27` wrote five stills; their hashes agree in two runs and in `SHA256SUMS`. iOS 26.5 follows at X-R03-G20.
- **Marks beside colour, a guide panel, and three tests that failed for their own reasons** (R03-G16-07, 2026-12-26).
  - Host: 185 core tests in 13 suites and 125 scene tests in 10 (`ci-mirror-f`, 119 s with the build). The first-view
    test checks that each of 200 first views keeps its margin.
  - iOS 27.2 from the export: `guide-sim-27-r2` 11 guide and 7 progress tests, `earlier-sim-27` 35 tests. Marks agree
    with the CPU twin within 1/255; the lowest contrast is 1.46 : 1, the limit 1.2 : 1. Six stills.
  - `guide-sim-27` had failed in three tests, each time in the test: a contrast sample took 3 pixels of a side wall that
    carries no mark; a list was so high that the level to scroll to was already visible; a sentence was read before any
    check had made one. No limit was changed. Copy the corrected file into the repository before committing its record:
    here the record was committed one commit earlier.
- **A type-check scan proves nothing about files it does not compile** (2026-12-26). `touch` alone does not make the
  build compile a file again: nine `type-check-scan` runs ended with exit 0 and few or no new objects. Remove the
  game's own `*.build` folders in `.build-typecheck` first, then count the objects newer than a stamp; there must be at
  least one for every Swift file. All nine repeats (`type-check-scan-r2`, 6 to 9 s each) had no slow expression.
- **A dark flat part can fail a coverage test without a fault in its shape** (R03-G23-04, 2026-12-26).
  - Aurora Geode's scene has nine part kinds. Probe in two phases (8, then 341 lines equal the Python model), RECORD path
    (`host-scene`, `host-scene-a2`, five agreeing `PROBE scene-digest` values, pinned, `host-scene-r3` with 38 tests in 3
    suites, `pin-set`). `host-scene-r2` failed because it was started before the pins were written: never send a run in
    parallel with the edit it depends on.
  - `sim-27` drew 92.7 to 94.2 % of the covered pixels, the limit is 95 %. All missing pixels lay on the far side of
    the bed: `Mesh.band` with inner radius 0 smooths its normals over the rim, so a flat disc is shaded like a dome and
    its far side gets ambient light only. The bed's colour was too dark for the lit threshold of 8 there. Paint the
    pixels at or below the threshold red and look at the picture before touching a limit. The colour was changed, no
    limit; `sim-27-r2` (38 + 3 tests) draws 100 % with 0 % stray.
  - Group a took 455 s with these suites, above the 432 s line, so the game has its own group h (132 s; a then 337 s).
  - Five stills in `docs/apps/aurora-geode/stills/ios27` (simulator frames). iOS 26.5 follows at X-R03-G23.
- **An exact placement counter as the repair probe of a stored curriculum** (R03-G23-03, 2026-12-26).
  - Path as at R03-G22-03, with two more steps: `counter-solver` first proves the counter against the solver, and
    `proof-measure` times proofs and oracles with `--no-parallel`.
  - `proof-measure` printed 12.9 s for one oracle case of nine levels. The case was split by places (`proof-measure-r2`,
    longest 8.69 s). The suite asserts its own number of cases, so a split changes that number too.
  - 100 levels load in 0.335 s; 110 solver runs agree with the counter; 176 tests in 15 suites take 52 s in parallel.
- **A stored curriculum whose oracles are split to stay under ten seconds** (R03-G22-03, 2026-12-26).
  - Path: `build` with a `{}` resource, `probe-full` (`VC_PROBE_FULL=1`, 1,000 attempts per band equal to the model),
    `resource-write` (`VC_WRITE_CURRICULUM=1`, 2.6 s), `load-measure` (0.10 s for 100 levels), `recompile-measure`,
    `oracle-measure`, two RECORD runs (`host-core`, `host-core-r2`), `pin`, `pin-set`, `host-core-r3` (175 tests in 14
    suites, 27 s).
  - The plain oracles walk up to 76,800 settings a level. The planned 12 ranges became 22 so that no case passes 10 s
    serial (the longest printed 7.6 s; the whole suite 107 s with `--no-parallel`).
- **A fourth scene compiler over a glyph-shape lift; Pendulum Timeglass moves to CI group e** (R03-G19-04,
  2026-12-26).
  - VisualCoreScenes gains `MeshOutline.glyphShape(_:circumradius:)`, the colour-free glyph outline by shape index;
    `MeshOutline.hueGlyph` forwards to it bit for bit (5 tests in `MeshOutlineGlyphShapeTests`, `host-shared` 10 tests
    in 2 suites, API baseline +1, 6,520 declarations). Both callers of `hueGlyph` were proven inside the lift's own
    install window, before its commit: `cv-unchanged` (61 tests in 6 suites) and `po-unchanged` (31 tests in 3
    suites) with their pin lines compared with the base (`cv-pins`, `po-pins`); `host-visualcore-scenes` ran all 836
    tests in 83 suites.
  - Install windows cover the whole package: an install starts only when `pgrep` prints nothing and `git status` of
    `Packages/VisualCore`, `Packages/VisualCoreRendering` and `Packages/ExperiencesRound03` shows only the gate's own
    files, because `swift test --filter` builds every target of the package and the simulator runs compile the
    rendering package.
  - Pendulum Timeglass's scene: nine part kinds (ground, frame, marks, window, dial, echoes, pendulum, cursor,
    verdict) over 800 focus scenes and every tick of the 200 start and target schedules (1,548 scenes); the RECORD
    path as before (`host-scene`, `host-scene-a2` skipping `PendulumTimeglassPinSetTests`, five agreeing
    `PROBE scene-digest` values, pinned, `host-scene-r2`, `pin-set`).
  - Four shared walks (`sweep`, `tickSweep`, `stepRows` and the witness cache walk inside `promisedProbeLines`) run
    once per process in parallel and are read by the tests and the probe. In a full run they took 3 … 11 times their
    estimates (the tick sweep 68 … 90 s), because they share the machine with every other test; the tests that read
    them report 33 … 99 s of waiting. Recorded in research, never asserted, no test shortened (34 tests in 3 suites,
    `host-scene-r3` 114 s).
  - The probe ran in two phases (phase 1 on inline builders before the compiler existed, 8 lines; phase 2 through the
    compiler's `pieceMeshes(row:)` and `rulesBoundParts(row:)`: the 342 promised lines, checked by
    `probeListsEveryPromisedField`, and `PROBE replay-all-ms 7152.9` for the 466 witness settings compiled once each).
  - `PendulumTimeglassExperience`: `sim-27` (147.8 s) and `sim-26` (134.4 s) in parallel, each "34 tests in 3 suites"
    and "3 tests in 1 suite" with the five host digests; `stills-27` and `stills-26` wrote 10 PNGs under
    `docs/apps/pendulum-timeglass/stills/` (coverage drawn 1.0, stray 0.0), each folder's `SHA256SUMS` written by hand
    and checked by `stills-compare` (worst 0/255 between the runtimes). pt-093 compiles in 8.246 ms in release.
  - CI: `ci-mirror-c` alone on the committed scene tree took 465.4 s, above the 459 s move line, so Pendulum
    Timeglass moved to a new group e in its own commit after the scene commit; `ci-mirror-e` took 143.3 s and
    `ci-mirror-c-r2` (group c without it) 331.6 s, both measured on the committed move before the push.
- **A third scene compiler over a lattice-layout lift; group c holds at 375 s** (R03-G18-04, 2026-12-26).
  - VisualCoreScenes gains `LatticeLayout.bed(size:margin:thickness:)` and `cellCentre(_:size:lift:)` (5 tests in
    `LatticeLayoutTests`, API baseline +3, 6,519 declarations), installed and committed in its own window before any
    scene file; `host-visualcore-scenes` ran all 831 VisualCoreScenes tests.
  - Wavefront Weaver's scene: six part kinds (ground, rocks, marks, source, shells, nodes) over 800 scenes; the RECORD
    path as before (`host-scene`, `host-scene-a2` skipping `WavefrontWeaverPinSetTests`, five agreeing
    `PROBE scene-digest` values, pinned, `host-scene-r2`, `pin-set`).
  - The probe ran in two phases (phase 1 on the committed builders, phase 2 through the compiler: 341 promised lines,
    checked by `probeListsEveryPromisedField`). Compiling every witness state twice took 26.6 s, far above the 4 s
    estimate, so it runs as its own non-failing test `probeReplayAllCost` (32 tests in 3 suites, 52 s).
  - `WavefrontWeaverExperience`: `sim-27` and `sim-26` ran as a parallel pair (125 s / 128 s), each printing the five
    host digests and "3 tests in 1 suite" for the stills; `stills-27` and `stills-26` wrote 10 PNGs byte-equal across
    the runtimes, each listed in its folder's `SHA256SUMS`. ww-084 compiles in 7.2 ms in release.
  - CI: `ci-mirror-c` alone on the committed scene tree took 374.9 s (below the 432 s warning), so Wavefront Weaver
    stays in group c with its scene suites.
- **A second scene compiler, a hue-glyph lift and a CI group move** (R03-G17-04, 2026-12-26).
  - VisualCoreScenes gains `MeshOutline.hueGlyph` (5 tests in `MeshOutlineHueGlyphTests`, API baseline +1, 6,513),
    installed in its own window after R03-G16-04's record; Color Vaults adopts it (`cv-unchanged` 28 tests, `cv-pins`
    its digests, `no-glyph-copy-cv` an absence check with `git grep --no-index -L`).
  - Photon Orchard's scene: the RECORD path as for Color Vaults (`host-scene`, `host-scene-a2` skipping
    `PhotonOrchardPinSetTests`, five agreeing `PROBE scene-digest` values, pinned, `host-scene-r2`, `pin-set`).
  - The probe ran in two phases (phase 1 on inline helpers, phase 2 through the compiler: the 336 promised lines,
    checked by `probeListsEveryPromisedField`). Compiling the 518 witness settings twice took 22 s, 2.7 times the
    estimate, so the measurement moved into its own non-failing test `probeReplayAllCost` (31 tests in 3 suites,
    52 s).
  - `PhotonOrchardExperience`: `sim-27` and `sim-26` print the five host digests; `stills-27` and `stills-26` wrote
    10 PNGs byte-equal across the runtimes. po-092 compiles in 11.5 ms in release.
  - CI: Photon Orchard moved from round-three group c to group a with its scene suites (one `ci.yml` hunk, one
    writer). Lesson: the local `ci-mirror-a` hit its 540 s limit while another project's tests held the machine at a
    load average of 127; a mirror measures CI time only on a quiet machine, so read `uptime` before one and rerun it
    when the load has settled.
- **A scene compiler over 800 scenes and a sector-ring lift** (R03-G16-04, 2026-12-25).
  - VisualCoreScenes gains `Mesh.sectorRing` (6 tests in `MeshSectorRingTests`, API baseline +1), installed in its
    own window; Gradient Locksmith adopts it bit for bit (`gl-unchanged` 208 tests, `gl-pins` its scene digests).
  - Color Vaults' scene: 25 scene tests share one `static let` sweep over all 800 scenes (100 levels × start and
    target × 4 tiers); profiling showed most of the sweep's time in hashing every mesh, so the sweep builds its digest
    at tier 3 only (59 s → 25 s) and no test reads it. `host-scene` and `host-scene-a2` (skipping
    `ColorVaultsPinSetTests`) printed the same five `PROBE scene-digest` values; pinned; then `host-scene-r2` and
    `pin-set` (`swift test --filter ColorVaultsPinSetTests`, which fails while any pin reads "RECORD").
  - The probe ran in two phases: phase 1 with inline helpers before the compiler existed (piece and rules-maximum
    vertex counts against the model), phase 2 through the compiler (334 lines: 203 scene lines, rows-sum, largest,
    least, the five stills' parts, three counterexamples, 100 gate-build lines and their total 1,732, the records and
    counts digests), with two small literal levels for pieces no curriculum part isolates.
  - `ColorVaultsExperience` draws through the shared part drawing: `sim-27` and `sim-26` print the five host digests;
    `stills-27` and `stills-26` (with `TEST_RUNNER_VC_WRITE_STILLS` exported in the shell, never in an argv) write
    10 PNGs whose SHA-256 equal the `PROBE still` lines on both runtimes. cv-096 compiles in 18.9 ms in release.
  - CI: Color Vaults moved from round-three group c to group d with its scene suites (`ci-mirror-c` 415 s,
    `ci-mirror-d` 396 s locally).
  - Lesson: a model's closed-form vertex count can be off by the welded corners; `Mesh.bevelledBox` has
    6(2b+2)² − 4 vertices, which agent and earlier gates measured; fix the model, not the test.
- **A geode solver on the rings-and-lines dial search, its budget above the node bound** (R03-G25-02, 2026-12-26).
  - Geode Locksmith's solver, certificate, contrast and replay: the shared rings-and-lines `CheapestDialSearch.run`
    (with `wraps`: rings turn both ways round, lines stop at their ends) with the geode's `firstViolation` as the
    judgement (no private search: `no-private-search` lists both Core files with `head += 1`, `prefix.append(0)`,
    `ProductSearch.run` and `CheapestSolution(` absent; no judgement memo); the shared `PuzzleShortestPath` only as
    the tests' oracle; no VisualCore change (`vc-unchanged` scoped; `api` reads 6516, no line from this gate). 50 new
    tests (30 solver, 16 replay, 4 probe), 120 in 8 suites, 7.5–19.9 s on the host (`host-core`, `-r2`, `-r3`) and
    about 7 s on the iOS 27.2 and 26.5 simulators (`core-27`, `core-26`); every model value of the 26-level table held
    on the first run.
  - Why not the unit-cost overload: it counts changed dials, not ring turns, and on the model's sd-02, sd-04 and sd-08
    keeps `04/3/0`, `350/0/0` and `01/1/-1` (3 changed entries each, edit distances 6, 7 and 5), not the cheapest in
    turns. The witness checker's `GeodeLocksmithSolver.editDistance` sums the shared `RingTurns.costRows` at the target.
  - Commands: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter GeodeLocksmithCoreTests`
    (the 120 tests) and `--filter GeodeLocksmithSolverProbeTests` (`probe`, 4 tests, 0.18 s alone).
  - The default budget 20,000 decides every level: the node bound 10,885 is below it, so there is no worst-level
    suite; the worst level takes 3,145 nodes (`PROBE worst-work 3145`), the deep level 211.
  - RECORD path as in R03-G24-02: the replay suite's helper prints `RECORD replay-digest <hex>` on every run and
    passes while the pin reads the placeholder word; the probe alone prints `PROBE` lines. `host-core` and
    `host-core-r2` printed `ac62c557…` (the model's) on both labels; the pin was written and `host-core-r3` compared it.
  - The contract was compiled at plan and again at T-002 with the test-side API (131 declarations, no correction);
    `documented-decls` 131, undocumented 0; `type-check-scan` printed no warning. Absence checks use `git grep
    --no-index -L`, never BSD `grep -L` (exit 1 when it lists nothing).
  - Slip noted: the baseline task (T-001) ran after the install; it was reproduced against the committed tree
    (`baseline-committed`, a `git archive` export for `documented-decls-before` 102/0) and the tick says so.
  - CI: Geode Locksmith stays in round-three group a; the reference regression did not run (no VisualCore file
    changed); `ci-mirror-a` after converge.
- **A snowflake solver on the unit-cost dial search, its RECORD line apart from the probe** (R03-G24-02,
  2026-12-26).
  - Snowflake Foundry's solver, certificate, contrast and replay: the shared unit-cost `CheapestDialSearch.run` with
    the mould's `firstViolation` as the judgement (no private search: `no-private-search` lists both Core files with
    `head += 1`, `prefix.append(0)`, `ProductSearch.run` and `CheapestSolution(` absent; no judgement memo), the
    shared `PuzzleShortestPath` only as the tests' oracle; no VisualCore change (`vc-unchanged` scoped; `api` reads
    6516, no line from this gate). 48 new tests (28 solver, 16 replay, 4 probe), 119 in 8 suites, about 11.5–11.9 s on
    the host (`host-core`, `-r2`, `-r3`) and 14 s on the iOS 27.2 and 26.5 simulators (`core-27`, `core-26`); every
    model value of the 26-level table held on the first run.
  - Commands: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests`
    (the 119 tests) and `--filter SnowflakeFoundrySolverProbeTests` (`probe`, 4 tests, 0.15 s alone).
  - The default budget 2,000 decides every level: the node bound 1,093 (1 + 3 + 9 + … + 729 for six free dials) is
    below it, so there is no worst-level suite; the worst level takes 898 nodes (`PROBE worst-work 898`).
  - RECORD path with its own label (amendment A2): the replay suite's helper prints `RECORD replay-digest <hex>` on
    every run and passes while the pin reads the placeholder word; the probe alone prints `PROBE` lines. `host-core`
    and `host-core-r2` printed `b014f566…` (the model's) on both labels, then the pin was written and `host-core-r3`
    compared it. Reading the pair takes `^RECORD replay-digest [0-9a-f]{64}$` and `^PROBE replay-digest
    [0-9a-f]{64}$`, one of each per log.
  - The contract was compiled at plan and again at T-002 with the test-side API (the frozen model-row line format,
    the replay script, the probe's helpers, the 48 test names as empty functions and a compile-only file calling
    every committed fixture form once) before three agents drafted; no correction, and the install built with no fix
    (`documented-decls` 136, undocumented 0; `type-check-scan` printed no warning).
  - Absence checks use `git grep --no-index -L` (exit 0 when every listed file lacks every pattern); BSD `grep -L`
    exits 1 when it lists nothing, which a run-check would read as a failure.
  - The simulator log's XCTest line reads "Executed 0 tests": Swift Testing reports its own "Test run with 119 tests
    in 8 suites"; the suites are confirmed by name in each log before the tick.
  - CI: Snowflake Foundry stays in round-three group a (`ci-mirror-a` 344.1 s with Geode Locksmith's solver suites
    in the tree); the reference regression did not run (no VisualCore file changed).
- **A crystal solver on the shared enumeration and breadth-first step, its worst level bounded by arithmetic**
  (R03-G23-02, 2026-12-26).
  - Aurora Geode's solver, certificate, contrast and replay: the shared `ProductSearch.run` counts every solving
    setting and keeps a refutation certificate (at most 65,536 entries), then the shared `PuzzleShortestPath.search`
    finds the fewest edits over the public `AuroraGeodePuzzle`, with `PuzzleContrast`, `RefutationChecker`,
    `PuzzleReplay` and `FingerprintChain`; no VisualCore change (`vc-unchanged` scoped as at R03-G22-02; `api` reads
    6513, no line from this gate). 40 new tests in 4 suites (23 solver, 2 worst level, 12 replay, 3 probe), 110 in 9
    suites, 18.4–18.8 s on the host (`host-core`, `-r2`, `-r3`) and about 20 s on the iOS 27.2 and 26.5 simulators
    (`core-27`, `core-26`); every model value held on the first run.
  - Commands: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` (the
    110 tests) and `--filter 'AuroraGeodeSolverProbeTests|AuroraGeodeSolverWorstTests'` (`probe`, 5 tests in 2
    suites, 2.8 s).
  - The contract was compiled twice in scratch copies: the two Core files at plan, and at T-002 with the test-side API
    (the fixture API, the suite and test names, the clock helper and a compile-only file calling every committed
    fixture form once) before three agents drafted; one stub error in the scratch test code, no contract change. The
    install then built with no fix (`documented-decls` 140, undocumented 0).
  - RECORD path as at R03-G22-02: `replayDigestIsPinned` prints `PROBE replay-digest` while the pin is the placeholder
    word; `host-core` and `host-core-r2` printed `daf06bf5…` (the model's), then the pin was written and
    `host-core-r3` compared it. A host-core log holds two such lines (the replay suite and the probe) and three that
    share the prefix (`-action7-a3`, `-empty`, `-model`), so the pair is read with `^PROBE replay-digest [0-9a-f]{64}$`.
  - The eight probe lines are split over two suites: the probe prints six (three digests, `fx-small-ms` 159, `wide-ms`
    2,771, `wide-work` 10000), the worst suite two (`worst-ms` 1,516, `worst-work` 10000), both through
    `AuroraGeodeSolverProbeTests.milliseconds(_:)`; the `probe` row filters both suites.
  - The worst level: its default-budget search took 114.8 s alone in a loaded debug build at plan, so the clarify
    fallback was settled at plan: one search at 10,000 (`undecided(work: 10000)`, 1.5–4.9 s printed) and the 425,745
    row by arithmetic in `worstLevelBoundsFollowByArithmetic` (1 + 8 + 648 + 5,184 + 419,904 nodes; 419,904 entries
    above 65,536, so no certificate; 414,720 boards; bound 840,465 below the default budget 1,000,000). Budget 100,000
    (29.6 s) was rejected at the 30 s line.
  - `no-private-search` (`git grep --no-index -L -e 'head += 1' -e 'prefix.append(0)' -- <the two Core files>`) and
    `no-judgement-memo` are absence checks: exit 0 and the file listed when the text is absent. Not `grep -L`:
    run-check resolves BSD `/usr/bin/grep`, which exits 1 when it lists the file (the R03-G21-02 lesson).
  - CI: Aurora Geode, Snowflake Foundry and Geode Locksmith moved from round-three group c to group a in one `ci.yml`
    commit (under `-U0` three hunks: the unchanged `- group: a` line splits the dated comment from group a's filter).
    Local mirrors: group a 276.3 s before (5 names); after, group c 350.2 s (9 names) and group a 379.7 s (8 names),
    both under 432 s.
  - Lesson: the shared walk returns `exhausted` when exactly its budget's settings fill the queue, so a `stranded`
    result's reachable count can equal the walk's budget (cx-boxed at 89: 8 of 8); the invariant is reachable ≤ rest.
  - Lesson: group a's mirror came out 30 s above its estimate while the three moved bundles took 31.7 s; the bundles
    in both group-a runs took 68 s longer than before the move, so read the per-bundle "Test run" lines before
    blaming the moved games.
- **A second user of the unit-cost dial search, its contract compiled before drafting** (R03-G22-02, 2026-12-26).
  - Moire Observatory's solver, certificate, contrast and replay on the shared `ProductSearch`, the unit-cost
    `CheapestDialSearch.run`, `PuzzleContrast`, `PuzzleReplay` and `FingerprintChain`, with no VisualCore change
    (`vc-unchanged` scoped to VisualCoreMath, Parameters and Simulation and their tests, so another gate's
    VisualCoreScenes lift cannot fail it; `api` adds no line). 48 new tests, 117 in 8 suites (`host-core`, `-r2`,
    `-r3`; `core-27`, `core-26`); every model value held on the first run.
  - The contract was compiled at the tasks step in a scratch copy (declarations with near-real bodies, the model rows
    reproduced) before three agents drafted against it; the install then built with no fix.
  - RECORD path: the replay test's non-failing helper prints `PROBE replay-digest` while the pin is the placeholder
    word; two agreeing exit-0 runs gave `12dd59bc…` (the model's), then the pin was written and `host-core-r3` passed.
    The probe prints eight lines once each (three digests, fx-small, wide and worst milliseconds, wide and worst work).
  - The hardest level runs in the suite: `worstLevelAttainsTheNodeBound` takes the whole 32,761-node search at the
    default budget and is undecided at 32,760, 4.0–7.1 s per run; the fallback (bound by arithmetic past 25 s, or a
    probe past 12,500 ms) was not needed. `no-hand-composition` and `no-judgement-memo` are absence checks with
    `git grep --no-index -L` (see the R03-G21-02 lesson on BSD `grep -L`).
  - Lesson: group c's CI mirror took 455.12 s (382.19 s at R03-G21-02), above the 432 s warning and 4 s under the
    459 s move line; R03-G17-04 moves Photon Orchard to group a, and the next gate adding to group c reads the figure
    first.
- **A unit-cost dial search lift and a once-per-loop-slot solver** (R03-G21-02, 2026-12-25).
  - VisualCoreSimulation gains the unit-cost overload `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)`
    (any change costs 1; one step per changed entry), written test-first by an agent against a synthetic table from
    the model's `lift.py`: 11 tests (`host-vc`, 24 tests in 3 suites with the old dial and block suites), API baseline
    +1 line (6,512). `dial-lines` (`scripts/compare_line_range.py f47afd6f0 … 45 82`) proves the existing overload's
    lines unchanged; `dial-tests-unchanged` (`git diff --exit-code --stat f47afd6f0 -- …`) its tests.
  - Phase Garden's solver, certificate, contrast and replay: 114 tests in 8 suites, 8–16 s on the host (`host-core`,
    `host-core-r2`, `host-core-r3`). Every model value held on the first run (fx-small 3 edits, work 5,033, 3,775
    certificate entries, 68 solutions; the 24-level table; wide at 20,000 nodes undecided). The replay digest
    `b552787b…` equals the model's; RECORD runs `host-core` and `host-core-r2`, then pinned.
  - `searchBranchesOncePerLoopSlot` proves one decision per loop slot: on the 14 levels whose search walks the whole
    tree the work equals the tree size, so nothing is memoised; `no-judgement-memo` proves the solver names no memo.
  - The probe prints six lines once each (three replay digests, fx-small and wide-20k milliseconds, wide-20k work);
    a default-budget wide search is bounded by arithmetic (488,281 / 20,000 ≈ 24.4 × the 20k time), never run.
  - Lesson: an absence check uses `git grep --no-index -L '<pattern>' -- <file>`, which exits 0 and lists the file
    when the text is absent; BSD `/usr/bin/grep -L` exits 1 when it lists the file, so it fails a passing check.
- **Two block-search lifts and a solver on them; a game migrated with its tests byte-identical** (R03-G20-02,
  2026-12-25).
  - VisualCoreSimulation gains `BlockJudgementMemo` (one judgement kept per block depth, the judge passed on every
    call, degrading to a fresh judgement rather than trapping) and `BinaryBlockSearch.run` with `BinaryBlockOutcome`
    and `BlockToggle` (the cheapest dial search over on/off blocks and the toggle list of the best vector), written
    test-first by two agents against a synthetic table of 3 blocks of 3 from the model's `lift.py` (work 701, 401 judge
    runs, 252 solutions); 14 tests (`host-vc`), API baseline +17 lines (6,510).
  - Pendulum Timeglass moved onto both lifts with its 170 tests unchanged: `timeglass-diff` (tests byte-identical to
    the base commit), `timeglass-lines` (lines 174 … 178 kept, through the new `scripts/compare_line_range.py`) and
    `timeglass-unchanged` (the memo runs 721 / 41 / 7,841 and the curriculum digest still pinned).
  - Time-Lock Labyrinth's solver, certificate checker, contrast and replay digest on the lifts: 113 tests in 8 suites,
    about 22 s on the host (`host-core-r3`), 23–24 s on the iOS 27.2 and 26.5 simulators; the memo runs 3,281 / 25 /
    49 and 50,183 on wide at 100,000 nodes held on the first run, and the replay digest `892356c3…` equals the model's
    (RECORD runs `host-core`, `host-core-r2`, then pinned). The probe prints the three promised lines; wide at the
    default budget is bounded by arithmetic (40 × 8.8 s), never run.
  - Lesson: an evidence command must be an argument list: `run-check` refuses `bash -c` and inline `python3 -c`, and
    BSD `cmp` ignores `-n` with skip offsets, so a line-range check needs a tracked tool
    (`scripts/compare_line_range.py <revision> <path> <first> <last>`).
  - Lesson: install a lift in the install window (no `xcodebuild`, `swift-build`, `swift-test` or `swift-frontend`
    running), since every round-three build compiles VisualCoreSimulation; and re-read the last commit under a
    migrated game's folder before diffing its tests (another gate's converge had moved it twice).
  - Lesson: a model that writes a level's flag from a fixed id set (`id in CERT`) hashes a flagged copy with the flag
    false; the Swift test found it (cx-flag `e39f33b3…`, not the model's `c73ff271…`), traced in the model.
- **A time-expanded search with cycle memo, ported from a Python model** (R03-G19-02, 2026-12-25).
  - `PendulumTimeglassSolver` searches hold schedules loop slot by loop slot with a memo of kept judgements per
    prefix, proves a level impossible with a refutation certificate, and `PendulumTimeglassReplay` pins a replay
    digest; `PendulumTimeglassPuzzle.isBoard` was added so the shared search refuses non-board states. No VisualCore
    line changed. Two agents drafted the solver and the replay with their tests; `PendulumTimeglassCoreTests` is
    108 tests in 7 suites, about 30 s on the host and 22–24 s on the iOS 27.2 and 26.5 simulators (`host-core-r3`,
    `core-27`, `core-26`); the slowest case (budget boundaries of quad, cx-swap and wide) takes 19 s.
  - Every model value held on the first run, including the memo's run counts (721, 41, 7,841); the pinned replay
    digest `325b0a4e…` equals the model's.
  - Lesson: a RECORD helper that never fails makes the two recording runs exit 0, so the task text must not expect
    exit 1 from them; the tick cites the first exit-0 run after the pin.
  - Lesson: `check_documented_api.py` proves that public names appear in a README or contract, not that they carry
    `///` docs. The `///` proof is `check_public_api.py --packages <game> --baseline .build/<file> --update`, which
    exits 1 on an `UNDOCUMENTED` declaration and writes only to the ignored `.build/` (`documented-decls`).
- **A fifteenth stored curriculum, drafted in one pass** (R03-G15-03, 2026-12-25).
  - Interference Orchard's compiler, curriculum, 10 authored recipes and probe, drafted by three agents from Surface
    Sonata's files with no VisualCore change; installed unchanged, they built and passed on the first run.
    `InterferenceOrchardCoreTests` grows to 165 tests in 10 suites, 64–70 s on the host (`host-core`, `host-core-r2`).
  - The full catalog compiles in 46 s in the debug build (band 5 about 2.3 s per accepted level, a three-emitter solve
    and certificate of 110,592 entries); the band-5 slot split of R03-G14-03 is kept, so no test case exceeds 30 s.
  - The authored recipes were first stored in draw order, but levels store spots in row order and the judgement
    indices refer to that order: the lead re-sorted them on the Python model and recomputed the contrasts before the
    agents started (amendment R1). Lesson: write a recipe table in the order the level stores it.
  - The resource (73,705 bytes, digest `37459da0…`) was written by `InterferenceOrchardProbeTests/writeCurriculum`
    with `VC_WRITE_CURRICULUM=1` and pinned after two agreeing host runs.
  - CI: the local group c mirror rose from 391 s to 458 s with this curriculum (`ci-mirror-c`), too close to its
    540 s limit, so Interference Orchard joins Spectrum Garden and Surface Sonata in group d (`ci-mirror-d` 213 s,
    `ci-mirror-c-r2` 382 s locally).
- **A rest map and a single-slot fill lifted; a fourteenth stored curriculum** (R03-G14-03, 2026-12-25).
  - `CyclicProfile.rests(_:)` (VisualCoreMath; `CyclicProfileRestsTests`, 6 tests) and
    `CurriculumBandFiller.fillOne` with `CurriculumSlotFill` (VisualCoreSimulation; `CurriculumBandFillerOneTests`,
    19 tests in 4 suites with the existing filler tests) were written test-first by two agents (`host-math`); `fill`
    now calls `fillOne` per position with unchanged results; baseline +6 lines.
  - Surface Sonata's compiler, curriculum, 10 authored recipes and probe: `SurfaceSonataCoreTests` grows to 152
    tests in 9 suites, 37–63 s on the host (`host-core` … `host-core-r3`). The full catalog compiles in 197 s in the
    debug build, so the recompilation test is split: bands 1–4 compile once each, band 5 runs one parameterized case
    per generated slot (`compileSlot` with the seen set the filler held), 18 cases in parallel.
  - Uniqueness is screened by exact enumeration with per-patch height tables before the solver accepts; the solver
    alone would have cost about 40 minutes for band 5. A case over 30 s (slot 12, 36 s) was fixed by making the
    screen cheaper (prefix sums of the outer patches, 2.2× faster, same results), not by narrowing a band.
  - CI: round-three group c had taken 33 of its 45 minutes before this curriculum and its local mirror passed the
    540 s limit (`ci-mirror-c`, exit 124), so Spectrum Garden and Surface Sonata moved to a new group d
    (`ci-mirror-c-r2` 391 s, `ci-mirror-d` 148 s locally).
  - The resource (66,384 bytes, digest `d05ff991…`) was written by a `VC_WRITE_CURRICULUM=1` run of the probe test
    (`SurfaceSonataProbeTests/writeCurriculum`) and pinned after agreeing host runs. The authored recipes and the three
    counterexamples were checked first on the lead's Python model.
- **Enumeration then a breadth-first walk, over a packed state** (R03-G18-02, 2026-12-25).
  - `WavefrontWeaverSolver` counts weaving placements with `ProductSearch.run` (refutation certificate) and walks the
    play's own moves with `PuzzleShortestPath.search` over an internal packed puzzle (10 bits per source in a
    `UInt64`), so `stranded` (placements exist, none reachable) stays apart from `unsolvable`; no VisualCore line
    changed. `WavefrontWeaverCoreTests` is 109 tests in 7 suites, under 3 s, on the host and on the iOS 27.2 and 26.5
    simulators (`host-core-r3`, `core-27`, `core-26`).
  - An independent Python model predicted every value of 33 levels (10 fixtures, 3 counterexamples, 20 seeded with
    seed 1802); all matched on the first run except the RECORD pin of the replay digest.
  - Lesson: a plain oracle must judge what the field judges; the analyze step found that the kernel fixtures'
    `plainJudge` ignores sources on rocks and shared cells, so the plain placement count checks legality first.
- **A fourth ring solver, on a ring of six, ported in one pass** (R03-G17-02, 2026-12-25).
  - `PhotonOrchardSolver` runs `CheapestDialSearch.run` over one ring of 6 directions per turnable prism (`wraps`
    true; the tie at distance 3 goes +1) and prunes with the field's decided-beam `firstViolation`; no VisualCore line
    changed. Two agents ported the Color Vaults files the same day; `PhotonOrchardCoreTests` is 110 tests in 7
    suites, under 0.4 s, on the host and on the iOS 27.2 and 26.5 simulators (`host-core-r3`, `core-27`, `core-26`).
  - An independent Python model predicted every value of 34 small levels (10 fixtures, 4 counterexamples, 20 seeded
    with seed 1702); all matched on the first run except the RECORD pin of the replay digest.
  - Lesson: the analyze step caught a public-name collision (`OrchardWitness` and three more were already public in
    Interference Orchard's module, which the app imports alongside); grep every proposed public type name across
    `Packages/` before the agents start.
- **A third ring solver, with prefix pruning, ported in one pass** (R03-G16-02, 2026-12-25).
  - `ColorVaultsSolver` runs `CheapestDialSearch.run` over one ring of 12 shifts per turnable gate (`wraps` true) and
    prunes with the field's decided-chamber `firstViolation`; no VisualCore line changed. Two agents ported the
    Interference Orchard and Spectrum Garden files; `ColorVaultsCoreTests` is 110 tests in 7 suites, under 2 s, on the
    host and on the iOS 27.2 and 26.5 simulators (`host-core-r3`, `core-27`, `core-26`).
  - An independent Python model predicted every value of 32 small levels (10 fixtures, 2 counterexamples, 20 seeded
    with seed 1602), including work and certificate sizes; all 109 value tests matched on the first run, and the only
    failure was the RECORD pin of the replay digest, pinned after two agreeing host runs.
  - Lesson: a seeded generator that draws targets at random gives mostly unsolvable levels (17 of 20); draw three of
    every four from a hidden setting so the table exercises witnesses, ties and several solutions.
- **A second line-and-ring solver, ported in one pass** (R03-G15-02, 2026-12-25).
  - `InterferenceOrchardSolver` runs `CheapestDialSearch.run` over a power line of 4 (`wraps` false, power 0 an off
    emitter) and a phase ring of 12 per turnable emitter; no VisualCore line changed. Two agents ported Surface
    Sonata's solver and replay with their tests; `InterferenceOrchardCoreTests` is 115 tests in 7 suites, about 3 s.
  - An independent Python model predicted every value of 36 levels; all matched on the first run, so the only open
    issue was the RECORD pin, pinned after two agreeing host runs.
  - Lesson: when a game's search space has the same shape as an earlier game's, port its solver, replay and tests
    file by file and keep the fixture helper names; the replay agent then needed no reconciliation.
- **Modular rank and transposing grid maps lifted; a thirteenth stored curriculum** (R03-G13-03, 2026-12-25).
  - `ModularRank` (`rank(_:modulo:)`, `columnsIndependent(_:modulo:)`; `ModularRankTests`, 9 tests) and
    `CellGrid.transposed` with `transposedImage(of:under:)` (`CellGridTransposeTests`, 5 tests) in VisualCoreMath were
    written test-first by two agents (`host-math`); baseline +5 lines. The rank is checked against brute-force span
    counting, the independence test against a walk of every vector of Z₁₂ⁿ.
  - Spectrum Garden's compiler, curriculum, 10 authored recipes and probe: `SpectrumGardenCoreTests` grows to 145
    tests in 10 suites, about 35 s on the host (`host-core`, `host-core-r2`); the whole catalog compiles in 0.58 s
    because spine patterns make every generated draft unique by construction. The probe fills all 5 bands in 35 … 68
    attempts (research §Tuning).
  - Lesson: `PuzzleValidator.certify` never expands a solving state, so a brute-force depth equal to the space's
    diameter (6 turns per dial) misses states behind the target; the depth is 6 per dial plus 6. The first run found
    5 levels with `explored` below the setting count.
  - The resource (67,083 bytes, digest `5c39fd43…`) was written by a `VC_WRITE_CURRICULUM=1` run and pinned after two
    agreeing host runs. The authored recipes and the three counterexamples were checked first on the lead's Python
    model.
- **Board symmetries and a puzzle walk lifted; a twelfth stored curriculum** (R03-G12-03, 2026-12-25).
  - `GridSymmetry` with `CellGrid.symmetries` and `CellGrid.image(of:under:)` (VisualCoreMath; `GridSymmetryTests`, 7
    tests, `host-math`) and `PuzzleWalk.walk` (VisualCoreSimulation; `PuzzleWalkTests`, 8 tests, `host-walk`) were
    written test-first by two agents; baseline +5 lines. A forced line (moves ±1) cannot test "never steps back":
    once the step back is dropped each state has one move left, so the walk test runs on a ring of 5 instead.
  - Neon Mosaic Route's compiler, curriculum, 10 authored recipes and probe: `NeonMosaicRouteCoreTests` grows to 151
    tests in 10 suites, 38–63 s on the host (`host-core`, `host-core-r2`). The authored recipes were checked first on
    the lead's Python model (one solving arrangement, the breadth-first distance, the certificate size).
  - Sample before guessing: the first probe was stopped by its 540 s limit with no line printed (`print` is buffered
    when the output is a pipe, so finished bands show nothing until the end). `sample` on the test helper showed every
    search node recomputing the level's open squares, variables, domain and movable hues; an internal context built
    once per solve (`MosaicSearchContext`) brought the probe to 29 s with every R03-G12-01/02 pin unchanged.
  - `timeout` around `swift test` kills `swift-test` but not its `swiftpm-testing-helper`, which keeps a core busy as
    an orphan: check `pgrep -fl swiftpm-testing-helper` after a stopped run and stop the helpers you started.
  - The whole catalog compiles in about 38 s on the host, 32 s of them band 5 (mazes on 5 × 5 and 5 × 6 boards with up
    to 73,102 search nodes), compiled once per suite; the resource (63,779 bytes, digest `18296361…`) was written by a
    `VC_WRITE_CURRICULUM=<absolute path>` run and pinned after two agreeing host runs.
- **The idea gate and twin search lifted; an eleventh stored curriculum** (R03-G11-03, 2026-12-25).
  - `CurriculumIdeas.isTaught` (the gate six compilers copied) and `CurriculumIdeas.firstTwin` (the first other
    setting with the target's observable key) moved into VisualCoreSimulation, test-first (`CurriculumIdeasTests`,
    13 tests, `host-ideas`; baseline +3 lines), with a counting key closure proving the target's key is read once and
    a copy of the target never.
  - Standing Wave Garden adopts both (its private `HeightRow` became `Equatable`); proof is `garden-unchanged`: 163
    tests, the stored curriculum byte for byte per band, the digest pin and the probe lines.
  - Sinewave Sculptor's compiler, curriculum, 10 authored recipes and probe: `SinewaveSculptorCoreTests` grows to 163
    tests in 10 suites, 19–23 s on the host (`host-core`, `host-core-r2`); the catalog compiles in about 6 s. The
    authored recipes were checked first on the lead's Python model and every compiler fixture (the three spec
    counterexamples, the repair rounds, the uncertifiable level) was predicted by it before the first build.
  - The probe (`probe`) filled every band in at most 83 attempts; the medians of the generated levels rise 1, 3, 3.5,
    6, 7.5 at the archive's seed, so no seed or limit was tuned.
  - The resource was written by a `VC_WRITE_CURRICULUM=<absolute path>` run (a relative path resolves against the
    package directory, not the repository), then pinned after two agreeing host runs (`2a4f0f8a…`, 106,919 bytes).
  - One test was corrected after the first run: its hand-made image copies re-sorted the voids, while
    `SinewaveSculptorCompiler.images` maps voids in order; the geometry key agreed, only the fingerprint check failed.
- **A fewest-swaps solver on a lifted breadth-first step** (R03-G12-02, 2026-12-25).
  - Fewest swaps do not split by variable, so Neon Mosaic Route's solver runs `ProductSearch` over the movable tiles
    (count and certificate) and then `PuzzleShortestPath.search`, a breadth-first step lifted into VisualCoreSimulation
    (baseline +4 lines): the start tested first, the goal tested on discovery, the first shortest list in move order.
    `PuzzleShortestPathTests` (8 tests, 0.02 s, `host-shortest`) compares it with a layer-by-layer reference on 200
    graphs from a fixed generator at budget 1,000 and every budget 1 … 8, and enumerates every move list on small
    graphs for the move order.
  - Measure memory, do not assume it: the first draft kept a `[State: Int]` dictionary and an optional move per state,
    and the opt-in run (`VC_MEASURE_MEMORY=1`, 50 s) over nm-tall's 900,900 arrangements raised the peak resident size
    by 233 MB, over the 128 MB bound. An open-addressing table of `Int32` indexes into the state list, `Int32` parents
    and move indexes, and moves re-listed from `moves(in:)` for the found path only brought it to +87.5 MB (about
    97 bytes per state) with every outcome unchanged.
  - The goal is the physical judgement, not `isSolved`: a level flagged impossible is never solved in play, so a
    solver using the play judgement would hide a wrong flag. A solution that exists but cannot be reached by swaps is
    its own verdict (`stranded`).
  - `NeonMosaicRouteSolverTests` and `NeonMosaicRouteReplayTests` add 47 tests (`NeonMosaicRouteCoreTests`: 106 tests
    in 7 suites, about 13 s). The 24 small `sx-*` levels, four counterexamples and every node count, certificate size,
    state count and contrast came from a Python model before the first build, and all matched. The first run failed
    only the RECORD pin and one test branch that assumed an unsolved play whenever the witness and the contrast exceed
    the budget (a witness spending exactly the budget leaves the contrast refused and the commit solves).
- **A loop solver on a lifted search-and-keep step** (R03-G11-02, 2026-12-25).
  - Seven round-three solvers composed the same body by hand: cost rows, `CheapestSolution`, `ProductSearch.run`
    recording each solution, then the steps of the best vector. It moved into VisualCoreSimulation as
    `CheapestDialSearch.run` (baseline +8 lines). `CheapestDialSearchTests` (8 tests, under two seconds, `host-search`)
    compares it with the hand composition over every 1–3-entry shape of sizes 1 … 5 (27,930 cases), 6,784 four-entry
    cases, 200 shapes from a fixed generator and budgets 1 … 8; the full four-entry sweep (about 810,000 cases) was
    narrowed under the short-test rule.
  - Standing Wave Garden adopts it; proof is `garden-unchanged`: 162 tests, the curriculum digest and every non-timing
    `PROBE` line equal to R03-G10-03's run (only the compile-seconds lines differ). The other six adopt it at X-R03-G11.
  - `SinewaveSculptorSolver` and `SinewaveSculptorReplay` add 51 tests (`SinewaveSculptorCoreTests`: 116 tests in 7
    suites, under two seconds). The 19 small levels, the three counterexamples and every node count, certificate size
    and contrast were predicted by a Python model of the loop and the shared search before the first build, and all
    matched; the only failure of the first run was the RECORD pin of the replay digest, pinned after two agreeing runs.
  - The counterexamples are tests: windows listed against the loop's turning (a one-node certificate), amplitudes that
    do not wrap (2 steps, not 1) and an edge that cuts a void between two clear samples.
- **Six lifted curriculum steps and a tenth stored curriculum** (R03-G10-03, 2026-12-25).
  - The repair loop, the domain-index vector, the acceptance from a witness, the least fingerprint, the band join and
    the stored-catalog decode moved from Polar Waveglass's compiler into VisualCoreSimulation (`CurriculumRepair`,
    `CurriculumDraw.indices`, `CurriculumAcceptance.accept`, `CanonicalJSON.leastFingerprint`,
    `CurriculumBandAssembly.joinBands`, `CurriculumDocument.decodeCatalog`; baseline +9 lines). `CurriculumLiftTests`
    (17 tests, `host-lifts`) covers every exit, with a counting replay closure called once and only last.
  - Polar Waveglass adopts all six; proof is `polar-unchanged` (218 tests): the stored curriculum byte for byte per
    band, the digest pin and the five `PROBE` lines equal to X-R03-G09's, the package manifest moving only two source
    hashes.
  - Standing Wave Garden's compiler, curriculum, 10 authored levels and probe: `StandingWaveGardenCoreTests` grows to
    162 tests in 10 suites, about two seconds on the host (`host-core`, `host-core-r2`); the whole catalog compiles in
    0.28 s. The authored levels were checked first on the lead's Python model (one solution, a contrast, moves,
    ideas, at most 3,072 settings) and the compiled catalog accepted all ten.
  - The probe (`probe`) prints one line per band through the compiler's own candidate step, with the most thorns and
    the most effective thorns (a thorn whose removal leaves more than one solution). Every band filled in 30 attempts.
  - The resource was written by a `VC_WRITE_CURRICULUM=<path>` run (its two load tests fail by design in that run,
    since the bundle still holds `{}`), then pinned after two agreeing host runs (`1f954616…`).
  - One test was corrected after the first run: a mirror twin with even modes negates the sockets and can show a
    later idea (a trough), so it is checked against the last band, where every idea is taught, and only the key decides.
- **A tenth lit look on two lifted helpers** (R03-G10-05, 2026-12-25).
  - `GlowSetting.scaled(by:softStartAbove:)` (VisualCoreEffectsGraph) and `UniformArrayPadding.padded(_:count:)`
    (VisualCoreShaderSource, pure so the host can test it; VisualCoreRendering does not build for macOS) were lifted
    first, test-first (`GlowSettingScaledTests`, `UniformArrayPaddingTests`, 5 tests each; baseline +3 lines), with the
    seven-step reference regression in two chunks.
  - The probe (`StandingWaveGardenLookProbeTests`, 2 tests) passed at the proposed constants on run 1. The GL stills
    then failed the class order: a membrane's area mean includes its dim reaches near the nodes, so the solved
    membranes fell below the lit sockets (0.606 < 0.632 on swg-081). crestBase 0.20 with crestSpan 0.19 (the open
    peak unchanged below the glow threshold) and seedCore 1.20 fixed swg-081, swg-001 and swg-061; swg-021 and swg-041
    still put the few-pixel sockets, whose peak FR-005 holds above the threshold, 0.01 … 0.05 above the membranes, and
    the success criterion was amended to rank the two as one tier. The probe is rerun after every tuning.
  - `StandingWaveGardenLookTests` (24 tests, about 15 s on the host) check the CPU twin, η, the crest gain and the
    film at every cell of the 200 curriculum scenes, the part codes, the state uniforms, the glow graphs, the pulse
    step bound and the refusals; the look digest is pinned after two agreeing runs. `StandingWaveGardenLookParityTests`
    and `StandingWaveGardenLitStillTests` (17 tests per runtime, about 30 s) check GPU parity (50 grids within 1/255,
    the GLSL `swg_eta` among them) and the five stills in `docs/apps/standing-wave-garden/stills-lit/ios27` and
    `ios26`, identical on both runtimes (`compare_stills.py`).
  - Lessons from the first runs:
    - A test drafted against a contract that names no refusal field picks its own; the look and its tests disagreed
      on "pulseAmplitude" against "pulseRipple". Name every refusal field in the data model.
    - A class order measured on whole-part areas differs from one measured on face-on normals at a few heights:
      decide which one the success criterion means before the probe, and probe the area mean when a part's emission
      varies along it.
  - Convergence round 1 lifted three more pieces (`LitProgramSource.table`/`lookup`, `RadialBackdropFrame
    .fragmentSource`, `vc/glassfilm.glsl`; `LitProgramTableTests`, 6 tests, two of them GPU parity at 0/255). A
    lift that must not change a game is proved by a digest of its expanded program sources taken before the adoption
    (`StandingWaveGardenProgramSourceTests`): equal after the table and backdrop lifts; the film include changed the
    text on purpose, so it was re-pinned only after parity (1/255) and `compare_stills.py --limit 0` (byte-equal on
    both runtimes) agreed. A new GLSL include, not an edit of `vc/glass.glsl`, keeps the other includers' pins.
  - Lesson: a Swift multi-line literal ends with the last line's newline only; a test that expected a blank line at
    the end of the lifted backdrop `main` failed while the game's digest, which used the real text, matched.
  - `StandingWaveGardenAdjustableParityTests` draw the shipped wall and membrane fragments (varyings turned into
    globals that a parity `main` fills, the program's `main` renamed) so the `u_adjustable` decoding itself is tested.
- **A tenth scene compiler, a lifted span and a lifted dial mark** (R03-G10-04, 2026-12-25).
  - `MinimumSpan.widened` and `Mesh.dialMark` (VisualCoreScenes, baseline +3 lines) came from Polar Waveglass's gate
    posts, shard bands and dial marks. Every value there is an integer over 64, so the sum, the difference and both
    halvings are exact and the adoption is bit for bit: `polar-unchanged` (164 + 218 tests) keeps every pinned scene
    digest, and the package manifest moves one source hash. `MinimumSpanTests` compare 272 pairs by bit pattern.
  - `MeshDialMarkTests` first asserted a sphere's vertex count from a formula and failed (`host-shared`); a test
    compares the mark with `Mesh.sphere`'s digest instead, not a count derived by hand.
  - `StandingWaveGardenField.profile(_:)` gives the exact height at every cell of a bed;
    `profileEqualsTheRule` checks 7,470 positions against the file's independent `Double`-sine evaluation.
  - The probe counted the rules maximum from the shared shapes: 22,459 vertices at row 0 (the hand estimate of
    19,500 was low) and 6,101 at row 3; swg-100 is the largest curriculum scene (14,544 at row 0).
  - `StandingWaveGardenSceneTests` (23 tests, about 40 s on the host) compile the 800 scenes once in parallel into a
    shared sweep. The strip's θ = 0 ring lies at z = +0.20 exactly (side = T × up), so every membrane vertex at
    |z| = 0.20 is checked against an exact cell point within 1e-12.
- **A garden solver with walls that stop and modes that wrap** (R03-G10-02, 2026-12-24).
  - `StandingWaveGardenSolver` and `StandingWaveGardenReplay` reuse the shared search, keeper, contrast, replay and
    checker pieces. The one new shared piece is a `wraps:` overload of `RingTurns.costRows` and `RingTurns.steps`
    (baseline +2 lines): an entry that does not wrap is a line, costing |i − start| and stepping one way only, so a
    witness never steps a wall past its end. `RingTurnsLinesTests` proves the overloads equal the ring forms when every
    entry wraps and a plain line loop otherwise, over every wraps mix of two and three entries (about 216,000 cases,
    one second on the host, `host-ring`).
  - `StandingWaveGardenCoreTests` grows to 117 tests in 7 suites, under a second on the host (`host-core`). One brute
    force (`GardenSolverFixtures`) serves the solver and the replay suites; the 22 small levels and every node count were
    predicted by a Python model of the rules and the shared search before the first build, and all matched.
  - The three counterexamples are tests: the impossibility certificate of the one-mode level, walls that do not wrap
    (a start at both wall ends needs six steps, not five), and a thorn swept on the way up (a final-height check would
    accept the fixture's solution).
  - The replay digest was printed with a RECORD issue on the first host run, pinned, and agreed on the second run; that
    first run's only failure was the empty pin.
- **A rim solver and two lifted ring helpers** (R03-G09-02, 2026-12-11).
  - `PolarWaveglassSolver` and `PolarWaveglassReplay` reuse the shared search, keeper, contrast, replay and checker
    pieces; the list forms `RingTurns.costRows(from:sizes:)` and `steps(from:to:sizes:)` were lifted from the copies in
    three earlier solvers (baseline +2 lines; the earlier solvers stay unchanged). `RingTurnsTests` grows to 12 tests,
    `PolarWaveglassCoreTests` to 106 tests in 7 suites, both under two seconds on the host (`host-ring`, `host-core`).
  - One brute force and one move builder (`PolarSolverFixtures` in the solver tests) serve both the solver and the
    replay suites from the start, the convergence lesson of R03-G08-02 applied up front.
  - An exhaustive check of three-entry lists on a ring of 24 would be about 191 million cases; the helper tests sample
    that ring at fixed positions and stay exhaustive for one entry, and the success criterion says so.
  - The 22 small levels were again picked by a Python model checked first against every R03-G09-01 fact; the replay
    digest was pinned only after two host launches printed the same value.
- **An exact optics solver with no new shared code** (R03-G08-02, 2026-12-10).
  - `PhasePrismSolver` and `PhasePrismReplay` use only shared pieces (`ProductSearch`, `CheapestSolution`,
    `PuzzleContrast`, `PuzzleReplay`, `RefutationChecker`, `RingTurns`); the API baseline stayed unchanged.
    `PhasePrismCoreTests` grows to 100 tests in 7 suites (solver 21, replay 22), under a second on the host.
  - The solver tests' 24 small levels were chosen from a seeded pool by a Python model of the kernel, one or two per
    outcome class (root dead end, unsolvable after pruning, trivial, wrap turns, ties, no contrast); their works and
    counts were predicted before the first build and matched it, and pruning equals plain enumeration on every one.
  - On the fixtures, pruning cuts nothing (a packet is judged only once its whole light cone is set), so small levels
    with shallow beads are what prove the early dead ends.
  - The replay digest of a 20-action script was pinned only after two host launches printed the same value.
  - A scratchpad cleanup removed the lead's tick helper mid-gate; it is kept under `.autonomy/private/lead-scripts`.
- **Exact quarter-turn optics and an eighth core target** (R03-G08-01, 2026-12-06).
  - Phase Prism's rules are the target `PhasePrismCore` (tests `PhasePrismCoreTests`, filter
    `PhasePrismCoreTests`; 56 tests in 5 suites, under a second on the host). It joins half b of the round-three
    host tests in CI.
  - `QuarterTurnOptics` (VisualCoreMath, suite `QuarterTurnOpticsTests`, 15 tests) propagates packets through
    doubled quarter-turn couplers in Gaussian integers, so every intensity is an exact numerator over 4^layer and
    no floating point decides a judgement.
  - The fingerprints, readout hash, judgement digest and replay chain were predicted by Python models before the
    first build and matched the host run; only then were the pins written.
  - A static member used inside `#expect` (`.packet` on an instance) does not compile; bind it to a local first.
- **A pinned drum-mode table and a seventh core target** (R03-G07-01, 2026-12-06).
  - Bessel Fountain's rules are the target `BesselFountainCore` (tests `BesselFountainCoreTests`, filter
    `BesselFountainCoreTests`; 57 tests in 5 suites, under a second on the host).
  - `DrumModes` (VisualCoreMath, suite `DrumModesTests`) holds 195 integer literals; the test recomputes each one
    from a power series of J₀ in `Double` and refuses any value within 10⁻⁶ of a rounding boundary, so the table
    can never drift from the mathematics and no Bessel function runs in the app.
  - Four agents drafted in parallel against one contract; the first compile of all four was the lead's, and the
    only failures were the "RECORD" pins plus one test whose premise was wrong (a pump that was not full). Two
    agents' Python models predicted the level fingerprint, readout hash and digest before the first build.
  - A second copy of the step rule (mode wrap, ±L, pump) written by the basin agent was made to forward to the
    play's one `stepped`, so the puzzle, the digest walk and the play cannot disagree.
  - Convergence found the bounded breadth-first digest walk copied in three kernels and lifted it as `ReachableDigest`
    (VisualCoreMath, suite `ReachableDigestTests`, checked against a literal copy of the old loop); Gradient Locksmith
    and Color Alchemy Spires adopt it, and their unchanged pinned digests on the host and both simulators are the
    proof. Their package manifests were rewritten in the same commit.
- **A shared drive tree, adopted by a round-two game, and a sixth core target** (R03-G06-01, 2026-12-05).
  - Gradient Locksmith's rules are the target `GradientLocksmithCore` (tests `GradientLocksmithCoreTests`, filter
    `GradientLocksmithCoreTests`).
  - `DriveTree` (VisualCoreMath, suite `DriveTreeTests`) is checked against a brute-force chain walk on every forest
    of 1 … 6 nodes and every sign pattern, and against a literal copy of Moonlit Mechanism's direction rule. Moonlit
    Mechanism's train forwards to it; the proof is its unchanged suite (`swift test --package-path
    Packages/ExperiencesRound02 --filter MoonlitMechanism`, and `--only-testing MoonlitMechanismCoreTests` on the
    simulators). A gear game of another round held the same chain walk: grep every round for a new shared piece.
  - A schema limit that the other rules make unreachable (a gear chain of five links) is kept as a validation guard
    and documented, not tested by an impossible fixture; the largest legal case (four links) is loaded instead.
  - An agent's Python model again predicted every pin before the first build, and two agreeing host runs decided.
  - Converge runs a window copy check over every round-three core (six-line windows shared by three or more games).
    It found the id check and the canonical encoder copied; `CanonicalJSON` (suite `CanonicalJSONTests`) was lifted
    and the unchanged pinned fingerprints proved the forwarded bytes identical.
- **A shared cell grid, adopted by a round-two game, and a fifth core target** (R03-G05-01, 2026-12-04).
  - Color Alchemy Spires' rules are the target `ColorAlchemySpiresCore` (tests `ColorAlchemySpiresCoreTests`, filter
    `ColorAlchemySpiresCoreTests`).
  - `CellGrid` (VisualCoreMath, suite `CellGridTests`) is checked against brute force on every size 1 … 6 × 1 … 6 and
    against a literal copy of Colorfall Canyons' neighbour rule. Colorfall Canyons forwards both of its copies to it;
    the proof is its unchanged suite (`swift test --package-path Packages/ExperiencesRound02 --filter
    ColorfallCanyons`, and `--only-testing ColorfallCanyonsCoreTests` on the simulators). A reuse is not limited to
    the same round: grep every experience package for the lines a new shared piece replaces.
  - An agent's independent model of the rules (here a short Python script kept outside the repository) predicted
    every pin before the first build; two agreeing host runs still decide, and the prediction only cross-checks.
  - Static fixture helpers called from an instance test need `Self.`; the first build names each one.
- **Shared ring turns and a solver whose constraints are the judge's own parts** (R03-G04-02, 2026-12-04).
  - `RingTurns` (VisualCoreMath, suite `RingTurnsTests`) is checked against a brute-force walk on every ring of 1 … 16
    steps. Helix, Ripple and Prism forward to it. Their unchanged pins (`--filter
    "HarmonicHelixCoreTests|RippleClockworkCoreTests|PrismSymphonyCoreTests"`) and the three package manifests
    (`check_package_manifest.py --experience <id>`) prove that nothing else changed.
  - The solver's constraints call `HarmonicArchipelagoField.bridgeHolds` and `clearanceHolds`, which share the
    judge's per-tick code. `HarmonicArchipelagoConstraintTests` proves that judge = the conjunction of the
    evaluators on every setting, and the unchanged R03-G04-01 judgement digest proves that the refactor kept the
    judge's bytes.
  - A witness minimises tune distance first, so its target may change more controls than the fewest moves. A play
    check of its sets needs the target's changes within the budget, and a `blocked` commit needs one move left after
    them (implement-log I3).
  - A fixture that only carries `certifiedImpossible` is still judged by its geometry, and the solver exposes a
    solvable one (implement-log I4).
  - zsh does not word-split `set -- $x` either: write repeated run-checks out literally.
- **Shared curriculum text, a solve probe first, and a fourth stored curriculum** (R03-G04-03, 2026-12-04).
  - `VisualCoreSimulation/CurriculumText.swift` (suite `CurriculumTextTests`, with a pinned digest literal) holds the
    slug check, seed hex, joined lines and catalog digest that Helix, Ripple and Prism had each copied. All three
    forward to it, and their pins stay unchanged (`--filter
    "HarmonicHelixCoreTests|RippleClockworkCoreTests|PrismSymphonyCoreTests"`). Each decoder keeps its own
    `seedHex(seed) == document.seed` comparison, which refuses uppercase digits and a leading "+".
  - The band shapes were settled by measuring first. `HarmonicArchipelagoProbeTests` solves one hand-built band-5
    level (20,736 settings) at 16 and 8 segments and prints `PROBE band5-solve-seconds-<n>`. The result (0.57 s and
    0.33 s) put band 5 on 8 segments before the agents drafted the compiler. `settingsCount` returns nil above 4,096,
    so a test of a larger product multiplies the counts itself.
  - `HarmonicArchipelagoCurriculum.json` is written with `VC_WRITE_CURRICULUM=<path>` (two byte-identical runs),
    then its digest is pinned.
  - The curriculum class first took 121 s, and serial timing showed why: the brute force used 315 of 371 CPU
    seconds. A band-4 judgement costs about 1.9 ms, and both the brute force and `PuzzleValidator.certify` judged all
    4,096 settings. The fix was test-side, with the checks unchanged:
    - the brute force tabulates `bridgeHolds` per pair of local settings (a bridge reads only its two islands) and
      judges in full only the settings that pass every bridge;
    - `certify` runs on rules whose goal test is that solved set (`ScreenedArchipelagoRules`).
    The class now takes 25–30 s. The first run's full-space brute force agreed on all 80 levels.
  - Time a slow suite with `--no-parallel` first: in parallel every test seems to end together.
- **A shared membrane strip and a fourth geometry scene** (R03-G04-04, 2026-12-04).
  - `Mesh.strip(path:width:thickness:up:sides:caps:)` in `VisualCoreScenes/MeshShapes+Strip.swift` (suite
    `MeshShapesStripTests`, `--filter MeshShapesStripTests`) is a closed capped tube of elliptical section whose flat
    side faces `up`, with ring i centred exactly on path point i. It uses the shape helpers of `MeshShapes.swift`
    (`checkBudget`, `angleTable`, `distinct`), now internal, instead of a copy. Rings have sides + 1 vertices: the seam
    is duplicated, as in `Mesh.tube`, so a test that finds ring centres must step by sides + 1.
  - `HarmonicArchipelagoSceneTests` (`swift test --package-path Packages/ExperiencesRound03 --filter
    HarmonicArchipelagoSceneTests`) sweeps 800 scenes once with one `ArchipelagoSceneCache` per level, in about
    13 s.
  - A sweep over every stored level is the place where a "the curriculum has none" assumption gets checked. The
    first run refused ha-078 and ha-086, which each list one storm volume twice; the scene now draws an equal repeat
    once instead of refusing a level the judge accepts (implement-log I5).
- **Shared look encoding and travelling wave, interference carried in uv.x** (R03-G04-05, 2026-12-04).
  - `VisualCoreMath/LookEncoding.swift` (`LookEncodingTests`) is the one `%.17g` text and SHA-256 digest a look table
    is pinned by; `VisualCoreParameters/TravellingWave.swift` (`TravellingWaveTests`) and its GLSL twin `vc/wave.glsl`
    (`--only-testing VisualCoreRenderingTests/WaveParityTests`, simulator, worst 0/255) give the membrane's sway and
    its per-frame bound `maxStep` = |core| · 2π (|wave| + |rhythm|) ÷ P (at a fixed position the length drops out).
  - Harmonic Archipelago carries each membrane ring's interference value (its exact lift above the anchors' chord ÷
    the level's scale) in uv.x of a mesh copy and the crown flag in an island copy's uv.x;
    `HarmonicArchipelagoLookTests` (host, 24 tests, 200-scene sweep) proves the lifts, states, twin caps and the look
    digest, and
    `HarmonicArchipelagoLookParityTests` (11 cases) the GLSL twin on both runtimes.
  - Measure a class order on the lit frame before the glow: a glow spills onto small parts next to an emitter (a
    19-px storm read 0.134 beside a membrane). A crest/trough comparison needs a visible lift spread: a membrane whose
    visible pixels span under a tenth of the scale has no crest to find and is skipped and counted (implement-log I7).
- **An aspect-aware first view, one clue-uniform writer and pinned progress digests** (R03-G04-07, 2026-12-04).
  - `SphereFramingAspectTests` (VisualCore host) prove that the aspect functions equal the two-argument ones at an
    aspect of 1 or wider bit for bit and fit the sphere below it. Very large radii are capped at 550,000, or the
    orbit range would leave `OrbitCamera.distanceRange` and trap. `SurfaceClueUniformsTests` (host and both
    simulators) pin the write order; the Helix and Ripple look-parity and still suites prove the delegation.
  - `HarmonicArchipelagoFirstViewTests` print `PROBE first-view 200/200` (every crown at least 22 points inside both
    orientations on all 100 levels). `HarmonicArchipelagoCluesTests` cover the clue table on all 300 bridges and the
    reduced flash trace (`maxDifference=0.0`).
  - A new value clause changes every expected accessibility value: build the expected clause in the test from the
    same reading helper (`bridgeClause` over `bridgeValue`) at the setting the elements read, the pending preview
    included, rather than pasting strings.
  - The progress fixture digests start as "TO-PIN". Pin them once the host run's digests equal an independent
    SHA-256 of the canonical bytes; the second host run then passes with the same combined digest.
  - `check_documented_api.py` needs `--sources <dir>`: a run without it exits 2 with a usage line, so read `exit=`
    in the CHECK line before ticking.
- **A shared applied count, a selection uniform and a portrait-framing probe** (R03-G04-06, 2026-12-04).
  - `VisualCoreScenes/SteppedCommit.swift` (`SteppedCommitTests`, host) maps a pending count to a ±1 step or a
    wrapped set; Prism's pinned interaction digest proves its adoption on the host and on iOS 27.
  - `HarmonicArchipelagoInputTests` (simulator) drives the input view through `send(_:)`, `perform(_:)` and
    `performAccessibility(id:action:)` against the pure controller; `HarmonicArchipelagoLookParityTests` adds six
    selected grids (worst 0/255); the input stills at select 0 equal the R03-G04-05 lit stills byte for byte.
  - A view drops a quiet `time(now:)` output (no action, camera change or feedback, selection and pending step
    unchanged); a parity test must apply the same rule to the pure path, or it counts one output too many.
  - Before blaming the picker for "no point picks island i", project the part's vertices: at the 390 × 844 portrait
    viewport the shared authored framing (vertical field of view π/3 at 2.2 radii) shows only about 15° each side,
    so side islands lie outside the view. Tests take the first control the authored view shows (plan §Implementation
    decisions).
    Tune the look from the first stills: three constants moved before the order held (implement-log I6).
  - A shared lift that other, sealed games adopt is proven by their own pins: rerun each adopter's golden-frame,
    parity, lit-still, memory and fault suites in one chunked simulator pass (`--only-testing` per class), rewrite
    their package manifests and keep every shader pin. A lift that would change a pinned expanded GLSL source goes in
    its own `vc/*.glsl` file instead (vc/fit.glsl, implement-log I9). Overloads for optional uniform writes take a
    labelled `int:` so an integer literal never selects the integer GL call for a float uniform (I10).
- **A third core target and a shared hue kernel** (R03-G03-01, 2026-12-03). Prism Symphony's rules are the target
  `PrismSymphonyCore` (tests `PrismSymphonyCoreTests`), run like Ripple Clockwork's with the filter
  `PrismSymphonyCoreTests`; the shared hue ring and chord kinds are `VisualCoreMath/HueRing.swift` with the suites
  `HueStepTests` and `ChordKindTests` (`swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`,
  simulators with `--only-testing VisualCoreMathTests`). Pinned values start as "RECORD": the test prints the value
  and records an issue, and the lead pins it after two agreeing host runs. Swift Testing's `#expect` on an array
  literal compared with `==` can be ambiguous with Foundation imported (IndexPath); bind the array to a typed `let`
  first.
- **A brute force with the public judge is slow in debug builds** (R03-G02-02, 2026-12-03). One Ripple Clockwork
  `judge` takes about 10 ms in a debug build (512 kernel positions plus chord tests), so a brute-force test level is
  kept to at most 4,096 settings (the generated levels to 128) and the whole solver class to about 17 s. Probe
  per-level times with a temporary test before splitting: Swift Testing argument cases did not shorten the class here,
  smaller levels did.
- **Game solvers are proven by brute force** (R03-G01-02, 2026-12-03). A solver test enumerates every setting of each
  small level with the public judgement only and compares the witness, its move count and the solving count; generated
  levels come from `SplitMix64` with a fixed seed and place their goals on a drawn solution, so most are solvable.
  Replay digests hash the fingerprint after every action, rejected ones included; while the pinned constant is
  `"RECORD"` the test prints `PROBE replay-digest <value>` and fails, and the lead pins the value after two agreeing
  host runs.
- **A compiled curriculum is a stored resource checked by recompiling** (R03-G01-03, 2026-12-03). The game's level
  list is a JSON resource in the Core target. A host test compiles the standard manifest once per process and requires
  the bundled bytes to equal the fresh encoding; `VC_WRITE_CURRICULUM=<path>` writes the fresh bytes there instead, so
  the resource is regenerated only by the test. Uniqueness is checked per spiral on every level and by a full brute
  force only up to 4,096 settings; a 65,536-setting brute force and a second full compile made the first suite take
  239 s, the trimmed one about 60 s.
- **A curriculum resource can be checked one band at a time** (R03-G02-03, 2026-12-03). Ripple Clockwork's compiler
  derives every level's seed from its global index, so one band compiles on its own. Its curriculum test compiles
  each band once per process (5 parametrized cases) and compares that band's encoding with the stored resource, and
  only `VC_WRITE_CURRICULUM=<path>` runs the full compile. Uniqueness is the solver's minimal-cost count on all 100
  levels; the brute force with the public judge and `PuzzleValidator.certify` run only on the 24 levels with at most
  256 settings, because one judge with volumes costs about 27 ms in a debug build. The suite takes about 27 s alone.
- **A closed path that repeats is non-manifold; a mesh sweep is bounded by validation** (R03-G02-04, 2026-12-03).
  When every gear ratio of a Ripple Clockwork level is even, its 512-tick path closes after 256 ticks, and a tube
  drawn through both laps shares every edge four times; `Mesh.validate(requireClosed:)` caught it on 20 of 100
  levels. Paths are drawn over the minimal period (`LoopPeriod.minimal` in VisualCoreMath). The 800-scene closure
  sweep (100 levels × 8 rows) is dominated by shared mesh validation in debug builds: one cache per level, the cycle
  reused across rows, re-checks only of the parts a row changes and a leaner `validate` took it from 77 s to about
  31 s alone (53 s inside the full 18-test suite). Parallel jobs scale only about 2.9× on 18 cores, so cut work before adding jobs.
- **Shared lighting has its own parity test; say which luminance a peak band means** (R03-G02-05, 2026-12-03).
  `vc/lighting.glsl` is proven against `LitShading` once in VisualCoreRenderingTests (`LightingParityTests`, max 0/255
  on iOS 27.2), so a game's parity test checks only its own terms. Ripple Clockwork's node band 0.6 … 0.7 is an
  sRGB-encoded luminance; the shading agent measured linear luminance, the test agent encoded, and the node read 0.82
  encoded until a linear cap of 0.37 was added. A glow graph that appends the shared flash limiter must leave
  `EffectScene.reduceFlashing` off, or the limiter runs twice; the still test asserts the order holds one. The 800-sheet
  sweep is pure CPU and takes about 30 s in a debug build (35 s on the iOS 27.2 simulator).
- **A source audit's denylist belongs in the test target** (2026-12-03). Harmonic Helix's privacy audit held its
  forbidden words (split by concatenation so the audit could scan itself) in the Core. Once X-R03-G01 linked that Core
  into the app, a Release build folded the pieces back into whole literals and CI's `check_no_tracking.py` step in
  app-build failed on `ASIdentifierManager` in VisualCore.app for several pushes. The audit now lives in
  HarmonicHelixCoreTests; `release_check.py --only app-release-build app-no-tracking` proves the fix locally in about
  80 s.
- **GL stills are checked against a CPU coverage reference** (R03-G01-04, 2026-12-03). A still test draws a compiled
  scene offscreen, reads it back and compares the lit pixels with a CPU projection of the same parts: every projected
  pixel must be lit within a 1-pixel neighbourhood and no lit pixel may lie outside the dilated projection (a strict
  1-pixel erosion left nothing of masks only 1–2 px wide). It prints `PROBE still-coverage`. The stills under
  `docs/apps/<slug>/stills/` are written only when `VC_WRITE_STILLS=<dir>` is set; environment variables reach a
  simulator test process only with the `TEST_RUNNER_` prefix (`TEST_RUNNER_VC_WRITE_STILLS`). A package with several
  products builds through the scheme `<Package>-Package` (here `ExperiencesRound03-Package`).
- **A game shader is held to its CPU twin, and its stills are measured with GL masks** (R03-G01-05, 2026-12-03).
  The lit Harmonic Helix fragment and `HelixShading.shade` are drawn on a 64 × 64 grid of normal and view angles per
  part class through `FullScreenShaderScene`; every channel must agree within 2/255 (measured: 0). The lit stills are
  judged on three draws of the same scene: unlit role colours give a class per pixel, then the lit drawing without and
  with glow give the luminance order, the hue per spiral and the glow-band gain. The band gain is measured at the
  phone width (1,290 px), because the glow radius is in target pixels and at 256 px the tubes are about 1 px wide
  (gain 0.004 against a bound of 0.02). Photosensitivity uses the WCAG general flash count: at most 3 opposing
  changes of ≥ 0.1 luminance (darker state < 0.8) per 8 × 8 region over 60 ticks (`PROBE flashes`).
  `--only-testing` names a suite inside a test target as `Target/Suite` (`HarmonicHelixSceneTests/HarmonicHelixLookTests`);
  a bare suite name is exit 70. `ShaderMeshRenderer` expands with an empty shader library, so a fragment that includes
  `vc/…` is expanded against `ShaderBundle.visualCoreIncludes` first, or the build fails with `unknownInclude`.
  `scripts/compare_stills.py` compares two runtimes' PNGs pixel by pixel (`--dir <folder>` for any `ios27`/`ios26`
  pair, default the lit stills).
- **Pointer transcripts are fixtures, not replays** (R03-G01-06). Harmonic Helix's touch tests keep the gesture intent
  in `SceneTests/Fixtures/interaction-transcripts.json`: level, spiral sample, travel in points, finish. They
  compute screen points by projecting spiral samples through the authored camera, so no coordinate is stored and
  nothing is random. A harness applies every returned action to the rules and reports refusals back. The SHA-256 over
  "<name> <fingerprint> <replay digest>" lines is pinned (`PROBE interaction-digest`). Depth picking is checked against
  an independent brute force (capsules per tube segment, Möller–Trumbore on ring and volume triangles) on an 8 × 8
  lattice (`PROBE picking <level> 64/64`). Input parity: the 12 touch intents are replayed as keyboard and
  accessibility commands, and they must give equal action lists and move counts. A drag test with four moves caught
  the shared arbiter dropping every `changed` after the first (fixed under ADR-0012). Use at least three moves after
  `began` in any continuous-gesture test.
- **Hints are proven against the solver on every level** (R03-G01-07). Harmonic Helix's hint test follows the exact
  hint (one `set` per hint) from the start of all 100 catalog levels and must solve each within its budget, so a hint
  can never mislead. The progress value has one canonical JSON form, written by hand (not `JSONEncoder`), whose
  SHA-256 is pinned and equal on the host and both simulators; malformed progresses are fixtures with their expected
  typed errors. Reduce Flashing is checked by passing the reduced celebration curve, sampled at 60 Hz, through the
  shared `FlashLimiterModel`: the curve must never need clipping, so the limiter never hides feedback.
- **Shared progression is proven once and adopted byte for byte** (R03-G02-07). `LevelProgressionTests` and
  `GuideComfortTests` (VisualCore) test the opening rule, canonical form and comfort resolution with a test rules
  type; Harmonic Helix then adopts them through typealiases, and its pinned progress digests and every Helix test
  must pass unchanged, which proves the lift changed no saved byte. Ripple Clockwork pins its own six progress
  digests after two agreeing host runs and proves its level-3 hints on all 100 levels (`PROBE hint-solves 100/100`).
- **A clue twin is proven before any game uses it** (R03-G03-07). `HueGlyphClue` (VisualCore) and
  `vc/hueclue.glsl` are compared on a full-screen grid on both simulators (0/255) before Prism Symphony draws them;
  the game then checks its own clue shading against `PrismShading` within 2/255 and that clues off leave every lit
  and input still byte-identical. Stills are written by passing `TEST_RUNNER_VC_WRITE_STILLS` in the environment, so
  the absolute folder never enters a run-check's argv; any other suite that writes stills in the same run lands in
  that folder too, so compare and remove those copies before committing.
- **Saves are restored by checked state, not replayed** (R03-G01-08). Harmonic Helix's schema 2 save keeps the play
  state only; `HarmonicHelixPlay.init?(level:restoring:)` re-checks it against the catalog level (fingerprint, ranges,
  budget, tick, and the status a commit would give), so a hand-edited "solved" save is refused. Kept solutions are
  replayed on a fresh play at restore and dropped (and counted) when they no longer solve. Twelve named states are
  built by driving the core, and their canonical save bytes are pinned after two agreeing host runs; the same
  digests must appear on both simulators. A privacy audit test (`HelixPrivacyAudit`) scans every game source,
  comments stripped, for forbidden imports and tokens; its own forbidden words are built from pieces so it passes its
  own scan. Token test cases belong in string literals: a bare `https://` starts a comment and is stripped.
- **Shared persistence is proven once and adopted byte for byte** (R03-G02-08). `KeptSolutionsTests`,
  `StrictJSONTests`, `PuzzleSaveFormTests` and `SourcePrivacyAuditTests` (VisualCore) test the trace, keep and
  reconcile rules, the strict readers and the refusal codes once; Harmonic Helix adopts them and must pass every
  test with its pinned save digests unchanged. Ripple Clockwork's save keeps an `aided` flag so a hint shown before
  the app was ended still marks the solve as aided; its twelve save digests are pinned after two agreeing host
  runs and must appear on both simulators; `PROBE worst-case-save` proves a save spending every budget fits 64 KiB.
  A timing probe is read from a release build (`swift test -c release -Xswiftc -enable-testing`, a scratch path
  outside the session folder): the debug host run printed 2,863 ms for save plus restore of the largest save, the
  release run 37 ms; the judge dominates and debug code is about 75 times slower.
- **A third game's save is written against lifted parts, never a copy** (R03-G03-08). `PuzzleSavePartsTests`
  and `PuzzleWatchingTests` (VisualCore) prove the size-checked top object, the kept list and its screening, the
  integer and settings readers, the digest's kept tail, the keep-and-merge and the watching value once; Ripple
  Clockwork and Harmonic Helix adopt them and must pass every suite with their pinned save digests unchanged
  (`adopt-host`), and their package manifests are rewritten in the same commit. Prism Symphony's twelve save digests
  are pinned after two agreeing host runs and must agree on both simulators; `PROBE worst-case-save` proves the
  full-budget save of 100 levels fits 64 KiB. A generic parameter used only in a typed-throws clause cannot be
  inferred, so the shared readers take an explicit `codes:` type argument.
- **The experience-core parts are lifted before a fourth game copies them** (R03-G04-08). `PuzzleCorePartsTests`
  (VisualCore) prove the whole-number check, rule refusals, outcome codes, tail controls and guide-setting writer
  once, and Prism Symphony, Ripple Clockwork and Harmonic Helix adopt them with every save digest and refusal code
  unchanged (`adopt-host`, 385 tests). Harmonic Archipelago's blocked save states are not hard-coded: the tests
  search the catalog for the first setting the judge blocks with a missed stone, a touched storm or a crossing and
  print it (`PROBE blocked-states`; ha-001, ha-022 and ha-041), so a catalog change moves the state, not the test.
  Its twelve save digests are pinned after two agreeing host runs, and once pinned the "TO-PIN" escape is removed
  so a missing pin fails. A test helper must not reuse a public type name of the target it imports (the scene's
  `ArchipelagoControl`); the clash surfaces in an unrelated older test file.
  Convergence then lifted the whole save and session (`PuzzleSave`, `PuzzleSession`): `PuzzleSaveTests` and
  `PuzzleSessionTests` (VisualCore, over a test-only adder game) prove the refusal order and the session rules once,
  and the three adopting games must pass every suite with their pinned save digests unchanged (`session-prism`,
  `session-ripple`, `session-archipelago`). A fit check reads the candidate game line by line first: Helix has no
  aided flag in its play object or digest, so adopting it would change its bytes. A release build measures the
  full-budget save at 24 ms where the debug run printed 3,462 ms.
- **The experience core itself is lifted before a fourth core copies it** (R03-G05-08). A normalised diff showed the
  Prism, Ripple and Archipelago cores differ only in constants, game controls, `playAction` and two texts, so
  `PuzzleExperienceCore` (VisualCore) defaults the rest, with `KeptSolutions.verifies` / `reconcile(_:levels:verifies:)`
  and `PlayRestoreCheck` / `PuzzleSaveRefusal.check` for the replay and restore verdict. `PuzzleExperienceCoreTests`,
  `KeptSolutionsReplayTests` and `PlayRestoreCheckTests` prove them once over a test-only adder; the three adopters
  pass every suite with their pins unchanged (`adopt-host`). An untyped catalog throw loses the typed error's code,
  so the default `prepare` reads `ReasonCodedError` and each curriculum error declares it; a test core's catalog
  error does too. Color Alchemy Spires' twelve states are built by playing catalog witnesses and named wrong moves
  (never hand-written stacks), and the fixture's two extra bases that only seed malformed cases carry no pins.
  `PROBE worst-case-save` computes the kept-list bound in code (32,332 bytes), which corrected the plan's hand sum.
- **A game regression pins frames, shader sources and a whole session** (R03-G01-09). Harmonic Helix's golden set
  (21 lit frames: five levels at four tiers and a hero frame) and its 12-checkpoint session transcript (core digest,
  frame digest and spoken status per step) are JSON fixtures under `ExperienceTests/Fixtures`, read with
  `Bundle.module` and regenerated only with `TEST_RUNNER_VC_WRITE_GOLDENS=1` on sim-27.2 (a write run records an issue
  on purpose for the golden suite). The four game shader sources are pinned by SHA-256, so a shader edit fails by name
  before any frame is compared. A whole frame has no per-pixel CPU twin, so twin parity runs on 64 × 64 grids per part
  class and tier. The full re-solve of 100 levels is split into five band cases so each stays under 10 s. Swift
  Testing's comment argument is a `Comment`, not a `String`: a `"…" + "…"` concatenation inside `#expect` or
  `Issue.record` does not compile; build the text first and pass `Comment(rawValue:)`. `UILabel.accessibilityLabel` is
  nil outside VoiceOver, so a test records a label's spoken text from `text`. One command,
  `python3 scripts/harmonic_helix_regression.py`, runs the host, iOS 27.2, iOS 26.5, isolated memory, stills and package parts.
- **The regression pieces are shared, so a game writes settings, not a runner** (R03-G02-09). `RegressionFailure` and
  `GoldenFrameSet` (VisualCoreExperience), `GoldenManifest`, `ShaderSourcePins`, `SessionTranscript` and
  `FootprintCycles` (VisualCoreTestSupport), `RenderMemoryCycle` and `StillImageEncoder.writePNG`
  (VisualCoreRendering) and `scripts/experience_regression.py` carry Harmonic Helix's messages and fixture formats
  byte for byte; Helix adopted them with its fixtures, pins and script output unchanged (its golden, session and memory
  suites and script tests pass as before), and Ripple Clockwork's `scripts/ripple_clockwork_regression.py` is settings
  only. A lifted helper returns its messages instead of calling `#expect`, so the caller records each with
  `Issue.record(Comment(rawValue:))`. `String(describing:)` of an optional string prints its quotes
  (`Optional("x")`), so an expected message must include them. A budget below a witness's moves fails two parts
  (`budget` and `witness`): the play refuses the last move.
- **A third game's regression lifts what the first two still copy** (R03-G03-09). A read-only comparison of Ripple
  Clockwork's and Harmonic Helix's regression code found six pieces held twice; they now live in `RegressionCheck`
  (VisualCoreExperience: the catalog digest part, per-entry parts at most once, sorted), `RegressionFixtures` and
  `ParityGrid` (VisualCoreTestSupport: fixture load and write, the write switches, byte flips, the worst parity error
  per cell), `FootprintCycles.run` (the memory cycle loop, returning messages and readings) and `GoldenFrameRender`
  (VisualCoreRendering: one host, offscreen frames, RGBA SHA-256, PNG, teardown and leak problems). Both earlier
  games adopted them with every fixture, pin, probe and issue text unchanged (only the order of recorded issues in the
  golden-frame test moved after the teardown checks). Swift Testing runs suites in parallel, so a "< 10 s" test bound is
  measured with `swift test --no-parallel --filter <suite>`, not read off a parallel run. A shader pin still at
  `RECORD` records an issue as well as its `PROBE`, so an unpinned shader can never pass. In a one-row parity image the
  row maps to cell row ⌊0.5 · grid / 1⌋, not row 0.
- **A fourth game's regression is settings and per-game recipes** (R03-G04-09). A read-only comparison of Prism
  Symphony's, Ripple Clockwork's and Harmonic Helix's regression code found ten more pieces held three times:
  `RegressionCheck.replay` and `GoldenFrameSet.problems` (VisualCoreExperience), `CoreDriver`, `RegressionExpect`,
  `TierChecks`, the `GoldenManifest`, `ShaderSourcePins`, `FootprintCycles` and `SessionTranscript` bodies and
  `ParityGrid.normal` / `toViewer` (VisualCoreTestSupport), `ParityScene` (VisualCoreRendering) and
  `Settings.for_game` (`scripts/experience_regression.py`). Every printing body takes `log:` (default `print`) so its
  tests compare the printed `PROBE` lines with the games' literals. A `rethrows` function with a default throwing
  closure argument makes every call `try`: give the closure-free form its own overload instead. A synthetic digest of
  64 equal characters is a palindrome, so an "altered = reversed digest" test needs a fixture that is not one. A
  simulator run that names a game's memory suite next to its presenter or still suites fails with `.readback` (the
  suites run in parallel on the main actor and switch the GL context at each await); each passes alone, so the
  memory suites always run alone (`--only memory`), and an adoption is checked with the game's own script.
- **A fifth game's regression adopts eight more lifts** (R03-G05-09). A read-only comparison of the four earlier
  games' regression tests found eight more pieces they each copied: `GoldenFrameSuite` (key tiers, wanted frames, pins
  or issue, committed pins, shader sources), `ParityGrid.inspect`, `PuzzleSaveAlteration` with `CoreDriver.witnessRun`,
  `RegressionExpect.pair|parts|digestAlterationProblems` with the `RegressionCurriculum` protocol and
  `FootprintCycles.isolatedKey`, `PuzzleSessionScript.staleAndLocked|saveRestoreWatch` with `PuzzleSessionHosting`
  (VisualCoreTestSupport), `PuzzleMemoryCycles.run` (VisualCoreRendering), the `GameRegressionScriptCase` mixin of
  `scripts/test_scripts.py` and the shared stills folder. Color Alchemy Spires is built on them, and Harmonic Helix,
  Ripple Clockwork, Prism Symphony and Harmonic Archipelago adopt them with every fixture, pin, probe and transcript
  unchanged (their package manifests are rewritten because test files changed). A game's conformance to a protocol
  of a package it depends on, declared in its own test target, must not be marked `@retroactive` when both live in
  the same package (a compile error). An `async` helper that hands a non-escaping closure on to another closure
  wraps it in `withoutActuallyEscaping`, or the simulator build fails with exit 65 while the host may pass.
  `TEST_RUNNER_VC_WRITE_STILLS` must be an absolute path: a relative one writes nowhere and the stills compare
  reports "file names differ"; run the game's regression script parts (`--only sim27`, `--only sim26`), which build
  the absolute path while the attested argv stays relative.
- **A candidate is packaged with a scenario manifest, a package hash list and device rows** (R03-G01-10). Harmonic
  Helix's 141 scenarios are built by `HarmonicHelixScenarios` from the core itself and written to
  `scenario-manifest.json` only with `UPDATE_SCENARIO_MANIFEST=1`; the scenario tests replay every one twice in 8
  slices. The X gate's content audit (`verify_experiences.py --audits`) needs at least 80 `acceptance-*` and 50
  `fault-*` names, so archived rows run on the levels reachable in four certified wins. Frame probes are colour
  classes (`FrameColorClass`) read at a point of the drawn frame, never values such as a level id. The package
  manifest (`scripts/check_package_manifest.py`, `--write` to record) hashes every tracked file of the game and names
  each changed, missing or unlisted path; regenerate it last, after every source edit. In round three
  `check_device_rows.py` reads `[device]` tasks from `specs/r03-gNN-0[1-9]-*` and fails a device result stated in
  `docs/apps/<folder>/`. A UIKit view must not name a property `inputView` (it overrides `UIResponder`).
- **A second candidate reuses the scenario pieces** (R03-G02-10). `ArchivedScenarioPlan` (VisualCoreExperience) holds
  the round-three archive's 12 conditions, 25 fault kinds and title formats; a game gives only its code, level prefix
  and 80 seeds. `ScenarioScript<Core>` plays and records a scenario on any `ExperienceCore`; a game adds its helpers
  in a constrained extension and marks a contradiction with `require(false)`. When a shared piece replaces a game's
  own, rerun the game's scenario tests against the committed manifest, then with `UPDATE_SCENARIO_MANIFEST=1` and
  `git diff --exit-code` on the file: both must leave it byte-identical, and `check_package_manifest.py --since <rev>
  --allow <paths>` proves that its package changed only in the adopting files. Choose frame probes from a drawn
  frame, not from the camera framing: Ripple's ripple sheet covers the right of rc-001's frame, so its probes sit on
  the left edge (a 7 × 7 grid of colour classes printed once in a presenter test found the backdrop). A new app
  product joins the pinned list of `UnifiedAppTargetTests.test_the_app_links_no_unused_framework_product`, and a new
  registration the `RealCatalogTests` list of registered ids.
- **The third candidate's manifest comes from the shared builder** (R03-G03-10). `ArchivedScenarioBuilder<Game>`
  (VisualCoreExperience) assembles the 141 scenarios; a game conforms to `ArchivedScenarioGame` with its values and
  moves only. A value that depends on the level (Prism's first adjustable prism) is a function of the current script,
  read just before it is sent. Prove an adoption as for any lift: regenerate each adopting game's manifest with
  `UPDATE_SCENARIO_MANIFEST=1`, `git diff --exit-code` the file, rerun without the switch, and limit the package
  delta with `--since <rev> --allow <the adopted file>`. Before the app run of a new candidate, add its products to
  the pinned list and its id to `RealCatalogTests`' registrations, and move the synthetic candidate of
  `AppModelTests` to a catalog id that is still unregistered.
- **The fourth candidate adopts presenter lifts first** (R03-G04-10). Before Harmonic Archipelago's presenter was
  written, ten pieces the three earlier presenters repeated moved into the shared packages: the schema-1 example
  (`SchemaOneExample`), the scenario defaults of `ArchivedScenarioGame` (only `levelID(number:)` and
  `keptActionCount` stay per game), two-corner backdrop probes, the per-tier snapshot cache, the outcome, status,
  refusal and summary texts, the program warm-up set, the lit-effect slot, the status mirror and the panel scaffold.
  Each earlier game adopts them one at a time and proves the adoption by a byte-identical scenario manifest, its
  regression on both simulators and a package delta limited to the adopted files. Check the documented-API rule on
  every module the lifts touch (`check_documented_api.py --sources` per module), not only `Packages/VisualCore`.
  Its convergence lifted the hint search (`PuzzleHintSearch`), the acknowledge decision (`GuideAcknowledgement`)
  and the message line with its action sender (`PuzzleMessenger`), proved on all four presenters' presenter and fault
  suites. `xcodebuild_package.py --only-testing` takes each id as its own argument: a single quoted string of ids
  is refused before any build.
  A drafted lift that makes every adopter longer is withdrawn and recorded as a decision (the shared delivery of an
  interaction output, amendment I7): reuse is measured by the lines removed, not by the names shared.
  The script tests of a round-three game's package manifest and device rows are two mixins
  (`RoundThreePackageManifestChecks`, `RoundThreeDeviceRowsChecks` in `scripts/test_scripts.py`): a new game's class
  sets only its attributes (game, package, output, pins, stem, step, shader names; folder, code, row prefix, device
  tasks). Experience targets build empty on the host, so a draft's compile errors (a cache key that is not
  `Hashable`) show only in the first simulator run; build each adoption on a simulator before the parallel runs, and
  run iOS 27 and iOS 26 one after the other when a run nears its 180 s per-test limit under load.
  Since R03-G05-10 the test files themselves are shared kits: `ExperienceShellKit` (open, send, still, probes, close),
  `PresenterChecks` (opening, tiers, deactivation, memory warning, memory cycles) and `FaultChecks` (fourteen shared
  fault bodies) in VisualCoreExperienceHost, and `ArchivedScenarioChecks` in VisualCoreTestSupport. A game's
  PresenterTests, FaultTests and ScenarioTests keep every test method name and pass only its nudge control, its own
  fault cases and its expected counts. A shared body that ticks the core every frame changes the digest, so a kit
  check names which digests it expects to move rather than asserting none does. A fixture with more than nine
  shader pins needs one hex digit per pin: `str(i) * 64` gives 128 characters at i = 10.
  Test support that lives in a shipped library target (the kits above) is wrapped in
  `#if DEBUG || VISUALCORE_AUTOMATION`, as `ScenarioRunner` is: the gates build Debug only, so a kit that reads the
  debug-only `FrameChecks` compiled everywhere locally and broke only CI's Release `app-build`. After adding such a
  file, run CI's Release build command once.
- **Hot loops read shared tables through one buffer.** Parallel test runs that index a shared global array per sample
  contend on its reference count (Lissajous Labyrinth's lap went from about 35 s of tests to 5 s once the sine table was
  read through `withUnsafeBufferPointer` once per lap).
- **Experience targets in a host-tested package.** `Packages/ExperiencesRound02` keeps its Cores host-testable: an
  `<Name>Experience` target's rendering dependencies carry `.when(platforms: [.iOS])` and its sources are wrapped in
  `#if os(iOS)`, so `swift test` builds them empty on macOS; their simulator tests run with `xcodebuild_package.py
  --package Packages/ExperiencesRound02 --scheme ExperiencesRound02-Package --destination sim-27.2`.
- **Regenerate the project after `project.yml` changes.** `xcodebuild_app.py` builds the generated
  `VisualCore.xcodeproj` as it is; after a new package or product in `project.yml`, run `xcodegen generate` first, or the
  app build fails with "Unable to resolve module dependency". The app links every module its registry imports (a game's
  adapter core lives in `<Name>Core`, so the app links `<Name>Core` and `<Name>Experience`).
- **Gestures are scripted on the host.** A game's gesture logic lives in its Core as a controller that takes
  `PointerEvent`s and a view size and returns moves (Aurora Loom: `AuroraLoomGestureController`); host tests script
  touches at the projected handle positions and compare with an independently computed result, and one simulator test
  drives the same touches through the presenter's `pointer(_:viewSize:port:)`. Cache fitted cameras per view size and
  orbit: a 60-step bisection per event made the suite ten times slower.
- **Content witnesses are files compared byte for byte.** A game's generated levels carry witness files (Aurora Loom:
  `docs/games/aurora-loom/levels/NNN.witness.json`); the catalog test regenerates every witness and compares bytes, and
  writes the files only when asked (`AURORA_LOOM_WRITE_WITNESSES=1 swift test --package-path Packages/ExperiencesRound02
  --filter AuroraLoomCatalogTests`). Review the diff and re-pin the catalog digest after an intended rule change.
- **Timing values are asserted only in the isolated timing run.** The full suite prints the package timings (the
  R02-F05 mesh-budget bound, the audio analysis mean, the UA-F02 conformance run and the experience engine's timeout and
  cancellation); `VC_TIMING_ASSERTS=1 swift test --package-path
  Packages/VisualCore --filter "aMeshAtTheBudgetBuildsAndValidates|analysisTimingLevelZeroMeanBelowBudget|wholeRunForTheSampleTakesLessThanTenSeconds|aPreparationOverItsLimitTimesOut|aCancelledPreparationEndsWithinOneSecond"` asserts
  them, using thread CPU time at user-interactive quality of service, and skips with a printed reason when the
  one-minute load average exceeds the core count. CI never sets the variable.
- **No open-ended waits.** App test runs stop after `--max-seconds` (default 540) and name the test they were on; a run
  that would not fit is split into chunks of whole test classes (`--only-testing`). A command that goes silent for
  minutes is examined (log tail, `pgrep -fl xcodebuild`) before anything else starts.
- **Build once, test many.** An app pass builds with `app-build-for-testing-ios27`, then runs `test-without-building`
  chunks; parallel simulator clones are allowed (`--parallel N`).
- **Scoped runs.** Interim runs test only the changed experience; a phase gate runs iOS 27 only; iOS 26 and the
  reference regression run only at X gates; no baseline rerun on an unchanged tree (the last evidence is cited).
- **Accessibility audits wait for devices** (`VC_RUN_AUDITS=1` only in the device campaign).
- **Determinism.** Experience state is driven only by host steps and actions; a scenario played twice gives the same
  digest. Anything from the outside world (the current date, storage, the system clock) enters as an action or an
  injected dependency, so replays never read it.
- **Test data style.** Explicit types and plain loops instead of large nested closure literals (CI's type checker times
  out on them); synthetic UUIDs of the form `00000000-0000-4000-8000-…`; no scratchpad or session paths in evidence.

## 4. The per-gate test sequence (an experience phase)

1. Cite the last evidence on the unchanged tree (baseline task).
2. VisualCore addition, if the phase has one: host tests, `check_public_api.py --update` then `check_public_api.py`,
   `///` on every symbol, a README section; the reference regression waits for the X gate.
3. Experience core tests, then experience tests on `sim-27.2`. Regenerate generated files in the same run when their
   inputs changed: `UPDATE_SCENARIO_MANIFEST=1 TEST_RUNNER_UPDATE_SCENARIO_MANIFEST=1` (scenario manifest),
   `UPDATE_DATA_SOURCES=1 TEST_RUNNER_UPDATE_DATA_SOURCES=1` (data-sources document), then rerun to prove the committed
   files match.
4. `xcodegen generate --spec project.yml`, app build-for-testing and app unit on iOS 27; the verification runner on
   iOS 27.
5. `check_experience_packages.py`, `test_scripts.py`, `check_app_contract.py --app <app> --render`.
6. `/speckit-converge` and implement until nothing is appended; seal, record, update README.md, run the post-record
   pipeline (planning index, traceability, catalog, distinctiveness, metadata inputs, Auto-Creator render and
   validation, docs validation), commit and push.

At an X gate add: the full package test, the VisualCore host suites, the runner on iOS 27 and iOS 26 (one after the
other: the runner holds a lock), the experience's UI chunk and the reference regression in two chunks.

## 5. Lessons learned

### The lock run (UA-F12, 2026-11-30)

- **A slow launch is the app's until proven otherwise** (LOCK-FREE-50, 2026-12-01). Every interface test spent about
  55 s in "Setting up automation session" on both runtimes, and a restart of the Mac did not change it. A `sample` of
  the app during launch showed the main thread inside `ExperienceRegistry.all`, building all 50 scenario manifests
  (with generated levels) before the first frame. The manifest is now built lazily on first read (only a scenario
  run reads it): setup fell to 2.7 s and a persistence test from 132 s to 28 s. Release builds never contained the
  manifests. The shell chunks a and b again take about 290 s, so their temporary method split was undone.

- **Measure a piece before trusting its limit.** One runtime's whole Starlight Surveyors scenario set took 590 s with
  a cold app build (timed out) and 538.8 s warm. The lock now builds the app once (`app-build`, 77 s) and runs each
  runtime's set in two halves (342 s and 231 s at most), so every piece keeps a margin under 540 s.
- **A rerun needs fresh result-bundle paths.** `xcodebuild` refuses an existing `-resultBundlePath` (exit 64 in under
  a second); `prepare` deletes the lock's old bundles and each test piece removes its own before running.
- **Scenario pieces write tracked summaries.** `prepare` then refuses the dirty tree; commit the summaries (real
  results) before the next run. Run-check names are single-use: reruns take a new name (`-r2`, `-r3`, …).
- **No e-mail-shaped strings in fixtures.** The pre-push scan reads every outgoing commit; use `"t@t"` for a fixture
  repository's identity, and scan before committing agent files.

### Purchases and entitlement (UA-F08, 2026-12-01)

- **Three layers of purchase tests.** The policy runs on the host (`EntitlementTests`). The controller runs with the
  scripted `FakeStoreClient` in `VisualCoreStoreTests` on both runtimes. The purchase flows run against StoreKit in a
  local `SKTestSession` in the app unit test `PurchaseStoreTests`: cleared transactions, no dialogs, and simulated
  errors through `setSimulatedError(_:forAPI:)` (cancel, not allowed, unverified signature, offline product load).
  The deprecated `failTransactionsEnabled` is not used.
- **`StoreTests` was taken.** The class of that name tests the preferences store (feature 190), so the purchase tests
  are `PurchaseStoreTests`. Check that a class name is free before writing a test, or `--only-testing` proves the
  wrong code.
- **`Store.storekit` belongs to the test bundle.** The app target excludes it; the unit-test target carries it as a
  resource, and the scheme's run action names it for local runs. `SKTestSession(contentsOf:)` loads it from
  `Bundle(for: Self.self)`.
- **UI tests never reach the platform store.** `launchApp` adds `-uitestEntitlement free` unless a test passes its own
  value. `-uitestPurchaseOutcome success|pending|cancel|fail|restore|hold` scripts Buy and Restore, so every paywall
  state is reachable. All of these exist only under `DEBUG || VISUALCORE_AUTOMATION`, and `RELEASE_FORBIDDEN` lists
  them.
- **The first StoreKit test purchase on a simulator can hang once.** The first `PurchaseStoreTests` buy on the iOS 27.2
  phone hit the 3-minute allowance; xcodebuild restarted, and every later purchase (and a rerun of the class: 11 of
  11 in 0.9 s) passed. If a purchase test hangs, rerun the class once before looking for a code fault.
- **A forbidden name must not be a file name either.** The Release scan found `FakeStoreClient` in the binary
  although the type compiles only in debug builds. The debug map keeps every source file's name, so the file is
  `ScriptedStore.swift`.
- **CI has no raw lock runs.** `.autonomy/verify/` is gitignored, so CI's re-check of LOCK-FREE-50 found 1,000
  evidence files missing. The re-check now skips absent files there and still hashes the tracked summaries.
- **A stale partial lock is a notice.** The first `Packages` change after LOCK-FREE-50 made `validate` fail. Only a
  stale ImplementationLock-100 fails it now; LOCK-FREE-50 and LOCK-PREMIUM-50 print `NOTICE: … stale`.

### Round renderer audits (R03-F02, 2026-12-01)

- **A reported feature is not a drawn feature.** `Round3RendererAuditTests` reads a tracked requirement table per family
  and draws 64 × 64 probe frames with the real renderer (depth order, additive brightening, a half-float value above
  1.5, two draw buffers in one draw). Each frame is attached to the result bundle and logged as a `PROBE … sha256=`
  line, so the audit document can quote the evidence; hashes are per runtime, not compared across runtimes.
- **Toolchain pins are checked, not remembered.** `scripts/check_renderer_pins.py` compares the ANGLE build commit,
  the ProjectM submodule, Xcode and the simulator runtimes with `docs/architecture/renderer-pins-round3.json`; with
  `--audit` it also checks the audit document's pins and probe lines. It runs locally (CI has another Xcode); its tests
  use injected readers.

- **Round 4 re-audit (R04-F02, 2026-12-23).**
  - **A generated table.** `scripts/renderer_requirements_round4.py` derives the 48 entries from the catalog's design
    text, and `--check` keeps the tracked table equal to the catalog.
  - **A test beside Round 3's.** `Round4RendererAuditTests` sits next to `Round3RendererAuditTests` and reuses its
    probes, so the sealed Round 3 test is never edited. It adds raw-GL stencil, instancing and depth-texture probes:
    32 frames per runtime.
  - **Pin-check options.** The pin check gains `--probes-per-runtime` and `--expect-diff`. With them, an old record's
    known toolchain difference (Xcode 27.2 → 27.3) is recorded as expected evidence, not edited away.
  - **Compile without a simulator run.** `scripts/xcodebuild_package.py --action build-for-testing` compiles a
    package's test target for the iOS Simulator. A test file can then be proven to build while the runs wait (the
    ANGLE libraries have no macOS slice, so `swift build --build-tests` cannot compile VisualCoreRendering's tests).

### Exact and integer math (R03-F03, 2026-12-01)

- **Predict a golden hash before recording it.** The harmonic path and the 64-cut polytope hashes were first computed by
  independent exact Python emulations of the integer algorithms; the Swift code then produced the same values on the
  host, iOS 27.2 and iOS 26.5. A golden hash recorded only from the code under test proves stability, not correctness.
- **No libm in replayed math.** `HarmonicKernel` uses integer CORDIC so a replay hash cannot change when a platform's
  `sin` changes in its last bit; the tests compare against `Double` sin only within the stated bound.
- **Measure, then emulate, before trusting a bound.** The first CORDIC sketch (2³²-unit angle, Q30 datapath) reached
  15.17 of a 16-unit bound in an exact emulation; widening to 2⁶² units and a Q60 datapath brought it to 2.47.

### Faceted and procedural geometry (R03-F04, 2026-12-01)

- **Validate a faceted mesh twice.** A faceted mesh duplicates each vertex per face, so `validate(requireClosed:)`
  cannot see that the solid is closed; `PolytopeMeshesTests` also welds positions by bit pattern and checks that every
  edge is used by exactly two triangles in opposite directions.
- **Texture coordinates must stay in 0…1.** `Mesh.validate()` reports `uvOutOfRange` beyond 1, so planar coordinates
  are normalised by the solid's largest extent and the harmonic ribbon repeats once over its length.
- **Expected counts from an exact brute force.** The chamfered box's 18 faces and 32 vertices are checked against an
  `Int128` brute force over all plane triples inside the test, not only against the algorithm under test.

### Surface shading and shader variants (R03-F05, 2026-12-01)

- **A CPU twin is the GPU reference.** `SurfaceShaderParityTests` draws each `vc/surface.glsl` function over a 64 × 64
  grid of fixed inputs and compares every 8-bit channel with `SurfaceShading` (tolerance 2; measured 0/255 on iOS 27.2
  and 26.5). The twin throws on out-of-range inputs; the GLSL clamps them.
- **Prove a variant switches, not only that it compiles.** Each `#if VC_*` branch writes its own colour channel, so all
  8 combinations are checked against the twin with the disabled terms at 0.
- **`FullScreenShaderScene` takes no defines.** A combination's `DefineSet.lines` go after the precision line of the
  fragment source; `ShaderLibrary` keeps them and adds only `#version`.
- **Typed throws and closures.** A helper taking `() throws(VariantError) -> Void` did not compile with a trailing
  closure that calls a typed-throwing initialiser (inferred `any Error`); the helper takes `() throws` and casts.

### Picking and batching (R03-F06, 2026-12-02)

- **Every pick against a brute force.** `ScenePickerTests` compares each shape kind with an independent reference in
  the test (every triangle of the mesh, or a march along the ray with `SegmentDistance` plus bisection for capsules)
  and a 64-ray grid per family scene with a brute force over all pickables; tolerance 1e-6 · max(1, d).
- **`RayHit3` is built only inside VisualCoreMath.** Code in another module keeps its own hit value instead of changing
  the existing type.
- **Look at the frames.** `FamilyBatchFrameTests` attaches its 128 × 128 frames; `xcrun xcresulttool export
  attachments --path <bundle> --output-path <dir>` writes the raw RGBA bytes (rows bottom-up) for a quick look.

### Level generation, witnesses and proofs (R03-F07, 2026-12-02)

- **Pin a digest only after two runs agree.** `LevelPipelineTests` generates the reference catalog twice, compares
  the two, and only then compares with the pinned digest; the same digest then has to pass on both simulators.
- **Duplicates by content, not identity.** A level's identity includes its seed, so `LevelPipeline` compares content
  keys; a duplicate check on identities can never fire.
- **Witness files via `WitnessFiles.check(directory:witnesses:rewrite:)`.** Games pass their own rewrite switch; the
  helper never writes unless asked and reports differences as they were before any rewrite.
- **Render before the script tests.** Editing `docs/catalog/shared-feature-map.json` stales Auto-Creator's generated
  blocks; the script tests' steering check fails until `scripts/render_autocreator.py` has run (R03-F07 `script-tests`
  exit 1, `script-tests-r2` exit 0 after rendering).
- **Private test types leak into internal members.** A `private struct` used as a property type of an internal test
  struct fails to compile ("must be declared fileprivate"); keep shared test fixtures internal.

### Touch, camera and accessibility adapters (R03-F08, 2026-12-02)

- **One `--only-testing` flag, several ids.** `scripts/xcodebuild_package.py` takes `--only-testing A/B C/D`
  (`nargs="+"`); repeating the flag keeps only the last value, so `clue-27` silently ran only ShaderBundleTests.
  Check the executed test count of a scoped run.
- **No mutating calls inside `#expect`.** The macro evaluates its argument as an immutable value; hoist the call
  (`let stepped = dial.increment(); #expect(stepped)`).
- **Accessibility elements are read back on the simulators.** `SceneAccessibilityTests` records the handler's
  `(id, action)` calls for increment, decrement, activate and custom actions instead of relying on VoiceOver speech,
  which waits for devices.

### CI checkouts are shallow (2026-12-02)

- **Ancestry cannot be decided in a depth-1 clone.** The ledger's lock check asked `git merge-base --is-ancestor` whether
  `LOCK-FREE-50`'s manifest commit precedes the sealed revision; CI's `actions/checkout` fetches one commit, so the
  check failed there while passing locally. `shallow_without` now skips ancestry only when the clone is shallow and the
  commit is absent; reproduce with `git clone --depth 1 file://$PWD <dir>` and run `migration_ledger.py validate`.

### Rendering and GPU objects

- **Eased presentation state and off-screen stills** (R02-G02-06, 2026-11-21). Lissajous Labyrinth's lights ease
  toward their targets by frame time. The pixel checks draw an off-screen still at time 0 after live frames, so the
  elapsed time was negative, the fade froze and the checkpoint colours lagged one change behind. A frame time that does
  not move forward (back, or the same time as the last frame: the golden hero frame of R02-G02-08 caught the second
  case), or a new level, now settles the lights at once; only changes within a live play fade.

- **Scale a sub-pixel frame check with the framing** (R02-G02-04, 2026-11-21). Lissajous Labyrinth's thread is about a
  quarter pixel wide at 96 × 64, so its checks run at a multiple of that still. Framing the dial rings beside the figure
  shrank the figure by about a third and left a few samples without a lit pixel; the fix scales the check size and
  every pixel radius by the same factor (8 × → 12 ×, colour search 1.5 → 2.25 px), which keeps the world distances the
  checks were written for, instead of loosening a tolerance.

- **Releasing one `MeshRenderer` releases the shared program for all.** Every mesh renderer shares one
  registry-cached shader program; releasing any renderer deletes it for every other renderer, and the remaining bodies
  then draw wrongly (A14-P01: every body drew at the selection). Create all renderers together, rebuild them all after
  a context recreation, and release them all together only in teardown.
- **Back faces are always culled.** `MeshRenderer` enables `GL_CULL_FACE` with `GL_BACK` on every draw; a flat shape seen
  from both sides (Saturn's rings) needs a second copy with reversed winding and flipped normals.
- **Read real frames, but choose probes that are robust.** Presenter tests read pixels back on the simulator; a probe
  is declared only where the expected colour class holds over a brightness range, and a background probe must miss
  every drawn object (A14-P03 tries up to eight positions).
- **Depth ranges must hold for every camera distance.** A backdrop drawn at 0.9 × far came nearer than the farthest
  planets once the camera zoomed out in the true-relative mode; a test now proves the star sphere lies beyond every
  body for every focus, zoom step and date (A14-P03, `StarDepthTests`).
- **A GPU mirror must reload after any edit, not only after a spec change.** Simulation Lab's mirror reasoned that the
  field depended only on the spec and the step count, so it stepped the GPU field whenever iterations ran. A paint
  (A16-P04) followed by a step in the same frame was then stepped from the unpainted field; only a test that paints
  and steps without a frame between found it (A16-P05, `BoundaryRuleTests`). Any action that changes state outside the
  step counts as an edit (`SimulationCore.paintCount`), and a test runs edit-then-step with no frame between.
- **Let the contract audit correct the clarification.** A17-P00's clarification assumed no lathe or sweep generator
  and one `LabelLayout` consumer. The code audit found `Mesh.revolution` and `tube` (tested), two consumers already,
  and a blend-free depth pass; converge then corrected the spec and research (T-A17-012). Grep the framework products
  before writing a gap, and treat the audit's file and symbol checks as the truth (A17-P00).
- **A claims scan may allow one named phrase, never a word.** Simulation Lab's label says "half-precision values";
  the scan removes that exact phrase before refusing "precision", so the word stays refused everywhere else (A16-P06,
  `specs/122-sl-p06-release/scan-claims-release.sh`). Interface journeys for A16 run in the serial chunk `x2`, and for A17 in `y2`.
- **Generate a report from the tests and check it is current.** `SimulationValidationTests` writes
  `docs/apps/simulation-lab/validation-report.md` under `UPDATE_VALIDATION_REPORT=1` and otherwise compares its
  deterministic lines with the committed file. Timing lines are excluded and labelled a simulator figure (A16-P05).
- **Round to half in the shader; test the mirror while it runs.** A one-shot fixture (10 steps on 16 × 16) passed
  against the toward-zero reference, yet the running 64 × 64 reaction-diffusion mirror drifted 0.03–0.07 from the
  nearest-rounded CPU truth within a few frames: the simulator truncates half-float colour writes, and a sensitive
  rule amplifies the difference. Rounding each value to the nearest half in GLSL before the write (`floatBitsToInt`
  exponent, `roundEven`) makes the store exact on any driver; the GPU then equals the float16 reference (0.0). Keep a
  test that compares the GPU field with the CPU field after every frame of a short run, not only a fixture (A16-P03,
  `FloatMirrorTests`).

### Determinism and digests

- **Generated documents are tests too.** `data-sources.md` and `scientific-review.md` are produced by core functions
  and compared with the committed files (`UPDATE_DATA_SOURCES=1`, `UPDATE_SCIENTIFIC_REVIEW=1` and their
  `TEST_RUNNER_` forms rewrite them), so a data change cannot leave the documents stale.
- **Quality levels change drawing only.** Two-level tests compare the state digest, the recorded body centres and the
  camera at each level, and switch levels mid-flight and mid-tour (A14-P05).
- **Pinned digests change with every state schema.** A scenario fixture's digest covers the state's JSON; adding a
  field re-pins every fixture. Pin from the first run's "derived" values, then rerun the manifest tests to prove them.
- **The scenario-manifest validator wants an outcome for the completion scenario,** so every experience defines one
  (for Solar System Explorer `viewing-<body id>`).
- **Keep presentation out of the state.** The eased camera flight of A14-P03 lives in the presenter only, so digests do
  not depend on frame timing or Reduce Motion; the clock of A14-P04 advances only on host steps, so suspension (no
  steps) never fast-forwards time.

### Numbers and units

- **Check arithmetic written into specifications.** Two spec values were wrong and caught only by tests: the range end
  18,627.5 days after J2000.0 is 2051-01-01 00:00 UTC, not 2050-12-31, and 60 × 1.25^−12 is 4.12, not 4.03.
- **Make seams exact.** A noise sampled at a unit direction still differs at the date line (sin 2π ≈ −2.4e-16); rounding
  directions to a 2^−30 grid made seam and pole vertices identical.
- **Count combinations before writing them down.** A spec said 72 sampled states for 9 × 2 × 3 × 2 × 2 (216); the
  test that counted them caught it (A14-P05). Let tests count enumerations instead of hard-coding a number first.
- **Decide angles with constant integer tables, test with floats away from the edges.** Hue Compass's sector of a
  direction comes from 96 boundary vectors rounded once and stored as constants, tested by cross products (R02-G04-01);
  a floating `atan2` reference agrees everywhere except within rounding of a boundary, so the comparison skips
  directions whose reference angle is within 10⁻⁶ rad of one, and the boundary vectors themselves are checked to fall
  in exactly one sector.
- **Conserve exactly by sharing whole units** (R02-G05-01, 2026-11-21). Colorfall Canyons moves fluid in whole units
  and shares an outflow between colours by largest remainder, so its flow tests assert zero drift per colour on every
  tick of 500 seeded levels and compare each tick with an independent brute-force step written in the test, instead
  of a tolerance.
- **Measure a solver on the debug build before fixing its depth** (R02-G05-02, 2026-11-21). Colorfall Canyons's
  edit-set search at depth 4 took about 30 s per band of 20 levels on the debug host build; an exact early stop of each
  simulated run once nothing can move cut it fourfold, and depth 3 (with bands 4 and 5 differing by springs and grid
  instead) brought every band to 3 … 15 s, so the catalog tests run in halves under 10 s each. The spec records the
  correction.
- **Fit encodings to the renderer's streams** (R02-G05-03, 2026-11-21). `ShaderMeshRenderer` binds only position,
  normal and uv, so Colorfall Canyons's fluid program reads its three colour weights from the normal slot and its
  brightness and flow code from uv; the geometry and shader agents agreed on the encoding before the scene was written,
  and a host test pins each code's range.
- **Relay a stream contract while the agents still run** (R02-G06-03, 2026-11-21). Chrono Constellator's shader agent
  chose uv = (age in ticks, glow) so the glow program computes the ribbon fade itself, where the data model said
  (alpha, glow); the lead forwarded the contract to the geometry agent before it finished and corrected the data model,
  so the two halves met without a rework round.
- **No `try` inside `&&`** (R02-G06-04, 2026-11-21). An agent's simulator test wrote
  `while a && (try f()) > 0`; `&&` takes an autoclosure, so the iOS build failed with "operator can throw but expression
  is not marked with 'try'" (the host build never compiles `#if os(iOS)` tests). Evaluate the throwing call into a local
  first; compile agents' simulator files once before the test run.
- **Gate a hint on what it leads to** (R02-G06-05, 2026-11-21). Chrono Constellator's clarified hint said "rewind" after
  tick 0 and "remove the first hold" at tick 0 unconditionally; the agent's 200 seeded states found 8 where that led to
  a state with no win, so following hints got stuck. A rewind or release is now offered only when the state after it
  has a plan, keeping "a plan exists exactly when following hints wins"; the spec records the change.
- **A fading mark needs its place remembered** (R02-G06-06, 2026-11-21). Chrono Constellator's collision cross is drawn
  at the failure's cell, but a rewind clears the failure, so a Reduce Flashing fade-out had nowhere to draw. The lights
  now keep the last collision cell until the mark is dark, and a geometry test checks the cross fading at that cell.
- **A new enum case breaks every exhaustive switch** (R02-G06-07, 2026-11-22). Adding `replay(level:)` to Chrono
  Constellator's mode broke `modeName` in the Core (caught by the agent's host build) and the presenter's `retryAction`
  and the panel's `modeName` (iOS-only, caught only by the lead's simulator build) — and the identity test's list of
  controls. Build the iOS target before the simulator run whenever a shared enum grows.
- **Compare picks with an independent ray test** (R02-G05-04, 2026-11-21). Colorfall Canyons's picker and gesture tests
  compute the expected cell or spring in the test with their own plane and box intersections (only the ray is shared)
  over seeded points, sizes and orbits, and each was shown to fail by changing one threshold; a panel test wins all 100
  certified levels through panel actions, in eight groups so each stays short.
- **Keep shared generation out of per-test time** (R02-G05-05, 2026-11-21). A progress test generated all 100 Colorfall
  Canyons levels only to read their smallest edit counts and took 8 s; the rules it checks do not depend on the levels,
  so it uses synthetic counts and takes a millisecond. Hint tests over 200 seeded states run in eight groups of 25, since
  each hint search can take up to about 0.5 s on the debug build.
- **Fade by time, not by rate, when targets vary** (R02-G05-06, 2026-11-21). Colorfall Canyons's sheet brightness
  targets lie anywhere in 0.35 … 1, so easing at a fixed rate per unit of range let short changes finish in under
  0.4 s; each fade now takes the full 0.45 s under Reduce Flashing, and the lights tests caught the rate-based rule by
  sabotage.
- **A guard that only bounds work needs its own test** (R02-G05-07, 2026-11-21). Colorfall Canyons's trace bound (30
  edits, 3,600 steps) never changes a verdict, because a longer trace cannot win within the budget and tick limit, so
  removing it fails no behaviour test; the bound's edges are tested directly.
- **Quantise before hashing floats** for digests that must match across platforms (surface colours are hashed as
  16-bit values).

### Swift and test-tool pitfalls

- **A SwiftUI row that type-checks in time on one compiler may not on the next** (R03-G09-10, 2026-12-22).
  Fractal Explorer's `BookmarksView.row` (one chained button with three accessibility actions, two swipe sets and a
  context menu, unchanged since UA-F07) failed the app's build-for-testing three times with "unable to type-check
  this expression in reasonable time", the last at load 2, so it was not load. It was split into `rowButton`,
  `rowContent`, three `@ViewBuilder` action lists and two small actions, the labels, identifiers and order
  unchanged; `FEBookmarkUITests` is the proof. A test run after a failed build-for-testing reuses the old
  products, so its green result is no evidence: read the build check's exit first.
- **A rule refusal is recorded with the engine's full code** (R03-G09-10). `.rejected(.rule(code: "x"))` appears in
  a scenario entry as `ActionRejection.rule(code: "x").code`, `action.rule.x`; a test core that compares with the
  short code sees every refusal as wrong. Build the expected text the same way the game does.
- **Validate a device definition in a scratch root first** (R02-G03-10, 2026-11-21). `check_device_rows.py --root`
  reads only the ledger, the game's scenario manifest, its device definition and the tasks of its nine earlier
  features, so a new definition was checked against a scratch copy of those while the regression chain ran on the real
  tree, then copied in and checked again (`device-rows-r02-g03`).
- **Pin constants from the witness, check them against the Core** (R02-G03-09, 2026-11-21). The agent writing Wave
  Knot Keeper's interface tests could not run code, so it read level 1's point count, allowance and solution from
  `docs/games/wave-knot-keeper/levels/001.witness.json`; an app unit test asserts the pinned values equal
  `WaveKnotKeeperExperienceCore.generated(number: 1)`, so a stale pin fails by name. The tests run as chunk `l3`
  (`release_check.py --only app-build-for-testing-ios27 app-ui-ios27-l3`).
- **Count a spec's list, do not trust its number** (R02-G03-08, 2026-11-21). The Wave Knot Keeper regression spec said
  "twelve kinds" of alteration but listed thirteen (a solution move's point and direction are two); the agent writing
  the test covered all thirteen and reported the mismatch, and the spec, plan, checklist and tasks were corrected before
  the gate. `python3 scripts/wave_knot_keeper_regression.py` runs the game's host and simulator regression in one go.
- **Edit saves so the expectation is independent** (R02-G03-07, 2026-11-21). Wave Knot Keeper's persistence tests
  edit a trace step by replacing it with a move the kernel itself refuses at that point (asserted in the test), so the
  expected drop is known without asking the reconciliation code under test; a random walk that happens to win a level
  opens the next one, so the tests do not cap the frontier.
- **The ProjectM baseline compares against its own noise floor** (R02-G06-02, 2026-11-21). `projectm-reference-ios26`
  failed once by 0.0001 (square preset within8 0.9695 against a required floor − 0.01 = 0.9696) in a gate that touched
  only game logic; the rerun passed at 0.9752 against 0.9675. The threshold is measured from three engine runs in the same
  process, so a near-miss on the simulator is run-to-run variance: rerun the chunk under a new check name
  (`reference-2-2`), keep the failed attempt in the evidence, and investigate only a repeated or larger miss. A second,
  larger miss came at R02-G12-04 (`projectm-reference-ios27`, within8 0.9685 against a floor of 0.979) while an
  outside device test run was using xcodebuild; the rerun passed. Check `pgrep -fl xcodebuild` before the reference
  chunks and rerun once; two misses in a row would be investigated.
- **Certify by a lower bound, not by enumeration** (R02-G06-02, 2026-11-21). Chrono Constellator's timelines (phases
  and holds) are too many to enumerate, so the solver proves its count with an argument (each edit moves one star) and a
  collision-free witness; the tests check it with an independent brute force kept small enough for 10 s (phase-only
  timelines everywhere, one added hold on small levels). Witness files are generated in a separate write run: the
  byte-compare and decode tests run in parallel, so a first run with the write flag fails until the files exist.
- **Agents stacked on one merged copy** (R02-G07-07, 2026-11-22). Amethyst Escape's persistence was written by four
  agents in sequence on one scratchpad package: traces and reconciliation, then the adapter (schema 3, replay) on top,
  then the persistence tests and the presenter against the finished adapter. The repository stayed free for the
  previous gate's evidence chain; the lead copied each task's files in and ran its named check in the repository. The
  panel and replay simulator tests passed on their first compile.
- **A fade meets a still frame** (R02-G07-06, 2026-11-22). Once the failed wedge's amber eased in over 0.15 s, an
  earlier simulator test that took its still frame at time 0 right after the failure found no amber: no time had
  passed. The test now renders a still at 0 s and checks one at 1 s. Any check of a drawn state change must give the
  presentation time to reach it.
- **A count bound that shrinks with progress** (R02-G07-05, 2026-11-22). A script test required more than 700 open
  gates to check; recording R02-G07-04 left exactly 700, so every later run failed. The script-tests check exited 1 and
  was ticked and recorded without its exit code being read; the bound now only guards against an empty loop, the check
  was re-run with `--reverify` (exit 0) and the task's evidence note says what happened. Read `exit=` on every `CHECK`
  line before ticking, and never tie a test to a number that progress changes.
- **Hints proved by a second search** (R02-G07-05, 2026-11-22). Amethyst Escape's hint is the first action of the
  solver's shortest escape from the current crystal. Its tests compare the shortest escape length on 200 seeded states
  with an independent breadth-first search written in the test on whole crystal values (no packed states), so a state
  that gets the "no escape" hint is proved to have none in the moves left, and following hints is replayed to a win on
  every state that has one. The agent also removed an array allocation from the solver's inner loop (same order, same
  digest), which made debug hints about three times faster.
- **A quoted command in a zsh loop is one word** (R02-G07-04, 2026-11-22). A post-record loop `for c in
  "planning_index.py build" …; do python3 scripts/$c; done` ran `python3 "scripts/planning_index.py build"`, a missing
  file, and printed exit 2 for the index build and the catalog check; the other steps passed, so the failure looked
  like a flaky check. Write each pipeline command out (or use `${=c}`), and read every exit code before pushing.
- **Two games, one tilt direction** (R02-G07-04, 2026-11-22). Amethyst Escape's gesture agent followed its brief
  (`pitch += dy`), the opposite of Chrono Constellator's orbit; the lead chose Chrono's direction so a two-finger drag
  tilts every round-two crystal and sky the same way, and the orbit test's expected values moved with it.
- **A score that counts undone work needs an inequality** (R02-G08-07, 2026-11-22). Faceted Forge's cuts made count
  undone cuts, but a replayable trace holds only the effective cuts, so reconciliation checks that the trace is no
  longer than the cuts made (and the stars match the cuts made) instead of equality; equality would drop every honest
  win with an undo. Old tests that compared whole results failed once results carried traces; compare the new fields
  explicitly. Spec edits were committed with `git commit -a` while the previous gate's code was uncommitted, which
  swept that code into a spec commit: add explicit paths while another gate's work is open.
- **Measure a light over its whole range** (R02-G08-06, 2026-11-22). Faceted Forge's glow plays at 0.7, wins at 1 and
  fails at 0.35; normalised to 0.35 … 1, the playing level sits just above the midpoint, so a sliver failure undone
  every frame crossed the midpoint in close pairs and the flicker measure counted 4 crossings a second although every
  fade lasted 0.45 s. The glow is a gain from 0, so its test samples it over 0 … 1, where crossings are at least
  0.386 s apart.
- **A bounded search is a hint budget** (R02-G08-05, 2026-11-22). Faceted Forge's hints rerun the certifying search
  from the current pieces; at a level's opening that can cost the whole 20,000-evaluation bound (about 2 s in a debug
  build, more when tests share cores), so the follow-the-hints test runs in 20 groups of 5 levels and the presenter
  computes a hint only when asked. Where a state has no plan, the test confirms it independently only when one or two
  cuts are missing (an exhaustive search of its own); larger gaps rely on the bound, and the text says "was found".
- **A redo is not a new step** (R02-G08-05, 2026-11-22). The adapter first advanced the tutorial on a redo, so cut,
  undo, redo moved it on without a second real cut; the progress agent's tests caught the mismatch with the step's
  rule, and only a new accepted cut advances it now.
- **Round with a snap on rational points** (R02-G08-04, 2026-11-22). Faceted Forge's rim tilt rounds n·c for the
  preview centre c, a rational point; in 112 of 500 seeded tilts the product was exactly x.5, so the Double rounding
  flipped with the last bit. The picker snaps to 1e-6 before rounding half away from zero, and the test counts halves.
- **An edge-on default hides a gesture** (R02-G08-04, 2026-11-22). The gesture agent found that the default preview
  plane (direction x) is seen edge-on from the authored camera, so a tap could only ever hit its rim; the seeded test
  produced 8 cuts in 500 scripts. The default became direction z, facing the camera.
- **Certify the known candidate, not the whole search** (R02-G08-03, 2026-11-22). Faceted Forge's scenario manifest
  opens 83 levels; generating them reran every rejected candidate's solver search (up to 20,000 cut evaluations each)
  and took about 12 s per test. The adapter now keeps each level's certified candidate index (the witness files'
  `skipped`) and certifies only that candidate, with the generator as fallback; a catalog test in 10 parallel groups
  pins the table against the witnesses. The manifest tests dropped to about 7 s.
- **A kernel scan meets presentation code** (R02-G08-03, 2026-11-22). Faceted Forge's invariant test forbids `Double`
  in every Core source; the renderer's snapshot, geometry, shaders, adapter and scenarios live in the Core too, so the
  first baseline run (with the uncommitted snapshot present) failed. The scan now lists the presentation sources it
  skips, and baselines run on the committed tree.
- **Agents in isolated copies, one merged retest** (R02-G07-03, 2026-11-22). Amethyst Escape's shader, geometry and
  adapter agents each worked in their own scratchpad package (only the Core and its tests, separate scratch paths), so
  the repository stayed free for the previous gate's evidence chain; the lead merged the three into one copy and ran all
  Amethyst tests together (120 tests) before copying the files in and running each named check in the repository. The
  scene's depth testing is off, so the geometry emits wedges back to front, and a test checks that order.
- **Search on packed integers** (R02-G07-02, 2026-11-22). Amethyst Escape's breadth-first solver first built a crystal
  value for every state it visited; in a debug build the catalog's witness check took 18.5 s over its five bands. The
  search now works on the packed integer state with the shell lists as bit masks (same rules, same digest and byte-equal
  witnesses), and the check takes 6.9 s. Measure a content test in the debug build before adding catalog cases.
- **Kernel files built in an isolated copy while an X gate runs** (R02-G07-01, 2026-11-22). Amethyst Escape's kernel
  and its four agent test files were written and tested in a scratchpad package that holds only the new Core, so the
  repository stayed unchanged under X-R02-G06's runs; the files were copied in after the record and retested by name.
  The crystal tests compare every move with an independent pocket-graph reference rebuilt from the offsets.
- **Closed form checked against a step-by-step reference** (R02-G06-01, 2026-11-21). Chrono Constellator computes a
  star's cell at any tick from one formula (start phase plus tick minus held ticks, modulo the loop length), so its
  timeline tests compare every tick of 500 seeded levels with a reference written in the test that moves each star one
  step per tick unless a hold covers it. The baselines of a new game's first feature run with the new files set aside
  (moved to the scratchpad and the committed `Package.swift` restored), so they measure the tree before the feature.
- **Chrono Constellator device rows** (R02-G06-10, 2026-11-22). `ChronoConstellatorDeviceRowsCheckTests` runs the same
  generic check on `docs/apps/chrono-constellator/device-rows.json` and on copies with a scenario removed, CR-D1's
  `pass` removed and T-R02G0609-011 uncovered; the release step is `device-rows-r02-g06` (specs 351–359 found from the
  game number).
- **Colorfall Canyons device rows** (R02-G05-10, 2026-11-21). `ColorfallCanyonsDeviceRowsCheckTests` runs the same
  generic check on `docs/apps/colorfall-canyons/device-rows.json` and on copies with a scenario removed, CC-D1's `pass`
  removed and T-R02G0509-011 uncovered; the release step is `device-rows-r02-g05` (specs 341–349 found from the game
  number). Two slips of this gate: a run-check command kept in a zsh variable ran nothing (zsh does not word-split), so
  confirm the `CHECK … exit=0` line before ticking; and `tick_task.py` commits the whole tree, so drafts of the next gate
  must be excluded or kept out of the repository while a gate records.
- **Hue Compass device rows** (R02-G04-10, 2026-11-21). `HueCompassDeviceRowsCheckTests` runs the generic device-row
  check on the real definition and on copies with a scenario removed, a row field removed and T-R02G0409-011 uncovered;
  the release step is `device-rows-r02-g04`. The check finds the earlier features from the game number alone
  (R02-G04 → specs 331–339), so a new game needs no change to it.
- **Interface tests: tap a stepper's buttons, not its centre** (R02-G05-09, 2026-11-21). The first two runs of the
  Colorfall Canyons interface tests failed with "not reached by scrolling the controls" on the cell and level pickers:
  a SwiftUI `Stepper` element can report itself not hittable while it is on screen, so the reveal loop dragged the
  controls 24 times without moving them. The helpers now skip scrolling when the stepper's Increment and Decrement
  buttons are already hittable, and the reveal loop stops once a drag no longer moves its target. The tests then took
  62, 76 and 47 s (chunk `n3`, key checked unique).
- **Interface tests: count the teardown, skip waits for present elements** (R02-G04-09, 2026-11-21). The Hue Compass
  interface tests first took 71, 93 and 97 s against the 90 s bound. The per-test time xcodebuild reports includes about
  24 s of app teardown after the last step, and every `waitFor` costs at least a second even for an element already on
  screen. Revealing the replay's Step button once and tapping the same element, and skipping the bounded wait when the
  element already exists, brought them to 64, 72 and 60 s. The chunk key `m3` was checked unique before use.
- **Chrono Constellator in the app** (R02-G06-09, 2026-11-22). Serial chunk `o3` holds `CRPlayUITests` and
  `CRReplayUITests` (54.7, 73.4 and 44.1 s on the iOS 27.2 phone); the key was checked unique before use. The level-1
  journey needs one Phase + press and Run, and its pinned values are checked against the Core by an app unit test.
- **Whole-catalog tests that do not re-solve** (R02-G08-02, 2026-11-22). Faceted Forge's witness decode re-runs the
  solver (about 0.5 s a level on a debug build), so the catalog tests read the stored files with the plain decoder
  (the level re-checked, the proof not re-run), fully re-verify one level per band, and compare the regenerated
  witnesses byte for byte in 20 groups of 5 levels (about 15 s in all, run in parallel).
- **Exact geometry checked against an independent reference** (R02-G08-01, 2026-11-22). Faceted Forge's piece tests
  rebuild every piece's corners by brute force over all plane triples and its volume by an origin-based fan, a
  different decomposition from the kernel's apex fan, after every cut of 500 fixtures; the kernel was again written in
  an isolated copy while an X gate ran and copied in after its record.
- **Amethyst Escape device rows** (R02-G07-10, 2026-11-22). `python3 scripts/check_device_rows.py --experience
  r02-g07.amethyst-escape` (release step `device-rows-r02-g07`) checks the definition against the scenario manifest,
  the ledger's DEV rows and the open {device} tasks of features 361 … 369; `AmethystEscapeDeviceRowsCheckTests` in
  `test_scripts.py` proves it fails by name on a removed scenario, a missing field and an uncovered task.
- **Amethyst Escape in the app** (R02-G07-09, 2026-11-22). Serial chunk `p3` holds `AEPlayUITests` and
  `AEReplayUITests` (54.9, 75.2 and 58.3 s on the iOS 27.2 phone); the key was checked unique before use. New UI test
  files reach the test target only after `xcodegen generate`: the first run without it built and ran 0 tests, which the
  enumeration guard caught (0/3 declared tests). The level-1 journey is one Turn − and two Advances, and its pinned
  values are checked against the Core by an app unit test.
- **New presentation sources join the kernel scan's skip list** (R02-G10-04, 2026-11-23). A round-two game's invariant
  test scans every Core file not in its `presentationSources` set for kernel purity (no Double, only kernel imports).
  Backwards Aurora's picker and gesture controller use Doubles and pointer events, so both parallel agents found INV-01
  and INV-10 failing in their copies; the shared test file is the lead's, so the lead added the picker, the freeze
  preview and the controller to the set in one edit before retesting. Name every new presentation file in the task that
  creates it.
- **A new Core enum case can break only the iOS build** (R02-G11-07, 2026-11-23). Adding `replay(level:)` to Echo
  Cartographer's mode passed every host test, but the experience target's panel switches over the mode for its button
  values, and the host run never compiles the iOS-only experience targets. Land the experience's switch in the same task
  or run the simulator suite before ticking the Core task, so a host-green commit cannot leave the app unbuildable.
- **Eased lights need moving frame times in stills** (R02-G11-06, 2026-11-23). Once Echo Cartographer's won brightening
  eased in over presentation time, an earlier render test that took two stills at the default time 0 saw no change:
  the lights step by the frame time, so the fade never advanced. Take the "after" still at a later time (10 s, past every
  ring, flare and fade), and compare refusal messages with the feedback plan's words (`refusalText(code:)`) rather than
  the raw code once the panel speaks refusals in words.
- **Agents can start before the gate's baselines** (R02-G11-05, 2026-11-23). Echo Cartographer's hint and progress
  agents worked in isolated package copies while the previous gate's evidence chain ran, and the lead built the adapter
  in a third copy that combined their files; the baselines were then taken on the untouched tree, and each result was
  copied in and retested one task at a time. Name the copies per gate and agent (`iso405B`, `iso405C`, `iso405L`) so
  no two writers share one.
- **A cancelled CI run can be a job limit, not a push** (R02-G11-04, 2026-11-23). Five `ci` runs in a row ended
  "cancelled" with no later push: `host-tests` reached its 30-minute limit while the round-two package's tests were
  still running (build about 6 minutes, tests past 17 minutes on a runner; Swift Testing's output arrives in late chunks,
  so the step looked silent for minutes). The round-two host tests and their regressions moved to their own job,
  `round02-host-tests`, with 60 minutes. When a run is cancelled, read `gh run view <id> --json jobs` for the job that
  hit its limit before assuming a push cancelled it.
- **The round-two host job split in two halves** (R02-G20-03, 2026-11-27). With 19 games the round-two package's host
  tests took 54 minutes on a runner and the regression steps pushed `round02-host-tests` past its 60 minutes (run
  45931217289, cancelled on the last regression step, no failing test). The job is now a matrix of two halves (`a`: the
  games of R02-G01 … G10; `b`: R02-G11 … G20), each building the package once and running its games' filter and their
  named regression steps. A new game's name joins half `b`'s filter.
- **The round-two host job split in three** (R03-G09-01, 2026-12-11). Half `b` (15 games) ran 51 to 55 minutes on a
  runner and was cut at its 60 minutes once (run 48763449861, no failing test). Its last seven games (Microscopic
  Aurora … Starlight Surveyors) and their regression steps moved to a third group `c`; round two is complete, so no
  game joins these filters again.
- **Overloads on enums that share case names can recurse** (R02-G11-04, 2026-11-23). Echo Cartographer's gesture
  action and kernel action both have `.claim(x, y)`; a test helper `adapterAction(_:)` overloaded on both resolved
  `adapterAction(.claim(x, y))` to the gesture overload, which called itself, and the run crashed with a stack overflow
  (signal 10) instead of failing. Name the enum explicitly (`EchoCartographerAction.claim(x, y)`) whenever two enums in
  scope share case names. The same feature's wiring test expected a marker press to start as a marker drag; the
  controller starts every press as a cell press and decides the drag after 16 points, so the agent's assumption was
  checked on the first simulator run and the expectation moved to after the movement.
- **CI's Xcode 26.6 type-checks some panel expressions much more slowly** (R02-G10-09, 2026-11-23). The R02-G10-07
  record's CI app build failed on `NocturneGardenControls.swift` (the Plant button's seven-part `+` concatenation and
  its four-element `Double(…)` array inside the view builder: "unable to type-check this expression in reasonable
  time"), although the local Xcode 27 build reports nothing above 60 ms with `-warn-long-expression-type-checking`.
  Keep string joins and action arrays of a panel in small `static func` helpers, never inline in a SwiftUI body.
- **Backwards Aurora interface journeys** (R02-G10-09, 2026-11-23). `BAPlayUITests` and `BAReplayUITests` run as the
  serial chunk `s3` (`python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-s3`, about 260 s
  with the build); they play level 1's certified reversals (samples 3 to 4, then 8 to 11) with the start and end
  steppers. The pinned literals in `BA` are checked against the Core by `testBackwardsAuroraLevelOneEqualsTheCore` in
  the app unit tests, and the chunk key was checked unused in `scripts/release_check.py` before it was named.
- **Backwards Aurora regression net** (R02-G10-08, 2026-11-23). `python3 scripts/backwards_aurora_regression.py` runs
  the solver regression and golden digests on the host, then the golden-frame and memory classes on sim-27.2 with
  `TEST_RUNNER_BACKWARDS_AURORA_MEMORY_ISOLATED=1`; regenerate the pinned frames only on purpose with
  `BACKWARDS_AURORA_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 --filter
  BackwardsAuroraRegressionGoldenTests`. Agents that write files while an evidence chain runs write them to a scratch
  folder for the lead to copy in, so the chain tests the tree it started with.
- **Script test classes go above the `__main__` block** (R02-G11-09, 2026-11-23). `scripts/test_scripts.py` ends
  with `if __name__ == "__main__":`; a class appended after it (feature 408's `EchoCartographerRegressionTests`) is
  found by `python3 -m unittest` but never run by `python3 scripts/test_scripts.py`, the `script-tests` check (669
  instead of 674 tests). Insert new classes before that block and compare the "Ran N tests" count with the last run.
- **A new UI test folder needs `xcodegen generate` first** (R02-G11-09, 2026-11-23). `VisualCore.xcodeproj` is
  generated and not tracked; `release_check.py` regenerates it only when it is missing, so after adding
  `Apps/VisualCore/Tests/UI/EchoCartographer/` the first `app-ui-ios27-t3` run built the old project and executed 0
  tests ("NOT RUN or not passed", the enumeration guard failed). Run `xcodegen generate --spec project.yml` after adding
  or removing app source or test files, then the check.
- **Voxel Origami interface journeys** (R02-G15-09, 2026-11-24). `VOPlayUITests` and `VOReplayUITests` run as the
  serial chunk `x3` (`python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-x3`); level 1's
  certified plan is two turns of hinge 4, so the play first brings the chosen hinge to 4 with Hinge + or Hinge −
  (reading the hinge from the `hinge` text, falling back to the hinge controls' value; choosing spends no action), then
  taps Turn − twice, a press counting only when the actions-left count of the `actions` text moves. The pinned
  literals in `VO` are checked against the Core by `testVoxelOrigamiLevelOnePinsInVOEqualTheCore`. Measured on
  2026-11-24: win 59 s, relaunch 112 s (two launches), replay 59 s; every test passed on its first run, since the
  agents read the panel source for the identifiers and values instead of guessing them.
- **Moonlit Mechanism interface journeys** (R02-G14-09, 2026-11-24). `MMPlayUITests` and `MMReplayUITests` run as
  the serial chunk `w3` (`python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-w3`); level 1
  needs no gear choice, so the play taps Turn + and Lamp − (a press counts only when the actions-left count of the
  `actions` text moves), then Run. The run spends an action too, so the win ends at 6 of 9 actions left and the replay
  has three steps. The pinned literals in `MM` are checked against the Core by
  `testMoonlitMechanismLevelOnePinsInMMEqualTheCore`. Measured on 2026-11-24: win 58 s, relaunch 122 s (two launches),
  replay 57 s. Never add a file to the tree while a baseline runs: `swift test` plans the build from the files present
  when it starts, and a file moved away mid-run fails the build ("Build input file cannot be found"), which happened
  to R02-G14-09's first baseline-round02.
- **Acoustic Constellator interface journeys** (R02-G13-09, 2026-11-24). `ACNPlayUITests` and `ACNReplayUITests` run
  as the serial chunk `v3` (`python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-v3`);
  level 1 opens with its certified pair already chosen, so the play steps the star and partner steppers only when a
  value differs (a press counts only when the value moves), then taps Link and Listen. The namespace is `ACN` because
  `AC` is Ambient Clock's: grep the UI test folder before naming a namespace. The pinned literals in `ACN` are checked
  against the Core by `testAcousticConstellatorLevelOnePinsInACNEqualTheCore`. Measured on 2026-11-24: win 66 s,
  relaunch 100 s (two launches), replay 53 s.
- **Harmonic Bridges interface journeys** (R02-G12-09, 2026-11-23). `HBPlayUITests` and `HBReplayUITests` run as
  the serial chunk `u3` (`python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-u3`); they
  play level 1's certified actions (string 0 from peg 11 to peg 12, Tune, Test) with the peg stepper, counting a press
  only when the value moves. The pinned literals in `HB` are checked against the Core by
  `testHarmonicBridgesLevelOnePinsInHBEqualTheCore`. The release-check summary log does not list the app's unit test
  names: read the per-step log under `.autonomy/logs/app-tests/` for "Test Case … passed".
- **Echo Cartographer interface journeys** (R02-G11-09, 2026-11-23). `ECGPlayUITests` and `ECGReplayUITests` run as
  the serial chunk `t3` (`python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-t3`); they
  play level 1's certified actions (pulses from column 0, row 3 and column 0, row 2, then a claim at column 1, row 2)
  with the column and row steppers. The pinned literals in `ECG` are checked against the Core by
  `testEchoCartographerLevelOnePinsInECGEqualTheCore` in the app unit tests; `EC` was taken (Effects Composer), and the
  chunk key was checked unused in `scripts/release_check.py` before it was named.
- **Harmonic Bridges regression net** (R02-G12-08, 2026-11-23). `python3 scripts/harmonic_bridges_regression.py` runs
  the solver regression and golden digests on the host, then the golden-frame and memory classes on sim-27.2 with
  `TEST_RUNNER_HARMONIC_BRIDGES_MEMORY_ISOLATED=1` (measured growth 0.55 MB over 12 cycles); regenerate the pinned
  frames only on purpose with `HARMONIC_BRIDGES_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02
  --filter HarmonicBridgesRegressionGoldenTests`. Baselines run before any new package file lands: park a new test
  file outside the tree while `baseline-round02` runs, so the baseline is the committed tree.
- **Echo Cartographer regression net** (R02-G11-08, 2026-11-23). `python3 scripts/echo_cartographer_regression.py` runs
  the solver regression and golden digests on the host, then the golden-frame and memory classes on sim-27.2 with
  `TEST_RUNNER_ECHO_CARTOGRAPHER_MEMORY_ISOLATED=1` (measured growth 0.86 MB over 12 cycles); regenerate the pinned
  frames only on purpose with `ECHO_CARTOGRAPHER_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02
  --filter EchoCartographerRegressionGoldenTests`. A host suite's build is cached after the first filtered run, so a
  check of a few seconds still ran its tests: read "Test run with N tests" in the log, not the time.
- **No `+` inside an `#expect` comment** (R02-G10-08, 2026-11-23). A message built as `"…" + "…"` in the second
  argument of `#expect` does not compile (the macro wants a `Comment`, and the concatenation is inferred as `String`);
  build the text in a `let` first and pass `"\(note)"`. The simulator build caught it on the first run (sim-27 exit 65).
- **Stage a shared file with the task it belongs to** (R02-G10-07, 2026-11-23). Agent A's new replay mode made the
  feedback plan's `modeName` switch non-exhaustive, so its copy carried a one-line fix in a lead-owned file, and its
  regenerated scenario manifest already held the new digests. The lead committed that line and a manifest regenerated
  for the T-002 tree with T-002, and the adapter's own feedback and manifest changes with T-003, so each commit builds
  and passes on its own; the iOS panel's and presenter's mode switches gained the new case in the same commit as the
  adapter.
- **Fade lights through uniforms when the mesh has no free channel** (R02-G10-06, 2026-11-23). Backwards Aurora's tear
  cross and preview ribbon carry their material code and timeline coordinate in the uv stream, leaving nothing for a
  shade, so their eased lights became two aurora uniforms (`u_tearLight`, `u_previewLight`) instead of geometry; a fade
  then rebuilds no mesh. The shader-source test's uniform list and vec4 slot count (9 → 11) changed with it. Frame
  checks that compare a state change (the won lift) now draw the later frame 1 s on, after the 0.15 s fade.
- **A bounded hint search can say "stuck" on a winnable state** (R02-G10-05, 2026-11-23). Backwards Aurora's hints use
  the certification's search with its 20,000-reversal bound; 24 of 200 seeded mid-play states found no plan within it,
  and a diagnostic run with a 2,000,000 bound found wins for 18 of them. The spec defines "can still win" as "a plan is
  found", so the hint test asserts the stuck text for those states and counts them instead of treating them as failures.
  Sample failures across the difficulty bands, not consecutive levels: random reversals almost never tear the easy
  levels' breaking limits, so a 500-failure sample drawn from levels 1 … 40 had no tears at all.
- **Keep frame-check points clear of additive glow** (R02-G10-03, 2026-11-22). Backwards Aurora's frame checks look
  for the lilac ghost trail at target points whose height differs from the wave's; at a gap of 8 units (0.075 world)
  the tier-0 glow shells, which reach 0.07 from the ribbon and are added over everything, tinted one ghost pixel on
  level 81 (green above red). Raising the gap to 12 units (0.1125) cleared it. Sum every additive layer's reach, the
  marker's half height and the pixel search radius before choosing such a gap.
- **Simulate a generator's filters before writing them down** (R02-G10-02, 2026-11-22). Backwards Aurora's first
  generator (one placement of k sections per candidate) certified only 59 of the 100 levels: in bands 3 … 5 nearly every
  candidate failed to fit its sections or broke a seam filter. A ten-line statistical simulation of the draws showed
  which filter dominated and how often each band passed (band 5: 0.4 % per candidate); drawing section lengths within
  what still fits, a gentler target and up to 16 placements per candidate raised band 5 to about 5 % per candidate (all
  256 failing ≈ 2·10⁻⁶), and all 100 levels now generate in under half a second. The seam-count proof (β = 4k) was kept
  unchanged.
- **Seam bends against a whole-wave recomputation** (R02-G10-01, 2026-11-22). Backwards Aurora's tear rule looks only
  at the bends at a reversal's seam positions; the wave tests compare every bend before and after 1 500 seeded
  reversals (three on each of 500 waves) and prove that the others are unchanged or carried along in reverse order. The
  first draft asserted that bends inside the section keep their positions, which is false (they move): state such
  locality claims as "only these can take new values" and test exactly that.
- **Exact cells against an independent ray cast** (R02-G09-01, 2026-11-22). Nocturne Garden's shadow cells are decided by
  an integer winding number on doubled coordinates with boundary centres counted inside; the bloom tests check every
  cell of the whole bed (not only the bounding box) against a separate even-odd ray cast on exact rationals with its own
  on-segment test, and the boundary deviation against an all-pairs brute force. A timing baseline taken right after the
  round-two suite failed under a load average of 13 and passed when rerun: run timing baselines on a quiet machine.
- **A schema change re-pins every winning scenario** (R02-G09-07, 2026-11-22). Nocturne Garden's results gained traces,
  so the digest of every scenario that wins changed and `scenario-manifest.json` was regenerated with
  `UPDATE_SCENARIO_MANIFEST=1`; equality checks on stored results became field checks (moves made, stars, verified,
  a non-empty trace), and the newer-schema refusal test moved to schema 4.
- **A frame test waits for a fade** (R02-G09-06, 2026-11-22). Once Nocturne Garden's leak crosses fade in over 0.15 s,
  a still drawn at the same presentation time as the failure showed no crosses, and the render test failed. Draw the
  still at a later time (1 s) and assert the eased level reached its target before checking pixels. A test with a
  literal array of fractions (`[1, 9.0 / 8, 5.0 / 4, 4.0 / 3]`) inside `#expect` did not type-check in reasonable time;
  bind typed constants first.
- **Hints are tested from the opening and from seeded states** (R02-G09-05, 2026-11-22). Nocturne Garden's hint search
  starts at the current blooms and sun; the host tests follow exact hints from the opening of all 100 levels (they must
  reproduce the certified move count) and from 200 seeded reachable states, and explain 500 seeded failures. The
  presenter computes the three hint levels off the main actor and caches them per play, so a simulator test awaits the
  search task before reading the panel.
- **A panel win test should also count the moves** (R02-G09-04, 2026-11-22). Nocturne Garden's first panel had
  single-step Sun − and +: the panel still won all 100 levels, but certified solutions that move the sun by two or three
  elevations cost up to two extra moves on 35 levels, so a player without gestures could not reach the smallest move
  count. The panel win test now also asserts that each level is won in exactly its certified move count, and the panel
  gained a sun picker with "Set sun". Gesture baselines were again taken with the feature's work held aside.
- **Frame checks skip what stands in front** (R02-G09-03, 2026-11-22). Nocturne Garden's blooms stand in front of the
  mist bed, so a bloom's head and stem can hide shadow, target or forbidden cells behind it. The CPU reference gives each
  bloom's pixel box (`NocturneGardenSceneGeometry.bloomPixelBox`), and the simulator frame checks sample only cell
  centres outside every box. The shadow drawn is the kernel's own mask (one quad per cell), never a GPU shadow, so the
  frame checks and the verdict name the same cells. The scenario manifest's neutral moves (a plant that keeps the play
  going, sun moves on an empty bed for the budget-out fixture) are derived by playing them on a core, as Faceted Forge's
  neutral cuts are.
- **Baselines on the committed tree; tokens the scans match** (R02-G09-02, 2026-11-22). The feature's first code was
  written while the previous gate's chain ran, so its baselines were taken with that work held aside (`git stash push -u
  -- <paths>`, then `git stash pop`), keeping the baseline a measure of the tree before the feature. A kernel test's list
  of forbidden imports spelled out `import MetalKit`, which the compliance scan (`check_compliance.py`, run by the script
  tests' audit) reads as a direct Metal renderer: a test that names forbidden tokens must not contain the scan's own
  patterns (`import Metal` alone covers the kit by prefix). Nocturne Garden's catalog check recomputes the lower bound
  of two levels per band by brute force over every plant with the kernel's bloom cells, independent of the solver's
  shifted stamps.
- **Split the X-gate round-two package run** (X-R02-G08, 2026-11-22). The X gate's `host` check (the whole
  `ExperiencesRound02-Package` on the iOS 27.2 simulator) took 368, 390, 417 and then 553 s at X-R02-G05 … G08: past
  the 540 s per-command rule, and `xcodebuild_package.py` has no timeout of its own, so a hang there would not be cut
  off. Nothing hung, but from X-R02-G09 on the run is split into chunks of whole test bundles with `--only-testing`
  (`host-1`, `host-2`), and every attestation's `elapsed_seconds` is read after a check: anything above about 450 s is
  split before the next gate. The one failed attempt of that gate (sim26) came from an outside
  `simctl shutdown all && simctl erase all`, not from the code.
- **Harmonic Bridges persistence and replay** (R02-G12-07, 2026-11-23). Host: all 100 witnesses verify as traces and
  every kind of edit is dropped and counted (`HarmonicBridgesReconciliationTests`); 500 seeded round trips, 100 schema-1
  and schema-2 migrations and 200 seeded edited saves (`HarmonicBridgesPersistenceTests`); simulator:
  `HarmonicBridgesReplayTests`. The persistence tests were written against the adapter's mirrored API while the adapter
  was drafted in parallel, and compiled first time once both met in one copy.
- **Harmonic Bridges polish and accessibility** (R02-G12-06, 2026-11-23). Host: feedback plans through the real adapter
  (every refusal code bare and with the engine's prefix), the lights' fades and flicker measure over seven adversarial
  patterns, and the audition and ambient recipes (`swift test --package-path Packages/ExperiencesRound02 --filter
  HarmonicBridges`); simulator: `HarmonicBridgesAccessibilityTests`. The won lift reached the bridges through a
  per-vertex flag, which a fade cannot reach; a uniform scales it instead.
- **Harmonic Bridges teaching and progression** (R02-G12-05, 2026-11-23). Host: exact hints from every opening win all
  100 levels in the witness's action count, 200 seeded states' hints are accepted and win, 500 seeded failures are
  explained with independently computed numbers, and the progress, daily (× 83, 2026–2036) and schema 1 → 2 rules
  (`swift test --package-path Packages/ExperiencesRound02 --filter HarmonicBridges`); simulator:
  `HarmonicBridgesTeachingTests`. Once `level.next` needs an open level, scenario and identity tests that called it on
  a fresh level must win first; the digest then includes progress, so expected digests move with it. The gate's
  first script-tests run failed only because a convergence run-check and its tick wrote `.autonomy/migration/` while
  the script tests ran (their ledger-tree guard, FR-U00-038); nothing writes there during script-tests.
- **Harmonic Bridges gestures** (R02-G12-04, 2026-11-23). Host: the picker against an independent projection (500
  seeded points × 3 sizes × 3 orbits), 500 seeded gesture scripts applied through the adapter, and all 100 levels won
  through the panel model (`swift test --package-path Packages/ExperiencesRound02 --filter HarmonicBridges`);
  simulator: `HarmonicBridgesGestureWiringTests`. Strings that overlap on one row of islands are exactly equidistant
  from a touch, and floating-point rounding then picked either one; the picker and its independent oracle both keep the
  lower index within 1e-6 points. The recorded checks of a gate cannot start before the previous gate is recorded
  (`run-check` refuses: "not ready"), so a gate's baselines wait for that record even when its agents start earlier. The
  wiring test also found that the panel had shown every kernel refusal as "not available": the engine reports a core's
  refusal as `action.rule.<code>`, and the words table matched only bare codes; assert the refusal's words, not only
  its code.
- **Harmonic Bridges renderer** (R02-G12-03, 2026-11-23). Host: the shader-source, geometry, adapter, purity and
  scenario tests (`swift test --package-path Packages/ExperiencesRound02 --filter HarmonicBridges`); simulator:
  `HarmonicBridgesExperienceTests` (frames against the CPU reference at three tiers on five levels, fallback, resize,
  Reduce Motion, a broken crossing, a won level). The shader and geometry agents first wrote two incompatible vertex
  streams (a uniform array of waves against per-vertex packed modes); the lead kept one contract and had the other agent
  rewrite to it. Fix the stream contract (attribute by attribute) in the brief before shaders and geometry are written in
  parallel.
- **Echo Cartographer renderer** (R02-G11-03, 2026-11-23). Host: the shader-source, geometry, adapter, purity and
  scenario tests (`swift test --package-path Packages/ExperiencesRound02 --filter EchoCartographer`); simulator:
  `EchoCartographerExperienceTests` (frames against the CPU reference at three tiers, fallback, resize, Reduce Motion,
  an energy failure). The shared `ShaderMeshRenderer` allows depth testing only with a depth buffer, which the offscreen
  and host framebuffers may lack, so a 3D chamber is drawn depth-off in painter's order (flat layers, then solids back to
  front, each row from the outside in) and the geometry tests check the order and the outward winding. glslangValidator
  is not installed here; GLSL compiles are proven by the simulator run.
- **Echo Cartographer content pipeline** (R02-G11-02, 2026-11-23). `swift test --package-path Packages/ExperiencesRound02
  --filter EchoCartographer` (86 tests, about 7 s): all 100 levels generated and certified, witness files compared byte
  for byte in 20 groups (regenerate only with `ECHO_CARTOGRAPHER_WRITE_WITNESSES=1`), the pinned digest, and a brute
  force over every beacon subset on the two smallest regions of each band. The band filters (pulse ranges, sizes,
  beacons) were measured with a short Python prototype of the greedy solver before the clarification was written, as
  R02-G10-02 taught; every entry then generated on the first Swift run.
- **Harmonic Bridges content pipeline** (R02-G12-02, 2026-11-23). `swift test --package-path Packages/ExperiencesRound02
  --filter HarmonicBridges`: the solver's minimum against an independent brute force over every peg (no pattern pruning)
  on 120 fixtures and band 1–3 candidates; an independent re-draw of 200 generator candidates; the 100 witness files
  byte for byte (regenerate only with `HARMONIC_BRIDGES_WRITE_WITNESSES=1`). A random generator left most candidates
  unsolvable in a Python prototype; the constructive one (a path whose strings can be bridges, k of them scrambled)
  reached each band's range in 37 … 60 of 60, so prototype the generator before writing ranges into the spec.
- **Moonlit Mechanism regression net** (R02-G14-08, 2026-11-24). `python3 scripts/moonlit_mechanism_regression.py`
  runs the host filter `MoonlitMechanismRegression` (solver regression, golden descriptions) and the simulator classes
  `MoonlitMechanismRegressionGoldenFrameTests` and `MoonlitMechanismRegressionMemoryTests` with the memory isolation
  variable, printing one summary; CI runs the host part as its own named step. Regenerate the golden file only on
  purpose: `MOONLIT_MECHANISM_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 --filter
  MoonlitMechanismRegressionGolden`. The witness's `smallerVectors` is the sum of the vector counts over norms 0 … the
  counterexample's norm, while the counterexample's `vectors` is the count at that norm alone; the spec first said they
  were equal, and the solver test (written against the witness data) found it. Check such definitions against one
  witness file before writing them into a spec.
- **Acoustic Constellator regression net** (R02-G13-08, 2026-11-24). `python3 scripts/acoustic_constellator_regression.py`
  runs the host filter `AcousticConstellatorRegression` (solver regression, golden descriptions) and the simulator
  classes `AcousticConstellatorRegressionGoldenFrameTests` and `AcousticConstellatorRegressionMemoryTests` with the
  memory isolation variable, printing one summary; CI runs the host part as its own named step. Regenerate the golden
  file only on purpose: `ACOUSTIC_CONSTELLATOR_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02
  --filter AcousticConstellatorRegressionGolden`. The solver test compares the plan's total `smallerSets` with the
  witness's difficulty and the counterexample's `sets` with the recount at the last smaller size — the two are not the
  same number.
- **Acoustic Constellator persistence and replay** (R02-G13-07, 2026-11-24). Host: reconciliation of all 100 witness
  traces and of tampered results, 500 round trips, schema 1 and 2 migrations, 200 reconciled saves, replay rules and
  the restored-replay check (`swift test --package-path Packages/ExperiencesRound02 --filter
  AcousticConstellatorCoreTests`); simulator: `AcousticConstellatorReplayTests`. The persistence tests were written
  against the contract while the adapter was being changed in parallel and passed unchanged once it landed; a change
  of the progress encoding moves the scenario manifest's final digests, so the manifest is regenerated in the same
  commit.
- **Acoustic Constellator polish and accessibility** (R02-G13-06, 2026-11-23). Host: feedback plans word for word on
  real cores, the lights' fade rules over seven flicker patterns, the recipes' purity and loop lengths, the won-light
  uniform and the fallback won level (`swift test --package-path Packages/ExperiencesRound02 --filter
  AcousticConstellatorCoreTests`); simulator: `AcousticConstellatorAccessibilityTests`. The wiring was split across two
  agents working at once — one on the Core (shader uniform, fallback colours), one on the experience — with the shared
  names fixed in both briefs; the scene compiled against the Core on the first build.
- **Acoustic Constellator teaching and progression** (R02-G13-05, 2026-11-23). Host: exact hints win all 100 levels
  at the witness's action count, 200 seeded states and 500 seeded failures, the catalog's byte-for-byte witness
  regeneration after the solver gained `plan(_:links:phases:)`, progress, stars, 4,018 daily dates and the schema 1 → 2
  migration (`swift test --package-path Packages/ExperiencesRound02 --filter AcousticConstellatorCoreTests`); simulator:
  `AcousticConstellatorTeachingTests`. Lessons: planning from the current state through a derived level would have hit
  the level's six-fixed-link limit, so the hint search takes links and phases directly; and an agent stopped by a network
  error resumes with its context through a message, without starting over.
- **Acoustic Constellator touch controls** (R02-G13-04, 2026-11-23). Host: the picker (500 seeded points at 3 sizes
  and 3 orbits against an independent pick), the orbit framing and star order, the gesture controller (500 seeded
  scripts applied through the adapter) and the panel win over all 100 levels (`swift test --package-path
  Packages/ExperiencesRound02 --filter 'AcousticConstellatorPicker|AcousticConstellatorGestureController|AcousticConstellatorPanelWin'`);
  simulator: `AcousticConstellatorGestureWiringTests` through the presenter's pointer entry. The gesture agent wrote
  against a stub of the picker contract while the picker agent wrote the real one; because its tests computed their
  expectations from public geometry only, they passed unchanged when the lead swapped in the real picker. Fix the
  contract first and keep each agent's tests independent of the other's internals.
- **Acoustic Constellator renderer** (R02-G13-03, 2026-11-23). Host: the shader-source, geometry, adapter, purity and
  scenario tests (`swift test --package-path Packages/ExperiencesRound02 --filter AcousticConstellator`); simulator:
  `AcousticConstellatorExperienceTests` (frames against the CPU reference at three tiers on five levels, fallback,
  resize, memory warning, Reduce Motion, a missing pair and a snapped link outlined, a won level). This time the brief
  fixed the vertex contract before the shader and geometry agents started, and they agreed. Two problems showed up only
  when the pieces were joined: the shared `ShaderProgram` has no vec4-array setter, so `uniform vec4 u_phases[2]` became
  two vec4 uniforms; and the presenter agent appended the progress to the status line while the test agent expected the
  plain stage. Check a shader's uniform types against the `ShaderProgram` setters when the shader is written, and give
  the presenter and test agents the same text for every status line.
- **Acoustic Constellator content pipeline** (R02-G13-02, 2026-11-23). The catalog tests regenerate the 100 levels
  (about 6 s in a debug build) in 20 groups of 5 and compare the witness files byte for byte; regenerate them only on
  purpose with `ACOUSTIC_CONSTELLATOR_WRITE_WITNESSES=1 swift test --package-path Packages/ExperiencesRound02 --filter
  AcousticConstellatorCatalogTests` (the tests that read the stored files fail on that first run, before the files
  exist; run again without the variable). The independent brute force covers every play action in bands 1 … 3 and the
  pruned options in bands 4 and 5, where every play action at size 5 (about 650,000 listens) would not fit 10 s.
- **Moonlit Mechanism persistence and replay** (R02-G14-07, 2026-11-24). Host: `MoonlitMechanismReconciliationTests`
  (every certified witness verifies as a trace; each kind of edit dropped and counted), `MoonlitMechanismReplayCoreTests`
  (migrations, reconciliation on restore, replay rules and codes, a mid-way replay restored, altered replays damaged, the
  sound setting), `MoonlitMechanismPersistenceTests` (500 round trips, 100 schema-1 and 100 schema-2 migrations, 200
  reconciled saves); simulator: `MoonlitMechanismReplayTests` (7 tests through the action port). Two lessons. Adding a
  case to a Core enum (`MoonlitMechanismMode.replay`) breaks exhaustive switches in the experience target, which the
  slim isolated copy cannot see; an agent's report named the two switches, and the lead fixed them on landing. And
  when stored results gain fields (`trace`, `verified`), the digest's progress JSON changes, so the committed scenario
  manifest must be regenerated in the same task.
- **Moonlit Mechanism polish and accessibility** (R02-G14-06, 2026-11-24). Host: `MoonlitMechanismFeedbackPlanTests`
  (texts, kinds and haptics exactly, a gear drag planned once), `MoonlitMechanismLightsTests` (seven adversarial flicker
  patterns at 1/60 s, at most 3 half-range crossings per second, every half-range fade at least 0.4 s under Reduce
  Flashing), `MoonlitMechanismSoundRecipeTests`; simulator: `MoonlitMechanismAccessibilityTests` (10 tests with a
  recording feedback sink and fake loop and voice players). Three lessons. Fades must ease by the frame clock: under
  Reduce Motion the presentation time is held at 0, so a fade eased by it would never finish (found at the checklist
  step). When a renderer's won look starts to fade, a test that draws the won frame at the same instant sees it
  unlit; draw it later (here 10 s). And a blanket text replacement of `HStack(spacing: 12) {` with a `row {` helper also
  rewrote the helper's own body into a self-call, which SwiftUI reports as an opaque type defined in terms of itself.
- **Moonlit Mechanism teaching and progression** (R02-G14-05, 2026-11-24). Host: `MoonlitMechanismHintsTests` (exact
  hints win all 100 levels in ten groups, 200 seeded states, 500 seeded failures explained), `MoonlitMechanismProgressTests`
  (tutorial steps on the witnesses of levels 1 … 3, stars, frontier, every daily date 2026 … 2036),
  `MoonlitMechanismProgressionCoreTests` (the adapter's new controls, modes, schema 2 and migration); simulator:
  `MoonlitMechanismTeachingTests` (8 tests, the panel's tutorial, hints, explanation, goal and modes). Two lessons. The
  checklist step checked the tutorial against the witness files and found levels 2 and 3 solved without a turn, so the
  first step now advances on any change, not only a turn; check teaching rules against the certified witnesses before
  writing them down. And when the `level.next` rule changes, the integration acceptance rows must first win their
  level so the next one is open (the manifest is then regenerated with `UPDATE_SCENARIO_MANIFEST=1`).
- **Moonlit Mechanism touch controls** (R02-G14-04, 2026-11-24). Host: `MoonlitMechanismPickerTests` (500 seeded
  points per level, size and orbit against an independent pick written in the test), `MoonlitMechanismGestureControllerTests`
  (500 seeded scripts against an independent arbitration, every action applied through the adapter, angle wrap, the
  centre dead zone, the cap at the actions left), `MoonlitMechanismPanelWinTests` (all 100 levels through the panel in
  ten groups, under 0.3 s); simulator: `MoonlitMechanismGestureWiringTests` (10 tests through the pointer entry). Two
  lessons. A wiring-test agent may keep editing after the lead copies its file, so a simulator check is recorded only on
  the agent's final copy (here `sim-27-2`; `sim-27` ran on a draft). And the controller signals the driver's double tap
  with a one-event flag (`refusedDriverReseat`) rather than a new action case, which kept the fixed contract intact.
- **Moonlit Mechanism renderer** (R02-G14-03, 2026-11-24). Host: the shader-source, geometry, adapter, purity and
  scenario tests (`swift test --package-path Packages/ExperiencesRound02 --filter MoonlitMechanism`); simulator:
  `MoonlitMechanismExperienceTests` (23 tests, about 4 s: frames against the CPU reference at three tiers on five
  levels, tier positions, probes, fallback, resize and zero size, memory warning, Reduce Motion and Reduce Flashing, a
  jam, a forbidden shadow and a failing key frame outlined, a won wall). Three lessons. A Core test target is also built
  for iOS by the package scheme, so a test that uses `Process` needs `#if os(macOS)`. The offscreen host calls
  `resize` before every still, so a scene that drops its meshes on every resize rebuilds each frame; drop them only
  when the aspect changes. And sample points chosen "6 px from any other element" found none on levels where gears sit
  over the shadows: take the clearance only against what is drawn over the point, and require a sample summed over
  levels rather than on each one.
- **Moonlit Mechanism content pipeline** (R02-G14-02, 2026-11-24). `swift test --package-path
  Packages/ExperiencesRound02 --filter MoonlitMechanism` (88 tests, about 11 s): all 100 levels generate in about a
  second on a debug build, so the catalog tests run in 5 groups of 20. Minimality is re-checked by a breadth-first
  search through the play (states merged by phases and lamp height), which is cheap here because every action adds to
  one vector. Regenerate the witness files only with `MOONLIT_MECHANISM_WRITE_WITNESSES=1` and re-pin the catalog digest
  after review.
- **Voxel Origami regression net** (R02-G15-08, 2026-11-24). `python3 scripts/voxel_origami_regression.py` runs the
  host filter `VoxelOrigamiRegression` (solver regression in 20 groups of 5 levels, golden descriptions) and the
  simulator classes `VoxelOrigamiRegressionGoldenFrameTests` and `VoxelOrigamiRegressionMemoryTests` with the memory
  isolation variable, printing one summary; CI runs the host part as its own named step. Regenerate the golden file only
  on purpose: `VOXEL_ORIGAMI_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 --filter
  VoxelOrigamiRegressionGolden`. One
  lesson: the first description recorded the chosen hinge only as a palette colour, so the hero frame (level 1 with
  hinge 4 chosen) and level 1's tier-0 frame had the same description apart from the name; the golden test agent
  noticed it, and the description now carries `chosenHinge`. A golden description should hold every input of the frame,
  not only what the geometry reads.
- **Voxel Origami persistence and replay** (R02-G15-07, 2026-11-24). Host: `VoxelOrigamiReplayCoreTests` (11 tests:
  traces without undone turns, migrations 1 → 3 and 2 → 3, reconciliation on restore, replay rules and codes, a mid-way
  replay restored, altered replays damaged, the sound setting never digested), `VoxelOrigamiPersistenceTests` (500 round
  trips, 100 schema-1 and 100 schema-2 migrations, 200 reconciled saves, each edit alone, the daily rule; 8 tests in
  about 9 s); `VoxelOrigamiReplayCatalogTests` (all 100 stored traces replayed through the adapter
  against the witness files' recorded fingerprints, 10 groups, about 3 s; added by converge for SC-R02G1507-004); simulator: `VoxelOrigamiReplayTests` (7 tests through the action port; 53 Voxel simulator tests in about 6 s). One lesson: the persistence agent kept its
  seeded walks on levels 1 … 6 and certified those levels once, concurrently, before the tests used them, which kept
  500 round trips inside the 10 s rule; and an edit that reverses a trace turn may still win, so the tests edit a turn
  into a root-hinge turn (never legal) instead.
- **Voxel Origami polish and accessibility** (R02-G15-06, 2026-11-24). Host: feedback plans against exact texts on
  real cores (every refusal code, wins, collision, sweep and budget failures), the lights' fade rules under adversarial
  flicker (split into three tests by retry interval: one test took 6 s), and the sound recipes; simulator: the
  accessibility tests (labels and values, the adjustable hinge, level 1 won through accessibility operations, recorded
  feedback, Reduce Motion and Reduce Flashing frames, the sound state table). The baseline and round02-host now run in
  three chunks (`--filter VoxelOrigami`, `--filter 'MoonlitMechanism|AcousticConstellator|HarmonicBridges'`, `--skip` of
  both): 57 s, 48 s and 339 s at R02-G15-06's baseline.
- **Voxel Origami teaching and progression** (R02-G15-05, 2026-11-24). Host: exact hints win all 100 levels (one
  test case per level: a 6-turn band-5 search costs about 1.3 s in a debug build, so ten levels per case went over the
  10 s rule), 200 seeded states' hints accepted, 500 seeded failures explained, progress, stars, daily (every date
  2026 … 2036) and practice rules, the adapter's new controls and the schema 1 → 2 migration; simulator: the teaching
  tests through the panel. round02-host now runs in two chunks (`--filter VoxelOrigami` and `--skip VoxelOrigami`):
  the whole package reached 401 s at R02-G15-04 and the hint tests add about 45 s. Measured here: 57 s and 450 s, so
  from R02-G15-06 the second chunk is split again (`--filter 'MoonlitMechanism|AcousticConstellator|HarmonicBridges'`
  and `--skip 'VoxelOrigami|MoonlitMechanism|AcousticConstellator|HarmonicBridges'`).
- **Voxel Origami gestures** (R02-G15-04, 2026-11-24). Host: picker and turn prediction against an independent
  reference on 500 seeded points, 500 seeded gesture scripts at four play states, three sizes and three orbits, orbit
  framing and culling for an orbited camera, all 100 levels won through the panel (`swift test --package-path
  Packages/ExperiencesRound02 --filter VoxelOrigami`); simulator: 8 wiring tests through the presenter's pointer entry
  (30 Voxel simulator tests, about 5 s). One lesson: a drag must follow a cube that moves. The first rule followed the
  centroid of the cubes a hinge swings, which stays on the hinge line when the subtree is symmetric about it (two
  children on opposite sides), so the drag would predict nothing; the controller follows the swinging cube farthest
  from the line instead, and a host test builds that symmetric chain.
- **Voxel Origami renderer** (R02-G15-03, 2026-11-24). Host: the shader-source, geometry (including the winding a
  back-face-culled painter's pass needs), adapter, purity and scenario tests (`swift test --package-path
  Packages/ExperiencesRound02 --filter VoxelOrigami`); simulator: `VoxelOrigamiExperienceTests` (22 tests, about 5 s:
  frames against the CPU reference at three tiers on five levels, the chosen hinge hot pink, probes, fallback, resize
  and zero size, memory warning, Reduce Motion and Reduce Flashing, a collision or sweep outlined, a won level lit). Two
  lessons. A mark placed on the face between two cubes sits in the 0.1 s seam and is hidden by the nearer cube in a
  painter's pass: the first simulator run measured no hinge; lifting the mark along the view ray towards the eye keeps
  its screen point and paints it after both cubes. And a "won" look made only of glow vanishes at the tier without glow:
  the shader lifts the cube faces on `u_won` as the fallback does.
- **Voxel Origami content pipeline** (R02-G15-02, 2026-11-24). `swift test --package-path Packages/ExperiencesRound02
  --filter VoxelOrigami`: the solver against an independent breadth-first search (order and state counts) and a
  depth-first enumeration on the two fewest-cube levels per band; the generator against an independent re-draw of 60
  candidates; the 100 witness files byte for byte (regenerate only with `VOXEL_ORIGAMI_WRITE_WITNESSES=1`). The
  byte-for-byte check runs in 10 groups of 10 levels: 20 band-5 levels, generated and re-solved by the witness check,
  took about 13 s in a debug build, over the 10 s per test rule. A first write run fails the tests that read the files
  at process start (they do not exist yet); rerun without the switch.
- **Voxel Origami rule kernel** (R02-G15-01, 2026-11-24). `swift test --package-path Packages/ExperiencesRound02
  --filter VoxelOrigami` (43 tests, under 10 s): poses against an independent subtree recomputation, collisions against
  a set intersection, the sweep against a 1 000-step sampling of each quarter arc, canonical forms and covered counts
  against a brute force, on 500 fixtures and seeded walks; the play on fixtures and 500 seeded traces; the rules on 200
  walks against the real play; nine invariant boundaries. The fixtures scramble a solved pose with clear turns, so the
  reversed turns are a known win. Lesson: the first sweep rule (a band around the arc inside its box, in integer
  squares) looked exact but let a cube orbit through its parent at radius 1; the sampling test, written independently,
  found it. When a geometric rule is "exact", still compare it with a brute-force sampling and treat any disagreement on
  unambiguous cases as a rule bug, not a test to relax.
- **Moonlit Mechanism rule kernel** (R02-G14-01, 2026-11-24). `swift test --package-path Packages/ExperiencesRound02
  --filter MoonlitMechanism` (41 tests, under 10 s): turns, alignment errors, casts and runs against an independent
  reference (a tooth-by-tooth walk, a brute-force cyclic distance, a separate rasterisation, a transcription of the run
  order) on 500 seeded set-ups; the play on 200 fixtures and 500 seeded traces; the rules on 200 walks against the real
  play; nine invariant boundaries. The fixtures build each level from a solution set-up (targets are the solution's
  casts, alignments the solution's sums) and scramble it, so every fixture has a known winning trace and a start that
  does not win.
- **Acoustic Constellator rule kernel** (R02-G13-01, 2026-11-23). `swift test --package-path
  Packages/ExperiencesRound02 --filter AcousticConstellator` (46 tests, a few seconds): the coupling table against the
  rounded sine; the exact comparison A + B√3 ≥ θ exhaustively over 1.27 million triples against rational bounds of √3;
  ticks, order parameter, connectivity, listens and labels against an independent reference on 500 seeded levels; the
  play on 200 fixtures and 520 seeded traces; the rules on 200 walks (10 fully applied, the rest validated). The
  graph-isomorphism label is a brute force over all orderings (about 0.1 s for 8 stars in a debug build), so the play
  computes it when read and tests keep 8-star labels to a few cases.
- **Harmonic Bridges rule kernel** (R02-G12-01, 2026-11-23). `swift test --package-path Packages/ExperiencesRound02
  --filter HarmonicBridges` (40 tests, about 2 s): the swing table against exact quarter values of sin² at multiples of
  30°; resonance, swing, bridges and reachability against an independent reference (enumerated modes, explicit sums,
  fixed-point relaxation) on 1,502 seeded cases; the play on 500 fixtures and 500 seeded traces; the rules' legal moves
  against the real play on 200 walks (the first 20 through the real apply for every candidate, the rest through its
  validation plus 8 real applies per step: all-real took 7.1 s in a debug build, too close to 10 s with CI 3× slower).
- **Echo Cartographer rule kernel** (R02-G11-01, 2026-11-23). `swift test --package-path Packages/ExperiencesRound02
  --filter EchoCartographer` (45 tests, about 2 s): rays against explicit coordinate stepping and path lengths against
  fixed-point relaxation (no queue) on 500 seeded chambers; the play on 500 fixtures and 500 seeded traces; the rules'
  legal moves against the real play on 200 walks. Checking every pulse and claim cell at every step of all 200 walks took
  23 s because each attempt hashes a fingerprint, so 8 walks are exhaustive and 192 sample 24 cells per step. Write
  fixtures' comments from the drawn ranges: energy 1 + 0 … 3 lets the known pulse end the level, which all four agents
  found; the tests now rely on both kinds of fixture.
- **Starlit Cartouche rule kernel** (R02-G16-01, 2026-11-24). `swift test --package-path Packages/ExperiencesRound02
  --filter StarlitCartouche`: level checks and stored form with 200 fixtures winning through the chart, the chart against
  an independent beat-by-beat reference on 500 seeded levels (hazard meetings by listing every beat), the play (500
  seeded traces replayed, undo from failed, every refusal), the puzzle contract against the play and the nine source
  invariants. One lesson: a bound written to keep levels tidy (every window closing by the deadline) made one of the
  spec's failures unreachable; the chart tests tallied every outcome over the seeded levels and asserted each occurs,
  which exposed it. Tally outcomes in a seeded test and require each named failure to happen at least once.
- **Starlit Cartouche levels and witness files** (R02-G16-02, 2026-11-24). `swift test --package-path
  Packages/ExperiencesRound02 --filter StarlitCartouche`: the solver on hand levels with known minima and against an
  independent depth-first enumeration without state merging; the generator against an independent redraw of the drawing
  order; the witness round trip and every refusal; the catalog (pinned digest, progression, every witness winning, no
  shorter win on the two smallest levels per band, files byte for byte; `STARLIT_CARTOUCHE_WRITE_WITNESSES=1` rewrites
  them). Lesson: the catalog enumeration first took 8.3 s on one band-5 level because every leg went through the play,
  which hashes its fingerprint two or three times per apply. Filtering each leg with the chart first (a refused or
  failing leg can only end the play) and keeping the most legs left per explored state brought it to 1.2 s.
- **Starlit Cartouche hero renderer and experience** (R02-G16-03, 2026-11-24). Host: `swift test --package-path
  Packages/ExperiencesRound02 --filter StarlitCartouche` (shader sources, scene geometry and the shader's vertex
  contract, adapter, renderer purity over 200 seeded snapshots, the 94 scenarios replayed through the engine).
  Simulator: `xcodebuild_package.py … --only-testing StarlitCartoucheExperienceTests` (26 tests: frames against the
  CPU reference at three tiers on five levels, fallback, resize, memory warning, Reduce Motion, glide, tier log,
  identity). Lessons: the shader and geometry agents worked in parallel and wrote different vertex conventions (material
  numbers and what the normal slot carries); give the geometry agent the finished shader file, or let one agent own
  both, before the simulator run. The frame check first required the first actions bar on every level, but the bars
  stand a few pixels apart and a near star can project over them; neighbouring bars no longer count as hiding, and the
  bar is required on most levels.
- **Starlit Cartouche gestures** (R02-G16-04, 2026-11-24). Host: the picker and slider rule against an independent
  computation on 500 seeded points, 500 seeded gesture scripts through the adapter, orbit framing at every wait and
  aspect, and all 100 certified levels won through panel actions. Simulator: 9 wiring tests through the presenter's
  pointer entry (tap, double tap, ship drag, slider, orbit, refusal, finished play). Lesson: the gesture-controller
  agent built against a stand-in picker written from the fixed API contract while the picker agent worked in
  parallel; the lead ran the controller's tests against the real picker in a merged copy before landing either, and
  they passed unchanged.
- **Starlit Cartouche teaching and progression** (R02-G16-05, 2026-11-24). Host: exact hints win all 100 levels, 200
  seeded states' hints are accepted, 500 seeded failures explained truly (budget-outs exist on only 14 levels, found
  by a bounded depth-first search), tutorial steps, stars, daily × 37 over 2026 … 2036, practice, schema 1 → 2
  migration. Simulator: the panel's tutorial, hints, failure text, goal and modes. Lesson: the solver's certifying
  entry was rewritten as a call of the new state entry at the start, and the test pins both to the certified plan on
  every level, so the catalog digest could not drift.
- **Starlit Cartouche polish and accessibility** (R02-G16-06, 2026-11-24). Host: feedback plans compared word for word
  over legs, undos, redos, every refusal code (bare and prefixed), every leg failure kind and a budget-out (found by a
  bounded search, budget-outs exist on 14 levels), wins and level changes; the lights through a scripted win and eight
  adversarial flicker patterns sampled at 60 Hz; the audition and ambient recipes as pure functions. Simulator: labels
  and values, the adjustable destination and wait, level 1 won through accessibility actions, recorded feedback, the
  sound state table and the Reduce Motion and Reduce Flashing frames.
- **Starlit Cartouche persistence and replay** (R02-G16-07, 2026-11-24). Host: `StarlitCartoucheReconciliationTests`
  (every certified witness as a trace verifies; edited stars, actions spent, legs, illegal, failing and overlong traces
  dropped and counted; netTrace over undo and redo), `StarlitCartoucheReplayCoreTests` (traces stored, replay rules and
  codes, a replay saved mid-way restored, altered replays damaged, migrations 1 → 3 and 2 → 3, the sound setting never
  digested), `StarlitCartouchePersistenceTests` (seeded round trips, migrations, honest and edited saves) and
  `StarlitCartoucheReplayCatalogTests` (all 100 levels won and replayed through the adapter against the witness
  fingerprints). Simulator: `StarlitCartoucheReplayTests` (replay through the port, refusals, the dropped announcement
  once, the saved sound choice). Lesson: the next gate's adapter edits were started in the repository while the
  previous gate's chain still ran; its app-unit step compiled the half-done tree and failed. The edits were set aside,
  the check rerun on the committed tree, and the next gate's code is now written in an isolated copy until the chain
  prints DONE.
- **Starlit Cartouche regression net** (R02-G16-08, 2026-11-25). `python3 scripts/starlit_cartouche_regression.py`
  (host filter `StarlitCartoucheRegression`, then the simulator golden-frame and memory classes; CI step "Starlit
  Cartouche regression (host)"): 100 witness replays and re-plans in 10 groups, 13 alteration kinds named, 16 golden
  frame descriptions pinned in `golden-frames.json` (regenerate with `STARLIT_CARTOUCHE_WRITE_GOLDEN=1`), 12 memory
  cycles within 16 MB. Lessons: the host process tree ran at background priority (PRI 4) for the whole gate, so host
  `swift test` was about 3x slower (the timing baseline's asserts failed on unchanged code; check `ps -o pri -p $$`);
  the round-two host run is now five chunks (chunk 3 in three parts); agents wrote and compiled their files during the
  baselines but ran no tests until they finished. The agent's golden test required an unfinished symbol, but level 41
  draws all its strokes before the beacon leg; the lead relaxed it to "never won".
- **Starlit Cartouche in-app integration** (R02-G16-09, 2026-11-25). `python3 scripts/release_check.py --only
  app-build-for-testing-ios27 app-ui-ios27-y3` runs `SCPlayUITests` (level 1 won through the panel, progress kept over
  a relaunch) and `SCReplayUITests` (the win replayed and stopped), serial chunk `y3`; app unit tests restore the stored
  schema-1 and schema-2 examples, open the candidate and check `SC`'s level 1 pins against the Core;
  `StarlitCartoucheIdentifierTests` pins the 37 panel identifiers. Lesson: the drafting agents wrote every file while
  the previous gate's chain ran, without building; the lead compiled and ran them after the baselines and all passed on
  the first run. The star and wait controls' values are the leg in words ("star 4 along the corridor …, wait 1 beat"),
  so the interface tests read the number after "star " and after ", wait ".
- **Starlit Cartouche device rows** (R02-G16-10, 2026-11-25). `python3 scripts/check_device_rows.py --experience
  r02-g16.starlit-cartouche` (release step `device-rows-r02-g16`, tests `StarlitCartoucheDeviceRowsCheckTests`) checks
  the definition (rows SC-D1 … SC-D8, 12 device scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G16
  rows and the open {device} tasks of features 451 … 459; nothing contacts a device. The checklist's gesture item
  failed at first reading (the touch-feel row left out the reset-view double tap) and the spec was corrected before the
  definition was written; the agent's written plan was then read against the definition and one rule sentence fixed (a
  leg off the symbol fails as a stray stroke, it draws nothing).
- **Celestial Eclipse Lab rule kernel** (R02-G17-01, 2026-11-25). `swift test --package-path
  Packages/ExperiencesRound02 --filter CelestialEclipseLab` (40 tests in five suites, about 13 s): level checks and the
  stored form (damaged, edited, newer and older forms refused), the sky at every boundary (touching discs, a disc one
  unit inside, each visibility class, an eclipse under way at tick 0), the judge against an independent tick-by-tick
  reference on 500 seeded levels in five groups, the play (500 seeded traces replayed, undo and redo by fingerprint,
  every refusal in order), the puzzle contract and the nine source invariants. Lesson: the hand-written sample level's
  starting phases already won, which the level correctly refused; a fixture's comment must be checked against the
  judge, not assumed.
- **Celestial Eclipse Lab content pipeline** (R02-G17-02, 2026-11-25). `swift test --package-path
  Packages/ExperiencesRound02 --filter CelestialEclipseLab` (83 tests in nine suites): the solver on hand levels with
  known minima and against a brute-force enumeration through the kernel's whole-sky timeline, its pair-interval table
  against the kernel's intervals on seeded settings; the generator's drawing order re-drawn independently; witnesses
  (round trip, refusals); the catalog (100 witness files byte for byte, pinned digest, progression, neighbours differ,
  the whole-sky enumeration on two levels per band). Regenerate with `CELESTIAL_ECLIPSE_LAB_WRITE_WITNESSES=1 swift test
  --no-parallel --filter CelestialEclipseLabCatalogTests/witnessFilesMatchByteForByte` (each group reads the level the
  group before it wrote). Lessons: judging each setting with the kernel's whole-sky timeline took 27 s for 20 band-5
  levels on a debug build, so the solver merges a per-pair table instead (7 s) and the tests check the table against
  the kernel; feature 461's 200-walk rules test took 12 s alone on this host, so it now runs as four tests of 50 walks.
- **Celestial Eclipse Lab hero renderer** (R02-G17-03, 2026-11-25). Host: `swift test --package-path
  Packages/ExperiencesRound02 --filter CelestialEclipseLab` (140 tests in 14 suites): shader sources, sky geometry (the
  widened scale box, the shadow lens inside both circles with the analytic area, paint order), the adapter and 200
  renderer-purity snapshots, the scenarios against `scenario-manifest.json` (regenerate with `UPDATE_SCENARIO_MANIFEST=1
  … --filter CelestialEclipseLabScenariosTests/theCommittedManifestFileMatches`). Simulator: `xcodebuild_package.py …
  --only-testing CelestialEclipseLabExperienceTests` (26 tests: frames against the CPU reference at three tiers on five
  levels, fallback, resize, memory warning, Reduce Motion and Flashing, identity). Lessons: the shared mesh renderer
  binds only position, normal and uv, so the planned per-vertex crescent mask became generated lens geometry; the
  simulator-test agent found that a pure distance order painted a body's own ring over its centre and the timeline strip
  over its marks, so rings and flat gauges are now ordered by index; the drafting agents wrote every file during the
  previous gate's runs without building, and the merged Core compiled after one missing `try`.
- **Celestial Eclipse Lab gestures** (R02-G17-04, 2026-11-25). Host: `CelestialEclipseLabPickerTests` (500 seeded
  touches against an independent pick, dial and ring rule with its own pinhole projection; the 8-point allowance at 7
  and 9 points), `CelestialEclipseLabGestureControllerTests` (500 seeded scripts of taps, phase drags and dial drags at
  playing, won and failed plays, 3 sizes and 3 orbits, every phase change applied through the adapter) and
  `CelestialEclipseLabPanelWinTests` (all 100 levels won through the panel's pending offset and Set phase within each
  budget). Simulator: `CelestialEclipseLabGestureWiringTests` (8 tests through the presenter's pointer entry). Lessons:
  under perspective the timeline's ticks are not evenly spaced on screen, so the dial reads the nearest projected tick
  rather than a linear fraction (the picker test caught it); the checklist caught that panel steps costing one action
  each could exceed a budget, so phase − and + now move a pending offset; the presenter needed `import VisualCoreScenes`
  for `PointerEvent`, which only the simulator build showed.
- **Celestial Eclipse Lab teaching and progression** (R02-G17-05, 2026-11-25). Host: `CelestialEclipseLabHintsTests`
  (exact hints from every opening, then the run, win all 100 levels within their budgets; 200 seeded states get accepted
  hints; 500 seeded failures explained against an independent judge over the kernel's intervals),
  `CelestialEclipseLabProgressTests` (tutorial steps, stars and frontier, every date 2026 … 2036 mapped by the × 29
  daily rule) and the adapter's schema 2 and migration tests. Simulator: `CelestialEclipseLabTeachingTests` (8 tests
  through the presenter: tutorial, three hint levels searched off the main actor, failure text, band, goal, stars, modes
  and worded refusals). Lessons: the drafting agents wrote every file during the baselines without building and the
  merged suites passed on the first run; only the identity test still pinned the old control list.
- **Celestial Eclipse Lab polish and accessibility** (R02-G17-06, 2026-11-25). Host:
  `CelestialEclipseLabFeedbackPlanTests` (7 tests: plans compared word for word over phase changes, undos, redos, every
  refusal code bare and prefixed, every failure kind, campaign, practice and daily wins, level and mode changes),
  `CelestialEclipseLabLightsTests` and `CelestialEclipseLabSoundRecipeTests` (20 tests: a scripted win and adversarial
  flicker sampled at 60 Hz, the audition and ambient recipes as pure functions). Simulator:
  `CelestialEclipseLabAccessibilityTests` (12 tests: labels and values, the adjustable planet and pending phase, level 1
  won through accessibility operations, recorded feedback, still frames under Reduce Motion and Reduce Flashing, the won
  fade in the shader and fallback paths, the sound state table). Lesson: the adapter core's equality leaves out its
  presentation state (the chosen body, the shown tick), so a presenter that skips "unchanged" cores misses body choices;
  only the simulator audition test caught it.
- **Celestial Eclipse Lab persistence and replay** (R02-G17-07, 2026-11-25). Host:
  `CelestialEclipseLabReconciliationTests` (every certified witness trace verifies; edited stars, actions spent, trace
  steps, run-less and overlong traces are dropped and counted), `CelestialEclipseLabReplayCoreTests` (7 tests: stored
  traces, replay rules and codes, a mid-replay save restored or refused `damaged`, migrations 1 → 3 and 2 → 3, the
  sound setting never digested), `CelestialEclipseLabPersistenceTests` (500 round trips, 100 migrations, 200 reconciled
  saves) and `CelestialEclipseLabReplayCatalogTests` (all 100 levels won then replayed against their witness
  fingerprints). Simulator: `CelestialEclipseLabReplayTests` (4 tests through the presenter). Lessons: a fresh play
  already holds its begin and tutorial records, so replay positions count only phase and run records; adding results'
  traces changes the digested progress, so the scenario manifest is regenerated with the progress change itself.
- **Celestial Eclipse Lab regression net** (R02-G17-08, 2026-11-25). Host: `CelestialEclipseLabRegressionSolverTests`
  (14 tests: 100 witnesses replayed and re-planned within the counted work bound, twelve named alterations) and
  `CelestialEclipseLabRegressionGoldenTests` (12 tests over the 16 pinned frame descriptions). Simulator:
  `CelestialEclipseLabRegressionGoldenFrameTests` and `CelestialEclipseLabRegressionMemoryTests` (alone with
  `TEST_RUNNER_CELESTIAL_ECLIPSE_LAB_MEMORY_ISOLATED=1`: 12 cycles from 28.47 MB, at most 0.41 MB growth). Local:
  `python3 scripts/celestial_eclipse_lab_regression.py`; CI step "Celestial Eclipse Lab regression (host)". Lesson: the
  palette has 21 colour constants (its 22nd static is a hex list), which the golden source found and the spec was
  corrected to.
- **Mushroom Weather rule kernel** (R02-G20-01, 2026-11-26). `swift test --package-path Packages/ExperiencesRound02
  --filter MushroomWeather` (45 tests in six suites): level checks and the stored form, the weather against an
  independent reimplementation of the cycle law on 500 seeded fixtures with three arrangements each (every humidity
  value at every cycle, the ledger balancing every cycle, growth cycles, colony runs and the judge), band edges, the
  mold bound, survival floors, the growth threshold and the final run one step either side, the play (500 seeded traces
  replayed, undo and redo by fingerprint, every refusal in order), the puzzle contract against the kernel and the play
  on 200 walks each and the nine source invariants. Building 500 fixtures takes about 5 s in a debug build, so the
  tests build them once in a static. Lessons: with rates at most 200 and moonlight at most 3 a cell loses under 35 % a
  cycle, so the evaporation cap can never bind and is tested as a bound; the round-two host chunk 3f now also covers
  `MushroomWeather`.
- **Erosion Painter content pipeline** (R02-G23-02, 2026-11-28). `swift test --package-path Packages/ExperiencesRound02
  --filter ErosionPainter` adds rain sites, the solver (an independent enumeration on the two smallest levels per band),
  the generator (pinned band profiles as measured), the lean judge equal to the kernel report, the witnesses and the
  catalog (20 groups of 5 levels, each generated after the stored level before it, so no test builds the whole catalog;
  the 100 witness files compared byte for byte; written only with `EROSION_PAINTER_WRITE_WITNESSES=1`). Lessons: long
  erosion runs flatten every wet path, so harder bands need fewer epochs, not more relief; a sweep shared by two tests
  belongs in one cached static.
- **Erosion Painter hero renderer** (R02-G23-03, 2026-11-28). Host: adapter, geometry and shader tests in the
  `ErosionPainter` filter (37 XCTest, 122 Swift Testing). Simulator: `ErosionPainterExperienceTests` (29 tests:
  frames of levels 1, 21, 41, 61, 81 at each tier against the CPU reference, fallback, tiers, identity). Lessons: the
  first simulator run found the outlet notch wound facing down, so the culled notch let the streak beneath show
  through; a quad's u × v must point toward the eye. Two agents drafting geometry and shaders in parallel must share
  one written stream convention (which material carries a value, what `a_uv.y` means); a test comparing the two
  material tables caught the drift before any frame was drawn. CI's experience-packages check fails while an experience
  target exists without its registration, so a new iOS experience target lands with the registration task, not before.
- **Erosion Painter gameplay spatial interaction** (R02-G23-04, 2026-11-28). Host: orbit, preview, picker, controller
  and panel-win tests in the `ErosionPainter` filter (161 Swift Testing, 37 XCTest; all 100 witnesses won through panel
  actions, the picker against an independent projection on 500 seeded cases, 200 previews equal the kernel's).
  Simulator: `ErosionPainterExperienceTests` (38 tests, gesture wiring included). Lessons: on relief terrain cells are
  picked by their projected tops at the shown height, not by a cast onto z = 0, or a tall mesa would pass a touch to
  the cell behind it; the controller agent compiled against a stand-in picker with the contract's API and derived its
  touch points from the real geometry, so it ran in parallel with the picker agent and passed unchanged against the
  real picker.
- **Erosion Painter progression and player teaching** (R02-G23-05, 2026-11-28). Host: hints, progress and the
  progression adapter in the `ErosionPainter` filter (205 Swift Testing, 37 XCTest; exact hints win all 100 levels,
  500 seeded failures over all four causes, the off-prefix search against a brute force, schema-1 payloads of all 100
  levels migrate). Simulator: `ErosionPainterExperienceTests` (50 tests, teaching included). Lesson: raises and lowers
  on one cell sum into one edit, so feature 515's set test for "on the witness's way" became a prefix test on the summed
  arrangement; the brute force in the tests judges with the full report while the search uses the lean judge, so the
  two judges are checked against each other.
- **Erosion Painter polish and accessibility** (R02-G23-06, 2026-11-28). Host: feedback plan, lights and sound recipes
  in the `ErosionPainter` filter (237 Swift Testing, 37 XCTest; Reduce Flashing bounds sampled at 1/60 s through a win
  and adversarial flicker; every ambient recipe of the 100 levels valid). Simulator: `ErosionPainterExperienceTests`
  (64 tests, 13 accessibility tests: level 1 won through accessibility operations with every step announced, feedback
  logs equal the plan, equal logs at every tier and in the fallback). Lesson: the unlit fallback had no won look of its
  own, so the fade had nothing to drive there; it now mirrors the shader's won lift, blended by the eased won level.
- **Starlight Surveyors device rows** (R02-G25-10, 2026-11-30). `python3 scripts/check_device_rows.py --experience
  r02-g25.starlight-surveyors` (release step `device-rows-r02-g25`, tests `StarlightSurveyorsDeviceRowsCheckTests`, 9)
  checks the definition (rows STS-D1 … STS-D9, 12 device scenarios) against the scenario manifest, the ledger's
  DEV1/2/3-R02-G25 rows and the open {device} tasks of features 541 … 549; nothing contacts a device. Lesson: a deferred
  item shared by two rows (T-R02G2505-011 in STS-D6 and STS-D9) needs a self-test that drops it from every row, or the
  "not covered" failure is never exercised.
- **Starlight Surveyors in-app integration** (R02-G25-09, 2026-11-30). Host: schema examples (8; the
  `StarlightSurveyors` filter now runs 341 tests in 27 suites). Simulator: identifier tests (6; 85 tests in the suite).
  App: `STSPlayUITests` (2) and `STSReplayUITests` (1) in the serial chunk `h4` (`python3 scripts/release_check.py
  --only app-build-for-testing-ios27 app-ui-ios27-h4`; 3 tests 327 s), four app unit tests (179 in all). Lesson: the
  three drafting agents worked in separate copies against the written contract (the examples, the `STS` pins), so the
  app unit tests compiled against files another agent was still writing and passed on the first app run.
- **Starlight Surveyors visual golden and solver regression** (R02-G25-08, 2026-11-30). Host:
  `StarlightSurveyorsRegressionSolverTests` (18: 100 levels in 10 groups, 48 of 48 alterations named) and
  `StarlightSurveyorsRegressionGoldenTests` (13: the 17 descriptions against the pinned `golden-frames.json`); CI step
  "Starlight Surveyors regression (host)". Simulator: the golden-frame and memory tests
  (`TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1` for the 16 MB bound). Command:
  `python3 scripts/starlight_surveyors_regression.py`. Lesson: the golden file was pinned only after persistence and
  replay (R02-G25-07) were recorded, so later presentation changes in that feature could not stale it.
- **Starlight Surveyors persistence and replay** (R02-G25-07, 2026-11-30). Host: in the `StarlightSurveyors` filter,
  the reconciliation (6: all 100 witnesses are their play's winning trace, 200 seeded walks stay within 31 actions,
  edited results never verify), the persistence tests (10: 500 round trips, migrations 1 → 2 → 3, 200 reconciled
  saves, damaged and newer payloads, the shared store's quarantine) and the replay catalog (every witness replays step
  for step to its fingerprints, 10 groups). Simulator: `StarlightSurveyorsExperienceTests` gains 5 replay tests (71 in
  all). Lesson: wins now carry traces, so existing result comparisons that pinned `Result` values were updated in
  place to expect the trace and `verified: true`.
- **Starlight Surveyors polish and accessibility** (R02-G25-06, 2026-11-29). Host: in the `StarlightSurveyors` filter,
  the feedback plan (17: every refusal code, a scripted level-1 session, one failure of each cause with its undo and
  redo, 8 × 25 seeded scripts against an independent restated plan), the lights (10: flicker limits under Reduce
  Flashing, crystallization at once) and the sound recipes (7: the 400 recipes of the 100 levels valid, whole-cycle
  loops), plus two glow-key geometry tests. Simulator: `StarlightSurveyorsExperienceTests` gains 12 accessibility
  tests (66 in all). Lessons: the experience package was cross-compiled for the iOS simulator with
  `swift build --triple arm64-apple-ios26.0-simulator --sdk …` in the agent's copy, which caught type errors before
  the lead's one simulator run; fewer distinct ambient recipes exist than levels, so a test counts recipes per key.
- **Starlight Surveyors progression and player teaching** (R02-G25-05, 2026-11-29). Host: in the `StarlightSurveyors`
  filter, the hints (12: every band's openings follow the witness, 200 seeded reachable states get a hint the kernel
  accepts or a stuck text an independent brute force confirms, 500 seeded failures of all five causes explained), the
  progress (19: tutorial steps, stars, modes, every daily level 2026 … 2036 against an independent day count, JSON)
  and the progression core (14: the five new controls and refusals, practice budget 24, the schema-1 migration of all
  100 levels in 10 groups). Simulator: `StarlightSurveyorsExperienceTests` gains 12 teaching tests (54 in all).
  Lessons: glare is reachable on only two catalog levels (36 and 41) and depth within the campaign budget on 48, so the
  failure tests aim at those levels or use the practice budget; `level.next` from an unwon level is now refused, so a
  presentation-reset test wins its level first.
- **Starlight Surveyors gameplay spatial interaction** (R02-G25-04, 2026-11-29). Host: in the `StarlightSurveyors`
  filter, the orbit and preview tests (11: orbit × aspect cameras within the margin, 200 previews equal the kernel's
  copy-apply, digest unchanged by presentation state), the picker with the sweep and pinch readers (9: 500 seeded picks
  and 500 seeded sweeps against an independent computation), the gesture controller (18: 500 scripted gestures, every
  refusal path) and the panel-win tests (all 100 witnesses through panel actions in 10 groups, Lock and Unlock
  refusals). Simulator: `StarlightSurveyorsExperienceTests` gains 12 gesture wiring cases (42 in all). Lessons: the
  controller was drafted against a stand-in of the picker's contract while the picker was written in parallel, and
  its tests built touches from projected target centres confirmed by `pick`, so the real picker dropped in unchanged;
  no certified level has a single turnable gimbal, so that case comes from the seeded fixtures.
- **Starlight Surveyors hero renderer** (R02-G25-03, 2026-11-29). Host: in the `StarlightSurveyors` filter, the
  adapter (14 tests: controls and refusals, digest purity, acceptance rows, the committed manifest), the geometry (15)
  and the shader sources (19). Simulator: `StarlightSurveyorsExperienceTests` (30 tests: frames of the five committed
  levels at each tier at opening and after the certified commit, fallback, tiers, identity). Lessons: the shader's
  table of valued materials must match the geometry's exactly (the edge marker turns its quad outward and carries no
  value); a Reduce Motion frame is not comparable with a full-motion frame at 0 s, because the twinkle stands at 1
  rather than at its phase-0 value.
- **Starlight Surveyors level generator and solver witness** (R02-G25-02, 2026-11-29). The `StarlightSurveyors` filter
  now runs 99 tests in 8 suites (about 8 s, the one-time catalog build of about 5 s included): manifest, generator
  (band profiles, emphases, skip reasons), solver (minimal plans, counted work, exact loss order, the shared validator in
  bands 1 and 2 and enumeration in bands 3 … 5), witness and catalog (20 groups of five, pinned digest, progression,
  content and novelty boundaries). Witness files are regenerated only with
  `STARLIGHT_SURVEYORS_WRITE_WITNESSES=1 swift test --no-parallel --filter StarlightSurveyorsCatalogTests`. Lesson: the
  generator was measured in a scratch build before the band profiles were fixed in the plan, so no profile had to change
  during implementation; a test helper that summed every pair's error disagreed with the spec's failing-pair sum and was
  corrected to the spec.
- **Starlight Surveyors rule kernel** (R02-G25-01, 2026-11-29). `swift test --package-path Packages/ExperiencesRound02
  --filter StarlightSurveyors` (57 tests: 8 XCTest level tests and 49 Swift Testing tests in four suites, about 3 s):
  ranges, refusals and the stored form, the sky against an independent reimplementation over 500 seeded runs with
  one-unit boundary cases, the play with undo, redo and replay over 500 fixtures, the puzzle contract (200 walks
  agreeing with the play) and nine invariants. Starlight Surveyors joins the local round-two chunk 1
  (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`) and CI's half b. Lesson: five
  agents drafted against one written contract compiled together on the first build; the only mismatch was a fixture
  property name (`locks`, not `poses`) that the contract had not fixed.
- **Crystal Quarry device rows** (R02-G24-10, 2026-11-29). `python3 scripts/check_device_rows.py --experience
  r02-g24.crystal-quarry` (release step `device-rows-r02-g24`, tests `CrystalQuarryDeviceRowsCheckTests`, 8) checks the
  definition (rows CQ-D1 … CQ-D8, 12 device scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G24
  rows and the open {device} tasks of features 531 … 539; nothing contacts a device. Lesson: when two agents draft the
  definition and the written plan in parallel, the lead compares ids, titles, devices and gating by script and aligns
  the procedures' examples (CQ-D5's refused action differed) before the plan is installed.
- **Crystal Quarry in-app integration** (R02-G24-09, 2026-11-29). Host: schema examples (8; the `CrystalQuarry`
  filter now runs 315 tests in 26 suites). Simulator: identifier tests (5; 80 tests in the suite). App: `CQPlayUITests`
  (2) and `CQReplayUITests` (1) in the serial chunk `g4` (`python3 scripts/release_check.py --only
  app-build-for-testing-ios27 app-ui-ios27-g4`; replay 87 s, 3 tests 324 s), four app unit tests (175 in all). Lesson:
  an agent cannot compute a digest that needs the generator and the restore without running them; it left named
  placeholder constants, the first host run printed the real digests, and they were pinned before the tick.
- **Crystal Quarry visual golden and solver regression** (R02-G24-08, 2026-11-29). Host:
  `CrystalQuarryRegressionSolverTests` (16 tests: all 100 levels in 10 groups match their witnesses and re-solve
  exactly within 50,000 plans; sixteen alterations named on levels 1, 41 and 81) and
  `CrystalQuarryRegressionGoldenTests` (13 tests over the 17 pinned descriptions in `golden-frames.json`, rewritten
  only with `CRYSTAL_QUARRY_WRITE_GOLDEN=1`); the `CrystalQuarry` filter now runs 307 Swift Testing tests in 25 suites
  (about 50 s). Simulator: `CrystalQuarryExperienceTests` now runs 75 (the 17 golden frames drawn against their
  descriptions, the memory tests; the 16 MB bound asserted alone with
  `TEST_RUNNER_CRYSTAL_QUARRY_MEMORY_ISOLATED=1`). Local: `python3 scripts/crystal_quarry_regression.py`
  (`--dry-run`, `--skip-simulator`); CI: "Crystal Quarry regression (host)" in round-two half b. Lessons: on a level
  whose seams join every pair of nodes, no seam endpoint can move without repeating a seam, so that alteration removes
  a seam instead; static helpers called from an instance test need `Self.`, which a parse-only check does not catch.
- **Crystal Quarry persistence and replay** (R02-G24-07, 2026-11-29). Host: traces, reconciliation, schema 3,
  persistence and replay-catalog tests in the `CrystalQuarry` filter (278 Swift Testing tests in 23 suites; 500 round
  trips, schema 1/2 migrations, 200 honest and edited saves, all 100 certified traces replayed to their witness
  fingerprints). Simulator: `CrystalQuarryExperienceTests` (68 tests, 5 replay tests). Lesson: a test that sets up
  quietly on the real feedback clock and then injects a hand-moved clock starting at 100 s leaves the last outcome far
  in the future, so every later state and refusal is held unspoken; the quiet setup now pins the feedback clock to 0.
- **Crystal Quarry polish and accessibility** (R02-G24-06, 2026-11-29). Host: the feedback plan (15 tests, 200
  seeded steps), lights (8, including a flicker measure over six patterns), sound recipes (7, 400 ambient recipes) and
  glow-shell geometry (5 more). Simulator: 10 accessibility tests (63 in all). Lessons: assumptions an agent cannot run
  should be named in its report; both failing host assertions this time were ones the agent had flagged (a budget
  drain that stops when no legal move remains; a vertex count that depends on welding). A source-text test of the
  panel ties the test to the controls' exact property names, so give both agents the names first.
- **Crystal Quarry progression and player teaching** (R02-G24-05, 2026-11-29). Host: hints (exact hints from the
  opening win all 100 levels; 200 seeded states; 500 seeded failures over all five causes; the bounded search against a
  reference and a brute force), progress (19: tutorial walks, stars, every date 2026 … 2036) and the adapter's
  progression tests (15 controls, schema 2 and the migration of every level, locked and date refusals); 209 Swift
  Testing and 68 XCTest cases in the filter. Simulator: 11 teaching tests (53 in all). Lessons: two agents drafting the
  adapter and the presenter in parallel named the certified plan differently (`certifiedMoves` against
  `certifiedPlan`); the first simulator build caught it, so give both agents the adapter's exact public names first.
- **Crystal Quarry gameplay spatial interaction** (R02-G24-04, 2026-11-29). Host: in the `CrystalQuarry` filter, the
  orbit and preview tests (12: 203 orbit × aspect cameras within 5 %, 200 previews equal the kernel's copy-apply), the
  picker and stroke classifier (500 seeded picks and 500 seeded strokes against an independent computation), the
  gesture controller (15) and the panel-win tests (all 100 witnesses through panel actions in 10 groups). Simulator:
  `CrystalQuarryExperienceTests` gains 12 gesture wiring cases (41 in all). Lessons: an adapter rejection code reads
  `action.rule.<kernel code>`, so a test comparing it with the kernel's words strips the prefix; splits alone rarely
  spend a level's whole budget, so a scripted "no action left" state also lifts spare pieces; a lifted piece's own gems
  are picked before its cells, or a gem on a raised piece could never be touched.
- **Crystal Quarry hero renderer** (R02-G24-03, 2026-11-29). Host: in the `CrystalQuarry` filter, the adapter (14 tests:
  controls and refusals, digest purity over 200 seeded snapshots, the certified-candidate table equal to the generator's
  skips in 20 groups, 80 acceptance rows, the committed manifest), the geometry (14) and the shader sources (20).
  Simulator: `CrystalQuarryExperienceTests` (29 tests: frames of levels 1, 21, 41, 61, 81 at each tier at opening and
  after the certified commit, fallback, tiers, identity). Lessons: 16 catalog levels have certified plans that only
  lift, so an acceptance row that needs a split takes the first legal split; a won commit is final, so a test that
  undoes must commit a failing plan; drafting geometry and shaders in parallel worked because the stream convention (30
  material codes, which carry a value, what `a_uv.y` means) was written down and relayed to both agents.
- **Crystal Quarry level generator and solver witness** (R02-G24-02, 2026-11-29). The `CrystalQuarry` filter now runs
  34 XCTest and 74 Swift Testing tests (about 25 s): manifest, generator (band profiles, forced skips, determinism),
  solver (minimal plans, an independent enumeration on the two smallest levels per band, work counts), witness (round
  trip and every refusal) and catalog (20 groups of 5: byte-identical witness files, pinned digest, progression,
  content and novelty boundaries). The catalog build (about 14 s) is a shared per-process fixture paid by the first test
  that touches it. Lesson: write witness files with `--no-parallel`
  (`CRYSTAL_QUARRY_WRITE_WITNESSES=1 swift test --no-parallel --filter CrystalQuarryCatalog`); in parallel the
  file-count test runs before the writes finish and fails that run.
- **Crystal Quarry rule kernel** (R02-G24-01, 2026-11-29). `swift test --package-path Packages/ExperiencesRound02
  --filter CrystalQuarry` (57 tests: 34 XCTest in three classes and 23 Swift Testing in two suites, about 6 s): level
  checks and the stored form, the rock against an independent reference over 500 seeded runs, 500 seeded traces
  replaying exactly, the puzzle contract (200 walks agreeing with the play) and nine boundary invariants. Crystal Quarry
  joins the local round-two chunk 1 (`VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry`) and CI's
  round02-host-tests half b. Lesson: when moves may name any cell of a piece but the legal-move list names pieces by
  their first cell, an agreement test must name the move's piece before comparing it with the list.
- **Erosion Painter device rows** (R02-G23-10, 2026-11-29). `python3 scripts/check_device_rows.py --experience
  r02-g23.erosion-painter` (release step `device-rows-r02-g23`, tests `ErosionPainterDeviceRowsCheckTests`, 8) checks
  the definition (rows ERO-D1 … ERO-D8, 12 device scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G23
  rows and the open {device} tasks of features 521 … 529; nothing contacts a device.
- **Erosion Painter in-app integration** (R02-G23-09, 2026-11-29). Host: schema examples (8; the `ErosionPainter`
  filter now runs 327 tests in 27 suites). Simulator: identifier tests (5; 82 tests in the suite). App: `EROPlayUITests`
  (2) and `EROReplayUITests` (1) in the serial chunk `f4` (`python3 scripts/release_check.py --only
  app-build-for-testing-ios27 app-ui-ios27-f4`; play 83 s, relaunch 142 s, replay 82 s), four app unit tests. Lesson:
  an identifier may legitimately sit on two branches that are never shown together (Erosion's `failure` line and
  explanation); the identifier test counts that name twice and checks the two branch conditions in the source instead
  of renaming a shipped identifier.
- **Erosion Painter visual golden and solver regression** (R02-G23-08, 2026-11-29). Host:
  `ErosionPainterRegressionSolverTests` (17 tests: all 100 levels in 10 groups match their witnesses and re-solve
  exactly within 20,000 arrangements; eighteen alterations named on levels 1, 41 and 81) and
  `ErosionPainterRegressionGoldenTests` (13 tests over the 17 pinned descriptions in `golden-frames.json`, rewritten
  only with `EROSION_PAINTER_WRITE_GOLDEN=1`); the `ErosionPainter` filter now runs 319 Swift Testing tests in 26
  suites (about 50 s). Simulator: `ErosionPainterExperienceTests` now runs 77 (the 17 golden frames rendered against
  their descriptions, 3 memory tests; the 16 MB bound asserted alone with
  `TEST_RUNNER_EROSION_PAINTER_MEMORY_ISOLATED=1`, 12 cycles 28.7 to 29.1 MB). Local:
  `python3 scripts/erosion_painter_regression.py` (`--dry-run`, `--skip-simulator`); CI: "Erosion Painter regression
  (host)" in round-two half b. Lesson: a failed frame's broken mark can sit wholly behind a later element (level 1's
  canyon cell lies behind the board's far edge), so no point passes the feature-523 clearance search even at level-2;
  the golden test checks the mark on a level-2 redraw and, with no clear point, requires broken pixels in the frame.
- **Erosion Painter persistence and replay** (R02-G23-07, 2026-11-29). Host: traces, reconciliation, schema 3,
  persistence and replay-catalog tests in the `ErosionPainter` filter (289 Swift Testing, 37 XCTest; 500 round trips,
  schema 1/2 migrations, 200 honest and edited saves, all 100 witness traces replayed to their fingerprints).
  Simulator: `ErosionPainterExperienceTests` (70 tests, replay included). Lesson: the T-002 and T-003 drafts came from
  one agent in two hand-over stages, so the lead could still install, test and commit each task on its own.
- **Erosion Painter rule kernel** (R02-G23-01, 2026-11-28). `swift test --package-path Packages/ExperiencesRound02
  --filter ErosionPainter` (56 tests: 37 XCTest in three classes and 19 Swift Testing in two suites, about 5 s): level
  checks and the stored form, the erosion against an independent reference over 500 seeded runs with the material
  ledger exact after every edit and epoch, 500 seeded traces replaying exactly, the puzzle contract (200 walks) and nine
  boundary invariants. Erosion Painter joins the local round-two chunk 1 (`VoxelOrigami|MyceliumArchitect|ErosionPainter`)
  and CI's round02-host-tests half b. Lesson: timing baselines run while five agents drafted failed two wall-clock
  asserts; rerun them alone (a new attempt name), never with agents working.
- **Mycelium Architect device rows** (R02-G22-10, 2026-11-28). `python3 scripts/check_device_rows.py --experience
  r02-g22.mycelium-architect` (release step `device-rows-r02-g22`, tests `MyceliumArchitectDeviceRowsCheckTests`, 8)
  checks the definition (rows MYC-D1 … MYC-D8, 12 device scenarios) against the scenario manifest, the ledger's
  DEV1/2/3-R02-G22 rows and the open {device} tasks of features 511 … 519; nothing contacts a device.
- **Mycelium Architect in-app integration** (R02-G22-09, 2026-11-28). Host: schema examples (8). Simulator: identifier
  tests (81 tests in the suite). App: `MYCPlayUITests` (2) and `MYCReplayUITests` (1) in the serial chunk `e4`
  (`python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-e4`), four app unit tests. Lesson:
  grep `Apps/VisualCore/Tests/UI` for a namespace before naming UI test classes; `MA` was already Microscopic Aurora's,
  and a repeated class name would break the whole UI test target.
- **Mycelium Architect visual golden and solver regression** (R02-G22-08, 2026-11-28). Host:
  `MyceliumArchitectRegressionSolverTests` (16 tests: all 100 levels in 10 groups match their witnesses and re-solve
  exactly within 20,000 arrangements; sixteen alterations named on levels 1, 41 and 81, about 2 s per group) and
  `MyceliumArchitectRegressionGoldenTests` (13 tests over the 17 pinned descriptions in `golden-frames.json`, rewritten
  only with `MYCELIUM_ARCHITECT_WRITE_GOLDEN=1`); the `MyceliumArchitect` filter now runs 33 XCTest and 316 Swift Testing
  tests. Simulator: `MyceliumArchitectExperienceTests` now runs 76 (the 17 golden frames rendered against their
  descriptions, 12 memory cycles, the bound asserted alone with `TEST_RUNNER_MYCELIUM_ARCHITECT_MEMORY_ISOLATED=1`).
  Local: `python3 scripts/mycelium_architect_regression.py` (`--dry-run`, `--skip-simulator`); CI: "Mycelium Architect
  regression (host)" in round-two half b. Lesson: a wait loop that greps for its own pattern with `pgrep -f` matches
  its own command line and never ends; wait on a log marker instead.
- **Mycelium Architect persistence and replay** (R02-G22-07, 2026-11-28). Host: the `MyceliumArchitect` filter now
  runs 33 XCTest and 287 Swift Testing tests (about 18 s): reconciliation (27: every witness verifies, edited results
  dropped and counted, net traces over undo and redo), progress with traces (25), persistence (9 functions, 41 cases:
  500 round trips, 100 schema-1 and 100 schema-2 migrations, 200 reconciled saves, the daily level by date) and the
  replay catalog (every certified level won then replayed against its witness fingerprints, 10 groups). Simulator:
  `MyceliumArchitectExperienceTests` now runs 69 (6 replay tests through the presenter). Lesson: zsh does not split a
  `$LIST` of file names in a `for` loop; copying agent files needs the names written out.
- **Mycelium Architect polish and accessibility** (R02-G22-06, 2026-11-28). Host: the `MyceliumArchitect` filter now
  runs 33 XCTest and 236 Swift Testing tests (about 17 s): feedback plans (12: every action, refusal code, win and
  failure kind compared word for word), lights (9: a scripted win and seven flicker patterns sampled every 1/60 s, at
  most 3 half-range crossings per second and every half-range fade ≥ 0.4 s under Reduce Flashing), sound recipes (7:
  every reachable recipe of the 100 levels valid) and glow shell levels (nil levels give the feature-513 mesh bit for
  bit). Simulator: `MyceliumArchitectExperienceTests` now runs 63 (13 accessibility tests: labels and values, level 1
  won through accessibility operations, still frames under both reductions, the sound state table, equal feedback logs
  at every tier and in the fallback). Lesson: level 1's certified plan is a single seed, so a test that needs a cell
  change takes the puzzle's first legal nutrient placement instead of searching the plan.
- **Mycelium Architect progression and player teaching** (R02-G22-05, 2026-11-27). Host: the `MyceliumArchitect`
  filter now runs 33 XCTest and 205 Swift Testing tests (about 16 s): hints (30: exact hints from every opening win all
  100 levels with the certified count, 200 seeded reachable states, 500 seeded failures over all four causes, off-path
  searches against a brute force, the 2,000-arrangement work bound — at most 168 judged in practice), progress (20:
  tutorial steps, stars and frontier, the daily level × 11 over 2026 … 2036) and progression in the adapter (13:
  controls, refusals, schema 2 and the migration of a schema-1 payload of every level). The certified plans in the hint
  tests are read from the witness files, which keeps them fast. Simulator: `MyceliumArchitectExperienceTests` now runs
  50 (11 teaching tests). Lesson: with progression, `level.next` from an unwon opening is refused, so the preview and
  gesture wiring tests now win the level's certified plan first.
- **Mycelium Architect gameplay spatial interaction** (R02-G22-04, 2026-11-27). Host: the `MyceliumArchitect` filter
  now runs 33 XCTest and 140 Swift Testing tests (about 14 s): preview and orbit (10: orbit bounds and the 5 % fit at 203
  cameras, 200 previews equal the play's own result, digest untouched by tool, preview, inspection and orbit), picker
  (7: 500 seeded cases against an independent projection), gesture controller (17: taps, presses, seed and unseed
  drags, scrubs, orbit, cancels, outside playing, 200 previews) and panel wins (4: all 100 witnesses through panel
  actions within budget). Simulator: `MyceliumArchitectExperienceTests` now runs 38 (9 wiring tests: scripted pointer
  events through the presenter). Lessons: the 0.4·s sprouts end only 0.04·s beyond the 0.36·s root cap, so the root
  must outrank them inside the cap or a seed drag cannot start on a seeded level; a horizontal scan finds too few
  gauge points under a yawed orbit, so tests sample along the projected plate axis.
- **Mycelium Architect hero renderer** (R02-G22-03, 2026-11-27). Host: adapter, geometry and shader tests in the
  `MyceliumArchitect` filter (33 XCTest, 102 Swift Testing). Simulator: `MyceliumArchitectExperienceTests` (29 tests:
  frames of levels 1, 21, 41, 61, 81 at each tier against the CPU reference, fallback, tiers, identity). Lesson: the
  first simulator run failed because spores drawn over the caps hid every measurable cap point at the richer tiers;
  decoration is now drawn beneath the caps.
- **Mycelium Architect content pipeline** (R02-G22-02, 2026-11-27). `swift test --package-path
  Packages/ExperiencesRound02 --filter MyceliumArchitect` (95 tests: 33 XCTest, 62 Swift Testing, about 6 s): the sites
  extension with a pinned fingerprint, the solver against an independent enumeration on the two smallest levels per
  band, the generator, the witnesses (damaged, edited and newer refused) and the catalog in 20 groups of 5 (byte-identical
  witness files, pinned digest, progression, content and novelty boundaries). Witnesses are rewritten only with
  `MYCELIUM_ARCHITECT_WRITE_WITNESSES=1 swift test --no-parallel --filter MyceliumArchitectCatalogTests` (the stored-file
  tests of that run fail because they read before the writes; the next run is the check).
- **Mycelium Architect rule kernel** (R02-G22-01, 2026-11-27). `swift test --package-path Packages/ExperiencesRound02
  --filter MyceliumArchitect` (50 tests: 33 XCTest in three classes and 17 Swift Testing in two suites, about 4 s):
  level checks and the stored form, the growth against an independent reference over 500 seeded runs, 500 seeded traces
  replaying exactly, the puzzle contract (200 walks) and nine boundary invariants. Mycelium Architect joins the local
  round-two chunk 1 (`VoxelOrigami|MyceliumArchitect`) and CI's round02-host-tests half b.
- **Binary Gardens device rows** (R02-G21-10, 2026-11-27). `python3 scripts/check_device_rows.py --experience
  r02-g21.binary-gardens` (release step `device-rows-r02-g21`, tests `BinaryGardensDeviceRowsCheckTests`, 8) checks
  the definition (rows BG-D1 … BG-D8, 12 device scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G21
  rows and the open {device} tasks of features 501 … 509; nothing contacts a device.
- **Binary Gardens in-app integration** (R02-G21-09, 2026-11-27). Host: schema examples (8). Simulator: identifier
  tests (87 tests in the suite). App: `BGPlayUITests` (2) and `BGReplayUITests` (1) in the serial chunk `d4`
  (`python3 scripts/release_check.py --only app-build-for-testing-ios27 app-ui-ios27-d4`), four app unit tests. Lessons:
  a SwiftUI segmented picker's segments ignored XCUITest taps, so panels the interface tests drive use buttons; read the
  build-for-testing step's status before the UI errors, since a failed build leaves the old test binary in place.
- **Binary Gardens regression net** (R02-G21-08, 2026-11-27). Host: solver regression (15: ten groups of ten levels
  and thirteen alterations on levels 1, 41, 81), golden descriptions (13, 17 pinned frames). Simulator: golden frames
  (4, level 25's tilt pip included) and memory (12 cycles; the 16 MB bound only with
  `TEST_RUNNER_BINARY_GARDENS_MEMORY_ISOLATED=1`), 82 tests in the suite. `python3 scripts/binary_gardens_regression.py`
  runs both parts (`--dry-run`, `--skip-simulator`); CI half b has the step "Binary Gardens regression (host)".
- **Binary Gardens persistence and replay** (R02-G21-07, 2026-11-27). Host: reconciliation (19), progress traces (24),
  replay core (8), persistence (500 round trips, 100 + 100 migrations, 200 seeded saves, determinism), the replay
  catalog (100 levels in 10 groups, each step against the witness fingerprints); the `BinaryGardens` filter now runs 318
  tests in 30 suites. Simulator: 6 replay tests (75 in the suite). Lesson: results keep their schema-2 encoding when
  untraced, so the progress tests that pin exact JSON pass unchanged while schema 3 adds traces.
- **Binary Gardens polish and accessibility** (R02-G21-06, 2026-11-27). Host: feedback plan (13), lights (9: a
  scripted win and adversarial flicker sampled every 1/60 s), sound recipe (6), geometry bloom levels (2); the
  `BinaryGardens` filter now runs 275 tests in 26 suites. Simulator: 13 accessibility tests (69 in the suite), the
  render test's won bloom read after one settling frame. Lessons: on level 1 only star 2 is adjustable, so tests that
  change a star's ring select star 2; a test that sends a fractional value must pick a control that takes values
  (`clock.show [24.5]`); when every world already blooms, the won fade is checked by the drawn won level, not pixels.
- **Binary Gardens teaching and progression** (R02-G21-05, 2026-11-27). Host: hints (29: exact hints from every
  opening win all 100 levels with the certified count; 200 seeded reachable states; an off-path brute force; 500 seeded
  failures over all five causes; the work bound), progress (19), progression core (13: controls, refusals, practice,
  daily, schema 2, migration 1 → 2 of all 100 levels), the updated adapter and scenarios (manifest regenerated); the
  `BinaryGardens` filter now runs 245 tests in 23 suites. Simulator: 11 teaching tests (56 in the suite). Lesson: the
  level generation that hint tests share is cached per process, so a parallel run reports long per-test times while
  each test alone stays under 10 s; daily constants in tests are derived from the date arithmetic (2026-12-03 → 69).
- **Binary Gardens gameplay spatial interaction** (R02-G21-04, 2026-11-27). Host: picker (7, against an independent
  pick), previews (3), the gesture controller (6), the orbit camera in view at the orbit corners and seven aspects,
  materials 38 … 41, and panel wins (20 groups of 5 levels, one panel action per witness action, undo and redo on levels
  1, 50 and 100); the `BinaryGardens` filter now runs 184 tests in 20 suites. Simulator: 14 gesture wiring tests through
  the presenter's pointer entry (44 tests in the suite). Lesson: on small views a star's pip row lies within 12 points
  of its disc centre, so the wiring tests press stars on a 1,200 × 800-point view and confirm every touch with the
  picker first.
- **Binary Gardens hero renderer** (R02-G21-03, 2026-11-27). Host: snapshot (5), shader sources (18), scene geometry
  (17), adapter (15), renderer purity (200 seeded snapshots), scenarios (7); the `BinaryGardens` filter now runs 157
  tests. The kernel's invariant scans now read a fixed list of ten files (five in `Core/`, five in `Core/Content`).
  Simulator (`--only-testing BinaryGardensExperienceTests`, 30 tests): frames of levels 1, 21, 41, 61, 81 at three tiers
  against the CPU reference, fallback, resize, memory warning, Reduce Motion, failure marks and the won bloom. Lesson:
  a switch expression whose case value spans two lines with `+` did not compile as an implicit return in the iOS
  build; the refusal words use explicit returns.
- **Binary Gardens content pipeline** (R02-G21-02, 2026-11-27). The `BinaryGardens` filter now runs 93 tests in ten
  suites (about 20 s): phase step (the feature-501 fingerprint pinned before the change), solver (an independent
  enumeration agreeing with each plan's depth, a separation detour), generator, witness and catalog (100 witness files
  byte for byte in 20 groups of five, the pinned digest, content and novelty boundaries). Lesson: feature 501's
  invariant scan counts the files in `Core/`, so the content pipeline went into `Core/Content` instead of changing a
  recorded test.
- **Binary Gardens rule kernel** (R02-G21-01, 2026-11-27). `swift test --package-path Packages/ExperiencesRound02
  --filter BinaryGardens` (41 tests in five suites, about 4 s): level checks and the stored form, the sky against an
  independent reference over 500 seeded runs (cosine table, positions, milliflux, bands, lethal walk, cyclic window,
  judge), 500 seeded traces replaying exactly, the puzzle contract (200 walks, 120 moves on the largest level) and nine
  boundary invariants. Binary Gardens joins the local round-two chunk 2 (`MoonlitMechanism|AcousticConstellator|
  HarmonicBridges|BinaryGardens`, the lightest) and CI's round02-host-tests half b.
- **Mushroom Weather device rows** (R02-G20-10, 2026-11-27). `python3 scripts/check_device_rows.py --experience
  r02-g20.mushroom-weather` (release step `device-rows-r02-g20`, tests `MushroomWeatherDeviceRowsCheckTests`, 8)
  checks the definition (rows MW-D1 … MW-D8, 12 device scenarios) against the scenario manifest, the ledger's
  DEV1/2/3-R02-G20 rows and the open {device} tasks of features 491 … 499; nothing contacts a device. The rows were
  adapted from Microscopic Aurora's definition, with the touch, stress, VoiceOver and journey rows rewritten for the
  gestures of feature 494 and the pod, vent and moonlight panel.
- **Mushroom Weather in the app** (R02-G20-09, 2026-11-27). Host: `MushroomWeatherSchemaExampleTests` (8 tests).
  Simulator: `MushroomWeatherIdentifierTests` (6 tests; 53 pinned names, each once; the suite now runs 75). App: four
  AppModelTests (stored examples, candidate availability, level 1 through the registry and engine, the `MW` pins against
  the Core; 155 → 159 app unit tests) and the interface chunk `c4` (`MWPlayUITests`, `MWReplayUITests`: 3 tests in 304 s
  including four app launches). Lesson: the canvas says "Every colony ended the run in its band." while "Every colony
  stayed in its band." is only the VoiceOver announcement, which interface tests cannot read; the spec was corrected to
  the text as built before the tests were pinned.
- **Mushroom Weather visual golden and solver regression** (R02-G20-08, 2026-11-27). Host:
  `MushroomWeatherRegressionSolverTests` (15 tests, 115 cases, about 4 s: all 100 levels in ten groups — level, witness
  replay winning on exactly the final run with per-action fingerprints and digests, the minimal plan with the
  counterexample and nearest miss within the work bound — and the twelve alterations named), `…RegressionGoldenTests`
  (13: the 16 golden frame descriptions against `golden-frames.json`, the one-quantum fallback, the digest self-check,
  every kind of manifest damage named). Simulator: `…RegressionGoldenFrameTests` and `…RegressionMemoryTests` (12
  cycles within 16 MB when run alone with `TEST_RUNNER_MUSHROOM_WEATHER_MEMORY_ISOLATED=1`; 69 tests in the suite).
  Local: `python3 scripts/mushroom_weather_regression.py`; CI step "Mushroom Weather regression (host)" in half b.
- **Mushroom Weather persistence and replay** (R02-G20-07, 2026-11-27). Host: `MushroomWeatherReconciliationTests`
  (19: net traces over undo and redo, every witness trace verified, edited stars, actions spent, steps and illegal,
  failing, run-less or over-long traces dropped and counted), `…ProgressTests` (traces, drop, legacy decoding),
  `…PersistenceTests` (9 functions: 500 seeded round trips, schema 1 and 2 migrations for 100 states each, 200 edited
  saves) and `…ReplayCatalogTests` (every certified level won, then replayed step by step to its witness's
  fingerprints, in 10 groups); the adapter (schema 3, 18 controls, a new replay suite), progression and scenario suites
  follow (manifest regenerated); 281 tests in the filter. Simulator: `…ReplayTests` (4: replay through the panel,
  refusals during replay, the dropped-results announcement once, the saved sound choice; 63 in the suite). Lesson: the
  traced results and the replay mode cannot be installed apart from the adapter and the feedback plan (the mode switch
  must stay exhaustive), so the core was installed in one step and each task's check ran on its own suites.
- **Mushroom Weather polish and accessibility** (R02-G20-06, 2026-11-27). Host: `MushroomWeatherFeedbackPlanTests`
  (9: texts, kinds and haptics exact for pod, vent and moonlight actions, undo, redo, every refusal code bare and
  prefixed, wins in campaign and practice, failures of all three kinds, level and mode changes), `…LightsTests` (8: a
  scripted win and adversarial flicker sampled at 1/60 s stay within 3 half-range crossings per second and fade over
  at least 0.4 s under Reduce Flashing) and `…SoundRecipeTests` (9: pure recipes, whole-cycle loops, a fifth against a
  3 Hz beat). Simulator: `…AccessibilityTests` (12: labels and values, adjustable selection, level 1 won through
  accessibility operations with every step announced, still frames, the sound state table, the fallback's won fade;
  59 in the suite). The teaching tests now expect the feedback plan's refusal sentences, and the won render test
  settles the lights with one still a second later, as Microscopic Aurora's did.
- **Mushroom Weather teaching and progression** (R02-G20-05, 2026-11-27). Host: hints (exact hints from every opening
  win all 100 levels; 200 seeded reachable states; an off-path brute force; 500 seeded failures plus constructed mold
  levels), progress (20), progression core (11: controls, refusals, practice, daily, schema 2, migration 1 → 2), the
  updated adapter and scenarios (manifest regenerated). Simulator: 10 teaching tests (47 in the suite). Lessons: the
  witness can be longer than the two-action search, so exact hints follow the witness while on its way; a test's
  hand-computed daily level was wrong (30 for 13), so daily constants in tests should be derived or checked with a
  one-line script before pinning.
- **Mushroom Weather gameplay spatial interaction** (R02-G20-04, 2026-11-27). Host: picker (500 seeded points over three
  orbits against an independent pick, drop, moon and cycle rule), geometry with the orbit camera in view at the orbit
  corners and seven aspects and the preview equal to the kernel's run, the gesture controller (500 seeded scripts at
  three sizes and three orbits on playing, won and failed plays) and panel wins (all 100 certified levels, one panel
  action per witness action, digests equal step by step). Simulator: 11 gesture wiring tests through the presenter's
  pointer entry (37 tests in the suite). Lessons: the panel's moonlight − / + choose a level and Set moonlight spends one
  action, so every certified witness maps to the panel one action at a time; the refusal text read prefixed engine codes
  as unknown until the mirror stripped `action.rule.`.
- **Mushroom Weather hero renderer** (R02-G20-03, 2026-11-27). Host: snapshot (5), shader sources (19), scene
  geometry (14), adapter and renderer purity (17), scenarios (7; regenerate the manifest with `UPDATE_SCENARIO_MANIFEST=1`).
  Simulator (`--only-testing MushroomWeatherExperienceTests`, 26 tests): frames of levels 1, 21, 41, 61, 81 at three
  tiers against the CPU reference at half the cycles run, fallback, resize, memory warning, Reduce Motion stills (pixels
  compared, not the shader time), failure marks on a failed stage, the won caps and identity. Lessons: the shader and
  geometry drafts encoded materials differently, so the geometry was rebuilt on the shader's table (one writer per
  contract); quads span ±1.25 of their shape with a transparent fringe, which is safe only because the forest draws with
  depth testing off (the window surface has no depth buffer); static test constants used from nonisolated helpers must
  be `nonisolated static let` or the simulator build fails.
- **Mushroom Weather content pipeline** (R02-G20-02, 2026-11-26). `swift test --package-path Packages/ExperiencesRound02
  --filter MushroomWeather` (91 tests in 11 suites, about 15 s): sites (refusals, the play's "not a site", stored form
  unchanged without sites), the solver (hand levels with known minima, an independent breadth-first search over the
  puzzle's moves reproducing the per-depth counts, the loss order changing only the work, the work bound), the
  generator (determinism, drawing order, band values, the filters and the neighbour rule), the witness (byte round
  trip, digests, an independent replay, damaged and edited files refused by reason) and the catalog (pinned digest,
  all 100 witnesses won, an independent enumeration on the two levels with the fewest sites per band, 20 byte-for-byte
  groups of 5). Witness files are written only with `MUSHROOM_WEATHER_WRITE_WITNESSES=1 swift test --no-parallel`;
  tests reading the files fail on that first write and pass on the next run. Lesson: the catalog builds in about 24 s
  in a debug build, so certification runs as 20 parallel groups of 5 levels.
- **Microscopic Aurora device rows** (R02-G19-10, 2026-11-26). `python3 scripts/check_device_rows.py --experience
  r02-g19.microscopic-aurora` (release step `device-rows-r02-g19`, tests `MicroscopicAuroraDeviceRowsCheckTests`, 8)
  checks the definition (rows MA-D1 … MA-D8, 12 device scenarios) against the scenario manifest, the ledger's
  DEV1/2/3-R02-G19 rows and the open {device} tasks of features 481 … 489; nothing contacts a device. The rows were
  adapted from Apsides Workshop's definition, with the touch, stress, VoiceOver and journey rows rewritten for the
  gestures of feature 484 and the well panel.
- **Microscopic Aurora in the app** (R02-G19-09, 2026-11-26). Host: `MicroscopicAuroraSchemaExampleTests` (7 tests).
  Simulator: `MicroscopicAuroraIdentifierTests` (5 tests; 48 pinned names, each once; the suite now runs 73). App: four
  AppModelTests (stored examples, candidate availability, level 1 through the registry and engine, the `MA` pins against
  the Core; 151 → 155 app unit tests) and the interface chunk `b4` (`MAPlayUITests`, `MAReplayUITests`: 3 tests in 287 s
  including four app launches). Lesson: level 1's journey through the panel is one Site + press and one sense toggle
  (the panel opens on the first site, strength 2, counterclockwise), so the pinned opening selection matters as much as
  the certified plan; both are pinned in `MA`.
- **Microscopic Aurora visual golden and solver regression** (R02-G19-08, 2026-11-26). Host:
  `MicroscopicAuroraRegressionSolverTests` (14: all 100 levels in ten groups — level, witness replay with per-action
  fingerprints and digests, the certified wells with the counted sets and nearest miss within the work bound — and the
  twelve alterations named), `…RegressionGoldenTests` (13: the 16 golden frame descriptions against
  `golden-frames.json`, the one-quantum fallback, the digest self-check, every kind of manifest damage named).
  Simulator: `…RegressionGoldenFrameTests` and `…RegressionMemoryTests` (12 cycles within 16 MB when run alone with
  `TEST_RUNNER_MICROSCOPIC_AURORA_MEMORY_ISOLATED=1`). Local: `python3 scripts/microscopic_aurora_regression.py`; CI step
  "Microscopic Aurora regression (host)". Lesson: a group test that went through the adapter's certification and then
  called the solver again solved each band-5 level twice (16 s); building the certified candidate directly and solving
  once brought the slowest group under 9 s.
- **Microscopic Aurora persistence and replay** (R02-G19-07, 2026-11-26). Host: `MicroscopicAuroraReconciliationTests`
  and `…ProgressTests` (41 together: net traces from records with undo and redo, honest results kept, edited stars,
  actions spent, steps and over-long traces dropped and counted), `…PersistenceTests` (9 functions, 39 cases: 500
  seeded round trips, schema 1 and 2 migrations for 100 states each, 200 edited saves) and `…ReplayCatalogTests` (6
  functions, 15 cases: every certified level won, then replayed step by step to its stored fingerprints; the replay
  refusals and the saved-replay prefix rule); the adapter and scenario suites follow schema 3 (manifest regenerated).
  Simulator: `…ReplayTests` (4: replay through the panel, refusals in words, the saved sound choice, the dropped-results
  announcement). Lesson: the first persistence case certifies the levels it opens (about 6 s locally), so the round
  trips are grouped by 25 and later groups reuse the cached certification.
- **Microscopic Aurora polish and accessibility** (R02-G19-06, 2026-11-26). Host: `MicroscopicAuroraFeedbackPlanTests`
  (7: announcement texts, kinds and haptics exact for placements, removals, undo, redo, every refusal code bare and
  prefixed, wins and failures of all four kinds, level and mode changes), `…LightsTests` (10: a scripted win and
  adversarial flicker sampled at 1/60 s stay within 3 half-range crossings per second and fade over at least 0.4 s
  under Reduce Flashing) and `…SoundRecipeTests` (10: pure recipes, whole-cycle loops, consonant intervals against a
  3 Hz beat). Simulator: `…AccessibilityTests` (labels and values, adjustable selection, level 1 won through
  accessibility operations with every step announced, still frames, the sound state table, the fallback's won fade).
  Lesson: the won look now fades in by the frame clock, so a render test that draws every frame at time 0 needs one
  settling frame a second later before it checks the won frame.
- **Microscopic Aurora progression and player teaching** (R02-G19-05, 2026-11-26). Host:
  `MicroscopicAuroraHintsTests` (5 functions, 261 cases: exact hints win all 100 levels from the start, 200 seeded
  reachable states get hints the kernel accepts, off-path states agree with an unbounded brute force, 500 seeded
  failures explained truly), `…ProgressTests` (18: tutorial steps by witness plays, stars, frontier, the daily level
  over 2026 … 2036), `…ProgressionCoreTests` (11: the twelve controls, refusals, campaign, practice and daily rules,
  digest, schema 2 round trip, migration from schema 1, a newer schema refused); the adapter and scenario suites follow
  `level.next` to the next open level (the manifest regenerated with `UPDATE_SCENARIO_MANIFEST=1`). Simulator:
  `…TeachingTests` drive the panel's tutorial, hints, failure text, stars and modes. Lesson: a full 1,200-set hint
  search costs several seconds in a debug build, so the seeded-state test runs one state per case.
- **Microscopic Aurora gameplay spatial interaction** (R02-G19-04, 2026-11-26). Host: `MicroscopicAuroraPickerTests`
  (5; an independent pick, drop and tick rule on 500 seeded points over certified levels and three orbits),
  `…GestureControllerTests` (6; 500 seeded scripted taps, well drags and scrubs against an independent expectation at
  playing, won and failed plays), `…PanelWinTests` (2; all 100 certified levels won through panel placements in 20
  groups of 5, plus panel undo and redo), and the scene geometry (19) and shader source (18) suites, which add the orbit
  camera, the scrubber, the previewed swim and materials 20 and 21. Simulator: `…GestureWiringTests` (10) drive the
  presenter's pointer entry. Lesson: levels 1 … 20 have at most three sites, so a test that fills every slot and still
  needs a free site searches levels 21 … 30.
- **Microscopic Aurora hero renderer** (R02-G19-03, 2026-11-26). Host: shader sources (17), scene geometry (12),
  adapter and renderer purity (17), scenarios (7; regenerate the manifest with `UPDATE_SCENARIO_MANIFEST=1`).
  Simulator (`--only-testing MicroscopicAuroraExperienceTests`): frames of levels 1, 21, 41, 61, 81 at three tiers
  against the CPU reference at half the ticks swum, fallback, resize, memory warning, failure marks, the won look and
  identity. Lessons: the invariant tests' time and purity scans now name the kernel files, so the presentation sources
  stay outside them; the frame check states the swimmer order so a bunched swarm cannot exclude every check point.
- **Microscopic Aurora content pipeline** (R02-G19-02, 2026-11-26). The `MicroscopicAurora` filter adds
  `MicroscopicAuroraSitesTests` (7), `…SolverTests` (9, an independent enumeration agreeing with each plan's depth, set
  counts and nearest miss), `…GeneratorTests` (10, the drawing order re-derived independently), `…WitnessTests` (7) and
  `…CatalogTests` (8: the 100 witness files byte for byte in 20 groups of 5, pinned digest, progression, the independent
  enumeration on two levels per band); regenerate the files only with `MICROSCOPIC_AURORA_WRITE_WITNESSES=1 swift test
  --no-parallel`. Lessons: the generator's ranges were measured on a prototype over the real manifest first (a
  three-well band 5 cost up to 11.5 s per level and was replaced by two wells over six sites); the solver tests found
  the nearest miss counting the winning depth's misses (fixed before any witness was written); well sites were added to
  the kernel because the full placement space (about 9,100 per slot) cannot be proved minimal within any test budget.
- **Microscopic Aurora rule kernel** (R02-G19-01, 2026-11-26). `swift test --package-path Packages/ExperiencesRound02
  --filter MicroscopicAurora` (38 tests in six suites): level checks and the stored form, the swim against an
  independent reimplementation of the tick law on 500 seeded swims (every position at every tick, densities, lit cells,
  coverage, groups, coherence and the judge), the rim, coincident swimmers, threshold, coverage and coherence one step
  either side, the play (500 seeded traces replayed, undo and redo by fingerprint, every refusal in order), the puzzle
  contract against the play on 200 walks and the nine source invariants. The fixtures draw bunched swarms with a small
  drift in a wide enclosure, so about 3.5 draws make one fixture (500 in about 3.7 s); the tests build them once in a
  static. Lessons: the invariant tests found that the Codable path accepted a stored level edited to schema 0 (now
  refused, as `decode` does); a well's full move list reaches about 9,100 placements at radius 11, far above R02-F23's
  branching budget of 1,024, so certification (R02-G19-02) searches a narrowed set of candidate cells.
- **Apsides Workshop device rows** (R02-G18-10, 2026-11-26). `python3 scripts/check_device_rows.py --experience
  r02-g18.apsides-workshop` (release step `device-rows-r02-g18`, tests `ApsidesWorkshopDeviceRowsCheckTests`, 8)
  checks the definition (rows AW-D1 … AW-D8, 12 device scenarios) against the scenario manifest, the ledger's
  DEV1/2/3-R02-G18 rows and the open {device} tasks of features 471 … 479; nothing contacts a device. The rows were
  adapted from Celestial Eclipse Lab's definition, with the touch row rewritten for the gestures of feature 474.
- **Apsides Workshop in the app** (R02-G18-09, 2026-11-26). Host: `ApsidesWorkshopSchemaExampleTests` (7 tests).
  Simulator: `ApsidesWorkshopIdentifierTests` (5 tests; 46 pinned names, each once; the suite now runs 75). App: four
  AppModelTests (stored examples, candidate availability, level 1 through the registry and engine, the `AW` pins against
  the Core; 147 → 151 app unit tests) and the interface chunk `a4` (`AWPlayUITests`, `AWReplayUITests`: 3 tests in 290 s
  including four app launches). Lesson: the release-check log of an app unit run does not list test names, so the new
  tests are confirmed by the count rising by exactly the number added (147 → 151).
- **Apsides Workshop regression net** (R02-G18-08, 2026-11-26). Host: `ApsidesWorkshopRegressionSolverTests` (14
  tests: 100 witnesses replayed and re-planned within the counted work bound, twelve named alterations) and
  `ApsidesWorkshopRegressionGoldenTests` (12 tests over the 16 pinned frame descriptions). Simulator:
  `ApsidesWorkshopRegressionGoldenFrameTests` and `ApsidesWorkshopRegressionMemoryTests` (alone with
  `TEST_RUNNER_APSIDES_WORKSHOP_MEMORY_ISOLATED=1`: 12 cycles from 28.96 MB, at most 0.42 MB growth; the suite now runs
  70). Local: `python3 scripts/apsides_workshop_regression.py`; CI step "Apsides Workshop regression (host)". Lesson:
  the certifying search is bounded at 16,000 orbits, so the 100-level solver regression finishes in under a second;
  its log was checked for all 10 groups of 10 cases before the time was trusted.
- **Apsides Workshop persistence and replay** (R02-G18-07, 2026-11-26). Host: `ApsidesWorkshopReconciliationTests`
  (13 tests: every certified witness trace verifies; edited stars, actions spent, trace steps, play-less and overlong
  traces are dropped and counted), `ApsidesWorkshopReplayCoreTests` (8 tests: stored traces, replay rules and codes, a
  mid-replay save restored or refused `damaged`, migrations 1 → 3 and 2 → 3, the sound setting never digested),
  `ApsidesWorkshopPersistenceTests` (500 round trips, 100 migrations, 200 reconciled saves) and
  `ApsidesWorkshopReplayCatalogTests` (all 100 levels won then replayed against their witness fingerprints); the
  `ApsidesWorkshop` filter runs 253 tests. Simulator: `ApsidesWorkshopReplayTests` (4 tests through the presenter; the
  suite now runs 64). Lesson: with the adapter drafted first in a scratch copy, four agents (traces and
  reconciliation, schema-3 core tests, persistence and catalog tests, simulator replay tests) worked against it and the
  contract at once, and every suite passed at its first lead run; a parameterised catalog test that finishes in a
  fraction of a second is checked in its log for every case before it is trusted.
- **Apsides Workshop polish and accessibility** (R02-G18-06, 2026-11-26). Host: `ApsidesWorkshopFeedbackPlanTests`
  (7 tests: plans compared word for word over periapsis and size tunings, undos, redos, every refusal code bare and
  prefixed, all five failure kinds from real level openings, campaign, practice and daily wins, level and mode
  changes), `ApsidesWorkshopLightsTests` and `ApsidesWorkshopSoundRecipeTests` (20 tests: a scripted win and
  adversarial flicker sampled at 60 Hz, the audition over every size and eccentricity and the ambient recipe as pure
  functions); the `ApsidesWorkshop` filter runs 221 tests. Simulator: `ApsidesWorkshopAccessibilityTests` (13 tests:
  labels and values, the adjustable pending orbit, level 1 won through accessibility operations, recorded feedback,
  still frames under Reduce Motion and Reduce Flashing, the won fade in the shader and fallback paths, the sound state
  table; the suite now runs 60). Lesson: a test copied from another game's model can carry that game's visual
  assumption — Apsides' unlit won look only marks gauges met, which a winning orbit's gauges already are, so the
  fallback frame cannot change; check what the won flag actually recolours before asserting a pixel change.
- **Apsides Workshop teaching and progression** (R02-G18-05, 2026-11-25). Host: `ApsidesWorkshopHintsTests` (exact
  hints from every opening win all 100 levels and equal the witness's tunings, `plan(_:)` equal to `plan(_:from:)` at
  the opening with the same proof and work; 200 seeded states whose hints the kernel accepts; 500 seeded failures
  explained against a judge written in the test), `ApsidesWorkshopProgressTests` (17: a 100-level script, tutorial
  walks, the daily level over 2026 … 2036 and 100 consecutive days, impossible dates) and
  `ApsidesWorkshopProgressionCoreTests` (10: new controls and refusals, practice and daily rules, schema 2 and the
  migration from 1); the scenario manifest regenerated with `UPDATE_SCENARIO_MANIFEST=1`; the `ApsidesWorkshop` filter
  runs 194 tests. Simulator: `ApsidesWorkshopTeachingTests` (10; the suite now runs 47). Lesson: four agents drafted the
  solver entry, progress, adapter and panel in parallel isolated copies against one contract, and every suite passed at
  its first lead run; the contract file (`contracts/api.md`) named each signature, which is what made that work.
- **Apsides Workshop gestures** (R02-G18-04, 2026-11-25). Host: `ApsidesWorkshopPickerTests` (seeded touches against
  an independent pick order: orbiter +8, size handle and knob +12, loop band 10 points),
  `ApsidesWorkshopGestureControllerTests` (6 tests: 500 seeded scripts of knob, size and crank drags, taps and orbits
  at playing, won and failed plays, 3 view sizes and 3 orbits against an independent expectation; thresholds at their
  edges; invalid orbits explained once per turn) and `ApsidesWorkshopPanelWinTests` (all 100 levels won through the
  pending orbit, Set periapsis and Set size within each budget). Simulator: `ApsidesWorkshopGestureWiringTests` (11
  tests through the presenter's pointer entry; the suite now runs 37). Lessons: the orbiter is drawn last and covers
  the handle it sits on, so a knob gesture is tested with tick T/2 shown and a size gesture with tick 0; the wiring
  review found the panel explaining an invalid Set result while the other Set button was enabled, so the reason now
  describes only the pending orbit and each Set button is enabled on its own resulting orbit.
- **Apsides Workshop hero renderer** (R02-G18-03, 2026-11-25). Host: shader sources (17), scene geometry (12), adapter
  and renderer purity (17) and scenarios (6, the 94-scenario manifest regenerated with `UPDATE_SCENARIO_MANIFEST=1`).
  Simulator (`--only-testing ApsidesWorkshopExperienceTests`, 26 tests): frames of levels 1, 21, 41, 61, 81 at three
  tiers against the CPU reference at the shown tick T/2 (the apoapsis, so the orbiter never covers the star's check
  point), fallback, resize, memory warning, Reduce Motion and Flashing, a failure marked broken, a won level lit,
  identity. Lesson: an engine refusal reaches the shell as `action.rule.<code>`, so a test comparing the bare rule code
  fails; compare with the prefix, as the other games' simulator tests do.
- **Apsides Workshop content pipeline** (R02-G18-02, 2026-11-25). The `ApsidesWorkshop` filter now runs 87 tests in
  about 3 s: the solver's orbit lists against an independent enumeration and hand minima (including a two-tuning plan
  that must go knob first), the generator's draws and band profiles, the witness round trip and refusals, and the
  catalog (pinned digest, progression, a full-report enumeration on two levels per band, 100 witness files byte for
  byte, regenerated only with `APSIDES_WORKSHOP_WRITE_WITNESSES=1` and `--no-parallel`). Lesson: the opt-in write run
  also runs the read tests, which fail before the files exist; run it once to write, then once without the variable.
  The ranges were measured by a prototype first (all 100 entries certified, at most 13 731 orbits judged) and the real
  generator then measured again (13 900, band 3 mean 1.25), so the plan states the bound, not the prototype's figure.
- **Apsides Workshop rule kernel** (R02-G18-01, 2026-11-25). `swift test --package-path Packages/ExperiencesRound02
  --filter ApsidesWorkshop` (40 tests in five suites, about 3 s): level checks and the stored form, the fixed-point
  Kepler orbit against an independent `Double` solution within 2 sky units on 500 seeded orbits, every residual within
  2^−22, sectors on every boundary ray, shares, apsis readings, contact one sky unit either side and grazing, the judge
  recomputed independently, the play (500 seeded traces replayed, undo and redo by fingerprint, every refusal in
  order), the puzzle contract and the nine source invariants. Lesson: two agents independently found that the
  fixtures' known actions could pass through an invalid orbit (knob before size); the order is now size first when the
  winning eccentricity is not lower, so the orbit in between always keeps the lower eccentricity. Newton's first step
  often leaves the bracket at high eccentricity, so the bisection fallback decides E about 4 % of the time; the bound
  holds either way.
- **Celestial Eclipse Lab device rows** (R02-G17-10, 2026-11-25). `python3 scripts/check_device_rows.py --experience
  r02-g17.celestial-eclipse-lab` (release step `device-rows-r02-g17`, tests `CelestialEclipseLabDeviceRowsCheckTests`)
  checks the definition (rows CEL-D1 … CEL-D8, 12 device scenarios) against the scenario manifest, the ledger's
  DEV1/2/3-R02-G17 rows and the open {device} tasks of features 461 … 469; nothing contacts a device. The rows were
  written by adapting Starlit Cartouche's definition field by field and asserting no Starlit wording was left.
- **Celestial Eclipse Lab in the app** (R02-G17-09, 2026-11-25). Host: `CelestialEclipseLabSchemaExampleTests` (7
  tests). Simulator: `CelestialEclipseLabIdentifierTests` (41 pinned names, each once). App: four AppModelTests (stored
  examples, candidate availability, level 1 through the registry and engine, the `CEL` pins against the Core; 143 →
  147 app unit tests) and the interface chunk `z3` (`CELPlayUITests`, `CELReplayUITests`: 3 tests in 321 s including
  four app launches). Lesson: the panel used one identifier for two texts (the failure line and its explanation); the
  pinned list's once-each rule found it before any interface test depended on it.
- **Voxel Origami device rows** (R02-G15-10, 2026-11-24). `python3 scripts/check_device_rows.py --experience
  r02-g15.voxel-origami` (release step `device-rows-r02-g15`, tests `VoxelOrigamiDeviceRowsCheckTests`) checks the
  definition (rows VO-D1 … VO-D8, 12 device scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G15
  rows and the open {device} tasks of features 441 … 449; nothing contacts a device. The definition was ported from
  Moonlit Mechanism's and every row was then re-read against the voxel gestures (feature 444's tap, drag and double
  tap thresholds) and a grep for the old game's words (gear, lamp, shadow, re-seat) ran empty before the commit.
- **Moonlit Mechanism device rows** (R02-G14-10, 2026-11-24). `python3 scripts/check_device_rows.py --experience
  r02-g14.moonlit-mechanism` (release step `device-rows-r02-g14`, tests `MoonlitMechanismDeviceRowsCheckTests`) checks
  the definition (rows MM-D1 … MM-D8, 12 device scenarios) against the scenario manifest, the ledger's
  DEV1/2/3-R02-G14 rows and the open {device} tasks of features 431 … 439; nothing contacts a device. The row prefix
  follows the interface namespace (`MM`). When a definition is ported from another game, read each row's procedure
  against the new game's gestures: a re-seat is a double tap, not a drag (caught by the written plan's review).
- **Acoustic Constellator device rows** (R02-G13-10, 2026-11-24). `python3 scripts/check_device_rows.py --experience
  r02-g13.acoustic-constellator` (release step `device-rows-r02-g13`, tests `AcousticConstellatorDeviceRowsCheckTests`)
  checks the definition (rows ACN-D1 … ACN-D8, 12 device scenarios) against the scenario manifest, the ledger's
  DEV1/2/3-R02-G13 rows and the open {device} tasks of features 421 … 429; nothing contacts a device. The row prefix
  follows the interface namespace (`ACN`, since `AC` is Ambient Clock's).
- **Harmonic Bridges device rows** (R02-G12-10, 2026-11-23). `python3 scripts/check_device_rows.py --experience
  r02-g12.harmonic-bridges` (release step `device-rows-r02-g12`, tests `HarmonicBridgesDeviceRowsCheckTests`) checks the
  definition (rows HB-D1 … HB-D8, 12 device scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G12 rows
  and the open {device} tasks of features 411 … 419; nothing contacts a device. The written plan is generated from the
  checked JSON (procedure, pass and owner steps copied row by row), so the prose cannot drift from the definition.
- **Echo Cartographer device rows** (R02-G11-10, 2026-11-23). `python3 scripts/check_device_rows.py --experience
  r02-g11.echo-cartographer` (release step `device-rows-r02-g11`, tests `EchoCartographerDeviceRowsCheckTests`) checks
  the definition (rows EC-D1 … EC-D8, 12 device scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G11
  rows and the open {device} tasks of features 401 … 409 (T-R02G1104-011 is an 011, not an 012); nothing contacts a
  device. Ported from Backwards Aurora's definition with rows EC-D3 … EC-D8 and EC-D4's owner step rewritten for the
  cell, marker and claim controls (and the journey chunk named `t3`); a case-insensitive scan for the model game's
  words (band, reversal, section, swipe) found nothing left.
- **Backwards Aurora device rows** (R02-G10-10, 2026-11-23). `python3 scripts/check_device_rows.py --experience
  r02-g10.backwards-aurora` (release step `device-rows-r02-g10`, tests `BackwardsAuroraDeviceRowsCheckTests`) checks
  the definition (rows BA-D1 … BA-D8, 12 device scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G10
  rows and the open {device} tasks of features 391 … 399; nothing contacts a device. Ported from Nocturne Garden's
  definition with rows BA-D3 … BA-D8 rewritten for the reversal controls (and the journey chunk named `s3`).
  Re-read the owner steps too: BA-D4's touch step (and Nocturne Garden's NG-D4) still named Faceted Forge's controls;
  the plan's agent found it and both definitions were corrected.
- **Nocturne Garden device rows** (R02-G09-10, 2026-11-22). `python3 scripts/check_device_rows.py --experience
  r02-g09.nocturne-garden` (release step `device-rows-r02-g09`) checks the definition (rows NG-D1 … NG-D8, 12 device
  scenarios) against the scenario manifest, the ledger's DEV1/2/3-R02-G09 rows and the open {device} tasks of features
  381 … 389; nothing contacts a device. When porting a model definition, re-read every row's procedure and pass text:
  six texts still described the model game's controls after the identifiers were renamed.
- **Faceted Forge device rows** (R02-G08-10, 2026-11-22). `python3 scripts/check_device_rows.py --experience
  r02-g08.faceted-forge` (release step `device-rows-r02-g08`) checks the definition against the scenario manifest, the
  ledger's DEV rows and the open {device} tasks of features 371 … 379; `FacetedForgeDeviceRowsCheckTests` in
  `test_scripts.py` proves it fails by name on a removed scenario, a missing field and an uncovered task.
- **PosterBoard crashes on the UI-test phone** (R02-G08-09, 2026-11-22). "PosterBoard quit unexpectedly" dialogs came
  from one simulator, the iOS 27.2 iPhone that `xcodebuild_app.py --kind phone` picks: its poster database was
  corrupt (`PRPosterDescriptor _initWithPath` in the StandBy role), and every Home press of a relaunch test crashed
  PosterBoard again. The crash report's `coalitionName` names the simulator; moving that device's
  `PRBPosterExtensionDataStore` and `com.apple.PosterKit` aside (simulator shut down) ended the crashes. The same
  relaunch test could not tap the restored level picker: right after a relaunch a visible stepper inside the nested
  scroll views reported not hittable, so `FF` waits up to 5 s and then taps a control whose frame lies inside the
  visible list by coordinate; an unchanged value still fails the test.
- **Faceted Forge in the app** (R02-G08-09, 2026-11-22). Serial chunk `q3` holds `FFPlayUITests` and `FFReplayUITests`
  (the key was checked unique before use). Each cut is set by stepping the piece, direction and depth pickers from
  their current values (read from the steppers), never from an assumed choice, because the panel keeps the player's
  choice across cuts; `xcodegen generate` ran first so the new UI test files reach the target.
- **Each app launch now costs about 30 s of automation-session setup** (R02-G09-09, 2026-11-22). XCTest's "Setting up
  automation session" step took 30 to 33 s per launch on the iOS 27.2 UI-test phone, in Faceted Forge's chunk `q3`
  and Nocturne Garden's `r3` alike, so a relaunch journey (two launches) cannot stay under 90 s in all: Nocturne
  Garden's took 114 s, 54 s without the two setups (Faceted Forge's 105 s). The interface-test bound is measured without
  the per-launch setup, inside the 180 s allowance. Read the `t =` step times before optimizing a slow UI test. The
  `dtdeviceinfod` and `chronod` reports written at the same time are kills at simulator shutdown (SIGTERM timeout),
  not crashes of the app. New UI test files reach the test bundle only after `xcodegen generate`; the first `r3` run
  built none and executed 0 tests (the enumeration guard failed it).
- **Nocturne Garden regression** (R02-G09-08, 2026-11-22). `python3 scripts/nocturne_garden_regression.py` runs the
  host filter `NocturneGardenRegression` (solver regression over 100 witnesses in tests of 10, ten named alterations,
  golden descriptions) and then the simulator golden-frame and memory classes with
  `TEST_RUNNER_NOCTURNE_GARDEN_MEMORY_ISOLATED=1`; CI runs the host part as a named step. Golden frames are taken at
  time 0 (the mist drift and the sway are shader uniforms, so no position depends on time), but the simulator still is
  drawn 1 s later so the eased lights of feature 386 have settled. A golden source in the Core must be listed among the
  invariant scan's presentation sources, or the kernel scan fails on its Doubles.
- **Faceted Forge regression** (R02-G08-08, 2026-11-22). `python3 scripts/faceted_forge_regression.py` runs the host
  filter `FacetedForgeRegression` (solver regression over 100 witnesses in tests of 10, ten named alterations, golden
  descriptions) and then the simulator golden-frame and memory classes with
  `TEST_RUNNER_FACETED_FORGE_MEMORY_ISOLATED=1`; CI runs the host part as a named step. Golden frames stop at most two
  cuts in and one cut short of the win, fully opened, so pieces, the preview and the cut bars show in every baseline;
  the level alterations reuse the unaltered certified solution so no altered level is re-solved. The golden frame test
  pins the initial preview choice after its cuts, because the presenter keeps the player's choice across cuts.
- **Amethyst Escape regression** (R02-G07-08, 2026-11-22). `python3 scripts/amethyst_escape_regression.py` runs the
  host filter `AmethystEscapeRegression` (solver regression over 100 witnesses in tests of 10, twelve named alterations,
  golden descriptions) and then the simulator golden-frame and memory classes with
  `TEST_RUNNER_AMETHYST_ESCAPE_MEMORY_ISOLATED=1`; CI runs the host part as a named step. Golden frames stop one move
  short of the escape (at most 3 moves) so the pearl and the move bar are inside every level baseline; the simulator
  frames reuse the feature-363 frame-check helpers unchanged.
- **Chrono Constellator regression** (R02-G06-08, 2026-11-22). `python3 scripts/chrono_constellator_regression.py`
  runs the host filter `ChronoConstellatorRegression` (solver regression over 100 witnesses in tests of 10, twelve named
  alterations, golden descriptions) and then the simulator golden-frame and memory classes with
  `TEST_RUNNER_CHRONO_CONSTELLATOR_MEMORY_ISOLATED=1`; CI runs the host part as a named step. Golden frames show the
  certified phase changes and 6 ticks so ribbons are part of every level baseline; the simulator frames reuse the
  feature-353 frame-check helpers unchanged.
- **Colorfall Canyons regression** (R02-G05-08, 2026-11-21). `python3 scripts/colorfall_canyons_regression.py` runs the
  host filter `ColorfallCanyonsRegression` (solver regression over 100 witnesses in tests of 10, twelve named
  alterations, golden descriptions) and then the simulator golden-frame and memory classes with
  `TEST_RUNNER_COLORFALL_CANYONS_MEMORY_ISOLATED=1`; CI runs the host part as a named step. Golden frames show the
  certified edits and 12 ticks so fluid sheets are part of every level baseline.
- **Hue Compass regression** (R02-G04-08, 2026-11-21). `python3 scripts/hue_compass_regression.py` runs the host
  filter `HueCompassRegression` (solver regression over 100 witnesses, golden descriptions) and then the simulator
  golden-frame and memory classes with `TEST_RUNNER_HUE_COMPASS_MEMORY_ISOLATED=1`; CI runs the host part as a named
  step. Golden frames show the witness probes (not a fresh play) so the probe marks are part of every level baseline.
- **A trace of net actions needs no undo** (R02-G04-07, 2026-11-21). Hue Compass can undo only turns, so a winning
  trace is the play's records with each undone turn removed and each redone one put back (`netActions`); the
  persistence tests edit saves only in ways whose outcome is known without the code under test (a selection band
  shifted by 12, which misses because band tolerances are at most 2; a step replaced by `turn(0)`, which the kernel
  always refuses).
- **A still at a repeated time settles its lights** (R02-G04-06, 2026-11-21). Hue Compass's render and tier tests draw
  every still at time 0; the eased lights first stepped by the 0 s between two such stills, so marks added by a probe
  stayed at size 0 and the mark checks missed them. A frame time that does not advance now counts as a separate picture
  and settles the lights; live frames always advance, so fades are unchanged. The simulator accessibility tests also
  run the presenter at 1/60 s steps under Reduce Flashing and measure the drawn levels.
- **Agents work in an isolated package copy during a long chain** (R02-G03-06, 2026-11-21). While the lead's
  Stage One and reference chain ran on the real tree, the agents built and tested their new files in a scratchpad copy
  of `Packages/ExperiencesRound02` (its sibling packages, `External` and the game's witness files linked in), so no
  half-written file could reach the chain's builds. The lead then copied the files in and reran every test before
  ticking. A scripted test that needs a particular kind of move (here, one that changes the crossing marks without
  winning) searches the certified levels for one rather than assuming the opening level has it.
- **Keep shared files compiling while agents test** (R02-G03-05, 2026-11-21). While agents ran `swift test` with their
  own scratch paths, the lead's in-progress adapter edit broke the package's compile for them for a few minutes. Each
  agent's build covers the whole package, so the lead saves shared files only in compiling states while agents run, and
  an agent that meets another file's error waits and retries; the hint tests also share one search across the three
  hint levels so 2,000 states stay at a few seconds per case.
- **Build a hot search on a dense table** (R02-G02-05, 2026-11-21). The Lissajous hint tests run thousands of
  breadth-first searches; calling the rules' `moves` and `apply` per edge took up to 1.15 s per search in a debug build.
  A successor table over dense state indices, itself checked once against the rules for every state, brought each
  search under 1 ms with the same order and results.

- **Mutating calls inside `#expect`** do not compile ("cannot use mutating member on immutable value"); assign to a
  `let` first.
- **`pow(2.0, -24)` can be ambiguous** in a test target that imports several math modules; write the constant.
- **A test target needs every module whose types it names** (for example `VisualCoreRendering` for `RenderContext`).
- **zsh does not word-split `$VAR`**: `--exclude $X` passes one argument; write paths literally.
- **`check_documented_api.py` needs `--sources <dir>`**; a run without it fails with exit 2 (kept as a failed check).
- **Python `str.replace` fails silently.** When editing documents with scripts, assert the anchor exists first; an
  unmatched replacement once left a stale file header.
- **"App animations complete notification not received" after a menu tap** means the app never settles. The shell
  adds a port revision on every frame in which a simulation step ran, so the host rebuilds the controls every frame;
  a controls view that stores closures never compares equal, SwiftUI rebuilds its Menu and Picker each frame, the
  menu closes again, picker taps are lost and canvas-overlay labels may not show. Controls store references only (port,
  mirror, presenter), as Light Maze's do; `SolarControlsIdentityTests` guards this for A14 (A14-P06). To find such a
  loop, add `let _ = Self._printChanges()` to the view bodies temporarily and read the app's console
  (`xcrun simctl launch --console-pty`).
- **A system menu over a live canvas stalls XCTest** (A23-P05): with a SwiftUI Menu or Picker open over a canvas
  presenting 30 frames a second, XCTest never saw the app idle ("App animations complete notification not received")
  and each tap waited 60 s. Inline expanding button lists (`add-node-<kind>`, `example-<id>`,
  `input-<id>-<index>-option-<tag>`) replaced them, and the tests passed in 29 to 45 s.
- **Contract evidence names library products, not modules.** `check_app_contract.py` accepts only products declared
  in a `Package.swift` (`MolecularExplorerExperience`), so citing an experience's core file with its module name
  (`MolecularExplorerCore`) fails with "unknown product" (A15-P01).
- **The runner plays the nine standard scenarios only.** `verify_experiences.py` reports nine PASS lines per runtime;
  the fixtures of a scenario manifest are proven by the experience's manifest tests. Evidence counts what the log
  shows (A15-P01).
- **Suspension drops touch cancellation.** The shell drops pointer events while an experience is suspended, so the
  system's cancellation of a held touch never arrived and gesture state outlived the suspension (a later one-finger
  drag read as two fingers). `ExperienceShell.suspend()` now calls `ExperiencePresenter.cancelPointers()`; test
  gestures through a real session suspend, not only by calling `reset()` (A15-P03).
- **Test small documents over a real temporary folder.** Store tests give `ExperienceStorage` a fresh temporary
  folder, write a refused fixture byte for byte, open a session and compare the bytes afterwards; a failed write is a
  read-only folder (0o555), and the app's data reset is removing the folder. Two sessions over the same folder prove
  survival without relaunching anything (A15-P04).
- **A user file enters the engine as actions.** An imported document is parsed outside the engine and sent as ordinary
  actions (`import.begin`, `import.atom` × n, `import.end`), so replays, snapshots and digests cover it; tests feed the
  importer temporary file URLs and never present the document picker. A schema bump changes every digest: regenerate
  the manifest and re-pin the Swift-pinned fixture digests from the "derived" lines (A15-P05).
- **Fuzz with a seeded corpus, not time.** 2,000 mutated files (seeds 1…2,000, SplitMix64) run in about 0.1 s through
  the same rule the engine uses; a 200-file slice goes through the engine itself (A15-P05).
- **Scan source literals for domain words.** Inline accessibility labels are not reachable as statics; a test reads the
  experience's Swift sources from `#filePath` and checks every string literal (A15-P05).
- **Prove "a setting changes nothing" with two sessions.** A checklist row saying Reduce Motion changes nothing needs a
  test: two sessions with the setting on and off play the same actions and compare digests, drawn counts and pixels
  (A15-P06, found by convergence).
- **Interface tests never open the document picker.** The import is proved by package tests with file URLs; the `w2`
  chunk drives the library, display mode, atom, recent list and labels only (A15-P06).
- **CI cache keys are computed before the build.** The cache action's post step re-evaluates `hashFiles`; over
  `Packages/**` after a build it exceeded 120 s on a slow runner, so the key now comes from an earlier step (A15-P06).
- **Create the contract view before rendering it.** `check_app_contract.py --render` fills the block between
  `<!-- BEGIN GENERATED -->` and `<!-- END GENERATED -->` of an existing `visualcore-contract.md` and fails without
  them; write the introduction and the two markers first, and link the view from the README only after it exists
  (the docs check refuses broken links) (A16-P00).
- **The planning catalog sets the fixture count.** The content-counts audit in `test_scripts.py` compares a new
  experience's manifest fixtures with the catalog's content requirement (five for a creative experience); write that
  many fixtures in Phase 01, or the script tests fail after the package tests pass (A16-P01).
- **Compare a GPU field with both half-float roundings.** GLES leaves float-to-half rounding implementation-defined;
  on the iOS 27.2 simulator the Gray-Scott fixture matched the `float16TowardZero` CPU reference exactly (0.0) and the
  round-to-nearest one within 0.0032, so a tolerance test compares against both and never assumes one (A16-P02).
- **Keep the CPU as truth and mirror it on the GPU.** Snapshots and digests stay on the CPU model; the GPU field is
  loaded from it on any non-step change and stepped by the engine's iteration delta, and parity tests read it back
  (A16-P02).
- **No mutating call inside `#expect`.** `#expect(model.paint(x: 1, y: 1, mode: .tap))` does not compile: the macro
  passes the receiver as an immutable `$0`. Assign the result first (`let painted = model.paint(…)`, then
  `#expect(painted)`), as with `await` in `XCTAssertEqual` (A16-P04, `SimulationBrushTests`).

- **Run the writing pass of a file-pinning test on its own.** Hue Compass's catalog tests read the 100 witness files
  in some tests and write them in others (with `HUE_COMPASS_WRITE_WITNESSES=1`); Swift Testing runs them in parallel, so
  the readers fail on the first writing run (R02-G04-02). Write once, then run the suite again without the flag; only
  the second run is evidence.
- **Measure a generator's band profile before writing it.** A 20-level Python prototype per setting showed that one
  probe settles almost every Hue Compass level unless the tolerances are (1, 0) on fog with 30 … 40 % clear bearings,
  and that more clear fog makes levels undeducible within two probes; the band profiles were set from those counts and
  all 100 levels then generated on the first try (R02-G04-02).

- **Registering a candidate extends a pinned list.** `RealCatalogTests.categoriesAndFamilyTags` pins every
  experience that has a registration in `Catalog/registrations.json`; Hue Compass's candidate registration failed the
  catalog-search check until the list named `r02-g04.hue-compass` (R02-G04-03). Extend it in the same change as the
  registration.
- **A renderer without a colour stream.** `ShaderMeshRenderer` binds position, normal and texture coordinates only;
  Hue Compass's unlit meshes carry their colour in the normal slot and the fallback `MeshRenderer` gets explicit
  colours and (0, 0, 1) normals, so its light term stays finite (R02-G04-03).

- **atan2 and negative zero.** `atan2(-dy, dx)` with dy = 0 passes −0.0 and returns −π for a point straight left of
  the centre, so the same touch could read +π or −π; Hue Compass's dial computes `atan2(0 - dy, dx)` and keeps its
  angles in (−π, π] (R02-G04-04).

- **Test a hint by following it.** Hue Compass's hints reason only from the clues the player has seen; the strongest
  test plays every certified level by following the exact hint from the start and expects a win within the allowance,
  and 2,000 seeded mid-play states check that the consistent set always holds the true target (R02-G04-05).

### Process

- **A new enum case reaches files the agent does not own** (R02-G02-07, 2026-11-21). Adding
  `LissajousLabyrinthMode.replay` broke exhaustive switches in the adapter and the feedback plan, so the agent's
  filtered build could not compile. The lead names in advance the minimal switch edits the agent may make outside its
  files (and keeps the iOS-only ones), so the agent can verify its own work without touching shared logic.

- **A round-two game needs frame probes before its X gate** (X-R02-G01, 2026-11-21). The runner's launch-first-frame
  scenario records `frame: no probe declared` when `probes(_:)` is empty (and, until 36c8906c, the evidence validator
  rejected every record of a round-two id such as `r02-g01.aurora-loom`). Declare probes on background points outside the fitted 5 % margin (real scene only, not the fallback)
  and pin them with a render test that samples the drawn frame bottom-up, as `RenderHost.readPixels` gives it.

- **An agent's report is not evidence.** Agents write files; the lead builds, runs and ticks. Several agent-written
  files compiled first time, but others needed fixes (imports, ambiguous calls, a spec-violating depth range found by
  the agent's own doubt list) — always read an agent's doubts.
- **Commit boundaries follow tasks.** When one task's files must ship with another (controls that read a presenter's
  mirror), the evidence says so.
- **Pushes cancel queued CI runs.** Batch pushes; check `gh run list` between gates and fix a failure before the next.
- **Run the documented-API check every phase.** `check_documented_api.py --sources <experience>` caught
  `RecordingAnnouncementSink` one phase after an agent first used it in a test helper (A14-P03 → A14-P04); every
  phase that touches an experience runs it.
- **Drive time with steps and injected clocks.** The simulated clock advances only on host steps, "Now" enters as an
  action computed from an injected clock, and the announcement limiter takes an injected clock, so tests of playback,
  rate limits and suspension assert exact values without waiting (A14-P04).
- **Validate before committing a steering document.** `validate_autocreator.py` also limits CLAUDE.md to 12,000 bytes;
  a CLAUDE.md edit was once committed before its failure was read, and the next commit fixed it.
- **A core can come before its experience.** `check_experience_packages.py` refused a feature's first phase,
  whose clarification adds only `<Name>Core` and `<Name>CoreTests`, as `EXTRA_TARGET`. Since A17-P01 it allows exactly
  that pair for an unregistered launch-scope catalog experience of the same package. Since R03-G01-04 (Round 3 games
  register at a later gate than Round 2 games did) the allowance covers every target named `<Name>` plus an
  upper-case word (`<Name>Scene`, `<Name>Experience`, ...) once `<Name>Core` exists; a link of the product by the app
  is still `EXTRA_LINK`. Run the package check (or the script tests) before pushing a new target, not at the end of
  the phase: the four R03-G01-04 target pushes left CI's script tests red until the rule was widened.
- **Test picking with probe rays, not one ray through the centre.** A thin part (cartilage, a meniscus, a cruciate
  ligament) can be covered from every single direction by its neighbours, so "a ray through its centre picks it" may
  be false for correct geometry. A17-P02's picker tests aim 26 rays (axes and diagonals) at each part's centre. At
  least one must pick it with all layers shown, and none may pick it while its layer is hidden. Experience tap tests
  compare the selection with what the picker returns for the same ray.
- **A snapshot envelope refuses a non-JSON payload by itself.** `ExperienceSnapshot(...)` throws for a payload that is
  not one JSON object, so a restore test for damaged payloads builds the envelope with `try?`. It tests the core's
  own `restore(payload:seed:)` for every case.
- **The host refuses an edited snapshot as a whole.** A session restore checks that the restored state's digest equals
  the one the snapshot recorded. A test that edits a snapshot payload, for example to an unknown id, therefore sees the
  snapshot refused and the opening state, not a partial restore. Test the dropping of unknown ids on the core's own
  `restore(payload:seed:)` and on experience files that carry no digest (A17-P03, the view file).
- **Remove test storages with an observer.** XCTest has no public "current test" for teardown blocks from a static
  helper. A17-P03's `AnatomyTemporaryRoot` keeps every default storage under one folder, which an
  `XCTestObservation` removes in `testBundleDidFinish`. It clears the folder first, in case an earlier run was
  interrupted.
- **The documented-API check reads READMEs and feature contracts.** `check_documented_api.py` fails when a consumer
  uses a public VisualCore name, even an enum such as `AnnouncementKind`, that no package README and no
  `specs/*/contracts/*.md` names. Name every VisualCore type the experience uses in the feature's contract.
- **Never tick in the command that runs the checks.** In A17-P04 a loop ran three checks and the tick in the same
  command cited all three as passing, though one had exited 1. The evidence line had to be corrected in a new commit.
  Run the checks, read each `exit=`, then tick in a separate step.
- **The verification runner runs one at a time.** Each `verify_experiences.py` run regenerates the project with
  xcodegen before it builds, so an iOS 26 run started beside an iOS 27 run failed with "the app did not build" (X-A18).
  Run the two runtimes one after the other; the package and app test runs on separate simulators may still overlap
  with nothing that regenerates the project.
- **A snapshot schema above 1 needs a stored example before integration.** `AppModelTests`
  `testEveryRegistrationHasAnExampleOfEveryEarlierSchemaVersion` checks only integrated registrations, so a candidate
  whose snapshot schema rose (A17's view state reached schema 2 in A17-P03) passes every phase gate. It then fails at
  its X gate's follow-through. When a phase raises the snapshot schema, add `schemaExample(version:)` for each earlier
  version (Molecular Explorer's pattern) and register it with `examples:` in that same phase.
- **Swift Testing's per-test time includes queueing.** Suites run in parallel, and tests on the main actor wait for
  each other, so a model test can report 18 s while its own work takes milliseconds (A18-P05: the heaviest frame test,
  120 frames, takes 4.5 s). Judge the 10-second bound by the frame tests' own times; keep frame loops short.
- **Loop over shared fixtures as parameterized cases.** X-R03-G02's Ripple regression failed on iOS 27.2: the
  twelve saved-state tests looped over all twelve states in one test. Alone each loop takes about 25 s (a debug
  restore of a deep state takes about 2 s), but in a full parallel run it took 148 s, and on a busy simulator it went
  past xcodebuild's 180 s allowance. Swift Testing applies the time limit to each case of a parameterized test, so
  `@Test(arguments: names)` with one case per state meets the bound. Raising the shared build's priority or moving
  it to its own thread did not help: the cost is the checks, not the build.
- **A highlight cannot brighten a part that already fits to white.** R03-G07-06's first input still run showed no
  passed-crown highlight: a passed crown's emission (crownCore 1.4) already reaches linear luminance 1, so the
  luminance-preserving fit draws it white with or without the added gold, and a host test that checks the linear sum
  passes. Check a highlight on encoded frames (the still test's "changes the frame" assertion caught it), and give an
  over-white part a visible form of its own (the fountain shows the role colour at full saturation).
- **A part covered from the authored camera has no tap and no visible highlight.** Bessel Fountain's bf-041 hides
  both crowns inside the water column at its start setting. Tests that need a visible part record such parts with a
  PROBE line and require the rest; they do not pick another camera to make the assertion pass.
- **Independent rules must read the same measured value.** A ring test that fed the nominal radius r failed at
  half-pitch ties against a controller that measures √(x² + z²) of the point; compute the test's input from the
  point itself.
- **`xcodebuild_package.py --only-testing` takes Target/Class only.** A Swift Testing function id
  (`Class/test()`) is refused and `Class/test` without parentheses runs 0 tests; run the whole (short) class.
- **A lift, its callers and its first new user are three proofs** (R03-G22-04, 2026-12-26).
  - `MeshOutline.star` came first with its own tests and the API baseline, then both callers forwarded to it with
    unchanged pins, then the reference regression ran from a fresh clone, and only then the scene used it.
  - Moire Observatory's scene has nine part kinds. Probe in two phases (8, then 354 lines equal the Python model), RECORD
    path (`host-scene`, `host-scene-a2`, five agreeing digests, `host-scene-r2` with 41 tests in 3 suites, `pin-set`).
  - `sim-27-x` (41 + 4 tests) passed at the first try: 100 % drawn, 0 % stray. A board behind thin bars fills the
    coverage mask, so the test `everyKindReachesThePixels` leaves out one kind at a time and counts changed pixels. The
    least is 18 (stars at mo-081). The number passes and the picture still shows the stars lost in the lattice: look.
  - A type-check scan after a build compiles nothing. Remove the module folders first and count the objects
    (`type-check-scan-r2`: 38 objects for 33 files).
  - Five stills in `docs/apps/moire-observatory/stills/ios27` (simulator frames). iOS 26.5 follows at X-R03-G22.
- **A comparison must be able to fail** (R03-G16-09, 2026-12-27).
  - The golden stills were first compared after an export refresh. The refresh had put the committed copy into the export,
    so the row compared a picture with itself. Remove the drawn folder first, set the still switch for that row alone,
    and look for the missing `SHA256SUMS` of a folder that was really drawn.
  - A memory suite whose bound is asserted only with its isolation switch passes without it. The tick quotes the switch.
  - One wrong expected leak count in the export proved that the leak line of the session test fails.
  - `python3 scripts/color_vaults_regression.py --only host` runs the host part in one command; ten altered saves and levels
    are refused by name.
- **Search the worst order, not only the worst state** (R03-G19-06, 2026-12-27). Flashes after edits depend on the order
  of wishes and on wishes that replace each other. The model found the order, the simulator showed the same count
  (7 swings, 3 flashes).

## 6. Keeping this file current

Update this file whenever a gate adds or changes a test tool, a test rule, the per-gate sequence, or teaches a lesson
worth keeping; change the "Last updated" line and keep entries short and factual. Do not record progress here — the
ledgers carry it.
