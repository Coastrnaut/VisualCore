# Implementation Plan: R04-F05 — Shader variant compilation and emissive pass (Round 4)

**Branch**: `r04-f05-shader-variant-compilation-and-emis` (spec directory only; work on `main`) | **Date**: 2026-12-27 |
**Spec**: [spec.md](spec.md)

**Corrected at tasks, 2026-12-27** (K1 … K12); the list stands at the end. **Ruling R-reuse** of the same day adds one
requirement (FR-R04F05-013) on renderer reuse in `LitPartDrawing`; it stands under §Rulings.
**Corrected at analyze, 2026-12-27** (L1 … L9); the list stands at the end.

**Input**: the clarified spec (O1 … O5, binding) and the archived `/speckit-plan` prompt with its canonical overrides
(ADR-0009, Auto-Creator.md §13, §19, §21).

Figures marked (model) were computed by `.autonomy/private/lead-scripts/r04f05/r04f05_model.py` and are predictions
until a test reproduces them. What the tests measured stands in §Measured.

## Summary

Six small additions to existing types, an audit of 37 shading needs of the 25 games, one lifted test scene, and one
repair inside `LitPartDrawing`.

- **P1** `LitProgramSource.table(stages:backdrop:)`: own vertex stage and switches per program class, typed refusals.
- **P2** `DispersionShading` with `vc/disperse.glsl`; **P3** `ContourShading` with `vc/contour.glsl`; **P4**
  `VertexMotion` (`Move`, `Twist`) with `vc/motion.glsl`: CPU twin first, one order of operations.
- **P5** `key` of the `emissive` pass, `GlowKey`, `LitShading.capPeak` with `vc/peak.glsl`.
- **P6** `TravellingWave.breath`; dropped when an earlier VisualCore gate has brought it.
- **Lift** `LitPieceScene`, public test support: the scene five games copied and stills 1 to 4 need (research D9).
- **R-reuse**: a part that changes only its program class keeps its old renderer for the way back (research D16).
- **Eight amendments** A1 to A8 are written into the spec (Clarifications, "Amended at plan, 2026-12-27"), and the
  checklist's findings F1 to F23 under "Amended at checklist, 2026-12-27".

## Technical context

- **Language:** Swift 6, strict concurrency; GLSL ES 3.00 through ANGLE; Python 3 standard library for the models.
- **Existing pieces used:** `ShaderLibrary`, `ShaderBundle`, `DefineSet`, `VariantCombination`, `LitProgramSource`,
  `LitBackdropProgram`, `ResourceRegistry`, `LitPartDrawing`, `LitProgramUniforms`, `LitShading`, `TickBlend`,
  `TravellingWave`, `GlowSetting`, `PassSchemas`, `EmissiveReference`, `EmissivePass`; for tests `ParityRun`,
  `ParityScene`, `ParityGrid`, `ProjectedCoverage`, `HueReading`, `StillProbe`, `RegressionFixtures`, `EffectHarness`.
- **Storage:** none. **Platforms:** host macOS for the twins, iOS 27.2 simulator, one iOS 26.5 parity run.
- **Budget:** at most 64 programs per table, 64 KiB per text, one more program when a peak glow is used; no new target,
  texture or buffer. **API:** 44 added lines (counted with the scan of `check_public_api.py` over the contract, again
  at tasks): `VertexMotion.swift` 17, `DispersionShading.swift` 7, `ContourShading.swift` 3, `LitShading+Peak.swift` 1,
  the two glow files 4, breath 1, `LitProgramTable+Stages.swift` 6, `LitPieceScene.swift` 5. R-reuse adds none: its
  store is private.
- **Performance:** one claim in counts, not in time: SC-R04F05-009. Fragment cost and thermals belong to the device
  campaign.

## Architecture

```text
VisualCoreMath <- VisualCoreShaderSource (P2, P3, P4, capPeak)      VisualCoreParameters (P6)
              \<- VisualCoreEffectsGraph (key, GlowKey, prefilter twin)
                         |                       |
                         v                       v
VisualCoreRendering (table(stages:), vc/*.glsl, LitPieceScene) <- VisualCoreEffects (peak prefilter, EmissivePass)
                         |
        OpenGL ES 3.0 -> ANGLE -> Metal (unchanged)
```

- **No new edge between product targets.** One test target gains products it imports (amendment A3).
- **Truth and picture.** Rules stay in exact integer types (`LatticeRefraction`, ticks). A twin gives what the shader
  shows; nothing reads a pixel back into a rule.
- **Context lifecycle.** Tables and motion values are pure. GPU objects belong to `ResourceRegistry`, `LitPartDrawing`
  and `EffectRenderer`, as today; the peak program lives in its `EmissivePass`.
- **App.** No target link, `project.yml`, app source or experience changes. **ADR:** none needed (research D15).

## Constitution check

| Principle | Before design | After design |
|---|---|---|
| I Proven Renderer Only | due: shaders change | pass: GLSL ES 3.00 in new include files on the existing path |
| II App-Neutral Public API | due | pass: no game's name in a declaration; the consumers are named in the audit only |
| II-a Preserve the Reference | due: VisualCore changes | pass when `reference-1` and `reference-2-x` pass on the final tree |
| III Explicit GPU Lifecycle and Thread Ownership | due: one more program | pass: built lazily with the context current, before a target is acquired; spare renderers follow the owner's release, context-loss and main-actor rules |
| IV Host-Testable, Test-First | pass | pass: every formula has a twin with host tests, written first |
| V Implementation Before Devices | pass | pass: no device step |
| VI Evidence Over Assertion | pass | pass: model figures are named predictions; stills are checked by numbers |
| VII Native, Accessible UI | not touched | the glow keeps hues apart but is never the only cue; clue patterns stay required |
| VIII Public Apple APIs, Privacy | pass | pass: Foundation and existing modules only |
| IX Bounded Untrusted Input | due | pass: typed refusals, 64 classes, finite ranges; `key` outside 0 … 1 refused |
| X Licensing and Provenance | pass | pass: own formulas and text |
| XI One App | pass | pass: packages only |
| XII One Purchase, No Advertising | pass | pass: untouched |
| XIII Code-Driven Visuals | due | pass: copy check below; no recorded picture changes |

## Copy check

Greps over `Packages/` at `37037af35`, 2026-12-27.

| Piece | Grep | Found | Decision |
|---|---|---|---|
| table with stages | `static func table(` | LitProgramTable.swift:35, one vertex text, no defines | add P1 beside it |
| merge loops | `expandIncludes(source` in the five shader files | five loops (spec, Counterexample 2) | stay (O2); P1 is their form with checks |
| variants, cache, warm-up | `struct ShaderVariantSet`, `func prewarm` | SS/ShaderVariantSet.swift:58, R/ResourceRegistry.swift:271 | used |
| refraction | `refract(`, `struct LatticeRefraction` | none in GLSL; VisualCoreMath/LatticeRefraction.swift:44, exact rule | add P2, a look only |
| repeated line | `vc_clueStripe`, `fwidth` | vc/clue.glsl:47, hard, no width | add P3 |
| vertex motion with inverse | `vc_motion`, `struct TickBlend` | none; TickBlend.swift:8 gives time only | add P4 on top of it |
| glow key | `"emissive"` | PassSchemas.swift, luminance only | add one parameter |
| caps | `static func capLuminance`, `static func levelled` | LitShading.swift:156, LitShading+Levelled.swift:22 | add `capPeak` in the same form |
| breath | `func breath` | five games, none shared | add P6 |
| dot, cross, unit of `SIMD3` | `private static func dot` | private in LitShading | internal `ShadingVector` for the two new twins; `LitShading` stays |
| vertex piece scene | `MotionScene`, `PieceScene`, `DeformScene` | five games | lift `LitPieceScene`, guarded test support; the five adopt later |
| renderer reuse | `spare`, `reuse` in `R` and `FX` | no `spare`; `reuse` only for buffers, pooled targets, cached programs and coded meshes (`CodedPartCache`), never for renderers; `PartMeshDrawing` has one program and needs none; Photon Orchard keeps variant copies under keys of their own | private store in `LitPartDrawing` |
| cell-fragment harness | `CellFragments`, `glslCellPreamble` | game texts; ParityTables.swift | not lifted; `ParityGrid` used |

## Files

`VC` = `Packages/VisualCore`, `VR` = `Packages/VisualCoreRendering`. One writer per file.

| File | Kind | Writer |
|---|---|---|
| `VC/Sources/VisualCoreShaderSource/ShadingVector.swift`, `DispersionShading.swift`, `ContourShading.swift` | new | A |
| `VR/Sources/VisualCoreRendering/GLSL/vc/disperse.glsl`, `contour.glsl` | new | A |
| `VC/Tests/VisualCoreShaderSourceTests/DispersionShadingTests.swift`, `ContourShadingTests.swift` | new | A |
| `VC/Sources/VisualCoreShaderSource/VertexMotion.swift`; `VR/…/GLSL/vc/motion.glsl` | new | B |
| `VC/Tests/VisualCoreShaderSourceTests/VertexMotionTests.swift`, `ShaderTwinDigestTests.swift` | new | B |
| `VC/Sources/VisualCoreShaderSource/LitShading+Peak.swift`; `VR/…/GLSL/vc/peak.glsl` | new | C |
| `VC/Sources/VisualCoreEffectsGraph/GlowSetting+Key.swift`, `EmissiveReference+Peak.swift` | new | C |
| `VC/Sources/VisualCoreParameters/TravellingWave+Breath.swift` | new | C |
| `VR/Sources/VisualCoreEffects/EffectShaders+EmissivePeak.swift` | new | C |
| `VC/Tests/VisualCoreShaderSourceTests/LitPeakTests.swift`; `VC/Tests/VisualCoreEffectsGraphTests/GlowKeyTests.swift`; `VC/Tests/VisualCoreParametersTests/TravellingWaveBreathTests.swift` | new | C |
| `VR/Tests/VisualCoreEffectsTests/EmissivePeakTests.swift`, `Round4GlowStillsTests.swift` | new | C |
| `VR/Tests/VisualCoreEffectsTests/EmissivePassTests.swift` (`EmissiveRun.key` only) | edit | C |
| `VR/Sources/VisualCoreRendering/LitProgramTable+Stages.swift`, `LitPieceScene.swift` | new | D |
| `VR/Tests/VisualCoreRenderingTests/LitProgramStageTests.swift`, `LitPieceSceneTests.swift`, `Round4ShaderParityTests.swift`, `Round4ShaderStillsTests.swift` | new | D |
| `VR/Tests/VisualCoreRenderingTests/LitPartReuseTests.swift` (R-reuse) | new | D |
| `VR/Sources/VisualCoreRendering/LitPartDrawing.swift` (R-reuse: `sync`, `release`, `forget`, one private store, `///` texts) | edit | D |
| `VC/Sources/VisualCoreEffectsGraph/PassSchemas.swift`; `VR/Sources/VisualCoreEffects/EffectPasses.swift` | edit | lead |
| `VR/Sources/VisualCoreEffects/EffectRenderer.swift` (internal test switch, contract P5) | edit | lead |
| `VC/Tests/VisualCoreEffectsGraphTests/EmissiveSchemaTests.swift` (:17–21); `VR/Tests/VisualCoreRenderingTests/ShaderBundleTests.swift` (four names) | edit | lead |
| `VR/Package.swift` (test target `VisualCoreEffectsTests`) | edit | lead |
| `docs/architecture/shading-audit-round4.md`, `docs/architecture/shading-audit-round4/ios27/` (6 PNGs, `SHA256SUMS`) | new | lead |
| `docs/api/visualcore-public-api.txt` and both package READMEs (in the commits W1 and W2), `docs/architecture/shaders.md`, `docs/automatedtesting.md`, `README.md`, `docs/catalog/shared-feature-map.json`, `Auto-Creator.md` (rendered) | edit | lead |
| `.autonomy/private/lead-scripts/r04f05/r04f05_model.py`, `audit_round4_shading.py` | private, not committed | lead |

`scripts/`, `.github/workflows/ci.yml`, `VC/Package.swift`, `project.yml`, all experience packages, every existing
`vc` file and every existing test of `LitPartDrawing` stay as they are.

## Tests

New host tests are fixed inputs and short loops, together well under 30 s. No wall-clock assertion.

| Suite | Tests | Proves |
|---|---|---|
| `DispersionShadingTests` | 8 | three angles; 41° case; equal ratios give equal rays; mirror above the critical angle; normal turned; straight ray; unit lengths on a grid; refusals in order |
| `ContourShadingTests` | 7 | four values; two means (4,000 samples, 1e-6); one tone from half a spacing for five footprints (A1); negative values and symmetry; range 0 … 1; half width 0; refusals in order |
| `VertexMotionTests` | 10 | rest bit-equal (both); return on 125 points in ±4 (both); normals against central differences (both); height kept; mirrored `TickBlend` frames bit-equal; axis stored unit; refusals in order, each bound just outside |
| `ShaderTwinDigestTests` | 1 | the twin digest of 264 values equals the model's |
| `LitPeakTests` | 4 | peak at most the cap; hue ratios kept; colour under the cap unchanged; bad caps give black |
| `GlowKeyTests` | 6 | seven colours at 0.45 and the luminance zeros; `.luminance` graph equal to the old one, encoded bytes equal; `.peak` adds one entry; Reduce Flashing; schema refuses −0.1 and 1.1 |
| `TravellingWaveBreathTests` | 3 | bit-equal to `gain`; wrap; degenerate period |
| `LitProgramStageTests` | 8 | three classes compile and link; three byte-equal pairs; still class shares the cache; defines reach both stages; four refusals; limit equals the cache size |
| `LitPieceSceneTests` | 2 | draws and releases; a failed build is thrown and leaves no part |
| `Round4ShaderParityTests` | 8 | seven grids; `cellsKeepTheirDistance` |
| `EmissivePeakTests` | 6 | one line differs; no key equals key 0 byte for byte; compile counts 3, 4, 4; `glow-peak` grid; a broken peak text (test switch) passes the input through; context rebuild |
| `LitPartReuseTests` | 8 | R-reuse: 100 selections build nothing after the first of each class; the same bytes as a fresh drawing; three classes; a changed mesh, a vanished key and a refused build; context loss; release |
| `Round4ShaderStillsTests`, `Round4GlowStillsTests` | 4 and 2 | the six stills, each with a control that must fail where the data model names one |

Host 39 new tests, simulator 38. **Fixture format:** literals in the test files and the digest layout of
[data-model.md](data-model.md); no fixture files. A test title lists what it covers; it is one test function, or one
parameterised function per line where the cases are equal in form.

**CI:** job `host-tests` runs `swift test --package-path Packages/VisualCore` without a filter, so the host suites run
there with no edit. The static job runs the API, documents, steering and script checks. The rendering tests need ANGLE
and a simulator and run locally only, as for R04-F04.

## Audit

`docs/architecture/shading-audit-round4.md`, in the shape of the geometry audit of R04-F04: header; verdict; § 1 totals;
§ 2 needs, one heading per family; § 3 the pieces P1 … P6 with formula, twin and first users; § 4 parity results and
the twin digest per platform; § 5 the six stills with SHA-256; § 6 deferred work (second render target, particles).

- **Need row:** `| number | games | need | geometry need | declarations | verdict |`; a declaration is written as
  `` `Name` File.swift:line `` or `` `vc_name` VisualCoreRendering/GLSL/vc/file.glsl:line `` relative to a package's
  `Sources`.
- **Totals (prediction of the script):** 37 needs, 8 families, 25 games, 9 of 9 portrayal needs; 11 covered,
  9 composition, 13 gap (P1 1, P2 3, P3 4, P4 1, P5 4), 3 lift, 1 for R04-F06; 37 declarations, of which 24 exist.
- **Games per piece** in the script equal the spec's table for P2 … P6; for P1 it lists the five Temporal games, and the
  text says that every game may use it.
- **Exit codes by design:** without `--before-build` the script exits 1 while a declaration is missing: 13 before W1, 7
  between W1 and W2 (the stage table and the GLSL functions), 0 after W2. That run, with or without `--audit`, is
  therefore no check row before step 8. `--before-build` hides a missing piece, so only row 3 may use it.
- **P6 dropped:** then the script's entry `TravellingWave.breath` is pointed at the other gate's file first, or row 25
  cannot pass.
- **Script:** `audit_round4_shading.py . --audit <doc>` exits 1 on a missing declaration, a wrong line, a missing or
  repeated row, a wrong family, game, need number or verdict, and wrong totals. Run on the sources of 2026-12-27 with
  `--before-build` it finds all 24 existing declarations.

## Two writers

Corrected at tasks, 2026-12-27 (K1, K2, K8).

| Gate | What it changes in VisualCore or VisualCoreRendering | Shared with this gate |
|---|---|---|
| R03-G17-06 | shared twist lifts in VisualCoreScenes; in HEAD since `40a437737` | nothing any more |
| R03-G18-06 | `DrawnStatePacer`, `CarrySession`, `SceneAnnouncements.finished`; lift commit `ba0c2c24f`; its window is closed (reference rows green) | baseline, READMEs |
| R03-G19-06 | `TickPacer`, `TickScrub`, and `PuzzleSlotStrip` in VisualCoreUI | baseline, both READMEs |
| R03-G24-04 | six lifts in VisualCoreMath, Simulation, Scenes | baseline, README |
| R03-G25-04 | nothing (it takes no window) | nothing |
| R03-G16-09 | two additions to VisualCoreTestSupport, in a small window whenever no other one is open | baseline, README |

No source file has two writers, and none of them brings `breath`. Rules:

1. **One VisualCore change is open among all gates.** It is open from the first edit under `Packages/VisualCore`,
   `Packages/VisualCoreRendering` or `docs/api` in the working tree until it is committed and its reference rows are
   green. This gate has one such change, made of two commits, W1 and W2. It opens when R03-G24-04 has closed its own
   and `git status --short -- Packages docs/api ':!Packages/Experiences*'` prints nothing.
2. **The baseline is regenerated on the tree being committed**, never merged by hand. Counts are relative: N is what
   `api-before` prints at the first task, N + 33 after W1 and N + 44 after W2.
3. **Order (ruled):** R03-G18-06, R03-G19-06, R03-G24-04, then this gate. No source depends on it; it only keeps those
   games from waiting. Drafts in scratch do not wait.
4. **Reference regression:** every gate records its own rows. They run at the end of this gate's window, on the
   committed tree, in a clone whose sources are proven equal (row 21). A run is never copied from one gate's evidence
   into another's.
5. **P6** is dropped when `git grep "func breath" -- Packages/VisualCore/Sources` finds a hit at the first task.
   Then its files, three tests and one API line go, the audit names the other declaration and the audit script looks for
   it there.
6. **Other gates may commit in their games meanwhile.** Row 19 therefore compares each commit of this gate with its own
   parent, never `<base>` with the working tree (K9).

## Order of work

Corrected at tasks, 2026-12-27 (K2 to K8).

1. **Start (lead).** `<base>` is HEAD at the first task, written as a hash; it holds the lifts of the three gates
   before this one. Row 1, 3 and 36. Because `<base>` is that HEAD, no later diff row shows what moved since the plan:
   `git log 37037af35..<base>` over both packages is read, and the greps of the copy check are repeated.
2. **Drafts (agents A, B, C, D in parallel; free from now on).** Tests first, then source, in scratch, against the
   contract. Nothing is compiled in the repository and no agent commits.
3. **W1, `Packages/VisualCore` (lead).** The twins, `LitShading+Peak`, breath, `GlowKey`, the prefilter twin, the
   schema line and all host tests. Rows 4 to 10 and 37 (33 lines). The README of this package goes into the same
   commit. Not pushed.
4. **W2, `Packages/VisualCoreRendering` (lead).** Four `vc` files, the stage table, `LitPieceScene`, the peak
   text, `EmissivePass`, `EffectRenderer`, the renderer reuse in `LitPartDrawing`, their tests, `ShaderBundleTests`,
   `EmissivePassTests`, `Package.swift` and the README. Rows 38 (11 lines), 27, 40 and 41; commit; not pushed.
5. **Simulator, from an export of W2.** Row 11 first: no host row and no other gate compiles this package before a push,
   and CI's app build does. Then 12, 42, 13, 14, 15, 39, 16 and 43 to 48, in this order. A fix that changes the order
   of operations or a range changes contract, twin and shader together; then rows 4, 7, 9 and 14 are run again
   (`-rN`), row 2 too if the digest moves. Every fix is committed and exported again, and the build is repeated first.
6. **Whole tree.** Rows 17 to 22 on the final sources, the reference rows alone. Then the push of W1 and W2 together,
   and the VisualCore change is closed.
7. **Pictures.** Copy the six PNGs, write `SHA256SUMS`, rows 23 and 24; look at all six.
8. **Audit and documents (lead).** Rows 25, 26 and 28 to 30. No file under `Packages/` is edited any more.
9. **Close (lead).** Script tests alone, CI read or its deferral, `/speckit-converge` until nothing is appended, catalog
   last, seal, record.

**Why two commits.** They follow the package border: W1 is the CPU side and is proven on the host alone, W2 is the GPU
side and needs the simulator. Between them the schema accepts `key` 1 while the pass still draws the luminance glow, and
the twins name GLSL files that do not exist yet. No caller exists, so an app build at W1 alone is complete and correct.
A push takes every earlier commit along, so no gate pushes from the commit of W2 until row 11 has passed. No game may
use `key`, a twin of P2 to P4 or `capPeak` before W2 is in. Rows that need both sides (3 without its flag, 12 to 16,
25) are not run on W1.

Audit text (step 8) can be written while the simulator runs. Never at the same
time: a source edit, also of another gate, during a row that compiles that source; script tests with any other row. At
most four agents.

## Checks

Each row is `python3 scripts/migration_ledger.py run-check --gate R04-F05 --name <name> -- <argv>`. Seconds are
estimates. A rerun takes `-rN`. The tick quotes the number of tests; 0 tests is no pass. `<pkg>` stands for `python3
<export>/scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package`;
it is written out in the real call. `\|` is a plain `|`.

| # | Name | Argv | Proves | s |
|---|---|---|---|---|
| 1 | `baseline-shader` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests` | passes before any change | 60 |
| 2 | `model` | `python3 -I -B .autonomy/private/lead-scripts/r04f05/r04f05_model.py` | 26 checks; twin digest `d6627d0e…b07982b`, fixture digest `22848727…f91623` | 1 |
| 3 | `audit-before` | `python3 -I -B .autonomy/private/lead-scripts/r04f05/audit_round4_shading.py . --before-build` | the 24 existing declarations stand | 1 |
| 4 | `host-shader` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreShaderSourceTests` | SC-002, 003, 004, peak cap, digest; 30 new tests | 60 |
| 5 | `host-effects` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreEffectsGraphTests` | SC-005 on the CPU; 6 new tests | 40 |
| 6 | `host-parameters` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreParametersTests` | P6; 3 new tests | 40 |
| 7 | `twins-release` | `timeout 540 swift test -c release -Xswiftc -enable-testing -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/VisualCore --filter ShaderTwinDigestTests` | the same digest with the optimiser | 200 |
| 8 | `look-pins` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'lookDigestIsPinned\|pinnedLookDigest\|lookDigestIsTheEncodingDigest'` | 19 tests over the stored look digests of 18 games: unchanged by P5 | 200 |
| 9 | `host-full` | `timeout 540 swift test --package-path Packages/VisualCore` | whole package, as CI job `host-tests` | 200 |
| 10 | `type-check-scan` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow expression; the folder is removed first, because the scan reports only what it compiles again; it does not see VisualCoreRendering | 300 |
| 11 | `sim-build-27-x` | `<pkg> --destination sim-27.2 --action build-for-testing` | compiles once | 400 |
| 12 | `parity-27-x` | `<pkg> --destination sim-27.2 --action test --result-name r04f05-parity-27-x --only-testing VisualCoreRenderingTests/Round4ShaderParityTests VisualCoreRenderingTests/LitProgramStageTests VisualCoreRenderingTests/LitPieceSceneTests VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramTableTests VisualCoreRenderingTests/LitPartReuseTests VisualCoreEffectsTests/EmissivePeakTests` | SC-001, 006, 009; every include alone and together | 130 |
| 13 | `effects-27-x` | `<pkg> --destination sim-27.2 --action test --result-name r04f05-effects-27-x --only-testing VisualCoreEffectsTests` | old and new effect tests, `Round4GlowStillsTests` among them: write switch unset | 150 |
| 14 | `twins-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --result-name r04f05-twins-27-x --only-testing VisualCoreShaderSourceTests` | the twin digest on iOS | 250 |
| 15 | `stills-27-x` | `<pkg> --destination sim-27.2 --action test --result-name r04f05-stills-27-x --only-testing VisualCoreRenderingTests/Round4ShaderStillsTests VisualCoreEffectsTests/Round4GlowStillsTests` (write switch in the shell) | SC-008 | 60 |
| 16 | `parity-26-x` | as row 12 with `--destination sim-26.5 --result-name r04f05-parity-26-x` | SC-006 on iOS 26.5 (O5); reuses the build of row 39 | 200 |
| 17 | `includes-unchanged` | `git diff --exit-code --diff-filter=MDR <base> -- Packages/VisualCoreRendering/Sources/VisualCoreRendering/GLSL` | no old `vc` file changed | 1 |
| 18 | `effects-text-unchanged` | `git diff --exit-code <base> -- Packages/VisualCoreRendering/Sources/VisualCoreEffects/EffectShaders.swift Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSetting.swift Packages/VisualCore/Sources/VisualCoreEffectsGraph/GlowSettingEncoding.swift` | 3 of 3 emissive texts and the encoding untouched | 1 |
| 19 | `games-unchanged` | `git diff --exit-code <w1-parent> <w1> -- Packages/ExperiencesRound02 Packages/ExperiencesRound03`; `games-unchanged-w2` the same with `<w2-parent> <w2>` | neither commit of this gate changes a recorded game (rule 6 above; two records) | 1 |
| 20 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | steps 1 … 3 of 7 | 60 |
| 21 | `clone-equal` | `git diff --no-index --exit-code --stat Packages/VisualCoreRendering/Sources <clone>/Packages/VisualCoreRendering/Sources`; `clone-equal-vc` the same for `Packages/VisualCore/Sources` | the clone holds this tree (two records) | 1 |
| 22 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | steps 4 … 7 of 7 | 500 |
| 23 | `stills-copy-equal` | `python3 scripts/compare_stills.py --a docs/architecture/shading-audit-round4/ios27 --b <export>/docs/architecture/shading-audit-round4/ios27 --limit 0` | six exact copies | 1 |
| 24 | `stills-sums` | `python3 scripts/compare_stills.py --a docs/architecture/shading-audit-round4/ios27 --b docs/architecture/shading-audit-round4/ios27 --limit 0` | `SHA256SUMS: ok (6 stills)` | 1 |
| 25 | `audit-probe` | `python3 -I -B .autonomy/private/lead-scripts/r04f05/audit_round4_shading.py . --audit docs/architecture/shading-audit-round4.md` | 37 needs, 37 declarations at their lines; exits 1 before W2 by design | 1 |
| 26 | `audit-names` | `python3 scripts/check_doc_names.py docs/architecture/shading-audit-round4.md` | cited Swift names are public | 1 |
| 27 | `api` | `python3 scripts/check_public_api.py` (before the commit W2) | baseline equal, 0 undocumented; the diff against `<base>` only adds | 1 |
| 28 | `render` | `python3 scripts/render_autocreator.py --check` | feature map rendered | 1 |
| 29 | `docs` | `python3 scripts/validate_docs.py` | documents | 2 |
| 30 | `autocreator` | `python3 scripts/validate_autocreator.py` | steering documents | 2 |
| 31 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (alone) | tools | 260 |
| 32 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (alone) | tools | 40 |
| 33 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (alone) | tools | 380 |
| 34 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | state of CI, or the deferral stated | 2 |
| 35 | `catalog` | `python3 scripts/build_catalog.py --check` (last) | catalog | 1 |
| 36 | `api-before` | `python3 scripts/check_public_api.py` (first task) | N, 0 undocumented | 1 |
| 37 | `api-update` | `python3 scripts/check_public_api.py --update` (W1) | N + 33 | 1 |
| 38 | `api-update-r2` | `python3 scripts/check_public_api.py --update` (W2) | N + 44 | 1 |
| 39 | `sim-build-26-x` | `<pkg> --destination sim-26.5 --action build-for-testing` (before row 16) | the build folder of iOS 26.5, apart from that of iOS 27.2 | 400 |
| 40 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources` (W2) | every used name is documented | 15 |
| 41 | `documented-api-vcr` | `python3 scripts/check_documented_api.py --sources Packages/VisualCoreRendering/Sources` (W2) | the same | 15 |
| 42 | `litpart-27-x` | `<pkg> --destination sim-27.2 --action test --result-name r04f05-litpart-27-x --only-testing VisualCoreRenderingTests/LitPartDrawingTests VisualCoreRenderingTests/LitPartTranslucentTests VisualCoreRenderingTests/LitDrawingLifecycleTests VisualCoreRenderingTests/LitPartRenderSceneTests VisualCoreRenderingTests/StillProbeTests` | the 36 older tests of the drawing, unedited | 60 |
| 43 | `games-build-27-x` | `<games> --destination sim-27.2 --action build-for-testing` | the recorded games compile against this tree | 400 |
| 44 | `games-input-27-x` | `<games> --destination sim-27.2 --action test --result-name r04f05-games-input-27-x --only-testing BesselFountainExperienceTests/BesselFountainInputTests ColorVaultsExperienceTests/ColorVaultsInputTests ColorAlchemySpiresExperienceTests/ColorAlchemySpiresInputTests GradientLocksmithExperienceTests/GradientLocksmithInputTests PhasePrismExperienceTests/PhasePrismInputTests PolarWaveglassExperienceTests/PolarWaveglassInputTests ColorVaultsExperienceTests/ColorVaultsHighlightParityTests PhotonOrchardExperienceTests/PhotonOrchardHighlightParityTests WavefrontWeaverExperienceTests/WavefrontWeaverHighlightParityTests` (write switch in the shell, on a folder of its own) | seven games whose highlight changes a class, and Photon Orchard; build counts and pinned pictures; 49 tests | 150 |
| 45 | `games-lit-27-x` | `<games> --destination sim-27.2 --action test --result-name r04f05-games-lit-27-x --only-testing BesselFountainExperienceTests/BesselFountainLitStillTests ColorVaultsExperienceTests/ColorVaultsLitStillTests ColorAlchemySpiresExperienceTests/ColorAlchemySpiresLitStillTests GradientLocksmithExperienceTests/GradientLocksmithLitStillTests PhasePrismExperienceTests/PhasePrismLitStillTests PolarWaveglassExperienceTests/PolarWaveglassLitStillTests WavefrontWeaverExperienceTests/WavefrontWeaverLitStillTests WavefrontWeaverExperienceTests/WavefrontWeaverLitSafetyTests` | the rebuild counts and lit stills of the same seven; 107 tests | 300 |
| 46 | `highlight-stills-equal` | `python3 scripts/compare_stills.py --a docs/apps/polar-waveglass/stills-input/ios27 --b <export>/r04f05-highlight --ids pw-001-crest pw-001-dial pw-001-preview pw-041-crest pw-041-dial pw-041-preview pw-081-crest pw-081-dial pw-081-preview --limit 0` | nine recorded pictures with a highlight are the same | 1 |
| 47 | `games-marks-27-x` | `<games> --destination sim-27.2 --action test --result-name r04f05-games-marks-27-x --only-testing BesselFountainExperienceTests/BesselFountainGuideTests ColorVaultsExperienceTests/ColorVaultsGuideTests ColorAlchemySpiresExperienceTests/ColorAlchemySpiresGuideTests GradientLocksmithExperienceTests/GradientLocksmithGuideTests PhasePrismExperienceTests/PhasePrismGuideTests PolarWaveglassExperienceTests/PolarWaveglassGuideTests` | the marks change the class of many parts at once in the same six; 56 tests | 400 |
| 48 | `games-seams-27-x` | `<games> --destination sim-27.2 --action test --result-name r04f05-games-seams-27-x --only-testing BesselFountainExperienceTests/BesselFountainPresenterTests ColorAlchemySpiresExperienceTests/ColorAlchemySpiresPresenterTests GradientLocksmithExperienceTests/GradientLocksmithPresenterTests PhasePrismExperienceTests/PhasePrismPresenterTests PolarWaveglassExperienceTests/PolarWaveglassPresenterTests` | the forced fallback refuses the build after a memory warning; Color Vaults has no presenter suite; 47 tests | 150 |

Rows 36 to 41 were added at tasks, rows 42 to 46 with ruling R-reuse, rows 47 and 48 at analyze.
`<games>` stands for `python3
<export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package`. A
number is a name, not a place in the order; the order is that of §Order of work.

**Simulator route.** `<export>` is a `git archive` export of the committed HEAD outside the documents folder, with
`External/projectm-ios/Build/ANGLEFrameworks` cloned in; `<clone>` a clone that also holds `Harnesses/`. For row 15 the
still folder in the export is deleted and its absolute path goes into `TEST_RUNNER_VC_WRITE_STILLS` in the shell, never
into an argv; for row 44 the same with `<export>/r04f05-highlight`. It is unset for every other row. A build that times
out is continued under `-r2`. Rows 12, 13 and 15 reuse the build of row 11, row 16 that of row 39:
`xcodebuild_package.py` keeps one build folder per destination. A rerun of a test row takes a new `--result-name` too,
since a result bundle is never overwritten. **Not a row:** `check_documented_api.py` on the rendering tests exits 1
today for three older types (`GradientQuadScene`, `ResourceBudgetError`, `UniformMismatch`); `api` already proves 0
undocumented new declarations. **XcodeGen and device automation:** nothing changes; there is no device step in this
feature.

## Fail-closed paths

| Piece | Refused (first failing check) | GPU |
|---|---|---|
| P1 | count, duplicate, expansion; no partial table; the game shows its fallback | unknown class: the existing `#error` program |
| P2 | incident, normal, ratio | ratio clamped; zero vectors have a stated direction; lengths up to 1e18 |
| P3 | value, spacing, half width, footprint | clamped |
| P4 | centre, axis, angle, growth, shift; or centre, axis, rate; all bounded | gets checked values only |
| R-reuse | a refused or failed build changes nothing that is held; the error is thrown as today | spares go with `release()` and are forgotten, without a GL call, with their context |
| P5 | `key` outside 0 … 1; bad cap is black | a failed peak program passes the input through until the context is rebuilt |

## Pre-mortem: all Round 4 families, visual complexity

*Six months on, the Round 4 pictures are heavy, noisy or wrong. Why, and which early test would have told us?*

| # | Risk | Countermeasure and early test |
|---|---|---|
| 1 | Ten Crystal and Wave games call three skies per pixel on every facet and the oldest device drops frames | the `///` text and the audit state three samples; games use P2 on the hero solid only and drop it at the lowest quality tier; measured in the device campaign |
| 2 | A parity cell sits on the critical angle or a hard edge and flips on another driver | `cellsKeepTheirDistance`; row 16 on iOS 26.5 before any game uses P2 |
| 3 | The peak key makes ordinary lit parts glow, so the whole screen blooms | `capPeak` below the soft start is part of the contract, and `softStartAbove` must be that cap (F3); `GlowKeyTests`; still 6 shows black between the tubes |
| 4 | A saturated blink passes the flash limiter, which measures luminance | stated in the audit and `shaders.md`; each game keeps its own flash count (`FlashCounter`) |
| 5 | A recorded game changes through the schema default | rows 8, 18 and 19; frame test "no key equals key 0" |
| 6 | Contours shimmer because a game passes a wrong footprint | the audit gives the formula of still 3 (one pixel in value units ÷ facing); G05 and G23 check their own flat view |
| 7 | Twin and shader drift after an edit of one | one contract, one digest on three builds, parity grids in one suite |
| 8 | Two gates write the API baseline | windows, regeneration on the committed tree, relative counts |
| 9 | A spare renderer outlives its program or its context and a part goes black | an evicted program lives until its holder releases it (ResourceRegistry.swift:358); `LitPartReuseTests` for context loss and release; rows 42 to 48; a program is released by no other holder before the drawing is (contract §Renderer reuse) |

## Handed to later gates

- **R04-F06 (render features, particles, picking):** need 20 of the audit (G09's particles). Picking on a twisted
  shape: a touch ray is not straight in rest space, so hit the moved mesh and call `original` on the hit. A second
  render target for emission stays deferred.
- **First Round 4 games:** build the program table with `table(stages:)`; call `VertexMotion` with the progress of
  `TickBlend`; pass `-v_toViewer` as the incident ray; use `graph(reduceFlashing:key:)` with
  `EffectScene(content:graph:)`, because `glowWrapped`, `applyGlow` and `GlowLitScene` still take the luminance graph.
  The first game that needs them with the peak key adds an overload.
- **Looks with the peak key:** build the `GlowSetting` with `softStartAbove` equal to the `capPeak` cap, never with a
  luminance cap, and append the key's raw value as one more field behind `encodingFields` in the look encoding. Looks
  with the luminance key append nothing, so no recorded digest moves.
- **G24:** the rule comes from `LatticeRefraction`; P2 only colours it.
- **Recorded games:** Pendulum Timeglass, Aurora Geode, Moire Observatory, Phase Garden and Time-Lock Labyrinth may
  adopt `table(stages:)`, `breath` and `LitPieceScene` when each is next changed. None is edited in this gate.
- **Device campaign:** fragment cost of P2, P3 and P5, vertex cost of `Twist`, half-float glow in saturated hues.

## Rulings of the lead (2026-12-27)

1. **Amendments A1, A2 and A3 are accepted**, with the P4 and P2 decisions of the contract. The complete amended text is
   in the spec, listed there under "Amended at plan, 2026-12-27".
2. **`LitPieceScene` is public and guarded.** It is test support only: no app, scene or experience draws through it,
   only parity and still tests do. Its file is therefore inside `#if DEBUG || VISUALCORE_AUTOMATION`. Only CI builds
   Release, so an unguarded test kit would fail there late. Package tests build in debug and see it. The API scan
   reads the text and counts its five lines either way. (`ParityScene` beside it is older and unguarded; it stays.)
   Later adopters: Pendulum Timeglass, Aurora Geode, Moire Observatory, Phase Garden, Time-Lock Labyrinth.
3. **The waiting round-three lifts go first**, one VisualCore change at a time. This gate has one change in two commits.
4. **The plain `catch`** of the typed-throws helper stays; `catch let e as T` has crashed the compiler of CI here.
5. **The model scripts** live in `.autonomy/private/lead-scripts/r04f05/`. The folder is ignored by git, so the logs of
   `model`, `audit-before` and `audit-probe` are the evidence, and no committed document links to a script.
6. **R-reuse: a change of class with an unchanged mesh never leads to a full release** (FR-R04F05-013, SC-R04F05-009).
   - *Fact.* `sync` builds a new renderer for a part whose class changed and retires the old one. Past `retiredLimit`
     16 the next sync releases all renderers and programs and builds them again in one frame. Moving a highlight
     between two parts retires two renderers, so this happens about every ninth selection.
   - *Who is hit.* Bessel Fountain, Color Alchemy Spires, Color Vaults, Gradient Locksmith, Phase Prism and Polar
     Waveglass (read in their `…LitDrawing.swift`), and Wavefront Weaver (highlight in HEAD since `1c899e0c8`). In the
     first six the marks change the class too, for many parts at once. Photon Orchard is not:
     it keeps its variant copies under keys of their own.
   - *Decision.* `LitPartDrawing` keeps the replaced renderer as the key's **spare** for its class and swaps it back in
     when the class returns. No new public name, no other GL call in a draw, the same pixels.
   - *Bound.* At most one renderer per class that a key has had with its present mesh; for a highlight two. With
     the marks variant of six games it is up to four, so at most four times the buffers of a part; switching the marks
     on once doubles those of every marked part. A memory warning frees them, as it frees all others.
   - *Rejected.* Changing the program of a renderer: `partBuilds` would no longer count a class change, which an
     existing test asks for, and a program without a holder would leak. A higher `retiredLimit`: it only delays the
     hitch. A copy per variant in every game, as in Photon Orchard: seven changes of recorded games and private copies
     of one rule.
   - *What stays.* A part whose **mesh** changes still retires, with its spares, and the bound of 16 still holds for it.
     The first use of a highlight class still compiles its program once.
7. **At analyze.** The limit of a program that another holder releases is documented with its release order and gets no
   code (L3): no recorded game reaches it, and the drawn renderer has it today. Rows 47 and 48 are accepted (L5); row 47
   is split by game when it nears 540 s. CHK041 … CHK048 were evaluated (L7).

## Corrected at tasks, 2026-12-27

| Fault | Where | Before | Now |
|---|---|---|---|
| K1 | §Two writers | R03-G17-06 still waiting, R03-G18-06 with two pieces, R03-G19-06 with `TickPacer` only, "6,603 today" | R03-G17-06 is in HEAD; three pieces each, one of them in VisualCoreUI; no fixed count; R03-G25-04 takes no window |
| K2 | §Two writers 1, §Order of work | a window was open only while files were uncommitted, so this gate had two | one change, open from the first edit until its reference rows are green, in two commits |
| K3 | §Order of work | no moment for the push; host rows do not compile VisualCoreRendering | row 11 first, push after rows 17 to 22 |
| K4 | §Order of work, §Files | both package READMEs in step 7, an edit under `Packages/` after the close | in the commits W1 and W2 |
| K5 | §Checks | no row for the start count, the two updates; `api` after the last package edit | rows 36 to 38; row 27 before the commit W2; lines per file |
| K6 | §Checks 16 | build and test of iOS 26.5 in one row of 500 s | row 39 builds, row 16 tests |
| K7 | §Checks 13, §Simulator route; quickstart.md | the still switch "before row 15"; row 13 also runs a suite that writes stills | set for row 15 alone, unset before and after |
| K8 | §Order of work 1 | "read the neighbours again" | `<base>` is HEAD at the first task, so what moved since the plan is read from `git log` |
| K9 | §Checks 19; spec.md §Exit gates, §Assumptions | `<base>` against the working tree fails as soon as another gate edits its game | each commit against its parent, two records |
| K10 | §Checks 10 | the scan's build folder is shared with other gates | removed first |
| K11 | §Checks | documentation of new names unchecked: only the excluded test folders were discussed | rows 40 and 41 over both source folders, which pass today |
| K12 | §Checks 12 to 16 | nothing on reruns | a rerun of a test row needs a new result name |

## Corrected at analyze, 2026-12-27

| Fault | Where | Before | Now |
|---|---|---|---|
| L1 | §Rulings 6, contract, spec, research D16 | only a highlight changes a class: "at most twice the buffers" | the marks variant does too in six games: up to four renderers per key, many parts at once |
| L2 | contract §Renderer reuse | `retiredCount` "never more than today" | one sync can retire a renderer and its spares; new bound in the `///` text |
| L3 | contract, §Pre-mortem 9 | "a spare can always draw" | true for eviction, false when another holder releases the program; the release order is stated |
| L4 | §Checks 44, 45; T-041 | Wavefront Weaver "when `<base>` holds" it | it is in HEAD: rows 44 (49 tests) and 45 (107 tests) name its suites |
| L5 | §Checks | no row switches the marks on or arms the build seam in a presenter | rows 47 and 48 |
| L6 | contract | a repeated key with two classes not described | each occurrence is a swap; the text of `update` is corrected |
| L7 | checklists/shading.md | nothing on renderer reuse; "40 of 40" | CHK041 … CHK048, not ticked |
| L8 | T-027 | many parts changing class at once untested | a second half of `threeClassesCycleWithoutARelease`; the test count stays 8 |
| L9 | §Two writers, tasks.md, checklists/requirements.md | window of R03-G18-06 open; counts of the draft | closed; 6 stories, 13 requirements, 9 criteria, 4 counterexamples |

## Measured (reconciled 2026-12-27)

| What | Expected | Measured |
|---|---|---|
| Twin digest, 264 values, debug and optimised | `d6627d0e…` | the same on the host in both and on iOS 27.2 (debug); on iOS 26.5 the grids ran, not the digest |
| GPU against twin, eight grids | at most 2/255 | 0, 1, 0, 1, 0, 1, 1 and 0.55 of 255, on both runtimes |
| `parity-27-x`, `parity-26-x` | 40 tests | 38; the two others stand in a suite of their own, run by `table-gpu-27-x` |
| Public declarations | 28 + 5 and 11 | 33 and 11 added, 0 removed |
| Recorded games on iOS 27.2 | nothing changes | 49 input, 107 lit and 56 marks tests; nine highlight stills 0/255 |
| `games-seams-27-x` | 47 tests | 42, and the other 5 as `games-memory-27-x` |
| Reference regression | 7 of 7 | 7 of 7 |
| Script tests | exit 0 | 564, 508 and 356 tests |

The recorded games were compared by their tests and by nine stills, not frame by frame. Costs on a device are not
measured; they belong to the device campaign.

## Rollback

Revert W2, then W1. Every piece is an addition except R-reuse, which changes only when a renderer is built; no recorded
game or stored value depends on any of them. R-reuse alone is undone by restoring `LitPartDrawing.swift` and removing
`LitPartReuseTests.swift`.
