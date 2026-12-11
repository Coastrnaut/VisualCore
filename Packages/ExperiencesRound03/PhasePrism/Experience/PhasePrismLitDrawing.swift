// PhasePrismLitDrawing — feature R03-G08-05 T-R03G0805-013 (agent C) (FR-R03G0805-001 … 004, 007, 009, 011;
// research D1 … D6; plan §Context lifecycle, §CPU renderer isolation; contracts/look.md §Phase Prism (iOS)). Draws one
// Phase Prism level at one setting lit through the shared keyed lit part drawing `LitPartDrawing<PrismLitKey>` of
// VisualCoreRendering: one `ShaderMeshRenderer` per part with its program class's program (`PhasePrismShaders`,
// `PP_PROGRAM` 0 frame, 1 cages, 2 chambers, 3 sources, 4 rings, 5 lights), plus one full-screen backdrop quad
// (program class 6), into the shared drawing's owned colour and depth target cleared black, opaque, depth test LESS,
// in the order backdrop (depth writes off), frame, cages, chambers, sources, rings, lights, then blitted to
// `context.framebuffer`. The camera is the given one, or `PhasePrismSceneCompiler.camera` of the drawn snapshot (as
// the flat drawing frames it) when none is given. The backdrop's centre `u_centre` is the projection of the
// snapshot's `boundsCentre` in framebuffer pixels and `u_halfDiagonal` half the framebuffer diagonal
// (`RadialBackdropFrame`), its colours the palette's gradient (`PrismLook.backdrop(_:)`). `effectScene(...)` wraps the
// drawing in the shared `EffectScene` with the look's glow (`EffectScene.glowWrapped`; for a look of
// `PrismLookTable.standard` its graph is `PrismLookTable.glowGraph(tier:reduceFlashing:)`).
//
// Snapshots and codes (research D1): the drawing owns a `PrismSceneCache` of the level (R03-G08-04) and asks it for
// the snapshot at the drawn setting and the look's quality tier. Each part is handed as its coded copy by the per-part
// rule `PrismPartCodes.coded(_:snapshot:level:)` (so that it equals `PrismPartCodes.codedParts`): lights with facet
// codes ÷ 64, rings ÷ 32, cages ÷ 16, chambers and sources with piece codes ÷ 8; the frame unchanged. A copy is kept
// per part key with the mesh it was made from (the shared `CodedPartCache`) and is made again only when that part's
// mesh changed, so a setting change codes only the lights, the turned chambers and the sources whose harmonic changed
// (the frame, rings and cages keep their copies), and the shared drawing rebuilds only those renderers.
//
// State (research D2): `PrismStateUniforms(snapshot:level:palette:)` is derived from every handed snapshot's records;
// per light draw the packet's 48 intensities `u_intensity` and its colour `u_packet` (the light's index is its
// packet), per source draw its colour, per chamber draw its dial `u_dial`, per rings draw the ring flags `u_rings`, per
// cages draw the cage flags `u_cages`, and on every draw the solved flag `u_solved` and the grid `u_layers`, `u_lanes`.
// The beat (`setBeat(_:)`, reduced mod the look's period; 0 under `setReduceMotion(true)`) is `u_beat`. A state change
// or a beat is a uniform only. Drawing reads the level, the setting and the snapshot only; it never changes a Core
// value, so the play fingerprint is untouched.
//
// Code failure (fail closed per part): a part the coding refuses is drawn lit with uv.x 0 on every vertex
// (`VertexCode.uncoded`: code 0, so a light draws metal, a ring dim, a cage dark, a chamber all glass and a source all
// emitter; never a false glow) and `codeReason` records why; every other part still draws lit and `fallbackReason`
// stays nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared one (16).
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `PhasePrismGeometryDrawing` (the R03-G08-04 flat drawing) set up on the same context, in the same frame; if that
// fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path again. A
// snapshot the cache refuses at `init` is thrown; later refusals set `sceneReason` and keep the previous picture.
//
// Shared glue (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a `GlowLitScene`, so the forwarded
// switches and counters (`fallbackReason`, `fallback`, `gpuParts`, `partBuilds`, `programBuilds`, `retiredCount`,
// `failSetupForTesting`, `failAfterBuildsForTesting`), the `RenderScene` methods, `litDrawing(of:)` and
// `apply(_:reduceFlashing:to:)` come from those protocols' extensions.
//
// Highlight — feature R03-G08-06 T-R03G0806-025 (agent F) (FR-R03G0806-006; SC-R03G0806-007; research D6;
// data-model.md §Highlight coverage; contracts/interaction.md §PhasePrismExperience (iOS)): `setHighlight(_:gain:)`
// stores the selection in a shared `SelectionHighlight<PrismSelection>` (strength `SelectionHighlight.strength(gain)`).
// A selected chamber dial i draws chamber part i in the chambers highlight variant 8 and a selected harmonic dial of
// packet p source part p in the sources variant 9, both over the whole part (code −1, `HighlightUniforms.wholePart`);
// a selected ring r draws the rings part in the rings variant 10 with code r + 1; a selected cage t the cages part in
// the cages variant 7 with code t + 1. Only the highlighted part changes class (the shared drawing rebuilds just its
// renderer; its coded mesh is kept); with nothing selected every part keeps its R03-G08-05 class and the picture is
// unchanged. `setHighlight` makes no GL call; every draw of a variant class writes `u_highlight` and `u_highlightCode`
// through `HighlightUniforms.set(_:strength:code:)` (`PhasePrismShaders.setHighlight`). A ring or cage index the drawn
// snapshot does not carry, or a chamber or source no part has, highlights nothing. The flat fallback draws no
// highlight.
//
// Clues and celebration — feature R03-G08-07 T-R03G0807-017 (agent F) (FR-R03G0807-008; US4; research D4, D9; plan
// §Per-fragment clue, §Celebration; contracts/guide.md §PhasePrismExperience (iOS)):
// - `setClues(_:)` stores the clue switch; while on, the cages, source, rings and light parts are published in their
//   clue classes 11, 12, 13 and 14 (`PhasePrismShaders.clueVariant(of:)`), or 15, 16 and 17 while the cages, a source
//   or the rings are highlighted, and every clue draw writes the four `SurfaceClueUniforms`
//   (`PhasePrismShaders.setClue`) with its part's mark and cell (`clueKind(for:)`): a source or light of packet p the
//   mark of `.packet(p)` (cell 0.10); the rings the mark of `.ringDim` and the ring cell 0.06, the cages that of
//   `.cageDark` and the cage cell 0.05 (their variants choose diamond solid or stripes and plus crosshatch or dots per
//   fragment from `u_rings` and `u_cages`, the records `PrismClueSet.ringKinds` and `cageKinds` read); a packet
//   outside 0 … `PrismStateUniforms.maxPackets` − 1 writes the clue off. The frame, the chambers and the backdrop
//   carry no clue; with the clues off every part keeps its R03-G08-06 class and picture. The flat fallback draws no
//   clue.
// - `setCelebration(factor:)` stores the solve celebration factor (`GuideCelebration`, clamped to 1 … 2, non-finite
//   1); every part draw writes `u_bead` with the solved gain × factor and `u_core` with the ring core × factor after
//   the look's (`PhasePrismShaders.setCelebration`), so the light glow of the solved crystal rises; factor 1 writes
//   the look's unchanged values.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PhasePrismCore
import PhasePrismScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Phase Prism part's identity across snapshots: its kind and its index within the kind (internal; the key of
/// the shared lit part drawing and of the tests). A nil kind is the backdrop quad.
struct PrismLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: PrismPartKind?
    /// The part's index: the chamber for chambers, the packet for sources and lights, 0 for the frame, rings, cages
    /// and the backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: PrismLitKey = PrismLitKey(kind: nil, index: 0)
}

/// Draws a Phase Prism level at a setting lit by a `PrismLook` through the shared OpenGL ES path with depth testing
/// over a radial backdrop in the level's palette: packet-coloured beads glowing with each facet's exact intensity and
/// a shimmer travelling down the crystal, gold rings that blaze when their bead is full, red cages where a packet
/// lights a trap, frosted chamber glass whose film shows the dial, packet-coloured sources and lit steel for the frame
/// and marks, on the main thread; falls back to the flat drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a state change sets uniforms only. Deterministic: the same
/// level, setting, look, palette, beat, camera, size and context give the same pixels; nothing reads time or
/// randomness.
@MainActor
public final class PhasePrismLitDrawing: LitPartRenderScene {
    /// One part's coded copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<PrismLitKey>.Entry

    /// Why at least one part is drawn with code 0 (uv.x 0 on every vertex) instead of its codes, as "codes: <kind>
    /// <index>: <error>; …" in part order; nil while every part is coded. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture is kept); nil while the drawn
    /// snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `PhasePrismSceneCompiler.camera`. The flat
    /// fallback always uses `PhasePrismSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: PrismLook

    /// The palette whose backdrop the next frame draws (from the curriculum entry, `PrismPalette(name:)`).
    public let palette: PrismPalette

    /// The requested setting of the level.
    public private(set) var setting: PrismSetting

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The snapshot handed to the shared drawing (the drawn setting at the look's tier). Cost: O(1).
    public private(set) var snapshot: PrismSceneSnapshot

    /// The state uniforms of the drawn snapshot (`PrismStateUniforms(snapshot:level:palette:)`). Cost: O(1).
    public private(set) var states: PrismStateUniforms

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the
    /// backdrop quad included), the build counters (the parts are built in snapshot order, the backdrop quad last;
    /// `programBuilds` counts the six part classes, the backdrop and each highlight variant in use) and the seams.
    /// Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<PhasePrismGeometryDrawing> { life }

    /// The shared per-key cache of coded part copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<PrismLitKey> = CodedPartCache<PrismLitKey>()
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    var coded: [PrismLitKey: CodedPart] { codedParts.entries }
    /// The number of coded copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }
    /// Whether the cages, sources, rings and lights draw their colour-independent clues (internal; tests;
    /// T-R03G0807-017); set by `setClues(_:)`.
    private(set) var cluesOn: Bool = false
    /// The solve celebration factor of every part draw (internal; tests; T-R03G0807-017), 1 … 2 (1 while nothing is
    /// celebrated); set by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1
    /// The selected dial, ring or cage whose part draws the highlight (internal; tests); nil for none. Set by
    /// `setHighlight(_:gain:)`.
    var highlighted: PrismSelection? { selectionHighlight.key }
    /// The highlight strength (internal; tests), 0 … 1 (0 while nothing is highlighted).
    var highlightStrength: Double { selectionHighlight.strength }

    /// The highlighted selection and its strength (R03-G08-06: the shared `SelectionHighlight` rule).
    private var selectionHighlight: SelectionHighlight<PrismSelection> = .init()
    /// The parts last handed to the shared drawing in their base program classes (`publishParts` moves the
    /// highlighted one to its variant).
    private var handed: [LitPart<PrismLitKey>] = []

    private let level: PhasePrismLevel
    private var cache: PrismSceneCache
    private let parts: LitPartDrawing<PrismLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<PrismLitKey, PhasePrismGeometryDrawing>

    /// A lit drawing of `level` at `setting` with `look` over the backdrop of `palette`; `reduceFlashing` is recorded
    /// for the presentation. The snapshot at the look's tier is compiled, coded and its state uniforms derived now; no
    /// GPU work happens before the host's `setup` and first frame. Cost: one scene compile plus O(part vertices +
    /// facets + rings + cages).
    /// - Throws: the `PhasePrismSceneError` of the scene cache when it refuses the setting or the tier.
    public init(level: PhasePrismLevel, setting: PrismSetting, look: PrismLook, palette: PrismPalette,
                reduceFlashing: Bool = false) throws {
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        let first: PrismSceneSnapshot = try cache.snapshot(setting: setting, tier: look.tier)
        self.level = level
        self.setting = setting
        self.look = look
        self.palette = palette
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.snapshot = first
        self.states = PrismStateUniforms(snapshot: first, level: level, palette: palette)
        self.parts = LitPartDrawing<PrismLitKey>(label: "phase-prism-lit") { classIndex in
            PhasePrismShaders.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<PrismLitKey, PhasePrismGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(first)
    }

    /// Replaces the drawn setting: requests the snapshot at the new setting and the look's tier, derives its state
    /// uniforms and hands the parts to the shared drawing; only parts whose mesh changed are coded again (lights,
    /// turned chambers, sources whose harmonic changed), and the next frame rebuilds only their renderers. A refusal
    /// sets `sceneReason` and keeps the previous picture. No GL call is made here. Cost: one cached snapshot,
    /// O(changed part vertices + facets + rings + cages).
    public func update(setting: PrismSetting) {
        self.setting = setting
        refresh()
    }

    /// Replaces the look. Within the same quality tier only uniforms change; a new tier requests the snapshot at the
    /// new quality tier (only parts whose detail changed are coded and rebuilt). Cost: O(1), or one cached snapshot.
    public func setLook(_ look: PrismLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Sets the beat of the next frame (research D4): the caller's frame index; any integer is reduced mod
    /// `look.beatPeriod` when drawn. A uniform only (nothing is rebuilt, no GL call). Cost: O(1). Deterministic.
    public func setBeat(_ beat: Int) {
        self.beat = beat
    }

    /// Turns Reduce Motion on or off: while on, the drawn beat is 0 whatever `setBeat(_:)` was given, so two frames
    /// are bit-identical. Cost: O(1). Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene. Nothing is rebuilt. Cost: O(1).
    public func setReduceFlashing(_ reduceFlashing: Bool) {
        self.reduceFlashing = reduceFlashing
    }

    /// Highlights `selection` with strength `SelectionHighlight.strength(gain)` from the next frame on (R03-G08-06
    /// FR-R03G0806-006; research D6: `PrismInputSettings.highlightGain`): a chamber dial i its chamber part in the
    /// variant class 8 and a harmonic dial of packet p its source part in the variant class 9, both whole (code −1); a
    /// ring r the rings part in the variant class 10 with code r + 1; a cage t the cages part in the variant class 7
    /// with code t + 1. nil, a non-finite or non-positive gain highlights nothing (the R03-G08-05 parts, classes and
    /// picture bit for bit); an index no part carries highlights nothing. Only the part whose highlight changed is
    /// handed again (no mesh is coded again, only its renderer is rebuilt on the next frame); no GL call is made here.
    /// While the drawing falls back to the flat picture no highlight is drawn.
    ///
    /// Range: any selection and gain. Cost: O(parts) when the highlight changed, else O(1). Deterministic.
    public func setHighlight(_ selection: PrismSelection?, gain: Double) {
        let before: SelectionHighlight<PrismSelection> = selectionHighlight
        selectionHighlight.set(selection, gain: gain)
        if selectionHighlight != before, !handed.isEmpty { publishParts() }
    }

    /// Turns the colour-independent clues on or off from the next frame on (R03-G08-07 FR-R03G0807-008; research D4,
    /// D9; T-R03G0807-017): while on, every source emitter and every bead of packet p draws the packet's mark
    /// (circle solid, triangle stripes, square dots for packets 1 … 3), every ring bead diamond solid while full and
    /// diamond stripes otherwise, every cage plus crosshatch while lit and plus dots while dark; the cages in clue
    /// class 11, the sources in 12, the rings in 13 and the lights in 14 (15, 16, 17 for a highlighted cages, source
    /// or rings part); the frame and the chambers draw none. Only those parts change class (the shared drawing
    /// rebuilds just their renderers; the meshes stay coded); no GL call is made here, and while the drawing falls back
    /// to the flat picture no clue is drawn.
    ///
    /// Range: `on` false gives the R03-G08-06 classes and picture bit for bit. Cost: O(parts) when it changes, O(1)
    /// otherwise. Deterministic.
    public func setClues(_ on: Bool) {
        guard on != cluesOn else { return }
        cluesOn = on
        if !handed.isEmpty { publishParts() }
    }

    /// Sets the solve celebration glow from the next frame on (R03-G08-07 plan §Celebration; T-R03G0807-017): every
    /// part draw writes its bead gain `u_bead` = (`look.beadBase`, `look.beadSpan`, `look.solvedGain` · factor) and
    /// its cores `u_core` = (`look.ringCore` · factor, `look.sourceCore`, `look.pointerCore`), so the solved beads and
    /// the full rings brighten; `GuideCelebration` supplies the factor frame by frame. A uniform only: nothing is
    /// rebuilt and no GL call is made here.
    ///
    /// Range: a non-finite factor gives 1; others are clamped to 1 … 2; 1 writes the look's unchanged values.
    /// Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = PhasePrismShaders.celebrationFactor(factor)
    }

    /// The clue kind whose mark and cell a clue draw of part `key` writes (internal; tests; T-R03G0807-017): a source
    /// or light of packet p `.packet(p)` while 0 ≤ p < `PrismStateUniforms.maxPackets`; the rings `.ringDim` and the
    /// cages `.cageDark` (their variants choose the mark per fragment, so only the cell is read); nil for every other
    /// part, the backdrop and a packet outside the range (the clue is then written off). Cost: O(1). Deterministic.
    nonisolated static func clueKind(for key: PrismLitKey) -> PrismClueKind? {
        guard let kind = key.kind else { return nil }
        switch kind {
        case .source, .light:
            guard key.index >= 0, key.index < PrismStateUniforms.maxPackets else { return nil }
            return .packet(key.index)
        case .rings:
            return .ringDim
        case .cages:
            return .cageDark
        case .frame, .chamber:
            return nil
        }
    }

    /// The highlight a draw of part (`kind`, `index`) writes (internal; tests): `highlight(_:strength:key:level:
    /// snapshot:)` of the current selection over the handed snapshot. Cost: O(1).
    func highlight(kind: PrismPartKind, index: Int) -> (strength: Double, code: Int) {
        Self.highlight(selectionHighlight.key, strength: selectionHighlight.strength,
                       key: PrismLitKey(kind: kind, index: index), level: level, snapshot: snapshot)
    }

    /// The highlight of a part that draws none: strength 0 over the whole part (−1).
    nonisolated static let noHighlight: (strength: Double, code: Int) = (0, HighlightUniforms.wholePart)

    /// The highlight of part `key` under `selection` at `strength` over `snapshot` (data-model.md §Highlight
    /// coverage): chamber part i for `.dial(.chamber(i))` and source part p for `.dial(.harmonic(packet: p))`, the
    /// whole part (−1); the rings part for `.ring(r)` with code r + 1 when r is one of the snapshot's rings and
    /// r + 1 < `PrismPartCodes.ringScale`; the cages part for `.cage(t)` with code t + 1 when t is one of the level's
    /// traps and t + 1 < `PrismPartCodes.cageScale`; `noHighlight` for every other part, the backdrop, a strength of
    /// 0 and nothing selected.
    ///
    /// Range: strength 0 … 1 as given; code −1 or 1 … scale − 1. Cost: O(1). Deterministic.
    nonisolated static func highlight(_ selection: PrismSelection?, strength: Double, key: PrismLitKey,
                                      level: PhasePrismLevel,
                                      snapshot: PrismSceneSnapshot) -> (strength: Double, code: Int) {
        guard let selection, strength > 0, let kind = key.kind else { return noHighlight }
        switch selection {
        case .dial(.chamber(let chamber)):
            guard kind == .chamber, key.index == chamber else { return noHighlight }
            return (strength, HighlightUniforms.wholePart)
        case .dial(.harmonic(packet: let packet)):
            guard kind == .source, key.index == packet else { return noHighlight }
            return (strength, HighlightUniforms.wholePart)
        case .ring(let ring):
            guard kind == .rings, ring >= 0, ring < snapshot.rings.count,
                  ring + 1 < PrismPartCodes.ringScale else { return noHighlight }
            return (strength, ring + 1)
        case .cage(let trap):
            guard kind == .cages, trap >= 0, trap < level.traps.count,
                  trap + 1 < PrismPartCodes.cageScale else { return noHighlight }
            return (strength, trap + 1)
        }
    }

    /// The beat a frame writes as `u_beat` (internal; tests): 0 under Reduce Motion, else `beat` reduced into
    /// 0 … `look.beatPeriod` − 1. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod)
    }

    /// Releases every GPU object the drawing holds (part, backdrop and retired renderers, the owned target, and the
    /// fallback's objects); the next frame rebuilds them from the CPU state. Objects of an ended context generation
    /// are only forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: PrismPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: PrismLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: PrismLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`) is drawn in (internal; tests); nil before the part was built.
    /// Cost: O(1).
    func programClass(_ kind: PrismPartKind, _ index: Int) -> Int? {
        parts.programClass(for: PrismLitKey(kind: kind, index: index))
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: its glow setting's graph (the emissive pass, plus the shared flash limit pass with
    /// half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no glow. For a look of
    /// `PrismLookTable.standard` this equals `PrismLookTable.glowGraph(tier: look.tier, reduceFlashing:)` or the
    /// pass-through graph at tier 3. Cost: O(1). Deterministic.
    public static func graph(look: PrismLook, reduceFlashing: Bool) -> EffectGraphDescription {
        EffectScene.glowGraph(look.glow, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing of `level` at `setting` with `look` and `palette` wrapped in the shared `EffectScene` with the
    /// look's glow graph (`EffectScene.glowWrapped`); `bypassEffects` is set when the look has no glow; the scene's
    /// own limiter stays off (the graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    /// Cost: as `init`; GPU work starts at the host's `setup`.
    /// - Throws: what `init` throws.
    public static func effectScene(level: PhasePrismLevel, setting: PrismSetting, look: PrismLook,
                                   palette: PrismPalette, reduceFlashing: Bool) throws -> EffectScene {
        let lit: PhasePrismLitDrawing = try PhasePrismLitDrawing(level: level, setting: setting, look: look,
                                                                 palette: palette, reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: look.glow, reduceFlashing: reduceFlashing)
    }

    // MARK: RenderScene

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot. The `RenderScene` methods come from
    /// `LitPartRenderScene`: the black clear, the backdrop, then frame, cages, chambers, sources, rings and lights
    /// with depth testing, then the colour blit; the flat drawing while falling back. Cost: O(1).
    public var litContent: PrismSceneSnapshot? { snapshot }

    // MARK: Codes

    /// A part's mesh with uv.x 0 on every vertex and uv.y kept (code 0). Cost: O(vertices). Deterministic.
    nonisolated static func neutral(_ mesh: Mesh) -> Mesh {
        VertexCode.uncoded(mesh)
    }

    /// The coded copy of `part` of `snapshot` by the shared per-part rule `PrismPartCodes.coded(_:snapshot:level:)`
    /// (so that it equals `PrismPartCodes.codedParts`); the frame (no copy) keeps its mesh; a refused part gets
    /// `neutral(_:)` and its failure text. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: PrismScenePart, snapshot: PrismSceneSnapshot,
                                 level: PhasePrismLevel) -> CodedPart {
        do throws(PrismLookError) {
            let mesh: Mesh = try PrismPartCodes.coded(part, snapshot: snapshot, level: level) ?? part.mesh
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: neutral(part.mesh), failure: "\(error)")
        }
    }

    /// The backdrop centre `u_centre` in framebuffer pixels: `centre` projected by `viewProjection` into a `width` ×
    /// `height` framebuffer (origin bottom left, as `gl_FragCoord`); the frame's centre when the point lies at or
    /// behind the eye. Cost: O(1). Deterministic.
    nonisolated static func backdropCentre(_ centre: Vec3, viewProjection: Mat4, width: Int,
                                           height: Int) -> SIMD2<Float> {
        RadialBackdropFrame.centre(centre, viewProjection: viewProjection, width: width, height: height)
    }

    /// Half the diagonal of a `width` × `height` framebuffer in pixels, `u_halfDiagonal`. Cost: O(1). Deterministic.
    nonisolated static func halfDiagonal(width: Int, height: Int) -> Float {
        RadialBackdropFrame.halfDiagonal(width: width, height: height)
    }

    // MARK: Snapshots

    /// Brings the handed snapshot to the requested setting and the look's tier; a refusal sets `sceneReason` and keeps
    /// the previous picture.
    private func refresh() {
        let next: PrismSceneSnapshot
        do {
            next = try cache.snapshot(setting: setting, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        sceneReason = nil
        hand(next)
    }

    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, derives its states, records
    /// `codeReason`); a later change of setting or tier asks the cache again. Cost: as one hand-over. No GL call.
    func useSnapshotForTesting(_ snapshot: PrismSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }

    /// Derives the state uniforms of the snapshot, codes the parts whose mesh changed, hands the coded copies in scene
    /// order and the backdrop quad last to the shared drawing, records `codeReason` and updates the fallback.
    /// No GL call.
    private func hand(_ snapshot: PrismSceneSnapshot) {
        states = PrismStateUniforms(snapshot: snapshot, level: level, palette: palette)
        let level: PhasePrismLevel = self.level
        let pass: CodedPartCache<PrismLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: PrismScenePart) -> PrismLitKey in PrismLitKey(kind: part.kind, index: part.index) },
            source: { (part: PrismScenePart) -> Mesh in part.mesh },
            label: { (part: PrismScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: PrismScenePart) -> CodedPart in
                Self.code(part, snapshot: snapshot, level: level)
            })
        var list: [LitPart<PrismLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            list.append(LitPart(key: PrismLitKey(kind: part.kind, index: part.index), mesh: entry.mesh,
                                programClass: PhasePrismShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: PrismLitKey.backdrop, mesh: PhasePrismShaders.backdropMesh,
                            programClass: PhasePrismShaders.backdropProgram))
        codeReason = pass.failureReason
        self.snapshot = snapshot
        handed = list
        publishParts()
        fallback?.update(snapshot)
    }

    /// Hands the coded parts to the shared drawing, the highlighted part (strength > 0 over the handed snapshot) in
    /// its program's highlight variant class (`PhasePrismShaders.highlightVariant(of:)`) and every other in its base
    /// class (R03-G08-06); while the clues are on, the cages, source, rings and light parts then move to their clue
    /// variant (1 → 11, 3 → 12, 4 → 13, 5 → 14, 7 → 15, 9 → 16, 10 → 17; R03-G08-07 T-R03G0807-017). With nothing
    /// highlighted and the clues off the list is the handed one unchanged. No GL call. Cost: O(parts).
    private func publishParts() {
        let selection: PrismSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        let level: PhasePrismLevel = self.level
        let snapshot: PrismSceneSnapshot = self.snapshot
        let cluesOn: Bool = self.cluesOn
        parts.update(handed.map { (part: LitPart<PrismLitKey>) -> LitPart<PrismLitKey> in
            var programClass: Int = part.programClass
            if Self.highlight(selection, strength: strength, key: part.key, level: level,
                              snapshot: snapshot).strength > 0 {
                programClass = PhasePrismShaders.highlightVariant(of: programClass)
            }
            if cluesOn { programClass = PhasePrismShaders.clueVariant(of: programClass) }
            guard programClass != part.programClass else { return part }
            return LitPart(key: part.key, mesh: part.mesh, programClass: programClass)
        })
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`).
    public func unlitDrawing() -> PhasePrismGeometryDrawing? {
        PhasePrismGeometryDrawing(snapshot: snapshot)
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// the look and the solved flag on every draw; the backdrop with depth writes off, its centre and half diagonal;
    /// parts with depth writes on, camera, beat and grid; the cages their flags, each chamber its dial, each source its
    /// packet's colour, the rings their flags, each light its packet's colour and 48 intensities; a highlight variant
    /// (R03-G08-06) its base class's uniforms and its highlight strength and code; every part (R03-G08-07) the
    /// celebrated bead gain and cores, and a clue variant its base class's uniforms and the clue uniforms of its part's
    /// mark and cell. Called by the shared lifecycle after it synced the parts (`LitPartRenderScene`).
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: PrismSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? PhasePrismSceneCompiler.camera(snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = Self.backdropCentre(snapshot.boundsCentre,
                                                       viewProjection: cameraFrame.viewProjection,
                                                       width: width, height: height)
        let halfDiagonal: Float = Self.halfDiagonal(width: width, height: height)
        let look: PrismLook = self.look
        let palette: PrismPalette = self.palette
        let beat: Int = drawnBeat()
        let state: PrismStateUniforms = states
        let layers: Int = level.layers, lanes: Int = level.lanes
        let drawnLevel: PhasePrismLevel = level
        let selection: PrismSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        let celebration: Double = celebrationFactor
        try parts.draw(context: context, order: PhasePrismShaders.programOrder) { key, classIndex, program in
            PhasePrismShaders.setLookUniforms(program, look: look, states: state, palette: palette)
            if classIndex == PhasePrismShaders.backdropProgram {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                PhasePrismShaders.setBackdropFrame(program, centre: centre, halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            PhasePrismShaders.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            PhasePrismShaders.setBeat(program, beat: beat, look: look)
            PhasePrismShaders.setGrid(program, layers: layers, lanes: lanes)
            // T-R03G0807-017 (plan §Celebration): the celebrated glow after the look's; factor 1 writes the look's.
            PhasePrismShaders.setCelebration(program, look: look, factor: celebration)
            if PhasePrismShaders.isClueVariant(classIndex) {
                // T-R03G0807-017: a clue draw writes all four clue uniforms with its part's mark and cell.
                PhasePrismShaders.setClue(program, kind: Self.clueKind(for: key))
            }
            if PhasePrismShaders.isHighlightVariant(classIndex) {
                // R03-G08-06: a variant draw writes its highlight (strength 0 over −1 when it no longer covers).
                let lit: (strength: Double, code: Int) = Self.highlight(selection, strength: strength, key: key,
                                                                       level: drawnLevel, snapshot: snapshot)
                PhasePrismShaders.setHighlight(program, strength: lit.strength, code: lit.code)
            }
            switch PhasePrismShaders.baseProgram(of: classIndex) {
            case PhasePrismShaders.cagesProgram:
                PhasePrismShaders.setCages(program, flags: state.cages)
            case PhasePrismShaders.chambersProgram:
                let chamber: Int = key.index
                let dial: Float = state.dials.indices.contains(chamber) ? state.dials[chamber] : 0
                PhasePrismShaders.setDial(program, dial: dial.isFinite ? Int(dial.rounded()) : 0)
            case PhasePrismShaders.sourcesProgram:
                PhasePrismShaders.setPacket(program, look: look, packet: key.index)
            case PhasePrismShaders.ringsProgram:
                PhasePrismShaders.setRings(program, flags: state.rings)
            case PhasePrismShaders.lightsProgram:
                let packet: Int = key.index
                PhasePrismShaders.setPacket(program, look: look, packet: packet)
                let values: [Float] = state.intensities.indices.contains(packet) ? state.intensities[packet] : []
                PhasePrismShaders.setIntensities(program, values: values)
            default:
                break
            }
        }
    }
}

extension PhasePrismLitDrawing: GlowLitScene {
    /// The shared glow setting of `look` (`GlowLitScene`: `litDrawing(of:)` and `apply(_:reduceFlashing:to:)`, a
    /// governor step: the drawing's look, its Reduce Flashing record, the glow graph assigned only when it changes,
    /// `bypassEffects` and the scene's own limiter off). Cost: O(1).
    public static func glow(of look: PrismLook) -> GlowSetting? {
        look.glow
    }
}

/// The lit drawing reports its fallback and sheds its GPU objects through the shared `LitEffectSlot`'s
/// `LitFallbackReporting`: it already has `fallbackReason` (the shared lit lifecycle's) and `releaseGPU()` (every lit,
/// retired and fallback GPU object, rebuilt from the CPU state on the next frame), both on the main actor, so the
/// conformance adds no member.
///
/// Cost: none added; the members' own costs (O(1) and O(parts)). Deterministic.
extension PhasePrismLitDrawing: LitFallbackReporting {}
#endif
