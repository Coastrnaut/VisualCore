// WavefrontWeaverLitDrawing — feature R03-G18-05 T-R03G1805-010, 014, 018, 022, 026 (agent C) (FR-R03G1805-001, 002,
// 006, 007, 009 … 011; plan §Architecture, §Fail-closed paths; research D1, D2, D5, D11; contracts/look.md
// §WavefrontWeaverExperience; contracts/shaders.md §Frame, §Adoption; constitution I, III). Draws one Wavefront Weaver
// level at one weave state lit through the shared keyed lit part drawing `LitPartDrawing<WeaveLitKey>` of
// VisualCoreRendering: one `ShaderMeshRenderer` per part with its program class's program (`WavefrontWeaverShaders`,
// `WW_PROGRAM` 0 ground, 1 marks, 2 source, 3 shells, 4 nodes) plus one full-screen backdrop quad (program 5), into the
// shared drawing's owned colour and depth target cleared black, in the order `WavefrontWeaverShaders.drawOrder`:
// backdrop (depth writes off), ground, source, shells, marks, nodes, a highlight variant right after its base class.
// The shells program is the one class of `WeaveProgram.translucent`, given to the shared drawing's
// `translucentClasses`; marks and nodes come after it, opaque and depth tested against the opaque parts only, so no
// shell veils them. The picture is then copied to `context.framebuffer`. `effectScene(...)` wraps the drawing in the
// shared `EffectScene` with the tier's glow (`EffectScene.glowWrapped`; none at tier 3).
//
// Thread affinity: the class is `@MainActor`. Every GL object is made, used and released on the main actor inside the
// `RenderScene` callbacks of `RenderHost` with the context current; the look, codes, states and twin are pure values
// (`WavefrontWeaverScene`) built on the caller's thread (here the main actor).
//
// Snapshots and codes (research D1): the drawing owns R03-G18-04's `WavefrontSceneCache` of the level and asks it for
// the snapshot at the drawn state and the look's quality tier. Each part is handed as its drawn copy by
// `WeavePartCodes.coded(_:snapshot:level:)`, made once per changed mesh by the shared `CodedPartCache`, so a move or
// turn recodes at most the stepped source's part and its shells part (and takes the new nodes mesh). A tier change
// requests the snapshot at the new detail row and compiles no program.
//
// Order (research D11): the shells parts are handed far to near from the camera's eye by
// `WeaveStateUniforms.shellOrder(eye:)`, derived again when the state or `camera` changes. `LitPartDrawing.update(_:)`
// runs only when that order or a part changed, because every update makes the next sync compare each mesh; a new order
// alone rebuilds no renderer. The drawing holds no blend, cull or sort of its own.
//
// State (research D2): `WeaveStateUniforms(snapshot:level:palette:variety:)` is derived from every handed snapshot. A
// state change, a look of the same tier or a beat is a uniform only. The beat (`setBeat(_:)`) is reduced modulo the
// look's period on the CPU and is 0 under `setReduceMotion(true)`. Drawing never writes to a play.
//
// Fail closed: a part the coding refuses is drawn lit uncoded with its count 0 in that part's own draw (a source is all
// body, shells have gain 1); `codeReason` says why and every other part stays coded. A state or tier the cache refuses,
// or a snapshot of another level's fingerprint, sets `sceneReason` and keeps the previous picture. A program or buffer
// that cannot be built, a draw that throws or the setup switch sets `fallbackReason`, releases every lit GPU object and
// hands drawing to an owned `WavefrontWeaverGeometryDrawing` in the same frame; a new context tries the lit path again.
//
// GPU ownership is the shared drawing's: renderers belong to the context generation that made them, are built lazily on
// the first frame, after `releaseGPU()` (also run on the system's memory warning, observed from `setup` to `teardown`)
// and after a context loss. The drawn copies are CPU data and are kept.
//
// Camera and highlight — feature R03-G18-06 T-R03G1806-037 (US3; FR-R03G1806-006, 007; research D7; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §iOS drawing). `camera` goes to the flat
// fallback too: to a running one with each change, to a new one when it is made, so an orbit before or after the
// failure shows the same view. `setHighlight(_:gain:)` stores the highlight in the shared `SelectionHighlight`; the
// one part that holds it, a source part or the marks part, is handed in the variant class of its program
// (`WavefrontWeaverShaders.highlightVariant`), and every draw of a variant writes its strength and codes. A new lit
// part hands the parts over again, although their keys stay equal, and the next frame rebuilds the renderers of the
// old and the new lit part; another piece, mark or gain writes uniforms only. A selection the level does not have, an
// uncoded source and the flat fallback draw none. With no highlight no part has a variant class, so the parts,
// classes, uniforms and order are those of R03-G18-05.
//
// Shared glue (CLAUDE.md rule 13): the forwarded switches and counters, the `RenderScene` methods, `litDrawing(of:)`
// and `apply(_:reduceFlashing:to:)` come from the extensions of `LitPartRenderScene` and `GlowLitScene`.
#if os(iOS)
import CVisualCoreGL
import Foundation
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import WavefrontWeaverCore
import WavefrontWeaverScene

/// A lit Wavefront Weaver part's identity across snapshots (internal; the key of the shared lit part drawing, of
/// `CodedPartCache` and of the tests). A nil kind is the backdrop quad.
///
/// Cost: O(1) to hash and compare. Deterministic.
struct WeaveLitKey: Hashable, Sendable {
    /// The part's kind; nil for the backdrop quad.
    let kind: WavefrontPartKind?
    /// The source index for source and shells parts, else 0.
    let index: Int

    /// The key of the full-screen backdrop quad.
    static let backdrop: WeaveLitKey = WeaveLitKey(kind: nil, index: 0)
}

/// Draws a level at a state lit, with codes, states, beat and backdrop, through the shared glow; falls back to
/// `WavefrontWeaverGeometryDrawing` and records why.
///
/// Cost per frame: one draw per part plus the backdrop quad, a clear and a blit. Rebuilds are lazy and limited to
/// changed parts. Deterministic: the same level, state, look, palette, variety, beat, camera, highlight, size and
/// context give the same pixels; nothing reads time or randomness.
@MainActor
public final class WavefrontWeaverLitDrawing: LitPartRenderScene {
    /// One part's drawn copy and the mesh it was made from (the shared `CodedPartCache` entry).
    typealias CodedPart = CodedPartCache<WeaveLitKey>.Entry

    /// The shared cache's reason over every part whose codes could not be built (drawn uncoded), in part order:
    /// "codes: <part>: <failure>; …"; nil while every part is coded.
    public private(set) var codeReason: String?

    /// The reason the last update was refused (a scene error, or a snapshot of another level's fingerprint); the
    /// previous picture stays. Nil after an accepted update.
    public private(set) var sceneReason: String?

    /// The camera to draw with; nil is `WavefrontWeaverSceneCompiler.camera` of the drawn snapshot. A new camera orders
    /// the shells again and rebuilds nothing; a running flat fallback gets it too, and `unlitDrawing()` gives a new one
    /// the camera of that moment. No GL call. Cost: O(sources).
    public var camera: OrbitCamera? {
        didSet {
            guard camera != oldValue else { return }
            fallback?.camera = camera
            publish(partsChanged: false)
        }
    }

    /// The look whose uniforms and quality tier the next frame uses (internal; tests).
    private(set) var look: WeaveLook
    /// The palette whose backdrop the frames draw.
    let palette: WeavePalette
    /// The level's variety (bead core, shell opacity and pulse length factors).
    let variety: WeaveVariety
    /// The last accepted state (internal; tests).
    private(set) var state: WeaveState
    /// The frame index of the next frame as given to `setBeat(_:)` (any integer; reduced when drawn).
    private(set) var beat: Int = 0
    /// Whether Reduce Motion holds the drawn beat at 0.
    private(set) var reduceMotion: Bool = false
    /// Whether the effect scene around this drawing runs with Reduce Flashing (recorded for the presentation; the
    /// drawing's own pixels do not depend on it).
    private(set) var reduceFlashing: Bool
    /// The snapshot handed to the shared drawing.
    private(set) var snapshot: WavefrontSceneSnapshot
    /// The state uniforms of the drawn snapshot.
    private(set) var states: WeaveStateUniforms
    /// The cell arrays of `states` (`WeaveStateUniforms.uploads`), built once per handed snapshot.
    private var uploads: [String: [Float]]
    /// The keys of the parts drawn uncoded (their count is written 0 in their own draws).
    private(set) var uncodedKeys: Set<WeaveLitKey> = []
    /// The source indices of the handed shells parts in drawing order, far to near (internal; tests).
    private(set) var shellIndices: [Int] = []
    /// How often the shared drawing was given a new part list (internal; tests: a repeated camera or state adds none).
    private(set) var partUpdates: Int = 0

    /// The shared per-key cache of drawn copies: a part is coded again only when its mesh changed.
    private var codedParts: CodedPartCache<WeaveLitKey> = CodedPartCache<WeaveLitKey>()
    /// The drawn copies of the drawn snapshot by part key (internal; tests).
    var coded: [WeaveLitKey: CodedPart] { codedParts.entries }
    /// The number of drawn copies made since creation (internal; tests prove that only changed parts are coded).
    var codings: Int { codedParts.codings }
    /// The handed parts except the shells, in scene order, the backdrop quad last.
    private var opaqueParts: [LitPart<WeaveLitKey>] = []
    /// The handed shells parts by source index.
    private var shellParts: [Int: LitPart<WeaveLitKey>] = [:]
    /// The keys of the last list given to the shared drawing, in its order.
    private var publishedKeys: [WeaveLitKey] = []
    /// The highlight and its strength (the shared `SelectionHighlight` rule: no key exactly when the strength is 0).
    private var selectionHighlight: SelectionHighlight<WeaveHighlight> = SelectionHighlight<WeaveHighlight>()
    /// The part handed in its variant class in the last list given to the shared drawing (internal; tests); nil when
    /// nothing is lit.
    private(set) var litKey: WeaveLitKey?
    /// The highlight set (internal; tests); nil for none, whether or not the level has its object.
    var highlighted: WeaveHighlight? { selectionHighlight.key }
    /// The highlight strength (internal; tests), 0 … 1; 0 while nothing is highlighted.
    var highlightStrength: Double { selectionHighlight.strength }

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: the class order of the next frames; nil is `WavefrontWeaverShaders.drawOrder`. A class left out is
    /// not drawn, a highlight variant (6, 7) included (the frame without shells). Read every frame; nothing is rebuilt.
    var drawOrderForTesting: [Int]?
    #endif

    /// The level drawn (fixed at `init`).
    private let level: WavefrontWeaverLevel
    /// The level's fingerprint, which every drawn snapshot must carry.
    private let fingerprint: String
    /// R03-G18-04's scene cache of the level (snapshots per state and detail row).
    private let cache: WavefrontSceneCache
    /// The shared keyed lit part drawing (label "wavefront-weaver-lit").
    private let parts: LitPartDrawing<WeaveLitKey>
    /// The shared lit drawing lifecycle: setup, render with the flat fallback, teardown (`litLifecycle`).
    private let life: LitDrawingLifecycle<WeaveLitKey, WavefrontWeaverGeometryDrawing>

    /// A drawing of `level` at `state` with `look` in `palette` and `variety`; `reduceFlashing` is recorded for the
    /// presentation. The snapshot at the look's tier is compiled, coded and its state uniforms derived now; no GPU work
    /// happens before the host's `setup`.
    ///
    /// Range: any level, a board of it, checked look and variety. Cost: one compile plus O(vertices). Deterministic.
    /// - Throws: the cache's `WavefrontWeaverSceneError` for a refused first snapshot.
    public init(level: WavefrontWeaverLevel, state: WeaveState, look: WeaveLook, palette: WeavePalette,
                variety: WeaveVariety, reduceFlashing: Bool = false) throws(WavefrontWeaverSceneError) {
        let cache: WavefrontSceneCache = WavefrontSceneCache(level: level)
        let first: WavefrontSceneSnapshot = try cache.snapshot(state: state, tier: look.tier)
        let states: WeaveStateUniforms = WeaveStateUniforms(snapshot: first, level: level, palette: palette,
                                                            variety: variety)
        self.level = level
        self.fingerprint = level.fingerprint
        self.state = state
        self.look = look
        self.palette = palette
        self.variety = variety
        self.reduceFlashing = reduceFlashing
        self.cache = cache
        self.snapshot = first
        self.states = states
        self.uploads = states.uploads
        self.parts = LitPartDrawing<WeaveLitKey>(label: "wavefront-weaver-lit") { (index: Int) -> LitProgramSource in
            WavefrontWeaverShaders.programSource(classIndex: index)
        }
        self.life = LitDrawingLifecycle<WeaveLitKey, WavefrontWeaverGeometryDrawing>(parts: self.parts)
        parts.clearColor = Vec4(0, 0, 0, 1)
        parts.translucentClasses = WeaveProgram.translucent
        install(first, states: states)
    }

    /// Replaces the drawn state; only parts whose mesh changed are copied again. A refusal sets `sceneReason` and keeps
    /// the previous picture and state. No GL.
    ///
    /// Range: any state; a state that is no board of the level is refused. Cost: one cached snapshot plus O(changed
    /// part vertices + cells). Deterministic.
    public func update(state: WeaveState) {
        if refresh(state: state) { self.state = state }
    }

    /// A new look; recompiles no program, takes the snapshot of the new detail row when the tier differs. The glow of a
    /// wrapping effect scene follows through `apply(_:reduceFlashing:to:)`. No GL.
    ///
    /// Range: any checked look. Cost: O(1), or one cached snapshot and its copies. Deterministic.
    public func setLook(_ look: WeaveLook) {
        self.look = look
        if look.tier != snapshot.tier { _ = refresh(state: state) }
    }

    /// The beat frame index (reduced modulo the look's beat period on the CPU). A uniform only.
    ///
    /// Range: any integer. Cost: O(1). Deterministic.
    public func setBeat(_ frameIndex: Int) {
        beat = frameIndex
    }

    /// Reduce Motion: the beat is written as 0 while on, whatever `setBeat(_:)` was given.
    ///
    /// Range: either value. Cost: O(1). Deterministic.
    public func setReduceMotion(_ on: Bool) {
        reduceMotion = on
    }

    /// Reduce Flashing: recorded for the presentation (the wrapper rebuilds the glow graph).
    ///
    /// Range: either value. Cost: O(1). Deterministic.
    public func setReduceFlashing(_ on: Bool) {
        reduceFlashing = on
    }

    /// Lights `highlight` from the next frame on with the strength of `gain` (`SelectionHighlight.strength`); nil or a
    /// gain of 0 draws the R03-G18-05 picture. Another lit part hands the parts over again and the next frame rebuilds
    /// the renderers of the two parts concerned; another piece, mark or gain changes uniforms only. A selection the
    /// level does not have, an uncoded source and the flat fallback draw no highlight. No GL call.
    ///
    /// Range: any highlight and gain. Cost: O(parts) when the lit part changed, else O(1). Deterministic.
    public func setHighlight(_ highlight: WeaveHighlight?, gain: Double) {
        selectionHighlight.set(highlight, gain: gain)
        // The keys stay equal when only a class changes, so the change is named here.
        if highlightedPart()?.key != litKey { publish(partsChanged: true) }
    }

    /// The part that draws the highlight now and the codes it lights (data-model.md §WeaveDrawnState): a source's part
    /// with 0 … 2, its ball 0 … 0 or its dial 1 … 2, or the marks part with the mark's cell index; nil when nothing is
    /// lit: no highlight, a source or mark the level does not have, or a part that is missing or uncoded (internal;
    /// tests).
    ///
    /// Range: codes 0 … 63. Cost: O(parts). Deterministic.
    func highlightedPart() -> (key: WeaveLitKey, codes: ClosedRange<Int>)? {
        guard let highlight = selectionHighlight.key else { return nil }
        let key: WeaveLitKey
        let codes: ClosedRange<Int>
        switch highlight.selection {
        case .source(let source):
            key = WeaveLitKey(kind: .source, index: source)
            switch highlight.piece {
            case .all: codes = 0...(WavefrontWeaverShaders.sourcePieces - 1)
            case .ball: codes = 0...0
            case .dial: codes = 1...(WavefrontWeaverShaders.sourcePieces - 1)
            }
        case .mark(let mark):
            guard let cell = WavefrontWeaverPicking.cell(of: mark, level: level),
                  let index = level.cellIndex(cell) else { return nil }
            key = WeaveLitKey(kind: .marks, index: 0)
            codes = index...index
        }
        guard !uncodedKeys.contains(key),
              opaqueParts.contains(where: { (part: LitPart<WeaveLitKey>) -> Bool in part.key == key }) else {
            return nil
        }
        return (key: key, codes: codes)
    }

    /// The beat a frame draws (internal; tests): 0 under Reduce Motion, else `beat` reduced into 0 … beatPeriod − 1.
    /// Cost: O(1). Deterministic.
    func drawnBeat() -> Int {
        reduceMotion ? 0 : WavefrontWeaverShaders.reducedBeat(beat, look: look)
    }

    /// Releases every GPU object; rebuilt on the next frame. Idempotent. Also run on the system's memory warning
    /// between `setup` and `teardown`; objects of an ended context generation are only forgotten.
    ///
    /// Cost: O(parts). Deterministic.
    public func releaseGPU() {
        parts.release()
        fallback?.releaseGPU()
    }

    /// The shared lit lifecycle (`LitPartRenderScene`): `fallbackReason`, the flat `fallback`, `gpuParts` (the backdrop
    /// quad included), the build counters and the switches. Cost: O(1).
    public var litLifecycle: any LitLifecycleControl<WavefrontWeaverGeometryDrawing> { life }

    /// What a lit frame draws: the handed snapshot. Cost: O(1).
    public var litContent: WavefrontSceneSnapshot? { snapshot }

    // MARK: Effect scene

    /// The drawing wrapped in the shared `EffectScene` with the tier's glow; bypassed at tier 3. Reduce Flashing halves
    /// the intensity and appends the shared flash limit. The drawing is the scene's `content`.
    ///
    /// Range: as `init`. Cost: as `init`; GPU work starts at the host's `setup`. Deterministic.
    /// - Throws: what `init` throws.
    public static func effectScene(level: WavefrontWeaverLevel, state: WeaveState, look: WeaveLook,
                                   palette: WeavePalette, variety: WeaveVariety,
                                   reduceFlashing: Bool) throws(WavefrontWeaverSceneError) -> EffectScene {
        let lit: WavefrontWeaverLitDrawing = try WavefrontWeaverLitDrawing(level: level, state: state, look: look,
                                                                           palette: palette, variety: variety,
                                                                           reduceFlashing: reduceFlashing)
        return EffectScene.glowWrapped(content: lit, glow: glow(of: look), reduceFlashing: reduceFlashing)
    }

    // MARK: Test seams

    #if DEBUG || VISUALCORE_AUTOMATION
    /// Test seam: hands `snapshot` as if the cache had produced it (codes its parts, derives its states, records
    /// `codeReason`); a snapshot of another level's fingerprint sets `sceneReason` and keeps the previous picture. A
    /// later change of state or tier asks the cache again. Cost: as one hand-over. No GL.
    func useSnapshotForTesting(_ snapshot: WavefrontSceneSnapshot) {
        _ = hand(snapshot)
    }

    /// Test seam: the renderer currently built for part (`kind`, `index`), or nil (which renderers an update keeps).
    /// Cost: O(1).
    func renderer(_ kind: WavefrontPartKind, _ index: Int) -> ShaderMeshRenderer? {
        parts.renderer(for: WeaveLitKey(kind: kind, index: index))
    }
    #endif

    // MARK: Snapshots

    /// Asks the cache for the snapshot at `state` and the look's tier and hands it over; a refusal sets `sceneReason`
    /// and keeps the previous picture. Returns whether the snapshot was accepted. No GL.
    private func refresh(state: WeaveState) -> Bool {
        let next: WavefrontSceneSnapshot
        do {
            next = try cache.snapshot(state: state, tier: look.tier)
        } catch {
            sceneReason = "scene: \(error)"
            return false
        }
        return hand(next)
    }

    /// The one hand-over: refuses a snapshot of another level's fingerprint (`sceneReason`, the previous picture
    /// stays), else derives its state uniforms and installs it. Returns whether it was accepted. No GL.
    private func hand(_ snapshot: WavefrontSceneSnapshot) -> Bool {
        guard snapshot.levelFingerprint == fingerprint else {
            sceneReason = "scene: snapshot of another level"
            return false
        }
        install(snapshot, states: WeaveStateUniforms(snapshot: snapshot, level: level, palette: palette,
                                                     variety: variety))
        return true
    }

    /// Makes `snapshot` with its `states` the drawn one: codes the parts whose mesh changed, records `codeReason` and
    /// the uncoded keys, publishes the parts and updates a running fallback. No GL.
    private func install(_ snapshot: WavefrontSceneSnapshot, states: WeaveStateUniforms) {
        let level: WavefrontWeaverLevel = self.level
        let codingsBefore: Int = codedParts.codings
        let pass: CodedPartCache<WeaveLitKey>.Pass = codedParts.code(
            snapshot.parts,
            key: { (part: WavefrontScenePart) -> WeaveLitKey in WeaveLitKey(kind: part.kind, index: part.index) },
            source: { (part: WavefrontScenePart) -> Mesh in part.mesh },
            label: { (part: WavefrontScenePart) -> String in "\(part.kind.rawValue) \(part.index)" },
            coding: { (part: WavefrontScenePart) -> CodedPart in
                let copy: (mesh: Mesh, reason: WeaveLookError?) = WeavePartCodes.coded(part, snapshot: snapshot,
                                                                                       level: level)
                return CodedPart(source: part.mesh, mesh: copy.mesh, failure: copy.reason.map { "\($0)" })
            })
        var opaque: [LitPart<WeaveLitKey>] = []
        opaque.reserveCapacity(snapshot.parts.count + 1)
        var shells: [Int: LitPart<WeaveLitKey>] = [:]
        var uncoded: Set<WeaveLitKey> = []
        for (part, entry) in zip(snapshot.parts, pass.entries) {
            let key: WeaveLitKey = WeaveLitKey(kind: part.kind, index: part.index)
            if entry.failure != nil { uncoded.insert(key) }
            let lit: LitPart<WeaveLitKey> = LitPart(key: key, mesh: entry.mesh,
                                                    programClass: WeaveProgram(kind: part.kind).rawValue)
            if part.kind == .shells {
                shells[part.index] = lit
            } else {
                opaque.append(lit)
            }
        }
        opaque.append(LitPart(key: WeaveLitKey.backdrop, mesh: WavefrontWeaverShaders.backdropMesh,
                              programClass: WavefrontWeaverShaders.backdropProgram))
        sceneReason = nil
        codeReason = pass.failureReason
        uncodedKeys = uncoded
        self.snapshot = snapshot
        self.states = states
        uploads = states.uploads
        opaqueParts = opaque
        shellParts = shells
        publish(partsChanged: codedParts.codings != codingsBefore || highlightedPart()?.key != litKey)
        fallback?.update(snapshot)
    }

    /// Gives the shared drawing the opaque parts, the highlighted one in its variant class, and the shells far to near
    /// from the drawn camera's eye, only when a part or its class changed (`partsChanged`, or a part appeared or
    /// vanished) or the order did. No GL. Cost: O(parts).
    private func publish(partsChanged: Bool) {
        let order: [Int] = states.shellOrder(eye: drawnCamera(snapshot).eye)
        var list: [LitPart<WeaveLitKey>] = opaqueParts
        var indices: [Int] = []
        for index in order {
            guard let part = shellParts[index] else { continue }
            list.append(part)
            indices.append(index)
        }
        shellIndices = indices
        let keys: [WeaveLitKey] = list.map { (part: LitPart<WeaveLitKey>) -> WeaveLitKey in part.key }
        guard partsChanged || keys != publishedKeys else { return }
        publishedKeys = keys
        litKey = highlightedPart()?.key
        if let litKey, let at = list.firstIndex(where: { (part: LitPart<WeaveLitKey>) -> Bool in part.key == litKey }),
           let variant = WavefrontWeaverShaders.highlightVariant(of: list[at].programClass) {
            list[at] = LitPart(key: litKey, mesh: list[at].mesh, programClass: variant)
        }
        partUpdates += 1
        parts.update(list)
    }

    /// The camera of a frame of `snapshot`: `camera`, else the snapshot's own. Cost: O(1).
    private func drawnCamera(_ snapshot: WavefrontSceneSnapshot) -> OrbitCamera {
        camera ?? WavefrontWeaverSceneCompiler.camera(snapshot)
    }

    /// The class order of the next frame: the test seam's, else `WavefrontWeaverShaders.drawOrder`. Cost: O(1).
    private func classOrder() -> [Int] {
        #if DEBUG || VISUALCORE_AUTOMATION
        if let drawOrderForTesting { return drawOrderForTesting }
        #endif
        return WavefrontWeaverShaders.drawOrder
    }

    // MARK: Lit frame

    /// The flat drawing of the handed snapshot with this drawing's camera, set up when the lit path fails. Cost:
    /// O(parts). Deterministic.
    public func unlitDrawing() -> WavefrontWeaverGeometryDrawing? {
        let flat: WavefrontWeaverGeometryDrawing = WavefrontWeaverGeometryDrawing(snapshot: snapshot)
        flat.camera = camera
        return flat
    }

    /// Draws one frame; called by the lifecycle after its sync. The backdrop is centred on the projection of the
    /// snapshot's bounds centre and writes no depth; every other part gets the camera, the light, its look and state
    /// vectors and the beat, an uncoded part with its count 0, a part in a variant class its highlight.
    ///
    /// Cost: one draw per part plus the backdrop; at most 64 array floats per draw. Deterministic.
    /// - Throws: what the shared drawing throws; the lifecycle then falls back.
    public func drawLit(_ context: RenderContext, content snapshot: WavefrontSceneSnapshot) throws {
        let width: Int = context.pixelWidth, height: Int = context.pixelHeight
        let cameraFrame: LitCameraFrame = LitProgramUniforms.frame(drawnCamera(snapshot), width: width, height: height)
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(snapshot.boundsCentre,
                                                              viewProjection: cameraFrame.viewProjection,
                                                              width: width, height: height)
        let halfDiagonal: Float = RadialBackdropFrame.halfDiagonal(width: width, height: height)
        let look: WeaveLook = self.look
        let palette: WeavePalette = self.palette
        let states: WeaveStateUniforms = self.states
        let arrays: [String: [Float]] = uploads
        let uncoded: Set<WeaveLitKey> = uncodedKeys
        let drawn: Int = drawnBeat()
        let lit: (key: WeaveLitKey, codes: ClosedRange<Int>)? = highlightedPart()
        let strength: Double = highlightStrength
        try parts.draw(context: context, order: classOrder()) { key, classIndex, program in
            guard let kind = key.kind else {
                // Behind every part: depth tested against the clear, never written (the next part writes again).
                vcglDepthMask(GLboolean(GL_FALSE))
                WavefrontWeaverShaders.setBackdrop(program, look: look, palette: palette, centre: centre,
                                                   halfDiagonal: halfDiagonal)
                return
            }
            // The shared drawing switches the writes off again for a translucent class.
            vcglDepthMask(GLboolean(GL_TRUE))
            LitProgramUniforms.setCamera(program, mvp: cameraFrame.mvp, eye: cameraFrame.eye)
            WavefrontWeaverShaders.setPart(program, kind: kind, index: key.index, states: states, uploads: arrays,
                                           look: look, beat: drawn, uncoded: uncoded.contains(key))
            guard WavefrontWeaverShaders.highlightBase(of: classIndex) != nil else { return }
            // Every draw of a variant writes all three values, so none inherits the shared program's last ones.
            if let lit, lit.key == key {
                HighlightUniforms.set(program, strength: strength, codes: lit.codes)
            } else {
                HighlightUniforms.set(program, strength: 0,
                                      codes: HighlightUniforms.wholePart...HighlightUniforms.wholePart)
            }
        }
    }
}

extension WavefrontWeaverLitDrawing: GlowLitScene {
    /// The look's glow (`GlowLitScene`, GlowLitScene.swift:16); nil at tier 3.
    ///
    /// Range: any look. Cost: O(1). Deterministic.
    public static func glow(of look: WeaveLook) -> GlowSetting? {
        look.glow
    }
}
#endif
