// HarmonicArchipelagoLitDrawing — feature R03-G04-05 T-R03G0405-019 (agent E) (FR-R03G0405-001 … 005, 007, 009, 010,
// 011; research D3, D5, D6, D7, D8; data-model.md §HarmonicArchipelagoLitDrawing state, §State transitions; plan
// §Context lifecycle, §Analysis amendments A1; contracts/look.md). Draws one Harmonic Archipelago level lit through the
// shared keyed lit part drawing `LitPartDrawing<ArchipelagoLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer`
// per part with its class's program (`HarmonicArchipelagoShaders`, `HA_CLASS` 0 island, 1 membrane, 2 stone, 3 storm),
// into the shared drawing's owned colour and depth target cleared black, opaque, depth test LESS, in the class order
// island, stone, storm, membrane, then blitted to `context.framebuffer`. The camera is the given one, or
// `HarmonicArchipelagoSceneCompiler.camera` of the drawn snapshot (as the unlit drawing frames it) when none is given.
// `effectScene(...)` wraps the drawing in the shared `EffectScene` with the look's glow graph.
//
// Snapshots and colour (FR-R03G0405-003, 005; research D5, D6, D8): the drawing owns an `ArchipelagoSceneCache` of the
// level and asks it for the snapshot at the drawn setting, the membrane tick `look.tick(beat:)` of the drawn beat and
// the look's QUALITY tier (the cache derives the detail tier, plan A1). Each snapshot is coloured once by
// `ArchipelagoInterference.colored(_:level:)` (membranes: uv.x = (value + 1) ÷ 2 by ring; islands: the crown flag) and
// kept per tick for the current setting and tier (at most 7 entries), so a tick that comes round again re-uses its
// coloured meshes and a tick step only hands new membrane meshes (islands, stones and storm are equal and are not
// rebuilt). The membrane states `ArchipelagoMembraneStates(level:settings:)` are derived from the field once per
// setting and written per membrane draw as `u_held`; the beat (`setBeat(_:)`, reduced mod the look's period; 0 under
// `setReduceMotion(true)`) is `u_beat`. A state change is a uniform only. Drawing reads the level and settings only;
// it never changes a Core value (FR-R03G0405-010).
//
// Interference failure (fail closed per membrane): a membrane the colouring could not colour (its
// `membraneFailures` entry) is drawn lit with uv.x 0.5 on every vertex (value 0) and `interferenceReason` records why;
// every other part still draws lit and `fallbackReason` stays nil.
//
// GPU ownership is the shared drawing's (research D3): renderers belong to the context generation that made them,
// are built lazily on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from
// `setup` to `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class)
// and the retire limit is the shared one.
//
// Fallback (fail closed, FR-R03G0405-011): a renderer build that throws (program expansion, compile or link; a
// buffer), a draw that throws, or the setup seam sets `fallbackReason`, releases every lit GPU object and hands
// drawing to an owned `HarmonicArchipelagoGeometryDrawing` (the R03-G04-04 unlit drawing) set up on the same context,
// in the same frame; if that fails too it draws only the black clear. `render` does not throw in practice. A new
// context (`setup`) drops the fallback and tries the lit path again. A snapshot the cache refuses sets `sceneReason`
// and keeps the previous picture (the black clear when there is none).
//
// The selection — feature R03-G04-06 T-R03G0406-021 (agent E) (FR-R03G0406-006; SC-R03G0406-007; research D5;
// contracts/interaction.md §HarmonicArchipelagoExperience): `setSelection(_:gain:)` stores the selection and its
// gain; every part draw writes `u_select` (`HarmonicArchipelagoShaders.setSelect`): the gain on part (.island, i) for
// `.island(i)` (one part holds the island's rock and crown) or part (.membrane, b) for `.bridge(b)`, 0 on every other
// part, since all parts of a class share one program. A uniform only: no renderer or program is rebuilt,
// `partBuilds` does not change and no GL call is made when it is set; with no selection every draw writes 0, which
// takes the R03-G04-05 shading path and leaves the lit stills bit-identical. While falling back to the unlit drawing
// no selection is drawn; the selection is kept and draws again after a new `setup` brings the lit path back.
//
// Clues and celebration — feature R03-G04-07 T-R03G0407-017 (agent G) (FR-R03G0407-008, 010; US4; plan §Per-part
// clue; contracts/guide.md §HarmonicArchipelagoExperience), as Ripple Clockwork's R03-G02-07 lit drawing:
// - `setClues(level:on:)` stores the level and the clue switch and looks up the clue of every handed part once:
//   `ArchipelagoClueSet.clue(kind:index:level:settings:)` with the DRAWN setting (`settings`, the one
//   `update(settings:)` stored: the preview's while a pending count is shown), so a membrane's verdict pattern follows
//   the drawn verdict. `update(settings:)` repeats the lookup. Every part draw writes the four clue uniforms through
//   the shared `SurfaceClueUniforms.write` (no local copy): membranes, stone groups and the storm with their clue
//   and cell; islands, an index the lookup gives nothing for, and every part while the switch is off or no level is
//   set write the clue off (nil shape: 0, 0, 0, 0), so no part inherits another's clue from the shared program and
//   clues off gives the R03-G04-06 frame bit for bit. The island program has no clue uniform (the writes are
//   skipped).
// - `setCelebration(factor:)` stores the solve celebration glow (`GuideCelebration.glowFactor(t:reduced:)`),
//   clamped to 1 … 2 (non-finite: 1); membrane draws scale their emissive core gain `u_core` by it
//   (`HarmonicArchipelagoShaders.setCelebration`). 1 (the default) writes nothing extra, so stills stay
//   byte-identical (Prism Symphony's implement amendment I5).
// - Reduce Motion stays `setReduceMotion(_:)` (beat and membrane tick 0); nothing is added for it.
// - The unlit fallback (`HarmonicArchipelagoGeometryDrawing`) has no surface-clue path (spec edge case "Clue on the
//   unlit fallback"): while it draws no clue and no celebration is drawn; the switch and level are kept and draw again
//   after a new `setup` brings the lit path back. The presentation shows `ArchipelagoComfortMapping.fallbackNotice`
//   in the guide panel's note while `cluesOn` and `fallbackReason` is set.
// All three are uniforms only: nothing is rebuilt, `partBuilds` does not change and no GL call is made when they are
// set.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import HarmonicArchipelagoScene
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Harmonic Archipelago part's identity across snapshots: its kind and its index within the kind (internal; the
/// key of the shared lit part drawing and of the tests).
struct ArchipelagoLitKey: Hashable, Sendable {
    /// The part's kind.
    let kind: ArchipelagoPartKind
    /// The part's index within its kind (islands and membranes by level index, stone parts by bridge, 0 for storm).
    let index: Int
}

/// Draws a Harmonic Archipelago level lit by an `ArchipelagoLook` through the shared OpenGL ES path with depth testing,
/// with the membranes shaded by their interference, held or ghost by the field's verdicts, and the beat's shimmer and
/// rhythm, on the main thread; falls back to the unlit drawing when a program cannot be built.
///
/// Cost per frame: one draw per part, a clear and a blit. Rebuilds are lazy and limited to changed parts; a look within
/// the same tier, a beat inside the same tick or a state change sets uniforms only. Deterministic: the same level,
/// setting, look, beat, camera, size and context give the same pixels; nothing reads time or randomness.
@MainActor
public final class HarmonicArchipelagoLitDrawing: RenderScene {
    /// The failure injected by the test seams.
    struct InjectedFailure: Error, CustomStringConvertible {
        let description: String
    }

    /// One coloured tick: the cache's snapshot and its interference colouring.
    struct ColouredTick {
        /// The snapshot at the tick, setting and quality tier.
        let snapshot: ArchipelagoSceneSnapshot
        /// The coloured parts, the lift scale and the membranes that could not be coloured.
        let scene: ArchipelagoColoredScene
    }

    /// Why the unlit drawing draws instead of the lit one; nil while the lit path draws. Set when a part program (or
    /// another lit GPU object) cannot be built, a lit draw throws or the setup seam is on; cleared by the next `setup`
    /// (a new context).
    public private(set) var fallbackReason: String?

    /// Why at least one membrane is drawn with interference value 0 (uv.x 0.5) instead of its lifts; nil while every
    /// membrane is coloured. Set by the colouring of the drawn snapshot.
    public private(set) var interferenceReason: String?

    /// Why the scene cache refused the last requested snapshot (the previous picture, or the black clear, is kept);
    /// nil while the drawn snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `HarmonicArchipelagoSceneCompiler.camera`. The
    /// unlit fallback always uses `HarmonicArchipelagoSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses.
    public private(set) var look: ArchipelagoLook

    /// The drawn setting of the level (one mode index and one step per island).
    public private(set) var settings: ArchipelagoSettings

    /// The beat of the next frame as given to `setBeat(_:)` (any integer; reduced mod `look.beatPeriod` when drawn).
    public private(set) var beat: Int = 0

    /// Whether Reduce Motion holds the drawn beat (and so the membrane tick) at 0.
    public private(set) var reduceMotion: Bool = false

    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    public private(set) var reduceFlashing: Bool

    /// The number of lit part renderers currently built (0 … the snapshot's part count); 0 after `releaseGPU()`,
    /// `teardown` or a fallback and before the first frame. Cost: O(1).
    public var gpuParts: Int { parts.gpuParts }

    /// The membrane tick the next frame draws: `look.tick(beat:)` of the drawn beat, 0 … 6. Cost: O(1).
    public var tick: Int { look.tick(beat: drawnBeat()) }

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
    private(set) var fallback: HarmonicArchipelagoGeometryDrawing?
    /// The membrane states of the current setting (internal; tests).
    private(set) var membraneStates: ArchipelagoMembraneStates
    /// The snapshot handed to the shared drawing, or nil before the first accepted snapshot (internal; tests: masks
    /// through `ProjectedCoverage`).
    private(set) var snapshot: ArchipelagoSceneSnapshot?
    /// The lift scale of the drawn colouring in grid units, 0 before the first (internal; tests).
    private(set) var liftScale: Int = 0
    /// The coloured ticks of the current setting and tier, by tick (internal; tests: at most 7).
    private(set) var colouredTicks: [Int: ColouredTick] = [:]
    /// The number of `ArchipelagoInterference.colored` calls since creation (internal; tests prove the tick cache).
    private(set) var colourings: Int = 0
    /// The tick of the handed snapshot, nil before the first (internal; tests).
    private(set) var shownTick: Int?
    /// The selected island or bridge (internal; tests): its island or membrane part draws the selection; nil for
    /// none. Set by `setSelection(_:gain:)`.
    private(set) var selected: ArchipelagoSelection?
    /// The selection gain of the selected part (internal; tests), 0 … 1 (0 while nothing is selected).
    private(set) var selectionGain: Double = 0
    /// The level whose clues the clue drawing uses (internal; tests); set by `setClues(level:on:)`.
    private(set) var clueLevel: HarmonicArchipelagoLevel?
    /// Whether parts draw their clues (internal; tests and the presentation's fallback note); set by
    /// `setClues(level:on:)`.
    private(set) var cluesOn: Bool = false
    /// The clue and cell of every clued part at the drawn setting (internal; tests): empty while the switch is off or
    /// no level is set; a part without an entry draws no clue. Rebuilt by `setClues(level:on:)` and
    /// `update(settings:)`.
    private(set) var clueTable: [ArchipelagoLitKey: (clue: ArchipelagoClue, cell: Double)] = [:]
    /// The solve celebration glow factor of every membrane part (internal; tests), 1 … 2 (1 while nothing is
    /// celebrated); set by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1

    private let level: HarmonicArchipelagoLevel
    private var cache: ArchipelagoSceneCache
    private var roles: [ArchipelagoLitKey: SIMD3<Double>] = [:]
    private let parts: LitPartDrawing<ArchipelagoLitKey>
    private let memoryWarnings: MemoryWarningObserver = MemoryWarningObserver()
    private let clearScene: ClearColorScene = ClearColorScene(red: 0, green: 0, blue: 0)

    /// A lit drawing of `level` at `settings` with `look`; `reduceFlashing` is recorded for the presentation. The
    /// membrane states are derived and the snapshot at beat 0 is compiled and coloured now; no GPU work happens before
    /// the host's `setup` and first frame. A setting the compiler refuses sets `sceneReason` (the drawing then shows
    /// the black clear). Cost: one scene compile plus O(membrane and island vertices + bridges² · 7).
    public init(level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings, look: ArchipelagoLook,
                reduceFlashing: Bool = false) {
        self.level = level
        self.settings = settings
        self.look = look
        self.reduceFlashing = reduceFlashing
        self.cache = ArchipelagoSceneCache(level: level)
        self.membraneStates = ArchipelagoMembraneStates(level: level, settings: settings)
        self.parts = LitPartDrawing<ArchipelagoLitKey>(label: "harmonic-archipelago-lit") { classIndex in
            HarmonicArchipelagoShaders.programSource(classIndex: classIndex)
        }
        parts.clearColor = Vec4(0, 0, 0, 1)
        refresh()
    }

    /// Replaces the drawn setting: recomputes the membrane states, drops the coloured ticks of the old setting, colours
    /// the snapshot at the current tick (which recomputes the lift scale) and hands the parts to the shared drawing;
    /// the next frame rebuilds only the parts whose mesh changed (the changed islands and the membranes of their
    /// bridges). No GL call is made here. Cost: one cached snapshot, O(membrane and island vertices + 7 · bridges²).
    /// With clues on, the clue of every part is looked up again at the new setting (R03-G04-07).
    public func update(settings: ArchipelagoSettings) {
        self.settings = settings
        membraneStates = ArchipelagoMembraneStates(level: level, settings: settings)
        colouredTicks = [:]
        refresh()
        rebuildClues()
    }

    /// Replaces the look. Within the same quality tier and beat period only uniforms change; a new tier drops the
    /// coloured ticks and requests the snapshot at the new quality tier (only parts whose detail tier changed are
    /// rebuilt), a new period may move the tick. Cost: O(1), or one cached snapshot and its colouring.
    public func setLook(_ look: ArchipelagoLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { colouredTicks = [:] }
        if tierChanged || tick != shownTick { refresh() }
    }

    /// Sets the beat of the next frame (research D8): the caller's frame index modulo the beat period; any integer is
    /// reduced mod `look.beatPeriod` when drawn. Inside one tick a uniform only (nothing is rebuilt, no GL call); a
    /// tick step hands the tick's coloured membranes (cached after the first time). Cost: O(1), or one cached snapshot
    /// and at most one colouring on a tick step. Deterministic.
    public func setBeat(_ beat: Int) {
        self.beat = beat
        if tick != shownTick { refresh() }
    }

    /// Turns Reduce Motion on or off: while on, the drawn beat and tick are 0 whatever `setBeat(_:)` was given, so two
    /// frames are bit-identical. Cost: O(1), or one cached snapshot when the tick changes. Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
        if tick != shownTick { refresh() }
    }

    /// Records the Reduce Flashing setting of the wrapping effect scene. Nothing is rebuilt. Cost: O(1).
    public func setReduceFlashing(_ reduceFlashing: Bool) {
        self.reduceFlashing = reduceFlashing
    }

    /// Shows the selected island (part (.island, i): its rock and crown) or bridge (part (.membrane, b)) with
    /// selection strength `gain` from the next frame on (FR-R03G0406-006; research D5:
    /// `ArchipelagoInputSettings.highlightGain`). A uniform only: nothing is rebuilt and no GL call is made here;
    /// while the drawing falls back to the unlit picture no selection is drawn.
    ///
    /// Range: `gain` is clamped to 0 … 1; a non-finite or non-positive gain, or `selection` nil, selects nothing (the
    /// R03-G04-05 picture). An index that no part carries selects nothing. Cost: O(1). Deterministic.
    public func setSelection(_ selection: ArchipelagoSelection?, gain: Double) {
        guard let selection, gain.isFinite, gain > 0 else {
            selected = nil
            selectionGain = 0
            return
        }
        selected = selection
        selectionGain = min(gain, 1)
    }

    /// Turns the colour-independent clues on or off for `level` from the next frame on (FR-R03G0407-008; plan
    /// §Per-part clue): each membrane draws its bridge's shape with its verdict pattern (solid holds, stripes unsafe),
    /// each stone group its bridge's shape with dots and the storm the plus crosshatched, each from
    /// `ArchipelagoClueSet.clue(kind:index:level:settings:)` at the drawn setting and that lookup's cell; islands
    /// never draw one. A uniform only: nothing is rebuilt and no GL call is made here. The unlit fallback draws no
    /// clue (see the file header).
    ///
    /// Range: `level` nil, or `on` false, draws no clue on any part (fail closed); the level should be the one the
    /// drawing was made for, and an index the lookup gives nothing for draws no clue. Off gives the R03-G04-06
    /// picture bit for bit. Cost: one `ArchipelagoClueSet.clue` lookup per handed part while on, O(1) while off.
    /// Deterministic.
    public func setClues(level: HarmonicArchipelagoLevel?, on: Bool) {
        clueLevel = level
        cluesOn = on
        rebuildClues()
    }

    /// Sets the solve celebration glow of every membrane part from the next frame on: each held membrane draws its
    /// core gain `membraneCore · factor` (`HarmonicArchipelagoShaders.setCelebration`);
    /// `GuideCelebration.glowFactor(t:reduced:)` supplies the factor frame by frame, so under Reduce Flashing the
    /// reduced curve is drawn. A uniform only: nothing is rebuilt and no GL call is made here. The unlit fallback
    /// draws no celebration.
    ///
    /// Range: `factor` is clamped to 1 … 2; a non-finite factor gives 1, and 1 writes nothing extra (the R03-G04-06
    /// picture bit for bit). Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = factor.isFinite ? min(max(factor, 1), 2) : 1
    }

    /// The clue of a part draw and its cell (internal; tests): the `clueTable` entry of part (`kind`, `index`) while
    /// `cluesOn` and `clueLevel` is set; nil (cell 0) otherwise and for every part the lookup gives none (islands
    /// always). Cost: O(1). Deterministic.
    func clue(kind: ArchipelagoPartKind, index: Int) -> (clue: ArchipelagoClue?, cell: Double) {
        Self.clue(clueTable, key: ArchipelagoLitKey(kind: kind, index: index))
    }

    /// The clue of part `key` in `table` (the draw closure's copy of `clue(kind:index:)`): the entry, or (nil, 0).
    /// Cost: O(1). Deterministic.
    nonisolated static func clue(_ table: [ArchipelagoLitKey: (clue: ArchipelagoClue, cell: Double)],
                                 key: ArchipelagoLitKey) -> (clue: ArchipelagoClue?, cell: Double) {
        guard let found = table[key] else { return (nil, 0) }
        return (found.clue, found.cell)
    }

    /// The celebration factor of a part draw (internal; tests): `celebrationFactor` for membrane parts, 1 for every
    /// other part. Cost: O(1). Deterministic.
    func celebration(kind: ArchipelagoPartKind) -> Double {
        kind == .membrane ? celebrationFactor : 1
    }

    /// The `u_select` value of a draw of part (`kind`, `index`): `selectionGain` for the island part of a selected
    /// island or the membrane part of a selected bridge, 0 otherwise (internal; tests). Cost: O(1). Deterministic.
    func selectGain(kind: ArchipelagoPartKind, index: Int) -> Double {
        Self.selectGain(selected, gain: selectionGain, key: ArchipelagoLitKey(kind: kind, index: index))
    }

    /// The selection strength of part `key` under `selection` and `gain` (the draw closure's copy of
    /// `selectGain(kind:index:)`). Cost: O(1). Deterministic.
    nonisolated static func selectGain(_ selection: ArchipelagoSelection?, gain: Double,
                                       key: ArchipelagoLitKey) -> Double {
        switch (selection, key.kind) {
        case (.island(let i)?, .island) where i == key.index: return gain
        case (.bridge(let b)?, .membrane) where b == key.index: return gain
        default: return 0
        }
    }

    /// The beat a frame writes as `u_beat` (internal; tests): 0 under Reduce Motion, else `beat` reduced into
    /// 0 … `look.beatPeriod` − 1. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : TravellingWave.reducedBeat(beat, period: look.beatPeriod)
    }

    /// Releases every GPU object the drawing holds (part and retired renderers, the owned target, and the fallback's
    /// objects); the next frame rebuilds them from the CPU state. Objects of an ended context generation are only
    /// forgotten. Also run on the system's memory warning between `setup` and `teardown`. Idempotent.
    /// Cost: O(parts).
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The renderer currently built for part (kind, index), or nil (internal; lets the tests prove which renderers an
    /// update keeps). Cost: O(1).
    func renderer(_ kind: ArchipelagoPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: ArchipelagoLitKey(kind: kind, index: index))
    }

    /// Test seam (internal): draws `snapshot` (coloured now, not cached) instead of the cache's snapshot until the
    /// next setting, tier or tick change; lets a test hand a snapshot whose membrane mesh does not fit its bridge.
    func useSnapshotForTesting(_ snapshot: ArchipelagoSceneSnapshot) {
        colourings += 1
        let entry: ColouredTick = ColouredTick(snapshot: snapshot,
                                               scene: ArchipelagoInterference.colored(snapshot, level: level))
        hand(entry)
        shownTick = snapshot.tick
    }

    // MARK: Effect scene

    /// The graph an `EffectScene` holds while its effects are bypassed (a look without glow): the shared
    /// `EffectGraphDescription.passThrough`.
    public static let passThroughGraph: EffectGraphDescription = EffectGraphDescription.passThrough

    /// The effect graph of `look`: its glow setting's `graph(reduceFlashing:)` (the emissive pass, plus the shared
    /// flash limit pass with half the intensity under Reduce Flashing), or `passThroughGraph` when the look has no
    /// glow. For a look of `ArchipelagoLookTable.standard` this equals `glowGraph(tier: look.tier, reduceFlashing:)`
    /// or the pass-through graph. Cost: O(1). Deterministic.
    public static func graph(look: ArchipelagoLook, reduceFlashing: Bool) -> EffectGraphDescription {
        look.glow?.graph(reduceFlashing: reduceFlashing) ?? passThroughGraph
    }

    /// The lit drawing of `level` at `settings` with `look` wrapped in the shared `EffectScene` with the look's glow
    /// graph (`graph(look:reduceFlashing:)`); `bypassEffects` is set when the look has no glow; the scene's own
    /// limiter stays off (the graph carries it under Reduce Flashing). The drawing is the scene's `content`.
    /// Cost: as `init`; GPU work starts at the host's `setup`.
    public static func effectScene(level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings,
                                   look: ArchipelagoLook, reduceFlashing: Bool) -> EffectScene {
        let lit: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(level: level, settings: settings,
                                                                               look: look,
                                                                               reduceFlashing: reduceFlashing)
        let effect: EffectScene = EffectScene(content: lit, graph: graph(look: look, reduceFlashing: reduceFlashing))
        effect.bypassEffects = look.glow == nil
        // The look's glow graph carries the flash limiter under Reduce Flashing, so the scene's own stays off.
        effect.reduceFlashing = false
        return effect
    }

    /// The lit drawing inside a scene made by `effectScene(...)`; nil for any other scene. Cost: O(1).
    public static func litDrawing(of scene: EffectScene) -> HarmonicArchipelagoLitDrawing? {
        scene.content as? HarmonicArchipelagoLitDrawing
    }

    /// Switches a scene made by `effectScene(...)` to `look` (a governor step): the drawing's look (see `setLook(_:)`),
    /// its Reduce Flashing record, the glow graph (assigned only when it changes, since an assignment rebuilds the
    /// effect renderer), `bypassEffects` and the scene's own limiter (off). Cost: O(1), or one cached snapshot and
    /// its colouring on a tier change.
    public static func apply(_ look: ArchipelagoLook, reduceFlashing: Bool, to scene: EffectScene) {
        if let lit = litDrawing(of: scene) {
            lit.setLook(look)
            lit.setReduceFlashing(reduceFlashing)
        }
        let next: EffectGraphDescription = graph(look: look, reduceFlashing: reduceFlashing)
        if scene.graph != next { scene.graph = next }
        scene.bypassEffects = look.glow == nil
        scene.reduceFlashing = false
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
        memoryWarnings.start { [weak self] in self?.releaseGPU() }
        if failSetupForTesting {
            startFallback("setup: forced failure (test seam)", context: context)
        }
    }

    /// Nothing depends on the size: the aspect is read every frame and the owned target follows the context's size.
    public func resize(_ context: RenderContext) {
        fallback?.resize(context)
    }

    /// Draws the snapshot lit into `context.framebuffer`: the black clear, then island, stone, storm and membrane
    /// parts with depth testing, then the colour blit. While falling back, or when a build or draw fails now, the
    /// unlit drawing draws instead; with no snapshot only the black clear. Never throws in practice.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        if let fallback {
            try fallback.render(context, frame: frame)
            return
        }
        guard let snapshot, context.pixelWidth > 0, context.pixelHeight > 0 else {
            try clearScene.render(context, frame: frame)
            return
        }
        do {
            try parts.sync(context.resources)
            try drawLit(context, snapshot: snapshot)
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
        memoryWarnings.stop()
    }

    // MARK: Snapshots and colour

    /// The mesh of a membrane that cannot be coloured: every uv.x set to 0.5 (interference value 0), uv.y kept.
    /// Cost: O(vertices). Deterministic.
    nonisolated static func neutralMembrane(_ mesh: Mesh) -> Mesh {
        var copy: Mesh = mesh
        copy.uvs = mesh.uvs.map { Vec2(0.5, $0.y) }
        return copy
    }

    /// Brings the handed snapshot to the current tick: the cached coloured tick, or the cache's snapshot at (setting,
    /// tick, quality tier) coloured now and cached; a refusal sets `sceneReason` and keeps the previous picture.
    private func refresh() {
        let drawn: Int = tick
        if let entry = colouredTicks[drawn] {
            sceneReason = nil
            hand(entry)
            shownTick = drawn
            return
        }
        let next: ArchipelagoSceneSnapshot
        do {
            next = try cache.snapshot(settings: settings, tick: drawn, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        sceneReason = nil
        colourings += 1
        let entry: ColouredTick = ColouredTick(snapshot: next,
                                               scene: ArchipelagoInterference.colored(next, level: level))
        colouredTicks[drawn] = entry
        hand(entry)
        shownTick = drawn
    }

    /// Hands the coloured parts, in scene order, with their classes and role colours to the shared drawing (a membrane
    /// that could not be coloured with uv.x 0.5) and records `interferenceReason`; updates the fallback. With clues on,
    /// a part list whose keys changed has its clues looked up again (R03-G04-07). No GL call.
    private func hand(_ entry: ColouredTick) {
        let failures: [Int: String] = entry.scene.membraneFailures
        var list: [LitPart<ArchipelagoLitKey>] = []
        var table: [ArchipelagoLitKey: SIMD3<Double>] = [:]
        list.reserveCapacity(entry.scene.parts.count)
        for part in entry.scene.parts {
            let key: ArchipelagoLitKey = ArchipelagoLitKey(kind: part.kind, index: part.index)
            let failed: Bool = part.kind == .membrane && failures[part.index] != nil
            let mesh: Mesh = failed ? Self.neutralMembrane(part.mesh) : part.mesh
            list.append(LitPart(key: key, mesh: mesh, programClass: ArchipelagoPartClass(kind: part.kind).rawValue))
            table[key] = part.role.linear
        }
        if failures.isEmpty {
            interferenceReason = nil
        } else {
            let lines: [String] = failures.keys.sorted().map { "membrane \($0): \(failures[$0] ?? "")" }
            interferenceReason = "interference: " + lines.joined(separator: "; ")
        }
        let keysChanged: Bool = Set(table.keys) != Set(roles.keys)
        roles = table
        // R03-G04-07: a handed part list with other parts (a first accepted snapshot) needs its clues looked up.
        if keysChanged && cluesOn { rebuildClues() }
        liftScale = entry.scene.scale
        snapshot = entry.snapshot
        parts.update(list)
        fallback?.update(entry.snapshot)
    }

    // MARK: Private

    /// Looks up the clue of every handed part (the keys of `roles`) at the drawn setting while `cluesOn` and a level
    /// is set, islands excepted; clears the table otherwise. No GL call. Cost: one lookup per handed part.
    private func rebuildClues() {
        guard cluesOn, let level = clueLevel else {
            clueTable = [:]
            return
        }
        var table: [ArchipelagoLitKey: (clue: ArchipelagoClue, cell: Double)] = [:]
        for key in roles.keys where key.kind != .island {
            if let found = ArchipelagoClueSet.clue(kind: key.kind, index: key.index, level: level,
                                                   settings: settings) {
                table[key] = found
            }
        }
        clueTable = table
    }

    /// Records `reason`, releases every lit GPU object and sets up the owned unlit drawing on `context`; when its
    /// setup throws or there is no snapshot, no fallback is kept and `render` draws the black clear.
    private func startFallback(_ reason: String, context: RenderContext) {
        parts.release()
        let unlit: HarmonicArchipelagoGeometryDrawing? = snapshot.map {
            (shown: ArchipelagoSceneSnapshot) -> HarmonicArchipelagoGeometryDrawing in
            HarmonicArchipelagoGeometryDrawing(snapshot: shown)
        }
        (fallback, fallbackReason) = UnlitFallback.start(unlit, reason: reason, context: context)
    }

    /// Draws every part through the shared drawing in the class order with the per-draw uniforms: camera, role, look,
    /// beat, (for membranes) the held state (other classes write held 0) and the selection strength (R03-G04-06: the
    /// gain on the selected part, 0 on every other); R03-G04-07: the celebration core gain (membranes, factor not 1)
    /// and the four clue uniforms through `SurfaceClueUniforms.write` (off for islands and unclued parts).
    private func drawLit(_ context: RenderContext, snapshot: ArchipelagoSceneSnapshot) throws {
        let camera: OrbitCamera = self.camera ?? HarmonicArchipelagoSceneCompiler.camera(snapshot)
        let aspect: Double = Double(context.pixelWidth) / Double(context.pixelHeight)
        let mvp: [Float] = (camera.projection(aspect: aspect) * camera.view()).floats
        let eye: Vec3 = camera.eye
        let eyeFloats: SIMD3<Float> = SIMD3<Float>(Float(eye.x), Float(eye.y), Float(eye.z))
        let look: ArchipelagoLook = self.look
        let beat: Int = drawnBeat()
        let roles: [ArchipelagoLitKey: SIMD3<Double>] = self.roles
        let held: [Bool] = membraneStates.held
        let selected: ArchipelagoSelection? = self.selected
        let gain: Double = selectionGain
        let clues: [ArchipelagoLitKey: (clue: ArchipelagoClue, cell: Double)] = clueTable
        let celebration: Double = celebrationFactor
        try parts.draw(context: context, order: HarmonicArchipelagoShaders.classOrder) { key, classIndex, program in
            let partClass: ArchipelagoPartClass = ArchipelagoPartClass(rawValue: classIndex) ?? .island
            HarmonicArchipelagoShaders.setCamera(program, mvp: mvp, eye: eyeFloats)
            HarmonicArchipelagoShaders.setRole(program, role: roles[key] ?? .zero)
            HarmonicArchipelagoShaders.setLookUniforms(program, look: look, partClass: partClass)
            HarmonicArchipelagoShaders.setCelebration(program, look: look, partClass: partClass, factor: celebration)
            HarmonicArchipelagoShaders.setBeat(program, beat: beat, look: look)
            let isHeld: Bool = key.kind == .membrane && held.indices.contains(key.index) && held[key.index]
            HarmonicArchipelagoShaders.setHeld(program, held: isHeld)
            HarmonicArchipelagoShaders.setSelect(program, gain: Self.selectGain(selected, gain: gain, key: key))
            let clue: (clue: ArchipelagoClue?, cell: Double) = Self.clue(clues, key: key)
            SurfaceClueUniforms.write(program, shape: clue.clue?.shape, pattern: clue.clue?.pattern ?? .solid,
                                      cell: clue.cell)
        }
    }
}
#endif
