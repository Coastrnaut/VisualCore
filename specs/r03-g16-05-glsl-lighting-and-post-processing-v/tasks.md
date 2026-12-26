# Tasks: R03-G16-05 — Color Vaults: GLSL lighting and post-processing visual signature

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/look.md](contracts/look.md), [contracts/lamp.md](contracts/lamp.md), [quickstart.md](quickstart.md),
[checklists/look.md](checklists/look.md) (fixes F1 … F17 are in spec and plan),
[checklists/requirements.md](checklists/requirements.md)

**Format**: `T-R03G1605-### [P?] [US?] (owner) Description` — `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or agent A … E (§Ownership below). Each
task ends with Expected (what the logs must show), Check (the run-check names and their argvs, written out in full)
and Refs (spec, plan, research, contract and checklist items).

**No device items and no owner items.** Spec §Canonical overrides: device-only items are frame time, thermal
behaviour, memory and the look on D1 → D2 → D3, and they belong to the device campaign after ImplementationLock-100
(`python3 scripts/migration_ledger.py guard-device`); owner-only items: none. No task here installs, launches or
tests anything on a physical device, no argv names a physical destination, no simulator figure is reported as a device
figure, and D3 is never updated from iPadOS 26.5. No task is a signing, credential, purchase, agreement or App Store
Connect step. This note is the gate's only device record (the R03-G17-04 practice; plan §Technical Context says so
since analyze P1).

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-05 --name <check> [--timeout 540] --
  <argv>`, an argument list only (no `bash -c`, no `python3 -c`, no pipe, no redirection, no inline script: run-check
  refuses them), relative paths only (never an absolute, home or scratchpad path in an argv) and a new name for every
  run. The 50 planned checks are plan.md §Run-checks rows 1 … 50; each is written out in full in the task that runs it.
  Conditional names (plan §Run-checks, conditional checks) run only when their trigger fires and are named in the
  tick: `host-look-a3`, `-a4` … (a RECORD run failed or disagreed), `probe-a2` … (a probe rerun after tuning),
  `pw-revert` (a pin-hold check failed), `r1005-pieces-r2` (R03-G10-05 changed one of its five pieces),
  `ci-time-<game>`, `ci-mirror-e` (or `ci-mirror-f` when another gate opened group e) and `ci-mirror-d-r2` (group d
  above 459 s), and the next free `-rN` of any stem after a failure or a
  change (`host-look-rN` and `host-look-pin-rN` after any edit to `ColorVaults/SceneTests` once the pin is written).
  A planned name never takes a `-rN` suffix except as a rerun. Every run stays under 540 s: an argv that starts with
  `timeout 540` carries its own limit; every other check (`xcodebuild_package.py`, `release_check.py`,
  `compare_stills.py`, the Python checkers, `git`, `gh`) takes run-check's `--timeout 540`, written before `--`
  (run-check's default is 600 s; `xcodebuild_package.py` has no own limit, only xcodebuild's 180 s per test). The one
  exception: the three `test_scripts.py` runs of T-043 take `--timeout 900` (no build; the R03-G23-02 T-031 practice;
  analyze P6). After a run that timed out, `pgrep -fl xcodebuild` is read before anything else starts. The `|` inside a
  `--filter` value or a `-E` pattern is regular-expression alternation inside one argument, not a shell pipe (plan's
  table escapes it as `\|`; the argv does not). Absence checks are `git grep --no-index -L` (exit 0 exactly when the
  file lacks every pattern, the file then listed), one file per check. Line-range checks are
  `scripts/compare_line_range.py`. Elapsed times are read from the run-check records, not from the test log.
- **Write switches** live in the shell environment of one run only, never in an argv: `TEST_RUNNER_VC_WRITE_STILLS`
  holds the absolute path of the folder (the repository root joined with the relative folder named in the task),
  because the simulator test process does not run in the repository (plan §Host SwiftPM commands, checklist F5);
  run-check records the argv only, so no home path enters the evidence. The folder is created first.
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after an unread run-check); an agent's report is never evidence. The tick line cites the date, the check names and
  `exit=0`, and copies every count as the log prints it ("Test run with N tests in M suites", "public declarations:
  N; undocumented: M", a `PROBE` line, a "Suite … passed after N seconds" line); a count is never recounted or taken
  from an agent's report. A check that failed keeps its record and is named in the tick with the fix; the cited run is
  the first exit-0 run after the fix. No run-check, tick or ledger write while the script tests of this or another gate
  run. Test counts in Expected lines are derived from the planned test lists and re-measured at install: the logged
  count is cited, and a different count with exit 0 is explained in the tick (a test added or split), never a reason
  to edit a test.
- **Commits** (explicit paths; never `git commit -a`; `tick_task` is given the task's paths; no trailers; LF):
  - **The setup commit** (T-001 … T-003): `tasks.md` (the ticks) and `research.md` (§0's contract-compile record),
    with contracts/look.md §Guarantees' measured count; no source path (analyze A27).
  - **The lift commit** (T-004 … T-015): `LitShading+Lamp.swift`, `LitLampTests.swift`, `vc/lamp.glsl`,
    `LampParityTests.swift`, the one `ShaderBundleTests.swift` line, the one line of
    `docs/api/visualcore-public-api.txt`, Polar Waveglass's `WaveglassShading.swift` and its refreshed
    `docs/apps/polar-waveglass/package-manifest.json` (rule "package manifest after packaged edit": same commit), the
    lift paragraphs of `Packages/VisualCore/README.md` and `Packages/VisualCoreRendering/README.md`, and the ticks,
    together (lesson "API baseline with the source push"); pushed with its baseline line after `prepush_scan.py`. If
    `pw-revert` ran, the commit holds the lift alone and no Polar Waveglass path.
  - **The probe commit** (T-016, T-017): `Package.swift` (the four Color Vaults targets' dependencies), the probe file,
    research D3 and plan §Implementation decisions with the probe's values, the ticks.
  - **The scene commit** (T-032 … T-034): agent B's three sources, agent C's test file with the pinned digest (never
    "RECORD"), the ticks; made only after `host-look-pin`, `host-look-all`, `cv-scene-pins` and `cv-no-lamp-copy`, so
    no commit holds "RECORD".
  - **The experience commit** (T-035, T-036): agent D's two sources, agent E's two test files, the 10 lit PNGs and the
    two `SHA256SUMS` under `docs/apps/color-vaults/stills-lit/`, the ticks.
  - **The move commit** (T-039, only if group d passes 459 s): `.github/workflows/ci.yml` alone.
  - The scene and experience commits are pushed after `ci-mirror-d` (T-038) has measured group d with the new suites
    (and with the move commit when T-039 fires), so CI never runs an unmeasured group d; every push follows
    `python3 scripts/prepush_scan.py` and goes out in batches (every gate step or about 30 minutes), never while a
    `ci` run of this branch is queued.
- **Shared files:** `README.md`, `docs/automatedtesting.md`, `.github/workflows/ci.yml`,
  `Packages/ExperiencesRound03/Package.swift`, `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md`
  and `Packages/VisualCoreRendering/README.md` may hold other gates' committed changes or uncommitted hunks (at tasks
  time `README.md` is modified in the working tree by another gate; R03-G17-04 has its T-025 and close open and
  R03-G23-02 its install, `ci.yml` move and close). Each is re-read at the install or task that touches it. Before a
  stage, read `git diff -- <file>` and stage only this gate's hunks (`git diff -U0 -- <file>` cut to the own hunks,
  then `git apply --cached --unidiff-zero`). `README.md` is staged only as a blob (T-042, T-048): the edit is applied
  to a scratchpad copy of `git show HEAD:README.md`, written with `git hash-object -w <copy>` and staged with `git
  update-index --cacheinfo 100644,<blob>,README.md`; `git diff --cached -- README.md` shows only this gate's hunk, the
  same edit is made in the working tree and its foreign hunks stay unstaged; never `git add README.md`. `.build/` and
  `.build-typecheck/` are git-ignored and never staged; `.autonomy/private/` is never staged.
- **Install windows** (plan §Order of work 1, 2, 4, 5): every build of `Packages/ExperiencesRound03` compiles the
  VisualCore products it uses and every round-three target, and every build of `Packages/VisualCoreRendering` compiles
  VisualCoreShaderSource. So each install is made at a quiet point: `pgrep -fl
  'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing, no other gate's chain, script-test run or build
  is running, and `git status --short Packages .github` shows no foreign uncommitted file under `Packages` (a foreign
  file defers the install and is named in the tick; a failure in a foreign committed file is named, never edited
  here). The check is repeated before each install. Three windows:
  - **Lift window** (T-009 … T-015): from the lift's install until the lift commit, the working tree holds an
    uncommitted VisualCore and VisualCoreRendering change, so no other gate's `swift test`, `swift build`,
    `xcodebuild` or mirror runs meanwhile (they would compile it); the window closes with the lift commit.
  - **Scene window** (T-032 … T-034): from B's and C's install until the scene commit, no other gate's run of
    `Packages/ExperiencesRound03` (it would compile the uncommitted Color Vaults files).
  - **Experience window** (T-035, T-036): likewise until the experience commit.
  - At each install the lead re-reads the API baseline count (6,513 declarations at tasks time), group d's filter
    (`ci.yml:325`), the README's R03-G16 row (line 127) and `Package.swift`'s Color Vaults entries (:242 … :267); a
    changed value replaces the one written here and is named in the tick. Nothing is edited in the working tree while a
    run compiles it; agents draft in scratchpad copies (lesson "no source edits during a chain").
- **Ownership** (plan §Parallel work and ownership; one writer per file; at most five agents at once here, ten
  overall; agents never build, run `swift test`, commit or push; each hands every file over as a separate file):
  - Lead: `Packages/ExperiencesRound03/Package.swift`, the one include line of
    `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift`, the probe
    `CV/SceneTests/ColorVaultsLookProbeTests.swift`, `docs/api/visualcore-public-api.txt`, the installed
    `WaveglassShading.swift` and `docs/apps/polar-waveglass/package-manifest.json`, `.github/workflows/ci.yml` (only if
    T-039 fires), `README.md`, `Packages/VisualCore/README.md`, `Packages/VisualCoreRendering/README.md`,
    `docs/automatedtesting.md`, the spec documents, the stills and `SHA256SUMS` under
    `docs/apps/color-vaults/stills-lit/`, the pinned look digest (one literal of C's file, after installation), every
    install, run, pin, tick, commit and push.
  - Agent A (lift): `VCS/LitShading+Lamp.swift`, `VCT/LitLampTests.swift`, `VCR/GLSL/vc/lamp.glsl`,
    `VCRT/LampParityTests.swift`, and the adoption draft (a scratchpad copy of `PW/Scene/WaveglassShading.swift`).
  - Agent B (CPU twin and look): `CV/Scene/ColorVaultsLook.swift`, `CV/Scene/VaultPartCodes.swift`,
    `CV/Scene/VaultShading.swift`.
  - Agent C (host tests): `CV/SceneTests/ColorVaultsLookTests.swift` (suites `ColorVaultsLookTests` and
    `ColorVaultsLookPinTests`).
  - Agent D (GLSL sources and drawing): `CV/Experience/ColorVaultsShaders.swift`,
    `CV/Experience/ColorVaultsLitDrawing.swift`.
  - Agent E (simulator tests): `CV/ExperienceTests/ColorVaultsLookParityTests.swift`,
    `CV/ExperienceTests/ColorVaultsLitStillTests.swift`.
  - An agent's ownership ends at installation; afterwards the lead edits the file.
- **Frozen name list** (T-002; R03-G18-03 T-021 and R03-G16-04 T-002 lesson): before the agents start, the lead hands
  each the same list as compiled at T-002, each name with `static let` / `static func` / `init` / member, argument
  labels, `throws(…)`, optionality and return type:
  - contracts/lamp.md: `LitShading.lamp(colour: SIMD3<Double>, albedo: Double, base: SIMD3<Double>, specular:
    SIMD3<Double>, core: Double) -> SIMD3<Double>` and `vc_litLamp(highp vec3 colour, highp float albedo, highp vec3
    base, highp vec3 spec, highp float core)` with guard `VC_LAMP_GLSL`;
  - contracts/look.md: every declaration of `ColorVaultsLook.swift` (`VaultLookError`, `VaultPalette`,
    `VaultVariety`, `VaultLook`, `VaultLookTable`, `VaultPartClass`, `VaultProgram`), `VaultPartCodes.swift`
    (`VaultPartCodes`, `VaultStateUniforms`), `VaultShading.swift` (`VaultShading`), the internal `ColorVaultsShaders`
    with its `@MainActor` uniform writers, and the public `ColorVaultsLitDrawing` with its four public
    `LitPartRenderScene` witnesses (`litLifecycle`, `litContent`, `unlitDrawing()`, `drawLit(_:content:)`), the
    **static** `glow(of:)` of `GlowLitScene`, the forwarded switches `failSetupForTesting` and
    `failAfterBuildsForTesting`, the internal seam `useSnapshotForTesting(_:)`, and the internal `VaultLitKey` (kind
    `VaultPartKind`, index) (analyze A1, A2);
  - C's test API read by the probe and E's tests: `ColorVaultsLookTests.pinnedLookDigest: String` (one literal,
    "RECORD" until T-034), `ColorVaultsLookTests.sweep` (the 200 curriculum scenes at row 0, computed once per
    process, `static let`) and its row type (id, label `start` or `target`, the snapshot's part kinds and vertex counts,
    the codes and states summaries; no meshes kept);
  - the committed call forms used: `VaultCurriculumManifest.standard` (ColorVaultsCurriculum.swift:331), `.entries`,
    `VaultCurriculumEntry.level`, `.target`, `.turns: [DialTurn]`, `.palette: String`, `.variety: [String: Double]`
    (:405 … :427); `VaultSceneCache(level:)` (ColorVaultsSceneCompiler.swift:603) and `snapshot(setting:tier:)`
    (:626); `ColorVaultsSceneCompiler.layout(_:)` (:123), `camera(_:)` (:188); `VaultSceneSnapshot` and its records
    (ColorVaultsScene.swift:56, :89, :101, :124, :253, :261, :275); `VaultPartKind` (:23); `ColorVaultsReplay`
    (ColorVaultsReplay.swift:35); `ColorVaultsPlay.fingerprint` (ColorVaultsPlay.swift:191); `HueStep.isOnArc(from:
    width:)`, `HueStep(wrapping:)`, `HueWheel.z12.linear(step:)`, `linear(wrapping:)`, `uniforms`.
  - T-033 and T-035 compare every cross-agent reference with this list before the first build; a mismatch is fixed in
    place and listed in the tick.
- **Fixtures (deterministic; no random source, clock or seed):** the bundled R03-G16-03 curriculum
  (`VaultCurriculumManifest.standard`, resource SHA-256 `e7353290…`, digest `933083ea…`) at the 100 starts and targets
  (200 scenes), their palettes and variety values; the five still levels cv-001, cv-021, cv-041, cv-061, cv-081 at
  their stored targets and the start checks cv-001 and cv-081; parity grids of 64 × 64 cells, each cell a formula of
  (x, y) written in the test (contracts/lamp.md §Tests for the lamp grid); synthetic invalid looks of research D9;
  no fixture file (research D12). Expected values are the g1605 model's (`.autonomy/private/lead-scripts/g1605`,
  `python3 run_all.py`, prediction digest `4e91f8f7cf399193d4bf1942bf5141bbc21b752f0380c6bf760dcfc5388f7007`). A
  value that differs is traced to its cause in the model or the code and recorded in research (a dated amendment),
  never re-pinned to the Swift output.
- **RECORD rule** (plan §Project Structure, the R03-G09-05 practice, checklist F6): the look-table digest is the only
  new pin. `ColorVaultsLookPinTests` reads `ColorVaultsLookTests.pinnedLookDigest`; while it is the string "RECORD",
  the pin suite prints `PROBE cv-look-digest <hex>` and fails. `ColorVaultsLookTests` prints the same line on every
  run and passes. The pair is the first two exit-0 host runs on one tree (`host-look`, `host-look-a2`, both with `--skip
  ColorVaultsLookPinTests`) whose printed digests are equal, read with the exact pattern `^PROBE cv-look-digest
  [0-9a-f]{64}$`; a RECORD run that fails or disagrees is followed by `host-look-a3`, `-a4` … (same argv). The lead
  then writes the agreed hex, and `host-look-pin`, `sim-27` and `sim-26` prove the digest equal on the host and both
  runtimes. Any later change to the look table's values or encoding resets the literal to "RECORD" and repeats the
  two runs (the next free `host-look-aN`); after any edit to `CV/SceneTests/` once the pin is written, the next free
  `host-look-rN` and `host-look-pin-rN` run before the seal. The gate is never sealed with "RECORD". The test file's
  header and the pin's doc describe the rule neutrally from the first draft ("the value printed by two agreeing host
  runs"), so no comment needs a rewrite after pinning (R03-G16-04 reconcile R2).
- **Paths:** `CV` is `Packages/ExperiencesRound03/ColorVaults`, `PW` is `Packages/ExperiencesRound03/PolarWaveglass`,
  `VCS` is `Packages/VisualCore/Sources/VisualCoreShaderSource`, `VCT` is
  `Packages/VisualCore/Tests/VisualCoreShaderSourceTests`, `VCR` is
  `Packages/VisualCoreRendering/Sources/VisualCoreRendering`, `VCRT` is
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests`.
- **Test time** (spec §Nonfunctional guardrails, clarify Q10, research D11): the new host suites spend at most 30 s of
  test time in total (prediction 5 … 12 s); the 200-scene sweep is one `static let` per process; each test stays under
  30 s and prints its time, never asserts it (CI runners are about 3× slower); no soak, endurance or long replay run;
  flash and pulse checks are one beat period (240 frames) at 128 × 128. `--filter ColorVaultsLook` selects
  `ColorVaultsLookTests`, `ColorVaultsLookPinTests` and `ColorVaultsLookProbeTests` of target `ColorVaultsSceneTests`
  only. Test runs go in their own call (`run_in_background` when long), never with a trailing `&`; no two `swift test`
  runs of one package overlap; `sim-27`/`sim-26`, `stills-27`/`stills-26`, `pw-sim-27`/`pw-sim-26` and
  `host-rendering-parity`/`-26` run as parallel pairs (separate DerivedData per destination); no system accessibility
  audit (`VC_RUN_AUDITS` unset).
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and determinism
  on every public and internal declaration; a plain `catch` (never `catch let … as T`) around typed-throws calls;
  loops, not nested closure literals, for test tables; typed `Double` locals in arithmetic expectations; seams
  internal, test kits in a library target behind `#if DEBUG || VISUALCORE_AUTOMATION`; GL code in `#if os(iOS)`; no
  e-mail- or UUID-shaped literal, absolute path or denylisted ProjectM name; game GLSL defines only `cv_` functions; no
  game word in the lift; lines at most 120 characters; LF.
- **Not touched at this gate** (spec §Canonical overrides): no presenter, registration, probes declaration,
  `project.yml`, `Catalog/registrations.json`, `RealCatalogTests.swift` registrations list or `scripts/test_scripts.py`
  linked product (Color Vaults becomes a candidate at R03-G16-10 and is linked at X-R03-G16), so no `xcodegen
  generate`; no Color Vaults package manifest exists; of the nine packaged games only Polar Waveglass's manifest is
  rewritten (T-013); `PW/Experience`, `PW/ExperienceTests` and Polar Waveglass's six still folders are not edited;
  Color Alchemy Spires, Gradient Locksmith, Bessel Fountain, Phase Prism and Standing Wave Garden keep their sealed
  sources; `LitProgramTable.swift` and `vc/glassfilm.glsl` (R03-G10-05) are read only; nothing in `Vendor/angle` or
  `External/projectm-ios`.

## Lessons carried (applied up front)

- **Cross-agent names before the build** (R03-G18-03 T-021, R03-G16-04 T-002): the contract compile (T-002) and the
  frozen name list, compared at each install.
- **Exact argvs** (R03-G18-03 T-022, R03-G20-02 T-032): every argv is plan.md's, written out in the task; no `<…>`
  placeholder is left at implement except the moved game of T-039, whose five forms are written out.
- **Probe first** (R03-G09-05 T-002): the probe fixes run lengths and class constants before the twin is installed;
  caps (0.25, 0.07, 0.20, 0.12) and the glow threshold 0.55 are requirement values and are never tuned (checklist F10).
- **The order between emitting classes** is measured with pulse and rhythm amplitudes 0, over masks of at least 4 px,
  on a pre-glow second draw, and every compared class stays below linear luminance 1 (spec §Lessons; FR-014).
- **Every reason that cannot fire is asserted** (spec §Lessons): the nine rows are mapped to named tests at T-032.
- **Stills folder exported, never in an argv** (R03-G16-04 T-025); the lit still suite runs alone for the write runs,
  because the flat still suite writes the same `cv-0X1.png` names (checklist CHK037).
- **Package.swift read before the build** (R03-G16-04 T-025): `git diff -- Packages/ExperiencesRound03/Package.swift`
  is read before each build.
- **Package manifest with the packaged edit; API baseline with the source push** (rules of 2026-12-02, 2026-12-03).
- **Polar Waveglass's GLSL is never touched** (research D10): its 19 expanded-shader pins would change.
- **Quality tiers declared at P05** (research D14): `VaultLookTable.standard.looks.count` is asserted to be 4 now, and
  the `qualityTiers` declaration is carried to R03-G16-06 … 10 (research D14).
- **CI:** loops, not nested literals; no `catch let … as`; no wall-clock assertion; pushes batched; never `gh run
  watch` on a queued run; never stop to wait for CI; `ci-read` closed before the close.

## Phase 1: Setup — baselines, contract compile, briefs

- [X] T-R03G1605-001 (lead) Baselines. Re-read before any install: the baseline paths are unchanged since the plan's
  commit; R03-G10-05's five pieces keep their blobs (`fe047d1a31f68cebedc9f14915db5b50aaa94c49`,
  `4f70b7c983bf9b686b50e119e69b1fe8e6caa227`, `646d181ebd6affc95cf0777c279d592eacc1427b`,
  `5ecfbb1da1b343626054c7dc83b4778d9174dd85`, `35af181dc5ba54b7ec1613ae44e6357b528902ba`, research D13); the API
  baseline has 6,514 lines (a header plus 6,513 declarations); Color Vaults' documented declarations (303 after
  R03-G17-04's adoption); and that `LitShading+Lamp`, `vc_litLamp`, `VC_LAMP_GLSL`, `LitLampTests`, `LampParityTests`,
  `VaultLook`, `VaultLookTable`, `VaultLookError`, `VaultPalette`, `VaultVariety`, `VaultPartClass`, `VaultProgram`,
  `VaultPartCodes`, `VaultStateUniforms`, `VaultShading`, `VaultLitKey`, `ColorVaultsShaders`, `ColorVaultsLitDrawing`,
  `ColorVaultsLookTests`, `ColorVaultsLookPinTests`, `ColorVaultsLookProbeTests`, `ColorVaultsLookParityTests` and
  `ColorVaultsLitStillTests` have no whole-word match under `Packages/`, and `func lamp(` none under `VCS`. Base rule:
  just before `baseline` the lead reads `git log -1 --format=%h efdc13929..HEAD --` with its paths; if it prints a
  commit, that commit replaces `efdc13929` in the argv (and in `pw-glsl-untouched`, `pw-shader-pins`, `cv-scene-pins`,
  `g1604-stills-unchanged` and `pw-revert`) and is named in the tick; likewise
  `git log -1 --format=%h 6114df2c3..HEAD --` over `r1005-pieces`' five paths, whose commit replaces `6114df2c3` in
  `r1005-pieces` and `r1005-pieces-r2` (analyze A11). Expected: exit 0 and an empty stat for both diffs; "public
  declarations: 6513; undocumented: 0"; the Color Vaults count printed; no match. Check: `--name baseline --timeout 540
  -- git diff --exit-code --stat efdc13929 -- Packages/ExperiencesRound03/ColorVaults
  Packages/ExperiencesRound03/PolarWaveglass Packages/VisualCore/Sources/VisualCoreShaderSource
  Packages/VisualCore/Tests/VisualCoreShaderSourceTests Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL
  Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift docs/apps/color-vaults
  docs/apps/polar-waveglass docs/api`; `--name r1005-pieces --timeout 540 -- git diff --exit-code --stat 6114df2c3 --
  Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitProgramTable.swift
  Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/glassfilm.glsl
  Packages/VisualCoreRendering/Sources/VisualCoreRendering/RadialBackdropFrame.swift
  Packages/VisualCore/Sources/VisualCoreShaderSource/UniformArrayPadding.swift
  Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift` (five pieces, analyze A5); `--name api-before
  --timeout 540 -- python3 scripts/check_public_api.py`; `--name documented-decls-before --timeout 540 -- python3
  scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline
  .build/r03g1605-cv-api-before.txt --update`. Refs: plan §Run-checks rows 1 … 4, §Order of work 1; spec clarify Q9;
  research D13; checklist CHK041. — Verified 2026-12-26: base rule printed no commit for either path set (efdc13929 and 6114df2c3 stand); baseline and r1005-pieces exit 0 with empty stats, the five blobs as research D13; api-before 6513 declarations (6,514 lines); documented-decls-before 303, 0 undocumented; none of the 23 names under Packages, no func lamp( under VCS
- [X] T-R03G1605-002 (lead) Contract compile, before any agent drafts (checklist CHK012 practice of R03-G23-02 T-002):
  in a scratchpad copy outside the repository (`Packages/VisualCore`, `Packages/VisualCoreRendering` and
  `Packages/ExperiencesRound03` without their `.build`, with a link named `External` beside `Packages` to the
  repository's `External`), add `LitShading+Lamp.swift` and `vc/lamp.glsl` exactly as contracts/lamp.md, the three Color
  Vaults Scene files with every public and internal declaration of contracts/look.md (bodies trivial), the two
  Experience files' declarations (`#if os(iOS)`), test stubs holding C's test API of the frozen list and the
  `Package.swift` dependencies of T-016; `timeout 540 swift build --build-tests` of VisualCore and of ExperiencesRound03
  in the copy (macOS: the `#if os(iOS)` Experience files are empty there); then the Experience half for the simulator, a
  copy of `scripts/xcodebuild_package.py` in the copy's `scripts/` (its root is the script's parent's parent) with
  `--package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination generic-sim --action build`
  under `timeout 540` (analyze A3: the static `glow(of:)`, the four `LitPartRenderScene` witnesses and the `@MainActor`
  writers compile only there; if the copy cannot be built that way, the tick says so and the Experience half is first
  compiled at T-035); `check_public_api.py --packages` on the copy (a copy of the script beside it) prints the planned
  Color Vaults count (analyze's scan of the contract text: 391 = 303 + 88; the measured figure replaces it in
  contracts/look.md §Guarantees, analyze P8). A signature that does not compile is corrected in the contract first and
  named in research §0 and the tick; the frozen list is the compiled one. Record the date, the build result, the count
  and the copy's form in research §0 (scratch, not evidence; the tests are). Expected: the host builds and the simulator
  build complete; the count printed; no contract signature change, or each change listed. Check: `host-shader-source`
  (T-009), `build-scene` (T-033) and `sim-27` (T-035), where the installed files compile against the same contract.
  Refs: contracts/look.md, contracts/lamp.md; plan §Parallel work and ownership; FR-R03G1605-015. — Verified 2026-12-26: scratch copy at 80b5f975d (not evidence): swift build --build-tests of VisualCore and ExperiencesRound03 exit 0 (one stub error of the copy fixed), generic-sim build and build-for-testing exit 0; no contract signature change; Color Vaults count 390 = 303 + 87 (fallbackReason comes from the shared extension), written into contracts/look.md, plan and T-037; research §0 paragraph added; LookConstant.constantsLine corrected to LookEncoding.constantsLine
- [X] T-R03G1605-003 (lead) Agent briefs: the frozen name list (as compiled at T-002), the contracts, data-model.md,
  research D1 … D10, the model values each agent's tests need (copied from spec §Model predictions and research, never
  re-derived by an agent), §Rules for every file, §RECORD rule (C) and the scratchpad target paths; agents A … E start
  together after T-002, tests first; B starts with the proposed constants and takes the probe's tuned values from T-017
  before hand-over. Expected: every cross-agent reference installed at T-009, T-033 and T-035 matches the list
  (mismatches fixed in place and listed in those ticks). Check: `host-shader-source` (T-009), `build-scene` (T-033),
  `sim-27` (T-035). Refs: plan §Parallel work and ownership. — Verified 2026-12-26: briefs written; agents A (lamp lift, Polar Waveglass adoption draft), B (look table, CPU twin), C (host tests), D (GLSL sources, drawing), E (parity and still tests) started together after T-002 with the frozen list as compiled, one writer per file, scratchpad targets only

## Phase 2: Foundational — the lamp lift and Polar Waveglass's CPU-twin adoption (blocks the lamp classes)

- [X] T-R03G1605-004 [P] (agent A) Tests first in `VCT/LitLampTests.swift` (Swift Testing, `@Suite` with 4 tests,
  contracts/lamp.md §Tests): `matchesTheFormula` (a 16 × 16 grid of colours, albedos 0, 0.15, 0.30, bases from
  `LitShading.base` over 8 normals, speculars 0 … 0.35, cores 0 … 1.6; `==` on every channel against `colour * (albedo
  * base + SIMD3<Double>(repeating: core)) + specular` written in the test); `zeroCoreIsTheLitTerm` (within 1e-15);
  `coreAddsTheColour` (lamp(core k) − lamp(core 0) = colour · k within 1e-12); `nanPropagates` (a NaN core gives NaN
  channels). Loops, typed `Double` locals. Expected: fails to build until T-005, passes after. Check:
  `host-shader-source` (T-009). Refs: contracts/lamp.md; research D10; checklist CHK002. — Verified 2026-12-26: VCT/LitLampTests.swift installed (agent A, 4 tests in 1 suite); host-shader-source exit 0, Test run with 4 tests in 1 suite
- [X] T-R03G1605-005 (agent A) `VCS/LitShading+Lamp.swift` exactly per contracts/lamp.md: `extension LitShading {
  public static func lamp(colour:albedo:base:specular:core:) -> SIMD3<Double> }` with the body `colour * (albedo * base
  + SIMD3<Double>(repeating: core)) + specular` (the operation order of the inline sites), the file header naming the
  six games that wrote the term inline and the twin `vc_litLamp`, and the `///` docs of the contract (range, O(1), no
  allocation, NaN propagates, parity 2/255). The declaration's first line equals the baseline line
  `public static func lamp(colour: SIMD3<Double>, albedo: Double, base: SIMD3<Double>, specular: SIMD3<Double>,`. No
  game word in code. Expected: T-004 passes. Check: `host-shader-source`, `documented-api` (T-009), `api` (T-015).
  Refs: spec clarify Q4, Q6, FR-R03G1605-015; research D0; contracts/lamp.md. — Verified 2026-12-26: VCS/LitShading+Lamp.swift installed per contracts/lamp.md; host-shader-source, host-shader-source-all (120 tests in 5 suites), documented-api exit 0; api line present (T-015)
- [X] T-R03G1605-006 [P] (agent A) `VCR/GLSL/vc/lamp.glsl` exactly per contracts/lamp.md: header comment, guard
  `VC_LAMP_GLSL`, `highp vec3 vc_litLamp(highp vec3 colour, highp float albedo, highp vec3 base, highp vec3 spec, highp
  float core)` returning `colour * (albedo * base + vec3(core)) + spec`; no include of its own; a new file, so no
  existing include or expanded source changes. Expected: bundled, compiles alone and twice together. Check:
  `host-rendering-parity`, `host-rendering-parity-26` (T-010). Refs: contracts/lamp.md; checklist CHK021. — Verified 2026-12-26: VCR/GLSL/vc/lamp.glsl installed (guard VC_LAMP_GLSL); ShaderBundleTests bundles and compiles it alone and twice together on sim-27.2 and sim-26.5 (host-rendering-parity, -26 exit 0)
- [X] T-R03G1605-007 [P] (agent A) `VCRT/LampParityTests.swift` (XCTest, the shape of `SaturateParityTests`, `#if
  os(iOS)`): a 64 × 64 grid, cell (x, y) with colour (x/63, 0.5 + 0.5 · y/63, 0.25), albedo 0.15 or 0.30 by x mod 2,
  base (0.03 + 0.97 · y/63) per channel, spec 0.35 · x/63, core 1.6 · (x + y)/126; GPU
  `vc_fitLuminance(vc_litLamp(...))` through the shared `ParityRun` equals `LitShading.fitted(LitShading.lamp(...))`
  within 2/255 per channel; 0 leaked GPU objects; prints `PROBE lamp-parity <maxError>`. Expected: as T-010. Check:
  `host-rendering-parity`, `host-rendering-parity-26` (T-010). Refs: contracts/lamp.md §Tests; FR-R03G1605-009,
  FR-R03G1605-015. — Verified 2026-12-26: VCRT/LampParityTests.swift installed; PROBE lamp-parity 0 on sim-27.2 and sim-26.5 (host-rendering-parity, -26 exit 0)
- [X] T-R03G1605-008 (agent A) The Polar Waveglass adoption draft in a scratchpad copy of
  `PW/Scene/WaveglassShading.swift` (plan §Polar Waveglass adoption path 1; research D10): the seven inline sites
  (:200, :205, :284, :289, :292, :294, :299 at tasks time: pointer and misplaced bead of the highlight path; pointer,
  rim, held bead (gold), misplaced bead and held gate of the plain path; analyze A17) become
  `LitShading.lamp(colour:albedo:base:specular:core:)`
  with `lit` as `base` and the grey `spec` vector as `specular`, the same colour, albedo and core expressions; no
  other line changes; `PW/Experience/PolarWaveglassShaders.swift` and every other Polar Waveglass file are not
  touched. Expected: bit-identical twin values; no `* (albedo * lit + SIMD3<Double>(repeating:` left. Check:
  `pw-no-lamp-copy`, `pw-unchanged` (T-011). Refs: spec clarify Q6; research D10; checklist CHK002, CHK004, CHK008. — Verified 2026-12-26: the adoption draft (7 inline sites to LitShading.lamp) installed in PW/Scene/WaveglassShading.swift, no other Polar Waveglass file touched; pw-no-lamp-copy and pw-unchanged (31 tests in 2 suites, look digest 3a74d7d8...ec40b1d) exit 0
- [X] T-R03G1605-009 (lead) Open the lift window and install the lift (§Install windows): the `pgrep` prints nothing, no
  foreign chain, build or script-test run, no foreign uncommitted file under `Packages`; compare A's names with the
  frozen list; scan A's four files and the adoption draft for e-mail- or UUID-shaped literals, absolute paths and
  denylisted names; copy the four lift files in; `ShaderBundleTests.swift`'s `includes` gains `"vc/lamp.glsl"` after
  `"vc/glassfilm.glsl"`: line 25 becomes `"vc/glassfilm.glsl", // R03-G10-05 T-R03G1005-030` and a new line 26 reads
  `"vc/lamp.glsl"]   // R03-G16-05 lift (clarify Q6)` (the closing `]` moves to it), the file's only change (two lines
  in `git diff -U0`; contracts/lamp.md; analyze A18). Then the host and documentation checks of the lift. Expected: exit
  0 each; `host-shader-source` "Test run with 4 tests in 1 suite" (derived); `host-shader-source-all` every
  VisualCoreShaderSource test passes (the logged count cited); `documented-api` and `documented-api-rendering` 0
  undocumented; no `-warn-long-expression-type-checking` warning naming `LitLampTests.swift` or `LitShading+Lamp.swift`
  (read from the log). Check: `--name host-shader-source -- timeout 540 swift test --package-path Packages/VisualCore
  --filter LitLampTests`; `--name host-shader-source-all -- timeout 540 swift test --package-path Packages/VisualCore
  --filter VisualCoreShaderSourceTests`; `--name documented-api --timeout 540 -- python3 scripts/check_documented_api.py
  --sources Packages/VisualCore/Sources/VisualCoreShaderSource`; `--name documented-api-rendering --timeout 540 --
  python3 scripts/check_documented_api.py --sources Packages/VisualCoreRendering/Sources/VisualCoreRendering`; `--name
  type-check-scan-vc -- timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path
  .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: plan §Run-checks rows
  5 … 9, §Order of work 2; SC-R03G1605-009; checklist CHK001, CHK021. — Verified 2026-12-26: lift window quiet (no xcodebuild, swift build or script-test run, no foreign file under Packages); A's four files plus agent G's two shared vector-array setters in ShaderProgram.swift and ShaderProgramVectorArrayTests.swift (implement amendment) installed; ShaderBundleTests includes vc/lamp.glsl; host-shader-source (4 tests in 1 suite), host-shader-source-all (120 tests in 5 suites), documented-api, documented-api-rendering (0 undocumented) and type-check-scan-vc (no warning naming the lamp files) exit 0
- [X] T-R03G1605-010 (lead) The lift on both simulator runtimes, as a parallel pair (`pgrep -fl xcodebuild` empty
  first). Expected: exit 0 each; `PROBE lamp-parity` ≤ 2/255; `ShaderBundleTests` lists `vc/lamp.glsl` among the
  bundled files and compiles every include alone and twice together; `LitProgramSourceExpandedTests` and
  `SaturateParityTests` unchanged and passing; 0 leaks. Check: `--name host-rendering-parity --timeout 540 -- python3
  scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
  --destination sim-27.2 --action test --only-testing VisualCoreRenderingTests/LampParityTests
  VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramSourceExpandedTests
  VisualCoreRenderingTests/SaturateParityTests --result-name r03g1605-lamp-27`; `--name host-rendering-parity-26
  --timeout 540 -- python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
  VisualCoreRendering-Package --destination sim-26.5 --action test --only-testing
  VisualCoreRenderingTests/LampParityTests VisualCoreRenderingTests/ShaderBundleTests
  VisualCoreRenderingTests/LitProgramSourceExpandedTests VisualCoreRenderingTests/SaturateParityTests --result-name
  r03g1605-lamp-26`. Refs: plan §Run-checks rows 12, 13; FR-R03G1605-009, FR-R03G1605-015; SC-R03G1605-009;
  checklist CHK021. — Verified 2026-12-26: host-rendering-parity (sim-27.2) and host-rendering-parity-26 (sim-26.5) exit 0, run as a parallel pair with ShaderProgramVectorArrayTests added; LampParity, ShaderBundle (2), LitProgramSourceExpanded (3), SaturateParity and ShaderProgramVectorArray (2) pass; PROBE lamp-parity 0; PROBE vector-arrays u_quad size 2 u_pair size 3
- [X] T-R03G1605-011 (lead) Install the Polar Waveglass twin (still in the lift window) and the first three pin-hold
  checks. Expected: exit 0 each; `pw-no-lamp-copy` lists the file (no inline lamp left); `pw-unchanged` passes every
  `PolarWaveglassLook` suite with the pinned look digest `3a74d7d8…ec40b1d` (the logged count cited);
  `pw-glsl-untouched` an empty stat. Check: `--name pw-no-lamp-copy --timeout 540 -- git grep --no-index -L -F -e "*
  (albedo * lit + SIMD3<Double>(repeating:" --
  Packages/ExperiencesRound03/PolarWaveglass/Scene/WaveglassShading.swift`; `--name pw-unchanged -- timeout 540 swift
  test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassLook`; `--name pw-glsl-untouched --timeout
  540 -- git diff --exit-code --stat efdc13929 -- Packages/ExperiencesRound03/PolarWaveglass/Experience
  Packages/ExperiencesRound03/PolarWaveglass/ExperienceTests docs/apps/polar-waveglass/stills
  docs/apps/polar-waveglass/stills-lit docs/apps/polar-waveglass/stills-golden docs/apps/polar-waveglass/stills-guide
  docs/apps/polar-waveglass/stills-input docs/apps/polar-waveglass/stills-persistence`. A failure here goes to T-014.
  Refs: plan §Polar Waveglass adoption path 2, §Run-checks rows 14 … 16; research D10; SC-R03G1605-009; checklist
  CHK004. — Verified 2026-12-26: pw-no-lamp-copy lists the file, pw-unchanged 31 tests in 2 suites with look digest 3a74d7d8...ec40b1d equal to the pin, pw-glsl-untouched empty stat; exit 0 each
- [X] T-R03G1605-012 (lead) Polar Waveglass on both runtimes, as a parallel pair, each with
  `TEST_RUNNER_VC_WRITE_STILLS` exported in its own shell as the absolute path of
  `.autonomy/private/r03g1605-pw/ios27` (then `ios26`), folders created first; then the stored-still comparisons
  with `--ids` (the golden-frame tests write `golden-<key>.png` into the same folder; checklist F1). Expected: exit 0
  each; the parity grids ≤ 2/255, the 19 shader pins and 21 golden frames equal, the look digest printed equal to
  the pin; `pw-stills-27` and `pw-stills-26` "5 stills", maxdiff 0/255. Check: `--name pw-sim-27 --timeout 540 --
  python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2 --action test --only-testing PolarWaveglassExperienceTests/PolarWaveglassLookParityTests
  PolarWaveglassExperienceTests/PolarWaveglassLitStillTests PolarWaveglassExperienceTests/PolarWaveglassGoldenFrameTests
  --result-name r03g1605-pw-27`; `--name pw-sim-26 --timeout 540 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing
  PolarWaveglassExperienceTests/PolarWaveglassLookParityTests PolarWaveglassExperienceTests/PolarWaveglassLitStillTests
  PolarWaveglassExperienceTests/PolarWaveglassGoldenFrameTests --result-name r03g1605-pw-26`; `--name pw-stills-27
  --timeout 540 -- python3 scripts/compare_stills.py --a .autonomy/private/r03g1605-pw/ios27 --b
  docs/apps/polar-waveglass/stills-lit/ios27 --ids pw-001 pw-021 pw-041 pw-061 pw-081 --limit 0`; `--name
  pw-stills-26 --timeout 540 -- python3 scripts/compare_stills.py --a .autonomy/private/r03g1605-pw/ios26 --b
  docs/apps/polar-waveglass/stills-lit/ios26 --ids pw-001 pw-021 pw-041 pw-061 pw-081 --limit 0`. A failure goes to
  T-014. Refs: plan §Run-checks rows 17 … 20, §Simulator matrix; research D10; SC-R03G1605-009; checklist CHK005. — Verified 2026-12-26: pw-sim-27 and pw-sim-26 exit 0 (23 tests in 3 suites each, look digest equal to the pin), pw-stills-27 and pw-stills-26 worst 0/255 over 5 stills, SHA256SUMS ok
- [X] T-R03G1605-013 (lead) Polar Waveglass's manifest in the same commit as the twin (rule "package manifest after
  packaged edit"): write, check, then prove the schema and the 19 shader pins byte-equal. Expected: exit 0 each; the
  write refreshes only the file hash of `WaveglassShading.swift` (its `sha256` line :283, the `path` at :282, at tasks
  time; `git diff` of the manifest read: one hash line; analyze A20); `pw-shader-pins` prints lines 342 … 364
  (`"schema": 1`, the 19 pins at 344 … 362, the two closing braces) equal to the base. Check: `--name manifest-pw-write
  --timeout 540 -- python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass --write`; `--name
  manifest-pw --timeout 540 -- python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass`; `--name
  pw-shader-pins --timeout 540 -- python3 scripts/compare_line_range.py efdc13929
  docs/apps/polar-waveglass/package-manifest.json 342 364`. A failure goes to T-014. Refs: plan §Polar Waveglass
  adoption path 2, §Run-checks rows 21 … 23; research D10; checklist CHK003. — Verified 2026-12-26: manifest-pw-write refreshed one hash line (WaveglassShading.swift), manifest-pw and pw-shader-pins (lines 342-364 equal to the base) exit 0
- [X] T-R03G1605-014 (lead, conditional: only if one of the ten pin-hold checks of T-011 … T-013 fails after its cause
  is traced) Withdraw the adoption: restore both Polar Waveglass paths from the base with `git checkout efdc13929 --
  Packages/ExperiencesRound03/PolarWaveglass docs/apps/polar-waveglass` (no history rewrite; the lift stays, since
  Color Vaults uses it), prove it, and record the failing check and its cause in research D10. Expected: exit 0, an
  empty stat; the lift commit then names no Polar Waveglass path. Check: `--name pw-revert --timeout 540 -- git diff
  --exit-code --stat efdc13929 -- Packages/ExperiencesRound03/PolarWaveglass docs/apps/polar-waveglass`. Refs: plan
  §Run-checks conditional checks; research D10; checklist CHK006 (F2). — Verified 2026-12-26: not needed, the conditional did not fire: all ten pin-hold checks of T-011 ... T-013 passed, so the adoption stays and pw-revert was not run
- [X] T-R03G1605-015 (lead) API baseline line, lift documentation and the lift commit: `check_public_api.py --update`,
  then review the baseline diff to exactly +1 / −0 declaration lines (`VisualCoreShaderSource | func | public static
  func lamp(colour: SIMD3<Double>, albedo: Double, base: SIMD3<Double>, specular: SIMD3<Double>,`; the file 6,514 →
  6,515 lines, or the re-read count + 1 if another gate's lift landed first); `Packages/VisualCore/README.md`'s
  VisualCoreShaderSource row (:12) names `LitShading.lamp(colour:albedo:base:specular:core:)` with its twin
  `vc_litLamp` (`vc/lamp.glsl`, R03-G16-05, adopted by Polar Waveglass's CPU twin), own hunk;
  `Packages/VisualCoreRendering/README.md` gains one paragraph after its "Base lighting (R03-G02-05)" section (:422 …
  :426) naming `vc/lamp.glsl` (guard `VC_LAMP_GLSL`) and `vc_litLamp`, the GPU twin of `LitShading.lamp`, own hunk
  (checklist F16); then the lift commit (§Commits) and its push after `prepush_scan.py`. Expected: exit 0 each;
  `api-update` rewrites the baseline with one added line and none removed; `api` "public declarations: 6514;
  undocumented: 0" and PASS. Check: `--name api-update --timeout 540 -- python3 scripts/check_public_api.py --update`;
  `--name api --timeout 540 -- python3 scripts/check_public_api.py`. Refs: plan §Run-checks rows 10, 11, §Order of
  work 2, §Project Structure; contracts/lamp.md; SC-R03G1605-009; CLAUDE.md rule 13; checklist CHK001, CHK007. — Verified 2026-12-26: api-update added three lines and removed none (the lamp line and agent G's setIfPresent(_:vec2Floats:) and setIfPresent(_:vec4Floats:), implement amendment), baseline 6,514 -> 6,517 lines; api public declarations 6516, 0 undocumented, PASS; VisualCore README VisualCoreShaderSource row and VisualCoreRendering README lamp and vector-array paragraphs, own hunks

## Phase 3: The probe (fixes run lengths and class constants before the twin)

- [X] T-R03G1605-016 (lead) In a quiet point after the lift commit: `Package.swift` (re-read; its diff read before the
  build): `ColorVaultsScene` (:242 … :246 at tasks time) and `ColorVaultsSceneTests` (:247 … :252) gain
  VisualCoreShaderSource, VisualCoreEffectsGraph, VisualCoreParameters and VisualCoreDiagnostics (the tests also
  VisualCoreTestSupport; VisualCoreSimulation is there); `ColorVaultsExperience` (:254 … :260) gains VisualCoreEffects
  (VisualCoreRendering package, iOS only) and the same pure products; `ColorVaultsExperienceTests` (:261 … :267) gains
  them plus VisualCoreTestSupport (the forms of Polar Waveglass's entries at :410 … :495; analyze A14); no new
  target, product, scheme
  or bundle identifier. Then `CV/SceneTests/ColorVaultsLookProbeTests.swift` (suite `ColorVaultsLookProbeTests`,
  non-failing: no `#expect`, no `Issue.record`; a thrown error printed as `PROBE error <text>`; shared and committed
  code only, since B's and C's files are not installed yet; `fileprivate` helpers whose names are not on the frozen
  list), two tests: (1) per detail row 0 … 3 `PROBE runs row=<r> hexagon=<n> tile=<n> sphere=<n> cube=<n> tube=<n>`
  from the shared builders at `VaultSceneDetail.table`'s values (as R03-G16-04's compiler calls them); (2) research
  D3's classes evaluated directly on the shared functions (`LitShading`, `LitShading.lamp`, `GlassShading`,
  `HueWheel.z12`, `TravellingWave`, `RadialGradient`) at the proposed constants over 64 fixed normals facing a fixed
  view, pulse and rhythm amplitudes 0: `PROBE class-luminance <class> mean=<m> max=<x>` for floorLit unsolved and
  solved, floorDark, tileOpen, tileFilter, pointerPass, pointerClosed, tube (gain 1), beaconHeld, beaconDim,
  starHeld, warn and the backdrop centre per palette, and `PROBE glow-reach <class> <face-on luminance>` for tube,
  beaconHeld, starHeld and the solved pool centre. Acceptance (research D3): held targets and tubes above lit floors,
  lit floors above dark floors, every class above the backdrop centre, every compared mean below 1; every capped
  class's maximum at or below its cap; tube at gain 1, held targets and the solved pool centre ≥ 0.55 face-on;
  otherwise only cores, albedos, poolLevel, solvedGain, dimLevel and the film range are adjusted, each inside its
  spec §Input schema range (caps and the glow threshold never), and the probe reruns as `probe-a2`, `-a3` ….
  Expected: exit 0; "Test run with 2 tests in 1 suite" (derived); run lengths 36/60/145/380/209 (row 0),
  36/48/101/212/135, 36/36/65/212/77, 36/24/37/92/45 (row 3); the class values within research D3's model figures;
  no `PROBE error`. A differing run length stops the work: its cause is traced and research D1 corrected first.
  Check: `--name probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  ColorVaultsLookProbeTests`. Refs: plan §Run-checks row 24, §Order of work 3; research D1, D3; spec §Model
  predictions; checklist CHK015, CHK050 (F10). — Verified 2026-12-26: Package.swift gains the T002 dependencies (ColorVaultsScene, -SceneTests, -Experience, -ExperienceTests; diff equal to the integration build), ColorVaultsLookProbeTests installed (lead-owned, drafted in the scratchpad); probe exit 1 at link before the Package.swift diff was applied, probe-r2 exit 0, Test run with 2 tests in 1 suite, run lengths 36/60/145/380/209, 36/48/101/212/135, 36/36/65/212/77, 36/24/37/92/45, every class inside research D3's acceptance, no PROBE error
- [X] T-R03G1605-017 (lead) Record the probe's values: run lengths and the constants as accepted (proposed or tuned,
  each with its old value) in research D3 and plan §Implementation decisions; hand the tuned values to agent B before
  B's hand-over (they are `LookConstant`s or table values of `VaultShading` and `VaultLookTable.standard`), and
  recompute the model's proposed digest only if a table value changed (the pin comes from two host runs anyway). Then
  the probe commit (§Commits). Expected: research D3 and the plan name every value the probe printed. Check: `probe`
  (T-016; or the last `probe-aN`). Refs: plan §Implementation decisions; research D3; checklist CHK051. — Verified 2026-12-26: the probe's run lengths and class values recorded in research D3 (Probe at implement) and plan Implementation decisions; no constant tuned, so agent B's proposed values stand and the model's proposed digest is not recomputed

## Phase 4: User Story 1 — faceted glass rooms with pools of coloured light in a deep night (P1)

Independent test: twin properties on the host; GPU parity on both simulator runtimes; lit stills at tier 0.

- [X] T-R03G1605-018 [P] [US1] (agent C) Twin tests in `CV/SceneTests/ColorVaultsLookTests.swift` (`@Suite
  ("ColorVaultsLook") struct ColorVaultsLookTests`, the 200-scene `static let sweep` built in a loop): no NaN for zero
  normals or views in any class; every class of a part facing away from the key light is > 0 (ambient); floorLit
  unsolved ≤ 0.25, floorDark, tileFilter and pointerClosed ≤ 0.07, tileOpen ≤ 0.20, pointerPass, beaconDim and warn ≤
  0.25 over a 64 × 64 grid of normals, views, hues 0 … 11, pool distances and beats; the pool weight is
  non-increasing in q at a fixed normal and view (US1 AC3: w(0) 1, w(0.5) 0.548844 within 1e-6, w(0.85) 0); the film
  thickness is filmMin + (filmMax − filmMin) · clamp(q, 0, 1); the solved pool centre of every hue reaches 0.55 and
  stays below linear luminance 1 (0.56 … 0.96 with the glass; the shared fit keeps its luminance and hue angle,
  checklist F9); at filmShare 0 the floor equals the same formula without the film; the backdrop is brightest at the
  centre and < 0.05 in every palette; prints `PROBE pool-centre <hue> <luminance>` for the 12 hues. Expected: fails to
  build until T-019, passes after. Check: `host-look`, `host-look-a2`, `host-look-pin` (T-034). Refs: US1 AC1, AC3;
  FR-R03G1605-001, FR-R03G1605-003, FR-R03G1605-008; SC-R03G1605-004; research D3, D5; checklist CHK009, CHK010,
  CHK035. — Verified 2026-12-26: agent C's twin tests installed in ColorVaultsLookTests.swift; host-look and host-look-a2 exit 0 (32 tests in 2 suites each), host-look-pin and host-look-all (61 tests in 6 suites) exit 0
- [X] T-R03G1605-019 [US1] (agent B) `CV/Scene/VaultShading.swift` per research D3 and contracts/look.md: the
  constants as `LookConstant`s in encoding order (`constants`), `hue(step:)`, `poolWeight(q:look:)`,
  `pool(hue:q:look:variety:)` (hue-normalised, integer hues only), `filmThickness(q:look:)`, `warnColour(look:)`,
  `linear(...)` and `color(...)` for the 12 surface cases (the lamp classes through `LitShading.lamp`, never an inline
  lamp term), `backdropLinear(q:look:palette:)`, `backdrop(q:look:palette:)`; every class fitted with
  `LitShading.fitted` before `encode`; the probe's constants (T-017). No private copy of a shared term. Expected:
  T-018 passes; no `lit + SIMD3<Double>(repeating:` or `base + SIMD3<Double>(repeating:` in the file. Check:
  `host-look` (T-034), `cv-no-lamp-copy` (T-034). Refs: FR-R03G1605-001 … 003, FR-R03G1605-008, FR-R03G1605-009,
  FR-R03G1605-015; research D0, D3, D5; contracts/look.md. — Verified 2026-12-26: agent B's VaultShading.swift installed (lamp classes through LitShading.lamp); build-scene, host-look, host-look-a2, cv-no-lamp-copy exit 0
- [X] T-R03G1605-020 [US1] (agent D) `CV/Experience/ColorVaultsShaders.swift` (`#if os(iOS)`, internal): the shared
  vertex stage (`LitProgramUniforms.vertex`); fragments that include `vc/lighting.glsl`, `vc/fit.glsl`,
  `vc/color.glsl`, `vc/glass.glsl`, `vc/glassfilm.glsl`, `vc/hue.glsl`, `vc/wave.glsl`, `vc/radial.glsl`,
  `vc/code.glsl` and `vc/lamp.glsl` and define only `cv_` functions (`cv_floor`, `cv_tile`, `cv_pointer`, `cv_tube`,
  `cv_target`, `cv_warn`, `cv_shadeLinear`), the GLSL mirror of the twin term by term (the film through
  `vc_glassFilmFlat`); `#define CV_PROGRAM <n>` per `VaultProgram` (0 vault … 4 clashes, 5 backdrop through
  `RadialBackdropFrame.vertexSource` and `vc_radialBackdropQ`); one `LitProgramSource.table` built once and
  `programSource(classIndex:)` through `LitProgramSource.lookup(… game: "Color Vaults" …)` (an unknown class gives the
  `#error` fragment naming the game); the uniforms of plan §Swift ↔ GLSL boundary (`u_wheel`, `u_glass`, `u_pool`,
  `u_core`, `u_dim`, `u_film`, `u_wave`, `u_beat`, `u_solved`, `u_rooms[12]`, `u_roomLit[12]`, `u_tiles[12]`,
  `u_pointer`, `u_tubes[11]`, `u_targets[11]`, `u_counts`), arrays padded by `UniformArrayPadding.padded`; constants
  and caps interpolated from `VaultShading` through `GLSLLiteral`; a code at or past its `u_counts` entry takes the
  part's non-emitting case (checklist F11). `setLookUniforms`, `setStates`, `setBeat`, each `@MainActor`
  (`ShaderProgram` is main-actor isolated; analyze A2); no `#version` line (the shared library writes
  `#version 300 es`; analyze A22). Expected: compiles on both
  runtimes; parity within 2/255. Check: `cv-no-vc-copy`, `sim-27`, `sim-26` (T-035). Refs: FR-R03G1605-001,
  FR-R03G1605-002, FR-R03G1605-009; plan §Swift ↔ GLSL boundary; research D6; checklist CHK016, CHK019, CHK020,
  CHK022. — Verified 2026-12-26: agent D's ColorVaultsShaders.swift with agent G's fixes (lights past count draw the warn class, implement amendment I2) installed; cv-no-vc-copy, sim-27 and sim-26 exit 0, PROBE uniform-vectors vault 41, gate 29, lights 28, targets 28, clashes 16, backdrop 5 (all at most 44)
- [X] T-R03G1605-021 [P] [US1] (agent E) `CV/ExperienceTests/ColorVaultsLookParityTests.swift` (XCTest, `#if
  os(iOS)`): per class a 64 × 64 grid through the shared `ParityRun`: the 12 surface cases (floorLit unsolved and
  solved, floorDark, tileOpen, tileFilter, pointerPass, pointerClosed, tube over fractional steps and beats 0 and 120,
  beaconHeld, beaconDim, starHeld, warn) and the backdrop in each of the 5 palettes (17 grids, checklist F7), each
  equal to `VaultShading.color` within 2/255 per channel, zero-vector cells tested separately; prints `PROBE
  look-parity <class> <maxError>`; per program the uniform vectors by the spec's counting rule (active uniforms of
  `ShaderProgram.uniforms`, array size times matrix columns, without `u_mvp`) ≤ 44, printed as `PROBE uniform-vectors
  <program> <count>` (checklist F3); prints `PROBE cv-look-digest <hex>`; 0 leaked GPU objects. Expected: as T-035.
  Check: `sim-27`, `sim-26` (T-035). Refs: US1 AC2; FR-R03G1605-009; SC-R03G1605-001, SC-R03G1605-007; spec
  §Nonfunctional guardrails (portability); checklist CHK018, CHK034. — Verified 2026-12-26: agent E's ColorVaultsLookParityTests.swift with agent G's fixes (zero grids by class and solved flag, backdrop uniforms by name, I3) installed; sim-27 and sim-26 exit 0, parity grids within 2/255, look digest equal to the host pin

## Phase 5: User Story 2 — the hue ring and the filters are visible on every gate (P1)

Independent test: on the host, every tile and pointer state of the 200 curriculum scenes equals `HueStep.isOnArc` and
the records' `blocked`; every coded vertex decodes to its part.

- [X] T-R03G1605-022 [P] [US2] (agent C) Code and gate-state tests over the sweep: per part the runs of research D1 at
  the snapshot's detail row (vault 36 per chamber; gate 6 · (2a + 2) per tile then the pointer 4s² + 1 or 6(2b + 2)² −
  4; lights (Q + 3)(sides + 1) per lit inner chamber; targets 6 · outline points + marks · (4s² + 1)) add up to the
  part's vertex count; every coded vertex decodes (`VertexCode.code(uvx:scale: 16)`) to its chamber, tile, pointer
  12, tube or target; largest codes vault 11, gate 12, lights 10, targets 5; 1,275,278 coded vertices at row 0, at
  most 15,647 in one scene; prints `PROBE codes 200 <vertices> 0`; a part mesh with one vertex removed gives
  `.codes(part:)` and `codedParts` names it in its reason with that part uncoded (code 0 everywhere) and the others
  coded; tile i of gate k is a filter tile exactly when `HueStep(i).isOnArc(from: HueStep(wrapping: filterStart),
  width: filterWidth)` (US2 AC1); the pointer passes exactly when the parent record is lit and the gate record is not
  `blocked` (US2 AC2); over every witness turn of the five still levels the gate meshes of the turned gate's hue equal
  the cache's (a turn changes uniforms, not meshes the R03-G16-04 cache keeps; US2 AC3). Expected: fails to build
  until T-023, passes after. Check: `host-look` (T-034). Refs: US2; FR-R03G1605-004, FR-R03G1605-007;
  SC-R03G1605-003, SC-R03G1605-004; research D1, D2; checklist CHK015, CHK017. — Verified 2026-12-26: agent C's code and gate-state tests installed; host-look exit 0, PROBE codes 200 1275278 0
- [X] T-R03G1605-023 [US2] (agent B) `CV/Scene/VaultPartCodes.swift`: `VaultPartCodes` (`scale` 16, `pointerCode` 12,
  `runs(_:snapshot:level:)`, `coded(_:snapshot:level:)` with each tube re-marked by `VertexCode.cappedTube(_:start:
  points: Q + 1, sides:)`, `codedParts(_:level:)`; a run mismatch or a `VertexCodeError` is mapped to
  `.codes(part:)` with a plain `catch`, never rethrown; clashes uncoded) and `VaultStateUniforms(snapshot:level:
  palette:variety:)` rooms, roomLit, tiles and pointers from the records only (layout from
  `ColorVaultsSceneCompiler.layout`), padded by `UniformArrayPadding.padded` to 12. Expected: T-022 passes. Check:
  `host-look` (T-034). Refs: FR-R03G1605-004, FR-R03G1605-007; research D1, D2; contracts/look.md. — Verified 2026-12-26: agent B's VaultPartCodes.swift installed; build-scene and host-look (codes sweep, PROBE codes 200 1275278 0) exit 0

## Phase 6: User Story 3 — light tubes show the hue transform; targets show whether they hold (P1)

Independent test: on the host, tube hues at s = 0, ½, 1, target states and the solved flag over the 200 scenes; in
the stills, targets, tubes and pools; in the cv-001 and cv-081 start stills, the dim, red and closed classes.

- [X] T-R03G1605-024 [P] [US3] (agent C) Tube, target and solved tests over the sweep: per lit inner chamber k with
  parent p the colour at s is `HueWheel.z12.linear(step: hue_p + δ_k · s)`; at s = 1 the integer step (hue_p + δ_k) mod
  12 equals chamber k's record hue exactly and the colour equals `linear(wrapping:)` of it within 1e-9 per linear
  channel (US3 AC1, checklist F8): 722 of 722 tubes, printed as `PROBE tubes 722 0`; δ = 0 gives a constant colour;
  `targets[t]` equals the record's stored target and `holds`; `solved` is exactly judgement "solved"; at every stored
  target every target holds and the judgement is "solved"; the class counts of spec §Model predictions per setting
  (lit floors 436 / 486, dark floors 117 / 67, passing pointers 336 / 386, closed 117 / 67, tubes 336 / 386, held hue
  targets 70 / 264, dim 194 / 0, held dark 19 / 24, failing dark 5 / 0, clash bars 20 / 0), printed as `PROBE
  classes <setting> <class> <count>`; in the twin, held targets, the tube at gain 1 and the solved pool centre reach
  0.55 face-on and the dim target, failing dark target, clash bar, pointers and unsolved floors stay ≤ 0.25 (US3 AC3);
  `partClass` gives the non-emitting case for a code at or past its count (vault floorDark, lights a tube at core 0
  capped as warn, targets beaconDim of hue 0, gate tile 0 open or filter glass; checklist F11) and never a red
  pointer or a warn class on a hue target. Expected: fails to build until T-025, passes after. Check: `host-look`
  (T-034). Refs: US3; FR-R03G1605-005 … 007; SC-R03G1605-003, SC-R03G1605-004; research D2, D4; spec §Impossible
  states, §Counterexamples 1 … 3; checklist CHK012 … CHK014, CHK016, CHK044, CHK045. — Verified 2026-12-26: agent C's tube, target and solved tests installed; host-look exit 0, PROBE tubes 722 0
- [X] T-R03G1605-025 [US3] (agent B) In `VaultPartCodes.swift`: `VaultStateUniforms`' tubes (parent hue, shift δ per
  lit inner chamber in chamber order), targets (stored target 0 … 12, holds), solved, the three counts, palette and
  variety, padded to 11; in `VaultShading.swift`: `tubeGain(s:look:variety:beat:)` (tubeCore ·
  `TravellingWave.gain(core: 1, …, position: s, beat:)`, length pulseLength · tubePulse, the beat reduced modulo the
  period on the CPU) and `partClass(kind:code:states:gate:)` with the non-emitting rule. Expected: T-024 passes.
  Check: `host-look` (T-034). Refs: FR-R03G1605-005 … 007; research D2, D4; contracts/look.md. — Verified 2026-12-26: VaultStateUniforms' tubes in VaultPartCodes.swift installed; host-look and host-look-a2 exit 0 (tube sweep tests pass)

## Phase 7: User Story 4 — a travelling pulse and a breathing glow, safely (P1)

Independent test: glow graphs on the host; glow band, flashes, Reduce Motion and Reduce Flashing on both runtimes.

- [X] T-R03G1605-026 [P] [US4] (agent C) Host tests: every tier's glow graph passes `EffectGraphValidator.validate`
  at 1,290 × 2,796 and 2,048 × 2,732 px within the default quota, at every variety value of the curriculum; Reduce
  Flashing halves the intensity (0.50, 0.45, 0.40) and appends the shared flash limit; tier 3 has no graph; the
  glow intensity is never scaled by a variety (≤ 1.5); the twin's tube gain over one beat period (240) changes by at
  most `TravellingWave.maxStep` per frame at a fixed s, its trough below and crest above 0.55 at the model's normals;
  the pulse runs from s = 0 to s = 1 as the beat grows; Reduce Motion's beat 0 gives equal twin colours at two frame
  indices. Expected: fails to build until T-030, passes after. Check: `host-look` (T-034). Refs: US4 AC2, AC3;
  FR-R03G1605-005, FR-R03G1605-010; SC-R03G1605-006; research D7; spec §Lessons (effect quota row). — Verified 2026-12-26: agent C's glow-graph, Reduce Flashing, tube-gain, pulse and Reduce Motion host tests installed; host-look exit 0 (glowGraphsValidateAtPhoneAndTabletSizes at 1,290 x 2,796 and 2,048 x 2,732 among the 32 tests)
- [X] T-R03G1605-027 [US4] (agent D) `CV/Experience/ColorVaultsLitDrawing.swift` (`#if os(iOS)`, `@MainActor`): a
  `LitPartRenderScene` on the shared `LitPartDrawing` keyed by `VaultLitKey(kind, index)`, `LitDrawingLifecycle` and
  `CodedPartCache`; the backdrop quad first (depth writes off, centre the projection of the world origin through
  `RadialBackdropFrame.centre`, the palette's gradient); programs vault, gate 1 … n − 1, lights, targets, clashes with
  `setLookUniforms`, `setStates`, `setBeat`; snapshots from R03-G16-04's `VaultSceneCache` at the look's tier; coded
  copies rebuilt only for parts whose mesh changed; `update(setting:)`, `setLook`, `setBeat` (frame index modulo the
  period), `setReduceMotion` (beat 0), `setReduceFlashing`; `effectScene(...)` through `EffectScene.glowWrapped` and
  `GlowLitScene`; `fallbackReason` with the flat `ColorVaultsGeometryDrawing` (every lit GPU object released first),
  `codeReason` (that part drawn lit uncoded, its kind's `u_counts` entry 0), `sceneReason` (previous picture kept);
  `releaseGPU()` on teardown, memory warning and context loss; retired renderers bounded by the shared
  `LitPartDrawing.retiredLimit`; seams `failSetupForTesting`, `failAfterBuildsForTesting`,
  `useSnapshotForTesting(_:)`; the four public `LitPartRenderScene` witnesses (`litLifecycle`, `litContent`,
  `unlitDrawing()`, `drawLit(_:content:)`) and `GlowLitScene`'s `setLook(_:)`, `setReduceFlashing(_:)` and the
  **static** `glow(of:)` (contracts/look.md; analyze A1, A2). The header states the thread affinity and that a turn
  recodes only the turned gate's
  subtree, the lights and the clashes. Expected: T-028 and T-031 pass. Check: `sim-27`, `sim-26` (T-035). Refs:
  FR-R03G1605-010 … 012; plan §Context lifecycle, §Swift ↔ GLSL boundary; contracts/look.md; constitution I, III;
  checklist CHK022. — Verified 2026-12-26: agent D's ColorVaultsLitDrawing.swift installed, using the shared setIfPresent(_:vec2Floats:)/(_:vec4Floats:) of the lift (I1); sim-27 and sim-26 exit 0 (glow band, PROBE flash 0, release and leaks)
- [X] T-R03G1605-028 [US4] (agent E) In `CV/ExperienceTests/ColorVaultsLitStillTests.swift` (XCTest, `#if
  os(iOS)`), glow and flashes: at 256 × 256 px the 4-px band outside the held targets' and tubes' silhouettes
  (`ProjectedCoverage.glowBand`) gains ≥ 0.02 mean linear luminance from the glow and backdrop pixels farther than
  16 px from every part stay < 0.05 on 5 of 5 tier-0 target stills (`PROBE glow-band <id> <gain>`); at tier 3 the
  band changes by < 0.005 (checklist F14); over one beat period (240 frames) at 128 × 128 for cv-081 at its target
  every 8 × 8 region shows ≤ 3 flashes in any 60-frame window by `FlashCounter.mostInWindow` (`PROBE flash <max>`);
  with Reduce Flashing no `lastError`, the limiter runs and the band gains 0.3 … 0.7 of the normal band; with Reduce
  Motion frames 0 and 137 are byte-equal. Expected: as T-035. Check: `sim-27`, `sim-26` (T-035). Refs: US4;
  FR-R03G1605-010, FR-R03G1605-014; SC-R03G1605-005, SC-R03G1605-006; research D7; checklist CHK023 … CHK026. — Verified 2026-12-26: agent E's ColorVaultsLitStillTests.swift with agent G's per-chamber floor and cv-081 start check at 2,048 (I3) installed; sim-27, sim-26 (13 tests each), stills-27 and stills-26 exit 0

## Phase 8: User Story 5 — adaptive quality, same picture everywhere, real hero stills (P2)

Independent test: the look digest pinned on 3 platforms; one still per tier; play fingerprint; five lit PNGs per
runtime with `SHA256SUMS`.

- [X] T-R03G1605-029 [P] [US5] (agent C) Look-table tests: `VaultLookTable.standard` has 4 looks, tiers 0 … 3 in order
  (the count asserted for the later `qualityTiers` declaration, research D14); light, colours, pools, cores and
  backdrops equal on every tier; tier 3 filmShare 0, pulseAmplitude 0, glow nil; `lines()` gives 6 lines with fields
  2, 21, 79, 79, 79, 75 (the header, the constants line from `VaultShading.constants`, one line per tier); `digest` is
  the SHA-256 of `encoded()` and is printed as `PROBE cv-look-digest <hex>` (non-failing); the second suite `@Suite
  struct ColorVaultsLookPinTests` compares it with `ColorVaultsLookTests.pinnedLookDigest` and fails while that is
  "RECORD" (§RECORD rule); `look(tier: 4)` throws `.tier(4)`; at least 13 invalid looks are refused with
  `r3-g16.look`, each naming its field in research D9's order (NaN key intensity "light.…", floorTint 1.1,
  poolRadius 0.05, solvedGain 4.5, filmMin 600 with filmMax 500 "filmOrder", pulse 0.5 with rhythm 0.31
  "amplitudeSum", beatPeriod 59, beatPeriod 721, backdrop channel 0.06, glow intensity 1.6, glow soft start ≤ 0.25,
  tier 4, variety glassSheen 1.2 "variety.glassSheen"); the standard table's light, glow ("softStart", "intensity")
  and five backdrops are accepted (reasons that cannot fire); every stored entry's variety is accepted by the throwing
  initialiser and `VaultVariety(entry:)` gives `.neutral` for nil or an out-of-range value (checklist F13);
  `VaultPalette(name:)` maps the five names and gives prism for an unknown one; `governor(level:budget:)` gives
  levels 0 … 3. Expected: fails to build until T-030, passes after (the pin suite fails while "RECORD" and is skipped
  by the RECORD runs). Check: `host-look`, `host-look-a2`, `host-look-pin` (T-034). Refs: US5 AC1, AC2;
  FR-R03G1605-011, FR-R03G1605-013; SC-R03G1605-007; research D9, D14; checklist CHK027 … CHK033. — Verified 2026-12-26: agent C's look-table tests installed; host-look exit 0 (four tiers, six-line encoding, digest, refusals)
- [X] T-R03G1605-030 [US5] (agent B) `CV/Scene/ColorVaultsLook.swift` exactly per contracts/look.md: `VaultLookError`
  (reason code "r3-g16.look"; `.tier`, `.range(field:value:)` with the shared refusals mapped through
  `LitLight.refusal`, `GlowSettingError.prefixed`, `RadialGradientError.prefixed` and
  `RadialGradient.firstChannel(above:prefix:)`, `.codes(part:)`), `VaultPalette`, `VaultVariety` (throwing init,
  `.neutral`, `init(entry:)`), `VaultLook` (fields and ranges of research D9 in its refusal order through
  `FieldRangeCheck.firstRefusal`; `backdrop(_:)`, `filmShare(variety:)` capped at 1, `poolLevel(variety:)`,
  `pulseLength(variety:)`, `glowGraph(reduceFlashing:)`), `VaultLookTable` (`standard` with the spec §Input schema
  values and the probe's tuned ones, `look(tier:)`, `lines()`, `encoded()` through `LookEncoding` and
  `LookEncoding.constantsLine`, `digest`, `governor(level:budget:)`), `VaultPartClass`, `VaultProgram` with
  `init(kind:)`. Expected: T-026 and T-029 pass. Check: `host-look` (T-034). Refs: FR-R03G1605-010, FR-R03G1605-011,
  FR-R03G1605-013; research D7, D9; contracts/look.md. — Verified 2026-12-26: agent B's ColorVaultsLook.swift installed per contracts/look.md; build-scene, host-look, host-look-a2 exit 0, look digest 5c9ae0cc...0b30 equal to the model's
- [X] T-R03G1605-031 [US5] (agent E) In `ColorVaultsLitStillTests.swift`, the stills and their paths: cv-001, cv-021,
  cv-041, cv-061, cv-081 at their stored targets, tier 0, beat 0, 256 × 256, their palettes and variety, the final
  render (backdrop, parts, tier-0 glow) written as `<id>.png` only when `VC_WRITE_STILLS` names a folder, `PROBE
  lit-still <id> <runtime> sha256=<hex>` through `StillProbe` (checklist F4); a second, pre-glow draw of the same frame
  with pulse and rhythm amplitudes 0 measures SC-002's order over class masks of at least 4 px from code-split
  sub-meshes (`Mesh.subMesh(triangles:)`, `ProjectedCoverage`): held targets and tubes each above lit floors, lit
  floors above dark floors (cv-081), every measured part above the backdrop, `PROBE lit-order <id> <class> <mean>
  <pixels>` or `skipped`; the start checks cv-001 (a dim target and a clash, both ≤ 0.25 and below the soft start) and
  cv-081 (a failing dark target in red ≤ 0.25, a dark floor, a closed pointer), drawn and measured, not stored;
  replay proof: each still level's stored witness turns replayed from its start through `ColorVaultsReplay` reach the
  stored target, and the still drawn there has the stored-target still's PNG digest (`PROBE replay-still <id>
  sha256=<hex>`, checklist F17); cv-081 at tiers 0 … 3 keeps SC-002's order; tier steps 0 → 2 → 3 → 0 recode only
  parts whose detail row changed and keep `fallbackReason` nil; `ColorVaultsPlay.fingerprint` unchanged after 10 lit
  frames; a forced program failure gives `fallbackReason` and a non-empty flat frame; `useSnapshotForTesting` with a
  part that lost a vertex sets `codeReason`, keeps `fallbackReason` nil, draws the rest lit and keeps that part's
  pixels ≤ linear luminance 0.25; `releaseGPU`, a context recreation, a resize to 128 px and back and the memory
  warning each redraw the first frame; 0 leaked GPU objects. Expected: as T-035 and T-036. Check: `sim-27`, `sim-26`
  (T-035), `stills-27`, `stills-26` (T-036). Refs: US1 AC1; US3; US5 AC3; FR-R03G1605-012, FR-R03G1605-014;
  SC-R03G1605-002, SC-R03G1605-005, SC-R03G1605-007, SC-R03G1605-008; spec §Replay; research D8; checklist CHK036 …
  CHK040, CHK047, CHK048. — Verified 2026-12-26: stills cv-001, cv-021, cv-041, cv-061, cv-081 written to docs/apps/color-vaults/stills-lit/ios27 and ios26; PROBE lit-still SHA-256 equal on both runtimes and equal to PROBE replay-still; stills-compare worst 0/255

## Phase 9: Scene install, the RECORD runs and the pin

- [X] T-R03G1605-032 (lead) Before the install, confirm in C's draft: each of spec §Lessons' reasons that cannot fire
  is asserted by its named test (`VaultLookError.codes` on every curriculum scene and `VertexCode` "scale", "code",
  "total" by the codes sweep (T-022); `cappedTube` "tube" by the lights coding test (T-022); `GlowSetting`
  "softStart" and "intensity", the `RadialGradient` refusals of the five palettes and the `LitLight` refusal by the
  table test (T-029); `VaultVariety` for every stored entry by the variety sweep (T-029); the effect quota at 2,048 ×
  2,732 px (T-026); the fit to white of a solved pool (T-018)); and each of spec §Impossible states has a test (T-018,
  T-022, T-024, T-029, or E's T-028, T-031 for the drawn ones). A missing row goes back to agent C or E before T-033.
  Expected: 9 of 9 rows and every impossible state mapped (the map listed in the tick). Check: `host-look` (T-034),
  `sim-27` (T-035). Refs: spec §Lessons, §Impossible states; data-model.md (validation rules). — Verified 2026-12-26: C's draft maps the 9 cannot-fire rows: VaultLookError.codes and VertexCode scale/code/total by codesFollowTheRunsOverTheCurriculum and aPartWithAVertexRemovedIsUncodedAndNamed; cappedTube by the lights coding test; GlowSetting softStart/intensity, RadialGradient palettes and LitLight by invalidLooksAreRefusedWithTheirFields; VaultVariety by the variety sweep; quota at 2,048 x 2,732 by glowGraphsValidateAtPhoneAndTabletSizes; solved-pool fit by solvedPoolCentreReachesTheGlowAndKeepsItsHue; impossible states by T-018/T-022/T-024/T-029 tests and E's drawn checks
- [X] T-R03G1605-033 (lead) Install the scene in the scene window (§Install windows): compare B's and C's
  cross-references with the frozen list; scan the four drafts for e-mail- or UUID-shaped literals, absolute paths and
  denylisted names; check that C's pin literal is "RECORD"; copy the four files in; read the diff of
  `Package.swift` before the build; fix compile errors in place (listed in the tick). Expected: exit 0 under Swift 6
  strict concurrency, no warning in a Color Vaults file. Check: `--name build-scene -- timeout 540 swift build
  --package-path Packages/ExperiencesRound03 --build-tests`. Refs: plan §Run-checks row 25, §Order of work 4. — Verified 2026-12-26: B's three Scene files and C's test file installed (equal to the green integration build), scanned clean, pin literal RECORD; Package.swift diff read at T-016; build-scene exit 0 with no warning in a Color Vaults file; no compile fix needed
- [X] T-R03G1605-034 (lead) Host runs and the pin (§RECORD rule): `host-look` and `host-look-a2` in their own calls,
  each exit 0 and both printing the same `PROBE cv-look-digest` (compared from the two logs by the exact pattern); a
  RECORD run that fails or disagrees is followed by `host-look-a3`, `-a4` … (same argv); write the agreed hex into
  `pinnedLookDigest`; then `host-look-pin`, `host-look-all`, `cv-scene-pins` and `cv-no-lamp-copy`; then the scene
  commit (§Commits; not pushed before T-038). Expected: exit 0 each; the RECORD runs pass every look and probe test
  (the logged counts cited) and print `PROBE codes 200 1275278 0` (or the measured vertex count, traced if different),
  `PROBE tubes 722 0` and the `PROBE classes` lines; `host-look-pin` the pinned digest equal, no RECORD;
  `host-look-all` every `ColorVaultsSceneTests` suite (scene, pin-set, look, look pin, both probes) passes with
  R03-G16-04's five scene digests unchanged; `cv-scene-pins` lines 202 … 206 equal to the base; `cv-no-lamp-copy`
  lists the file; each Color Vaults look test under 30 s and the new suites' total under 30 s (the "Suite … passed
  after" lines; a test above 30 s is split, never shortened). Check: `--name host-look -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter ColorVaultsLook --skip ColorVaultsLookPinTests`; `--name
  host-look-a2 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLook --skip
  ColorVaultsLookPinTests`; `--name host-look-pin -- timeout 540 swift test --package-path Packages/ExperiencesRound03
  --filter ColorVaultsLookPinTests`; `--name host-look-all -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter ColorVaultsSceneTests`; `--name cv-scene-pins --timeout 540 -- python3
  scripts/compare_line_range.py efdc13929 Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift
  202 206`; `--name cv-no-lamp-copy --timeout 540 -- git grep --no-index -L -F -e "lit + SIMD3<Double>(repeating:" -e
  "base + SIMD3<Double>(repeating:" -- Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift`. Refs: plan
  §Run-checks rows 26 … 31, §Order of work 4; FR-R03G1605-011, FR-R03G1605-015; SC-R03G1605-003, SC-R03G1605-004,
  SC-R03G1605-007; research D9, D11; checklist CHK030, CHK031. — Verified 2026-12-26: host-look and host-look-a2 exit 0, both PROBE cv-look-digest 5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30 (32 tests in 2 suites, 8.8 s each), PROBE codes 200 1275278 0, PROBE tubes 722 0; pin written; host-look-pin exit 0; host-look-all 61 tests in 6 suites with R03-G16-04's scene pins; cv-scene-pins and cv-no-lamp-copy exit 0

## Phase 10: Experience install, simulators and lit stills

- [X] T-R03G1605-035 (lead) Install the experience in the experience window: compare D's and E's references with the
  frozen list; scan the four drafts; copy them in; R03-G10-05's pieces re-read (`git log -1 --format=%h 6114df2c3..HEAD
  --` with row 2's five paths; only if it prints a commit, `r1005-pieces-r2` runs with row 2's argv, its exit 1 is
  kept as
  the record of the change, and the change is read, adopted and named in the tick); then the copy check and both
  runtimes as a parallel pair, no write switch (the flat still test would write `cv-0X1.png` too). Expected: exit 0
  each; `cv-no-vc-copy` lists the file; `sim-27` and `sim-26`: 17 parity grids ≤ 2/255, `PROBE cv-look-digest`
  equal to the host pin (3 of 3 platforms, the pin suite passing), `PROBE uniform-vectors` ≤ 44 per program (model
  44, 33, 31, 31, 20, 4), glow band, flashes, Reduce Flashing and Reduce Motion, fallback, code reason, release and
  leaks 0, the logged counts cited. If a runtime's digest or a parity grid differs, the gate stops on that check and
  the cause is traced. Check: `--name cv-no-vc-copy --timeout 540 -- git grep --no-index -L -E -e
  "(vec3|float|vec2|vec4|int) vc_[A-Za-z]+\(" --
  Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift`; `--name sim-27 --timeout 540 --
  python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
  --destination sim-27.2 --action test --only-testing ColorVaultsSceneTests ColorVaultsExperienceTests --result-name
  r03g1605-sim-27`; `--name sim-26 --timeout 540 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing
  ColorVaultsSceneTests ColorVaultsExperienceTests --result-name r03g1605-sim-26`; conditional `--name
  r1005-pieces-r2 --timeout 540 -- git diff --exit-code --stat 6114df2c3 --
  Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitProgramTable.swift
  Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL/vc/glassfilm.glsl
  Packages/VisualCoreRendering/Sources/VisualCoreRendering/RadialBackdropFrame.swift
  Packages/VisualCore/Sources/VisualCoreShaderSource/UniformArrayPadding.swift
  Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift`. Refs: plan §Run-checks rows 32 …
  34, §Order of work 5; FR-R03G1605-009 … 012; SC-R03G1605-001, SC-R03G1605-005 … 007; spec clarify Q9; checklist
  CHK018, CHK020, CHK031, CHK041. — Verified 2026-12-26: D's and E's files (with G's fixes, equal to the green integration build) installed and scanned clean; r1005 pieces unchanged since 6114df2c3 (git log printed no commit), so r1005-pieces-r2 not run; cv-no-vc-copy exit 0; sim-27 and sim-26 exit 0 as a parallel pair: ColorVaultsSceneTests 61 tests in 6 suites, experience tests 19 + 13 + 6 with 0 failures, PROBE cv-look-digest 5c9ae0cc...0b30 equal to the host pin on 3 of 3 platforms, uniform vectors 41/29/28/28/16/5
- [X] T-R03G1605-036 (lead) Lit stills: `stills-27` and `stills-26` as a parallel pair, each with
  `TEST_RUNNER_VC_WRITE_STILLS` exported in its own shell as the absolute path of
  `docs/apps/color-vaults/stills-lit/ios27` (then `ios26`), folders created first, the lit still suite alone; then in
  each folder, by hand (a redirection cannot be a run-check argv, checklist CHK039), `shasum -a 256 cv-001.png
  cv-021.png cv-041.png cv-061.png cv-081.png > SHA256SUMS` run inside the folder; then the comparisons and the flat
  stills' check; then the experience commit (§Commits). Expected: exit 0 each; 5 PNGs per runtime, their SHA-256 equal
  to the `PROBE lit-still` lines; the `PROBE replay-still` digests equal to the stored-target stills'; `stills-compare`
  "5 stills", each ≤ 2/255; `stills-compare-sums` both `SHA256SUMS: ok (5 stills)`; `g1604-stills-unchanged` an
  empty stat. Check: `--name stills-27 --timeout 540 -- python3 scripts/xcodebuild_package.py --package
  Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
  ColorVaultsExperienceTests/ColorVaultsLitStillTests --result-name r03g1605-stills-27`; `--name stills-26 --timeout
  540 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-26.5 --action test --only-testing
  ColorVaultsExperienceTests/ColorVaultsLitStillTests --result-name r03g1605-stills-26`; `--name stills-compare
  --timeout 540 -- python3 scripts/compare_stills.py --dir docs/apps/color-vaults/stills-lit` (before the sums);
  `--name stills-compare-sums --timeout 540 -- python3 scripts/compare_stills.py --dir
  docs/apps/color-vaults/stills-lit` (after the sums); `--name g1604-stills-unchanged --timeout 540 -- git diff
  --exit-code --stat efdc13929 -- docs/apps/color-vaults/stills`. Refs: plan §Run-checks rows 35 … 39, §Order of work
  5, §Simulator matrix; US5 AC3; FR-R03G1605-014; SC-R03G1605-008; research D8; checklist CHK036 … CHK040. — Verified 2026-12-26: stills-27 and stills-26 exit 0 as a parallel pair (lit still suite alone), 5 PNGs per runtime with SHA-256 equal to the PROBE lit-still lines and the replay stills; SHA256SUMS written by hand in each folder; stills-compare and stills-compare-sums worst 0/255 over 5 stills, both SHA256SUMS ok; g1604-stills-unchanged empty stat

## Phase 11: Polish — counts, scans, CI group d, reference, docs, scripts, CI

- [X] T-R03G1605-037 (lead) Documented declarations and the slow-literal scan. Expected: exit 0; "public declarations:
  <T-002's count>; undocumented: 0" (T-002's compiled-copy scan, recorded in contracts/look.md §Guarantees: 390
  = 303 + 87, analyze's scan of the text having planned 391; the scan counts distinct normalised lines, so a
  different figure is traced to an added, removed or colliding line and named in the tick, analyze P8); no
  `-warn-long-expression-type-checking` warning in a
  Color Vaults, Polar Waveglass or lamp file (read from the log); `git status --short` clean of scratch paths. Check:
  `--name documented-decls --timeout 540 -- python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1605-cv-api.txt --update`; `--name type-check-scan --
  timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck
  -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Refs: plan §Run-checks rows 40, 41;
  contracts/look.md §Guarantees. — Verified 2026-12-26: documented-decls exit 0, public declarations: 390; undocumented: 0 (equal to T-002's compiled-copy count 390 = 303 + 87); type-check-scan exit 0, no -warn-long-expression-type-checking warning in a Color Vaults, Polar Waveglass or lamp file (one unrelated Sendable capture warning in ColorVaultsSceneTests.swift:1832 from R03-G16-04, not a type-check warning)
- [X] T-R03G1605-038 (lead) CI group d locally, alone (no other `swift`, `xcodebuild` or script-test run, run-check,
  tick or ledger write meanwhile; `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` empty first), after
  the scene and experience commits: re-read group d's filter from `ci.yml` at `HEAD` (`:325` at tasks time, 5 games)
  and use it exactly as one argument (a change is named in the tick). Expected: exit 0 within 540 s, about 405 …
  430 s (last 396.3 s, `R03-G16-04.ci-mirror-d`); the new Color Vaults suites' "passed after" seconds recorded in
  research D11; 432 … 459 s is a warning recorded in research D11 (nothing moves); above 459 s, T-039. Then (≤ 459 s)
  push the scene and experience commits after `prepush_scan.py`. Check: `--name ci-mirror-d -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter
  'SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass|ColorVaults'`. Refs: plan §Run-checks row 42, §CI
  group d timing plan; spec clarify Q10; research D11; SC-R03G1605-009; checklist CHK042. — Verified 2026-12-26: pgrep empty first; group d filter re-read at ci.yml:325, unchanged; ci-mirror-d exit 0 in 442.8 s, in the 432 ... 459 s warning band, recorded in research D11 (nothing moves, T-039 not triggered); Color Vaults scene run 61 tests in 6 suites passed after 61.7 s
- [X] T-R03G1605-039 (lead, conditional: only if `ci-mirror-d` passes 459 s) The `ci.yml` window, one writer: it opens
  only after R03-G17-04's T-024 … T-025 and R03-G23-02's T-026 … T-027 (their `ci.yml` moves and mirrors) are ticked
  and no foreign uncommitted `ci.yml` hunk exists; the filters are re-read from `git show HEAD:.github/workflows/ci.yml`
  and the working copy checked equal to it. First one run per group-d game, each alone, to find the heaviest (the
  longest elapsed time). Then: the heaviest game leaves group d's filter and a new matrix entry `- group: e` with
  `filter: '<game>'` follows group d's entry in `round03-host-tests`, with a dated comment directly above it
  ("R03-G16-05 (<date>): <game> moves from group d to a new group e; group d's local mirror took <s> s
  (`R03-G16-05.ci-mirror-d`); clarify Q10."), never to group b or c; when R03-G23-02's T-027 (or another gate) has
  already opened a group e, the new group is the next free letter (`- group: f`, its mirror `ci-mirror-f`, the
  comment saying "group f"), and when it moved a game into group d, that game gets its own `ci-time-<slug>` run and
  is a candidate too (analyze A6); the move commit holds `ci.yml` alone; then the
  receiving and the reduced mirrors, each alone, with the committed filters; push with the scene and experience
  commits. Tests are never shortened to fit. Expected: exit 0 each; `ci-mirror-e` and `ci-mirror-d-r2` each under
  432 s. Check: `--name ci-time-spectrum-garden -- timeout 540 swift test --package-path Packages/ExperiencesRound03
  --filter SpectrumGarden`; `--name ci-time-surface-sonata -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter SurfaceSonata`; `--name ci-time-interference-orchard -- timeout 540 swift test
  --package-path Packages/ExperiencesRound03 --filter InterferenceOrchard`; `--name ci-time-polar-waveglass -- timeout
  540 swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglass`; `--name ci-time-color-vaults --
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaults`; then `--name ci-mirror-e
  -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<game>'` and `--name ci-mirror-d-r2
  -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<the other four>'`, written out by
  the moved game: SpectrumGarden →
  `'SurfaceSonata|InterferenceOrchard|PolarWaveglass|ColorVaults'`; SurfaceSonata →
  `'SpectrumGarden|InterferenceOrchard|PolarWaveglass|ColorVaults'`; InterferenceOrchard →
  `'SpectrumGarden|SurfaceSonata|PolarWaveglass|ColorVaults'`; PolarWaveglass →
  `'SpectrumGarden|SurfaceSonata|InterferenceOrchard|ColorVaults'`; ColorVaults →
  `'SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass'` (a group d changed by another gate takes the
  committed filter minus the moved game, named in the tick). Refs: plan §CI group d timing plan, §Run-checks
  conditional checks; spec clarify Q10; research D11. — Verified 2026-12-26: condition not met, no ci.yml window: ci-mirror-d exit 0 in 442.825 s (attestation R03-G16-05.ci-mirror-d), under the 459 s trigger; group d filter unchanged; no ci.yml edit by this gate.
- [X] T-R03G1605-040 (lead) The seven-step ProjectM reference regression in two chunks, each alone (VisualCore and
  VisualCoreRendering changed; CLAUDE.md rule 13). Expected: exit 0 each (3 and 4 steps pass). Check: `--name
  reference-1 --timeout 540 -- python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`; `--name reference-2 --timeout 540 -- python3
  scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26
  projectm-reference-ios27 projectm-reference-ios26`. Refs: plan §Run-checks rows 43, 44, Constitution II-a;
  SC-R03G1605-009. — Verified 2026-12-26: reference-1 exit 0 (3/3 steps: engine xcframework, projectm-ios sim build, clean) and reference-2 exit 0 (4/4 steps: anglerendering ios27/ios26, projectm reference ios27/ios26), each run alone
- [X] T-R03G1605-041 (lead) Not touched and the only manifest (§Not touched): `git show --stat` of the gate's commits
  names no `project.yml`, `Catalog/registrations.json`, `RealCatalogTests.swift`, `scripts/test_scripts.py`,
  `PW/Experience`, `PW/ExperienceTests`, Polar Waveglass still folder, `LitProgramTable.swift`, `vc/glassfilm.glsl`,
  sealed source of the five non-adopting games, other package manifest, `Vendor/angle` or `External/projectm-ios`
  path; no `xcodegen generate` ran; `docs/apps/polar-waveglass/package-manifest.json` is in the lift commit with
  `WaveglassShading.swift` (or neither after `pw-revert`). Expected: the listed paths absent (the commits named in
  the tick). Check: source hash (the gate's commits); `manifest-pw` (T-013). Refs: spec §Canonical overrides; research
  D10; checklist CHK008. — Verified 2026-12-26: git show --stat of the gate's commits (80b5f975d, 8e8bfc3cd, 03a637630, d03dc8474, 7f01effc1, 0232f1a36, 561d3e0fe, 7c5e6b0e8) names no project.yml, registrations.json, RealCatalogTests.swift, test_scripts.py, PW Experience/ExperienceTests, PW still folder, LitProgramTable.swift, vc/glassfilm.glsl, other package manifest, Vendor/angle or External/projectm-ios path; docs/apps/polar-waveglass/package-manifest.json only in the lift commit d03dc8474 with WaveglassShading.swift; no xcodegen generate ran; manifest-pw exit 0 (T-013)
- [X] T-R03G1605-042 (lead) Docs: `README.md` R03-G16 row (line 127 at tasks time) "R03-G16-05 implemented, close
  pending" with the look's facts (the lamp lift `LitShading.lamp` / `vc_litLamp`, adopted by Polar Waveglass's CPU
  twin or withdrawn, 12 surface cases and the backdrop, hue-normalised pools, the tube sweep, 17 parity grids on both
  runtimes, the pinned look digest, 10 lit stills with `SHA256SUMS`, the test counts as logged) and its date, staged
  as a blob (§Shared files); `docs/automatedtesting.md` R03-G16-05 entry (the look commands, the probe, the RECORD
  path and `ColorVaultsLookPinTests`, the lamp parity, the lit-still write runs with the suite alone and the
  `SHA256SUMS` by hand, the pin-hold checks and `pw-revert`, group d's mirror, and the "Last updated" line, line 8 at
  tasks time), own hunks only; the two package READMEs checked (T-015). Expected: exit 0. Check: `--name docs
  --timeout 540 -- python3 scripts/validate_docs.py`. Refs: plan §Run-checks row 45, §Order of work 7; CLAUDE.md
  rules 16, 17. — Verified 2026-12-26: README.md R03-G16 row extended with 'R03-G16-05 implemented, close pending' and the look's facts, staged as a blob (own hunk only); docs/automatedtesting.md R03-G16-05 entry and Last updated line; package READMEs checked at T-015; docs exit 0 (618 dossiers, 0 problems)
- [X] T-R03G1605-043 (lead) The script tests alone in three parts (no other run-check, tick, ledger write or agent
  write meanwhile, in this or another gate). Each takes run-check's `--timeout 900` (the option precedes `--`; its
  default is 600 s, `scripts/migration_ledger.py:836`; the argvs are plan rows 46 … 48 unchanged; the R03-G23-02 T-031
  practice; analyze P6). Expected: exit 0 each. Check: `--name script-tests-a --timeout 900 -- python3
  scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --timeout 900 -- python3
  scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c --timeout 900 -- python3
  scripts/test_scripts.py -k 'tool_tests_*'`. Then push after `prepush_scan.py`. Refs: plan §Run-checks rows 46 … 48;
  spec §Exit gates. — Verified 2026-12-26: script-tests-a, -b and -c each exit 0, run in sequence with --timeout 900 and no other run-check, tick or ledger write meanwhile
- [X] T-R03G1605-044 (lead) After the pushes of the lift, probe, scene and experience commits (and the move commit if
  any), read their `ci` runs (`gh run list`; `gh run watch` only for a run already `in_progress`; never stop to wait);
  a failure is fixed before the next gate; a runner-capacity cancel is rerun with `gh run rerun --failed`. Record run
  ids, outcome and group d's job minutes in research D11. Closed before T-048. Expected: exit 0; the latest run of
  the last pushed commit `success` (or its failure fixed and re-read as `ci-read-r2` …). Check: `--name ci-read
  --timeout 540 -- gh run list --workflow ci.yml --branch main --limit 3`. Refs: plan §Run-checks row 49; spec §Exit
  gates. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains this gate's commits) has 9 jobs success (checks, simulator-build, app-build, round03-host-tests a/b/d/e, round02 a and b), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03-host-tests c queued; later runs superseded or pending. Capacity cancels will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 12: Reconcile, converge and close

- [X] T-R03G1605-045 (lead) Device record and evidence types: confirm no run-check argv of the gate names a physical
  destination and no tick reports a simulator figure as a device figure; `guard-device` is not run (it refuses before
  ImplementationLock-100); the evidence types of spec §Exit gates are each cited by a tick (exact command exit, source
  hash, independent replay proof, simulator result bundle, final render stills with SHA-256). Expected: 0 physical
  destinations in `show --gate R03-G16-05`'s argvs (read by the lead). Check: source hash (the ledger record). Refs:
  spec §Exit gates; SC-R03G1605-008; CLAUDE.md rules 5, 9; checklist CHK047, CHK049. — Verified 2026-12-26: 49 run-check attestations read; 0 argvs name a physical destination (the only pattern hits are SIMD3 inside the two absence checks); simulator destinations only (sim-27.2, sim-26.5); guard-device not run; evidence types cited by ticks: command exits (every run-check), source hash (not-touched T-041, pins), independent replay proof (look digest equal on host, sim-27, sim-26), simulator result bundles (r03g1605-sim-27/26, stills-27/26), final render stills with SHA256SUMS (T-036)
- [X] T-R03G1605-046 (lead) Reconcile the text with the installed code (an agent may draft copies of the spec
  documents in the scratchpad; the lead installs them; never `CV/SceneTests/`): contracts/look.md and
  contracts/lamp.md (every declaration as installed, the Color Vaults count), data-model.md, plan.md (§Implementation
  decisions: the probe's values, tuned constants, the pinned digest, measured host, simulator and mirror times, the
  uniform vectors per program as compiled; the file table), research D3, D10 (adoption kept or withdrawn), D13 (the
  five pieces as read at T-035), D11
  (measured group d), D14 (the `qualityTiers` declaration carried to R03-G16-06 … 10), quickstart (measured values);
  amendments recorded in this file. Expected: exit 0. Check: the next free `documented-decls-rN` (argv as T-037, only
  after a source change); the next free `docs-rN` (argv as T-042). Refs: contracts/look.md (names refined at
  implement); spec §Exit gates; checklist CHK051. — Verified 2026-12-26: reconcile drafted by a read-only agent, checked and installed by the lead: 39 changes (contracts/look.md 12 as installed with file:line, 390 = 303 + 87; contracts/lamp.md 6 with the I1 setters and API 6,516; data-model.md 2; plan.md 9 with section Implementation decisions as measured, uniform vectors 41/29/28/28/16/5; research.md 5: D3, D6, D10 adoption kept, D13, D14; quickstart.md 5); no source change, so no documented-decls-rN; docs-r2 exit 0 (name docs-r1 unused). Two stale source comments found (VaultShading.swift:246, ColorVaultsShaders.swift:73-80) go to converge
- [X] T-R03G1605-047 (lead) Run `/speckit-converge` and `/speckit-implement`, each through its skill, until converge
  appends nothing (appended tasks continue the numbering in a Phase 13: Convergence); every appended task is ticked
  only on an exit-0 run of the checks it names; an edit to `CV/SceneTests/` is followed by the next free
  `host-look-rN` and `host-look-pin-rN` (a pin is never re-pinned to pass; a look-table change resets it to "RECORD"
  and repeats the pair as the next `host-look-aN`); an edit to a Scene source by the next free `build-scene-rN`,
  `host-look-rN` and `documented-decls-rN`; an edit to `CV/Experience*/` by the next free `sim-27-rN` and
  `sim-26-rN` (and `stills-27-rN`, `stills-26-rN`, `stills-compare-sums-rN` if a still could change); an edit to a
  lift file by the next free `host-shader-source-rN`, `host-rendering-parity-rN`, `-26-rN` and `api-rN`. Expected: a
  final converge run that appends no task (its date in this file). Check: the checks the appended tasks name. Refs:
  spec §Exit gates; CLAUDE.md rule 14. — Verified 2026-12-26: converge round 1 appended T-049 and T-050 (Phase 13, two stale comments); implement completed both with build-scene-r1, host-look-r1, host-look-pin-r1, documented-decls-r1, sim-27-r1 and sim-26-r1 exit 0; converge round 2 (2026-12-26) appended no task
- [X] T-R03G1605-048 (lead) The close: T-044 is ticked; the last `host-look-pin` or `host-look-pin-rN`, run after the
  last edit to `CV/SceneTests/`, passed (no "RECORD" pin); `catalog` last (after any `planning_index.py build`); `seal
  --gate R03-G16-05` and `record --gate R03-G16-05 --result pass`; the README row then says "R03-G16-05 pass" with the
  date and totals, staged as a blob as in T-042; push after `prepush_scan.py` passes; the next action is
  `migration_ledger.py next`. Expected: exit 0 each. Check: `--name catalog --timeout 540 -- python3
  scripts/build_catalog.py --check`. Refs: plan §Run-checks row 50, §Order of work 8; spec §Exit gates; CLAUDE.md
  rules 11, 14, 16. — Verified 2026-12-26: catalog exit=0 (catalog last); 56 passing, 1 failed attempts; record R03-G16-05 pass; README row "R03-G16-05 pass (2026-12-26)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001 → T-002 (contract compile) → T-003 (briefs) → agents A … E draft together (disjoint files).
- Lift: T-004 … T-008 → T-009 (lift window opens) → T-010 → T-011 → T-012 → T-013 (→ T-014 only on a failure) →
  T-015 (lift commit; the window closes).
- T-015 → T-016 (probe; `Package.swift`) → T-017 (constants to agent B before B's hand-over).
- B's tasks (T-019, T-023, T-025, T-030) share three files and are handed over in one pass; C's (T-018, T-022, T-024,
  T-026, T-029) share one file likewise; D's (T-020, T-027) two files; E's (T-021, T-028, T-031) two files.
- T-017, T-018 … T-030 (B, C) and T-032 → T-033 (scene install) → T-034 (RECORD runs, pin, scene commit).
- T-034 and T-020, T-021, T-027, T-028, T-031 (D, E) → T-035 (experience install, simulators) → T-036 (stills,
  experience commit).
- T-036 → T-037; T-038 (mirror, alone) → T-039 (only above 459 s) → pushes; T-040, T-041, T-042 → T-043 (script tests
  alone) → T-044 (CI read, closed before T-048).
- T-045 → T-046 → T-047 → T-048.
- Stories: US1 first (the lit drawing needs the shaders); US2 and US3 are pure and parallel with US1; US4 and US5 need
  T-027 (the drawing) and T-030 (the look).

## Parallel execution

- Agents A … E draft at the same time against the frozen list (at most five at once here): A the lift and the
  adoption draft; B the twin and look; C the host tests; D the GLSL and drawing; E the simulator tests.
- The lead installs the lift (T-009 … T-015) and runs the probe (T-016) while B … E draft.
- Parallel pairs: `host-rendering-parity` with `-26`; `pw-sim-27` with `pw-sim-26`; `sim-27` with `sim-26`;
  `stills-27` with `stills-26`. Every `swift test` of a package runs alone; `ci-mirror-d`, the `ci-time-*` runs, the
  reference chunks and the script tests run alone.
- While a run compiles the working tree, nothing is installed; drafts stay in the scratchpad.

## Implementation strategy

- **Lift first:** the shared lamp term and its proof on both runtimes, with Polar Waveglass's CPU twin adopting it
  only where every pin holds (else withdrawn, the lift kept).
- **Probe first:** run lengths and class constants by probe before the twin is installed.
- **MVP:** US1 (lit rooms with parity) on the host and one runtime; then US2 and US3 (pure codes and states), US4 and
  US5 (drawing, safety, tiers, digest, stills), then evidence and the close.

## Traceability

| Requirement | Tasks |
|---|---|
| FR-R03G1605-001 key, ambient, specular in linear light; shared base and glass | T-016, T-018, T-019, T-020, T-021 |
| FR-R03G1605-002 hues from `HueWheel.z12` / `vc_hueWheel`, integer and fractional | T-019, T-020, T-024 |
| FR-R03G1605-003 lit floors, film, hue-normalised pools, caps, dark floors | T-016, T-018, T-019 |
| FR-R03G1605-004 open and filter tiles, passing and closed pointers | T-020, T-022, T-023, T-024 |
| FR-R03G1605-005 tube sweep and pulse, integer beat, Reduce Motion | T-024, T-025, T-026, T-027, T-028 |
| FR-R03G1605-006 held, dim and warn targets, clash bars | T-016, T-024, T-031 |
| FR-R03G1605-007 states as uniforms from records; vertex codes, `cappedTube` | T-022 … T-025, T-027 |
| FR-R03G1605-008 radial palette backdrop below 5 % | T-018, T-019, T-021, T-027, T-028 |
| FR-R03G1605-009 CPU twin, parity 2/255 | T-007, T-010, T-019, T-020, T-021, T-035 |
| FR-R03G1605-010 shared glow, Reduce Flashing, variety scaling | T-026, T-027, T-028, T-030 |
| FR-R03G1605-011 tiers, governor, digest pinned on 3 platforms | T-029, T-030, T-034, T-035 |
| FR-R03G1605-012 truth untouched, GPU ownership, fallback | T-027, T-031, T-035 |
| FR-R03G1605-013 refusals `r3-g16.look` | T-022, T-029, T-030 |
| FR-R03G1605-014 lit stills, `SHA256SUMS`, flash counter, shared probes | T-028, T-031, T-036 |
| FR-R03G1605-015 the lamp lift, docs, baseline, reference regression | T-004 … T-015, T-019, T-034 (`cv-no-lamp-copy`), T-040 |

| Success criterion | Tasks |
|---|---|
| SC-R03G1605-001 17 parity grids on 2 of 2 runtimes | T-021, T-035 |
| SC-R03G1605-002 class order in 5 of 5 tier-0 stills | T-031, T-036 |
| SC-R03G1605-003 codes decode, 722 tubes end at the child's hue | T-022, T-024, T-034 |
| SC-R03G1605-004 states equal records; caps and glow reach in the twin | T-018, T-022, T-024, T-034 |
| SC-R03G1605-005 glow band, dark backdrop, tier 3 < 0.005 | T-028, T-035 |
| SC-R03G1605-006 flashes, Reduce Flashing, Reduce Motion | T-026, T-028, T-035 |
| SC-R03G1605-007 digest on 3 platforms, ≥ 10 refusals, fallback, leaks, fingerprint | T-029, T-031, T-034, T-035 |
| SC-R03G1605-008 5 lit stills per runtime, start stills, no device claim | T-031, T-036, T-045 |
| SC-R03G1605-009 lift tests, +1 baseline line, reference, adopter pins, group d ≤ 459 s | T-009 … T-015, T-038, T-039, T-040 |

| Other source | Tasks |
|---|---|
| Spec clarify Q9 / research D13 (R03-G10-05 pieces read only) | T-001, T-035 (`r1005-pieces-r2`), T-041 |
| Spec clarify Q10 / research D11 (CI group d) | T-034 (test time), T-038, T-039, T-044 |
| Research D14 (`qualityTiers` carried forward) | T-029, T-046 |
| Checklist F1 … F17 | F1 T-012; F2 T-014; F3 T-021; F4 T-031; F5 T-012, T-036; F6 §RECORD rule, T-034; F7 T-021; F8 T-024; F9 T-018; F10 T-016; F11 T-020, T-024, T-031; F12 T-024; F13 T-029; F14 T-028; F15 T-046; F16 T-015; F17 T-031 |

## Facts checked at tasks time (2026-12-26, HEAD `4de0c0ae0`)

- `git diff --stat efdc13929 HEAD` over the eleven `baseline` paths is empty; six commits since `efdc13929`, of which
  `53453a4c5` and `105dec3b2` (R03-G17-04) touched `Packages/ExperiencesRound03/Package.swift`, `README.md` and
  `docs/automatedtesting.md`, none `ci.yml` or the two package READMEs.
- `ColorVaults/` holds `Core`, `CoreTests`, `Scene` (`ColorVaultsScene.swift`, `ColorVaultsSceneCompiler.swift`),
  `SceneTests` (`ColorVaultsSceneTests.swift`, `ColorVaultsSceneProbeTests.swift`), `Experience`
  (`ColorVaultsGeometryDrawing.swift`) and `ExperienceTests` (`ColorVaultsStillTests.swift`, which reads
  `VC_WRITE_STILLS` as a folder at :95); `docs/apps/color-vaults/` holds `stills` only.
- `Package.swift`: the Color Vaults entries moved with R03-G17-04's experience targets: `ColorVaultsScene` :242 …
  :246, `ColorVaultsSceneTests` :247 … :252, the R03-G16-04 comment :253, `ColorVaultsExperience` :254 … :260,
  `ColorVaultsExperienceTests` :261 … :267; Polar Waveglass's from :393 (plan cites :226 … :251 and :394 … :478 at
  `efdc13929`).
- `docs/api/visualcore-public-api.txt` has 6,514 lines (a header plus 6,513 declarations).
- `.github/workflows/ci.yml` `round03-host-tests`: group a entry :292, filter :293 (5 games with `PhotonOrchard`);
  group c :312 / :313 (12 games); group d :324 / :325 (`SpectrumGarden|SurfaceSonata|InterferenceOrchard|
  PolarWaveglass|ColorVaults`), its R03-G16-04 comment at :323.
- `ShaderBundleTests.swift` `includes` :9 … :25, the last entry `"vc/glassfilm.glsl"]` at :25.
- `Packages/VisualCoreRendering/README.md` "## Base lighting (R03-G02-05)" at :422 (`vc/lighting.glsl` at :424);
  `Packages/VisualCore/README.md` VisualCoreShaderSource row at :12.
- `WaveglassShading.swift`: the seven inline lamp sites at :200, :205, :284, :289, :292, :294, :299, each matching
  `* (albedo * lit + SIMD3<Double>(repeating:`.
- `docs/apps/polar-waveglass/package-manifest.json` (364 lines): `WaveglassShading.swift` entry's `path` at :282 and
  `sha256` at :283 (analyze A20); `"schema": 1` at :342; `"shader_pins": {` at :343; the 19 pins at :344 … :362; the
  closing braces at :363 and :364.
- `ColorVaultsSceneTests.swift:202` … `:206` hold R03-G16-04's five scene pins (cv-001 … cv-081).
- `LitProgramTable.swift` and `vc/glassfilm.glsl` blobs equal research D13's (`git ls-files -s`); so do
  `RadialBackdropFrame.swift`, `UniformArrayPadding.swift` and `GlowSetting.swift`, added at analyze (A5).
- Ledger: R03-G16-05, R03-G17-04, R03-G23-02 and R03-G10-05 are `pending`; R03-G17-04's T-025 and T-034 … T-040
  and R03-G23-02's install, `ci.yml` move (T-026, T-027) and close are open.
- `README.md` holds another gate's uncommitted hunk; the R03-G16 row is line 127; `docs/automatedtesting.md`'s "Last
  updated" line is line 8.

## Points for analyze (2026-12-26, tasks step)

Settled by analyze on 2026-12-26 (§Analyze amendments: P1 A9, P2 A7, P3 A10, P4 A11, P5 A12, P6 A8, P7 A13, P8 A4,
P9 A14, P10 A15, P11 A16); the points stay as the tasks step wrote them.

- P1 Device task: plan §Technical Context and §Host SwiftPM commands name one [device] task gated by `guard-device`;
  as the brief and R03-G17-04 do, tasks has none and records the device items in the header only. Proposed: plan
  says "no device task; the device items are recorded in tasks.md's header for the device campaign".
- P2 Probe phases: plan §Host SwiftPM commands says the 200-scene sweep is one `static let` "shared by the look suite
  and the probe", but the probe is installed (T-016) before C's file and cannot reference it; T-016 keeps a
  single-phase probe on shared code (2 tests, plan row 24) and C's suite prints `PROBE codes`, `PROBE tubes` and
  `PROBE classes` (spec §Lessons). Proposed: plan's sentence names C's suite only; alternative: a probe phase 2
  after T-034 (an edit to `CV/SceneTests/`, so `host-look-rN` and `host-look-pin-rN` follow).
- P3 Lift READMEs in the lift commit: plan §Order of work 7 places both package READMEs with the docs; T-015 puts them
  in the lift commit (the R03-G17-04 T-008 practice), so the push carries its documentation. Plan's step 7 should
  read "checked".
- P4 `r1005-pieces-r2`: plan calls it "the implement baseline re-read", while `r1005-pieces` itself runs at the
  implement baseline (T-001). T-035 runs `-r2` (row 2's argv) only when a commit touched the two files since, so its
  exit 1 records the change before it is adopted; confirm, or make it a planned check at T-035 (exit 0 expected).
- P5 Push timing: the scene and experience commits wait for `ci-mirror-d` (T-038) so CI never runs an unmeasured
  group d; the lift and probe commits are pushed at once. Confirm against the "push every gate or about 30 minutes"
  rule (the wait is the install-to-mirror span, about 30 … 60 minutes).
- P6 `--timeout 540` for the script tests (plan rows 46 … 48, `script-tests-c` 320 … 340 s): R03-G23-02 T-031 gives
  them `--timeout 900`; plan's rule is 540 for every check. Kept at 540; a timeout is split by `-k` pattern, never
  by a longer limit, unless analyze decides otherwise.
- P7 `ci-time-<game>` names: written as lowercase slugs (`ci-time-color-vaults` …); plan names the stem only.
- P8 `documented-decls` count: contracts/look.md gives no planned number; T-002's contract compile prints it, and
  T-037's Expected takes it from there. The count should go into contracts/look.md §Guarantees at T-002.
- P9 Plan line citations moved: `Package.swift` :226 … :251 and :394 … :478 (plan, spec) are :242 … :267 and :393 …
  at HEAD; research D10's manifest lines 343 … 363 are the brace and the pins (pins :344 … :362); `pw-shader-pins`
  342 … 364 covers schema, pins and both closing braces. Plan and research should cite the HEAD lines.
- P10 Research D14 (`qualityTiers`): no Color Vaults experience core exists yet; T-029 asserts the table's 4 looks and
  T-046 carries the declaration to R03-G16-06 … 10. Confirm no task of this gate adds the core.
- P11 The pin-hold checks are ten (rows 14 … 23) and include `manifest-pw-write`, which writes; if a later check
  fails, `pw-revert` (T-014) restores both paths. Confirm `manifest-pw-write` counts as a pin-hold check rather than a
  preparation step.

## Analyze amendments (2026-12-26)

`/speckit-analyze` cross-checked spec, plan, research, data-model, contracts/look.md and contracts/lamp.md, quickstart,
tasks and both checklists against the committed code (VisualCoreShaderSource, VisualCoreRendering with
`LitProgramTable`, `GLSL/vc/`, `ShaderBundle` and its tests, `Packages/ExperiencesRound03/ColorVaults`, `PolarWaveglass`
with `docs/apps/polar-waveglass` and its manifest, `Packages/ExperiencesRound03/Package.swift`,
`.github/workflows/ci.yml`, `scripts/release_check.py`, `scripts/xcodebuild_package.py`), the ledger, R03-G23-02's
tasks.md, git history at HEAD `ee11ff416` and constitution 2.0.0. No critical and no high finding; 8 medium and 19 low,
each resolved in the documents below or kept with a reason; the tasks draft's points P1 … P11 are settled as A9, A7,
A10, A11, A12, A8, A13, A4, A14, A15 and A16. No task box is ticked by this step; no source, test, shader or GLSL file
is touched.

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| A1 | MEDIUM | contracts/look.md declared `extension ColorVaultsLitDrawing: GlowLitScene { public func glow(of look: VaultLook) -> GlowSetting? }`, an instance method; `GlowLitScene` requires `static func glow(of look: Look) -> GlowSetting?` (GlowLitScene.swift:25), as every adopting game writes it (PolarWaveglassLitDrawing.swift:682, ColorAlchemySpiresLitDrawing.swift:568) | `public static func glow(of look: VaultLook) -> GlowSetting?` in contracts/look.md, data-model.md, the frozen list, T-027 |
| A2 | MEDIUM | The contract omitted the four public witnesses a public `LitPartRenderScene` conformer must declare (`litLifecycle`, `litContent`, `unlitDrawing()`, `drawLit(_:content:)`; LitPartRenderScene.swift:81 … :100; Polar Waveglass :170, :490, :618, :632), and its uniform writers took the `@MainActor` `ShaderProgram` (ShaderProgram.swift:30) without isolation; it also called the forwarded public switches "internal seams" | Witnesses added to contracts/look.md (each with `///`), writers `@MainActor`, the seams sentence corrected (shared public switches, `useSnapshotForTesting(_:)` internal); research §0, data-model, frozen list, T-020, T-027 |
| A3 | MEDIUM | T-002's contract compile ran `swift build` on macOS only, where the `#if os(iOS)` Experience files are empty, so A1 and A2 (and D's and E's frozen names) would surface first at T-035 | T-002 adds a scratch simulator build of the copy (a copy of `xcodebuild_package.py` in the copy's `scripts/`, `--destination generic-sim --action build`, `timeout 540`); if the copy cannot be built that way the tick says so and T-035 is the first compile; `sim-27` added to T-002's Check |
| A4 | MEDIUM | P8: no planned Color Vaults count; `check_public_api.py --packages` counts distinct normalised first lines per folder (`sorted(set(surface))`), so a hand count of the contract is wrong (e.g. `public let tier: Int` already exists in ColorVaultsScene.swift) | Scan of a scratch copy of the committed folder plus the amended contract: 391 = 303 + 88 (386 as first written, + the static `glow(of:)` and the four witnesses); recorded in contracts/look.md §Guarantees and plan §Implementation decisions; T-002 re-measures it on the compiled copy and its figure is T-037's expectation; the 23 contract lines without `///` named for implement |
| A5 | MEDIUM | Clarify Q9 and `r1005-pieces` covered two of R03-G10-05's unrecorded pieces; Color Vaults also uses `RadialBackdropFrame.fragmentSource(prefix:colour:)` (same commit `6114df2c3`), `UniformArrayPadding.padded` and `GlowSetting` (`7700e9f5b`, an ancestor), and `RadialBackdropFrame.swift` and `GlowSetting.swift` lie outside `baseline`'s paths | `r1005-pieces` (row 2) and `r1005-pieces-r2` name five paths (base `6114df2c3`; `git diff --stat 6114df2c3 HEAD` over all five empty at `ee11ff416`); research D13 records the three new blobs; T-001, T-035, T-046, plan rows and decisions, spec amendment N2 |
| A6 | MEDIUM | R03-G23-02's T-027 may move a group-a game into group d or open a group e; T-039 hard-coded "a new group e", `ci-mirror-e` and five `ci-time-*` runs | T-039 takes the next free letter (`- group: f`, `ci-mirror-f`) and adds a `ci-time-<slug>` run for any game another gate moved into group d; plan §CI group d timing plan and §Conditional checks, conventions, spec amendment N4 |
| A7 | MEDIUM | P2: plan §Host SwiftPM said the 200-scene sweep is "shared by the look suite and the probe", but the probe (T-016) is installed before C's file and cannot reference it | Settled: single-phase probe on committed shared code only (two tests, row 24), sound because it needs only the lift (committed at T-015), the shared builders at `VaultSceneDetail.table`'s values and the probe-time constants as `fileprivate` literals; the installed twin's bounds are asserted by C's T-018 and T-024, and `PROBE codes`, `PROBE tubes` and `PROBE classes` come from C's suite. Plan sentence corrected; no probe phase 2 (it would force `host-look-rN` and `host-look-pin-rN`) |
| A8 | MEDIUM | P6: `script-tests-c` is estimated at 320 … 340 s against a 540 s run-check limit; R03-G23-02 T-031 gives the three script-test run-checks `--timeout 900` | Decided: `--timeout 900` for `script-tests-a`, `-b`, `-c` (T-043 argvs corrected; the argvs after `--` stay plan rows 46 … 48); the 540 s rule of §Conventions and plan §Run-checks names this one exception; quickstart step 8 |
| A9 | LOW | P1: plan §Technical Context, Constitution V and §Host SwiftPM named one [device] task; tasks has none | Decided: no device task; the device items stay in this file's header (the R03-G17-04 practice); plan's three places say so |
| A10 | LOW | P3: plan §Order of work 7 wrote both package READMEs with the docs, while T-015 puts them in the lift commit | Decided: lift commit (documentation travels with the API baseline line); plan steps 2, 7 and §Polar Waveglass adoption path 3 say so, step 7 only checks them |
| A11 | LOW | P4: plan called `r1005-pieces-r2` "the implement baseline re-read", which is `r1005-pieces` (T-001) | Decided: stays conditional at T-035 (runs only when a commit touched one of the five paths since `6114df2c3`; its exit 1 records the change, then read and adopted); T-001's base rule also covers `6114df2c3`; plan §Conditional checks |
| A12 | LOW | P5: push timing of the four commits against "push every gate step or about 30 minutes" | Confirmed: the lift and probe commits are pushed at once (the probe adds a non-failing suite of well under 1 s to group d, 396.3 s last measured); the scene and experience commits wait for `ci-mirror-d` (T-038), so CI never runs an unmeasured group d; plan §Order of work 4, 5 |
| A13 | LOW | P7: plan named the stem `ci-time-<game>` only | Confirmed: kebab-case slugs `ci-time-spectrum-garden`, `-surface-sonata`, `-interference-orchard`, `-polar-waveglass`, `-color-vaults` (plus any added game's slug, A6); plan §Conditional checks lists them |
| A14 | LOW | P9: `53453a4c5` (R03-G17-04) moved the `Package.swift` entries; plan cited :226–230, :231–236, :238–244, :245–251, :394–408, :429–478; spec :215–251, :238–244 (clarify Q5), :394–478; T-016 "from :393" (that is `PolarWaveglassCore`) | Re-read at `ee11ff416`: ColorVaults targets :231 … :267 (Scene :242 … :246, SceneTests :247 … :252, comment :253, Experience :254 … :260, ExperienceTests :261 … :267), `PolarWaveglassScene` :410 … :424, its Experience and tests :445 … :495, platforms :14. Plan, spec override and proposed files, T-016 corrected; clarify Q5 kept as a record (spec amendment N1). Research D10's "343 … 363" is the `shader_pins` block and stays, with the pins (344 … 362) and the `pw-shader-pins` range (342 … 364) added |
| A15 | LOW | P10: research D14 left the `qualityTiers` declaration "an open point for tasks" | Confirmed: no task here adds the experience core; T-029 asserts four looks and T-046 carries the declaration and its test to R03-G16-06 … 10; research D14 says so |
| A16 | LOW | P11: whether `manifest-pw-write`, a writing step, is a pin-hold check | Decided: it counts, so the pin-hold checks are ten everywhere (rows 14 … 23; plan §Polar Waveglass adoption path 2, research D10, T-011 … T-014, checklist CHK004): the manifest refresh is what keeps "package manifest with the packaged edit", so its failure withdraws the adoption through `pw-revert` like a changed pin |
| A17 | LOW | T-008 named the seven sites "pointer and held bead of the highlight path, pointer, rim, gold rim, held bead and held gate"; the source (WaveglassShading.swift:200 … :299) has pointer and misplaced bead (highlight path) and pointer, rim, held bead (gold), misplaced bead and held gate (plain path), as plan path 1 says | T-008 corrected |
| A18 | LOW | T-009 and contracts/lamp.md gave the new include line with a trailing comma, the `]` "moving", and "its only change", but the edit changes two lines (ShaderBundleTests.swift:25 gains the comma, a new :26 closes the list) | Both texts give the two exact lines; `git diff -U0` shows two lines |
| A19 | LOW | CLAUDE.md rule 7 keeps iOS 26 runs and the reference regression for X gates; this phase gate runs both | Kept, the reason now in plan §Constitution Check: the lift changes VisualCore and VisualCoreRendering (rule 13, II-a) and SC-001, SC-007, SC-008 name both runtimes (the -05 standard of R03-G09-05 and R03-G10-05) |
| A20 | LOW | T-013 cited the manifest's `WaveglassShading.swift` entry at :282, the `path` line; the hash the write refreshes is :283 | T-013 and research D10 cite both |
| A21 | LOW | spec §Exit gates had `ci-mirror-d` "within 540 s" against SC-009's 459 s; spec §Lessons printed `PROBE pool-centre <id> <luminance>` while T-018 prints one line per hue | "within 459 s, a warning above 432 s"; `PROBE pool-centre <hue> <luminance>` |
| A22 | LOW | No artifact said where `#version 300 es` comes from (constitution I: OpenGL ES 3.0 on ANGLE → Metal) | Plan §Technical Context, contracts/lamp.md, T-020 and spec amendment N3: the shared `ShaderLibrary` writes it (ShaderLibrary.swift:71) and refuses any other directive; no game source or include carries one |
| A23 | LOW | quickstart step 6 exported the write switch "to `docs/apps/…`", a relative folder the simulator test process cannot resolve (checklist F5) | The absolute folder (repository root joined with it), created first, in that run's shell only |
| A24 | LOW | data-model padded `VaultStateUniforms`' vector arrays "by `UniformArrayPadding.padded`", which takes `[Float]`; the plan's uniform list sums to 41 vectors for the vault program (`u_eye`, six light, ten look and state, 24 room) against the model's 44 | data-model: flattened first, padded to 48, 22 and 22 floats (scalar arrays to 12); the 44 bound stays the asserted limit (counting rule of spec §Nonfunctional guardrails) and the compiled counts go to plan §Implementation decisions (T-046), where a difference from the model is explained |
| A25 | LOW | contracts/look.md states that every declaration carries `///`, yet 23 of its public lines have none (field groups of `VaultLook`, `VaultShading`, `VaultStateUniforms` …) | Named in §Guarantees: each needs its own `///` line at implement (`documented-decls` expects 0 undocumented) |
| A26 | LOW | spec §Proposed files omitted `Packages/VisualCoreRendering/README.md` (checklist F16) | Added with the lift's paragraph |
| A27 | LOW | §Commits named no commit for the ticks of T-001 … T-003 | A setup commit: `tasks.md` and `research.md` (§0), with contracts/look.md's measured count, no source path |

Checked without finding (2026-12-26, HEAD `ee11ff416`): experience `r03-g16.color-vaults`, tier premium, code R03-G16
(`docs/catalog/experience-catalog.json`); platforms iOS 26.0 and macOS 15.0 in all three packages; evidence on
`sim-27.2` and `sim-26.5` only, no physical destination in any argv; all 50 planned names and argvs of tasks equal
plan's rows (script-test timeouts aside, A8), each non-`timeout` argv with `--timeout`; GLSL ES 3.00 through the shared
expansion; GL on the main actor with the context current (`LitPartRenderScene`, `GlowLitScene`, `ShaderProgram`
`@MainActor`); `LitShading` (LitShading.swift:83; `base` :97, `specular` :113 returning `Double`, so callers pass
`SIMD3(repeating:)`, `capLuminance` :156, `fitted` :170, `encode` :187), `GlassShading.tint` :55 and `colour` :65,
`HueWheel.z12` :24, `linear(step:)` :86, `uniforms` :97, `linear(wrapping:)` :107,
`TravellingWave.gain(…, beat:, period:)` :30 and `maxStep` :50, `RadialGradient` :39, `color(at:)` :76,
`firstChannel(above:prefix:)` :98, `VertexCode.coded` :71, `uncoded` :47, `code(uvx:scale:)` :113, `cappedTube` :137,
`VertexCodeRun` :25, `LookEncoding` :14, `LookEncoding.constantsLine` :23, `FieldRangeCheck.firstRefusal` :30,
`GlowSetting` :28 and `graph` :119, `GlowSetting.encodingFields(_:)` (GlowSettingEncoding.swift:18), `LitLight.refusal`
(LitLightRefusal.swift:19), `FrameTimeGovernor.init` throws `FrameTimeGovernorError` (:61), `UniformArrayPadding.padded`
:13, `ProjectedCoverage.glowBand` (CoverageLayers.swift:104), `Mesh.subMesh(triangles:)` (MeshSelection.swift:14),
`FlashCounter.mostInWindow` :64, `EffectScene.glowWrapped` (EffectSceneGlow.swift:20), `LitPartDrawing.retiredLimit` 16
(:99), `LitProgramSource.table` :35 and `lookup` :55, `RadialBackdropFrame` members; Color Vaults:
`VaultCurriculumManifest.standard` :331, entry fields :405 … :427 (`entries` :470), `VaultSceneCache` :559,
`init(level:)` :603, `snapshot(setting:tier:)` :626 (mutating, typed throws), `layout` :123, `camera` :188, builders
:227, :260, :311, :348, :375, records :56, :89, :101, :124, snapshot :253, :261, :275, `VaultPartKind` :23,
`VaultScenePart` :151, `VaultSceneDetail.table` :197 (run lengths 36, 60/48/36/24, 145/101/65/37, 380/212/212/92,
209/135/77/45 recomputed from its rows), `ColorVaultsReplay` :35, `ColorVaultsPlay.fingerprint` :191, `VC_WRITE_STILLS`
at ColorVaultsStillTests.swift:95, the five scene pins at ColorVaultsSceneTests.swift:202 … :206; Polar Waveglass: the
seven sites, 19 pins, 21 golden frames, six still folders (four with `SHA256SUMS`), the manifest's 84 files all under
`Packages/ExperiencesRound03`, test classes named in `pw-sim-*`; `ShaderBundleTests` :9 … :25; `ci.yml` group d
:324/:325 with comment :323, group a :292/:293, group c :312/:313; README R03-G16 row 127, `docs/automatedtesting.md`
line 8, VisualCore README row :12, VisualCoreRendering README :422 … :426; API baseline 6,514 lines,
`check_public_api.py` 6513 and Color Vaults 303; the release-check chunk names of `reference-1`, `reference-2` and
`package-manifest-r03-g09`; `compare_stills.py`, `compare_line_range.py`, `check_package_manifest.py`,
`check_documented_api.py` options as used (the consumer check over ColorVaults passes today, 87 names);
`git grep --no-index -L` exits 0 exactly when the file lacks the patterns; `.build/`, `.build-typecheck/` and
`.autonomy/private/` ignored. Coverage: 15 of 15 FR and 9 of 9 SC have tasks; every task maps to a requirement or a gate
step; no constitution conflict.

## Implement amendments (2026-12-26)

- I1 (rule 13; T-009, T-015): integration agent G found Color Vaults' drawing uploading `vec4[12]` and `vec2[11]`
  through a game-local `setVectors` that called GL directly. Two shared setters joined the lift in
  `ShaderProgram.swift`: `setIfPresent(_:vec2Floats:)` and `setIfPresent(_:vec4Floats:)` (one private body; the type
  check, clamp to the active size and silent skip of `setIfPresent(_:floats:)`), tested by the new XCTest
  `ShaderProgramVectorArrayTests` (2 tests, `PROBE vector-arrays u_quad size 2 u_pair size 3`), added to the
  `--only-testing` lists of `host-rendering-parity` and `-26`. The API baseline grows by three lines, not one (6,514 →
  6,517; `api` 6516 public declarations). The game-local setter and its `import CVisualCoreGL` are not installed.
- I2 (T-024, plan §Fail-closed): lights past their count draw the warn class on the GPU, as the CPU twin's
  `partClass` already gives `.warn` (`VaultPartClass` has no "tube at core 0" class); the warn parity grid is 0/255.
  The documents' "tube at gain 0 capped as warn" reads "the warn class".
- I3 (T-030 … T-035, agent G): the dark-target test uses `>= 11.5 && < 12.5` from `ColorVaultsLevel.darkTarget`,
  equal to the CPU's `rounded() == 12`; the parity test's zero grids de-duplicate by class and solved flag (12 grids,
  `zero-floorLit-solved` added) and bind the backdrop uniforms by `ColorVaultsShaders.Uniform` names; the lit-still
  test measures floors per chamber where no higher floor covers them, and draws cv-081's start check at 2,048 so its
  one closed pointer has 16 px (the 4 px minimum and every cap kept).


## Phase 13: Convergence

Converge round 1 (2026-12-26): two stale source comments found by the reconcile (T-046); no other gap.

- [X] T-R03G1605-049 (lead) Correct the lights line of the `VaultShading` classification doc comment in
  `Packages/ExperiencesRound03/ColorVaults/Scene/VaultShading.swift:246` from "(a tube at gain 0 capped as warn)" to
  name the warn class as implement amendment I2 defines it; comment only, no behaviour change (the code at :271–272
  already matches). Check: next free `build-scene-rN`, `host-look-rN` (pins unchanged) and `documented-decls-rN`
  (390/0) exit 0. Refs: implement amendment I2 (contradicts). — Verified 2026-12-26: VaultShading.swift:246-247 lights line now reads 'a code past the tube count draws the warn class' (comment only); build-scene-r1, host-look-r1, host-look-pin-r1 (pin unchanged) and documented-decls-r1 (390/0) exit 0
- [X] T-R03G1605-050 (lead) Correct the uniform budget header of
  `Packages/ExperiencesRound03/ColorVaults/Experience/ColorVaultsShaders.swift:73-80` to the compiled counts (gate
  29, clashes 16, the others 41/28/28/5 as printed by PROBE uniform-vectors); comment only. Check: next free
  `sim-27-rN` and `sim-26-rN` exit 0 with the same PROBE cv-look-digest and uniform-vectors lines (no still can
  change, so no stills rerun). Refs: research D6 as reconciled (contradicts). — Verified 2026-12-26: ColorVaultsShaders.swift uniform budget header now gives the compiled counts (gate 29, clashes 16; vault 41, lights 28, targets 28, backdrop 5), comment only, committed in 25c9d92e7; sim-27-r1 and sim-26-r1 exit 0 (61 scene + 19 experience tests), PROBE cv-look-digest 5c9ae0cc...0b30 and the six uniform-vectors lines equal to sim-27/sim-26
