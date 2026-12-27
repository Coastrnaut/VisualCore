// ColorVaultsLitDrawing — feature R03-G16-05 T-R03G1605-027 (agent D) (FR-R03G1605-010 … 012; plan §Context
// lifecycle, §Swift ↔ GLSL boundary and fail-closed paths; research D1, D2, D6, D7; contracts/look.md
// §ColorVaultsExperience; constitution I, III). Draws one Color Vaults level at one setting lit through the shared
// keyed lit part drawing `LitPartDrawing<VaultLitKey>` of VisualCoreRendering: one `ShaderMeshRenderer` per part with
// its program class's program (`ColorVaultsShaders`, `CV_PROGRAM` 0 vault, 1 gate, 2 lights, 3 targets, 4 clashes),
// plus one full-screen backdrop quad (program 5), into the shared drawing's owned colour and depth target cleared
// black, opaque, depth test LESS, in the order backdrop (depth writes off), vault, gate 1 … n − 1, lights, targets,
// clashes (then a highlighted part, below), then blitted to `context.framebuffer`. The camera is the given one
// (R03-G16-06), or `ColorVaultsSceneCompiler.camera` of the drawn snapshot (as the flat drawing always frames it).
// The backdrop's centre `u_centre` is the projection of the world origin (the outer vault's centre, FR-R03G1605-008)
// through `RadialBackdropFrame.centre`, `u_halfDiagonal` half the framebuffer diagonal, its colours the palette's
// gradient (`VaultLook.backdrop(_:)`). `effectScene(...)` wraps the drawing in the shared `EffectScene` with the
// tier's glow (`EffectScene.glowWrapped` with the static `GlowLitScene.glow(of:)`; the glow is never scaled by a
// variety; nil at tier 3).
//
// Thread affinity: the class is `@MainActor`. Every GL object is made, used and released on the main actor inside the
// `RenderScene` callbacks of `RenderHost` with the context current; the look, codes, states and twin are pure values
// (`ColorVaultsScene`) built on the caller's thread (here the main actor).
//
// Snapshots and codes (research D1): the drawing owns R03-G16-04's `VaultSceneCache` of the level and asks it for the
// snapshot at the drawn setting and the look's quality tier. Each part is handed as its coded copy by
// `VaultPartCodes.coded(_:snapshot:level:)` (the clashes keep their mesh). A copy is kept per part key with the mesh
// it was made from (the shared `CodedPartCache`) and is made again only when that part's mesh changed, so a turn
// recodes only the turned gate's subtree, the lights and the clashes (the vault and the targets depend on the level and
// detail row only, the untouched gates keep their meshes), and the shared drawing rebuilds only those renderers. A
// tier change requests the snapshot at the new detail row (every part recoded once per row).
//
// State (research D2): `VaultStateUniforms(snapshot:level:palette:variety:)` is derived from every handed snapshot's
// records and judgement; per part draw `u_solved` and `u_counts`, the vault's `u_rooms` and `u_roomLit`, each gate's
// `u_tiles` and `u_pointer` (by its chamber, the key's index), the lights' `u_tubes`, the targets' `u_targets`. The
// beat (`setBeat(_:)`, reduced modulo the look's period; 0 under `setReduceMotion(true)`) is `u_beat`. A state change
// or a beat is a uniform only. Drawing reads the level, the setting and the snapshot only; it never changes a Core
// value, so `ColorVaultsPlay.fingerprint` is untouched.
//
// Code failure (fail closed per part, plan §Fail-closed): a part the coding refuses (`VaultLookError.codes(part:)`,
// mapped with a plain catch) is drawn lit with `VertexCode.uncoded` (code 0 everywhere) and its kind's `u_counts`
// entry written 0 (vault rooms, lights tubes, targets targets), so every vertex takes the non-emitting case and never
// borrows chamber 0's, tube 0's or target 0's state (a gate reads tile 0, open or filter glass); `codeReason` records
// why; every other part still draws lit and `fallbackReason` stays nil.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily
// on the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to
// `teardown`) and after a context loss; superseded renderers are retired (programs are shared per class) and the
// retire limit is the shared `LitPartDrawing.retiredLimit` (16). The coded copies are CPU data and are kept.
//
// Fallback (fail closed): a renderer build that throws (program expansion, compile or link; a buffer), a draw that
// throws, or the setup switch sets `fallbackReason`, releases every lit GPU object and hands drawing to an owned
// `ColorVaultsGeometryDrawing` (the R03-G16-04 flat drawing) set up on the same context in the same frame; if that
// fails too it draws only the black clear. A new context (`setup`) drops the fallback and tries the lit path again.
// A snapshot the cache refuses at `init` is thrown; later refusals set `sceneReason` and keep the previous picture.
//
// Highlight — feature R03-G16-06 T-R03G1606-032 (agent F) (US3; research D6; data-model.md §Highlight coverage;
// contracts/interaction.md §ColorVaultsExperience (iOS)): `setHighlight(_:gain:)` stores the selection in a shared
// `SelectionHighlight<VaultSelection>`. A selected gate k draws gate part k in the gate variant 7 over the codes 0 … 12
// (every tile and the pointer); a selected room c draws the vault part in the vault variant 6 over code c (its floor)
// and, when it has a target, the targets part in the targets variant 8 over its beacon's code t. Only these parts
// change class, after the base classes in the draw order (the shared drawing rebuilds just their renderers; no mesh is
// coded again); with nothing selected every part keeps its R03-G16-05 class, uniforms and place, so the picture is
// unchanged. `setHighlight` makes no GL call. A gate or room the drawn snapshot does not carry, a part whose own
// coding failed (its codes name nothing) and the flat fallback draw no highlight.
//
// Hue marks — feature R03-G16-07 T-R03G1607-021 (agent C) (US4; FR-R03G1607-008; contracts/experience.md):
// `setClues(true)` moves the vault part to the clue class 9 and the targets part to 10, or to 11 and 12 while they are
// highlighted; no other part changes and no mesh is coded again. The targets clue classes get `u_targetRooms` of the
// level in every draw. With marks off the handed list is the R03-G16-06 one, so the picture is unchanged. A part whose
// own coding failed has the count 0 and so no mark; the flat fallback draws no mark (the caller shows
// `VaultComfortMapping.notice`).
//
// Celebration — T-R03G1607-026 (US5; FR-R03G1607-010): `setCelebration(factor:)` scales the solved pools, held beacons
// and held stars of every following part draw; the caller resets it to 1. A uniform only.
//
// Shared glue (CLAUDE.md rule 13): the drawing is a `LitPartRenderScene` and a `GlowLitScene`, so the forwarded
// switches and counters (`fallbackReason`, `fallback`, `gpuParts`, `partBuilds`, `programBuilds`, `retiredCount`,
// `failSetupForTesting`, `failAfterBuildsForTesting`), the `RenderScene` methods, `litDrawing(of:)` and
// `apply(_:reduceFlashing:to:)` come from those protocols' extensions; this file declares the four public witnesses
// (`litLifecycle`, `litContent`, `unlitDrawing()`, `drawLit(_:content:)`) and the static `glow(of:)` (analyze A1, A2).
#if os(iOS)
import CVisualCoreGL
import ColorVaultsCore
import ColorVaultsScene
import Foundation
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes

/// A lit Color Vaults part's identity across snapshots: its kind and its index within the kind (internal; the key of
/// the shared lit part drawing, of `CodedPartCache` and of the tests). A nil kind is the backdrop quad.
///
/// Cost: O(1) to hash and compare. Deterministic.
struct VaultLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: VaultPartKind?
    /// The part's index: the chamber for a gate part, 0 for the vault, lights, targets, clashes and the backdrop.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: VaultLitKey = VaultLitKey(kind: nil, index: 0)
}

/// Draws a Color Vaults snapshot lit (backdrop, five part programs, the shared glow), on the main actor: faceted
/// glass floors with pools of their hue in a deep night (blazing when solved), smoked glass for dark chambers, clear
/// and stained hue tiles on every gate wheel with a soft lamp or steel pointer, light tubes sweeping the hue wheel
/// from parent to child with a travelling pulse, glowing beacons for held targets, dim or warning lamps for the rest;
/// falls back to the flat drawing when a program cannot be built.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts; a look within the same tier, a beat or a state change sets uniforms only. Deterministic: the same
/// level, setting, look, palette, variety, beat, camera, highlight, size and context give the same pixels; nothing
/// reads time or randomness.
@MainActor
public final class ColorVaultsLitDrawing: LitPartRenderScene {
    /// One part's coded copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<VaultLitKey>.Entry

    /// The parts drawn uncoded and why, as "<kind> <index>: <error>; …" in part order; nil when every part is coded.
    /// Set by every hand-over of a snapshot.
    public private(set) var codeReason: String?

    /// Why the last `update(setting:)` or tier change kept the previous picture (the cache refused the snapshot);
    /// nil while the drawn snapshot is the requested one.
    public private(set) var sceneReason: String?

    /// The camera of every frame; nil frames the drawn snapshot with `ColorVaultsSceneCompiler.camera` (the R03-G16-05
    /// picture bit for bit). The flat fallback always uses `ColorVaultsSceneCompiler.camera`.
    public var camera: OrbitCamera?

    /// The look whose uniforms and quality tier the next frame uses (internal; tests).
    private(set) var look: VaultLook
    /// The palette whose backdrop the frames draw (from the curriculum entry, `VaultPalette(name:)`).
    let palette: VaultPalette
    /// The level's variety (film share, pool level and pulse length factors; `VaultVariety(entry:)`).
    let variety: VaultVariety
    /// The requested setting of the level (internal; tests).
    private(set) var setting: VaultSetting
    /// The frame index of the next frame as given to `setBeat(_:)` (any integer; reduced when drawn).
    private(set) var beat: Int = 0
    /// Whether Reduce Motion holds the drawn beat at 0.
    private(set) var reduceMotion: Bool = false
    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    private(set) var reduceFlashing: Bool
    /// The snapshot handed to the shared drawing (the drawn setting at the look's tier).
    private(set) var snapshot: VaultSceneSnapshot
    /// The state uniforms of the drawn snapshot (`VaultStateUniforms(snapshot:level:palette:variety:)`).
    private(set) var states: VaultStateUniforms
    /// The kinds of the parts drawn uncoded (their `u_counts` entry is written 0).
    private(set) var uncodedKinds: Set<VaultPartKind> = []

    /// The selected gate or room whose parts draw the highlight (internal; tests); nil for none. Set by
    /// `setHighlight(_:gain:)`.
    var highlighted: VaultSelection? { selectionHighlight.key }
    /// The highlight strength (internal; tests), 0 … 1 (0 while nothing is highlighted).
    var highlightStrength: Double { selectionHighlight.strength }
    /// The highlighted selection and its strength (R03-G16-06: the shared `SelectionHighlight` rule).
    private var selectionHighlight: SelectionHighlight<VaultSelection> = SelectionHighlight<VaultSelection>()
    /// Whether the vault and targets parts are drawn with hue marks (internal; tests). Set by `setClues(_:)`.
    private(set) var cluesOn: Bool = false
    /// The celebration factor of the next frame (internal; tests), 1 … 2. Set by `setCelebration(factor:)`.
    private(set) var celebrationFactor: Double = 1
    /// The coded parts of the drawn snapshot in their base classes, the backdrop last (`publishParts` moves the
    /// highlighted and the marked ones to their variant).
    private var handed: [LitPart<VaultLitKey>] = []

    /// The shared per-key cache of coded part copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<VaultLitKey> = CodedPartCache<VaultLitKey>()
    /// The coded copies of the drawn snapshot by part key (internal; tests).
    var coded: [VaultLitKey: CodedPart] { codedParts.entries }
    /// The number of coded copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }

    /// The level drawn (fixed at `init`).
    private let level: ColorVaultsLevel
    /// R03-G16-04's scene cache of the level (snapshots per setting and detail row).
    private var cache: VaultSceneCache
    /// The shared keyed lit part drawing (label "color-vaults-lit").
    private let parts: LitPartDrawing<VaultLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<VaultLitKey, ColorVaultsGeometryDrawing>

    /// A drawing of `level` at `setting` with `look` in `palette` and `variety`; `reduceFlashing` is recorded for the
    /// presentation. The snapshot at the look's tier is compiled, coded and its state uniforms derived now; no GPU work
    /// happens before the host's `setup` and first frame.
    ///
    /// Range: any level and setting, a checked look, palette and variety. Cost: one scene compile plus O(part
    /// vertices + records). Deterministic.
    /// - Throws: the cache's `ColorVaultsSceneError` for a refused first snapshot.
    public init(level: ColorVaultsLevel, setting: VaultSetting, look: VaultLook, palette: VaultPalette,
                variety: VaultVariety, reduceFlashing: Bool = false) throws(ColorVaultsSceneError) {
        var cache: VaultSceneCache = VaultSceneCache(level: level)
        let first: VaultSceneSnapshot = try cache.snapshot(setting: setting, tier: look.tier)
        self.level = level
        self.setting = setting
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.snapshot = first
        self.states = VaultStateUniforms(snapshot: first, level: level, palette: palette, variety: variety)
        self.parts = LitPartDrawing<VaultLitKey>(label: "color-vaults-lit") { (classIndex: Int) -> LitProgramSource in
            ColorVaultsShaders.programSource(classIndex: classIndex)
        }
        self.life = LitDrawingLifecycle<VaultLitKey, ColorVaultsGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        hand(first)
    }

    /// Replaces the drawn setting: requests the snapshot at the new setting and the look's tier, derives its state
    /// uniforms and hands the parts to the shared drawing; only parts whose mesh changed are coded again (the turned
    /// gate's subtree, the lights, the clashes), and the next frame rebuilds only their renderers. A refusal sets
    /// `sceneReason` and keeps the previous picture. No GL call is made here.
    ///
    /// Range: any setting. Cost: one cached snapshot, O(changed part vertices + records). Deterministic.
    public func update(setting: VaultSetting) {
        self.setting = setting
        refresh()
    }

    /// Replaces the look (a governor step). Within the same quality tier only uniforms change; a new tier requests
    /// the snapshot at the new detail row (its parts coded and rebuilt). The glow of a wrapping effect scene follows
    /// through `apply(_:reduceFlashing:to:)`. No GL call.
    ///
    /// Range: any checked look. Cost: O(1), or one cached snapshot. Deterministic.
    public func setLook(_ look: VaultLook) {
        let tierChanged: Bool = look.tier != self.look.tier
        self.look = look
        if tierChanged { refresh() }
    }

    /// Sets the beat of the next frame from the caller's frame index (research D4); any integer is reduced modulo
    /// `look.beatPeriod` when drawn. A uniform only (nothing is rebuilt, no GL call).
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

    /// Highlights `selection` with strength `SelectionHighlight.strength(gain)` from the next frame on (R03-G16-06 US3;
    /// `VaultInputSettings.highlightGain`): a gate its whole part (variant class 7), a room its floor inside the vault
    /// part (variant class 6) and its beacon inside the targets part (variant class 8). nil, a non-finite or
    /// non-positive gain highlights nothing (the R03-G16-05 picture bit for bit), and so does a gate or room the drawn
    /// snapshot does not carry; a part whose own coding failed is drawn without it. No mesh is coded again; the next
    /// frame rebuilds only the renderers of the parts whose class changed. No GL call is made here. While the drawing
    /// falls back to the flat picture no highlight is drawn.
    ///
    /// Range: any selection and gain. Cost: O(parts) when the highlight changed, else O(1). Deterministic.
    public func setHighlight(_ selection: VaultSelection?, gain: Double) {
        let before: SelectionHighlight<VaultSelection> = selectionHighlight
        selectionHighlight.set(selection, gain: gain)
        if selectionHighlight != before { publishParts() }
    }

    /// Turns the hue marks on or off from the next frame on (R03-G16-07 US4; `GuideComfort.clues`): every lit floor
    /// carries the mark of the hue it shows and every beacon the mark of the hue or darkness it wants. The vault part
    /// is drawn in class 9 and the targets part in class 10, or in 11 and 12 while they are highlighted. The same value
    /// twice does nothing. No mesh is coded again; the next frame rebuilds only the renderers of the parts whose class
    /// changed. No GL call is made here. While the drawing falls back to the flat picture no mark is drawn.
    ///
    /// Range: either value. Cost: O(parts + targets) when the value changed, else O(1). Deterministic.
    public func setClues(_ on: Bool) {
        guard on != cluesOn else { return }
        cluesOn = on
        publishParts()
    }

    /// Sets the celebration factor of the following frames (R03-G16-07 US5; `GuideCelebration.glowFactor`): the gain
    /// of the solved pools and the cores of held beacons and held stars are multiplied by it, nothing else changes.
    /// Factor 1 writes the look's own bits, so the picture is the uncelebrated one. The factor stays until the next
    /// call; the caller resets it to 1. A uniform only (nothing is rebuilt, no GL call); the flat fallback ignores it.
    ///
    /// Range: any value, clamped to 1 … 2, and 1 when not finite. Cost: O(1). Deterministic.
    public func setCelebration(factor: Double) {
        celebrationFactor = ColorVaultsShaders.celebrationFactor(factor)
    }

    /// The beat a frame draws (internal; tests): 0 under Reduce Motion, else `beat` reduced into
    /// 0 … `look.beatPeriod` − 1. Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : ColorVaultsShaders.reducedBeat(beat, look: look)
    }

    /// Releases every GPU object the drawing holds (part, backdrop and retired renderers with their programs, the
    /// owned target, and the fallback's objects); the next frame rebuilds them from the CPU state. Objects of an ended
    /// context generation are only forgotten. Also run on the system's memory warning between `setup` and `teardown`
    /// and on a context loss. Idempotent.
    ///
    /// Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The renderer currently built for part (kind, index), or nil (internal; tests prove which renderers an update
    /// keeps). Cost: O(1).
    func renderer(_ kind: VaultPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: VaultLitKey(kind: kind, index: index))
    }

    /// The renderer currently built for the backdrop quad, or nil (internal; tests). Cost: O(1).
    var backdropRenderer: ShaderMeshRenderer? {
        parts.renderer(for: VaultLitKey.backdrop)
    }

    /// The program class part (`kind`, `index`) is drawn in, 6 … 8 while highlighted, 9 or 10 with marks and 11 or 12
    /// with both (internal; tests); nil before the part was built. Cost: O(1).
    func programClass(_ kind: VaultPartKind, _ index: Int) -> Int? {
        parts.programClass(for: VaultLitKey(kind: kind, index: index))
    }

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the
    /// backdrop quad included), the build counters (`programBuilds` counts the five part classes, the backdrop and
    /// each highlight variant and clue class in use) and the switches. Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<ColorVaultsGeometryDrawing> { life }

    /// What a lit frame draws (`LitPartRenderScene`): the handed snapshot. Cost: O(1).
    public var litContent: VaultSceneSnapshot? { snapshot }

    // MARK: Effect scene

    /// The lit drawing of `level` at `setting` with `look`, `palette` and `variety` wrapped in the shared
    /// `EffectScene` with the tier's glow (`EffectScene.glowWrapped` with `glow(of:)`; `bypassEffects` when the look
    /// has no glow, tier 3); Reduce Flashing halves the intensity and appends the shared flash limit. The drawing is
    /// the scene's `content`.
    ///
    /// Range: as `init`. Cost: as `init`; GPU work starts at the host's `setup`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: ColorVaultsLevel, setting: VaultSetting, look: VaultLook,
                                   palette: VaultPalette, variety: VaultVariety,
                                   reduceFlashing: Bool) throws(ColorVaultsSceneError) -> EffectScene {
        let lit: ColorVaultsLitDrawing = try ColorVaultsLitDrawing(level: level, setting: setting, look: look,
                                                                   palette: palette, variety: variety,
                                                                   reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look), reduceFlashing: reduceFlashing)
    }

    // MARK: Codes

    /// The coded copy of `part` of `snapshot` by `VaultPartCodes.coded(_:snapshot:level:)` (the clashes, which have
    /// no copy, keep their mesh); a refused part gets `VertexCode.uncoded` (code 0 everywhere) and its failure text.
    /// The typed error is caught with a plain `catch` and never rethrown. Cost: O(part vertices). Deterministic.
    nonisolated static func code(_ part: VaultScenePart, snapshot: VaultSceneSnapshot,
                                 level: ColorVaultsLevel) -> CodedPart {
        do {
            let mesh: Mesh = try VaultPartCodes.coded(part, snapshot: snapshot, level: level) ?? part.mesh
            return CodedPart(source: part.mesh, mesh: mesh, failure: nil)
        } catch {
            return CodedPart(source: part.mesh, mesh: VertexCode.uncoded(part.mesh), failure: "\(error)")
        }
    }

    // MARK: Highlight (R03-G16-06)

    /// The highlight of a part that draws none: strength 0 over the whole part (−1 … −1).
    nonisolated static let noHighlight: (strength: Double, codes: ClosedRange<Int>) =
        (0, HighlightUniforms.wholePart...HighlightUniforms.wholePart)

    /// The highlight a draw of part (`kind`, `index`) writes (internal; tests). Cost: O(gates + targets).
    func highlight(_ kind: VaultPartKind, _ index: Int) -> (strength: Double, codes: ClosedRange<Int>) {
        highlight(key: VaultLitKey(kind: kind, index: index))
    }

    /// The highlight of part `key` of the drawn snapshot: `noHighlight` when that part's own coding failed (not
    /// `uncodedKinds`, which marks the whole kind), else the static rule. Cost: O(gates + targets). Deterministic.
    private func highlight(key: VaultLitKey) -> (strength: Double, codes: ClosedRange<Int>) {
        guard let entry = codedParts[key], entry.failure == nil else { return Self.noHighlight }
        return Self.highlight(selectionHighlight.key, strength: selectionHighlight.strength, key: key,
                              snapshot: snapshot)
    }

    /// The highlight of part `key` under `selection` at `strength` over `snapshot` (data-model.md §Highlight coverage):
    /// gate k the gate part k over the codes 0 … `VaultPartCodes.pointerCode` (12) when the snapshot has a gate k;
    /// room c the vault part over c … c when the snapshot has a chamber c, and the targets part over t … t with t the
    /// place of c among the snapshot's target records; `noHighlight` for every other part, the backdrop, a nil
    /// selection and a strength of 0.
    ///
    /// Range: any selection, strength 0 … 1. Cost: O(gates + targets). Deterministic.
    nonisolated static func highlight(_ selection: VaultSelection?, strength: Double, key: VaultLitKey,
                                      snapshot: VaultSceneSnapshot)
        -> (strength: Double, codes: ClosedRange<Int>) {
        guard let selection, strength > 0, let kind = key.kind else { return noHighlight }
        switch (selection, kind) {
        case (.gate(let gate), .gate):
            guard key.index == gate,
                  snapshot.gates.contains(where: { (record: VaultGateRecord) -> Bool in record.gate == gate })
            else { return noHighlight }
            return (strength, 0...VaultPartCodes.pointerCode)
        case (.room(let room), .vault):
            guard room >= 0, room < snapshot.chambers.count, room < VaultPartCodes.scale else { return noHighlight }
            return (strength, room...room)
        case (.room(let room), .targets):
            guard let target = snapshot.targets.firstIndex(where: { (record: VaultTargetRecord) -> Bool in
                record.chamber == room
            }), target < VaultPartCodes.scale else { return noHighlight }
            return (strength, target...target)
        default:
            return noHighlight
        }
    }

    // MARK: Snapshots

    /// Brings the handed snapshot to the requested setting and the look's tier; a refusal sets `sceneReason` and keeps
    /// the previous picture. No GL call.
    private func refresh() {
        let next: VaultSceneSnapshot
        do {
            next = try cache.snapshot(setting: setting, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return
        }
        sceneReason = nil
        hand(next)
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, derives its states, records
    /// `codeReason`); a snapshot whose part lost a vertex draws that part uncoded with the rest lit. A later change of
    /// setting or tier asks the cache again. Cost: as one hand-over. No GL call.
    func useSnapshotForTesting(_ snapshot: VaultSceneSnapshot) {
        sceneReason = nil
        hand(snapshot)
    }
    #endif

    /// Derives the state uniforms of the snapshot, codes the parts whose mesh changed, hands the coded copies in scene
    /// order and the backdrop quad last to the shared drawing, records `codeReason` and the uncoded kinds and updates
    /// the fallback. No GL call.
    private func hand(_ snapshot: VaultSceneSnapshot) {
        states = VaultStateUniforms(snapshot: snapshot, level: level, palette: palette, variety: variety)
        let level: ColorVaultsLevel = self.level
        let pass: CodedPartCache<VaultLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: VaultScenePart) -> VaultLitKey in VaultLitKey(kind: part.kind, index: part.index) },
            source: { (part: VaultScenePart) -> Mesh in part.mesh },
            label: { (part: VaultScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: VaultScenePart) -> CodedPart in
                Self.code(part, snapshot: snapshot, level: level)
            })
        var list: [LitPart<VaultLitKey>] = []
        list.reserveCapacity(snapshot.parts.count + 1)
        var uncoded: Set<VaultPartKind> = []
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            if entry.failure != nil { uncoded.insert(part.kind) }
            list.append(LitPart(key: VaultLitKey(kind: part.kind, index: part.index), mesh: entry.mesh,
                                programClass: VaultProgram(kind: part.kind).rawValue))
        }
        list.append(LitPart(key: VaultLitKey.backdrop, mesh: ColorVaultsShaders.backdropMesh,
                            programClass: ColorVaultsShaders.backdropProgram))
        codeReason = pass.failureReason
        uncodedKinds = uncoded
        self.snapshot = snapshot
        handed = list
        publishParts()
        fallback?.update(snapshot)
    }

    /// Hands the coded parts to the shared drawing: with marks on (R03-G16-07) the vault and targets parts in their
    /// clue class (`ColorVaultsShaders.clueVariant(of:)`: 0 → 9, 3 → 10), then each highlighted part (strength > 0) in
    /// the highlight variant of that class (`ColorVaultsShaders.highlightVariant(of:)`: vault 0 → 6, gate 1 → 7,
    /// targets 3 → 8, marked 9 → 11, 10 → 12) and every other as it is (R03-G16-06); with marks off and nothing
    /// highlighted the list is the handed one unchanged. No GL call. Cost: O(parts + targets).
    private func publishParts() {
        guard cluesOn || selectionHighlight.strength > 0 else {
            parts.update(handed)
            return
        }
        var list: [LitPart<VaultLitKey>] = []
        list.reserveCapacity(handed.count)
        for part in handed {
            var programClass: Int = part.programClass
            if cluesOn, let marked = ColorVaultsShaders.clueVariant(of: programClass) {
                programClass = marked
            }
            if highlight(key: part.key).strength > 0,
               let variant = ColorVaultsShaders.highlightVariant(of: programClass) {
                programClass = variant
            }
            list.append(LitPart(key: part.key, mesh: part.mesh, programClass: programClass))
        }
        parts.update(list)
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot that the shared lifecycle sets up when the lit path fails
    /// (`LitPartRenderScene`). Cost: O(parts). Deterministic.
    public func unlitDrawing() -> ColorVaultsGeometryDrawing? {
        ColorVaultsGeometryDrawing(snapshot: snapshot)
    }

    /// Draws the backdrop and every part through the shared drawing in the program order with the per-draw uniforms:
    /// the look on every draw; the backdrop with depth writes off, the palette's gradient, its centre (the projected
    /// world origin) and half diagonal; parts with depth writes on, the camera, the beat and the state uniforms of
    /// their kind (a gate by its chamber), an uncoded part's count written 0; a highlight variant (R03-G16-06) its base
    /// class's uniforms and its highlight strength and codes; every part the celebration factor (R03-G16-07), and the
    /// targets part in a clue class its rooms. Called by the shared lifecycle after it synced the parts
    /// (`LitPartRenderScene`).
    ///
    /// Cost: one draw per part plus the backdrop; at most O(48 + 12) uniform floats per draw, 22 + 44 for marked
    /// targets. Deterministic.
    /// - Throws: what the shared drawing's draw throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: VaultSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let camera: OrbitCamera = self.camera ?? ColorVaultsSceneCompiler.camera(snapshot)
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(camera, width: width, height: height)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(Vec3(0, 0, 0),
                                                              viewProjection: cameraFrame.viewProjection,
                                                              width: width, height: height)
        let halfDiagonal: Float = RadialBackdropFrame.halfDiagonal(width: width, height: height)
        let look: VaultLook = self.look
        let variety: VaultVariety = self.variety
        let palette: VaultPalette = self.palette
        let state: VaultStateUniforms = states
        let uncoded: Set<VaultPartKind> = uncodedKinds
        let drawn: Int = drawnBeat()
        let level: ColorVaultsLevel = self.level
        let celebration: Double = celebrationFactor
        try parts.draw(context: context, order: ColorVaultsShaders.programOrder) { key, classIndex, program in
            ColorVaultsShaders.setLookUniforms(program, look: look, variety: variety)
            guard let kind = key.kind, classIndex != ColorVaultsShaders.backdropProgram else {
                // Behind every part: depth tested against the clear, never written (the shared draw restores the mask).
                vcglDepthMask(GLboolean(GL_FALSE))
                ColorVaultsShaders.setBackdrop(program, look: look, palette: palette, centre: centre,
                                               halfDiagonal: halfDiagonal)
                return
            }
            vcglDepthMask(GLboolean(GL_TRUE))
            LitProgramUniforms.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            // R03-G16-07: written by every part draw, so none keeps an earlier factor; 1 writes the look's bits.
            ColorVaultsShaders.setCelebration(program, look: look, variety: variety, factor: celebration)
            ColorVaultsShaders.setBeat(program, beat: drawn, look: look)
            ColorVaultsShaders.setStates(program, states: state, kind: kind, gate: key.index)
            if uncoded.contains(kind) {
                ColorVaultsShaders.setCounts(program, states: state, uncoded: kind)
            }
            if ColorVaultsShaders.isHighlightVariant(classIndex) {
                // R03-G16-06: every variant draw writes all three, so none inherits the shared program's last values.
                let lit: (strength: Double, codes: ClosedRange<Int>) = highlight(key: key)
                HighlightUniforms.set(program, strength: lit.strength, codes: lit.codes)
            }
            if kind == .targets, ColorVaultsShaders.isClueVariant(classIndex) {
                ColorVaultsShaders.setTargetRooms(program, level: level)
            }
        }
    }
}

extension ColorVaultsLitDrawing: GlowLitScene {
    /// The tier's shared glow setting (nil at tier 3), never scaled by a variety (`GlowLitScene`: `litDrawing(of:)`
    /// and `apply(_:reduceFlashing:to:)`, a governor step: the drawing's look, its Reduce Flashing record, the glow
    /// graph assigned only when it changes). `GlowLitScene` requires it static (GlowLitScene.swift:25; analyze A1).
    ///
    /// Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: VaultLook) -> GlowSetting? {
        look.glow
    }
}
#endif
