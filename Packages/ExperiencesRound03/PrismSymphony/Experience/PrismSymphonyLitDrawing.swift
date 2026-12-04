// PrismSymphonyLitDrawing — feature R03-G03-05 T-R03G0305-021 (agent F) (FR-R03G0305-001, 003, 004, 005, 007, 010,
// 011; research D3, D4, D6, D7, D8; plan §Context lifecycle; contracts/look.md). Draws one `PrismSceneSnapshot` lit
// through the shared keyed lit part drawing `LitPartDrawing<PrismPartKey>` of VisualCoreRendering: one
// `ShaderMeshRenderer` per part with its class's program (`PrismSymphonyShaders`, `PS_CLASS` 0 voice, 1 prism, 2 ring,
// 3 link), into the shared drawing's owned colour and depth target cleared black, opaque, depth test LESS, in the class
// order link, prism, ring, voice, then blitted to `context.framebuffer`. The camera is the given one, or
// `PrismSymphonySceneCompiler.camera` of the snapshot when none is given. `effectScene(...)` and
// `PrismSymphonyPresentation.scene(...)` wrap the drawing in the shared `EffectScene` with the tier's glow graph.
//
// Colour and state (FR-R03G0305-003, 004, 010): the voice parts are drawn with the meshes of
// `PrismHueColoring.voices(level:settings:snapshot:crossOver:)` (uv.x = fractional hue step ÷ 12); the ring states
// are `PrismRingStates(level:settings:wheel:)` of the core's judgement, written per ring draw as `u_sounded` and
// `u_chord` (ring part index = junction index); the beat (`setBeat(_:)`, reduced mod the look's period; Reduce Motion
// is the caller's beat 0) is `u_beat`. Drawing reads the level and settings only; it never changes a Core value.
// When the colouring throws (or leaves a voice out), each affected voice is drawn lit at the constant uv.x =
// h(v, 0) ÷ 12 of its source hue and `coloringReason` records why (spec Edge Cases, analysis F1); every other part
// still draws lit.
//
// GPU ownership is the shared drawing's (research D3): renderers belong to the context generation that made them,
// are built lazily on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from
// `setup` to `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class)
// and the retire limit is the shared one. `update(snapshot:level:settings:)` recolours the voices and hands every part
// to the shared drawing, which rebuilds only the parts whose mesh or class changed: a setting change rebuilds the
// changed prism and the voices whose hues changed; a ring that starts to sound changes uniforms only.
// `setLook(_:)` changes uniforms only, unless the cross-over length changes (the voices are then recoloured).
//
// Fallback (fail closed, FR-R03G0305-011): a renderer build that throws (program expansion, compile or link; a
// buffer), a draw that throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands
// drawing to an owned `PrismSymphonyGeometryDrawing` (the R03-G03-04 unlit drawing) set up on the same context, in the
// same frame; if that fails too it draws only the black clear. `render` does not throw in practice. A new context
// (`setup`) drops the fallback and tries the lit path again.
//
// The selection highlight — feature R03-G03-06 T-R03G0306-021 (agent E) (FR-R03G0306-006; spec clarifications 3
// and 5; research D5; contracts/interaction.md): `setHighlight(_:gain:)` stores the selection and its gain; every part
// draw writes `u_highlight` (`PrismSymphonyShaders.setHighlight`): the gain on part (.prism, p) for `.prism(p)` (one
// part holds every occurrence and bridge of the prism) or part (.ring, j) for `.ring(j)`, 0 on every other part, since
// all parts of a class share one program. A uniform only: no renderer or program is rebuilt, `partBuilds` does not
// change and no GL call is made when it is set; with no selection every draw writes 0, which leaves the R03-G03-05
// picture bit-identical. While falling back to the unlit drawing no highlight is drawn (clarification 5); the
// selection is kept and draws again after a new `setup` brings the lit path back.
//
// Clues and comfort — feature R03-G03-07 T-R03G0307-018 (agent G) (US4, US5; spec clarifications 1 and 2; research
// D5, D9; contracts/guide.md §iOS (Prism)):
// - `setClues(_:roots:)` stores the clue switch and the ring roots (`PrismClueSet`'s root clue by junction index).
//   Every part draw writes the clue uniforms (`PrismSymphonyShaders.setClue`): voices `u_clues` = the switch with no
//   root (the clue is derived per fragment from uv.x · 12), rings the switch with their root or none (−1), prisms
//   and links `u_clues` 0. A uniform only: nothing is rebuilt. Off (the default) leaves the R03-G03-06 picture bit
//   for bit. The unlit fallback draws no clue; the panel's note says so (research D3).
// - `setComfort(_:)` stores the guide comfort; the drawn beat is the reduced beat passed through
//   `PrismComfortMapping.beat`, so under Reduce Motion `u_beat` is 0 whatever `setBeat(_:)` was given. nil (the
//   default) draws the reduced beat unchanged.
// - `setCelebration(factor:)` stores the solve celebration glow (`GuideCelebration.glowFactor(t:reduced:)`); voice
//   and ring draws scale their emissive core `u_core` by it. 1 (the default) writes nothing extra.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreExperience
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// Draws a Prism Symphony scene snapshot lit by a `PrismLook` through the shared OpenGL ES path with depth testing,
/// with the voices in their hue-wheel colours, the chord rings in their judged state and the beat's wave and rhythm,
/// on the main thread; falls back to the unlit drawing when a program cannot be built.
///
/// Cost per frame: one draw per part, a clear and a blit. Rebuilds are lazy and limited to changed parts; a look,
/// beat or ring-state change sets uniforms only. Deterministic: the same snapshot, level, settings, look, beat, camera,
/// size and context give the same pixels; nothing reads time or randomness.
@MainActor
public final class PrismSymphonyLitDrawing: RenderScene {
    /// The failure injected by the test seams.
    struct InjectedFailure: Error, CustomStringConvertible {
        let description: String
    }

    /// Why the unlit drawing draws instead of the lit one; nil while the lit path draws. Set when a part program (or
    /// another lit GPU object) cannot be built, a lit draw throws or the setup seam is on; cleared by the next `setup`
    /// (a new context).
    public private(set) var fallbackReason: String?

    /// Why at least one voice is drawn at its constant source hue h(v, 0) instead of its hue colouring; nil while
    /// every voice is coloured. Set by the colouring of the current snapshot and settings.
    public private(set) var coloringReason: String?

    /// The camera of every frame; nil frames the snapshot with `PrismSymphonySceneCompiler.camera` (the stills'
    /// camera). The unlit fallback always uses `PrismSymphonySceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms the next frame uses.
    public private(set) var look: PrismLook

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The number of lit part renderers currently built (0 … the snapshot's part count); 0 after `releaseGPU()`,
    /// `teardown` or a fallback and before the first frame. Cost: O(1).
    public var gpuParts: Int { parts.gpuParts }

    /// Test seam (internal): when true, `setup` starts the unlit fallback as if a program had failed.
    var failSetupForTesting: Bool = false
    /// Test seam (internal): when set, building the part renderer after this many part builds in total throws, so the
    /// drawing takes the fallback path (forwarded to the shared drawing).
    var failAfterBuildsForTesting: Int? {
        get { parts.failAfterBuildsForTesting }
        set { parts.failAfterBuildsForTesting = newValue }
    }
    /// Lit part renderers built since creation (internal; lets the tests prove that an update rebuilds only changed
    /// parts).
    var partBuilds: Int { parts.partBuilds }
    /// Program requests that found no live program of their class since the last release (internal): at most one per
    /// class (4) between two releases.
    var programBuilds: Int { parts.programBuilds }
    /// The superseded renderers held until the next release (internal; tests check the limit).
    var retiredCount: Int { parts.retiredCount }
    /// The owned unlit drawing while falling back (internal; tests).
    private(set) var fallback: PrismSymphonyGeometryDrawing?
    /// The ring states of the current level and settings (internal; tests).
    private(set) var ringStates: PrismRingStates
    /// The voice meshes handed to the shared drawing, by voice index (internal; tests).
    private(set) var voiceMeshes: [Int: Mesh] = [:]
    /// The highlighted selection (internal; tests): its prism or ring part draws the highlight; nil for none. Set by
    /// `setHighlight(_:gain:)`.
    private(set) var highlighted: PrismSelection?
    /// The highlight gain of the highlighted part (internal; tests), 0 … 1 (0 while nothing is highlighted).
    private(set) var highlightGain: Double = 0
    /// Whether voice and ring parts draw their clues (internal; tests); set by `setClues(_:roots:)`.
    private(set) var cluesOn: Bool = false
    /// The root clue of each fixed-root ring by junction index (internal; tests); set by `setClues(_:roots:)`.
    private(set) var clueRoots: [Int: HueGlyphClue] = [:]
    /// The guide comfort that filters the beat (internal; tests); nil draws the beat unfiltered. Set by
    /// `setComfort(_:)`.
    private(set) var comfort: GuideComfort?
    /// The solve celebration glow factor of every voice and ring part (internal; tests), 1 … 2 (1 while nothing is
    /// celebrated); set by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1

    private var snapshot: PrismSceneSnapshot
    private var level: PrismSymphonyLevel
    private var settings: PrismSettings
    private var roles: [PrismPartKey: SIMD3<Double>] = [:]
    private let parts: LitPartDrawing<PrismPartKey>
    private var memoryWarningToken: (any NSObjectProtocol)?
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A lit drawing of `snapshot` (compiled from `level` at `settings`) with `look`; `reduceFlashing` is recorded for
    /// the presentation. The voices are coloured and the ring states derived now; no GPU work happens before the
    /// host's `setup` and first frame. Cost: O(voice vertices + junctions).
    public init(snapshot: PrismSceneSnapshot, level: PrismSymphonyLevel, settings: PrismSettings, look: PrismLook,
                reduceFlashing: Bool = false) {
        self.snapshot = snapshot
        self.level = level
        self.settings = settings
        self.look = look
        self.reduceFlashing = reduceFlashing
        self.ringStates = PrismRingStates(level: level, settings: settings, wheel: PrismLook.wheel)
        self.parts = LitPartDrawing<PrismPartKey>(label: "prism-symphony-lit") { classIndex in
            PrismSymphonyShaders.programSource(classIndex: classIndex)
        }
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand()
    }

    /// Replaces the snapshot (compiled from `level` at `settings`): recolours the voices, derives the ring states and
    /// hands the parts to the shared drawing; the next frame rebuilds only the parts whose mesh changed (retiring parts
    /// that no longer exist). No GL call is made here. Cost: O(voice vertices + junctions) now; the next frame compares
    /// each mesh with the uploaded one (O(vertices)).
    public func update(snapshot: PrismSceneSnapshot, level: PrismSymphonyLevel, settings: PrismSettings) {
        self.snapshot = snapshot
        self.level = level
        self.settings = settings
        ringStates = PrismRingStates(level: level, settings: settings, wheel: PrismLook.wheel)
        hand()
        fallback?.update(snapshot)
    }

    /// Replaces the look; the next frame sets its uniforms. Nothing is rebuilt (tier switches are uniforms), except
    /// that a different cross-over length recolours the voices (only voices whose uvs change are rebuilt).
    /// Cost: O(1), or O(voice vertices) when the cross-over changes.
    public func setLook(_ look: PrismLook) {
        let recolour: Bool = look.crossOver != self.look.crossOver
        self.look = look
        if recolour { hand() }
    }

    /// Sets the beat of the next frame (research D8): the caller's frame index modulo the beat period, or 0 under
    /// Reduce Motion; any integer is reduced mod `look.beatPeriod` when drawn. A uniform only: nothing is rebuilt and
    /// no GL call is made here. Cost: O(1). Deterministic.
    public func setBeat(_ beat: Int) {
        self.beat = beat
    }

    /// Highlights the selected prism (every occurrence and bridge: part (.prism, p)) or chord ring (part (.ring, j))
    /// with gain `gain` from the next frame on (spec clarification 3; research D5:
    /// `PrismSymphonyInputSettings.highlightGain`). A uniform only: nothing is rebuilt and no GL call is made here;
    /// while the drawing falls back to the unlit picture no highlight is drawn (clarification 5).
    ///
    /// Range: `gain` is clamped to 0 … 1; a non-finite or non-positive gain, or `selection` nil, highlights nothing
    /// (the R03-G03-05 picture). An index that no part carries highlights nothing. Cost: O(1). Deterministic.
    public func setHighlight(_ selection: PrismSelection?, gain: Double) {
        guard let selection, gain.isFinite, gain > 0 else {
            highlighted = nil
            highlightGain = 0
            return
        }
        highlighted = selection
        highlightGain = min(gain, 1)
    }

    /// The `u_highlight` value of a draw of part (`kind`, `index`): `highlightGain` for the prism part of a selected
    /// prism or the ring part of a selected ring, 0 otherwise (internal; tests). Cost: O(1). Deterministic.
    func highlight(kind: PrismPartKind, index: Int) -> Double {
        Self.highlight(highlighted, gain: highlightGain, key: PrismPartKey(kind: kind, index: index))
    }

    /// The highlight of part `key` under `selection` and `gain` (the draw closure's copy of `highlight(kind:index:)`).
    nonisolated static func highlight(_ selection: PrismSelection?, gain: Double, key: PrismPartKey) -> Double {
        switch (selection, key.kind) {
        case (.prism(let p)?, .prism) where p == key.index: return gain
        case (.ring(let j)?, .ring) where j == key.index: return gain
        default: return 0
        }
    }

    /// Turns the colour-independent clues on or off from the next frame on (R03-G03-07; research D5): each voice
    /// segment draws the clue of its hue step (`HueGlyphClue`, derived per fragment), each ring whose junction index
    /// is a key of `roots` draws that root clue (crosshatched, `PrismClueSet`), and prisms, links and rings without
    /// a root draw none. A uniform only: nothing is rebuilt and no GL call is made here; while the drawing falls back
    /// to the unlit picture no clue is drawn.
    ///
    /// Range: any `roots`; a key that no ring part carries is ignored. `on` false draws no clue on any part and gives
    /// the R03-G03-06 picture bit for bit. Cost: O(roots) to store. Deterministic.
    public func setClues(_ on: Bool, roots: [Int: HueGlyphClue]) {
        cluesOn = on
        clueRoots = roots
    }

    /// Sets the guide comfort whose Reduce Motion holds the beat (R03-G03-07; research D9): from the next frame on the
    /// drawn beat is `PrismComfortMapping.beat` of the reduced beat, 0 under Reduce Motion, so two frames are
    /// bit-identical whatever beat is set. A uniform only: nothing is rebuilt and no GL call is made here.
    ///
    /// Range: nil draws the reduced beat unchanged (the R03-G03-05 behaviour). Cost: O(1). Deterministic.
    public func setComfort(_ comfort: GuideComfort?) {
        self.comfort = comfort
    }

    /// Sets the solve celebration glow of every voice and ring part from the next frame on: each draws its core gain
    /// `core · factor` (`PrismSymphonyShaders.setCelebration`); `GuideCelebration.glowFactor(t:reduced:)` supplies the
    /// factor frame by frame, so under Reduce Flashing the curve ends at 1.25. A uniform only: nothing is rebuilt.
    ///
    /// Range: a non-finite factor gives 1; others are clamped to 1 … 2. Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = factor.isFinite ? min(max(factor, 1), 2) : 1
    }

    /// The beat a frame writes as `u_beat` (internal; tests): `beat` reduced into 0 … `look.beatPeriod` − 1, then
    /// filtered by `PrismComfortMapping.beat` while a comfort is set; a filtered value that is not a finite beat of
    /// the period gives 0. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        let reduced: Int = PrismSymphonyShaders.reducedBeat(beat, period: look.beatPeriod)
        guard let comfort else { return reduced }
        let filtered: Double = PrismComfortMapping.beat(Double(reduced), comfort: comfort)
        guard filtered.isFinite, filtered >= 0, filtered < Double(max(look.beatPeriod, 1)) else { return 0 }
        return Int(filtered)
    }

    /// The clue of a part draw (internal; tests): whether `u_clues` is 1 and the ring root, see `clue(on:roots:key:)`.
    /// Cost: O(1). Deterministic.
    func clue(kind: PrismPartKind, index: Int) -> (on: Bool, root: HueGlyphClue?) {
        Self.clue(on: cluesOn, roots: clueRoots, key: PrismPartKey(kind: kind, index: index))
    }

    /// The clue of part `key` (the draw closure's copy of `clue(kind:index:)`): a voice draws the switch with no root
    /// (derived per fragment), a ring the switch with `roots[index]` (nil: none), a prism or link no clue.
    nonisolated static func clue(on: Bool, roots: [Int: HueGlyphClue],
                                 key: PrismPartKey) -> (on: Bool, root: HueGlyphClue?) {
        switch key.kind {
        case .voice: return (on, nil)
        case .ring: return (on, on ? roots[key.index] : nil)
        default: return (false, nil)
        }
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene. Nothing is rebuilt. Cost: O(1).
    public func setReduceFlashing(_ reduceFlashing: Bool) {
        self.reduceFlashing = reduceFlashing
    }

    /// Releases every GPU object the drawing holds (part and retired renderers, the owned target, and the fallback's
    /// objects); the next frame rebuilds them from the CPU state. Objects of an ended context generation are only
    /// forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The lit drawing of `snapshot` (compiled from `level` at `settings`) and `look` wrapped in the shared
    /// `EffectScene` with the look's glow graph (`PrismSymphonyPresentation.graph(look:reduceFlashing:)`, the
    /// pass-through graph when the look has no glow); `bypassEffects` is set when the look has no glow; the scene's own
    /// limiter stays off (the graph carries it). The drawing is the scene's `content`. Cost: O(voice vertices); GPU
    /// work starts at the host's `setup`.
    public static func effectScene(snapshot: PrismSceneSnapshot, level: PrismSymphonyLevel, settings: PrismSettings,
                                   look: PrismLook, reduceFlashing: Bool) -> EffectScene {
        let lit: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: level,
                                                                   settings: settings, look: look,
                                                                   reduceFlashing: reduceFlashing)
        let effect: EffectScene = EffectScene(content: lit,
                                              graph: PrismSymphonyPresentation.graph(look: look,
                                                                                     reduceFlashing: reduceFlashing))
        effect.bypassEffects = look.glow == nil
        // The look's glow graph carries the flash limiter under Reduce Flashing, so the scene's own stays off.
        effect.reduceFlashing = false
        return effect
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: PrismPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: PrismPartKey(kind: kind, index: index))
    }

    // MARK: RenderScene

    /// Drops an earlier fallback (a new context is a new attempt), asks the shared drawing to sync on the next frame
    /// and observes the memory warning; with the setup seam on it starts the fallback. The renderers are built on the
    /// first frame. Never throws in practice.
    public func setup(_ context: RenderContext) throws {
        if let fallback {
            fallback.teardown(context)
            self.fallback = nil
        }
        fallbackReason = nil
        parts.markNeedsSync()
        observeMemoryWarnings()
        if failSetupForTesting {
            startFallback("setup: forced failure (test seam)", context: context)
        }
    }

    /// Nothing depends on the size: the aspect is read every frame and the owned target follows the context's size.
    public func resize(_ context: RenderContext) {
        fallback?.resize(context)
    }

    /// Draws the snapshot lit into `context.framebuffer`: the black clear, then link, prism, ring and voice parts with
    /// depth testing, then the colour blit. While falling back, or when a build or draw fails now, the unlit drawing
    /// draws instead. Never throws in practice.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        if let fallback {
            try fallback.render(context, frame: frame)
            return
        }
        guard context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            try parts.sync(context.resources)
            try drawLit(context)
        } catch {
            GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                       height: context.pixelHeight)
            startFallback("lit: \(error)", context: context)
            if let fallback {
                try fallback.render(context, frame: frame)
            } else {
                try clearScene.render(context, frame: frame)
            }
        }
    }

    /// Releases every GPU object with the context current, tears the fallback down and stops observing the memory
    /// warning.
    public func teardown(_ context: RenderContext) {
        parts.release()
        fallback?.teardown(context)
        if let memoryWarningToken {
            NotificationCenter.default.removeObserver(memoryWarningToken)
        }
        memoryWarningToken = nil
    }

    // MARK: Colouring

    /// The voice mesh of `mesh` with every uv.x set to `step` ÷ 12 (uv.y kept): the constant-hue fallback of a voice
    /// that cannot be coloured (spec Edge Cases). Cost: O(vertices). Deterministic.
    nonisolated static func constantHue(_ mesh: Mesh, step: Int) -> Mesh {
        var copy: Mesh = mesh
        let reduced: Int = HueStep(wrapping: step).rawValue
        let u: Double = Double(reduced) / Double(HueStep.count)
        copy.uvs = mesh.uvs.map { Vec2(u, $0.y) }
        return copy
    }

    /// Colours the voices of the current snapshot (`PrismHueColoring.voices`); a refusal, or a voice the colouring
    /// leaves out, draws that voice at the constant hue h(v, 0) and records `coloringReason`.
    private func colourVoices() -> [Int: Mesh] {
        var reason: String?
        var coloured: [Int: Mesh] = [:]
        do {
            coloured = try PrismHueColoring.voices(level: level, settings: settings, snapshot: snapshot,
                                                   crossOver: look.crossOver)
        } catch {
            reason = "colouring: \(error)"
        }
        var hues: [[HueStep]]?
        var result: [Int: Mesh] = [:]
        for part in snapshot.parts where part.kind == .voice {
            if let mesh = coloured[part.index] {
                result[part.index] = mesh
                continue
            }
            if reason == nil { reason = "colouring: voice \(part.index) not coloured" }
            if hues == nil { hues = PrismSymphonyField.hues(level, settings) }
            let row: [HueStep] = (hues ?? []).indices.contains(part.index) ? (hues ?? [])[part.index] : []
            result[part.index] = Self.constantHue(part.mesh, step: row.first?.rawValue ?? 0)
        }
        coloringReason = reason
        return result
    }

    /// Hands the snapshot's parts, in scene order, with their classes (voices with their coloured meshes) and role
    /// colours to the shared drawing. No GL call.
    private func hand() {
        voiceMeshes = colourVoices()
        var list: [LitPart<PrismPartKey>] = []
        var table: [PrismPartKey: SIMD3<Double>] = [:]
        list.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let key: PrismPartKey = PrismPartKey(kind: part.kind, index: part.index)
            let mesh: Mesh = part.kind == .voice ? (voiceMeshes[part.index] ?? part.mesh) : part.mesh
            list.append(LitPart(key: key, mesh: mesh, programClass: PrismPartClass(kind: part.kind).rawValue))
            table[key] = part.role.linear
        }
        roles = table
        parts.update(list)
    }

    // MARK: Private

    /// Records `reason`, releases every lit GPU object and sets up the owned unlit drawing on `context`; when its
    /// setup throws, no fallback is kept and `render` draws the black clear.
    private func startFallback(_ reason: String, context: RenderContext) {
        fallbackReason = reason
        parts.release()
        let unlit: PrismSymphonyGeometryDrawing = PrismSymphonyGeometryDrawing(snapshot: snapshot)
        do {
            try unlit.setup(context)
            fallback = unlit
        } catch {
            fallbackReason = reason + "; unlit: \(error)"
            fallback = nil
        }
    }

    private func observeMemoryWarnings() {
        guard memoryWarningToken == nil else { return }
        memoryWarningToken = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.releaseGPU()
            }
        }
    }

    /// Draws every part through the shared drawing in the class order with the per-draw uniforms: camera, role, look,
    /// beat (filtered by the comfort, R03-G03-07), (for rings) the junction's sounded state and chord colour, the
    /// selection highlight (R03-G03-06) and the clue (R03-G03-07).
    private func drawLit(_ context: RenderContext) throws {
        let camera: OrbitCamera = self.camera ?? PrismSymphonySceneCompiler.camera(snapshot)
        let aspect: Double = Double(context.pixelWidth) / Double(context.pixelHeight)
        let mvp: [Float] = (camera.projection(aspect: aspect) * camera.view()).floats
        let eye: Vec3 = camera.eye
        let eyeFloats: SIMD3<Float> = SIMD3<Float>(Float(eye.x), Float(eye.y), Float(eye.z))
        let look: PrismLook = self.look
        let beat: Int = drawnBeat()
        let roles: [PrismPartKey: SIMD3<Double>] = self.roles
        let states: PrismRingStates = ringStates
        let highlighted: PrismSelection? = self.highlighted
        let gain: Double = highlightGain
        let cluesOn: Bool = self.cluesOn
        let clueRoots: [Int: HueGlyphClue] = self.clueRoots
        let celebration: Double = celebrationFactor
        try parts.draw(context: context, order: PrismSymphonyShaders.classOrder) { key, classIndex, program in
            let partClass: PrismPartClass = PrismPartClass(rawValue: classIndex) ?? .link
            PrismSymphonyShaders.setCamera(program, mvp: mvp, eye: eyeFloats)
            PrismSymphonyShaders.setRole(program, role: roles[key] ?? .zero)
            PrismSymphonyShaders.setLookUniforms(program, look: look, partClass: partClass)
            PrismSymphonyShaders.setCelebration(program, look: look, partClass: partClass, factor: celebration)
            PrismSymphonyShaders.setBeat(program, beat: beat, look: look)
            if key.kind == .ring, states.sounded.indices.contains(key.index) {
                let chord: SIMD3<Double> = states.chord.indices.contains(key.index) ? states.chord[key.index] : .zero
                PrismSymphonyShaders.setRing(program, sounded: states.sounded[key.index], chord: chord)
            } else {
                PrismSymphonyShaders.setRing(program, sounded: false, chord: .zero)
            }
            PrismSymphonyShaders.setHighlight(program, gain: Self.highlight(highlighted, gain: gain, key: key))
            let clue: (on: Bool, root: HueGlyphClue?) = Self.clue(on: cluesOn, roots: clueRoots, key: key)
            PrismSymphonyShaders.setClue(program, on: clue.on, root: clue.root)
        }
    }
}

/// Builds the presented Prism Symphony scene: the lit drawing wrapped in the shared `EffectScene` with the tier's glow
/// (T-R03G0305-021; contracts/look.md). The presenter that drives it arrives with a later feature.
@MainActor
public enum PrismSymphonyPresentation {
    /// The graph an `EffectScene` holds while its effects are bypassed (a tier without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: its glow setting's `graph(reduceFlashing:)` (the emissive pass, plus the shared
    /// flash limit pass with half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no
    /// glow. For a look of `PrismLookTable.standard` this is `glowGraph(tier: look.tier, reduceFlashing:)`.
    /// Cost: O(1).
    public static func graph(look: PrismLook, reduceFlashing: Bool) -> EffectGraphDescription {
        look.glow?.graph(reduceFlashing: reduceFlashing) ?? passThroughGraph
    }

    /// The lit drawing of `snapshot` (compiled from `level` at `settings`) with the look of quality `tier`
    /// (`PrismLookTable.standard`), wrapped in the shared `EffectScene` with that tier's glow (see
    /// `PrismSymphonyLitDrawing.effectScene`). Cost: O(voice vertices); GPU work starts at the host's `setup`.
    ///
    /// - Throws: `PrismLookError.tier` (reason code `r3-g03.look`) for a tier outside 0 … 3.
    public static func scene(snapshot: PrismSceneSnapshot, level: PrismSymphonyLevel, settings: PrismSettings,
                             tier: Int, reduceFlashing: Bool) throws(PrismLookError) -> EffectScene {
        let look: PrismLook = try PrismLookTable.standard.tier(tier)
        return PrismSymphonyLitDrawing.effectScene(snapshot: snapshot, level: level, settings: settings, look: look,
                                                   reduceFlashing: reduceFlashing)
    }

    /// The lit drawing inside a scene made by `scene(...)` or `PrismSymphonyLitDrawing.effectScene(...)`; nil for any
    /// other scene.
    public static func litDrawing(of scene: EffectScene) -> PrismSymphonyLitDrawing? {
        scene.content as? PrismSymphonyLitDrawing
    }

    /// Switches a scene made by `scene(...)` to quality `tier` (a governor step): the drawing's look uniforms, the glow
    /// graph (assigned only when it changes, since an assignment rebuilds the effect renderer), `bypassEffects` and
    /// `reduceFlashing`. Nothing else is rebuilt; a snapshot of a new detail tier arrives through
    /// `litDrawing(of:)?.update(snapshot:level:settings:)`. Cost: O(1).
    ///
    /// - Throws: `PrismLookError.tier` for a tier outside 0 … 3; the scene is then unchanged.
    public static func apply(tier: Int, reduceFlashing: Bool, to scene: EffectScene) throws(PrismLookError) {
        let look: PrismLook = try PrismLookTable.standard.tier(tier)
        apply(look, reduceFlashing: reduceFlashing, to: scene)
    }

    /// Switches a scene made by `scene(...)` to `look` (see `apply(tier:reduceFlashing:to:)`). Cost: O(1), or
    /// O(voice vertices) when the cross-over length changes.
    public static func apply(_ look: PrismLook, reduceFlashing: Bool, to scene: EffectScene) {
        if let lit = litDrawing(of: scene) {
            lit.setLook(look)
            lit.setReduceFlashing(reduceFlashing)
        }
        let next: EffectGraphDescription = graph(look: look, reduceFlashing: reduceFlashing)
        if scene.graph != next { scene.graph = next }
        scene.bypassEffects = look.glow == nil
        scene.reduceFlashing = false
    }
}
#endif
