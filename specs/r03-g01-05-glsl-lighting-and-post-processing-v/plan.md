# Implementation Plan: R03-G01-05 — Harmonic Helix: GLSL lighting and post-processing visual signature

**Branch**: `r03-g01-05-glsl-lighting-and-post-processing-v` (spec directory only; work on `main`) | **Date**:
2026-12-03 | **Spec**: [spec.md](spec.md)

## Summary

The feature adds sources to the two existing targets of R03-G01-04 and no new target:

- **`HarmonicHelixScene`** (pure, host-testable):
  - `HelixLook` and `HelixLookTable` hold the look of tiers 0 … 3 (spec table), with refusals (`r3-g01.look`) and a
    pinned digest. Each tier can also give the shared `EffectGraphDescription` of its glow.
  - `HelixShading` is the CPU twin of the part shading. It is built on the shared `SurfaceShading` (rim, thin film).
  - `HelixQualityGovernor` is the pure tier stepper.
- **`HarmonicHelixExperience`** (iOS only):
  - `HarmonicHelixShaders` holds the GLSL ES sources: one vertex stage and one fragment stage per part class, with a
    shading function shared with the parity test.
  - `HarmonicHelixLitDrawing` is a `RenderScene` that draws a scene snapshot with one shared `ShaderMeshRenderer` per
    part. It draws into an owned depth target, copies the colour to the context's framebuffer, and is wrapped in the
    shared `EffectScene` whose graph comes from the tier's look. If a program fails to build, the scene falls back to
    the unlit `HarmonicHelixGeometryDrawing` of R03-G01-04.

Nothing in VisualCore changes (research §0).

## Technical Context

- **Language/Version:** Swift 6 (strict concurrency) and GLSL ES 3.00, expanded by the shared `ShaderLibrary`. The
  fragment stage includes `vc/surface.glsl`.
- **Dependencies:**
  - `HarmonicHelixScene` gains VisualCoreShaderSource (`SurfaceShading`) and VisualCoreEffectsGraph
    (`EffectGraphDescription`, `EffectPassDescription`, `EffectGraphValidator`, `EmissiveReference`). Both are pure
    and live in the VisualCore package.
  - `HarmonicHelixExperience` gains VisualCoreEffects (`EffectScene`, iOS only). It already has VisualCoreRendering:
    `ShaderMeshRenderer`, `ResourceRegistry.makeRenderTarget(depth:)`, `RenderHost` and `StillImage`.
- **Storage:** none. The look table is code. The governor's tier is not persisted (clarification 3). Stills are
  evidence written only under `VC_WRITE_STILLS`.
- **Host testing:** `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixLookTests`.
- **Simulator testing:** run `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
  ExperiencesRound03-Package --destination sim-27.2|sim-26.5 --action test --only-testing HarmonicHelixLookTests
  HarmonicHelixExperienceTests`. Pass `--only-testing` once, with a list of values. Environment variables need the
  `TEST_RUNNER_` prefix.
- **Target platforms:** iOS 26+; macOS 15 host (the experience target compiles to an empty module there).
- **Performance goals:**
  - the shading twin evaluates 4 × 4,096 grid cells on the host in well under 1 s;
  - the governor costs O(1) per frame;
  - GPU cost per frame is measured on devices only.
- **Constraints:**
  - colour output ≤ 1 per channel (8-bit scene target, clarification 1);
  - glow intensity ≤ 1.5;
  - glow targets within the shared effect quota (256 MiB);
  - one writer per file.
- **Memory budget:** at a 1,290 × 2,796 px phone view, the effect scene target takes 4 B/px (about 14 MB) and the
  owned colour and depth target 8 B/px (about 29 MB). Tier 0
  adds two half-size blur targets of 8 B/px each (about 14 MB). Tier 2 adds two quarter-size ones (about 3.6 MB).
  Tier 3 adds none.
- **XcodeGen:** unchanged. The app links the experience only at X-R03-G01.
- **Device automation:** prepared but disabled. Frame time, thermal behaviour and the look on D1–D3 wait for the
  device campaign after ImplementationLock-100.

## Constitution Check

| Principle | Result |
|---|---|
| One app, one bundle (I) | pass: sources inside the experience package only |
| Visuals are code (IV) | pass: GLSL written for the game; no textures, assets or generated art |
| One renderer (IV) | pass: `ShaderMeshRenderer` and `EffectScene` through the GL path |
| Reuse; pure logic in packages (XIII) | pass: `SurfaceShading`, emissive pass, flash limit reused; VisualCore unchanged |
| Truth separate from picture | pass: drawing reads snapshots; fingerprint test |
| Accessibility | pass: Reduce Flashing halves the glow and adds the flash limit; hues kept on every tier |
| Evidence (IX) | pass: host and simulator run-checks; stills are simulator evidence; GPU cost device-only |
| Implementation before devices (V) | pass: no device work |
| Short tests | pass: parity grids, 5 stills, 60 animated ticks at one small view |

Re-check after design: unchanged (pass).

## Project Structure

```text
Packages/ExperiencesRound03/
  Package.swift                                              (lead) new dependencies of the two targets
  HarmonicHelix/Scene/HarmonicHelixLook.swift                (agent A) HelixLook, HelixGlow, HelixLookTable, errors
  HarmonicHelix/Scene/HelixShading.swift                     (agent A) CPU twin of the part shading
  HarmonicHelix/Scene/HelixQualityGovernor.swift             (agent A) tier stepper
  HarmonicHelix/SceneTests/HarmonicHelixLookTests.swift      (agent B) host tests
  HarmonicHelix/Experience/HarmonicHelixShaders.swift        (agent C) GLSL sources
  HarmonicHelix/Experience/HarmonicHelixLitDrawing.swift     (agent C) lit RenderScene, fallback, lifecycle
  HarmonicHelix/ExperienceTests/HarmonicHelixLookParityTests.swift (agent D) GPU vs twin grids, refusals
  HarmonicHelix/ExperienceTests/HarmonicHelixLitStillTests.swift   (agent D) stills, glow band, flashing, leaks
docs/apps/harmonic-helix/stills-lit/<runtime>/hh-0X1.png     (lead) evidence written under VC_WRITE_STILLS
```

## Architecture and data flow

```text
HelixSceneSnapshot (R03-G01-04) ─┐        HelixLookTable.tier(k) ──▶ HelixLook ──▶ glowGraph() ─┐
                                  ▼                                      │                         ▼
            HarmonicHelixLitDrawing (RenderScene)  ◀── uniforms ─────────┘        EffectScene(content: lit drawing,
              ├─ one ShaderMeshRenderer per part (class program, depth test)            graph: emissive [+ flashLimit])
              ├─ owned depth RenderTarget ── blit colour ──▶ context framebuffer ──▶ emissive pass ──▶ present
              └─ program failure ──▶ fallback HarmonicHelixGeometryDrawing (unlit)
HelixQualityGovernor(frame deltas) ──▶ tier k  (presenter, R03-G01-06/07; tests use fixed tiers and traces)
HelixShading (CPU twin) ◀── parity grid ──▶ HarmonicHelixShaders.shadingFunction (GLSL)
```

## Context lifecycle

- **Setup:** `setup` builds one `ShaderMeshRenderer` per part. Programs are cached by the registry per class and
  define set.
- **Draw:** `render` binds the owned depth target, clears it to black, draws the opaque parts (spirals, volumes,
  markers) and the rings with depth testing, then blits the colour to the context's framebuffer.
- **Release:**
  - `teardown`, a memory warning and a context loss release every renderer and the depth target.
  - The registry shares programs by source, so a superseded renderer is retired, not released. This is the R03-G01-04
    pattern, with the same limit of 16.
- **Rebuild:** the next `render` rebuilds from the CPU snapshot.
- **Failure:** a thrown program build sets `fallbackReason` and hands drawing to the unlit drawing, which owns its own
  objects. A failure after that draws only the clear colour (fail closed).

## Numeric stability

- The fragment normalises n, v and l only when their squared length is above 1e-20. Otherwise the term is 0, which
  matches the guard in `SurfaceShading`.
- `pow` takes clamped non-negative bases only.
- Luminance capping divides by `max(lum, 1e-5)`.
- Every output is clamped to 0 … 1 before sRGB encoding. Encoding uses the exact piecewise transfer that the
  emissive pass decodes.
- The twin computes in Double and the GPU in highp float. The parity tolerance of 2/255 covers float rounding near
  the steep parts of `pow`. The parity grid avoids the exact zero-vector cells, which are tested separately.

## Pre-mortem: Wave mathematics visual complexity

Picture a failure six months from now:

- three bright spirals merge into one white smear of glow;
- rings vanish behind the halo;
- tier 3 looks like a different game.

Mitigations here:

- the glow comes from luminance, and rings, volumes and markers are capped below the knee;
- intensity is at most 1.5 and radius at most 8 px at tier 0;
- the colour roles keep their hue on every tier, which SC-002 checks;
- tier 3 keeps the lighting, specular and rim and drops only the glow and the iridescence.

Early warning: the hh-081 stills (band 5, three spirals), checked for the glow band and background bounds.

## Implementation split

| Owner | Files | Work |
|---|---|---|
| Lead | `Package.swift`, docs, stills, ledger | dependencies, runs, ticks, commits |
| Agent A | `Scene/HarmonicHelixLook.swift`, `HelixShading.swift`, `HelixQualityGovernor.swift` | look, twin, governor |
| Agent B | `SceneTests/HarmonicHelixLookTests.swift` | host tests |
| Agent C | `Experience/HarmonicHelixShaders.swift`, `HarmonicHelixLitDrawing.swift` | GLSL and lit drawing |
| Agent D | `ExperienceTests/HarmonicHelixLookParityTests.swift`, `HarmonicHelixLitStillTests.swift` | simulator tests |

Agents draft in isolated copies. The lead installs, builds, retests, ticks and commits.

## Complexity Tracking

None.
