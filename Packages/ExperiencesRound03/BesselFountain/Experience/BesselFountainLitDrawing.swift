// BesselFountainLitDrawing — feature R03-G07-05 T-R03G0705-017 (agent E) (FR-R03G0705-001 … 004, 007, 009, 011;
// research D2, D3, D4, D6, D9, D10; data-model.md §State transitions; plan §Context lifecycle, §CPU renderer
// isolation; contracts/look.md §Bessel Fountain (iOS)). Draws one Bessel Fountain level at one setting lit through
// the shared keyed lit part drawing `LitPartDrawing<FountainLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer`
// per part with its program class's program (`BesselFountainShaders`, `BF_PROGRAM` 0 rim, 1 emitter, 2 pump,
// 3 crowns, 4 lids, 5 sheet), plus one full-screen backdrop quad (program class 6), into the shared drawing's owned
// colour and depth target cleared black, opaque, depth test LESS, in the order backdrop (depth writes off), rim,
// emitters, pump, crowns, lids, sheet, then blitted to `context.framebuffer`. The camera is the given one, or
// `BesselFountainSceneCompiler.camera` of the drawn snapshot (as the flat drawing frames it) when none is given. The
// backdrop's centre `u_centre` is the projection of the snapshot's `boundsCentre` in framebuffer pixels and
// `u_halfDiagonal` half the framebuffer diagonal (`RadialBackdropFrame`, research D9). `effectScene(...)` wraps the
// drawing in the shared `EffectScene` with the look's glow (`EffectScene.glowWrapped`; for a look of
// `FountainLookTable.standard` its graph is `FountainLookTable.glowGraph(tier:reduceFlashing:)`).
//
// Snapshots and codes (research D3, D10): the drawing owns a `FountainSceneCache` of the level (R03-G07-04) and asks it
// for the snapshot at the drawn setting and the look's quality tier. Each part is handed as its lit copy by the
// per-part rule `FountainPartCodes.coded(_:level:setting:detail:)` (so that it equals `FountainPartCodes.codedParts`):
// the sheet as its height-ramped copy, the crowns with crown codes ÷ 32, the lids with slab codes ÷ 16, each emitter
// with stand and bead codes ÷ 16, the pump with tile codes ÷ 16; the rim unchanged. A copy is kept per part key with
// the mesh it was made from (the shared `CodedPartCache`) and is made again only when that part's mesh changed, so a
// setting change codes only the sheet, the emitters whose term changed and, when the pump use changed, the pump (the
// rim, crowns and lids keep their copies), and the shared drawing rebuilds only those renderers.
//
// State (research D4, D6): `FountainStateUniforms(level:setting:)` is derived once per drawn setting from the judge;
// the crown flags `u_crowns` are written per crowns draw, the slab flags `u_lids` per lids draw, the pump use `u_pump`
// per pump draw, each emitter's (mode count, level sign) `u_emitter` per emitter draw (its slot is the part index),
// and the applied rising gain in `u_glow` per sheet draw; the beat (`setBeat(_:)`, reduced mod the look's period; 0
// under `setReduceMotion(true)`) is `u_beat`. A state change or a beat is a uniform only. Drawing reads the level and
// the setting only; it never changes a Core value.
//
// Code failure (fail closed per part): a part the coding refuses is drawn lit with uv.x 0 on every vertex
// (`VertexCode.uncoded`: code 0, so a stand or tile draws metal, a crown dim, a slab clear and the sheet at ramp 0)
// and `codeReason` records why; every other part still draws lit and `fallbackReason` stays nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared one (16).
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `BesselFountainGeometryDrawing` (the R03-G07-04 flat drawing) set up on the same context, in the same frame; if that
// fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path again. A
// snapshot the cache refuses sets `sceneReason` and keeps the previous picture (the black clear when none).
//
// Shared glue (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a `GlowLitScene`, so the forwarded
// switches and counters (`fallbackReason`, `fallback`, `gpuParts`, `partBuilds`, `programBuilds`, `retiredCount`,
// `failSetupForTesting`, `failAfterBuildsForTesting`), the `RenderScene` methods, `litDrawing(of:)` and
// `apply(_:reduceFlashing:to:)` come from those protocols' extensions.
//
// Highlight — feature R03-G07-06 T-R03G0706-025 (agent F) (FR-R03G0706-006; SC-R03G0706-007; research D6;
// data-model.md §Highlight coverage; contracts/interaction.md §BesselFountainExperience (iOS)): `setHighlight(_:gain:)`
// stores the selection in a shared `SelectionHighlight<FountainSelection>` (strength
// `SelectionHighlight.strength(gain)`). A selected dial of slot s draws emitter part s in the emitter highlight
// variant 7 with the codes of the dial: the mode dial 1 … m (its m mode beads), the level dial m + 1 … m + |ℓ| (its
// level beads) or, at ℓ = 0, the whole part (code −1, `HighlightUniforms.wholePart`), with (m, ℓ) the slot's term in
// the drawn snapshot's setting; a selected crown c draws the crowns part in the crowns variant 8 with c + 1 … c + 1;
// a selected slab l the lids part in the lids variant 9 with l + 1 … l + 1. Only the highlighted part changes class
// (the shared drawing rebuilds just its renderer; no mesh is coded again), so with nothing selected every part keeps
// its R03-G07-05 class and the picture is unchanged. `setHighlight` makes no GL call; every draw of a variant class
// writes `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh` through `HighlightUniforms.set(_:strength:codes:)`
// (the base classes lack them and are not written). The codes follow the drawn setting, so a step of the selected
// level dial moves the highlight to the new beads on the next hand-over. The flat fallback draws no highlight; the
// selection is kept and shows again when a new context brings the lit path back.
//
// Clues and celebration — feature R03-G07-07 T-R03G0707-017 (agent F) (US4; research D4, D9; plan §Per-fragment state
// clue, §Celebration; contracts/guide.md §BesselFountainExperience (iOS)):
// - `setClues(_:)` stores the clue switch; while on, the crowns part and the lids part are published in their clue
//   classes 10 and 11 (`BesselFountainShaders.clueVariant(of:)`), or 12 and 13 while highlighted, and every clue draw
//   writes the four `SurfaceClueUniforms` (`BesselFountainShaders.setClue`: circle solid only to switch the clue on,
//   cell `FountainClueSet.crownCell` 0.10 for the crowns and `FountainClueSet.slabCell` 0.15 for the lids); a crowns
//   clue draw also writes `u_crownSide` from `FountainClueUniforms(level:setting:)`, derived with the state uniforms on
//   every setting update. Off (the default) every part keeps its R03-G07-06 class and every frame is byte-identical.
//   The rim, the emitters, the pump, the sheet and the backdrop carry no clue. The flat fallback draws no clue.
// - `setCelebration(factor:)` stores the solve celebration factor (`GuideCelebration`, clamped to 1 … 2, non-finite
//   1); every part draw writes `u_core` with the crown core × factor after the look's (`setCelebration`), and a rising
//   sheet's blaze `u_glow.z` = risingGain × factor; factor 1 writes the look's unchanged values.
#if os(iOS)
import BesselFountainCore
import BesselFountainScene
import CVisualCoreGL
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Bessel Fountain part's identity across snapshots: its kind and its index within the kind (internal; the key
/// of the shared lit part drawing and of the tests). A nil kind is the backdrop quad.
struct FountainLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: FountainPartKind?
    /// The part's index: the slot for an emitter, 0 for the basin, the fountain, the crowns, the lids, the pump and the
    /// backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: FountainLitKey = FountainLitKey(kind: nil, index: 0)
}

/// Draws a Bessel Fountain level at a setting lit by a `FountainLook` through the shared OpenGL ES path with depth
/// testing over a radial backdrop: a sheet of liquid light glowing with its height and rippling outward, gold crowns
/// that light when passed, frosted lid slabs that turn amber when touched, emitter beads coloured by mode and level
/// sign, a pump gauge whose used tiles glow amber and lit metal for the rim and stands, on the main thread; falls back
/// to the flat drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a state change sets uniforms only. Deterministic: the same
/// level, setting, look, beat, camera, size and context give the same pixels; nothing reads time or randomness.
@MainActor
public final class BesselFountainLitDrawing: LitPartRenderScene {
    /// One part's lit copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<FountainLitKey>.Entry

    /// Why at least one part is drawn with code 0 (uv.x 0 on every vertex) instead of its codes or ramp, as "codes:
    /// <kind> <index>: <error>; …" in part order; nil while every part is coded. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture, or the black clear, is kept);
    /// nil while the drawn snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `BesselFountainSceneCompiler.camera`. The flat
    /// fallback always uses `BesselFountainSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: FountainLook

    /// The requested setting of the level (one term per slot).
    public private(set) var setting: FountainSetting

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the
    /// backdrop quad included), the build counters (the parts are built in snapshot order, the backdrop quad last;
    /// `programBuilds` counts the six part classes, the backdrop and each highlight and clue variant in use) and the
    /// seams.
    /// Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<BesselFountainGeometryDrawing> { life }

    /// The snapshot handed to the shared drawing, or nil before the first accepted snapshot (internal; tests).
    private(set) var snapshot: FountainSceneSnapshot?
    /// The state uniforms of the drawn setting (internal; tests).
    private(set) var stateUniforms: FountainStateUniforms
    /// The basin's outer radius `u_reach` of the level (internal; tests).
    let reach: Double
    /// The shared per-key cache of lit part copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<FountainLitKey> = CodedPartCache<FountainLitKey>()
    /// The lit copies of the drawn snapshot by part key (internal; tests).
    var coded: [FountainLitKey: CodedPart] { codedParts.entries }
    /// The number of lit copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }
    /// The selected dial, crown or slab whose part draws the highlight (internal; tests); nil for none. Set by
    /// `setHighlight(_:gain:)`.
    var highlighted: FountainSelection? { selectionHighlight.key }
    /// The highlight strength (internal; tests), 0 … 1 (0 while nothing is highlighted).
    var highlightStrength: Double { selectionHighlight.strength }

    /// Whether the crowns and the lid slabs draw their colour-independent state clues (internal; tests); set by
    /// `setClues(_:)`.
    private(set) var cluesOn: Bool = false
    /// The solve celebration factor of every part draw (internal; tests), 1 … 2 (1 while nothing is celebrated); set
    /// by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1
    /// The crown sides of the drawn setting (internal; tests; R03-G07-07): `u_crownSide` of a crowns clue draw.
    private(set) var clueUniforms: FountainClueUniforms

    /// The highlighted selection and its strength (R03-G07-06: the shared `SelectionHighlight` rule).
    private var selectionHighlight: SelectionHighlight<FountainSelection> = .init()
    /// The parts last handed to the shared drawing in their base program classes (`publishParts` moves the
    /// highlighted one to its variant).
    private var handed: [LitPart<FountainLitKey>] = []

    private let level: BesselFountainLevel
    private var cache: FountainSceneCache
    private var stateSetting: FountainSetting
    private let parts: LitPartDrawing<FountainLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<FountainLitKey, BesselFountainGeometryDrawing>

    /// A lit drawing of `level` at `setting` with `look`; `reduceFlashing` is recorded for the presentation. The state
    /// uniforms are derived and the snapshot at the look's tier is compiled and coded now; no GPU work happens before
    /// the host's `setup` and first frame. A setting the compiler refuses sets `sceneReason` (the drawing then shows
    /// the black clear). Cost: one scene compile plus O(part vertices + crowns + lids + slots).
    public init(level: BesselFountainLevel, setting: FountainSetting, look: FountainLook,
                reduceFlashing: Bool = false) {
        self.level = level
        self.setting = setting
        self.look = look
        self.reduceFlashing = reduceFlashing
        self.cache = FountainSceneCache(level: level)
        self.stateUniforms = FountainStateUniforms(level: level, setting: setting)
        self.clueUniforms = FountainClueUniforms(level: level, setting: setting)
        self.stateSetting = setting
        self.reach = BesselFountainShaders.rippleReach(level: level)
        self.parts = LitPartDrawing<FountainLitKey>(label: "bessel-fountain-lit") { classIndex in
            BesselFountainShaders.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<FountainLitKey, BesselFountainGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        refresh()
    }

    /// Replaces the drawn setting: requests the snapshot at the new setting and the look's tier, derives the state
    /// uniforms of the new setting and hands the parts to the shared drawing; only parts whose mesh changed are coded
    /// again (the sheet, changed emitters, the pump when its use changed), and the next frame rebuilds only their
    /// renderers. No GL call is made here. Cost: one cached snapshot, O(changed part vertices + crowns + lids + slots).
    public func update(setting: FountainSetting) {
        self.setting = setting
        refresh()
    }

    /// Replaces the look. Within the same quality tier only uniforms change; a new tier requests the snapshot at the
    /// new quality tier (only parts whose detail changed are coded and rebuilt). Cost: O(1), or one cached snapshot.
    public func setLook(_ look: FountainLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Highlights `selection` with strength `SelectionHighlight.strength(gain)` from the next frame on (R03-G07-06
    /// FR-R03G0706-006; research D6: `FountainInputSettings.highlightGain`): a dial of slot s its emitter part in the
    /// variant class 7 with the dial's codes (mode 1 … m, level m + 1 … m + |ℓ|, the whole part at ℓ = 0), a crown c
    /// the crowns part in the variant class 8 with code c + 1, a slab l the lids part in the variant class 9 with code
    /// l + 1. nil, a non-finite or non-positive gain highlights nothing (the R03-G07-05 parts, classes and picture bit
    /// for bit); an index no part carries highlights nothing. Only the part whose highlight changed is handed again
    /// (no mesh is coded again, only its renderer is rebuilt on the next frame); no GL call is made here. While the
    /// drawing falls back to the flat picture no highlight is drawn.
    ///
    /// Range: any selection and gain. Cost: O(parts) when the highlight changed, else O(1). Deterministic.
    public func setHighlight(_ selection: FountainSelection?, gain: Double) {
        let before: SelectionHighlight<FountainSelection> = selectionHighlight
        selectionHighlight.set(selection, gain: gain)
        if selectionHighlight != before, !handed.isEmpty { publishParts() }
    }

    /// Turns the colour-independent state clues on or off from the next frame on (R03-G07-07 research D4, D9): while
    /// on, every crown draws the mark of its side at the drawn setting (reached circle solid, below triangle stripes,
    /// above square stripes) and every lid slab that of its flag (clear ring dots, touched plus crosshatch), the crowns
    /// in clue class 10 and the lids in 11 (12 and 13 while highlighted); the rim, emitters, pump and sheet draw none.
    /// Only the crowns and lids parts change class (the shared drawing rebuilds just their renderers; the meshes stay
    /// coded); no GL call is made here, and while the drawing falls back to the flat picture no clue is drawn.
    ///
    /// Range: `on` false gives the R03-G07-06 classes and picture bit for bit. Cost: O(parts) when it changes, O(1)
    /// otherwise. Deterministic.
    public func setClues(_ on: Bool) {
        guard on != cluesOn else { return }
        cluesOn = on
        if !handed.isEmpty { publishParts() }
    }

    /// Sets the solve celebration glow from the next frame on: every part draw writes its cores `u_core` =
    /// (`look.crownCore` · factor, `look.beadCore`, `look.pumpCore`) and a rising sheet its blaze `look.risingGain` ·
    /// factor (plan §Celebration), so the reached crowns and the rising water brighten; `GuideCelebration` supplies
    /// the factor frame by frame. A uniform only: nothing is rebuilt and no GL call is made here.
    ///
    /// Range: a non-finite factor gives 1; others are clamped to 1 … 2; 1 writes the look's unchanged values.
    /// Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = BesselFountainShaders.celebrationFactor(factor)
    }

    /// The (strength, codes) of a draw of part (`kind`, `index`) at the drawn setting (internal; tests): see
    /// `highlight(_:strength:key:level:setting:)`; nothing before the first accepted snapshot. Cost: O(1).
    /// Deterministic.
    func highlight(kind: FountainPartKind, index: Int) -> (strength: Double, codes: ClosedRange<Int>) {
        guard let snapshot else { return Self.noHighlight }
        return Self.highlight(selectionHighlight.key, strength: selectionHighlight.strength,
                              key: FountainLitKey(kind: kind, index: index), level: level, setting: snapshot.setting)
    }

    /// The highlight of a part that draws none: strength 0 over the whole part (−1 … −1).
    nonisolated static let noHighlight: (strength: Double, codes: ClosedRange<Int>) =
        (0, HighlightUniforms.wholePart...HighlightUniforms.wholePart)

    /// The highlight of part `key` under `selection` at `strength` with the emitters showing `setting`
    /// (data-model.md §Highlight coverage): for emitter s and a selected dial of slot s with term (m, ℓ) =
    /// `setting.slots[s]`, (strength, 1 … m) for the mode dial (nothing when m < 1), (strength, m + 1 … m + |ℓ|) for
    /// the level dial and (strength, −1 … −1) at ℓ = 0; for the crowns part and a selected crown c of `level`,
    /// (strength, c + 1 … c + 1); for the lids part and a selected slab l (0 ≤ l < min(lids, 8)), (strength,
    /// l + 1 … l + 1); `noHighlight` for every other part, the backdrop and nothing selected.
    ///
    /// Range: any inputs. Cost: O(1). Deterministic.
    nonisolated static func highlight(_ selection: FountainSelection?, strength: Double, key: FountainLitKey,
                                      level: BesselFountainLevel,
                                      setting: FountainSetting) -> (strength: Double, codes: ClosedRange<Int>) {
        guard let selection, strength > 0, let kind = key.kind else { return noHighlight }
        switch (selection, kind) {
        case (.dial(let slot, let dial), .emitter):
            guard slot == key.index, setting.slots.indices.contains(slot) else { return noHighlight }
            let term: DrumTerm = setting.slots[slot]
            let modes: Int = term.mode
            switch dial {
            case .mode:
                guard modes >= 1 else { return noHighlight }
                return (strength, 1...modes)
            case .level:
                let beads: Int = Int(clamping: term.level.magnitude)
                guard beads > 0 else {
                    return (strength, HighlightUniforms.wholePart...HighlightUniforms.wholePart)
                }
                let first: Int = max(modes, 0) + 1
                let (last, overflow): (Int, Bool) = first.addingReportingOverflow(beads - 1)
                guard !overflow else { return noHighlight }
                return (strength, first...last)
            }
        case (.crown(let crown), .crowns):
            guard level.crowns.indices.contains(crown) else { return noHighlight }
            return (strength, (crown + 1)...(crown + 1))
        case (.slab(let slab), .lids):
            guard slab >= 0, slab < min(level.lids.count, FountainStateUniforms.lidSlots) else { return noHighlight }
            return (strength, (slab + 1)...(slab + 1))
        default:
            return noHighlight
        }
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
    func renderer(_ kind: FountainPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: FountainLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: FountainLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`) is drawn in (internal; tests); nil before the part was built.
    /// Cost: O(1).
    func programClass(_ kind: FountainPartKind, _ index: Int) -> Int? {
        parts.programClass(for: FountainLitKey(kind: kind, index: index))
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: its glow setting's `graph(reduceFlashing:)` (the emissive pass, plus the shared
    /// flash limit pass with half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no
    /// glow. For a look of `FountainLookTable.standard` this equals `FountainLookTable.glowGraph(tier: look.tier,
    /// reduceFlashing:)` or the pass-through graph at tier 3. Cost: O(1). Deterministic.
    public static func graph(look: FountainLook, reduceFlashing: Bool) -> EffectGraphDescription {
        EffectScene.glowGraph(look.glow, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing of `level` at `setting` with `look` wrapped in the shared `EffectScene` with the look's glow
    /// graph (`EffectScene.glowWrapped`); `bypassEffects` is set when the look has no glow; the scene's own limiter
    /// stays off (the graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    /// Cost: as `init`; GPU work starts at the host's `setup`.
    public static func effectScene(level: BesselFountainLevel, setting: FountainSetting, look: FountainLook,
                                   reduceFlashing: Bool) -> EffectScene {
        let lit: BesselFountainLitDrawing = BesselFountainLitDrawing(level: level, setting: setting, look: look,
                                                                     reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: look.glow, reduceFlashing: reduceFlashing)
    }

    // MARK: RenderScene

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot; nil before the first accepted snapshot (the
    /// black clear draws). The `RenderScene` methods come from `LitPartRenderScene`: the black clear, the backdrop,
    /// then rim, emitters, pump, crowns, lids and sheet with depth testing, then the colour blit; the flat drawing
    /// while falling back. Cost: O(1).
    public var litContent: FountainSceneSnapshot? { snapshot }

    // MARK: Codes

    /// A part's mesh with uv.x 0 on every vertex and uv.y kept (code 0, ramp 0). Cost: O(vertices). Deterministic.
    nonisolated static func neutral(_ mesh: Mesh) -> Mesh {
        VertexCode.uncoded(mesh)
    }

    /// The lit copy of `part` at detail row `detail` by the shared per-part rule `FountainPartCodes.coded(_:level:
    /// setting:detail:)` (so that it equals `FountainPartCodes.codedParts`); the rim (no copy) keeps its mesh; a
    /// refused part gets `neutral(_:)` and its failure text. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: FountainScenePart, level: BesselFountainLevel, setting: FountainSetting,
                                 detail: FountainSceneDetail) -> CodedPart {
        do throws(FountainLookError) {
            let mesh: Mesh = try FountainPartCodes.coded(part, level: level, setting: setting, detail: detail)
                ?? part.mesh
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

    /// Brings the handed snapshot to the requested setting and the look's tier; a refusal sets `sceneReason` and keeps
    /// the previous picture.
    private func refresh() {
        let next: FountainSceneSnapshot
        do {
            next = try cache.snapshot(setting: setting, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        sceneReason = nil
        hand(next)
    }

    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, records `codeReason`); a later
    /// change of setting or tier asks the cache again. Cost: as one hand-over. No GL call.
    func useSnapshotForTesting(_ snapshot: FountainSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }

    /// Derives the state uniforms of the snapshot's setting (when it changed), codes the parts whose mesh changed,
    /// hands the lit copies in scene order and the backdrop quad last to the shared drawing, records `codeReason` and
    /// updates the fallback. No GL call.
    private func hand(_ snapshot: FountainSceneSnapshot) {
        if snapshot.setting != stateSetting {
            stateUniforms = FountainStateUniforms(level: level, setting: snapshot.setting)
            clueUniforms = FountainClueUniforms(level: level, setting: snapshot.setting)
            stateSetting = snapshot.setting
        }
        let rows: [FountainSceneDetail] = FountainSceneDetail.table
        let detail: FountainSceneDetail = rows[min(max(snapshot.detailTier, 0), rows.count - 1)]
        let level: BesselFountainLevel = self.level
        let setting: FountainSetting = snapshot.setting
        let pass: CodedPartCache<FountainLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: FountainScenePart) -> FountainLitKey in FountainLitKey(kind: part.kind, index: part.index) },
            source: { (part: FountainScenePart) -> Mesh in part.mesh },
            label: { (part: FountainScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: FountainScenePart) -> CodedPart in
                Self.code(part, level: level, setting: setting, detail: detail)
            })
        var list: [LitPart<FountainLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            list.append(LitPart(key: FountainLitKey(kind: part.kind, index: part.index), mesh: entry.mesh,
                                programClass: BesselFountainShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: FountainLitKey.backdrop, mesh: BesselFountainShaders.backdropMesh,
                            programClass: BesselFountainShaders.backdropProgram))
        codeReason = pass.failureReason
        self.snapshot = snapshot
        handed = list
        publishParts()
        fallback?.update(snapshot)
    }

    /// Hands the coded parts to the shared drawing, the highlighted part (strength > 0 at the drawn setting) in its
    /// program's highlight variant class (`BesselFountainShaders.highlightVariant(of:)`) and every other in its base
    /// class (R03-G07-06); while the clues are on, the crowns or lids part then moves to its clue variant (3 → 10,
    /// 4 → 11, 8 → 12, 9 → 13; R03-G07-07). With nothing highlighted and the clues off the list is the handed one
    /// unchanged. No GL call. Cost: O(parts).
    private func publishParts() {
        guard let setting = snapshot?.setting else { return }
        let selection: FountainSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        let level: BesselFountainLevel = self.level
        let cluesOn: Bool = self.cluesOn
        parts.update(handed.map { (part: LitPart<FountainLitKey>) -> LitPart<FountainLitKey> in
            var programClass: Int = part.programClass
            if Self.highlight(selection, strength: strength, key: part.key, level: level,
                              setting: setting).strength > 0 {
                programClass = BesselFountainShaders.highlightVariant(of: programClass)
            }
            if cluesOn { programClass = BesselFountainShaders.clueVariant(of: programClass) }
            guard programClass != part.programClass else { return part }
            return LitPart(key: part.key, mesh: part.mesh, programClass: programClass)
        })
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`); nil before the first accepted snapshot (then no fallback is kept and `render` draws the
    /// black clear).
    public func unlitDrawing() -> BesselFountainGeometryDrawing? {
        snapshot.map { BesselFountainGeometryDrawing(snapshot: $0) }
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// the look on every draw; the backdrop with depth writes off, its centre and half diagonal; parts with depth
    /// writes on, camera, beat and reach; the crowns their flags, the lids their flags, the pump its use, each emitter
    /// its (mode count, level sign) by slot, the sheet its applied rising gain; a highlight variant (R03-G07-06) its
    /// base class's uniforms and its highlight strength and codes; every part (R03-G07-07) the celebrated cores, the
    /// sheet the celebrated blaze, and a clue variant its base class's uniforms, the clue uniforms with its part's
    /// cell and, for the crowns, the crown sides. Called by the shared lifecycle after it synced the parts
    /// (`LitPartRenderScene`).
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: FountainSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? BesselFountainSceneCompiler.camera(snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = Self.backdropCentre(snapshot.boundsCentre,
                                                       viewProjection: cameraFrame.viewProjection,
                                                       width: width, height: height)
        let halfDiagonal: Float = Self.halfDiagonal(width: width, height: height)
        let look: FountainLook = self.look
        let beat: Int = drawnBeat()
        let state: FountainStateUniforms = stateUniforms
        let reach: Double = self.reach
        let drawnLevel: BesselFountainLevel = level
        let selection: FountainSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        let celebration: Double = celebrationFactor
        let crownSides: [Float] = clueUniforms.crownSide
        try parts.draw(context: context, order: BesselFountainShaders.programOrder) { key, classIndex, program in
            BesselFountainShaders.setLookUniforms(program, look: look)
            if classIndex == BesselFountainShaders.backdropProgram {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                BesselFountainShaders.setBackdropFrame(program, centre: centre, halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            BesselFountainShaders.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            BesselFountainShaders.setBeat(program, beat: beat, look: look)
            BesselFountainShaders.setReach(program, reach: reach)
            // R03-G07-07 (plan §Celebration): the celebrated cores after the look's; factor 1 writes the look's value.
            BesselFountainShaders.setCelebration(program, look: look, factor: celebration)
            let clue: Bool = BesselFountainShaders.isClueVariant(classIndex)
            if BesselFountainShaders.isHighlightVariant(classIndex) {
                // R03-G07-06: a variant draw writes its highlight (strength 0 over −1 … −1 when it no longer covers).
                let lit: (strength: Double, codes: ClosedRange<Int>) = Self.highlight(
                    selection, strength: strength, key: key, level: drawnLevel, setting: snapshot.setting)
                BesselFountainShaders.setHighlight(program, strength: lit.strength, codes: lit.codes)
            }
            switch BesselFountainShaders.baseProgram(of: classIndex) {
            case BesselFountainShaders.emitterProgram:
                let slot: Int = key.index
                let modes: Int = state.modes.indices.contains(slot) ? state.modes[slot] : 0
                let sign: Int = state.sign.indices.contains(slot) ? state.sign[slot] : 0
                BesselFountainShaders.setEmitter(program, modes: modes, sign: sign)
            case BesselFountainShaders.pumpProgram:
                BesselFountainShaders.setPump(program, used: state.pumpUsed)
            case BesselFountainShaders.crownsProgram:
                BesselFountainShaders.setCrowns(program, flags: state.crowns)
                // R03-G07-07: a clue draw writes the clue uniforms with the crown cell and the crown sides.
                if clue {
                    BesselFountainShaders.setClue(program, cell: FountainClueSet.crownCell)
                    BesselFountainShaders.setCrownSides(program, sides: crownSides)
                }
            case BesselFountainShaders.lidsProgram:
                BesselFountainShaders.setLids(program, flags: state.lids)
                // R03-G07-07: a clue draw writes the clue uniforms with the slab cell.
                if clue { BesselFountainShaders.setClue(program, cell: FountainClueSet.slabCell) }
            case BesselFountainShaders.sheetProgram:
                BesselFountainShaders.setGlow(program, look: look, rises: state.rises, celebration: celebration)
            default:
                break
            }
        }
    }
}

extension BesselFountainLitDrawing: GlowLitScene {
    /// The shared glow setting of `look` (`GlowLitScene`: `litDrawing(of:)` and `apply(_:reduceFlashing:to:)`, a
    /// governor step: the drawing's look, its Reduce Flashing record, the glow graph assigned only when it changes,
    /// `bypassEffects` and the scene's own limiter off). Cost: O(1).
    public static func glow(of look: FountainLook) -> GlowSetting? {
        look.glow
    }
}

/// The lit drawing reports its fallback and sheds its GPU objects through the shared `LitEffectSlot`'s
/// `LitFallbackReporting`: it already has `fallbackReason` (the shared lit lifecycle's) and `releaseGPU()` (every lit,
/// retired and fallback GPU object, rebuilt from the CPU state on the next frame), both on the main actor, so the
/// conformance adds no member.
///
/// Cost: none added; the members' own costs (O(1) and O(parts)). Deterministic.
extension BesselFountainLitDrawing: LitFallbackReporting {}
#endif
