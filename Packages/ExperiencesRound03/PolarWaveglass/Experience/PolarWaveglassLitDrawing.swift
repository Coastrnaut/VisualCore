// PolarWaveglassLitDrawing — feature R03-G09-05 T-R03G0905-013 (agent C) (FR-R03G0905-001 … 004, 007, 009, 011;
// research D1 … D6; plan §Context lifecycle, §CPU renderer isolation; contracts/look.md §Polar Waveglass (iOS)). Draws
// one Polar Waveglass level at one setting lit through the shared keyed lit part drawing
// `LitPartDrawing<WaveglassLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer` per part with its program class's
// program (`PolarWaveglassShaders`, `PW_PROGRAM` 0 frame, 1 shards, 2 disk, 3 lenses, 4 gates, 5 rim), plus one
// full-screen backdrop quad (program class 6), into the shared drawing's owned colour and depth target cleared black,
// opaque, depth test LESS, in the order backdrop (depth writes off), frame, shards, disk, lenses, gates, rim, then
// blitted to `context.framebuffer`. The camera is the given one, or `PolarWaveglassSceneCompiler.camera` of the drawn
// snapshot (as the flat drawing frames it) when none is given. The backdrop's centre `u_centre` is the projection of
// the disk's centre (the world origin) in framebuffer pixels and `u_halfDiagonal` half the framebuffer diagonal
// (`RadialBackdropFrame`), its colours the palette's gradient (`WaveglassLook.backdrop(_:)`). `effectScene(...)` wraps
// the drawing in the shared `EffectScene` with the look's glow scaled by the variety's bloom (`EffectScene.glowWrapped`
// with `glow(of:variety:)`; for a look of `WaveglassLookTable.standard` its graph is
// `WaveglassLookTable.glowGraph(tier:reduceFlashing:variety:)`).
//
// Snapshots and codes (research D1): the drawing owns a `PolarSceneCache` of the level (R03-G09-04) and asks it for the
// snapshot at the drawn setting and the look's quality tier. Each part is handed as its coded copy by the per-part rule
// `WaveglassPartCodes.coded(_:snapshot:level:)` (so that it equals `WaveglassPartCodes.codedParts`): the rim with bead
// codes ÷ 16, the gates ÷ 16, the shards ÷ 32, lenses with piece codes ÷ 8; the frame and the disk unchanged. A copy
// is kept per part key with the mesh it was made from (the shared `CodedPartCache`) and is made again only when that
// part's mesh changed, so a setting change codes only the disk, the rim and the turned lenses (the frame, gates and
// shards keep their copies), and the shared drawing rebuilds only those renderers.
//
// State (research D2): `WaveglassStateUniforms(snapshot:level:palette:variety:)` is derived from every handed
// snapshot's records; on every part draw the radii `u_radii`, the reach `u_reach`, the bead states `u_beads`, the gate
// flags `u_gates`, the shard flags `u_shards`, the snapshot's counts `u_counts` and the solved factor inside `u_rim`;
// per lens draw the lens record's dial flags `u_lens`. The beat (`setBeat(_:)`, reduced mod the look's period; 0 under
// `setReduceMotion(true)`) is `u_beat`. A state change or a beat is a uniform only. Drawing reads the level, the
// setting and the snapshot only; it never changes a Core value, so the play fingerprint is untouched.
//
// Code failure (fail closed per part): a part the coding refuses is drawn lit with uv.x 0 on every vertex
// (`VertexCode.uncoded`: code 0, so the rim draws all tube, a lens all centre, the gates and shards all metal; never a
// false glow) and `codeReason` records why; every other part still draws lit and `fallbackReason` stays nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared one (16).
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `PolarWaveglassGeometryDrawing` (the R03-G09-04 flat drawing) set up on the same context, in the same frame; if that
// fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path again. A
// snapshot the cache refuses at `init` is thrown; later refusals set `sceneReason` and keep the previous picture.
//
// Shared glue (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a `GlowLitScene`, so the forwarded
// switches and counters (`fallbackReason`, `fallback`, `gpuParts`, `partBuilds`, `programBuilds`, `retiredCount`,
// `failSetupForTesting`, `failAfterBuildsForTesting`), the `RenderScene` methods, `litDrawing(of:)` and
// `apply(_:reduceFlashing:to:)` come from those protocols' extensions. The glow of a governor step that keeps the
// level's bloom is `applyVaried(_:reduceFlashing:to:)` (the shared `apply` takes the look's glow unscaled, because
// `GlowLitScene.glow(of:)` is static and knows no variety).
//
// Highlight — feature R03-G09-06 T-R03G0906-023 (agent F) (US3; data-model.md §Highlight coverage;
// contracts/interaction.md §PolarWaveglassExperience (iOS)): `setHighlight(_:gain:)` stores the selection in a shared
// `SelectionHighlight<PolarSelection>` (strength `SelectionHighlight.strength(gain)`). A selected dial of lens i draws
// lens part i in the lenses highlight variant 7 over the codes of that dial (twist 0 … 1: the centre and the pointer;
// petals 2: the petal marks; amplitude 3: the amplitude marks); a selected crest c the rim part in the rim variant 10
// with code c + 1 (its bead); a selected gate g the gates part in the gates variant 8 with code g + 1; a selected shard
// s the shards part in the shards variant 9 with code s + 1. Only the highlighted part changes class (the shared
// drawing rebuilds just its renderer; its coded mesh is kept); with nothing selected every part keeps its R03-G09-05
// class and the picture is unchanged. `setHighlight` makes no GL call; every draw of a variant class writes
// `u_highlight`, `u_highlightCode` and `u_highlightCodeHigh` through `HighlightUniforms.set(_:strength:codes:)`
// (`PolarWaveglassShaders.setHighlight`). A lens, crest, gate or shard the drawn snapshot does not carry highlights
// nothing. The flat fallback draws no highlight.
//
// Clues and celebration — feature R03-G09-07 T-R03G0907-017 (agent F) (FR-R03G0907-008; US4; clarification 1;
// research D4, D9; plan §Per-fragment clue, §Celebration; contracts/guide.md §PolarWaveglassExperience (iOS)):
// - `setClues(_:)` stores the clue switch; while on, the shards, gates and rim parts are published in their clue
//   classes 11, 12 and 13 (`PolarWaveglassShaders.clueVariant(of:)`), or 14, 15 and 16 while that part is highlighted,
//   and every clue draw writes the four `SurfaceClueUniforms` (`PolarWaveglassShaders.setClue`) with its part's cell
//   (`clueKind(for:)`): the rim the mark of `.beadHeld` and the bead cell 0.16, the gates that of `.gateHolds` and the
//   gate cell 0.07, the shards that of `.shardClear` and the shard cell 0.06 (the variants choose the mark per
//   fragment from `u_beads`, `u_gates` and `u_shards`, the records `PolarClueSet.beadKinds`, `gateKinds` and
//   `shardKinds` read, so only the switch and the cell are used). The frame, the disk, the lenses and the backdrop
//   carry no clue; with the clues off every part keeps its R03-G09-06 class and picture. The flat fallback draws no
//   clue.
// - `setCelebration(factor:)` stores the solve celebration factor (`GuideCelebration`, clamped to 1 … 2, non-finite
//   1); every part draw writes `u_rim` with the solved factor × factor and `u_core` with the bead and gate cores ×
//   factor after the look's (`PolarWaveglassShaders.setCelebration`), so the solved rim, the held beads and the
//   holding gates glow brighter; factor 1 writes the look's unchanged values.
#if os(iOS)
import CVisualCoreGL
import Foundation
import PolarWaveglassCore
import PolarWaveglassScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Polar Waveglass part's identity across snapshots: its kind and its index within the kind (internal; the key
/// of the shared lit part drawing and of the tests). A nil kind is the backdrop quad.
struct WaveglassLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: PolarPartKind?
    /// The part's index: the lens for lenses, 0 for the frame, disk, rim, gates, shards and the backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: WaveglassLitKey = WaveglassLitKey(kind: nil, index: 0)
}

/// Draws a Polar Waveglass level at a setting lit by a `WaveglassLook` through the shared OpenGL ES path with depth
/// testing over a radial backdrop in the level's palette: the rim glowing in the palette's colour brighter where it
/// reaches further, with a shimmer running around it and a blaze when solved, gold crest beads where a gate holds them,
/// dim amber and red beads where they are misplaced or stray, pale cyan gates that hold, red shards the rim crosses,
/// frosted disk glass whose film bands follow the petals, pale glass or steel lens pieces and lit steel for the frame,
/// on the main thread; falls back to the flat drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a state change sets uniforms only. Deterministic: the same
/// level, setting, look, palette, variety, beat, camera, size and context give the same pixels; nothing reads time or
/// randomness.
@MainActor
public final class PolarWaveglassLitDrawing: LitPartRenderScene {
    /// One part's coded copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<WaveglassLitKey>.Entry

    /// Why at least one part is drawn with code 0 (uv.x 0 on every vertex) instead of its codes, as "codes: <kind>
    /// <index>: <error>; …" in part order; nil while every part is coded. Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture is kept); nil while the drawn
    /// snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `PolarWaveglassSceneCompiler.camera`. The flat
    /// fallback always uses `PolarWaveglassSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: WaveglassLook

    /// The palette whose rim colour and backdrop the next frame draws (from the curriculum entry,
    /// `WaveglassPalette(name:)`).
    public let palette: WaveglassPalette

    /// The variety of the level (from the curriculum entry; `WaveglassVariety.neutral` outside it): the shimmer
    /// scales the shimmer amplitude, the ripple the shimmer length, the bloom the glow intensity (`glow(of:variety:)`).
    public let variety: WaveglassVariety

    /// The requested setting of the level.
    public private(set) var setting: PolarSetting

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The snapshot handed to the shared drawing (the drawn setting at the look's tier). Cost: O(1).
    public private(set) var snapshot: PolarSceneSnapshot

    /// The state uniforms of the drawn snapshot (`WaveglassStateUniforms(snapshot:level:palette:variety:)`).
    /// Cost: O(1).
    public private(set) var states: WaveglassStateUniforms

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the
    /// backdrop quad included), the build counters (the parts are built in snapshot order, the backdrop quad last;
    /// `programBuilds` counts the six part classes, the backdrop and each highlight or clue variant in use) and the
    /// seams.
    /// Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<PolarWaveglassGeometryDrawing> { life }

    /// The shared per-key cache of coded part copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<WaveglassLitKey> = CodedPartCache<WaveglassLitKey>()
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    var coded: [WaveglassLitKey: CodedPart] { codedParts.entries }
    /// The number of coded copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }

    /// Whether the shards, gates and rim draw their colour-independent clues (internal; tests; T-R03G0907-017); set
    /// by `setClues(_:)`.
    private(set) var cluesOn: Bool = false
    /// The solve celebration factor of every part draw (internal; tests; T-R03G0907-017), 1 … 2 (1 while nothing is
    /// celebrated); set by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1

    /// The selected dial, crest, gate or shard whose part draws the highlight (internal; tests); nil for none. Set by
    /// `setHighlight(_:gain:)`.
    var highlighted: PolarSelection? { selectionHighlight.key }
    /// The highlight strength (internal; tests), 0 … 1 (0 while nothing is highlighted).
    var highlightStrength: Double { selectionHighlight.strength }

    /// The highlighted selection and its strength (R03-G09-06: the shared `SelectionHighlight` rule).
    private var selectionHighlight: SelectionHighlight<PolarSelection> = .init()
    /// The parts last handed to the shared drawing in their base program classes (`publishParts` moves the
    /// highlighted one to its variant).
    private var handed: [LitPart<WaveglassLitKey>] = []

    private let level: PolarWaveglassLevel
    private var cache: PolarSceneCache
    private let parts: LitPartDrawing<WaveglassLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<WaveglassLitKey, PolarWaveglassGeometryDrawing>

    /// A lit drawing of `level` at `setting` with `look` in `palette` and `variety`; `reduceFlashing` is recorded for
    /// the presentation. The snapshot at the look's tier is compiled, coded and its state uniforms derived now; no GPU
    /// work happens before the host's `setup` and first frame.
    ///
    /// Range: any level, setting, checked look, palette and variety. Cost: one scene compile plus O(part vertices +
    /// 24 + crests + gates + shards). Deterministic.
    /// - Throws: the `PolarWaveglassSceneError` of the scene cache when it refuses the setting or the tier.
    public init(level: PolarWaveglassLevel, setting: PolarSetting, look: WaveglassLook, palette: WaveglassPalette,
                variety: WaveglassVariety = .neutral, reduceFlashing: Bool = false) throws {
        var cache: PolarSceneCache = PolarSceneCache(level: level)
        let first: PolarSceneSnapshot = try cache.snapshot(setting: setting, tier: look.tier)
        self.level = level
        self.setting = setting
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.snapshot = first
        self.states = WaveglassStateUniforms(snapshot: first, level: level, palette: palette, variety: variety)
        self.parts = LitPartDrawing<WaveglassLitKey>(label: "polar-waveglass-lit") { classIndex in
            PolarWaveglassShaders.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<WaveglassLitKey, PolarWaveglassGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(first)
    }

    /// Replaces the drawn setting: requests the snapshot at the new setting and the look's tier, derives its state
    /// uniforms and hands the parts to the shared drawing; only parts whose mesh changed are coded again (the disk, the
    /// rim, the turned lenses), and the next frame rebuilds only their renderers. A refusal sets `sceneReason` and
    /// keeps the previous picture. No GL call is made here.
    ///
    /// Range: any setting. Cost: one cached snapshot, O(changed part vertices + 24 + crests + gates + shards).
    /// Deterministic.
    public func update(setting: PolarSetting) {
        self.setting = setting
        refresh()
    }

    /// Replaces the look. Within the same quality tier only uniforms change; a new tier requests the snapshot at the
    /// new quality tier (only parts whose detail changed are coded and rebuilt). The glow of a wrapping effect scene
    /// follows through `apply(_:reduceFlashing:to:)` or `applyVaried(_:reduceFlashing:to:)`.
    ///
    /// Range: any checked look. Cost: O(1), or one cached snapshot. Deterministic.
    public func setLook(_ look: WaveglassLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Sets the beat of the next frame (research D5): the caller's frame index; any integer is reduced mod
    /// `look.beatPeriod` when drawn. A uniform only (nothing is rebuilt, no GL call).
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public func setBeat(_ beat: Int) {
        self.beat = beat
    }

    /// Turns Reduce Motion on or off: while on, the drawn beat is 0 whatever `setBeat(_:)` was given, so two frames
    /// are bit-identical.
    ///
    /// Range: either value. Cost: O(1). Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene. Nothing is rebuilt.
    ///
    /// Range: either value. Cost: O(1). Deterministic.
    public func setReduceFlashing(_ reduceFlashing: Bool) {
        self.reduceFlashing = reduceFlashing
    }

    /// Highlights `selection` with strength `SelectionHighlight.strength(gain)` from the next frame on (R03-G09-06
    /// US3; `PolarInputSettings.highlightGain`), with the codes of data-model.md §Highlight coverage: a dial of lens i
    /// its lens part in the variant class 7 (twist codes 0 … 1, petals 2, amplitude 3); a crest c the rim part in the
    /// variant class 10 with code c + 1; a gate g the gates part in the variant class 8 with code g + 1; a shard s the
    /// shards part in the variant class 9 with code s + 1. nil, a non-finite or non-positive gain highlights nothing
    /// (the R03-G09-05 parts, classes and picture bit for bit); a lens, crest, gate or shard the drawn snapshot does
    /// not carry highlights nothing. Only the part whose highlight changed is handed again (no mesh is coded again,
    /// only its renderer is rebuilt on the next frame); no GL call is made here. While the drawing falls back to the
    /// flat picture no highlight is drawn.
    ///
    /// Range: any selection and gain. Cost: O(parts) when the highlight changed, else O(1). Deterministic.
    public func setHighlight(_ selection: PolarSelection?, gain: Double) {
        let before: SelectionHighlight<PolarSelection> = selectionHighlight
        selectionHighlight.set(selection, gain: gain)
        if selectionHighlight != before, !handed.isEmpty { publishParts() }
    }

    /// Turns the colour-independent clues on or off from the next frame on (R03-G09-07 FR-R03G0907-008; clarification
    /// 1; research D4, D9; T-R03G0907-017): while on, every crest bead draws circle solid while held, circle stripes
    /// while misplaced and circle crosshatch while stray, every gate post diamond solid while it holds and diamond
    /// stripes otherwise, every shard band hexagon dots while clear and hexagon crosshatch while crossed; the shards in
    /// clue class 11, the gates in 12 and the rim in 13 (14, 15, 16 for a highlighted shards, gates or rim part); the
    /// frame, the disk, the rim tube and the lenses draw none. Only those parts change class (the shared drawing
    /// rebuilds just their renderers; the meshes stay coded); no GL call is made here, and while the drawing falls
    /// back to the flat picture no clue is drawn.
    ///
    /// Range: `on` false gives the R03-G09-06 classes and picture bit for bit. Cost: O(parts) when it changes, O(1)
    /// otherwise. Deterministic.
    public func setClues(_ on: Bool) {
        guard on != cluesOn else { return }
        cluesOn = on
        if !handed.isEmpty { publishParts() }
    }

    /// Sets the solve celebration glow from the next frame on (R03-G09-07 plan §Celebration; T-R03G0907-017): every
    /// part draw writes its rim gain `u_rim` = (`look.rimBase`, `look.rimSpan`, (solved ? `look.solvedGain` : 1) ·
    /// factor) and its cores `u_core` = (`look.beadCore` · factor, `look.gateCore` · factor, `look.pointerCore`), so
    /// the solved rim, the held beads and the holding gates brighten; `GuideCelebration` supplies the factor frame by
    /// frame. A uniform only: nothing is rebuilt and no GL call is made here.
    ///
    /// Range: a non-finite factor gives 1; others are clamped to 1 … 2; 1 writes the look's unchanged values.
    /// Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = PolarWaveglassShaders.celebrationFactor(factor)
    }

    /// The clue kind whose cell a clue draw of part `key` writes (internal; tests; T-R03G0907-017): the rim
    /// `.beadHeld` (cell 0.16), the gates `.gateHolds` (0.07) and the shards `.shardClear` (0.06); their variants
    /// choose the mark per fragment, so only the switch and the cell are read. nil for every other part and the
    /// backdrop (the clue is then written off). Cost: O(1). Deterministic.
    nonisolated static func clueKind(for key: WaveglassLitKey) -> PolarClueKind? {
        guard let kind = key.kind else { return nil }
        switch kind {
        case .rim: return .beadHeld
        case .gates: return .gateHolds
        case .shards: return .shardClear
        case .frame, .disk, .lens: return nil
        }
    }

    /// The highlight a draw of part (`kind`, `index`) writes (internal; tests): `highlight(_:strength:key:snapshot:)`
    /// of the current selection over the handed snapshot. Cost: O(lenses). Deterministic.
    func highlight(kind: PolarPartKind, index: Int) -> (strength: Double, codes: ClosedRange<Int>) {
        Self.highlight(selectionHighlight.key, strength: selectionHighlight.strength,
                       key: WaveglassLitKey(kind: kind, index: index), snapshot: snapshot)
    }

    /// The highlight of a part that draws none: strength 0 over the whole part (−1 … −1).
    nonisolated static let noHighlight: (strength: Double, codes: ClosedRange<Int>) =
        (0, HighlightUniforms.wholePart...HighlightUniforms.wholePart)

    /// The lens codes a dial's highlight covers (data-model.md §Highlight coverage): twist 0 … 1 (the centre and the
    /// pointer), petals 2 … 2 (the petal marks), amplitude 3 … 3 (the amplitude marks). Cost: O(1). Deterministic.
    nonisolated static func lensCodes(_ dial: PolarDial) -> ClosedRange<Int> {
        switch dial {
        case .twist: return 0...1
        case .petals: return 2...2
        case .amplitude: return 3...3
        }
    }

    /// The highlight of part `key` under `selection` at `strength` over `snapshot` (data-model.md §Highlight
    /// coverage): lens part i for `.dial` of lens i with ``lensCodes(_:)`` when the snapshot has a record of lens i;
    /// rim part 0 for `.crest(c)` with code c + 1 when c is one of the snapshot's crests and c + 1 <
    /// `WaveglassPartCodes.rimScale`; gates part 0 for `.gate(g)` with code g + 1 when g is one of the snapshot's gates
    /// and g + 1 < `WaveglassPartCodes.gateScale`; shards part 0 for `.shard(s)` with code s + 1 when s is one of the
    /// snapshot's shards and s + 1 < `WaveglassPartCodes.shardScale`; ``noHighlight`` for every other part, the
    /// backdrop, a strength of 0 and nothing selected.
    ///
    /// Range: strength 0 … 1 as given; codes −1 … −1, 0 … 1, or a single code 1 … scale − 1. Cost: O(lenses).
    /// Deterministic.
    nonisolated static func highlight(_ selection: PolarSelection?, strength: Double, key: WaveglassLitKey,
                                      snapshot: PolarSceneSnapshot) -> (strength: Double, codes: ClosedRange<Int>) {
        guard let selection, strength > 0, let kind = key.kind else { return noHighlight }
        switch selection {
        case .dial(let variable):
            guard kind == .lens, key.index == variable.lens,
                  lensRecord(variable.lens, in: snapshot) != nil else { return noHighlight }
            return (strength, lensCodes(variable.dial))
        case .crest(let crest):
            guard kind == .rim, key.index == 0, crest >= 0, crest < snapshot.rim.crests.count,
                  crest + 1 < WaveglassPartCodes.rimScale else { return noHighlight }
            return (strength, (crest + 1)...(crest + 1))
        case .gate(let gate):
            guard kind == .gates, key.index == 0, gate >= 0, gate < snapshot.gates.count,
                  gate + 1 < WaveglassPartCodes.gateScale else { return noHighlight }
            return (strength, (gate + 1)...(gate + 1))
        case .shard(let shard):
            guard kind == .shards, key.index == 0, shard >= 0, shard < snapshot.shards.count,
                  shard + 1 < WaveglassPartCodes.shardScale else { return noHighlight }
            return (strength, (shard + 1)...(shard + 1))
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
    ///
    /// Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: PolarPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: WaveglassLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: WaveglassLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`) is drawn in (internal; tests); nil before the part was built.
    /// Cost: O(1).
    func programClass(_ kind: PolarPartKind, _ index: Int) -> Int? {
        parts.programClass(for: WaveglassLitKey(kind: kind, index: index))
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The glow of `look` with its intensity scaled by `variety.bloom` and capped at `GlowSetting.intensityCap` (1.5;
    /// FR-R03G0905-009), every other field kept; nil when the look has no glow. A scaled setting the shared check
    /// refuses (it cannot for a checked look and variety, whose soft start already exceeds every part cap) keeps the
    /// unscaled glow.
    ///
    /// Range: any look and variety. Cost: O(1). Deterministic.
    public static func glow(of look: WaveglassLook, variety: WaveglassVariety) -> GlowSetting? {
        look.scaledGlow(variety: variety)
    }

    /// The effect graph of `look` in `variety`: the graph of `glow(of:variety:)` (the emissive pass, plus the shared
    /// flash limit pass with half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no
    /// glow. For a look of `WaveglassLookTable.standard` this equals `WaveglassLookTable.glowGraph(tier: look.tier,
    /// reduceFlashing:variety:)` or the pass-through graph at tier 3.
    ///
    /// Range: any look and variety. Cost: O(1). Deterministic.
    public static func graph(look: WaveglassLook, variety: WaveglassVariety = .neutral,
                             reduceFlashing: Bool) -> EffectGraphDescription {
        EffectScene.glowGraph(glow(of: look, variety: variety), reduceFlashing: reduceFlashing)
    }

    /// The lit drawing of `level` at `setting` with `look`, `palette` and `variety` wrapped in the shared
    /// `EffectScene` with the look's glow scaled by the bloom (`EffectScene.glowWrapped` with
    /// `glow(of:variety:)`); `bypassEffects` is set when the look has no glow; the scene's own limiter stays off (the
    /// graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    ///
    /// Range: as `init`. Cost: as `init`; GPU work starts at the host's `setup`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: PolarWaveglassLevel, setting: PolarSetting, look: WaveglassLook,
                                   palette: WaveglassPalette, variety: WaveglassVariety = .neutral,
                                   reduceFlashing: Bool) throws -> EffectScene {
        let lit: PolarWaveglassLitDrawing = try PolarWaveglassLitDrawing(level: level, setting: setting, look: look,
                                                                         palette: palette, variety: variety,
                                                                         reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look, variety: variety),
                                       reduceFlashing: reduceFlashing)
    }

    /// Switches `scene` to `look`, a governor step that keeps the level's bloom: when its content is a
    /// `PolarWaveglassLitDrawing`, that drawing's `setLook(_:)` and `setReduceFlashing(_:)`, then
    /// `EffectScene.applyGlow(glow(of: look, variety: drawing.variety), reduceFlashing:)` (the graph assigned only when
    /// it changes); another content gets the glow step with the neutral variety.
    ///
    /// Range: any look. Cost: O(1) plus what `setLook(_:)` costs. Deterministic.
    public static func applyVaried(_ look: WaveglassLook, reduceFlashing: Bool, to scene: EffectScene) {
        var variety: WaveglassVariety = .neutral
        if let lit = litDrawing(of: scene) {
            lit.setLook(look)
            lit.setReduceFlashing(reduceFlashing)
            variety = lit.variety
        }
        scene.applyGlow(glow(of: look, variety: variety), reduceFlashing: reduceFlashing)
    }

    // MARK: RenderScene

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot. The `RenderScene` methods come from
    /// `LitPartRenderScene`: the black clear, the backdrop, then frame, shards, disk, lenses, gates and rim with depth
    /// testing, then the colour blit; the flat drawing while falling back. Cost: O(1).
    public var litContent: PolarSceneSnapshot? { snapshot }

    // MARK: Codes

    /// A part's mesh with uv.x 0 on every vertex and uv.y kept (code 0). Cost: O(vertices). Deterministic.
    nonisolated static func neutral(_ mesh: Mesh) -> Mesh {
        VertexCode.uncoded(mesh)
    }

    /// The coded copy of `part` of `snapshot` by the shared per-part rule `WaveglassPartCodes.coded(_:snapshot:level:)`
    /// (so that it equals `WaveglassPartCodes.codedParts`); the frame and the disk (no copy) keep their mesh; a
    /// refused part gets `neutral(_:)` and its failure text. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: PolarScenePart, snapshot: PolarSceneSnapshot,
                                 level: PolarWaveglassLevel) -> CodedPart {
        do throws(WaveglassLookError) {
            let mesh: Mesh = try WaveglassPartCodes.coded(part, snapshot: snapshot, level: level) ?? part.mesh
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: neutral(part.mesh), failure: "\(error)")
        }
    }

    /// The disk centre whose projection centres the backdrop: the world origin (R03-G09-04 research D2).
    nonisolated static let diskCentre: Vec3 = Vec3(0, 0, 0)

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

    /// The counts `u_counts` of `snapshot`: its crests, gates and shards (a code past its count draws metal).
    /// Cost: O(1). Deterministic.
    nonisolated static func counts(_ snapshot: PolarSceneSnapshot) -> (crests: Int, gates: Int, shards: Int) {
        (snapshot.rim.crests.count, snapshot.gates.count, snapshot.shards.count)
    }

    /// The lens record of lens `index` in `snapshot`, or nil when the snapshot has none (the lens then draws all
    /// metal). Cost: O(lenses). Deterministic.
    nonisolated static func lensRecord(_ index: Int, in snapshot: PolarSceneSnapshot) -> PolarLensRecord? {
        snapshot.lenses.first { (record: PolarLensRecord) -> Bool in record.lens == index }
    }

    // MARK: Snapshots

    /// Brings the handed snapshot to the requested setting and the look's tier; a refusal sets `sceneReason` and keeps
    /// the previous picture.
    private func refresh() {
        let next: PolarSceneSnapshot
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
    func useSnapshotForTesting(_ snapshot: PolarSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }

    /// Derives the state uniforms of the snapshot, codes the parts whose mesh changed, hands the coded copies in scene
    /// order and the backdrop quad last to the shared drawing, records `codeReason` and updates the fallback.
    /// No GL call.
    private func hand(_ snapshot: PolarSceneSnapshot) {
        states = WaveglassStateUniforms(snapshot: snapshot, level: level, palette: palette, variety: variety)
        let level: PolarWaveglassLevel = self.level
        let pass: CodedPartCache<WaveglassLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: PolarScenePart) -> WaveglassLitKey in WaveglassLitKey(kind: part.kind, index: part.index) },
            source: { (part: PolarScenePart) -> Mesh in part.mesh },
            label: { (part: PolarScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: PolarScenePart) -> CodedPart in
                Self.code(part, snapshot: snapshot, level: level)
            })
        var list: [LitPart<WaveglassLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            list.append(LitPart(key: WaveglassLitKey(kind: part.kind, index: part.index), mesh: entry.mesh,
                                programClass: PolarWaveglassShaders.program(of: part.kind)))
        }
        list.append(LitPart(key: WaveglassLitKey.backdrop, mesh: PolarWaveglassShaders.backdropMesh,
                            programClass: PolarWaveglassShaders.backdropProgram))
        codeReason = pass.failureReason
        self.snapshot = snapshot
        handed = list
        publishParts()
        fallback?.update(snapshot)
    }

    /// Hands the coded parts to the shared drawing, the highlighted part (strength > 0 over the handed snapshot) in
    /// its program's highlight variant class (`PolarWaveglassShaders.highlightVariant(of:)`: lenses 3 → 7, gates
    /// 4 → 8, shards 1 → 9, rim 5 → 10) and every other in its base class (R03-G09-06); while the clues are on, the
    /// shards, gates and rim parts then move to their clue variant (1 → 11, 4 → 12, 5 → 13, 9 → 14, 8 → 15,
    /// 10 → 16; R03-G09-07 T-R03G0907-017). With nothing highlighted and the clues off the list is the handed one
    /// unchanged. No GL call. Cost: O(parts + lenses).
    private func publishParts() {
        let selection: PolarSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        let snapshot: PolarSceneSnapshot = self.snapshot
        let cluesOn: Bool = self.cluesOn
        parts.update(handed.map { (part: LitPart<WaveglassLitKey>) -> LitPart<WaveglassLitKey> in
            var programClass: Int = part.programClass
            if Self.highlight(selection, strength: strength, key: part.key, snapshot: snapshot).strength > 0 {
                programClass = PolarWaveglassShaders.highlightVariant(of: programClass)
            }
            if cluesOn { programClass = PolarWaveglassShaders.clueVariant(of: programClass) }
            guard programClass != part.programClass else { return part }
            return LitPart(key: part.key, mesh: part.mesh, programClass: programClass)
        })
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`). Cost: O(parts). Deterministic.
    public func unlitDrawing() -> PolarWaveglassGeometryDrawing? {
        PolarWaveglassGeometryDrawing(snapshot: snapshot)
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// the look (with the solved factor and the variety) on every draw; the backdrop with depth writes off, its centre
    /// and half diagonal; parts with depth writes on, camera, beat, the radii and reach, the bead, gate and shard
    /// states and the counts; each lens its dial flags; a highlight variant (R03-G09-06) its base class's uniforms and
    /// its highlight strength and codes; every part (R03-G09-07) the celebrated rim gain and cores, and a clue variant
    /// its base class's uniforms and the clue uniforms of its part's cell. Called by the shared lifecycle after it
    /// synced the parts (`LitPartRenderScene`).
    ///
    /// Cost: one draw per part plus the backdrop; O(72) uniform floats per part draw. Deterministic.
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: PolarSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? PolarWaveglassSceneCompiler.camera(snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = Self.backdropCentre(Self.diskCentre, viewProjection: cameraFrame.viewProjection,
                                                       width: width, height: height)
        let halfDiagonal: Float = Self.halfDiagonal(width: width, height: height)
        let look: WaveglassLook = self.look
        let beat: Int = drawnBeat()
        let state: WaveglassStateUniforms = states
        let counts: (crests: Int, gates: Int, shards: Int) = Self.counts(snapshot)
        let selection: PolarSelection? = selectionHighlight.key
        let strength: Double = selectionHighlight.strength
        let celebration: Double = celebrationFactor
        try parts.draw(context: context, order: PolarWaveglassShaders.programOrder) { key, classIndex, program in
            PolarWaveglassShaders.setLookUniforms(program, look: look, states: state)
            if classIndex == PolarWaveglassShaders.backdropProgram {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                PolarWaveglassShaders.setBackdropFrame(program, centre: centre, halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            PolarWaveglassShaders.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            PolarWaveglassShaders.setBeat(program, beat: beat, look: look)
            PolarWaveglassShaders.setStates(program, states: state, counts: counts)
            // T-R03G0907-017 (plan §Celebration): the celebrated glow after the look's; factor 1 writes the look's.
            PolarWaveglassShaders.setCelebration(program, look: look, solved: state.solved, factor: celebration)
            if PolarWaveglassShaders.isClueVariant(classIndex) {
                // T-R03G0907-017: a clue draw writes all four clue uniforms with its part's cell.
                PolarWaveglassShaders.setClue(program, kind: Self.clueKind(for: key))
            }
            if PolarWaveglassShaders.isHighlightVariant(classIndex) {
                // R03-G09-06: a variant draw writes its highlight (strength 0 over −1 when it no longer covers).
                let lit: (strength: Double, codes: ClosedRange<Int>) = Self.highlight(selection, strength: strength,
                                                                                      key: key, snapshot: snapshot)
                PolarWaveglassShaders.setHighlight(program, strength: lit.strength, codes: lit.codes)
            }
            if PolarWaveglassShaders.baseProgram(of: classIndex) == PolarWaveglassShaders.lensesProgram {
                PolarWaveglassShaders.setLens(program, record: Self.lensRecord(key.index, in: snapshot))
            }
        }
    }
}

extension PolarWaveglassLitDrawing: GlowLitScene {
    /// The shared glow setting of `look` with the neutral variety (`GlowLitScene`: `litDrawing(of:)` and
    /// `apply(_:reduceFlashing:to:)`, a governor step: the drawing's look, its Reduce Flashing record, the glow graph
    /// assigned only when it changes, `bypassEffects` and the scene's own limiter off). The level's bloom is kept by
    /// `applyVaried(_:reduceFlashing:to:)`. Cost: O(1). Deterministic.
    public static func glow(of look: WaveglassLook) -> GlowSetting? {
        look.glow
    }
}

/// The lit drawing reports its fallback and sheds its GPU objects through the shared `LitEffectSlot`'s
/// `LitFallbackReporting`: it already has `fallbackReason` (the shared lit lifecycle's) and `releaseGPU()` (every lit,
/// retired and fallback GPU object, rebuilt from the CPU state on the next frame), both on the main actor, so the
/// conformance adds no member.
///
/// Cost: none added; the members' own costs (O(1) and O(parts)). Deterministic.
extension PolarWaveglassLitDrawing: LitFallbackReporting {}
#endif
