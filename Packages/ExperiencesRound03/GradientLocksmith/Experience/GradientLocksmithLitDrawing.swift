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
//
// Clues and celebration — feature R03-G06-07 T-R03G0607-019 (agent F) (US4; research D9; plan §Per-fragment hue clue,
// §Celebration; contracts/guide.md §GradientLocksmithExperience (iOS)):
// - `setClues(_:)` stores the clue switch; while on, every wheel part and the pins part are published in their clue
//   classes 8 and 9 (`GradientLocksmithShaders.clueVariant(of:)`), or 10 and 11 while highlighted, and every clue draw
//   writes the six `HueClueUniforms` (`GradientLocksmithShaders.setClue`: on, cell `LockClueSet.blockCell` 0.16 for a
//   wheel and `LockClueSet.pegCell` 0.14 for the pins, antialias 0.08, darkening 0.45, no root). Off (the default)
//   publishes every part in its R03-G06-05 or R03-G06-06 class exactly as before, so those stills stay
//   byte-identical. Belts, the hub and the backdrop carry no clue. The unlit fallback draws no clue.
// - `setCelebration(factor:)` stores the solve celebration factor (`GuideCelebration.glowFactor(t:reduced:)`, clamped
//   1 … 2, non-finite 1); every part draw rewrites `u_core` as (pegCore · factor, hubCore · factor, beltCore) after the
//   look uniforms (`GradientLocksmithShaders.setCelebration`). A uniform only: nothing is rebuilt; factor 1 writes the
//   unchanged value.
//
// Shared glue — feature R03-G06-06 T-R03G0606-040 (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a
// `GlowLitScene`, so the forwarded switches and counters (`fallbackReason`, `fallback`, `gpuParts`, `partBuilds`,
// `programBuilds`, `retiredCount`, `failSetupForTesting`, `failAfterBuildsForTesting`), the `RenderScene` methods,
// `litDrawing(of:)` and `apply(_:reduceFlashing:to:)` come from those protocols' extensions with the same calls.
// The coded copies (T-R03G0606-042) are kept by the shared `CodedPartCache` of VisualCoreRendering: the reuse rule,
// the `codings` count and the "codes: <kind> <index>: <error>; …" text are its pass; the per-part coding stays here.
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
public final class GradientLocksmithLitDrawing: LitPartRenderScene {
    /// One part's coded copy and the mesh it was made from (the shared `CodedPartCache` entry, T-R03G0606-042).
    typealias CodedPart = CodedPartCache<LockLitKey>.Entry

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

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the Lambert `fallback`, `gpuParts` (the
    /// backdrop quad included), the build counters (the parts are built in snapshot order, the backdrop quad last;
    /// `programBuilds` counts the four part classes, the backdrop and each highlight variant in use) and the seams.
    /// Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<GradientLocksmithGeometryDrawing> { life }
    /// The snapshot handed to the shared drawing, or nil before the first accepted snapshot (internal; tests: masks
    /// through `ProjectedCoverage`).
    private(set) var snapshot: LockSceneSnapshot?
    /// The pin, hub and wheel uniforms of the drawn offsets (internal; tests).
    private(set) var pinUniforms: LockPinUniforms
    /// The shared per-key cache of coded part copies (T-R03G0606-042): a part is coded again only when its mesh
    /// changed.
    private var codedParts: CodedPartCache<LockLitKey> = CodedPartCache<LockLitKey>()
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    var coded: [LockLitKey: CodedPart] { codedParts.entries }
    /// The number of coded copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }
    /// The selected wheel or pin whose parts draw the highlight (internal; tests); nil for none. Set by
    /// `setHighlight(_:gain:)`.
    var highlighted: LockSelection? { selectionHighlight.key }
    /// The highlight strength (internal; tests), 0 … 1 (0 while nothing is highlighted).
    var highlightStrength: Double { selectionHighlight.strength }
    /// Whether the wheels and the pins draw their colour-independent hue clues (internal; tests); set by
    /// `setClues(_:)`.
    private(set) var cluesOn: Bool = false
    /// The solve celebration factor of every part draw (internal; tests), 1 … 2 (1 while nothing is celebrated); set
    /// by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1

    /// The highlighted selection and its strength (R03-G06-06: the shared `SelectionHighlight` rule).
    private var selectionHighlight: SelectionHighlight<LockSelection> = .init()
    /// The parts last handed to the shared drawing in their base program classes (`publishParts` moves the
    /// highlighted ones to their variants).
    private var handed: [LitPart<LockLitKey>] = []

    private let level: GradientLocksmithLevel
    private var cache: LockSceneCache
    private var pinOffsets: LockOffsets
    private let parts: LitPartDrawing<LockLitKey>
    /// The shared lit drawing lifecycle: setup, render with the Lambert fallback, teardown (`litLifecycle`).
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

    /// Turns the colour-independent hue clues on or off from the next frame on (R03-G06-07 research D9): while on,
    /// every glass block draws the hue-glyph clue of its spoke hue and every ringed or dim peg head that of its
    /// demanded hue (`HueGlyphClue`, derived per fragment), the wheels in clue class 8 and the pins in 9 (10 and 11
    /// while highlighted); handles, teeth, stems, belts and the hub draw none. Only the wheel and pins parts change
    /// class (the shared drawing rebuilds just their renderers; the meshes stay coded); no GL call is made here, and
    /// while the drawing falls back to the Lambert picture no clue is drawn.
    ///
    /// Range: `on` false gives the R03-G06-06 classes and picture bit for bit. Cost: O(parts) when it changes, O(1)
    /// otherwise. Deterministic.
    public func setClues(_ on: Bool) {
        guard on != cluesOn else { return }
        cluesOn = on
        if !handed.isEmpty { publishParts() }
    }

    /// Sets the solve celebration glow from the next frame on: every part draw writes its cores `u_core` =
    /// (`look.pegCore` · factor, `look.hubCore` · factor, `look.beltCore`) (plan §Celebration), so the held rings and
    /// the open hub brighten; `GuideCelebration.glowFactor(t:reduced:)` supplies the factor frame by frame. A uniform
    /// only: nothing is rebuilt and no GL call is made here.
    ///
    /// Range: a non-finite factor gives 1; others are clamped to 1 … 2; 1 writes the look's unchanged cores.
    /// Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = GradientLocksmithShaders.celebrationFactor(factor)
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
    /// highlight variant while highlighted, or for a wheel or the pins (R03-G06-07) its clue variant while the clues
    /// are on; nil before the part was built. Cost: O(1).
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

    // MARK: RenderScene

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot; nil before the first accepted snapshot (the
    /// black clear draws). The `RenderScene` methods come from `LitPartRenderScene`: the black clear, the backdrop,
    /// then wheel, pins, belt and hub parts with depth testing, then the colour blit; the Lambert drawing while
    /// falling back. Cost: O(1).
    public var litContent: LockSceneSnapshot? { snapshot }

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
        let level: GradientLocksmithLevel = self.level
        let offsets: LockOffsets = snapshot.offsets
        let pass: CodedPartCache<LockLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: LockScenePart) -> LockLitKey in LockLitKey(kind: part.kind, index: part.index) },
            source: { (part: LockScenePart) -> Mesh in part.mesh },
            label: { (part: LockScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: LockScenePart) -> CodedPart in
                Self.code(part, level: level, offsets: offsets, detail: detail)
            })
        var list: [LitPart<LockLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            list.append(LitPart(key: LockLitKey(kind: part.kind, index: part.index), mesh: entry.mesh,
                                programClass: GradientLocksmithShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: LockLitKey.backdrop, mesh: GradientLocksmithShaders.backdropMesh,
                            programClass: GradientLocksmithShaders.backdropProgram))
        codeReason = pass.failureReason
        self.snapshot = snapshot
        handed = list
        publishParts()
        fallback?.update(snapshot)
    }

    /// Hands the coded parts to the shared drawing, each highlighted part (strength > 0) in its program's highlight
    /// variant class (`GradientLocksmithShaders.highlightVariant(of:)`) and every other in its base class
    /// (R03-G06-06); while the clues are on, a wheel or the pins part then moves to its clue variant (0 → 8, 1 → 9,
    /// 5 → 10, 6 → 11; R03-G06-07). No GL call. Cost: O(parts).
    private func publishParts() {
        let selection: LockSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        let level: GradientLocksmithLevel = self.level
        let cluesOn: Bool = self.cluesOn
        parts.update(handed.map { (part: LitPart<LockLitKey>) -> LitPart<LockLitKey> in
            var programClass: Int = part.programClass
            if Self.highlight(selection, strength: strength, key: part.key, level: level).strength > 0 {
                programClass = GradientLocksmithShaders.highlightVariant(of: programClass)
            }
            if cluesOn { programClass = GradientLocksmithShaders.clueVariant(of: programClass) }
            guard programClass != part.programClass else { return part }
            return LitPart(key: part.key, mesh: part.mesh, programClass: programClass)
        })
    }

    // MARK: Private

    /// The Lambert drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`); nil
    /// before the first accepted snapshot (then no fallback is kept and `render` draws the black clear).
    public func unlitDrawing() -> GradientLocksmithGeometryDrawing? {
        snapshot.map { GradientLocksmithGeometryDrawing(snapshot: $0) }
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// look on every draw; the backdrop with depth writes off, its centre and half diagonal; parts with depth writes
    /// on, camera and beat; wheel parts their spoke hues and metal; the pins part the packed pin states; the hub the
    /// open flag; every part (R03-G06-06) its highlight (0 and −1 unless highlighted; skipped by the base classes);
    /// every part (R03-G06-07) the celebrated cores and the clue classes the clue uniforms with their part's cell.
    /// Called by the shared lifecycle after it synced the parts (`LitPartRenderScene`).
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: LockSceneSnapshot) throws {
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
        let celebration: Double = celebrationFactor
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
            // R03-G06-07 (plan §Celebration): the celebrated cores after the look's; factor 1 writes the look's value.
            GradientLocksmithShaders.setCelebration(program, look: look, factor: celebration)
            // R03-G06-06: every part draw writes the highlight (0 and −1 when the part is not highlighted).
            let lit: (strength: Double, code: Int) = Self.highlight(selection, strength: strength, key: key,
                                                                    level: drawnLevel)
            GradientLocksmithShaders.setHighlight(program, strength: lit.strength, code: lit.code)
            let clue: Bool = GradientLocksmithShaders.isClueVariant(classIndex)
            switch GradientLocksmithShaders.baseProgram(of: classIndex) {
            case GradientLocksmithShaders.wheelProgram:
                let wheel: Int = key.index
                let hues: [Int] = state.wheelHues.indices.contains(wheel) ? state.wheelHues[wheel] : []
                let gold: Bool = wheels.indices.contains(wheel) && wheels[wheel].kind == .geared
                GradientLocksmithShaders.setWheel(program, hues: hues, gold: gold)
                // R03-G06-07: a clue draw writes the six clue uniforms with the block cell.
                if clue { GradientLocksmithShaders.setClue(program, on: true, cell: LockClueSet.blockCell) }
            case GradientLocksmithShaders.pinsProgram:
                GradientLocksmithShaders.setPins(program, packed: state.packed)
                // R03-G06-07: a clue draw writes the six clue uniforms with the peg cell.
                if clue { GradientLocksmithShaders.setClue(program, on: true, cell: LockClueSet.pegCell) }
            case GradientLocksmithShaders.hubProgram:
                GradientLocksmithShaders.setOpen(program, open: state.open)
            default:
                break
            }
        }
    }
}

extension GradientLocksmithLitDrawing: GlowLitScene {
    /// The shared glow setting of `look` (`GlowLitScene`: `litDrawing(of:)` and `apply(_:reduceFlashing:to:)`, a
    /// governor step: the drawing's look, its Reduce Flashing record, the glow graph assigned only when it changes,
    /// `bypassEffects` and the scene's own limiter off). Cost: O(1).
    public static func glow(of look: LockLook) -> GlowSetting? {
        look.glow
    }
}

/// The lit drawing reports its fallback and sheds its GPU objects through the shared `LitEffectSlot`'s
/// `LitFallbackReporting` (R03-G06-10 T-R03G0610-012, research R7): it already has `fallbackReason` (the shared lit
/// lifecycle's, set when a program, buffer or draw fails or the setup seam is on; the Lambert drawing then draws) and
/// `releaseGPU()` (every lit, retired and fallback GPU object, rebuilt from the CPU state on the next frame), both on
/// the main actor, so the conformance adds no member. The test seams `failAfterBuildsForTesting`, `partBuilds` and
/// `gpuParts` come from `LitPartRenderScene` already.
///
/// Cost: none added; the members' own costs (O(1) and O(parts)). Deterministic.
extension GradientLocksmithLitDrawing: LitFallbackReporting {}
#endif
