# Implementation Plan: R03-G07-05 — Bessel Fountain: GLSL lighting and post-processing visual signature

**Branch**: `r03-g07-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-06 | **Spec**: [spec.md](spec.md)

## Summary

Under the owner ruling of 2026-12-03 the generic pieces go into VisualCore first; the game adds only what is its own.
Lighting (`LitShading`, `vc/lighting.glsl`), the glass composition (`GlassShading`, `vc/glass.glsl`), the rim term
(`SurfaceShading`, `vc/surface.glsl`), the per-vertex part code (`VertexCode`, `vc/code.glsl`), the travelling wave
(`TravellingWave`, `vc/wave.glsl`), the radial backdrop (`RadialGradient`, `RadialBackdropFrame`, `vc/radial.glsl`),
the look encoding (`LookEncoding`), the governor (`FrameTimeGovernor`), the glow setting (`GlowSetting`), the keyed lit
part drawing and its lifecycle (`LitPartDrawing`, `LitProgramSource`, `LitProgramUniforms`, `LitDrawingLifecycle`,
`LitPartRenderScene`), `EffectScene.glowWrapped` and the test kits (`FlashCounter`, `ParityRun`, `StillProbe`,
`ProjectedCoverage`) are used unchanged.

- **VisualCore (pure):** `VisualCoreScenes/MeshHeightRamp.swift` — a copy of a mesh whose uv.x carries the normalised
  height of each vertex along an axis about a plane and a scale (research D1), lifted from Ripple Clockwork's inline
  loop in `ClockRippleSheet`. No GLSL twin: the shaders read uv.x as given.
- **Adopter:** Ripple Clockwork's `ClockRippleSheet.swift` forwards its uv.x loop to `MeshHeightRamp`, its look tests,
  golden frames and lit stills unchanged (D1).
- **`BesselFountainScene`** (pure):
  - `BesselFountainLook.swift` — `FountainLook`, `FountainLookTable`, `FountainLookError` (`r3-g07.look`),
    `FountainPartClass`, digest (through `LookEncoding`), glow graph (through `GlowSetting`), governor.
  - `FountainPartCodes.swift` — part codes by merge order and exact counts (D3), the sheet's ramp (D10),
    `FountainStateUniforms` (D4).
  - `FountainShading.swift` — the CPU twin of the part classes and the backdrop (D2).
- **`BesselFountainExperience`** (iOS):
  - `BesselFountainShaders.swift` — GLSL ES sources, one shading function per program class, the backdrop.
  - `BesselFountainLitDrawing.swift` — a `LitPartRenderScene` on `LitPartDrawing` and `LitDrawingLifecycle` with the
    backdrop first, wrapped by `EffectScene.glowWrapped`; falls back to `BesselFountainGeometryDrawing` on a build or
    draw failure.

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00 through the shared `ShaderLibrary`.
- **Dependencies:** `BesselFountainScene` gains VisualCoreShaderSource, VisualCoreEffectsGraph, VisualCoreParameters
  and VisualCoreDiagnostics (pure VisualCore products, as `GradientLocksmithScene`); its test target the same plus
  VisualCoreTestSupport; `BesselFountainExperience` gains VisualCoreEffects (iOS only) and its test target
  VisualCoreTestSupport and VisualCoreEffects. No new package or target; no XcodeGen change (the app links the
  experience at X-R03-G07).
- **Storage:** none. The look table is code; the governor's level is not persisted; stills only under
  `VC_WRITE_STILLS` (`TEST_RUNNER_VC_WRITE_STILLS` in the environment, never in the run-check argv).
- **Host testing:** `swift test --package-path Packages/VisualCore --filter MeshHeightRampTests`;
  `swift test --package-path Packages/ExperiencesRound03 --filter "BesselFountainLookTests|RippleClockwork"`.
- **Simulator testing (matrix iOS 27.2 and 26.5):** `scripts/xcodebuild_package.py` on ExperiencesRound03
  (`BesselFountainExperienceTests`: the R03-G07-04 still tests plus the new parity and lit still tests;
  `RippleClockworkExperienceTests/RippleClockworkLitStillTests` and `RippleClockworkGoldenFrameTests` for the adopter)
  and on VisualCore (`VisualCoreScenesTests`).
- **Target platforms:** iOS 26+; macOS 15 host (the experience target is empty there).
- **Performance goals:** twin grids (12 twin classes and the backdrop × 4,096 cells) and the 200-scene ramp, code
  and state sweep under 10 s on the host; coded copies O(part vertices) per changed part; state uniforms
  O(crowns + lids) per setting change; governor O(1) per frame; GPU cost device-only.
- **Constraints:** colour ≤ 1 per channel after the fit; glow intensity ≤ 1.5; glow targets within the shared quota;
  at most 17 crown and 8 lid flags as uniform arrays; lines ≤ 120; one writer per file.
- **Memory budget (1,290 × 2,796 px view):** effect scene target about 14 MB, owned colour and depth about 29 MB, two
  half-size blur targets at tier 0 about 14 MB (tier 2 quarter-size about 3.6 MB, tier 3 none), coded and ramped
  copies of the sheet, crowns, lids, emitter and pump meshes under 1.5 MB (the largest scene has about 13,050
  vertices at row 0, research D7 of R03-G07-04; one copy per part, 72 bytes per vertex at most), the backdrop quad 4
  vertices.
- **Device automation:** prepared but disabled; frame time, thermal behaviour and look on D1–D3 after
  ImplementationLock-100.
- **Deterministic fixtures:** none on disk; digests, tier values and expected states are literals or derived from the
  bundled curriculum in the tests (format: the level id and its start or target setting).

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources in the existing experience targets and shared packages only |
| Visuals are code (IV) | pass: GLSL and procedural meshes; no textures or assets |
| One renderer (IV) | pass: `ShaderMeshRenderer`, `LitPartDrawing` and `EffectScene` on the GL path |
| Reuse; pure logic in packages (XIII) | pass: the height ramp lifted into VisualCore and adopted by Ripple Clockwork; lighting, glass, code, wave, radial, encoding, governor, glow, lit drawing lifecycle and test kits reused |
| Public API discipline | pass: `///` docs, API baseline update, documented-API check, two-chunk reference regression |
| Truth separate from picture | pass: states read the core; ramp from the snapshot's mesh; fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; Reduce Motion holds the beat; brightness, stands, spheres and discs tell state and sign |
| Evidence (IX) | pass: host and simulator run-checks; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: grids, 5 stills, one beat period of frames at 128 px (480 frames, research D7) |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/VisualCore/Sources/VisualCoreScenes/MeshHeightRamp.swift                           (agent A) new
Packages/VisualCore/Tests/VisualCoreScenesTests/MeshHeightRampTests.swift                   (agent A) new
Packages/ExperiencesRound03/RippleClockwork/Scene/ClockRippleSheet.swift                    (agent B) forwards
Packages/VisualCore/README.md, docs/api/*                                                   (lead) docs, baseline
Packages/ExperiencesRound03/Package.swift                                                   (lead) dependencies
Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainLookProbeTests.swift    (lead) probe
Packages/ExperiencesRound03/BesselFountain/Scene/BesselFountainLook.swift                   (agent C) new
Packages/ExperiencesRound03/BesselFountain/Scene/FountainPartCodes.swift                    (agent C) new
Packages/ExperiencesRound03/BesselFountain/Scene/FountainShading.swift                      (agent C) new
Packages/ExperiencesRound03/BesselFountain/SceneTests/BesselFountainLookTests.swift         (agent D) new
Packages/ExperiencesRound03/BesselFountain/Experience/BesselFountainShaders.swift           (agent E) new
Packages/ExperiencesRound03/BesselFountain/Experience/BesselFountainLitDrawing.swift        (agent E) new
Packages/ExperiencesRound03/BesselFountain/ExperienceTests/BesselFountainLookParityTests.swift (agent F) new
Packages/ExperiencesRound03/BesselFountain/ExperienceTests/BesselFountainLitStillTests.swift   (agent F) new
docs/apps/bessel-fountain/stills-lit/<ios27|ios26>/bf-0X1.png                               (lead) evidence
docs/apps/ripple-clockwork/package-manifest.json (a hashed file changed)                    (lead) --write
```

## Architecture and data flow

```text
                    VisualCore (shared)                                 Bessel Fountain
 LitLight ─▶ LitShading ◀─ parity ─▶ vc/lighting.glsl ◀─ #include ─ BesselFountainShaders (program classes 0…6)
 GlassShading ◀────────────────────▶ vc/glass.glsl ◀────────────── (frosted lid slabs, amber when touched)
 SurfaceShading ◀──────────────────▶ vc/surface.glsl ◀──────────── (water rim emission)
 TravellingWave ◀──────────────────▶ vc/wave.glsl ◀─────────────── (ripple along the sheet's radius)
 RadialGradient ◀──────────────────▶ vc/radial.glsl ◀───────────── (backdrop quad, RadialBackdropFrame)
 VertexCode ◀──────────────────────▶ vc/code.glsl ◀─────────────── (crown, slab, bead, tile from uv.x)
 MeshHeightRamp (new) ─▶ sheet copy uv.x = t ─────────────────────▶ (height glow reads uv.x)
 LookEncoding ─▶ FountainLookTable.digest
 FrameTimeGovernor(frame deltas) ─▶ tier ─▶ FountainLookTable.look ─▶ FountainLook ─▶ GlowSetting.graph ───┐
                                                                                                          ▼
 BesselFountainBasin.judge ─▶ FountainStateUniforms (crowns passed, slabs touched, rises, pump use) ─┐ EffectScene
 FountainSceneSnapshot (R03-G07-04) ─▶ FountainPartCodes ─▶ VertexCode / MeshHeightRamp copies ──────┤ (emissive
                                                                                                     ▼ [+ limit])
        BesselFountainLitDrawing ── backdrop quad, then LitPartDrawing<FountainLitKey> (depth, blit) ──▲
          └─ build/draw failure ─▶ BesselFountainGeometryDrawing (flat roles), reason recorded
 Ripple Clockwork: ClockRippleSheet ─▶ MeshHeightRamp (adoption, digests and stills unchanged)
```

Package dependency direction: VisualCore ← VisualCoreRendering ← ExperiencesRound03; nothing points back;
VisualCoreScenes keeps its dependencies (VisualCoreMath); VisualCoreTestSupport stays test-only.

## Boundary APIs (Swift ↔ GLSL)

- Shared Swift and game Swift: as in [contracts/look.md](contracts/look.md).
- GLSL: reused `vc_litBase`, `vc_litSpecular`, `vc_capLuminance`, `vc_rimEmission`, the glass composition of
  `vc/glass.glsl`, `vc_vertexCode`, `vc_travellingGain`, `vc_radialGradient` with the shared backdrop frame,
  `vc_srgbEncode`, the fit. No new shared GLSL.
- Uniforms: `u_mvp`, `u_eye`, the six light uniforms (`LitProgramUniforms.lightDeclarations`), `u_rim` (power,
  intensity), `u_water` (tint), `u_glow` (base, span, rising gain applied), `u_wave` (length, amplitude, rhythm,
  period), `u_reach` (the basin's outer radius for the ripple position), `u_crowns[17]` (passed 0 or 1),
  `u_lids[8]` (touched 0 or 1), `u_lidLook` (tint, sheen), `u_emitter` (mode count m, level sign), `u_pump` (used),
  `u_core` (crown, bead, pump), `u_beat`, the class constants of `FountainShading`; backdrop: the shared
  `RadialBackdropFrame` uniforms.
- Fail-closed paths: invalid look → `FountainLookError` at table build; a part whose codes cannot be built → that
  part draws lit untinted (all code 0) and `codeReason` is set; shader build or draw error → flat fallback with
  `fallbackReason`; effect graph over quota → `EffectScene` passes through with `lastError`; a shared
  `VertexCodeError` never reaches the drawing (mapped to `.codes(part:)`).

## Context lifecycle

- **Threads:** codes, ramp, uniforms, states and twin are pure, built on the caller's thread; every GL object is made,
  used and released on the render thread of `RenderHost` (main actor).
- **Setup:** `LitPartDrawing` builds one renderer per part on the first frame; programs cached per program class; the
  backdrop renderer is a 4-vertex quad drawn first with depth writes off (`LitDrawingLifecycle` owns setup, memory
  warnings and teardown).
- **Draw:** owned depth target cleared black; backdrop; programs in order rim, emitters, pump, crowns, lids, sheet;
  blit; `EffectScene` glows.
- **Update:** a setting change re-compiles the snapshot through the R03-G07-04 cache; the sheet gets a new ramped copy,
  changed emitters and the pump new coded copies (rim, crowns and lids keep theirs); crown and lid flags, the rising
  gain and beat are uniforms.
- **Release:** teardown, memory warning and context loss release every renderer, the backdrop and the depth target;
  retire limit 16 (shared).
- **Failure:** program failure hands drawing to the flat drawing; a failure there draws the clear colour only.

## CPU renderer isolation

Codes, ramp, uniforms, states, twin, look and governor are pure Swift in the scene target and VisualCore; no GL type
crosses into them. The drawing reads `FountainSceneSnapshot`, `FountainLook`, coded meshes and
`FountainStateUniforms` only, and never writes play state.

## Numeric stability

- Codes are multiples of 1/32 or 1/16 (exact in float); the decode rounds, so interpolation across a triangle of one
  run returns its code on CPU and GPU.
- The ramp t is in 0 … 1 per vertex and interpolates linearly between rings, as the sheet's height does; the twin
  evaluates the same t.
- Crown and lid flags are 0.0 or 1.0 (exact); indices from codes are integers below the array sizes; a code past the
  array is clamped by the decode (the shared rule) and never indexes out of range.
- Normalisation only above squared length 1e-20 (shared guard); `pow` with clamped bases; luminance cap divides by
  `max(lum, 1e-5)`.
- Wave phase reduced mod 1 before `sin` (shared); beat is an integer below the period.
- Twin in Double, GPU in highp float; parity bound 2/255; zero-vector cells tested separately.

## Pre-mortem: Wave mathematics visual complexity

Six months on, the failure looks like this: the sheet is a uniform bright disc where no terrace reads, because the
glow saturates every ring at the rising gain; the ripple's moving crests look like the heights themselves, so the
player misreads a ripple crest as a ring that stands too high; the crowns' gold sleeves sit inside the bright sheet
and vanish in its bloom; touched lids blush so faintly that the hazard is missed; the 4 emitters' 8 beads each glow
into a haze at the basin's corners; the radial backdrop lifts the black and the sheet loses its silhouette.

Mitigations: the height glow ramps over the level's reach (D10), so a level's tallest possible crest alone reaches
the top of the ramp; the ripple amplitude is at most 0.25 of the sheet gain and its period is 8 s, so the height
order of rings survives every beat (checked in the twin over one period); passed crowns emit gold, a hue far from the
water's blue, and stand 0.05 outside the sheet's ring radius; touched lids are amber at the 0.25 cap against frosted
white; beads and tiles stay below the soft start so only the sheet and passed crowns bloom; glow radius ≤ 8 px at
tier 0; the backdrop stays below 0.05 luminance. Early warning: the stills of bf-081 (16 rings, the largest scene) and
SC-002's ring order check.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, READMEs, API baseline, docs, probe, stills, manifests, ledger | dependencies, probe, runs, ticks, commits |
| Agent A | `MeshHeightRamp.swift`, `MeshHeightRampTests.swift` | shared height ramp |
| Agent B | `ClockRippleSheet.swift` | adoption by Ripple Clockwork |
| Agent C | `BesselFountainLook.swift`, `FountainPartCodes.swift`, `FountainShading.swift` | look, codes, ramp, uniforms, twin |
| Agent D | `BesselFountainLookTests.swift` | host tests |
| Agent E | `BesselFountainShaders.swift`, `BesselFountainLitDrawing.swift` | GLSL and lit drawing |
| Agent F | `BesselFountainLookParityTests.swift`, `BesselFountainLitStillTests.swift` | simulator tests |

The lead first runs the probe: the twin's luminance per class at the proposed constants on a fixed normal set and the
sheet's peak with and without the rising gain, to fix the class constants and tier values before agents draft against
them. Agent A starts first (contract fixed); B waits for A's file to be installed; C–F draft against the contract at
the same time and are installed after A. Agents draft in isolated scratchpad copies, never build, commit or push; the
lead installs, builds, retests, ticks and commits.

## Implementation decisions

- **Class constants (probe T-002, 2026-12-06, run-check `probe`):** the research D2 proposals stand unchanged:
  waterAlbedo 0.30, glowBase 0.10, glowSpan 0.30, risingGain 2.5, metalAlbedo 0.30, metalCap 0.07, crownAlbedo 0.30,
  crownCore 1.4, dimLevel 0.10, glassAlbedo 0.30, lidTint 0.8, lidSheen 0.40, beadAlbedo 0.30, beadCore 0.15,
  pumpCore 0.15, caps 0.25. Mean linear luminance over 64 normals: passed crown 1.218 (face-on 1.221) > rising water
  at t = 1 0.692 > mode bead 0.213, positive bead 0.199, negative bead 0.146 > metal 0.052 > backdrop centre 0.027;
  every capped class's max ≤ its cap; water emission at t = 1: not rising with the largest ripple gain 0.311 < 0.55,
  rising at ripple 1 0.576 > 0.55.
- **Still measures (T-018, T-021, T-022, 2026-12-06, first iOS 27.2 runs):** three measuring rules replace wording
  in tasks.md that the frames showed to be unmeasurable. (1) The SC-005 band is the 4-px dilation of the sheet's and
  passed crowns' silhouettes minus those silhouettes only, at the stills' 256 px: subtracting every part left no
  pixel at bf-001 and 8 at bf-041, since the band around the sheet lies on the basin's rim. (2) SC-002's ring order is
  read on a frame drawn with the ripple and rhythm amplitudes 0 (ripple gain 1, as US1 AC3 states) and only over rings
  with at least 4 measured pixels: at beat 0 the ripple made bf-081's trough ring (−1498) brighter than its highest
  ring (2002) at tiers 0 … 2, and ring 0's centre fan covers about one pixel. (3) The touched-lid check (clarification
  4) takes the first start setting whose touched slabs keep the sheet below the slab's top face, because water drawn
  above a pierced slab hides the amber; the dim-crown and touched-lid frames stay 512 px.
- **Glow constants revised (T-018, 2026-12-06, run-checks `probe-2`, `host-look-2`, `host-look-pin-2`):** with the
  probe's constants the rising sheet barely crossed the glow threshold, and the SC-005 band gained 0.013, 0.022, 0.003,
  0.010 and 0.019 on the five stills (target ≥ 0.02). glowBase 0.10 → 0.15 and risingGain 2.5 → 4.0 make the rising
  blaze plain at every height (the product's glowing tower): band gains 0.048, 0.055, 0.024, 0.027 and 0.040, no
  flash, Reduce Flashing ratio 0.50, class and ring order kept at every tier. The probe still holds: passed crown
  1.218 > rising water at t = 1 1.153 > beads > metal > backdrop; not-rising emission peak 0.350 < 0.55 < rising
  1.037. The look digest is re-pinned to 8c14a2ef…87cfe.

## Analysis amendments

`/speckit-analyze` on 2026-12-06 cross-checked spec, plan, research, data model, contract, quickstart, checklist and
tasks against the source (`BesselFountainSceneCompiler.heightScale` 2⁻¹² with y up, `sheetThickness` 0.04,
`sheetProfile` placing the top row at y(h_k) and the underside 0.04 below, `crownsMesh`, `lidSlabs`, `lidsMesh`,
`standMesh`, `emitterMesh` (spheres for ℓ > 0, discs for ℓ < 0, at `Vec3(0, height, 0)`), `pumpMesh(pump:used:detail:)`,
`beadRadius` 0.06; `FountainJudgement` with `crowns`, `lidContacts` as every touching `.lidContact(lid:ring:)` in lid,
then ring order, `pumpUsed`, `rises`; the basin refusing a setting whose Σ |level| exceeds the pump; Ripple
Clockwork's `ClockRippleSheet` writing uv.x = (s + 1) ÷ 2 with s from (z − planeZ) ÷ amplitude in one inline loop;
the shared `Mesh.subMesh(triangles:)`, `Mesh.screenQuad`, `LitPartRenderScene`, `LitLight.refusal`,
`RadialGradient.firstChannel(above:prefix:)`, `RadialGradientError.prefixed`, `LookEncoding.constantsLine`,
`ShaderProgram.setIfPresent(_:floats:)`, `VertexCode.uncoded` and `scripts/compare_stills.py` exist). Three issues
were found and resolved in place; no blocker remains.

- **A1 (medium):** the checklist found the luminance order sheet > passed crown in US1, SC-002 and research D2,
  contradicting the not-rising sheet held below the glow threshold; all three now say passed crown > sheet, and US1
  AC3 fixes the ripple gain (checklist CHK011).
- **A2 (low):** the spec's memory line left out the sheet's ramped copy budgeted here; the spec now names it with the
  1.5 MB bound (CHK027). The limits line left the level-bead count open; now at most 3 (CHK007).
- **A3 (low):** the touched-slab rule reads `lidContacts` by its `lid` field (a lid may appear once per touching
  ring); T-014 maps every `.lidContact(lid:, ring:)` to the slab whose span contains the lid, so repeated rings set
  the same flag once.

Unique mechanic and shader signature: radial drum modes on a pump budget raise a fountain whose exact integer ring
heights h(k) = Σ level · D_R(mode, k) must pass crown windows and stay under lids (R03-G07-01); the signature is a
sheet of liquid light whose emission rises with its own height over the level's reach and ripples outward from the
centre, gold crown sleeves that light only when the core passes them, frosted lid panes that turn amber when touched,
beads coloured by the sign of their level, and a blaze of the whole sheet when the fountain rises, over a deep teal
radial backdrop. No other experience lights a surface by its exact computed height and a rule verdict together.

Stale assumptions to verify before execution: every crown sleeve of one detail row has the same vertex count except
the ring-0 column (T-012 counts both); a lid slab with `first` 0 is a column with its own count; mode-bead spheres and
level beads have fixed counts per row; P ≥ 1 for every curriculum level (else the reach is 0 and the ramp is 0.5
everywhere, which the edge cases allow); Ripple Clockwork's uv.x is bit-equal after adoption (T-003 grid, T-005
stills).

## Complexity Tracking

None.
