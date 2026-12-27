# VisualCoreRendering (iOS)

iOS 26+ modules over the owner's prebuilt ANGLE frameworks (OpenGL ES 3.0 on Metal), reused in place
from `External/projectm-ios/Build/ANGLEFrameworks` (pin 29d1823; ADR-0002). There is no second
renderer and no `dlsym`; GL entry points come from the generated `CVisualCoreGL` table filled by
`eglGetProcAddress`.

| Product / target | Purpose |
|---|---|
| CVisualCoreEGL, CVisualCoreGL | EGL subset and generated ES 3.0 table (`scripts/generate_vcgl.py`) |
| VisualCoreRendering | `RenderHost`, `RenderView`, lifecycle, capabilities, resources, programs; feature 062 (A08-P02): `PrimitiveRenderer` draws `Primitive.polyline` as one quad per non-zero segment in the same batch; R03-G02-09: `RenderMemoryCycle` (frames, memory warning, one frame, close: named GPU-release problems) and `StillImageEncoder.writePNG`; R03-G03-09: `GoldenFrameRender` with `GoldenFrameShot` and `GoldenFrameRenderResult` (one host draws a golden set offscreen: RGBA SHA-256 per key, optional PNG stills, teardown and leak problems); R03-G04-09: `ParityScene` (a full-screen quad of one fragment for GPU/CPU parity grids, compile failure named, `gpuParts`); R03-G04-10: `WarmProgramSet` (compiles a presenter's programs up front, the first failure by name, release twice safe) and `LitEffectSlot<Scene, Lit, Key>` with `LitFallbackReporting` (the effect scene around a lit drawing with its key, tier and orbit; probes allowed only once a lit frame is drawn when `requiresLitFrame`; teardown leaves no live GL object), lifted from the three round-three presenters; R03-G05-09: `PuzzleMemoryCycles.run` (a game's open-and-close memory cycles with its drawings and frame closure, `.recordEach` or `.returnToFrame`), lifted from the four round-three memory suites; R03-G07-10: `LitEffectSlot` frame glue (`dropIfLevelChanged`, `syncMesh`, `syncTier`, `syncOrbit`, `renderNoting`: a throwing render rethrows before the frame is noted or a flip reported), adopted by Harmonic Archipelago, Prism Symphony, Gradient Locksmith and Color Alchemy Spires with every probe and still unchanged |
| VisualCoreEffects | GPU passes, render-target pool, effect-graph executor |
| VisualCoreUI | `RenderSurface` (SwiftUI host for a caller-owned `RenderHost`); R03-G02-07: `LevelListView<Rules>` (five band sections of `LevelListCell` level cells, locked cells report their refusal) and `GuidePanelView` (instruction, card or feedback text, acknowledge and Hint buttons, each new sentence announced), moved from Harmonic Helix and shared with Ripple Clockwork; R03-G02-10: `HostedUIView` (a caller-owned UIKit view in SwiftUI) and `SingleViewHost` (one view at a time pinned to its bounds, the previous one cancelled and removed); R03-G03-07: `GuidePanelView.note` (a footnote below the text, announced once per new value, never replaced by a sentence); R03-G03-10: the puzzle panel's building blocks `PuzzlePanelRow` (a row that stacks vertically at the accessibility text sizes, spacing 6) and `PuzzlePanelButton` (bordered, at least 44 × 44 points, with its own label, identifier and title), lifted from the three round-three presenters; R03-G04-10: `PuzzleStatusMirror` (the shared status fields a puzzle panel shows) and `PuzzlePanelScaffold` (the header, the game's rows, the shared level, undo, restart, hint and commit rows `PuzzlePanelCommand.sharedRows`, and the hosted guide, input and level views, identifiers through the caller's function); R03-G05-10: `PuzzleStatusMirror.fill(core:levelCount:sentence:message:)` and `PuzzleGuideText.show(on:tutorial:card:status:message:hint:watch:note:)`, lifted from the round-three presenters; R03-G06-10: `LevelSceneCacheSlot<Cache>` (one scene cache per shown level, dropped on a memory warning), `PuzzleInputHosting` with `SingleViewHost.installInput`, `LevelListView.follow(_:)` and `PuzzleGuideWiring.wire(_:guide:levels:acknowledge:hint:open:refused:)` |
| VisualCoreAudio | feature 047 (A06-P01): `AudioSource` with `DemoAudioSource`, `FileAudioSource` (any AVAudioFile format, chunked, looped) and `MicrophoneAudioSource` (AVAudioEngine input tap, mono, no allocation in the tap, session mixes with other audio), `MicrophonePermission` (`SystemMicrophonePermission`, four states); samples go into a `SampleRingBuffer`; feature 049 (A06-P03): every audio-side block handler is enclosed in `// vc:hot-path begin/end` and checked for allocating constructs by `scripts/check_audio_hot_path.py`; feature 050 (A06-P04): `AudioSessionEvent` and `AudioSessionEventMonitor` (interruption, route loss, media-services reset), `AudioSourceState.interrupted`, `ResumableAudioSource` (`resume()`, `awaitsResume`) adopted by `MicrophoneAudioSource`, which pauses, resumes and rebuilds its capture with at most one engine; feature 061 (A08-P01): `StereoAudioSource` with `TestSignalAudioSource` (a `TestSignal` at real-time pace in 1,024-frame blocks) and `StereoFileAudioSource` (keeps a file's first two channels; a mono file stays one channel), both writing into a `StereoSampleBuffer`; feature 065 (A08-P05): `StereoMicrophoneAudioSource` (two-channel microphone: the route's channel count 1 or 2, channels 0 and 1 kept apart or channel 0 duplicated, rebuilt on route changes including a new device, the mono source's permission, session, interruption and resume behaviour; its tap block lives in `StereoMicrophoneCapture.swift` under the hot-path check); feature 077 (A10-P03): `SoundEffectPlayer` (plays `SoundEffect`s synthesized in code on an AVAudioEngine with at most 4 voices, buffers rendered once per id, ambient session category — mixes with other audio, follows the silent switch, never touches the input, so no permission — `isEnabled`, `stopAll()` on interruption, media-services reset and backgrounding); feature 155 (A21-P04): `AmbientLoopPlayer` (plays one `AmbientLoopRecipe`, rendered once, looped with `.loops` on an AVAudioPlayerNode of its own engine, ambient session category — no input, no permission — `volume` on the node clamped to 0…1 with non-finite values ignored, `isEnabled`, `isPlaying`, `play()`, `stop()` on interruption, media-services reset and backgrounding) |
| VisualCoreAutomation | AutomationRunner (`DEBUG \|\| VISUALCORE_AUTOMATION` only) |
| VisualCoreExperienceHost | the main-actor part of the experience contract: `ExperiencePresenter`, `ExperienceActionPort`, `ExperienceShell` and the type-erased `Experience` (UA-F02); `ExperienceSession` and `ExperienceHostView`: one experience at a time on one render host (UA-F03); R03-G04-10: `PuzzleMessenger` (a puzzle presenter's message line and action sending: clear, send through the port, tutorial advance or refusal words, guide refresh, announcement), adopted by all four round-three presenters; R03-G05-10: the shared presenter test kits `ExperienceShellKit<P>` with `ExperienceShellKitFailure` (open, core, digest, send, refusal, hosts, still, non-blank, probes, close), `PresenterChecks` (opening, tiers, deactivation, memory warning, memory cycles) and `FaultChecks` with `ExpectedProbes` (the fourteen shared fault bodies) and `ExperiencePortForwarder<Action>(map:)`, and `PuzzleHintSearch.requestNext(port:core:search:shown:)`, adopted by all five round-three games; from its convergence, `FaultChecks.shaderFallbackAndRetry` (F013: a refused lit setup falls back with a typed reason and recovers on a new context, over the game's drawing, its `gpuParts` and its setup switch) and `FaultChecks.twoFingerRelease` with `FaultChecks.twoFingerEvents` (F019: a one-pointer gesture with a resting second pointer, counted as the pure interaction counts it), adopted by four and five round-three games; R03-G06-10: `PuzzleMessenger.sendMoves`, `ExperienceShellKit.curriculumEntry` and `win(_:_:solvedCode:witness:)`, `PresenterChecks.forcedLitFallback` and `FaultChecks.keyboardHandoff` with `KeyboardHandoff`, adopted by all six round-three games; R03-G07-10: `PresenterChecks.moveAndBack` (a move through the shell and its move back through the port, each equal to a bare core's, on an open shell or opened and closed by the check), adopted by Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago; R03-G08-10: `PresenterChecks.witnessWin` (a certified witness ending in the commit wins through the presenter and its probes read solved; a witness error is rethrown before any shell exists), adopted by Gradient Locksmith and Bessel Fountain with every probe line unchanged, and the action gap `ExperienceShellKit.actionGap` with `step(_:)`, `ExperienceShell.run(steps:)` (debug and automation builds), `ExperiencePortForwarder.beforeEach` and `FaultChecks.pointerActions(…, beforeEach:)`: engine steps before each test action, for a play that takes one action per tick (Phase Prism passes 1, every earlier game keeps 0) |
| VisualCoreStore | the one premium purchase on StoreKit 2 (UA-F08): `StoreClient`, `LiveStoreClient`, the scripted `FakeStoreClient` (debug and automation builds only) and the main-actor `PurchaseController` |

Contracts: [render lifecycle](../../specs/002-architecture-contracts/contracts/render-lifecycle.md),
[resources, shaders, errors](../../specs/002-architecture-contracts/contracts/resources-shaders-errors.md).

```bash
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
  --scheme VisualCoreRendering-Package --destination sim-27.2 --action test
python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
  --scheme VisualCoreRendering-Package --destination generic-ios
```

Simulator results are functional evidence only; device evidence comes in campaign II.

## Integrating a render view (SC-F204, under 30 lines)

```swift
import SwiftUI
import VisualCoreRendering

@MainActor final class PulseScene: RenderScene {
    func setup(_ context: RenderContext) throws {}
    func resize(_ context: RenderContext) {}
    func render(_ context: RenderContext, frame: FrameInfo) throws {
        let level = Float(0.5 + 0.5 * sin(frame.time))
        vcglClearColor(level, 0.2, 1 - level, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
    }
    func teardown(_ context: RenderContext) {}
}

struct PulseView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let host = try! RenderHost(scene: PulseScene())
        context.coordinator.host = host
        return host.view
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
    func makeCoordinator() -> Holder { Holder() }
    final class Holder { var host: RenderHost? }
}
```

`vcgl*` functions come from `CVisualCoreGL` (`import CVisualCoreGL`). The host keeps rendering while the
coordinator holds it, and it suspends in the background on its own.

## Resources and shaders (feature 004)

Every `RenderHost` owns one `ResourceRegistry` (`context.resources`). It creates textures, buffers,
render targets (pooled with `acquireTarget`/`recycle`) and programs (`program(vertex:fragment:defines:library:)`,
cached by SHA-256, LRU 64, recompiled after context recreation). Budgets refuse over-limit requests;
handles from an older context generation are rejected and counted; `stats` reports live counts, bytes,
peak, stale rejections, leaks, shader failures and deduplicated warnings. The budget is a `ResourceBudget`
(256 MiB total by default, optional per-kind caps) passed as `RenderHost(scene:budget:)`; a small budget is an easy
way to test a scene's over-budget path. Shader sources are GLSL ES 3.00
with `#include "name"` from a `ShaderLibrary`; compile errors name the original file and line.
Color-space policy: [docs/rendering/color-space.md](../../docs/rendering/color-space.md).

## Effects (feature 005)

`EffectScene(content:graph:)` renders any scene into a target, runs a validated `EffectGraphDescription`
(JSON-codable, version 1, ≤ 32 passes, 256 MiB texture quota, cycles and missing inputs rejected before
GPU work) and presents the result. A pass that fails passes its first input through and is reported once.
`reduceFlashing = true` appends the flash limiter (displayed mean luminance changes ≤ 0.3 per second).

| Type | Inputs | Parameters (default, range) |
|---|---|---|
| `copy` | input | — |
| `colorMatrix` | input | `matrix` 16 values row-major (identity, −10…10), `offset` 4 values (0, −1…1) |
| `blur` | input | `radius` (4, 1…32); separable Gaussian, σ = radius / 2 |
| `bloom` | input | `threshold` (0.8, 0…1), `intensity` (1, 0…4), `radius` (8, 1…32), `hdr` (0, 0…1 → rgba16f) |
| `distort` | input | `strength` (0.02, 0…0.2), `frequency` (8, 0…64), `speed` (1, 0…10) |
| `composite` | base, overlay | `mode` (0 over, 1 add), `opacity` (1, 0…1) |
| `feedback` | input | `decay` (0.9, 0…1); owns a history target, cleared on resize/recreation |
| `flashLimit` | input | `limit` (0.3, 0.05…1) luminance change per second |

Out-of-range values are clamped and unknown keys are ignored with a warning. Defaults are generated
from `PassSchemas` in `VisualCoreEffectsGraph`; per-effect GPU cost on devices is measured in campaign II.

## Drawing and touches (feature 006)

| Type | Draws | Notes |
|---|---|---|
| `PrimitiveRenderer` | a `SceneNode` tree (rect, circle 12–128 segments, line, ear-clipped polygon) | one batched triangle list, premultiplied alpha |
| `ParticleRenderer` | `[ParticleInstance]` (≤ 100,000) | instanced soft-edged quads, size = world diameter; `ParticleBlend` `.normal` (default) or `.additive` (feature 035) |
| `ParticleLayerScene` (feature 034) | a `RenderScene`: background + `[ParticleInstance]` from a source closure per frame | aspect-fits a `WorldRect` (y up) with `fit(world:viewSize:)`; `worldPoint`/`viewPoint` map taps with the same fit; feature 035: `blend`, `trailStrength`, `brightnessCap`, `clearTrails()` |
| `TrailLayer` (feature 035) | a fading trail image on an RGBA8 `PingPongTarget` | `frame(delta:output:draw:)`: decay (`TrailDecay`), draw on top, composite over `background` with `brightnessCap`; longer edge ≤ 2,048; `clear()`, `release()` |
| `MeshRenderer` | a `Mesh` through an `OrbitCamera`, or (feature 055) through any view and projection with an optional `MeshFog` (linear in eye depth; nil fog draws exactly as before) | Lambert + ambient, back faces culled; enable depth testing yourself when the framebuffer has depth |
| `DepthMeshPass` | a list of `MeshRenderer` items (model, colour) through one `OrbitCamera`, or (feature 055) through any view and projection with an optional linear depth fog (`MeshFog`) | feature 042: owns a render target with depth at the context's size, draws with depth test and write, blits the colour to the context's framebuffer (window or export target); rebuilt on resize and context recreation, `release()` in teardown; feature 126: an additive translucent stage, `draw(_:translucent:view:projection:fog:context:)` and `draw(_:translucent:camera:context:)`, draws translucent items after the opaque ones back to front by the view-space depth of `model × Item.center` (ties in submission order) with blend ONE, ONE_MINUS_SRC_ALPHA, depth test on and depth write off; the existing overloads are unchanged |
| `CrossfadeScene` (feature 133) | a `RenderScene` mixing two child scenes, `from` and `to`, by `progress` (clamped 0…1) | draws each child into an owned RGBA8 target of the drawable size through `context.redirected(to:width:height:)` and mixes them per pixel in one full-screen pass (linear in display space); at progress 0 or 1 only that child is drawn, directly, so the end frames are byte for byte the child's own; targets released on resize and remade at the next mixed frame, rebuilt after context recreation; `captureOutgoingFromMix(_:)` and `replaceIncoming(_:context:)` restart a fade from the current mix (kept as a still picture, re-uploaded after a context loss); owns its children: it forwards setup, resize and teardown to them |
| `CachedScene` (feature 135) | a `RenderScene` that wraps one child and repeats its still picture: `key` (set by the owner), `passThrough` (default true), `childDrawCount`, `invalidate()` | in pass-through the child draws straight to the framebuffer every frame, as without the cache; otherwise the child draws into an owned RGBA8 target of the drawable size through `context.redirected(to:width:height:)` only when the key changed, after `invalidate()`, or when the target is missing (first frame, setup, resize, context recreation), and every frame copies the target to `context.framebuffer` with a framebuffer blit, byte for byte the child's own frame; the target is released in pass-through and on resize, and forgotten after a context loss; owns its child: it forwards setup, resize and teardown to it |

All three allocate through `ResourceRegistry`, rebuild their GPU objects on the first draw after a context
recreation and free them in `release()` (call it from `teardown`). `RenderHost.pointerHandler` delivers UIKit
touches as `PointerEvent`s (view points, `UITouch.timestamp`, stable ids) and enables multi-touch; touches are
cancelled when the view leaves its window. A runnable example is `Harnesses/InteractiveDemo` (XcodeGen; drag spawns
particles, pinch zooms, Reduce Motion honored, UI-tested on iOS 27.2 and 26.5).

`ClearColorScene(red:green:blue:)` is the smallest `RenderScene`: it clears the framebuffer to one color. Use it as a
placeholder or a fallback scene when an app has nothing else to draw.

## Automation (feature 010)

`VisualCoreAutomation` compiles only under `DEBUG || VISUALCORE_AUTOMATION`; in a shipping Release build the module is
empty (`scripts/check_release_symbols.py` checks the built app for zero automation symbols). An app starts a run only
from the launch environment `VISUALCORE_AUTORUN=<mode>`. Optionally, `VISUALCORE_AUTORUN_FRAMES` sets the frame count,
from 1 to 10,000 (default 120). No URL scheme or remote trigger can start a run.

| Mode | Measures | Fails when |
|---|---|---|
| `smoke` | frame-time min/median/p95/max over N frames | any frame fails to render |
| `launch` | runner creation → first presented frame | no frame within 600 attempts |
| `lifecycle` | max(5, N/10) pause/resume cycles, context recreation every third | a frame fails or a resource leaks |

`AutomationRunner(host:bundleID:)`'s `run(mode:frames:)` writes
`Documents/visualcore-automation-<mode>-<UTC>.json` (`AutomationReport`, schema 1), then exits with code 0
(pass), 1 (fail) or 2 (error, unknown mode). A measurement build is Release plus
`SWIFT_ACTIVE_COMPILATION_CONDITIONS=VISUALCORE_AUTOMATION`. On a simulator, `scripts/run_automation_sim.py` runs
one mode; these results are rehearsals, not device evidence. `AutomationView(mode:bundleID:makeScene:configure:)` (feature 017) hosts any scene full screen and runs the mode
after the first layout. Each app uses it from a `#if DEBUG || VISUALCORE_AUTOMATION` branch of its root view, as
`Showcase/App/ShowcaseAutomation.swift` does. If no renderer can be created it still writes a `renderer-unavailable`
report.

## Shader bundles, the GLSL library and full-screen scenes (feature 012, A01-P01)

`ShaderBundle(bundle:subdirectory:)` loads an app's `.vert`, `.frag` and `.glsl` files (default folder `Shaders`). Use
`ShaderBundle(files:)` for in-memory sources. Its `library` also contains the **VisualCore GLSL library**, included
with:

```glsl
#include "vc/hash.glsl"     // vc_pcg, vc_hash11, vc_hash21, vc_hash22
#include "vc/noise.glsl"    // vc_valueNoise, vc_gradientNoise, vc_fbm(p, octaves, lacunarity, gain)
#include "vc/palette.glsl"  // uniform vec3 u_palette[8]; uniform int u_paletteCount; vc_palette(t) (linear light)
#include "vc/sdf.glsl"      // vc_sdSphere, vc_sdBox, vc_sdTorus, vc_smoothUnion, vc_rotate;
                            // 2D (feature 041): vc_sdCircle, vc_sdBox2, vc_sdSegment, vc_foldDihedral (= PointGroup.dihedral fold)
#include "vc/color.glsl"    // vc_srgbEncode, vc_srgbDecode (exact transfer functions)
```

Every library file has an include guard, so a file may be included more than once.

`FullScreenShaderScene(fragmentName:bundle:)` draws one fragment shader over the view. The vertex shader gives
`in vec2 v_uv`. The scene binds whichever of these the shader declares:
- `u_time`: `fixedTime`, else frame time × `timeScale`;
- `u_resolution`;
- `u_seed`: `seedOffsets`;
- `u_palette`/`u_paletteCount`: `palette`, linear stops;
- one float `u_<name>` per entry in `parameters`.

Compile errors do not throw. `errorMessage` becomes `file:line: message`, and the view clears to dark gray.
`ShaderProgram.set(_:vec3Array:)` writes `vec3` array uniforms up to their declared size.
`ShaderProgram.setIfPresent(_:_:)` (Float, Double, `SIMD2/3/4`, `SIMD3<Double>`, `int:`, `matrix4:`; R03-G04-05)
writes a uniform only when the program keeps it, so a part-class program whose compiler removed it records no
warning. `set` on a removed uniform still warns once.
`MemoryWarningObserver` (R03-G04-05) runs an action once per system memory warning between `start(_:)` and
`stop()`; drawings start it in `setup` to release their GPU objects. `UnlitFallback.start(_:reason:context:)` sets up
the unlit scene of a failed lit path and returns it with the reason, or nil with "<reason>; unlit: <error>".

`RenderSurface(host:accessibilityLabel:accessibilityHint:)` (VisualCoreUI) shows a host's view in SwiftUI as one
accessible image element. The screen that created the host destroys it.

`ParameterPanel(editor:)` (VisualCoreUI, feature 013) is a SwiftUI `Section` for any `ParameterEditor` binding. Each row
shows the title, the value with its unit, a slider over the normalized position (logarithmic parameters move by ratio)
and a reset button when the value is modified; a "Reset all" button follows the rows. VoiceOver reads the title as
the label and the formatted value as the value, and increment/decrement move by 5%. Identifiers are
`vc.param.<name>`, `vc.param.<name>.reset` and `vc.param.resetAll`. `ParameterPanelModel.rows(_:)` exposes the same
content for tests.

## Offscreen still export (feature 015, A01-P04)

`host.renderOffscreen(width:height:time:)` renders the host's current scene at any size on the host's own context
(no second context) and returns a `StillImage`: RGBA8, rows top-down. The scene gets a `RenderContext` redirected to
a registry render target, with `FrameInfo.time` = `time` and `delta` 0. Afterwards the target is released and the
scene is resized back to the live surface, also when the export fails. A failure throws `OffscreenRenderError`
(`.unavailable`, `.invalidSize`, `.resource`, `.scene`, `.readback`) and never marks the live scene failed.

- `host.maxRenderSize` is the smallest of the max texture, renderbuffer and viewport sizes. Sizes above it, or above
  64 million pixels (`RenderHost.maxOffscreenPixels`), are refused before any GPU work.
- `StillImageEncoder.pngData(_:)` writes an opaque PNG tagged sRGB (alpha is dropped).
- `StillImageEncoder.data(_:format:quality:)` writes a `StillImageFormat` (`.png`, `.jpeg` or `.heic`), opaque and tagged
  sRGB; `quality` (0…1, default 0.9) applies to JPEG and HEIC only, and `data(_, format: .png)` is byte-identical to
  `pngData`. `StillImageEncoder.isAvailable(_:)` says whether this device can write a format (from
  `CGImageDestinationCopyTypeIdentifiers()`); an unavailable format throws `.encoding` before any work (feature 139,
  A19-P02, G-ENCODE).
- In `VisualCoreExperienceHost`, `ExperienceSession.renderStill(width:height:time:)` renders the open experience at a
  chosen frame time, and `ExperienceStillRenderer(timed:)` with `callAsFunction(width:height:time:)` carries it in the
  `experienceStillRenderer` environment value; the two-argument forms keep rendering at time 0 (feature 139, A19-P02,
  G-STILLTIME).
- Scenes that size content in points (for example particles) should scale it for the export's pixel size; shader
  scenes that use `u_resolution` need nothing.

```swift
let size = ExportGeometry(maxEdge: host.maxRenderSize).size(longEdge: 2048, aspect: .portrait)   // 1638 × 2048
let png = try StillImageEncoder.pngData(host.renderOffscreen(width: size.width, height: size.height, time: 4.0))
```

## Ping-pong fields, field passes and half-float targets (feature 019, A02-P01)

These pieces are for GPU simulations and feedback effects that read the previous state and write the next one.

- `FloatRenderSupport.detect(in: context.resources)` reports whether the context lists a color-buffer float
  extension and whether a 4×4 RGBA16F probe target works; `supported` requires both. The result is cached per
  context generation, and the probe target is released. `storageFormat(forceFallback:)` returns `.rgba16f`, or the
  RGBA8 fallback. With RGBA8, store signed values with `VisualCoreSimulation.SignedRangeEncoding`. Size grids within
  `context.resources.maxTextureSize` (the context's `GL_MAX_TEXTURE_SIZE`).
  `RenderCapabilities.reportsColorBufferHalfFloat` is the extension half alone.
- `RenderTarget.upload(rgbaFloats:)` and `readFloatPixels()` move exact RGBA floats in both directions, rows
  bottom-up. RGBA8 is quantized to n/255. Use them to seed fields and to compare them with a CPU reference
  (`FieldGrid`, `StoragePrecision`).
- `PingPongTarget` holds two equal targets. Passes sample `read`, draw into `write`, then `swap()`. Both targets are
  budget-accounted (`bytes`), `release()` is idempotent, and `isValid` turns false after a context recreation.
- `FieldPass` compiles a fragment against `FullScreenShaderScene.vertexSource` (`in vec2 v_uv`) with named
  `sampler2D` inputs. `run(output:inputs:uniforms:)` checks everything before drawing:
  - exactly the declared inputs are supplied;
  - no input is the output (`inputIsOutput`);
  - uniforms are active and of the right type;
  - nothing is stale.

  `run(pair:input:)` steps a `PingPongTarget` and swaps only on success. Passes built from the same source share one
  cached program, so create one pass per source.
- `FieldPass.runObserver` (feature 022, nil by default) receives a `FieldPass.Run` (label, output texture or
  framebuffer, input textures) for every validated run, just before it draws. Tests can use it to prove across whole
  frames that no pass samples its output.
- `#include "vc/field.glsl"` in a field pass (passes resolve VisualCore includes by default through
  `ShaderBundle.visualCoreIncludes`, or take `library:`) provides two functions (feature 020):
  - `vc_fieldTexel(f, cell)`: a clamped `texelFetch`;
  - `vc_fieldBilinear(f, cellCoord)`: exact bilinear sampling with cell centers at `i + 0.5`. It uses the same
    arithmetic as `FieldGrid.sampleBilinear`, so semi-Lagrangian advection matches a CPU reference. Hardware LINEAR
    filtering cannot do that, because of its reduced sub-texel precision.

```swift
let format = FloatRenderSupport.detect(in: context.resources).storageFormat()
let dye = try PingPongTarget(registry: context.resources, width: 128, height: 128, format: format, label: "dye")
let fade = try FieldPass(registry: context.resources, fragment: fadeSource, inputs: ["uField"], label: "fade")
try fade.run(pair: dye, input: "uField", uniforms: ["uFactor": .float(0.98)])   // reads dye.read, writes, swaps
```

## Accessibility settings and effect bypass (feature 016, A01-P05)

`SystemAccessibilityObserver` (VisualCoreUI, `@Observable`) publishes `current: SystemAccessibility`. Its values come
from `UIAccessibility.isReduceMotionEnabled` and `MADimFlashingLightsEnabled()`, and it refreshes on their public
change notifications. Pass `source:` to supply fixed values in tests. Combine it with
`AccessibilityPreferences.resolve` to get the effective settings. Reading these flags needs no permission.

`EffectScene.bypassEffects` draws the content straight into the host framebuffer, skips the graph and the
Reduce-Flashing limiter, and leaves the renderer's state alone. Wrap a scene once and set
`bypassEffects = !reduceFlashing`: the default path then costs nothing, and the limiter does not jump when it comes
back. Set it to true around `renderOffscreen` so a still export is not limited.

`AccessibilitySettingsSection(preferences:system:identifierPrefix:)` is a ready-made form section: System/On/Off
pickers for both settings and a full-contrast row that explains them and shows the device setting. It was built to
pass the system accessibility audit at default and the largest text sizes. `AccessibleColors.accent` (#0040DD light,
#409CFF dark) keeps tinted text at ≥ 4.5:1 contrast, and `AccessibleColors.contrastRatio` computes WCAG ratios.

## Canvas gestures in navigation stacks (feature 020, A02-P02)

Since iOS 26, a navigation stack also pops on a horizontal swipe anywhere in its content. On a canvas where people
draw or paint with drags, a rightward stroke would leave the screen; this was observed on the iOS 26.5 simulator.
Apply `.contentSwipeBackDisabled()` to the canvas screen. It turns off only
`interactiveContentPopGestureRecognizer` while the screen is visible and restores the previous setting when it
disappears. The edge swipe and the back button keep working.

## Acknowledgements (feature 017, A01-P06)

`scripts/bundle_licenses.py --out <bundle>/Licenses` (run as a build phase) writes the license text of every
`scope: shipped` component in `docs/legal/third-party.json`, plus a `licenses.json` index. `AcknowledgementsView`
(VisualCoreUI) lists them with their licenses, and each row opens the full, selectable text. `LicenseInventory` loads
the index. `scripts/check_app_release.py` verifies that every shipped component is bundled when the app's
`release.json` sets `"licenses": true`.

## Experience shell (feature 188, UA-F02)

The main-actor part of an experience is a class that conforms to `ExperiencePresenter`: it creates its GPU objects
through the registry in `setup`, releases them in `teardown`, and draws the core it is handed. `draw` receives the
core as a value, so drawing cannot change the state. `ExperienceShell` joins a presenter with the pure
`ExperienceEngine` of its core and offers one type-erased face, `Experience`, to whoever owns the render host.

```swift
let shell = ExperienceShell(id: myID, presenter: MyPresenter())
try await shell.prepare(seed: 42, timeLimit: .seconds(10))   // the core's preparation runs off the main actor
let host = try RenderHost(scene: shell.scene)                // the owner creates the host; the shell never does
try shell.activate()                                         // frames now run fixed steps, then draw
// …
try shell.beginDeactivation()                                // nothing but teardown reaches the presenter now
host.destroy()
try shell.finishDeactivation()                               // inactive, or failed with experience.gpu-leak
```

Controls built by the presenter send actions through `ExperienceActionPort` (`send`, an observable `revision` and
the state description for assistive technology; identifiers start with the catalog's accessibility prefix). An
error of preparation, setup or drawing moves the lifecycle to failed and stays readable in `shell.diagnostics`.
Contract: [experience-host-api.md](../../specs/188-ua-f02-experience-sdk/contracts/experience-host-api.md).

## Experience session (feature 189, UA-F03)

`ExperienceSession` opens and closes experiences for the whole app. It builds the experience from a factory,
prepares it, creates the one `RenderHost` with the experience's budget, activates it, and on every exit destroys
the host and checks that no GPU object is live or leaked.

```swift
let session = ExperienceSession(snapshotSink: { snapshot in try store.save(snapshot) })
let result = await session.open(ExperienceOpenRequest(id: id, seed: 42) {
    ExperienceShell(id: id, presenter: MyPresenter())
})                                         // .running, .suspended, .failed, .cancelled or .superseded
session.setScenePhase(.background)         // suspends, pauses the host, hands a snapshot to the sink
session.setScenePhase(.active)             // resumes without catching up
session.close()                            // stop clock, snapshot, deactivate, destroy host, count objects, idle
```

`ExperienceHostView(session:)` shows the canvas with the experience's controls, a preparing view with Cancel, a
failure view with Retry and Back, and a message view. A failure of preparation, setup or drawing never takes the
app down: the session is failed, the failure is in `session.diagnostics`, and any experience can be opened next.
A memory warning sheds caches; when the live bytes are still above the memory-pressure limit, the experience is
closed with a message. Texts come from the module's string catalog (`SessionStrings`).
Contract: [session-api.md](../../specs/189-ua-f03-experience-host/contracts/session-api.md).

## Canvas overlay (feature 106, A14-P04)

`ExperiencePresenter.makeCanvasOverlay(_:)` may return a SwiftUI view to draw over the canvas, such as labels at
projected positions or a caption; the default is nil, so existing presenters are unchanged. `ExperienceShell` forwards
it as `Experience.canvasOverlay` (default nil for other conformers), and `ExperienceHostView` places it over the render
surface, inside the canvas's frame, with hit testing off and its elements hidden from assistive technology: it never
takes a touch, never covers the controls (they sit below the canvas) and the canvas label keeps speaking the state.
Tested by `CanvasOverlayTests`. Used by Solar System Explorer (A14) for body labels and tour captions.

## Touches forgotten on suspension (feature 112, A15-P03)

Pointer events of a suspended experience are dropped, so the system's cancellation of a touch that was down never
reaches the presenter. `ExperienceShell.suspend()` therefore calls `ExperiencePresenter.cancelPointers()` once the
experience is suspended; the default does nothing, and a presenter that tracks touches resets its gestures there, so a
finger held through a suspension is not mistaken for a second finger after resuming. Tested by `PointerCancelTests`.
Used by Molecular Explorer (A15).

## Frame cap (feature 134, A18-P04)

`ExperiencePresenter.maxFramesPerSecond` lets an experience ask for a lower frame rate; the default is 60, so existing
presenters are unchanged. `ExperienceShell` forwards it as `Experience.maxFramesPerSecond` (default 60 for other
conformers), and `ExperienceSession` passes it to `RenderHost(scene:maxFramesPerSecond:budget:)`. `FramePacing` raises
a value below 30 to 30 and lowers the cap to 30 under Low Power Mode or serious or critical heat. Tested by
`FrameCapTests`. Used by Ambient Clock (A18) at 30.

## Scenario runner (feature 195, UA-F09)

`ScenarioRunner(session:)` runs a scenario of an experience's manifest in the app's session: every action goes
through the experience's scripted run, exactly as a control would send it, and every wait has a limit. The caller
passes a `ScenarioRunner.RequestMaker`, a closure that builds the `ExperienceOpenRequest` for a seed and an optional
snapshot to restore, so the runner can open, close and reopen the experience.

## Renderer capabilities (feature 202, R02-F02)

`RenderHost.capabilities` describes the current context generation: GL and GLSL versions, renderer, vendor, EGL
vendor, version and extensions, GL extensions, texture, viewport and renderbuffer limits, samples, draw buffers,
colour attachments, vertex attributes, uniform and varying vectors, texture image units, vertex and fragment
precision, the count of GL entry points the loader missed, and `generation`. It is taken again after every
`recreateContext()`; a reload that misses entry points fails the host like the first load. Every new value is optional:
nil when the query left a GL error, and absent in reports written before. `floorFindings()` lists each limit below
its OpenGL ES 3.0 minimum as a `FloorFinding`; findings are recorded, never raised. Multisampling is reported, not
enabled: the window surface stays single-sampled without depth (ADR-0002). `RendererRecord(_:)` (in
VisualCoreExperienceHost) turns the report into the evidence's `environment.renderer`, which the verification runner
fills from the frame it reads (`ScenarioRunResult.renderer`).

## Renderer facts and the GPU frame timer (feature 175, A24-P03)

`ResourceRegistry.renderCapabilities` is the current context generation's `RenderCapabilities`, set by the host
beside `maxTextureSize` whenever it queries them, so a scene reads `context.resources.renderCapabilities` in any
callback (`RenderCapabilities()` before the first context). `GPUFrameTimer(context:)` is nil unless
`GL_EXT_disjoint_timer_query` is listed there and the loader resolved its entry points (`vcglHasDisjointTimerQuery()`,
an optional entry point never counted as missing). `begin(frame:)` and `end()` bracket one frame's draw calls with a
`GL_TIME_ELAPSED_EXT` query from a ring of four; `poll()` returns `GPUFrameTime` values (frame, milliseconds) in frame
order only when a result is available and `GL_GPU_DISJOINT_EXT` reads false, and a disjoint read discards every
pending query (`disjointCount`). A timer of an older context generation reads nothing; `release()` deletes the queries.
Call it only inside scene callbacks. Tested by `RegistryCapabilitiesTests` and `GPUFrameTimerTests`; simulator times
are context only.

## Byte upload into a render target (feature 183, A25-P04)

`RenderTarget.upload(rgba:)` replaces a target's colour texture with RGBA bytes, rows bottom-up: `.rgba8` stores the
bytes as given and `.rgba16f` stores each byte n as n/255. It needs width × height × 4 bytes, a quarter of the memory
of `upload(rgbaFloats:)`, so a decoded picture can become a `FieldPass` input directly. `.r8`, a wrong count and a
stale or released target are refused (false). Call it only inside scene callbacks. Tested by `ByteUploadTests`.

## Haptics and announcements (feature 226, R02-F26)

`ExperienceFeedback.shared` routes an experience's `port.haptic(_:)` and `port.announce(_:kind:)` to the system's
feedback generators (`SystemHapticSink`) and accessibility announcements (`SystemAnnouncementSink`, only while
VoiceOver runs), through the planners' rate limits and the haptics switch. It never touches an experience's state.
`ExperiencePresenter.gestureActions` and `nativeActions` declare which actions gestures and native controls send.
Tests substitute `RecordingAnnouncementSink` (and `RecordingHapticSink`), which record what would have been
announced or played instead of reaching the system.

## Safe compilation and parameter bindings (feature 206, R02-F06)

`ResourceRegistry.program(vertex:fragment:defines:precision:…)` compiles with a validated `DefineSet` and a
`PrecisionPolicy`; `prewarm(_:…)` compiles every combination of a `ShaderVariantSet` and reports each as compiled,
cached or failed; `ShaderProgram` reads whole logs (up to 64 KiB), keeps `warnings`, names both files of a link error,
gives `ShaderError.reasonCode` and checks a `UniformLayout` (`check(_:)`); `ParameterUniformBinding` sets a
`ParameterSchema`'s values on the `u_<name>` float uniforms, clamped, refusing non-finite values. Rules:
[docs/architecture/shaders.md](../../docs/architecture/shaders.md).

## Emissive pass (feature 207, R02-F07)

`EffectRenderer` draws the `emissive` pass in four draws over two pooled blur targets of half or a quarter of the
output size (half-float where supported), with exposure and tone mapping in linear light; `EffectScene` makes its
flash limiter measure linear light for graphs that contain it. Rules:
[docs/architecture/shaders.md](../../docs/architecture/shaders.md).

The parameter `key` (R04-F05, 0 or 1, default 0) chooses what the threshold measures: 0 the Rec. 709 luminance, 1 the
largest channel, so that red, blue and magenta glow like yellow. The peak program is built on the first frame that asks
for it; a build that fails lets the input through. Graphs come from `GlowSetting.graph(reduceFlashing:key:)`; the parts
are then capped with `vc_capPeak` of `vc/peak.glsl`. `EmissivePeakTests` compares the pass with its CPU reference.

## Base lighting (R03-G02-05)

`vc/lighting.glsl` (guard `VC_LIGHTING_GLSL`) gives `vc_litBase`, `vc_litSpecular` and `vc_capLuminance`, the GPU
side of `LitShading` in VisualCoreShaderSource with the same zero-vector guards; `LightingParityTests` holds them within
2/255 on a 64 × 64 grid. It loads with the rest of `ShaderBundle.visualCoreIncludes`.

`vc/lamp.glsl` (guard `VC_LAMP_GLSL`, R03-G16-05) gives `vc_litLamp(colour, albedo, base, spec, core)`, the GPU twin
of `LitShading.lamp(colour:albedo:base:specular:core:)`: `colour * (albedo * base + vec3(core)) + spec`, the lit term
of a lamp-like part with an emissive core. `LampParityTests` holds it within 2/255 on a 64 × 64 grid.

`vc/level.glsl` (guard `VC_LEVEL_GLSL`, includes `vc/lighting.glsl`, R03-G17-05) gives
`vc_litLevelled(colour, luminance)`, the GPU twin of `LitShading.levelled(_:luminance:)`: the colour scaled to the given
relative luminance, with max(Y, 1e-5) in place of the twin's zero for Y ≤ 0. `LevelledParityTests` compares both on a
64 × 64 grid with a bound of 2/255. Contract:
[level.md](../../specs/r03-g17-05-glsl-lighting-and-post-processing-v/contracts/level.md).

The bundled `vc/ghosttrail.glsl` (`vc_ghostWeight`, R03-G20-05) is the GPU twin of `GhostTrail`: the weight, presence,
past share and band rule of an echo stack. `GhostTrailParityTests` compares both on a real frame. One power per weight.

## Procedural sky (feature 218, R02-F18)

`vc/sky.glsl` (`vc_sky(d, s, zenith, horizon, ground, dusk, night, sunColour, sunShape)`) computes the analytic sky colour
of a view direction under a sun, the same expression as `SkyModel.colour` in VisualCoreScenes (within 2 of 255 on the
simulators). `SkyRenderer(registry:)` draws it behind a scene with one far-plane triangle (`draw(inverseViewProjection:sun:parameters:)`,
depth test LEQUAL, no depth write), restores the state it changes and frees its program in `release()`. No image is used.
Rules: [docs/architecture/terrain-and-sky.md](../../docs/architecture/terrain-and-sky.md).

## Planar shadows (feature 213, R02-F13)

`PlanarShadowRenderer` draws a mesh's shadow on a plane with the projection of `ShadowProjector.matrix(light:onto:)`:
a coverage pass into a pooled `.rgba8` target, then one composite of a constant `darkness`, so every covered pixel
darkens once (no stencil buffer needed); GL state is restored and GPU objects are rebuilt after a context recreation.
It only portrays: decisions come from the CPU mask. Rules:
[docs/architecture/shadow-silhouettes.md](../../docs/architecture/shadow-silhouettes.md).

## Signed-distance shapes (feature 211, R02-F11)

Shader include `vc/sdfshape.glsl` (`vc_sdPlane`, `vc_sdRoundBox`, `vc_sdCapsule`, `vc_opUnion`, `vc_opIntersect`,
`vc_opSubtract`, `vc_opSmoothUnion`; includes `vc/sdf.glsl`) runs the functions that `SDFShape.glslFunction(name:)`
emits; the generated distance matches the CPU within 0/255 and the marched hit mask matches `SDFMarch` away from
silhouettes. Rules: [docs/architecture/sdf-proxies.md](../../docs/architecture/sdf-proxies.md).

## Colour accessibility (feature 210, R02-F10)

Shader includes `vc/spectral.glsl` (`vc_linearToOklab`, `vc_oklabToLinear`, `vc_hueRotate`, `vc_simulateCVD`) and
`vc/clue.glsl` (`vc_clueShape`, `vc_cluePattern`, `vc_clueCoverage`, `vc_clueOutline`) match the CPU references within
2/255. VisualCoreUI: `ClueBadge` draws a coded state's shape, pattern, outline and name at Dynamic Type sizes and speaks
its name; `AccessibilitySettingsSection` adds the colour-vision picker; `AccessibleColors.contrastRatio` uses
`PerceptualColor.contrastRatio`. Rules: [docs/architecture/color-accessibility.md](../../docs/architecture/color-accessibility.md).

## Instancing and beams (feature 209, R02-F09)

`InstancedMeshRenderer` draws up to 16,384 copies of one `Mesh` (`MeshInstance`: model matrix and colour) in one
instanced draw with the lighting and fog of `MeshRenderer`; translucent instances are ordered back to front by
`InstanceOrder.backToFront` (VisualCoreScenes) and blended premultiplied with depth writes off. `BeamRenderer` draws
up to 65,536 `BeamInstance`s (two end points, width, premultiplied colour) as eye-facing strips in one instanced draw;
the fragment falloff is `BeamProfile.coverage` (exp(−4 r²) inside the beam, 0 outside), a zero-length or end-on beam
is a round point, `.premultiplied` sorts back to front and `.additive` does not, and the caller's blend, depth and cull
state is restored. Both refuse too many, non-finite or (beams) non-positive widths with `InstancingError` before any GL
call, and rebuild after a context recreation.

## Resource ownership and pipelines (feature 204, R02-F04)

The ownership rules are unchanged: every GPU handle carries its context generation, stale handles are refused and
counted, everything is released in a fixed order and session close reports zero live resources. The program cache
still holds at most 64 programs, but eviction no longer deletes a program a scene may still hold: the evicted program
is retired and stays valid until its holder calls `release(_:)` or the context ends (`ResourceRegistry.evictionCount`,
`retiredProgramCount`). `RenderState` (VisualCoreShaderSource) describes a draw's blend mode, depth test and write,
face culling and colour mask, with the presets `opaque`, `alphaBlended`, `additive` and `opaque3D`; `Pipeline` pairs a
program with a `RenderState`, and `GLState.apply(_:resources:)` sets all of it at once and refuses (and counts) a
released or stale program. `makeRenderTarget(...depth: true...)` and `acquireTarget(...depth: true)` give offscreen
targets a 24-bit depth renderbuffer (`RenderTarget.depthRenderbuffer`), counted, pooled and released with the target.

## Part mesh drawing (R03-G03-04)

`PartMeshDrawing<Key>` (iOS) draws a scene of keyed closed meshes through one owned `DepthMeshPass`: `update(_:)`
takes the parts in draw order without a GL call; `sync(_:)` builds a `MeshRenderer` only for a part that is new or
whose mesh changed (`partBuilds`) and retires replaced or vanished renderers (more than `retiredLimit`, 16, release
everything at the next sync, so long sessions stay bounded); `draw(colors:view:projection:fog:context:)` syncs, then draws every part depth-tested in order with its colour.
`release()` is idempotent and forgets only an ended context generation; `markNeedsSync()` and the test seam
`failAfterBuildsForTesting` (`PartMeshInjectedFailure`) cover memory warnings and build failures. Ripple Clockwork's
unlit geometry drawing and Prism Symphony's drawing use it. Contract:
[scene.md](../../specs/r03-g03-04-procedural-geometry-scene-compiler/contracts/scene.md).

## Lit part drawing and the hue include (R03-G03-05)

`LitPartDrawing<Key>` (iOS) draws keyed `LitPart`s, each with a mesh and a program class, through one program per
class built from `LitProgramSource`: `update(_:)` takes the parts without a GL call, `sync(_:)` rebuilds only a new or
changed part (`partBuilds`) and builds each program once (`programBuilds`), `draw(context:order:uniforms:)` draws the
classes in the given order and hands each part's program to the uniforms closure, and `release()`, `markNeedsSync()`
and `failAfterBuildsForTesting` cover lifecycle and failure the same way as `PartMeshDrawing`. The bundled
`vc/hue.glsl` (`vc_hueWheel`) matches `HueWheel` within 1/255 on both runtimes (`HueParityTests`). Prism Symphony's
lit drawing uses both. Contract:
[look.md](../../specs/r03-g03-05-glsl-lighting-and-post-processing-v/contracts/look.md).

`LitPartDrawing.translucentClasses` (R03-G17-05, default empty) names the program classes drawn translucent:
premultiplied alpha, depth test on, depth writes off, back faces culled, in the caller's class and part order. The
fragment writes its encoded colour times its opacity, and the opacity. Nothing is sorted here: the caller orders its
parts with `SphereFraming.farToNear(_:eye:)` (VisualCoreScenes) when the eye or the parts change, which rebuilds
nothing. With an empty set the GL calls are those from before (`LitPartTranslucentTests`). Contract:
[translucent.md](../../specs/r03-g17-05-glsl-lighting-and-post-processing-v/contracts/translucent.md).

The bundled `vc/wave.glsl` (`vc_travellingGain`, R03-G04-05) matches `TravellingWave.gain` within 1/255 on both
runtimes (`WaveParityTests`); Harmonic Archipelago's membranes shimmer with it. Contract:
[look.md](../../specs/r03-g04-05-glsl-lighting-and-post-processing-v/contracts/look.md).

The bundled `vc/radial.glsl` (`vc_radialGradient`, R03-G05-05) matches `RadialGradient.color(at:)` within 2/255 on
both runtimes (`RadialParityTests`); Color Alchemy Spires draws its backdrop with it. Contract:
[look.md](../../specs/r03-g05-05-glsl-lighting-and-post-processing-v/contracts/look.md).

The bundled `vc/code.glsl` (`vc_vertexCode(uvx, scale)`, R03-G06-05) decodes the per-vertex part code of
`VertexCode.coded(_:runs:scale:)` and equals `VertexCode.code(uvx:scale:)` exactly on both runtimes
(`VertexCodeParityTests`). Contract:
[look.md](../../specs/r03-g06-05-glsl-lighting-and-post-processing-v/contracts/look.md).

`RadialBackdropFrame` (R03-G06-05 convergence) gives the radial backdrop's `u_centre` (a world point projected into
framebuffer pixels, origin bottom left; the frame's centre when the point is at or behind the eye) and
`u_halfDiagonal`, formerly private to Color Alchemy Spires and Gradient Locksmith. Its `vertexSource` is the
backdrop's shared vertex stage (`a_position` of `Mesh.screenQuad` passed through, no varyings), and
`ShaderProgram.setIfPresent(_:floats:)` uploads a float array uniform (`glUniform1fv`) when the program declares it.
Its siblings `setIfPresent(_:vec2Floats:)` and `setIfPresent(_:vec4Floats:)` (R03-G16-05, formerly Color Vaults'
game-local `setVectors`) upload `vec2` and `vec4` array uniforms with one `glUniform2fv` or `glUniform4fv`, clamped to
the active size and skipped when absent, mistyped or shorter than one element (`ShaderProgramVectorArrayTests`).
`setFrame(_:centre:halfDiagonal:)` and `setGradient(_:_:inner:outer:shape:)` write the backdrop's uniforms, and
`vc/radial.glsl`'s `vc_radialBackdropQ` gives its q. The bundled `vc/glass.glsl` (`vc_glassTint`, `vc_glassColour`)
is the lit glass of both games, equal to `GlassShading` within 2/255 (`GlassParityGPUTests`).
`LitProgramSource.expanded(vertex:fragment:vertexName:fragmentName:)` builds a lit program source with the
fragment's VisualCore includes expanded (`expandIncludes(_:named:)`), keeping the raw text when expansion fails.
`LitProgramSource.table(programs:vertex:vertexName:fragment:fragmentName:backdrop:)` builds a game's whole program
table at once, one source per part class and, given a `LitBackdropProgram` (the backdrop's class, stages and names),
the backdrop's as well; Standing Wave Garden and Color Vaults use it.

Lit drawings share four more pieces since R03-G05-05. `LitProgramUniforms` holds the lit vertex stage, the six light
uniform declarations (`lightDeclarations`), the uniform names and the writers `setLight(_:_:)` and
`setCamera(_:mvp:eye:)`; `frame(_:width:height:)` returns a `LitCameraFrame` (view-projection, its floats and the eye).
`LitDrawingLifecycle` is the setup, render, teardown and unlit-fallback order of a `LitPartDrawing` drawing (reasons
"setup: forced failure (test seam)" and "lit: …"; memory warnings start at setup and stop at teardown). In
VisualCoreEffects, `EffectScene.glowGraph(_:reduceFlashing:)`, `glowWrapped(content:glow:reduceFlashing:)` and
`applyGlow(_:reduceFlashing:)` wire a look's `GlowSetting` (the scene's own limiter stays off), and an `EffectScene`
releases its renderer and scene target on a memory warning (`releaseTargets()`, `holdsTargets`). For tests,
`ParityRun.draw` draws parity scenes on one host and hands each `ParityFrame` (with its `issues`) to an inspector, and
`StillProbe` records a still's PNG SHA-256 line, counts lit pixels and checks `LitPartDrawing.expectedBuilds`
(`LitRebuildExpectation`); `RenderHost.destroyCountingLeaks()` returns the leak count. Color Alchemy Spires, Harmonic
Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix adopt them where their behaviour is identical.

The bundled `vc/fit.glsl` (`vc_fitLuminance`, R03-G04-05) is the GPU twin of `LitShading.fitted`, the
luminance-preserving fit of a linear colour (parity 0/255, `FitParityTests`). It is a file of its own so that the
expanded sources of shaders including `vc/lighting.glsl` stay byte-identical; Harmonic Archipelago uses it.

`SurfaceClueUniforms` (R03-G04-07) is the one writer of the four per-part surface-clue uniforms (`u_clueOn`,
`u_clueShape`, `u_cluePattern`, `u_clueCell`): `write(_:shape:pattern:cell:)` writes on, shape, pattern and cell for
a shape and a finite cell above 0, and 0, 0, 0, 0 otherwise. Harmonic Helix's and Ripple Clockwork's `setClue`
delegate to it with their frames unchanged, and Harmonic Archipelago's lit drawing writes every part draw through it.

`HueClueUniforms` (R03-G05-07) is the one writer of the six hue-clue uniforms (`u_clues`, `u_clueCell`, `u_clueAA`,
`u_clueDark`, `u_clueShape`, `u_cluePattern`) that pair with the per-fragment glyph of `vc/hueclue.glsl`:
`write(_:on:cell:antialias:darkening:root:)` writes all six in that order through `setIfPresent`, the switch 1 only
for `on` with a finite cell above 0, and a root clue's shape and pattern raw values or −1. Prism Symphony's `setClue`
delegates to it with its frames unchanged, and Color Alchemy Spires' clue programs write every clue draw through it.

**Spare renderers** (R04-F05, 2026-12-27): when only the program class of a part changes, as with a highlight or marks,
`LitPartDrawing` keeps the replaced renderer as the key's spare and draws it again when the class returns, so the way
back builds nothing. The bound is one renderer per class that a key has had with its present mesh. A changed mesh or a
vanished key retires the spares with the renderer, and `release()` frees them all. Release the drawing before any other
holder of the same programs. `LitPartReuseTests` holds the counts.

**Stage table** (R04-F05): `LitProgramSource.table(stages:backdrop:)` makes the program table from `LitProgramStage`
values, each with its own vertex and fragment stage and a `DefineSet`. At most `classLimit` (64) classes, each once;
`LitProgramTableError` names a repeated class, too many classes or the stage that did not expand. Two includes are
expanded per class. `LitProgramStageTests` holds texts and errors.

**Round 4 includes** (R04-F05): `vc/disperse.glsl` (`vc_dispersedRay`, `vc_dispersedRays`: one refraction per colour
channel), `vc/contour.glsl` (`vc_contour`: an even line that fades to one tone below a pixel), `vc/motion.glsl`
(`vc_motionMove`, `vc_motionTwist` and a `…Normal` of each: a move and a twist of a vertex and its normal) and `vc/peak.glsl` (`vc_capPeak`). The shader clamps where the CPU twin throws.
`Round4ShaderParityTests` compares each with its twin, at most 2/255 apart. The twins and ranges stand in the README of
VisualCore, section "Round 4 shading".

**Piece scene for tests** (R04-F05): `LitPieceScene` draws keyed pieces through one camera and their own vertex stages.
It exists only with `DEBUG` or `VISUALCORE_AUTOMATION`; no app draws through it. Contract of all of these:
[shaders.md](../../specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md).

## Premium purchase (feature 194, UA-F08)

`PurchaseController(client:)` makes no store call until `start()`, which reads the price on its own, reads the
current entitlements and then follows the store's updates; the state is `EntitlementState` from
`EntitlementPolicy.state(from:previous:)` (in `VisualCoreExperience`), always recomputed from the full set of
`VerifiedTransaction` values. `buy()` and `restore()` are refused while one is running. `LiveStoreClient` uses only
StoreKit 2; `PurchaseOutcome` is `success`, `pending` or `cancelled`, and a failure throws
`StoreClientError.failed(PurchaseFailure)`. `FakeStoreClient` (only under `DEBUG || VISUALCORE_AUTOMATION`) answers
a scripted `PurchaseScript` (`success`, `pending`, `cancel`, `fail`, `hold`), can be made unavailable or hold its
entitlement reads, `emit(_:)`s updates and `approvePending()`s a pending purchase. `ExperienceOpenRequest` carries
`tier` and `entitled`; `ExperienceSession.open` refuses a premium request without the entitlement with
`.refused(.notEntitled)` (`SessionRefusal`) before anything is built.

## Scene input bridge (R03-G02-06)

VisualCoreUI's `SceneInputBridge.swift` (iOS) carries the UIKit side of a scene's input: `ScenePointerIDs` (the
smallest free pointer id per touch, stable for the touch's life), `SceneKeyCommands` (UIKit key commands from a
`SceneKeyBinding` table and back), `SceneAccessibility.grownFrame(_:minimum:)` and `grownFrame(_:minimum:within:)`, and
`SceneTextSize` (the `HUDScale` step and minimum touch target of a content size category; VisualCoreUI therefore
depends on VisualCoreExperience).

`SceneInputHost.swift` (iOS, R03-G05-06, 2026-12-05) is the plumbing an input view of a scene owns: touches become
`PointerEvent`s with `ScenePointerIDs` ids and the touches' timestamps; `start(onFocus:onResign:)` and `stop()` own the
accessibility-focus and resign-active observers (a resign while a touch is down cancels the gesture);
`refresh(model:showsResetView:in:trailing:perform:)` applies a `[SceneElement]` model to the view (the same elements
updated in place while ids, kinds and actions are unchanged, otherwise new elements and a layout-changed post) with
the custom actions and the container's "Reset view"; `staticTextElements(for:in:)` builds static text elements. Each
game's view keeps its commands, texts and element model. The four earlier input views and Color Alchemy Spires use it
(VisualCoreUI therefore also depends on VisualCoreMath).

`SceneInteractionView.swift` (iOS, R03-G06-06, 2026-12-05) is the whole input view of a scene, generic over a game's
`SceneInteractionDriving` driver (its gesture flow, quiet test `isQuiet(_:before:)`, camera, `reframe` on a new
aspect, key bindings and titles and the reset-view command). It owns a `SceneInputHost`, routes touches, keys and
accessibility actions to the driver, keeps the snapshot, state and tick (`replaceDriver`, `setScene(snapshot:state:
tick:)`, `apply`) and builds the projected accessibility elements (`projectedElements`). Prism Symphony, Harmonic
Archipelago, Color Alchemy Spires and Gradient Locksmith use it; each keeps its own driver, texts and element model.
`HighlightUniforms.swift` writes `u_highlight` and `u_highlightCode` (`set(_:strength:code:)`, `wholePart` −1), and
`GLSL/vc/highlight.glsl` holds `vc_highlightCovered(strength, wantCode, code)`, the twin of
`SelectionHighlight.covered`. Since R03-G07-06 `set(_:strength:codes:)` also writes `u_highlightCodeHigh` and
`vc_highlightCoveredRange(strength, low, high, code)` covers a code range (the twin of
`SelectionHighlight.covered(strength:low:high:code:)`); `vc_highlightCovered` is unchanged. In VisualCoreUI,
`TwistSelectionOutput` and `TwistSelectionState` give every select-then-twist driver a default
`isQuiet(_:before:)`; the five twist-control input views use it.

In the R03-G06-06 convergence `SceneInteractionView` gained `trailingElements()` (read-only elements after the
controls) and an optional select-on-focus rule (`selectsOnFocus`, with three defaulted driver hooks), and Harmonic
Helix and Ripple Clockwork moved onto it, so all six round-three input views share one body. `LitPartRenderScene`
(VisualCoreRendering, with `LitLifecycleControl`) supplies a lit drawing's test switches, build counters and setup,
resize, render and teardown forwarding over a `LitDrawingLifecycle`, and `GlowLitScene` (VisualCoreEffects) its
`litDrawing(of:)` and `apply(_:reduceFlashing:to:)`; five games adopt them (Harmonic Helix also takes
`LitPartDrawing`), and Ripple Clockwork keeps its own lifecycle because a sheet build failure must not drop its other
parts to the unlit fallback. For tests only: `SceneAccessibilityProbe`, `mountForTesting(viewport:)`,
`deliveredTime(now:)` (VisualCoreUI) and `StillProbe.publish(_:probe:id:folder:)`.

In convergence round 2 `CodedPartCache<Key>` (VisualCoreRendering) took over the coded-part reuse of the lit drawings
(an entry is coded again only when its source mesh changed; the `codings` counter and the "codes:" refusal reason),
adopted by Gradient Locksmith and Color Alchemy Spires with every still and coding count unchanged. For tests only:
`FaultChecks.doubleTapDuringDrag` with `tapDuringHeldEvents`, `doubleTapAfterEvents`, `pureActions` and
`pointerActions` (F015, five games), `SceneInteractionView.layOutForwarding(to:size:map:actions:)`, and on
`SceneAccessibilityProbe` the frame checks (`frame(_:holds:tolerance:)`, `frame(_:meetsTouchTarget:tolerance:)`,
`frameDeviation(_:from:)`), `actionNames(of:)`, `perform(_:on:)` and the element–entry–pure parity runner
`driveAccessibility` with `AccessibilityStepTrace`.

Convergence round 3 added, for tests only: `SceneAccessibilityProbe.elementFailures` (per-control label, value,
traits, action names and frame checks), `checkCameraDrag` with `CameraDragStyle` and `CameraDragResult` (a camera drag
gives no action, Reset view appears and restores the authored view), `checkOrbitDrag` (the orbit-only drag of Harmonic
Helix and Ripple Clockwork), `SceneAccessibilitySummary` (status plus element labels and values, element names, object
elements in id order) and `FaultChecks.accessibilityTurn` with
`incrementAndActivate` (F011, all five round-three games).

**Slot strip** (`VisualCoreUI`, iOS, R03-G19-06, 2026-12-27): `PuzzleSlotStrip(slots:identifier:isOutlined:action:)`
shows the 2 to 8 slots of a loop as buttons of at least 44 by 44 points. The cells of its `PuzzleSlotGrid` touch, so
eight need 352 of the 366 points that `PuzzlePanelScaffold` leaves on a 390-point window; a narrower panel gets rows of
nearly equal length, accessibility text sizes one column. A `PuzzleSlot` carries the game's texts, a filled bar when it
is set, a triangle when it acts next, a frame (and the "selected" trait) when it is chosen, and optional decorative
symbols. `PuzzleTimeStrip` adds a name and the buttons "Earlier" and "Later" below the slots, for loops that run along a
time axis; it calls `moveTick` with −1 or 1. First user: Pendulum Timeglass. Contract:
[shared.md](../../specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md).
