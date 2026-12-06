// GradientLocksmithLitDrawing — feature R03-G06-05 T-R03G0605-018 (agent E) (FR-R03G0605-001 … 006, 008, 010, 011;
// research D2, D3, D4, D6, D9; data-model.md §State transitions; plan §Context lifecycle, §CPU renderer isolation;
// contracts/look.md §Gradient Locksmith (iOS)). Draws one Gradient Locksmith level lit through the shared keyed lit
// part drawing `LitPartDrawing<LockLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer` per part with its program
// class's program (`GradientLocksmithShaders`, `LOCK_PROGRAM` 0 wheel, 1 pins, 2 belt, 3 hub), plus one full-screen
// backdrop quad (program class 4), into the shared drawing's owned colour and depth target cleared black, opaque,
// depth test LESS, in the order backdrop (depth writes off), wheel, pins, belt, hub, then blitted to
// `context.framebuffer`. The camera is the given one, or `GradientLocksmithSceneCompiler.camera` of the drawn snapshot
// (as the Lambert drawing frames it) when none is given. The backdrop's centre `u_centre` is the projection of the
// snapshot's `boundsCentre` in framebuffer pixels and `u_halfDiagonal` half the framebuffer diagonal (research D9).
// `effectScene(...)` wraps the drawing in the shared `EffectScene` with the look's glow (`EffectScene.glowWrapped`;
// for a look of `LockLookTable.standard` its graph is `LockLookTable.glowGraph(tier:reduceFlashing:)`).
//
// Snapshots and codes (research D3): the drawing owns a `LockSceneCache` of the level and asks it for the snapshot at
// the drawn offsets and the look's quality tier. Each part is handed as its coded copy by the per-part rule of
// `LockPartCodes.codedParts(_:level:)` (`LockPartCodes.coded(_:level:offsets:detail:)`: wheels with spoke codes
// ÷ 16, the pins with pin codes ÷ 64, belts with their cap fans re-marked; the hub unchanged). A coded copy is kept
// per part key with the mesh it was made from and is made again only when that part's mesh changed, so a turn codes
// only the wheels whose mesh moved (the pins, belts and hub keep their copies) and the shared drawing rebuilds only
// those renderers.
//
// State (research D4, D6): `LockPinUniforms(level:offsets:)` is derived once per drawn offsets; the packed pin states
// `u_pins` and the open flag `u_open` are written per pins and hub draw, the wheel's spoke hues `u_hues` and its metal
// `u_metal` (gold for a geared wheel's teeth, silver for a free wheel's handle) per wheel draw; the beat
// (`setBeat(_:)`, reduced mod the look's period; 0 under `setReduceMotion(true)`) is `u_beat`. A state change or a
// beat is a uniform only. Drawing reads the level and the offsets only; it never changes a Core value.
//
// Code failure (fail closed per part): a part the coding refuses is drawn lit with uv.x 0 on every vertex (code 0:
// metal for a wheel, the stem colour for the pins; the belt and hub read no code) and `codeReason` records why; every
// other part still draws lit and `fallbackReason` stays nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared one (16).
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `GradientLocksmithGeometryDrawing` (the R03-G06-04 Lambert drawing) set up on the same context, in the same frame;
// if that fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path
// again. A snapshot the cache refuses sets `sceneReason` and keeps the previous picture (the black clear when none).
//
// Highlight — feature R03-G06-06 T-R03G0606-028 (agent K) (FR-R03G0606-006; SC-R03G0606-007; research D6; plan
// analysis A2; contracts/interaction.md §GradientLocksmithExperience (iOS)): `setHighlight(_:gain:)` stores the
// selection in a shared `SelectionHighlight<LockSelection>` (strength `SelectionHighlight.strength(gain)`). A selected
// wheel w draws its wheel part (and, when w is geared, its belt part, index w) in the wheel and belt highlight variants
// 5 and 7 with code −1 (`HighlightUniforms.wholePart`: the whole part); a selected pin p draws the one pins part in the
// pins variant 6 with code p + 1, so only that pin's fragments brighten. Only the highlighted parts change class (the
// shared drawing rebuilds only their renderers; the meshes stay coded and `codings` does not move); every other part
// keeps its R03-G06-05 class, so with nothing selected the parts, programs and pixels are R03-G06-05's (SC-007).
// `setHighlight` makes no GL call; every part draw writes `u_highlight` and `u_highlightCode` through
// `HighlightUniforms.set` (0 and −1 for a part that is not highlighted; the base classes lack both uniforms, so the
// writes are skipped there). The unlit fallback draws no highlight; the selection is kept and shows again when a new
// context restores the lit path.
#if os(iOS)
import CVisualCoreGL
import Foundation
import GradientLocksmithCore
import GradientLocksmithScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Gradient Locksmith part's identity across snapshots: its kind and its index within the kind (internal; the
/// key of the shared lit part drawing and of the tests). A nil kind is the backdrop quad.
struct LockLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: LockPartKind?
    /// The part's index: the wheel (wheels), the geared wheel (belts), 0 for the pins, the hub and the backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: LockLitKey = LockLitKey(kind: nil, index: 0)
}

/// Draws a Gradient Locksmith level lit by a `LockLook` through the shared OpenGL ES path with depth testing over a
/// radial backdrop: glass blocks tinted with the hue shown at their spoke, held pins as light rings in their outer hue,
/// unheld pins dim in the hue they ask for, belts with a travelling pulse and a hub that blazes when the lock opens, on
/// the main thread; falls back to the Lambert drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a pin state change sets uniforms only. Deterministic: the
/// same level, offsets, look, beat, camera, size and context give the same pixels; nothing reads time or randomness.
@MainActor
public final class GradientLocksmithLitDrawing: RenderScene {
    /// One part's coded copy and the mesh it was made from.
    struct CodedPart {
        /// The snapshot mesh the copy was made from (the copy is reused while the part's mesh equals it).
        let source: Mesh
        /// The coded copy handed to the shared drawing (codes in uv.x, the belt's arc in uv.y).
        let mesh: Mesh
        /// Why the coding refused the part (the copy then has uv.x 0 on every vertex); nil when coded.
        let failure: String?
    }

    /// Why the Lambert drawing draws instead of the lit one; nil while the lit path draws. Set when a part program (or
    /// another lit GPU object) cannot be built, a lit draw throws or the setup seam is on; cleared by the next `setup`
    /// (a new context).
    public var fallbackReason: String? { life.fallbackReason }

    /// Why at least one part is drawn with code 0 (uv.x 0 on every vertex) instead of its codes, as "codes: <kind>
    /// <index>: <error>; …" in part order; nil while every part is coded. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture, or the black clear, is kept);
    /// nil while the drawn snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `GradientLocksmithSceneCompiler.camera`. The
    /// Lambert fallback always uses `GradientLocksmithSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: LockLook

    /// The requested offsets of the level (one per wheel).
    public private(set) var offsets: LockOffsets

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The number of lit renderers currently built (0 … the snapshot's part count + 1, the backdrop quad included);
    /// 0 after `releaseGPU()`, `teardown` or a fallback and before the first frame. Cost: O(1).
    public var gpuParts: Int { parts.gpuParts }

    /// Test seam (internal): when true, `setup` starts the Lambert fallback as if a program had failed (forwarded to
    /// the shared lifecycle).
    var failSetupForTesting: Bool {
        get { life.failSetupForTesting }
        set { life.failSetupForTesting = newValue }
    }
    /// Test seam (internal): when set, building the renderer after this many builds in total throws, so the drawing
    /// takes the fallback path (forwarded to the shared drawing; the parts are built in snapshot order, the backdrop
    /// quad last).
    var failAfterBuildsForTesting: Int? {
        get { parts.failAfterBuildsForTesting }
        set { parts.failAfterBuildsForTesting = newValue }
    }
    /// Lit renderers built since creation (internal; lets the tests prove that an update rebuilds only changed parts).
    var partBuilds: Int { parts.partBuilds }
    /// Program requests that found no live program of their class since the last release (internal): at most one per
    /// class, the four part classes, the backdrop and (R03-G06-06) each highlight variant in use.
    var programBuilds: Int { parts.programBuilds }
    /// The superseded renderers held until the next release (internal; tests check the limit).
    var retiredCount: Int { parts.retiredCount }
    /// The owned Lambert drawing while falling back (internal; tests).
    var fallback: GradientLocksmithGeometryDrawing? { life.fallback }
    /// The snapshot handed to the shared drawing, or nil before the first accepted snapshot (internal; tests: masks
    /// through `ProjectedCoverage`).
    private(set) var snapshot: LockSceneSnapshot?
    /// The pin, hub and wheel uniforms of the drawn offsets (internal; tests).
    private(set) var pinUniforms: LockPinUniforms
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    private(set) var coded: [LockLitKey: CodedPart] = [:]
    /// The number of coded copies made since creation (internal; tests prove that only changed parts are coded).
    private(set) var codings: Int = 0
    /// The selected wheel or pin whose parts draw the highlight (internal; tests); nil for none. Set by
    /// `setHighlight(_:gain:)`.
    var highlighted: LockSelection? { selectionHighlight.key }
    /// The highlight strength (internal; tests), 0 … 1 (0 while nothing is highlighted).
    var highlightStrength: Double { selectionHighlight.strength }

    /// The highlighted selection and its strength (R03-G06-06: the shared `SelectionHighlight` rule).
    private var selectionHighlight: SelectionHighlight<LockSelection> = .init()
    /// The parts last handed to the shared drawing in their base program classes (`publishParts` moves the
    /// highlighted ones to their variants).
    private var handed: [LitPart<LockLitKey>] = []

    private let level: GradientLocksmithLevel
    private var cache: LockSceneCache
    private var pinOffsets: LockOffsets
    private let parts: LitPartDrawing<LockLitKey>
    /// The shared lit drawing lifecycle: setup, render with the Lambert fallback, teardown.
    private let life: LitDrawingLifecycle<LockLitKey, GradientLocksmithGeometryDrawing>

    /// A lit drawing of `level` at `offsets` with `look`; `reduceFlashing` is recorded for the presentation. The pin
    /// uniforms are derived and the snapshot at the look's tier is compiled and coded now; no GPU work happens before
    /// the host's `setup` and first frame. Offsets the compiler refuses set `sceneReason` (the drawing then shows the
    /// black clear). Cost: one scene compile plus O(part vertices + pins + wheels · 12).
    public init(level: GradientLocksmithLevel, offsets: LockOffsets, look: LockLook, reduceFlashing: Bool = false) {
        self.level = level
        self.offsets = offsets
        self.look = look
        self.reduceFlashing = reduceFlashing
        self.cache = LockSceneCache(level: level)
        self.pinUniforms = LockPinUniforms(level: level, offsets: offsets)
        self.pinOffsets = offsets
        self.parts = LitPartDrawing<LockLitKey>(label: "gradient-locksmith-lit") { classIndex in
            GradientLocksmithShaders.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<LockLitKey, GradientLocksmithGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        refresh()
    }

    /// Replaces the drawn offsets: requests the snapshot at the new offsets and the look's tier, derives the pin
    /// uniforms of the new offsets and hands the parts to the shared drawing; only parts whose mesh changed are coded
    /// again, and the next frame rebuilds only their renderers. No GL call is made here. Cost: one cached snapshot,
    /// O(changed part vertices + pins + wheels · 12).
    public func update(offsets: LockOffsets) {
        self.offsets = offsets
        refresh()
    }

    /// Replaces the look. Within the same quality tier only uniforms change; a new tier requests the snapshot at the
    /// new quality tier (only parts whose detail changed are coded and rebuilt). Cost: O(1), or one cached snapshot.
    public func setLook(_ look: LockLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Highlights `selection` with strength `SelectionHighlight.strength(gain)` from the next frame on (R03-G06-06
    /// FR-R03G0606-006; research D6: `LockInputSettings.highlightGain`): a wheel w its wheel part, and its belt part
    /// when w is geared, whole (code −1) in the variant classes 5 and 7; a pin p the pins part in the variant class 6
    /// with code p + 1 (only that pin's fragments). nil, a non-finite or non-positive gain highlights nothing (the
    /// R03-G06-05 parts, classes and picture bit for bit); an index no part carries highlights nothing. Only the
    /// parts whose highlight changed are handed again (no mesh is coded again, only their renderers are rebuilt on
    /// the next frame); no GL call is made here. While the drawing falls back to the Lambert picture no highlight is
    /// drawn. Cost: O(parts) when the highlight changed, else O(1). Deterministic.
    public func setHighlight(_ selection: LockSelection?, gain: Double) {
        let before: SelectionHighlight<LockSelection> = selectionHighlight
        selectionHighlight.set(selection, gain: gain)
        if selectionHighlight != before, !handed.isEmpty { publishParts() }
    }

    /// The (`u_highlight`, `u_highlightCode`) of a draw of part (`kind`, `index`) (internal; tests): see
    /// `highlight(_:strength:key:level:)`. Cost: O(1). Deterministic.
    func highlight(kind: LockPartKind, index: Int) -> (strength: Double, code: Int) {
        Self.highlight(selectionHighlight.key, strength: selectionHighlight.strength,
                       key: LockLitKey(kind: kind, index: index), level: level)
    }

    /// The highlight of part `key` under `selection` at `strength`: (strength, −1) for the wheel part of a selected
    /// wheel w and for the belt part w of a selected geared wheel w; (strength, p + 1) for the pins part while pin p
    /// (a pin of `level`) is selected; (0, −1) for every other part, the backdrop and nothing selected.
    /// Cost: O(1). Deterministic.
    nonisolated static func highlight(_ selection: LockSelection?, strength: Double, key: LockLitKey,
                                      level: GradientLocksmithLevel) -> (strength: Double, code: Int) {
        let none: (strength: Double, code: Int) = (0, HighlightUniforms.wholePart)
        guard let selection, strength > 0, let kind = key.kind else { return none }
        switch (selection, kind) {
        case (.wheel(let wheel), .wheel):
            if wheel == key.index { return (strength, HighlightUniforms.wholePart) }
        case (.wheel(let wheel), .belt):
            let geared: Bool = level.wheels.indices.contains(wheel) && level.wheels[wheel].kind == .geared
            if geared, wheel == key.index { return (strength, HighlightUniforms.wholePart) }
        case (.pin(let pin), .pins):
            if level.pins.indices.contains(pin) { return (strength, pin + 1) }
        default:
            break
        }
        return none
    }

    /// Sets the beat of the next frame (research D6): the caller's frame index modulo the beat period; any integer is
    /// reduced mod `look.beatPeriod` when drawn. A uniform only (nothing is rebuilt, no GL call). Cost: O(1).
    /// Deterministic.
    public func setBeat(_ beat: Int) {
        self.beat = beat
    }

    /// Turns Reduce Motion on or off: while on, the drawn beat is 0 whatever `setBeat(_:)` was given, so two frames are
    /// bit-identical. Cost: O(1). Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene. Nothing is rebuilt. Cost: O(1).
    public func setReduceFlashing(_ reduceFlashing: Bool) {
        self.reduceFlashing = reduceFlashing
    }

    /// The beat a frame writes as `u_beat` (internal; tests): 0 under Reduce Motion, else `beat` reduced into
    /// 0 … `look.beatPeriod` − 1. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod)
    }

    /// Releases every GPU object the drawing holds (part, backdrop and retired renderers, the owned target, and the
    /// fallback's objects); the next frame rebuilds them from the CPU state. Objects of an ended context generation are
    /// only forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: LockPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: LockLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: LockLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`) is drawn in (internal; tests): its base class, or (R03-G06-06) its
    /// highlight variant while highlighted; nil before the part was built. Cost: O(1).
    func programClass(_ kind: LockPartKind, _ index: Int) -> Int? {
        parts.programClass(for: LockLitKey(kind: kind, index: index))
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: its glow setting's `graph(reduceFlashing:)` (the emissive pass, plus the shared
    /// flash limit pass with half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no
    /// glow. For a look of `LockLookTable.standard` this equals `LockLookTable.glowGraph(tier: look.tier,
    /// reduceFlashing:)` or the pass-through graph at tier 3. Cost: O(1). Deterministic.
    public static func graph(look: LockLook, reduceFlashing: Bool) -> EffectGraphDescription {
        EffectScene.glowGraph(look.glow, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing of `level` at `offsets` with `look` wrapped in the shared `EffectScene` with the look's glow
    /// graph (`EffectScene.glowWrapped`); `bypassEffects` is set when the look has no glow; the scene's own limiter
    /// stays off (the graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    /// Cost: as `init`; GPU work starts at the host's `setup`.
    public static func effectScene(level: GradientLocksmithLevel, offsets: LockOffsets, look: LockLook,
                                   reduceFlashing: Bool) -> EffectScene {
        let lit: GradientLocksmithLitDrawing = GradientLocksmithLitDrawing(level: level, offsets: offsets, look: look,
                                                                           reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: look.glow, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing inside a scene made by `effectScene(...)`; nil for any other scene. Cost: O(1).
    public static func litDrawing(of scene: EffectScene) -> GradientLocksmithLitDrawing? {
        scene.content as? GradientLocksmithLitDrawing
    }

    /// Switches a scene made by `effectScene(...)` to `look` (a governor step): the drawing's look (see `setLook(_:)`),
    /// its Reduce Flashing record, the glow graph (assigned only when it changes), `bypassEffects` and the scene's own
    /// limiter (off). Cost: O(1), or one cached snapshot on a tier change.
    public static func apply(_ look: LockLook, reduceFlashing: Bool, to scene: EffectScene) {
        if let lit = litDrawing(of: scene) {
            lit.setLook(look)
            lit.setReduceFlashing(reduceFlashing)
        }
        scene.applyGlow(look.glow, reduceFlashing: reduceFlashing)
    }

    // MARK: RenderScene

    /// Drops an earlier fallback (a new context is a new attempt), asks the shared drawing to sync on the next frame
    /// and observes the memory warning; with the setup seam on it starts the fallback. The renderers are built on the
    /// first frame. Never throws in practice.
    public func setup(_ context: RenderContext) throws {
        life.setup(context, unlit: { self.unlitDrawing() }, onMemoryWarning: { [weak self] in self?.releaseGPU() })
    }

    /// Nothing depends on the size: the aspect, the backdrop centre and the half diagonal are read every frame and the
    /// owned target follows the context's size.
    public func resize(_ context: RenderContext) {
        fallback?.resize(context)
    }

    /// Draws the snapshot lit into `context.framebuffer`: the black clear, the backdrop, then wheel, pins, belt and hub
    /// parts with depth testing, then the colour blit. While falling back, or when a build or draw fails now, the
    /// Lambert drawing draws instead; with no snapshot only the black clear. Never throws in practice.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        try life.render(context, frame: frame, content: snapshot, unlit: { self.unlitDrawing() },
                        drawLit: { (context: RenderContext, snapshot: LockSceneSnapshot) throws in
                            try self.drawLit(context, snapshot: snapshot)
                        })
    }

    /// Releases every GPU object with the context current, tears the fallback down and stops observing the memory
    /// warning.
    public func teardown(_ context: RenderContext) {
        life.teardown(context)
    }

    // MARK: Codes

    /// A part's mesh with uv.x 0 on every vertex and uv.y kept (code 0). Cost: O(vertices). Deterministic.
    nonisolated static func neutral(_ mesh: Mesh) -> Mesh {
        VertexCode.uncoded(mesh)
    }

    /// The coded copy of `part` at detail row `detail` by the shared per-part rule `LockPartCodes.coded(_:level:
    /// offsets:detail:)` (so that it equals `LockPartCodes.codedParts`); the hub (no copy) keeps its mesh; a refused
    /// part gets `neutral(_:)` and its failure text. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: LockScenePart, level: GradientLocksmithLevel, offsets: LockOffsets,
                                 detail: LockSceneDetail) -> CodedPart {
        do throws(LockLookError) {
            let mesh: Mesh = try LockPartCodes.coded(part, level: level, offsets: offsets, detail: detail) ?? part.mesh
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: neutral(part.mesh), failure: "\(error)")
        }
    }

    /// The backdrop centre `u_centre` in framebuffer pixels: `centre` projected by `viewProjection` into a `width` ×
    /// `height` framebuffer (origin bottom left, as `gl_FragCoord`); the frame's centre when the point lies at or
    /// behind the eye (clip w ≤ 1e-9). Cost: O(1). Deterministic.
    nonisolated static func backdropCentre(_ centre: Vec3, viewProjection: Mat4, width: Int,
                                           height: Int) -> SIMD2<Float> {
        RadialBackdropFrame.centre(centre, viewProjection: viewProjection, width: width, height: height)
    }

    /// Half the diagonal of a `width` × `height` framebuffer in pixels, `u_halfDiagonal`. Cost: O(1). Deterministic.
    nonisolated static func halfDiagonal(width: Int, height: Int) -> Float {
        RadialBackdropFrame.halfDiagonal(width: width, height: height)
    }

    // MARK: Snapshots

    /// Brings the handed snapshot to the requested offsets and the look's tier; a refusal sets `sceneReason` and keeps
    /// the previous picture.
    private func refresh() {
        let next: LockSceneSnapshot
        do {
            next = try cache.snapshot(offsets: offsets, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        sceneReason = nil
        hand(next)
    }

    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, records `codeReason`); a later
    /// change of offsets or tier asks the cache again. Cost: as one hand-over. No GL call.
    func useSnapshotForTesting(_ snapshot: LockSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }

    /// Derives the pin uniforms of the snapshot's offsets (when they changed), codes the parts whose mesh changed,
    /// hands the coded parts in scene order and the backdrop quad last to the shared drawing, records `codeReason` and
    /// updates the fallback. No GL call.
    private func hand(_ snapshot: LockSceneSnapshot) {
        if snapshot.offsets != pinOffsets {
            pinUniforms = LockPinUniforms(level: level, offsets: snapshot.offsets)
            pinOffsets = snapshot.offsets
        }
        let rows: [LockSceneDetail] = LockSceneDetail.table
        let detail: LockSceneDetail = rows[min(max(snapshot.detailTier, 0), rows.count - 1)]
        var list: [LitPart<LockLitKey>] = []
        var next: [LockLitKey: CodedPart] = [:]
        var failures: [String] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for part in snapshot.parts {
            let key: LockLitKey = LockLitKey(kind: part.kind, index: part.index)
            let entry: CodedPart
            if let kept = coded[key], kept.source == part.mesh {
                entry = kept
            } else {
                entry = Self.code(part, level: level, offsets: snapshot.offsets, detail: detail)
                codings += 1
            }
            next[key] = entry
            if let failure = entry.failure { failures.append("\(part.kind.rawValue) \(part.index): \(failure)") }
            list.append(LitPart(key: key, mesh: entry.mesh,
                                programClass: GradientLocksmithShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: LockLitKey.backdrop, mesh: GradientLocksmithShaders.backdropMesh,
                            programClass: GradientLocksmithShaders.backdropProgram))
        coded = next
        codeReason = failures.isEmpty ? nil : "codes: " + failures.joined(separator: "; ")
        self.snapshot = snapshot
        handed = list
        publishParts()
        fallback?.update(snapshot)
    }

    /// Hands the coded parts to the shared drawing, each highlighted part (strength > 0) in its program's highlight
    /// variant class (`GradientLocksmithShaders.highlightVariant(of:)`) and every other in its base class
    /// (R03-G06-06). No GL call. Cost: O(parts).
    private func publishParts() {
        let selection: LockSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        let level: GradientLocksmithLevel = self.level
        parts.update(handed.map { (part: LitPart<LockLitKey>) -> LitPart<LockLitKey> in
            guard Self.highlight(selection, strength: strength, key: part.key, level: level).strength > 0 else {
                return part
            }
            let programClass: Int = GradientLocksmithShaders.highlightVariant(of: part.programClass)
            guard programClass != part.programClass else { return part }
            return LitPart(key: part.key, mesh: part.mesh, programClass: programClass)
        })
    }

    // MARK: Private

    /// The Lambert drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails; nil
    /// before the first accepted snapshot (then no fallback is kept and `render` draws the black clear).
    private func unlitDrawing() -> GradientLocksmithGeometryDrawing? {
        snapshot.map { GradientLocksmithGeometryDrawing(snapshot: $0) }
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// look on every draw; the backdrop with depth writes off, its centre and half diagonal; parts with depth writes
    /// on, camera and beat; wheel parts their spoke hues and metal; the pins part the packed pin states; the hub the
    /// open flag; every part (R03-G06-06) its highlight (0 and −1 unless highlighted; skipped by the base classes).
    private func drawLit(_ context: RenderContext, snapshot: LockSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? GradientLocksmithSceneCompiler.camera(snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = Self.backdropCentre(snapshot.boundsCentre,
                                                       viewProjection: cameraFrame.viewProjection,
                                                       width: width, height: height)
        let halfDiagonal: Float = Self.halfDiagonal(width: width, height: height)
        let look: LockLook = self.look
        let beat: Int = drawnBeat()
        let state: LockPinUniforms = pinUniforms
        let wheels: [LockWheel] = level.wheels
        let drawnLevel: GradientLocksmithLevel = level
        let selection: LockSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        try parts.draw(context: context, order: GradientLocksmithShaders.programOrder) { key, classIndex, program in
            GradientLocksmithShaders.setLookUniforms(program, look: look)
            if classIndex == GradientLocksmithShaders.backdropProgram {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                GradientLocksmithShaders.setBackdropFrame(program, centre: centre, halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            GradientLocksmithShaders.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            GradientLocksmithShaders.setBeat(program, beat: beat, look: look)
            // R03-G06-06: every part draw writes the highlight (0 and −1 when the part is not highlighted).
            let lit: (strength: Double, code: Int) = Self.highlight(selection, strength: strength, key: key,
                                                                    level: drawnLevel)
            GradientLocksmithShaders.setHighlight(program, strength: lit.strength, code: lit.code)
            switch GradientLocksmithShaders.baseProgram(of: classIndex) {
            case GradientLocksmithShaders.wheelProgram:
                let wheel: Int = key.index
                let hues: [Int] = state.wheelHues.indices.contains(wheel) ? state.wheelHues[wheel] : []
                let gold: Bool = wheels.indices.contains(wheel) && wheels[wheel].kind == .geared
                GradientLocksmithShaders.setWheel(program, hues: hues, gold: gold)
            case GradientLocksmithShaders.pinsProgram:
                GradientLocksmithShaders.setPins(program, packed: state.packed)
            case GradientLocksmithShaders.hubProgram:
                GradientLocksmithShaders.setOpen(program, open: state.open)
            default:
                break
            }
        }
    }
}
#endif
