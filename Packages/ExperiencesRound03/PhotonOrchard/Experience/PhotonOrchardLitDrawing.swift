// PhotonOrchardLitDrawing — feature R03-G17-05 T-R03G1705-030, 034 (agent D) (FR-R03G1705-010 … 012; plan §Context
// lifecycle, §Swift ↔ GLSL boundary and fail-closed paths; research D1, D2, D6, D7, D15; contracts/look.md
// §PhotonOrchardExperience; constitution I, III). Draws one Photon Orchard level at one setting lit through the shared
// keyed lit part drawing `LitPartDrawing<OrchardLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer` per part with
// its program class's program (`PhotonOrchardShaders`, `PO_PROGRAM` 0 ground, 1 foliage, 2 emitters, 3 prism bodies,
// 4 fruits, 5 beam, 6 flares, 8 pointers), plus one full-screen backdrop quad (program 7), into the shared drawing's
// owned colour and depth target cleared black and opaque, in the order `OrchardProgram.drawOrder`: backdrop (depth
// writes off), ground, foliage, emitters, pointers, fruits, beams, flares, and last the prism bodies, which
// `OrchardProgram.translucent` names as the shared drawing's translucent classes and which are handed far to near
// (`OrchardPartCodes.bodyOrder`). The picture is then copied to `context.framebuffer`. The camera is
// `PhotonOrchardSceneCompiler.camera` of the drawn snapshot (as the flat drawing frames it). The backdrop's centre is
// the projection of the snapshot's bounds centre through `RadialBackdropFrame.centre`, its colours the palette's
// gradient (`OrchardLook.backdrop(_:)`). `effectScene(...)` wraps the drawing in the shared `EffectScene` with the
// tier's glow (`EffectScene.glowWrapped` with the static `GlowLitScene.glow(of:)`; nil at tier 3).
//
// Thread affinity: the class is `@MainActor`. Every GL object is made, used and released on the main actor inside the
// `RenderScene` callbacks of `RenderHost` with the context current; the look, codes, states, knots and twin are pure
// values (`PhotonOrchardScene`) built on the caller's thread (here the main actor).
//
// Snapshots and codes (research D1): the drawing owns R03-G17-04's `PhotonSceneCache` of the level and asks it for the
// snapshot at the drawn setting and the look's quality tier. Each part is handed as its drawn copy by
// `OrchardPartCodes.coded(_:snapshot:level:)`, made once per changed mesh by the shared `CodedPartCache`; a prism's
// copy is split into its body and its pointer (`OrchardPartCodes.splitPrism(_:coded:)`), two parts of the shared
// drawing with a program each. An unchanged part keeps its copy and its renderer, a turn rebuilds only the turned
// prism, the flares and the beams whose chains changed, a change of the drawing order rebuilds nothing, and a tier
// change requests the snapshot at the new detail row.
//
// State (research D2, D4): `OrchardStateUniforms(snapshot:level:palette:variety:)` is derived from every handed
// snapshot's records and judgement; per part draw `u_solved`, `u_counts` and its kind's state (`setStates`), a prism by
// its index, a beam by its record. The beat (`setBeat(_:)`, reduced modulo the look's period; 0 under
// `setReduceMotion(true)`) is `u_beat`. A state change or a beat is a uniform only. Drawing reads the level, the
// setting and the snapshot only; it never changes a Core value, so `PhotonOrchardPlay.fingerprint` is untouched.
//
// Code failure (fail closed per part, plan §Fail-closed): a part the coding refuses is drawn lit uncoded (code 0
// everywhere) with its kind's `u_counts` entry 0 in that part's own draw, so every vertex takes the non-emitting case;
// a refused prism is all body, and every other prism keeps its pointer. A beam whose knots are refused is drawn whole
// as the end of a lost beam (at most 0.25). `codeReason` records why; every other part still draws lit and
// `fallbackReason` stays nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) up to the
// shared `LitPartDrawing.retiredLimit` (16). The drawn copies are CPU data and are kept.
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup switch sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `PhotonOrchardGeometryDrawing` (the R03-G17-04 flat drawing) set up on the same context in the same frame; if that
// fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path again.
// A snapshot the cache refuses at `init` is thrown; a later refusal, or a snapshot of another level, sets `sceneReason`
// and keeps the previous picture.
//
// Shared glue (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a `GlowLitScene`, so the forwarded
// switches and counters, the `RenderScene` methods, `litDrawing(of:)` and `apply(_:reduceFlashing:to:)` come from those
// protocols' extensions; this file declares the four public witnesses (`litLifecycle`, `litContent`, `unlitDrawing()`,
// `drawLit(_:content:)`) and the static `glow(of:)`. It holds no blend, cull or sort of its own.
//
// Camera and highlight — feature R03-G17-06 T-R03G1706-037 (US3; research D3, D4; plan §Where the drawing changes;
// contract specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md §Drawing). `camera` replaces the
// authored view in the matrices, the eye, the backdrop centre and the far-to-near order of the bodies; a new order is
// handed over again and rebuilds nothing. The flat fallback gets the same camera when it is made, with every handed
// snapshot and with every change. `setHighlight(_:gain:)` stores the selection in the shared `SelectionHighlight`. The
// first highlight of a kind adds a second copy of all its parts (`OrchardLitKey.variant`) in the variant classes of
// `PhotonOrchardShaders`, and the class order names the variant instead of the base while an object of the kind is
// highlighted: the bodies stay in one class, so the selected one keeps its place in the blending order. Later
// selections write uniforms only. With no camera and no highlight the handed parts, the class order, the programs and
// the uniforms are those of R03-G17-05. Neither setter makes a GL call. `releaseGPU()` drops the copies; a highlight
// that is still on adds them again in the next lit frame.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PhotonOrchardCore
import PhotonOrchardScene
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Photon Orchard part's identity across snapshots (internal; the key of the shared lit part drawing, of
/// `CodedPartCache` and of the tests). A nil kind is the backdrop quad.
///
/// Cost: O(1) to hash and compare. Deterministic.
struct OrchardLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: PhotonPartKind?
    /// The part's index within its kind: the prism, the beam's emitter, or 0.
    let index: Int
    /// True for the pointer split off a prism part; false for its body and every other part.
    let pointer: Bool
    /// True for the copy drawn in a highlight variant class (R03-G17-06); false for the part itself.
    var variant: Bool = false

    /// The key of the full-screen backdrop quad.
    static let backdrop: OrchardLitKey = OrchardLitKey(kind: nil, index: 0, pointer: false)
}

/// Draws a Photon Orchard snapshot lit (backdrop, eight part programs, the shared glow), on the main actor: translucent
/// iridescent prisms over a dark orchard, beams whose hue turns inside every prism with a travelling pulse, crystals
/// and crowns glowing equally in all twelve hues when ripe, dull or warning otherwise; falls back to the flat drawing
/// when a program cannot be built.
///
/// Cost per frame: one draw per part (a prism two) plus the backdrop quad, a clear and a blit. Rebuilds are lazy and
/// limited to changed parts; a look within the same tier, a beat, a camera, a state change or a further highlight of a
/// kind sets uniforms only. Deterministic: the same level, setting, look, palette, variety, beat, camera, highlight,
/// size and context give the same pixels; nothing reads time or randomness.
@MainActor
public final class PhotonOrchardLitDrawing: LitPartRenderScene {
    /// One part's drawn copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<OrchardLitKey>.Entry

    /// The parts drawn uncoded and the beam drawn as lost because its knots were refused, with why, in part order; nil
    /// when every part is coded and every knot table was built. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the last `update(setting:)` or tier change kept the previous picture (the cache refused the snapshot, or it
    /// belongs to another level); nil while the drawn snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera to draw with; nil draws the authored view of the snapshot, bit for bit as R03-G17-05. A change that
    /// alters the prisms' far-to-near order hands the bodies over again in the new order and rebuilds nothing. The flat
    /// fallback gets the same camera. No GL call.
    ///
    /// Range: a camera of the shared orbit; one whose eye is not finite counts as nil. Cost: O(prisms · log prisms).
    /// Deterministic.
    public var camera: OrbitCamera? {
        didSet {
            guard camera != oldValue else { return }
            fallback?.camera = camera
            let order: [Int] = drawnBodyOrder()
            guard order != bodyIndices else { return }
            bodyIndices = order
            publishParts()
        }
    }

    /// The look whose uniforms and quality tier the next frame uses (internal; tests).
    private(set) var look: OrchardLook
    /// The palette whose backdrop the frames draw (from the curriculum entry, `OrchardPalette(name:)`).
    let palette: OrchardPalette
    /// The level's variety (emission, film share and pulse length factors; `OrchardVariety(entry:)`).
    let variety: OrchardVariety
    /// The requested setting of the level (internal; tests).
    private(set) var setting: PhotonSetting
    /// The frame index of the next frame as given to `setBeat(_:)` (any integer; reduced when drawn).
    private(set) var beat: Int = 0
    /// Whether Reduce Motion holds the drawn beat at 0.
    private(set) var reduceMotion: Bool = false
    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    private(set) var reduceFlashing: Bool
    /// The snapshot handed to the shared drawing (the drawn setting at the look's tier).
    private(set) var snapshot: PhotonSceneSnapshot
    /// The state uniforms and knot tables of the drawn snapshot.
    private(set) var states: OrchardStateUniforms
    /// The flat uniform arrays of `states` (`OrchardStateUniforms.uploads`), built once per handed snapshot.
    private var uploads: [String: [Float]]
    /// The keys (pointer false) of the parts drawn uncoded (their count is written 0 in their own draws).
    private(set) var uncodedKeys: Set<OrchardLitKey> = []
    /// The prism indices of the handed bodies in drawing order, far to near (internal; tests).
    private(set) var bodyIndices: [Int] = []

    /// The selected object whose parts draw the highlight (internal; tests); nil for none.
    var highlighted: OrchardSelection? { selectionHighlight.key }
    /// The highlight strength (internal; tests), 0 … 1; 0 while nothing is highlighted.
    var highlightStrength: Double { selectionHighlight.strength }
    /// The kinds whose variant copies are in the handed list (internal; tests): grows with the first highlight of a
    /// kind, emptied by `releaseGPU()`.
    private(set) var variantKinds: Set<PhotonPartKind> = []
    /// The highlighted object and its strength (the shared `SelectionHighlight` rule).
    private var selectionHighlight: SelectionHighlight<OrchardSelection> = SelectionHighlight<OrchardSelection>()
    /// The handed parts of the drawn snapshot but the bodies and the backdrop, in scene order.
    private var opaqueParts: [LitPart<OrchardLitKey>] = []
    /// The handed prism bodies of the drawn snapshot by prism index (drawn in the order of `bodyIndices`).
    private var bodyParts: [Int: LitPart<OrchardLitKey>] = [:]

    /// The shared per-key cache of drawn copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<OrchardLitKey> = CodedPartCache<OrchardLitKey>()
    /// The drawn copies of the drawn snapshot by part key, a prism unsplit under pointer false (internal; tests).
    var coded: [OrchardLitKey: CodedPart] { codedParts.entries }
    /// The number of drawn copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: the class order of the next frames; nil is `OrchardProgram.drawOrder`. A class left out is not drawn
    /// (the elbow test leaves the beam class out). Read every frame; nothing is rebuilt.
    var drawOrderForTesting: [Int]?
    #endif

    /// The level drawn (fixed at `init`).
    private let level: PhotonOrchardLevel
    /// The level's fingerprint, which every drawn snapshot must carry.
    private let fingerprint: String
    /// R03-G17-04's scene cache of the level (snapshots per setting and detail row).
    private let cache: PhotonSceneCache
    /// The shared keyed lit part drawing (label "photon-orchard-lit").
    private let parts: LitPartDrawing<OrchardLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<OrchardLitKey, PhotonOrchardGeometryDrawing>

    /// A drawing of `level` at `setting` with `look` in `palette` and `variety`; `reduceFlashing` is recorded for the
    /// presentation. The snapshot at the look's tier is compiled, coded and its state uniforms derived now; no GPU work
    /// happens before the host's `setup` and first frame.
    ///
    /// Range: any level and setting, a checked look, palette and variety. Cost: one scene compile plus O(part
    /// vertices + records). Deterministic.
    /// - Throws: the cache's `PhotonOrchardSceneError` for a refused first snapshot.
    public init(level: PhotonOrchardLevel, setting: PhotonSetting, look: OrchardLook, palette: OrchardPalette,
                variety: OrchardVariety, reduceFlashing: Bool = false) throws(PhotonOrchardSceneError) {
        let cache: PhotonSceneCache = PhotonSceneCache(level: level)
        let first: PhotonSceneSnapshot = try cache.snapshot(setting: setting, tier: look.tier)
        self.level = level
        self.fingerprint = level.fingerprint
        self.setting = setting
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.snapshot = first
        let states: OrchardStateUniforms = OrchardStateUniforms(snapshot: first, level: level, palette: palette,
                                                                variety: variety)
        self.states = states
        self.uploads = states.uploads
        self.parts = LitPartDrawing<OrchardLitKey>(label: "photon-orchard-lit") { (index: Int) -> LitProgramSource in
            PhotonOrchardShaders.programSource(classIndex: index)
        }
        self.life = LitDrawingLifecycle<OrchardLitKey, PhotonOrchardGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        parts.translucentClasses = OrchardProgram.translucent.union([PhotonOrchardShaders.prismHighlightProgram])
        hand(first)
    }

    /// Replaces the drawn setting: requests the snapshot at the new setting and the look's tier, derives its state
    /// uniforms and hands the parts to the shared drawing; only parts whose mesh changed are coded again (the turned
    /// prism, the flares, the beams whose chains changed), and the next frame rebuilds only their renderers. A refusal
    /// sets `sceneReason` and keeps the previous picture. No GL call is made here.
    ///
    /// Range: any setting. Cost: one cached snapshot, O(changed part vertices + records). Deterministic.
    public func update(setting: PhotonSetting) {
        self.setting = setting
        refresh()
    }

    /// Replaces the look (a governor step). Within the same quality tier only uniforms change; a new tier requests
    /// the snapshot at the new detail row (its changed parts coded and rebuilt). No program is compiled again. The glow
    /// of a wrapping effect scene follows through `apply(_:reduceFlashing:to:)`. No GL call.
    ///
    /// Range: any checked look. Cost: O(1), or one cached snapshot. Deterministic.
    public func setLook(_ look: OrchardLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Sets the beat of the next frame from the caller's frame index; any integer is reduced modulo `look.beatPeriod`
    /// when drawn. A uniform only (nothing is rebuilt, no GL call).
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public func setBeat(_ frameIndex: Int) {
        beat = frameIndex
    }

    /// Turns Reduce Motion on or off: while on, the drawn beat is 0 whatever `setBeat(_:)` was given, so two frames
    /// are bit-identical.
    ///
    /// Range: either value. Cost: O(1). Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene (its glow intensity is halved and the shared
    /// flash limit appended by `EffectScene.applyGlow`). Nothing is rebuilt.
    ///
    /// Range: either value. Cost: O(1). Deterministic.
    public func setReduceFlashing(_ on: Bool) {
        reduceFlashing = on
    }

    /// Highlights a prism, fruit or lantern from the next frame on; nil or a gain of 0 draws the R03-G17-05 picture.
    /// The first highlight of a kind adds that kind's variant copies, built by the next frame; later ones write
    /// uniforms only. No GL call. While the drawing falls back to the flat picture no highlight is drawn.
    ///
    /// Range: any selection and gain (`SelectionHighlight.strength`); an object the snapshot lacks or a merged part
    /// whose codes failed draws none. Cost: O(parts) when the highlight changed. Deterministic.
    public func setHighlight(_ selection: OrchardSelection?, gain: Double) {
        let before: SelectionHighlight<OrchardSelection> = selectionHighlight
        selectionHighlight.set(selection, gain: gain)
        guard selectionHighlight != before, adoptHighlightedKind() else { return }
        publishParts()
    }

    /// The beat a frame draws (internal; tests): 0 under Reduce Motion, else `beat` reduced into
    /// 0 … `look.beatPeriod` − 1. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : PhotonOrchardShaders.reducedBeat(beat, look: look)
    }

    /// Releases every GPU object the drawing holds (part, backdrop and retired renderers with their programs, the
    /// owned target, and the fallback's objects); the next frame rebuilds them from the CPU state. Objects of an ended
    /// context generation are only forgotten. Also run on the system's memory warning between `setup` and `teardown`
    /// and on a context loss. The highlight's variant copies leave the handed list (`variantKinds` is empty); the next
    /// lit frame with a highlight adds its kind again. Idempotent.
    ///
    /// Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
        guard !variantKinds.isEmpty else { return }
        variantKinds = []
        publishParts()
    }

    /// The renderer currently built for part (`kind`, `index`), or for a prism's split pointer with `pointer`; nil when
    /// none is built (internal; tests prove which renderers an update keeps). Cost: O(1).
    func renderer(_ kind: PhotonPartKind, _ index: Int, pointer: Bool = false) -> ShaderMeshRenderer? {
        parts.renderer(for: OrchardLitKey(kind: kind, index: index, pointer: pointer))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: OrchardLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`, `pointer`) is drawn in (internal; tests); nil before it was built.
    /// Cost: O(1).
    func programClass(_ kind: PhotonPartKind, _ index: Int, pointer: Bool = false) -> Int? {
        parts.programClass(for: OrchardLitKey(kind: kind, index: index, pointer: pointer))
    }

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the
    /// backdrop quad and each prism's pointer included), the build counters and the switches. Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<PhotonOrchardGeometryDrawing> { life }

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot. Cost: O(1).
    public var litContent: PhotonSceneSnapshot? { snapshot }

    // MARK: Effect scene

    /// The lit drawing of `level` at `setting` with `look`, `palette` and `variety` wrapped in the shared
    /// `EffectScene` with the tier's glow (`EffectScene.glowWrapped` with `glow(of:)`; `bypassEffects` when the look
    /// has no glow, tier 3); Reduce Flashing halves the intensity and appends the shared flash limit. The drawing is
    /// the scene's `content`.
    ///
    /// Range: as `init`. Cost: as `init`; GPU work starts at the host's `setup`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: PhotonOrchardLevel, setting: PhotonSetting, look: OrchardLook,
                                   palette: OrchardPalette, variety: OrchardVariety,
                                   reduceFlashing: Bool) throws(PhotonOrchardSceneError) -> EffectScene {
        let lit: PhotonOrchardLitDrawing = try PhotonOrchardLitDrawing(level: level, setting: setting, look: look,
                                                                       palette: palette, variety: variety,
                                                                       reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look), reduceFlashing: reduceFlashing)
    }

    // MARK: Codes

    /// The drawn copy of `part` of `snapshot` by `OrchardPartCodes.coded(_:snapshot:level:)` with its failure text (nil
    /// when nothing was refused). Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: PhotonScenePart, snapshot: PhotonSceneSnapshot,
                                 level: PhotonOrchardLevel) -> CodedPart {
        let made: (mesh: Mesh, reason: OrchardLookError?) = OrchardPartCodes.coded(part, snapshot: snapshot,
                                                                                   level: level)
        return CodedPart(source: part.mesh, mesh: made.mesh, failure: made.reason.map { "\($0)" })
    }

    /// The code failures of a pass and the refused knot table joined into `codeReason`: nil when there is neither; a
    /// knot refusal the pass already names is not repeated. Cost: O(text). Deterministic.
    nonisolated static func reason(codes: String?, knots: OrchardLookError?) -> String? {
        guard let knots else { return codes }
        let text: String = "\(knots)"
        guard let codes else { return "knots: \(text)" }
        return codes.contains(text) ? codes : codes + "; knots: \(text)"
    }

    // MARK: Highlight (R03-G17-06)

    /// The part codes the highlight covers in part (`kind`, `index`) of the drawn snapshot (internal; tests): the whole
    /// part (−1 … −1) for the selected prism's body and pointer, 2i … 2i + 1 for a selected fruit in the fruits part,
    /// 2e … 2e + 1 for a selected lantern in the emitters part; nil: the part draws none (nothing selected, another
    /// object, an object or part the snapshot lacks, or a merged part whose codes failed).
    ///
    /// Range: any kind and index. Cost: O(1). Deterministic.
    func highlightCodes(of kind: PhotonPartKind, index: Int) -> ClosedRange<Int>? {
        guard highlightStrength > 0, let selection = highlighted,
              let entry = codedParts[OrchardLitKey(kind: kind, index: index, pointer: false)] else { return nil }
        switch selection {
        case .prism(let prism):
            guard kind == .prism, index == prism else { return nil }
            return HighlightUniforms.wholePart...HighlightUniforms.wholePart
        case .fruit(let fruit):
            guard kind == .fruits, entry.failure == nil, snapshot.fruits.indices.contains(fruit) else { return nil }
            return (2 * fruit)...(2 * fruit + 1)
        case .lantern(let lantern):
            guard kind == .emitters, entry.failure == nil, level.emitterHues.indices.contains(lantern) else {
                return nil
            }
            return (2 * lantern)...(2 * lantern + 1)
        }
    }

    /// The part kind that draws the highlight now; nil when no part does. Cost: O(1). Deterministic.
    private func highlightedKind() -> PhotonPartKind? {
        guard let selection = highlighted else { return nil }
        let part: (kind: PhotonPartKind, index: Int)
        switch selection {
        case .prism(let prism): part = (.prism, prism)
        case .fruit: part = (.fruits, 0)
        case .lantern: part = (.emitters, 0)
        }
        return highlightCodes(of: part.kind, index: part.index) == nil ? nil : part.kind
    }

    /// Adds the highlighted kind to `variantKinds`; true when it was not there, so the caller hands the parts again.
    /// No GL call. Cost: O(1). Deterministic.
    private func adoptHighlightedKind() -> Bool {
        guard let kind = highlightedKind() else { return false }
        return variantKinds.insert(kind).inserted
    }

    // MARK: Snapshots

    /// Brings the handed snapshot to the requested setting and the look's tier; a refusal sets `sceneReason` and keeps
    /// the previous picture. No GL call.
    private func refresh() {
        let next: PhotonSceneSnapshot
        do {
            next = try cache.snapshot(setting: setting, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        hand(next)
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, derives its states, records
    /// `codeReason`); a snapshot of another level sets `sceneReason` and keeps the previous picture. A later change of
    /// setting or tier asks the cache again. Cost: as one hand-over. No GL call.
    func useSnapshotForTesting(_ snapshot: PhotonSceneSnapshot) {
        hand(snapshot)
    }
    #endif

    /// Refuses a snapshot of another level (`sceneReason`, the previous picture stays); else derives the state
    /// uniforms, codes the parts whose mesh changed, splits the prisms, hands the opaque parts in scene order, the
    /// bodies far to near from the camera's eye and the backdrop quad to the shared drawing, records `codeReason` and
    /// the uncoded keys and updates the fallback. No GL call.
    private func hand(_ snapshot: PhotonSceneSnapshot) {
        guard snapshot.levelFingerprint == fingerprint else {
            sceneReason = "scene: snapshot of another level"
            return
        }
        sceneReason = nil
        states = OrchardStateUniforms(snapshot: snapshot, level: level, palette: palette, variety: variety)
        uploads = states.uploads
        let level: PhotonOrchardLevel = self.level
        let pass: CodedPartCache<OrchardLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: PhotonScenePart) -> OrchardLitKey in
                OrchardLitKey(kind: part.kind, index: part.index, pointer: false)
            },
            source: { (part: PhotonScenePart) -> Mesh in part.mesh },
            label: { (part: PhotonScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: PhotonScenePart) -> CodedPart in
                Self.code(part, snapshot: snapshot, level: level)
            })
        var list: [LitPart<OrchardLitKey>] = []
        list.reserveCapacity(2 * snapshot.parts.count)
        var bodies: [Int: LitPart<OrchardLitKey>] = [:]
        var uncoded: Set<OrchardLitKey> = []
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            let key: OrchardLitKey = OrchardLitKey(kind: part.kind, index: part.index, pointer: false)
            if entry.failure != nil { uncoded.insert(key) }
            guard part.kind == .prism else {
                list.append(LitPart(key: key, mesh: entry.mesh, programClass: OrchardProgram(kind: part.kind).rawValue))
                continue
            }
            let split: (body: Mesh, pointer: Mesh?) = OrchardPartCodes.splitPrism(entry.mesh,
                                                                                  coded: entry.failure == nil)
            bodies[part.index] = LitPart(key: key, mesh: split.body, programClass: OrchardProgram.prism.rawValue)
            if let pointer = split.pointer {
                list.append(LitPart(key: OrchardLitKey(kind: .prism, index: part.index, pointer: true), mesh: pointer,
                                    programClass: OrchardProgram.pointers.rawValue))
            }
        }
        codeReason = Self.reason(codes: pass.failureReason, knots: states.knotReason)
        uncodedKeys = uncoded
        self.snapshot = snapshot
        opaqueParts = list
        bodyParts = bodies
        bodyIndices = drawnBodyOrder()
        _ = adoptHighlightedKind()
        publishParts()
        fallback?.camera = camera
        fallback?.update(snapshot)
    }

    /// The indices of the handed bodies far to near from the eye of the drawn camera (`OrchardPartCodes.bodyOrder`).
    /// Cost: O(prisms · log prisms). Deterministic.
    private func drawnBodyOrder() -> [Int] {
        let eye: Vec3 = PhotonOrchardGeometryDrawing.drawnCamera(camera, snapshot: snapshot).eye
        return OrchardPartCodes.bodyOrder(snapshot: snapshot, level: level, eye: eye)
            .filter { bodyParts[$0] != nil }
    }

    /// Hands the parts to the shared drawing: the opaque parts in scene order, the bodies in the order of
    /// `bodyIndices`, the backdrop quad and then, for each kind in `variantKinds`, the same parts once more in the same
    /// order with their variant key and class. A renderer is built only for a new key or a changed mesh. No GL call.
    /// Cost: O(parts). Deterministic.
    private func publishParts() {
        var list: [LitPart<OrchardLitKey>] = opaqueParts
        for index in bodyIndices {
            if let body = bodyParts[index] { list.append(body) }
        }
        list.append(LitPart(key: OrchardLitKey.backdrop, mesh: PhotonOrchardShaders.backdropMesh,
                            programClass: PhotonOrchardShaders.backdropProgram))
        if !variantKinds.isEmpty {
            var copies: [LitPart<OrchardLitKey>] = []
            for part in list {
                guard let kind = part.key.kind, variantKinds.contains(kind),
                      let variant = PhotonOrchardShaders.highlightVariant(of: part.programClass) else { continue }
                var key: OrchardLitKey = part.key
                key.variant = true
                copies.append(LitPart(key: key, mesh: part.mesh, programClass: variant))
            }
            list += copies
        }
        parts.update(list)
    }

    /// The class order of the next frame: the test seam's, else `OrchardProgram.drawOrder`; while an object is
    /// highlighted each class of its kind (a prism: bodies and pointers) is replaced, at its place, by its variant.
    /// Cost: O(classes). Deterministic.
    private func classOrder() -> [Int] {
        var order: [Int] = OrchardProgram.drawOrder
        #if DEBUG || VISUALCORE_AUTOMATION
        if let drawOrderForTesting { order = drawOrderForTesting }
        #endif
        guard let kind = highlightedKind(), variantKinds.contains(kind) else { return order }
        var switched: Set<Int> = [OrchardProgram(kind: kind).rawValue]
        if kind == .prism { switched.insert(OrchardProgram.pointers.rawValue) }
        return order.map { (program: Int) -> Int in
            guard switched.contains(program) else { return program }
            return PhotonOrchardShaders.highlightVariant(of: program) ?? program
        }
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`), with this drawing's camera. Cost: O(parts). Deterministic.
    public func unlitDrawing() -> PhotonOrchardGeometryDrawing? {
        let flat: PhotonOrchardGeometryDrawing = PhotonOrchardGeometryDrawing(snapshot: snapshot)
        flat.camera = camera
        return flat
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// the backdrop with depth writes off, the palette's gradient, its centre (the projected bounds centre) and half
    /// diagonal; each part with the look, the camera, the beat and its own state (a prism by its index, a beam by its
    /// knots), an uncoded part's count written 0, and in a variant class (R03-G17-06) the highlight's strength and
    /// codes, strength 0 for every part but the selected object's; the prism bodies last, translucent, in the handed
    /// order. Called by the shared lifecycle after it synced the parts (`LitPartRenderScene`). A highlight whose copies
    /// `releaseGPU()` dropped hands them again first, and the shared draw's own sync builds them.
    ///
    /// Cost: one draw per part plus the backdrop; at most O(32) uniform array floats per draw. Deterministic.
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: PhotonSceneSnapshot) throws {
        if adoptHighlightedKind() { publishParts() }
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = PhotonOrchardGeometryDrawing.drawnCamera(self.camera, snapshot: snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(snapshot.boundsCentre,
                                                              viewProjection: cameraFrame.viewProjection,
                                                              width: width, height: height)
        let halfDiagonal: Float = RadialBackdropFrame.halfDiagonal(width: width, height: height)
        let look: OrchardLook = self.look
        let variety: OrchardVariety = self.variety
        let palette: OrchardPalette = self.palette
        let arrays: [String: [Float]] = uploads
        let uncoded: Set<OrchardLitKey> = uncodedKeys
        let drawn: Int = drawnBeat()
        try parts.draw(context: context, order: classOrder()) { key, classIndex, program in
            guard let kind = key.kind, classIndex != PhotonOrchardShaders.backdropProgram else {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                PhotonOrchardShaders.setBackdrop(program, look: look, palette: palette, centre: centre,
                                                 halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            PhotonOrchardShaders.setLookUniforms(program, look: look, variety: variety)
            LitProgramUniforms.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            PhotonOrchardShaders.setBeat(program, beat: drawn, look: look)
            let part: OrchardLitKey = OrchardLitKey(kind: kind, index: key.index, pointer: false)
            PhotonOrchardShaders.setStates(program, uploads: arrays, kind: kind, index: key.index,
                                           uncoded: uncoded.contains(part))
            guard key.variant else { return }
            // Every draw of a variant writes its strength, so none inherits the shared program's last value.
            if let codes = highlightCodes(of: kind, index: key.index) {
                HighlightUniforms.set(program, strength: highlightStrength, codes: codes)
            } else {
                HighlightUniforms.set(program, strength: 0)
            }
        }
    }
}

extension PhotonOrchardLitDrawing: GlowLitScene {
    /// The tier's shared glow setting (nil at tier 3) (`GlowLitScene`: `litDrawing(of:)` and
    /// `apply(_:reduceFlashing:to:)`, a governor step, come from its extension; the requirement is static).
    ///
    /// Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: OrchardLook) -> GlowSetting? {
        look.glow
    }
}
#endif
