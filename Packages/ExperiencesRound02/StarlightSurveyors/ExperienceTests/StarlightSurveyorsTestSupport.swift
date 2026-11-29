// StarlightSurveyorsTestSupport — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-001 ... 007, 010;
// clarifications Q1–Q5). Shared helpers of the Starlight Surveyors experience tests, following Crystal Quarry's harness
// (feature 533, as recorded at R02-G24-03): opening the experience through the one app's session host (seed `s`
// prepares certified level `s % 100 + 1`; a session without a quality pin is pinned to level 0), making set-up actions
// (each level's witness plan `StarlightSurveyorsExperienceCore.generated(number:).solution.actions` without its closing
// `commit`, then the commit), issuing kernel actions through the shell, drawing live frames, drawing an off-screen
// still (RGBA8, rows top-down, origin top left, y down), the engine digest and the frame checks of clarification Q5 at
// 1,152 × 768.
//
// The crystal fraction: the presenter notes the first frame after a won commit (`crystalStart`) and the constellations
// crystallize over the next 0.5 s, so a settled frame (f = 1) is a still at ``StarlightSurveyorsTest/settledTime(_:)``,
// at least 0.5 s after that frame; a frame while playing is drawn at time 0. Only the twinkle (inside each star's
// quad), the sparkle (inside its quads), the ray pulse (along its tube) and the stardust (drifting by at most
// ``StarlightSurveyorsTest/dustDrift`` pixels, covered by the clearance below) move by time, so every check holds at
// every frame time.
//
// The CPU reference: the drawn meshes themselves, in the order they are drawn (depth testing is off, so a later
// triangle covers an earlier one): the instrument mesh (`StarlightSurveyorsSceneGeometry.instrument`) in its painter's
// order, then the sprite mesh (`sprites`, camera-facing quads; a sprite's shape is cut inside its quad, so the quad
// bounds it), then the glow (`glow`, additive) at the tier drawn, every triangle projected through the authored camera
// (`StarlightSurveyorsSceneGeometry.camera(aspect:)`). Each triangle's material is its `a_uv.x` code (material code +
// 0.25 · value + 0.5 when broken, so the code is the whole part). Each reference point
// (`StarlightSurveyorsSceneGeometry.referencePoints`) is owned by the last triangle of its own materials that covers it
// (designated star 20; bright star 16, its halo 17 and cross 18; plain star 15; lens ring 10 and held 11; bezel 7;
// plate 8 and rim 9; pip filled 27 and hollow 28; actions lit 29 and unlit 30; gauge plate 24) together with the
// unbroken run of triangles of those materials around it; the point is checked only when it projects into the picture
// at least 6 px from every triangle drawn after that run (the position tolerance), the stardust widened by its drift,
// taking an element's first qualifying candidate point (the plate's four corners inset 0.04 and the bezel's four
// compass points are one element each; a star, a lens and a pip each one element). The glow only brightens and its
// colour #FFF4DC is warm, so it is kept away only from the plate (whose check bounds a luminance from above) and the
// backdrop patches; "within 3 px" means some pixel whose centre lies within 3 px:
//   - the plate point: luminance below 0.25 and 0.05 from the backdrop there;
//   - the bezel point: red above blue by 0.08 (gold);
//   - every designated star centre: luminance above the plate's by 0.3 (pearl);
//   - every bright star centre: luminance above the plate's by 0.3 and red above blue by 0.08;
//   - every plain star centre (inside the viewport, as drawn): luminance above the plate's by 0.15;
//   - every lens point: 0.05 from the plate colour; after the won commit a held lens' point luminance above the
//     plate's by 0.3;
//   - at opening the first actions bar (when lit): red above blue by 0.08;
//   - the gauge plate's left margin: 0.05 from the backdrop there;
//   - after the won commit every pip: red above blue by 0.08 (filled, gold);
//   - the backdrop: 9 × 9 patches at 3 % from the two upper corners of the picture, 24 px from every triangle but the
//     backdrop's; the per-channel median of each is within 0.06 of the gradient at its height (ink low at the bottom
//     of the backdrop quad to ink high at its top; the quad faces the camera, so its height runs linearly with the
//     pixel row between the quad's projected bottom and top); both are measured on a picture of at least 256 × 256.
// "0.05 from" is the largest per-channel difference. The plate's luminance is that of
// `StarlightSurveyorsPalette.plate`.
// In the unlit fallback each sampled element instead matches its flat palette colour within 0.1 per channel (plate or
// rim; gold; pearl; bright star or halo; plain star; lens ring or held; pip; actions lit; gauge plate), and the patches
// the same gradient. Every frame must measure the plate, the bezel, the gauge margin and (on a big enough picture) both
// patches. Luminance is the Rec. 709 weighting of the stored 0 … 1 channel values. Positions come from the presenter's
// `lastSnapshot`. Short runs only (no sleep, no wall-clock assertion).
//
// The checked levels are catalog levels 1, 21, 41, 61 and 81 (seeds 0, 20, 40, 60, 80).
#if os(iOS)
import CoreGraphics
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// What the point checks of one frame found.
struct StarlightSurveyorsCheckReport {
    /// Whether a plate corner was measured.
    var plateChecked: Bool = false
    /// Whether a bezel compass point was measured.
    var bezelChecked: Bool = false
    /// The star centres measured.
    var starsChecked: Int = 0
    /// The lenses measured (one point each).
    var lensesChecked: Int = 0
    /// The pips measured.
    var pipsChecked: Int = 0
    /// Whether the first actions bar was measured.
    var barChecked: Bool = false
    /// Whether the gauge plate's left margin was measured.
    var marginChecked: Bool = false
    /// The upper-corner backdrop patches measured.
    var patchesChecked: Int = 0
    /// Every failed check, in words.
    var misses: [String] = []
}

/// One drawn triangle projected to pixels (y down), with its material and its draw layer.
struct StarlightSurveyorsTestTriangle {
    /// The first corner.
    var a: SIMD2<Double>
    /// The second corner.
    var b: SIMD2<Double>
    /// The third corner.
    var c: SIMD2<Double>
    /// The lower corner of the bounding box.
    var low: SIMD2<Double>
    /// The upper corner of the bounding box.
    var high: SIMD2<Double>
    /// The material code (the whole part of `a_uv.x`).
    var material: Int
    /// The draw call: 0 instrument, 1 sprites, 2 glow.
    var layer: Int
}

/// The drawn triangles of one snapshot on one target, in draw order, and the backdrop's projected rows.
struct StarlightSurveyorsTestLayout {
    /// Every triangle in draw order: instrument, sprites, glow.
    var triangles: [StarlightSurveyorsTestTriangle] = []
    /// The pixel row of the backdrop quad's top (nil without a backdrop).
    var backdropTop: Double?
    /// The pixel row of the backdrop quad's bottom (nil without a backdrop).
    var backdropBottom: Double?

    /// The distance (pixels) of `p` from triangle `t`, negative inside (the stardust widened by its drift).
    func distance(_ t: StarlightSurveyorsTestTriangle, _ p: SIMD2<Double>) -> Double {
        let d: Double = StarlightSurveyorsTest.triangleDistance(t, p)
        let widened: Bool = t.layer == 1 && t.material == StarlightSurveyorsTest.stardustMaterial
        return widened ? d - StarlightSurveyorsTest.dustDrift : d
    }

    /// Whether `t`'s bounding box lies farther than `reach` from `p` (a quick rejection).
    func isFar(_ t: StarlightSurveyorsTestTriangle, _ p: SIMD2<Double>, reach: Double) -> Bool {
        p.x < t.low.x - reach || p.x > t.high.x + reach || p.y < t.low.y - reach || p.y > t.high.y + reach
    }

    /// The run of triangles that owns `p` among `materials`: the last triangle of the instrument or sprite mesh with
    /// one of `materials` that covers `p` (within half a pixel) and the unbroken run of such triangles of the same
    /// draw call around it; nil when none covers `p`.
    func ownRun(_ p: SIMD2<Double>, materials: Set<Int>) -> ClosedRange<Int>? {
        var own: Int?
        var index: Int = triangles.count - 1
        while index >= 0 {
            let t: StarlightSurveyorsTestTriangle = triangles[index]
            if t.layer < 2, materials.contains(t.material), !isFar(t, p, reach: 1),
               StarlightSurveyorsTest.triangleDistance(t, p) <= 0.5 {
                own = index
                break
            }
            index -= 1
        }
        guard let own else { return nil }
        let layer: Int = triangles[own].layer
        var start: Int = own
        while start > 0, triangles[start - 1].layer == layer, materials.contains(triangles[start - 1].material) {
            start -= 1
        }
        var end: Int = own
        while end + 1 < triangles.count, triangles[end + 1].layer == layer,
              materials.contains(triangles[end + 1].material) {
            end += 1
        }
        return start...end
    }

    /// Whether `p` lies at least `clearance` pixels from every triangle drawn after place `end` (the glow's only when
    /// `glow`).
    func isClear(_ p: SIMD2<Double>, after end: Int, clearance: Double, glow: Bool) -> Bool {
        let reach: Double = clearance + StarlightSurveyorsTest.dustDrift
        var index: Int = end + 1
        while index < triangles.count {
            let t: StarlightSurveyorsTestTriangle = triangles[index]
            index += 1
            if t.layer == 2 && !glow { continue }
            if isFar(t, p, reach: reach) { continue }
            if distance(t, p) < clearance { return false }
        }
        return true
    }

    /// Whether `p` lies at least `clearance` pixels from every triangle but the backdrop's, the glow's included.
    func isClearOfEverything(_ p: SIMD2<Double>, clearance: Double) -> Bool {
        let reach: Double = clearance + StarlightSurveyorsTest.dustDrift
        for t in triangles {
            if t.layer == 0 && t.material == StarlightSurveyorsTest.backdropMaterial { continue }
            if isFar(t, p, reach: reach) { continue }
            if distance(t, p) < clearance { return false }
        }
        return true
    }

    /// The backdrop's height h (0 at the quad's bottom, 1 at its top) at pixel row `y`; nil without a backdrop.
    func backdropHeight(y: Double) -> Double? {
        guard let top = backdropTop, let bottom = backdropBottom, bottom > top else { return nil }
        return Swift.min(Swift.max((bottom - y) / (bottom - top), 0), 1)
    }

    /// The gradient colour (ink low to ink high) at pixel row `y` (ink high without a backdrop).
    func gradient(y: Double) -> SIMD3<Double> {
        let low: SIMD3<Double> = StarlightSurveyorsTest.rgb(StarlightSurveyorsPalette.inkLow)
        let high: SIMD3<Double> = StarlightSurveyorsTest.rgb(StarlightSurveyorsPalette.inkHigh)
        guard let h = backdropHeight(y: y) else { return high }
        return low + (high - low) * h
    }
}

/// Building, opening, drawing and measuring Starlight Surveyors.
@MainActor
enum StarlightSurveyorsTest {
    /// The geometry.
    typealias Geometry = StarlightSurveyorsSceneGeometry
    /// The palette.
    typealias Palette = StarlightSurveyorsPalette
    /// The scene snapshot.
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    /// The experience's shell.
    typealias Shell = ExperienceShell<StarlightSurveyorsPresenter>
    /// A reference point's kind.
    typealias Kind = StarlightSurveyorsReferencePoint.Kind

    /// The experience id `r02-g25.starlight-surveyors`.
    static var id: ExperienceID {
        StarlightSurveyorsExperience.id ?? ExperienceID(rawValue: "r02-g25.unknown")!
    }

    /// The frame-check width of clarification Q5 (aspect 1.5).
    nonisolated static let width: Int = 1_152
    /// The frame-check height of clarification Q5.
    nonisolated static let height: Int = 768
    /// The checked catalog levels.
    nonisolated static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The checked levels' seeds (seed = level − 1).
    nonisolated static let seeds: [UInt64] = [0, 20, 40, 60, 80]
    /// The feature's own seed (level 2_543 % 100 + 1 = 44).
    nonisolated static let featureSeed: UInt64 = 2_543
    /// The search radius (pixels) of the point checks.
    nonisolated static let pointRadius: Double = 3
    /// The clearance (pixels) of every checked point from every triangle drawn after its element.
    nonisolated static let clearance: Double = 6
    /// The stardust's drift (pixels) added to its quads' reach (the motes drift by time inside the sky shell).
    nonisolated static let dustDrift: Double = 12
    /// A hue margin: red above blue.
    nonisolated static let hueMargin: Double = 0.08
    /// The plate's luminance stays below this.
    nonisolated static let plateLuminance: Double = 0.25
    /// The plate and the gauge margin differ from the backdrop, and a lens point from the plate, by at least this.
    nonisolated static let difference: Double = 0.05
    /// A designated or bright star centre, and a held lens point after a commit, is brighter than the plate by this.
    nonisolated static let brightBrightness: Double = 0.3
    /// A plain star centre is brighter than the plate by at least this.
    nonisolated static let plainBrightness: Double = 0.15
    /// The per-channel bound of a backdrop patch's median.
    nonisolated static let backdropTolerance: Double = 0.06
    /// The per-channel bound of a flat colour (the fallback's elements).
    nonisolated static let colourTolerance: Double = 0.1
    /// A broken (violet) pixel has red and blue each above green by at least this.
    nonisolated static let brokenMargin: Double = 0.2
    /// A backdrop patch's half side (pixels; 9 × 9).
    nonisolated static let patchHalf: Int = 4
    /// A backdrop patch's clearance from every triangle but the backdrop's.
    nonisolated static let patchClearance: Double = 24
    /// The backdrop patch centres (fractions of the view, origin top left): the two upper corners at 3 %.
    nonisolated static let patchFractions: [(x: Double, y: Double)] = [(0.03, 0.03), (0.97, 0.03)]
    /// The time after the crystal start at which a still is settled (f = 1): the 0.5 s and a margin.
    nonisolated static let settleMargin: Double = 0.25

    // Material codes (the data model's table, `a_uv.x` whole part).
    /// The backdrop.
    nonisolated static let backdropMaterial: Int = 0
    /// The stardust.
    nonisolated static let stardustMaterial: Int = 1
    /// The bezel.
    nonisolated static let bezelMaterial: Int = 7
    /// The plate and its rim.
    nonisolated static let plateMaterials: Set<Int> = [8, 9]
    /// A lens ring, dashed or held.
    nonisolated static let lensMaterials: Set<Int> = [10, 11]
    /// A plain star.
    nonisolated static let plainStarMaterial: Int = 15
    /// A bright star, its halo and its glare cross.
    nonisolated static let brightStarMaterials: Set<Int> = [16, 17, 18]
    /// A designated star.
    nonisolated static let designatedStarMaterial: Int = 20
    /// The gauge plate.
    nonisolated static let gaugePlateMaterial: Int = 24
    /// A pip, filled or hollow.
    nonisolated static let pipMaterials: Set<Int> = [27, 28]
    /// An actions bar, lit or unlit.
    nonisolated static let actionsMaterials: Set<Int> = [29, 30]
    /// The sparkle.
    nonisolated static let sparkleMaterial: Int = 31

    /// The own materials of a reference point of `kind`.
    nonisolated static func materials(_ kind: Kind) -> Set<Int> {
        switch kind {
        case .designatedStar: return [designatedStarMaterial]
        case .brightStar: return brightStarMaterials
        case .plainStar: return [plainStarMaterial]
        case .lensPoint: return lensMaterials
        case .bezelPoint: return [bezelMaterial]
        case .plateCorner: return plateMaterials
        case .pip: return pipMaterials
        case .actionsBar: return actionsMaterials
        case .gaugeMargin: return [gaugePlateMaterial]
        }
    }

    /// The material code of a vertex's `a_uv.x`.
    nonisolated static func material(_ uv: Vec2) -> Int {
        guard uv.x.isFinite else { return -1 }
        return Int(uv.x.rounded(.down))
    }

    /// Opens Starlight Surveyors with `seed` in `session` through the factory, lays the view out at `size` points,
    /// draws one frame, makes the actions `setUp` through the shell and draws again (the frame that starts a won
    /// commit's crystal). A session without a quality pin is pinned to level 0. `configure` runs on the presenter
    /// before its first `setup` (the fallback seam).
    static func open(_ session: ExperienceSession, seed: UInt64 = 0, setUp: [StarlightSurveyorsAction] = [],
                     reduceMotion: Bool = false, reduceFlashing: Bool = false,
                     size: CGSize = CGSize(width: 48, height: 32),
                     configure: ((StarlightSurveyorsPresenter) -> Void)? = nil) async throws -> Shell {
        let id: ExperienceID = self.id
        var made: Shell?
        if session.qualityPin == nil { session.qualityPin = 0 }
        let request = ExperienceOpenRequest(id: id, seed: seed) {
            let shell: Shell = StarlightSurveyorsExperience.make(id: id, reduceMotion: reduceMotion,
                                                                 reduceFlashing: reduceFlashing)
            configure?(shell.presenter)
            made = shell
            return shell
        }
        let opened = await session.open(request)
        #expect(opened == .running)
        let view = try #require(session.renderHost?.view)
        view.frame = CGRect(origin: .zero, size: size)
        view.layoutIfNeeded()
        let shell: Shell = try #require(made)
        try draw(session)
        if !setUp.isEmpty {
            #expect(issue(shell, setUp) == setUp.count)
            try draw(session)
        }
        return shell
    }

    /// Draws `count` live frames of `session`.
    static func draw(_ session: ExperienceSession, frames count: Int = 1) throws {
        let host = try #require(session.renderHost)
        var drawn: Int = 0
        for _ in 0..<count where host.renderOneFrame(present: false) { drawn += 1 }
        #expect(drawn == count)
    }

    /// An off-screen still of `session` at `width` × `height` and frame time `time` seconds, RGBA8 rows top-down.
    static func still(_ session: ExperienceSession, width: Int = width, height: Int = height,
                      time: Double = 0) throws -> [UInt8] {
        let host = try #require(session.renderHost)
        return try host.renderOffscreen(width: width, height: height, time: time).rgba
    }

    /// The frame time of a settled still of `shell` (f = 1 after a won commit): ``settleMargin`` plus the crystal's
    /// `crystalSeconds` after the presenter's crystal start (0 while playing).
    static func settledTime(_ shell: Shell) -> Double {
        (shell.presenter.crystalStart ?? 0) + StarlightSurveyorsExperienceCore.crystalSeconds + settleMargin
    }

    /// The engine digest of `shell`'s state (hex).
    static func digest(_ shell: Shell) throws -> String {
        try shell.engine.digest().hex
    }

    /// The current core of `shell`.
    static func core(_ shell: Shell) throws -> StarlightSurveyorsExperienceCore {
        try #require(shell.engine.core)
    }

    /// Pins `session` to quality level `tier` and checks that the engine took it.
    static func pin(_ session: ExperienceSession, _ shell: Shell, tier: Int,
                    sourceLocation: SourceLocation = #_sourceLocation) {
        session.qualityPin = tier
        #expect(shell.engine.qualityTier == tier, "pinned tier \(tier)", sourceLocation: sourceLocation)
    }

    // MARK: Actions

    /// The control and values that issue the kernel action `action` through the shell.
    nonisolated static func control(_ action: StarlightSurveyorsAction) -> (control: String, values: [Double]) {
        switch action {
        case let .turn(axis, step):
            return ("gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case let .zoom(step):
            return ("zoom.step", [Double(step.rawValue)])
        case .lock:
            return ("checkpoint.lock", [])
        case .unlock:
            return ("checkpoint.unlock", [])
        case .commit:
            return ("alignment.commit", [])
        }
    }

    /// The host action of `action` (step 0).
    nonisolated static func experienceAction(_ action: StarlightSurveyorsAction) -> ExperienceAction {
        let issued: (control: String, values: [Double]) = control(action)
        return ExperienceAction(control: issued.control, values: issued.values, step: 0)
    }

    /// The witness plan of level `number` (the generator's certified plan): its turns, zooms and locks, the closing
    /// commit not included.
    nonisolated static func certifiedPlan(_ number: Int) throws -> [StarlightSurveyorsAction] {
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(number: number)
        var plan: [StarlightSurveyorsAction] = []
        for action in generated.solution.actions where action != .commit { plan.append(action) }
        return plan
    }

    /// The witness plan of level `number` followed by its commit (the won set-up).
    nonisolated static func committedPlan(_ number: Int) throws -> [StarlightSurveyorsAction] {
        try certifiedPlan(number) + [.commit]
    }

    /// Issues `actions` through the shell, each expected to be accepted; returns how many were.
    @discardableResult
    static func issue(_ shell: Shell, _ actions: [StarlightSurveyorsAction],
                      sourceLocation: SourceLocation = #_sourceLocation) -> Int {
        var accepted: Int = 0
        for (index, action) in actions.enumerated() {
            let issued: (control: String, values: [Double]) = control(action)
            let result: ActionResult = shell.handle(control: issued.control, values: issued.values)
            #expect(result == .accepted, "action \(index) \(issued.control) \(issued.values): \(result.code)",
                    sourceLocation: sourceLocation)
            if result == .accepted { accepted += 1 }
        }
        return accepted
    }

    /// The opening core of level `number` with `actions` applied (no host): the CPU reference of that state.
    static func coreAfter(_ number: Int,
                          _ actions: [StarlightSurveyorsAction]) throws -> StarlightSurveyorsExperienceCore {
        var core: StarlightSurveyorsExperienceCore = try StarlightSurveyorsExperienceCore.opening(number: number)
        for action in actions {
            let result: ActionResult = core.apply(experienceAction(action))
            #expect(result == .accepted, "level \(number) \(action): \(result.code)")
        }
        return core
    }

    /// The snapshot a frame of `core` at time `time` draws when settled: crystal fraction 1 after a won commit, 0
    /// otherwise.
    static func settledSnapshot(_ core: StarlightSurveyorsExperienceCore, time: Double) -> Snapshot {
        let won: Bool = StarlightSurveyorsPresenter.isWon(core.play)
        return Snapshot(play: core.play, crystalFraction: won ? 1 : 0, levelNumber: core.levelNumber, time: time)
    }

    // MARK: Pixels

    /// The colour (0 ... 1 per channel) of pixel (`x`, `y`) of a top-down RGBA8 picture `width` pixels wide.
    nonisolated static func colour(_ rgba: [UInt8], x: Int, y: Int, width: Int) -> SIMD3<Double> {
        let i: Int = (y * width + x) * 4
        return SIMD3<Double>(Double(rgba[i]) / 255, Double(rgba[i + 1]) / 255, Double(rgba[i + 2]) / 255)
    }

    /// The Rec. 709 luminance of the 0 ... 1 channel values of `c`.
    nonisolated static func luminance(_ c: SIMD3<Double>) -> Double {
        0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z
    }

    /// The largest per-channel difference of `a` and `b`.
    nonisolated static func channelDistance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        Swift.max(Swift.abs(a.x - b.x), Swift.abs(a.y - b.y), Swift.abs(a.z - b.z))
    }

    /// The red, green and blue of a palette colour.
    nonisolated static func rgb(_ c: Vec4) -> SIMD3<Double> {
        SIMD3<Double>(c.x, c.y, c.z)
    }

    /// Whether `c` is the broken colour (`StarlightSurveyorsPalette.broken`, #C34CFF) drawn flat or lit: red and blue
    /// each above green by 0.2 (no other colour of the palette is).
    nonisolated static func isBroken(_ c: SIMD3<Double>) -> Bool {
        c.x - c.y >= brokenMargin && c.z - c.y >= brokenMargin
    }

    /// Whether `c` has red above blue by at least 0.08 (gold, a bright star, a filled pip, a lit actions bar).
    nonisolated static func isWarm(_ c: SIMD3<Double>) -> Bool {
        c.x - c.z >= hueMargin
    }

    /// The luminance of the plate colour.
    nonisolated static var plateLuminanceValue: Double { luminance(rgb(Palette.plate)) }

    /// The number of pixels brighter than ink low by 0.1 in luminance (anything bright drawn on it).
    static func drawnPixels(_ rgba: [UInt8]) -> Int {
        let floor: Double = luminance(rgb(Palette.inkLow)) + 0.1
        var count: Int = 0
        var i: Int = 0
        while i + 3 < rgba.count {
            let c: SIMD3<Double> = SIMD3<Double>(Double(rgba[i]) / 255, Double(rgba[i + 1]) / 255,
                                                 Double(rgba[i + 2]) / 255)
            if luminance(c) > floor { count += 1 }
            i += 4
        }
        return count
    }

    /// The number of pixels where `a` and `b` (same size) differ.
    static func differingPixels(_ a: [UInt8], _ b: [UInt8]) -> Int {
        guard a.count == b.count else { return Swift.max(a.count, b.count) / 4 }
        var count: Int = 0
        var i: Int = 0
        while i + 3 < a.count {
            if a[i] != b[i] || a[i + 1] != b[i + 1] || a[i + 2] != b[i + 2] || a[i + 3] != b[i + 3] { count += 1 }
            i += 4
        }
        return count
    }

    /// The pixels (x, y) whose centres lie within `radius` of `p`, inside the picture.
    static func pixelsNear(_ p: SIMD2<Double>, radius: Double, width: Int, height: Int) -> [(x: Int, y: Int)] {
        var result: [(x: Int, y: Int)] = []
        let reach: Int = Int(radius.rounded(.up)) + 1
        let cx: Int = Int(p.x.rounded(.down))
        let cy: Int = Int(p.y.rounded(.down))
        for y in (cy - reach)...(cy + reach) {
            guard y >= 0, y < height else { continue }
            for x in (cx - reach)...(cx + reach) {
                guard x >= 0, x < width else { continue }
                let dx: Double = Double(x) + 0.5 - p.x
                let dy: Double = Double(y) + 0.5 - p.y
                if dx * dx + dy * dy <= radius * radius { result.append((x, y)) }
            }
        }
        return result
    }

    /// Whether some pixel whose centre lies within `radius` of `p` passes `test`.
    static func anyPixel(_ rgba: [UInt8], near p: SIMD2<Double>, radius: Double, width: Int, height: Int,
                         where test: (SIMD3<Double>) -> Bool) -> Bool {
        for spot in pixelsNear(p, radius: radius, width: width, height: height) {
            if test(colour(rgba, x: spot.x, y: spot.y, width: width)) { return true }
        }
        return false
    }

    /// The colour of the pixel that holds `p`, clamped to the picture.
    static func centre(_ rgba: [UInt8], _ p: SIMD2<Double>, width: Int = width,
                       height: Int = height) -> SIMD3<Double> {
        let x: Int = Swift.min(Swift.max(Int(p.x.rounded(.down)), 0), width - 1)
        let y: Int = Swift.min(Swift.max(Int(p.y.rounded(.down)), 0), height - 1)
        return colour(rgba, x: x, y: y, width: width)
    }

    /// A top-down still turned into the bottom-up rows `FrameChecks` reads (as `RenderHost.readPixels` gives them).
    static func bottomUp(_ still: [UInt8], width: Int, height: Int) -> [UInt8] {
        let row: Int = width * 4
        var rgba: [UInt8] = []
        rgba.reserveCapacity(still.count)
        for y in stride(from: height - 1, through: 0, by: -1) {
            rgba.append(contentsOf: still[(y * row)..<((y + 1) * row)])
        }
        return rgba
    }

    /// The per-channel median of `colours` (black for none).
    nonisolated static func median(_ colours: [SIMD3<Double>]) -> SIMD3<Double> {
        guard !colours.isEmpty else { return SIMD3<Double>(0, 0, 0) }
        var reds: [Double] = []
        var greens: [Double] = []
        var blues: [Double] = []
        for c in colours {
            reds.append(c.x)
            greens.append(c.y)
            blues.append(c.z)
        }
        reds.sort()
        greens.sort()
        blues.sort()
        let m: Int = colours.count / 2
        return SIMD3<Double>(reds[m], greens[m], blues[m])
    }

    // MARK: CPU reference (clarification Q5)

    /// The camera the scene uses on a `width` × `height` target (independent of the snapshot, the tier and the time).
    static func camera(width: Int, height: Int) -> StarlightSurveyorsViewCamera {
        Geometry.camera(aspect: Double(width) / Double(Swift.max(height, 1)))
    }

    /// The pixel of world point `point` through `camera` on a `width` × `height` target (origin top left, y down; nil
    /// without a projection).
    static func project(_ point: SIMD3<Double>, _ camera: StarlightSurveyorsViewCamera, width: Int,
                        height: Int) -> SIMD2<Double>? {
        let world: Vec3 = Vec3(point.x, point.y, point.z)
        guard let p = ScreenProjection.project(world, viewProjection: camera.viewProjection,
                                               viewport: Vec2(Double(width), Double(height)))?.point,
              p.x.isFinite, p.y.isFinite else { return nil }
        return SIMD2<Double>(p.x, p.y)
    }

    /// The pixel of world point `point` on a `width` × `height` target (nil without a projection or for an empty
    /// target).
    static func pixel(_ point: SIMD3<Double>, width: Int = width, height: Int = height) -> SIMD2<Double>? {
        guard width > 0, height > 0 else { return nil }
        return project(point, camera(width: width, height: height), width: width, height: height)
    }

    /// The pixels of the geometry's reference points (`referencePoints`) in their order (nil without a projection);
    /// empty for an empty target.
    static func referencePixels(_ snapshot: Snapshot, width: Int = width, height: Int = height) -> [SIMD2<Double>?] {
        var result: [SIMD2<Double>?] = []
        guard width > 0, height > 0 else { return result }
        let cam: StarlightSurveyorsViewCamera = camera(width: width, height: height)
        for point in Geometry.referencePoints(snapshot) {
            result.append(project(point.centre, cam, width: width, height: height))
        }
        return result
    }

    /// The turn (cross product) of `o` to `a` to `b`.
    nonisolated static func turn(_ o: SIMD2<Double>, _ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
        (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
    }

    /// The distance (pixels) of `p` from the segment `a` ... `b`.
    nonisolated static func segmentDistance(_ p: SIMD2<Double>, _ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
        let ab: SIMD2<Double> = b - a
        let ap: SIMD2<Double> = p - a
        let length: Double = ab.x * ab.x + ab.y * ab.y
        let t: Double = length > 0 ? Swift.min(Swift.max((ap.x * ab.x + ap.y * ab.y) / length, 0), 1) : 0
        let d: SIMD2<Double> = p - (a + ab * t)
        return (d.x * d.x + d.y * d.y).squareRoot()
    }

    /// The signed distance (pixels) of `p` from triangle `t`: negative inside (either winding).
    nonisolated static func triangleDistance(_ t: StarlightSurveyorsTestTriangle, _ p: SIMD2<Double>) -> Double {
        let d1: Double = turn(t.a, t.b, p)
        let d2: Double = turn(t.b, t.c, p)
        let d3: Double = turn(t.c, t.a, p)
        let negative: Bool = d1 < 0 || d2 < 0 || d3 < 0
        let positive: Bool = d1 > 0 || d2 > 0 || d3 > 0
        let edge: Double = Swift.min(segmentDistance(p, t.a, t.b), segmentDistance(p, t.b, t.c),
                                     segmentDistance(p, t.c, t.a))
        return (negative && positive) ? edge : -edge
    }

    /// Whether `p` lies inside a `width` × `height` picture.
    static func inside(_ p: SIMD2<Double>, width: Int, height: Int) -> Bool {
        p.x >= 0 && p.y >= 0 && p.x < Double(width) && p.y < Double(height)
    }

    /// Appends the triangles of `mesh` (draw call `layer`) projected through `cam` to `layout`; the backdrop's rows
    /// are noted from the instrument mesh.
    static func append(_ mesh: Mesh, layer: Int, _ cam: StarlightSurveyorsViewCamera, width: Int, height: Int,
                       to layout: inout StarlightSurveyorsTestLayout) {
        var projected: [SIMD2<Double>?] = []
        projected.reserveCapacity(mesh.positions.count)
        for position in mesh.positions {
            projected.append(project(SIMD3<Double>(position.x, position.y, position.z), cam, width: width,
                                     height: height))
        }
        var index: Int = 0
        while index + 2 < mesh.indices.count {
            let i: Int = Int(mesh.indices[index])
            let j: Int = Int(mesh.indices[index + 1])
            let k: Int = Int(mesh.indices[index + 2])
            index += 3
            guard i < projected.count, j < projected.count, k < projected.count,
                  let a = projected[i], let b = projected[j], let c = projected[k] else { continue }
            let code: Int = i < mesh.uvs.count ? material(mesh.uvs[i]) : -1
            let low: SIMD2<Double> = SIMD2<Double>(Swift.min(a.x, b.x, c.x), Swift.min(a.y, b.y, c.y))
            let high: SIMD2<Double> = SIMD2<Double>(Swift.max(a.x, b.x, c.x), Swift.max(a.y, b.y, c.y))
            layout.triangles.append(StarlightSurveyorsTestTriangle(a: a, b: b, c: c, low: low, high: high,
                                                                   material: code, layer: layer))
            if layer == 0 && code == backdropMaterial {
                layout.backdropTop = Swift.min(layout.backdropTop ?? low.y, low.y)
                layout.backdropBottom = Swift.max(layout.backdropBottom ?? high.y, high.y)
            }
        }
    }

    /// The drawn triangles of `snapshot` at `tier` on a `width` × `height` target in draw order (the fallback: the
    /// level-2 instrument and sprites, no glow); empty for an empty target.
    static func layout(_ snapshot: Snapshot, tier: Int, fallback: Bool = false, width: Int = width,
                       height: Int = height) -> StarlightSurveyorsTestLayout {
        var result: StarlightSurveyorsTestLayout = StarlightSurveyorsTestLayout()
        guard width > 0, height > 0 else { return result }
        let cam: StarlightSurveyorsViewCamera = camera(width: width, height: height)
        let drawn: StarlightSurveyorsTier = StarlightSurveyorsTier.of(fallback ? 2 : tier)
        append(Geometry.instrument(snapshot, tier: drawn), layer: 0, cam, width: width, height: height, to: &result)
        append(Geometry.sprites(snapshot, tier: drawn, camera: cam), layer: 1, cam, width: width, height: height,
               to: &result)
        if !fallback {
            append(Geometry.glow(snapshot, tier: drawn), layer: 2, cam, width: width, height: height, to: &result)
        }
        return result
    }

    // MARK: Checks

    /// One reference point group: the kind, the element's index and its candidate centres in order.
    struct Group {
        /// The kind.
        var kind: Kind
        /// The element's index (the star, the lens, the pip; 0 for the plate, the bezel, the bar and the margin).
        var index: Int
        /// The candidate centres (world).
        var centres: [SIMD3<Double>]
    }

    /// The reference points of `snapshot` grouped by element in their order: the plate's corners and the bezel's
    /// compass points one element each; a star, a lens, a pip one element by its index.
    static func groups(_ snapshot: Snapshot) -> [Group] {
        var result: [Group] = []
        for point in Geometry.referencePoints(snapshot) {
            let whole: Bool = point.kind == .plateCorner || point.kind == .bezelPoint
            let index: Int = whole ? 0 : point.index
            var found: Bool = false
            for slot in result.indices where result[slot].kind == point.kind && result[slot].index == index {
                result[slot].centres.append(point.centre)
                found = true
            }
            if !found { result.append(Group(kind: point.kind, index: index, centres: [point.centre])) }
        }
        return result
    }

    /// The first candidate of `group` that projects into the picture, is owned by a run of its materials and lies
    /// clear of every triangle drawn after that run (the glow's when `glow`); nil when none qualifies.
    static func qualifying(_ group: Group, _ o: StarlightSurveyorsTestLayout, glow: Bool, width: Int,
                           height: Int) -> SIMD2<Double>? {
        let own: Set<Int> = materials(group.kind)
        for centre in group.centres {
            guard let p = pixel(centre, width: width, height: height), inside(p, width: width, height: height),
                  let run = o.ownRun(p, materials: own),
                  o.isClear(p, after: run.upperBound, clearance: Swift.max(clearance, pointRadius + 2),
                            glow: glow) else { continue }
            return p
        }
        return nil
    }

    /// One point check at pixel `p`: some pixel within ``pointRadius`` passes `test`; a miss named `name` with `rule`
    /// is added to `misses`.
    static func checkPixel(_ rgba: [UInt8], _ p: SIMD2<Double>, width: Int, height: Int, name: String, rule: String,
                           misses: inout [String], test: (SIMD3<Double>) -> Bool) {
        if anyPixel(rgba, near: p, radius: pointRadius, width: width, height: height, where: test) { return }
        let c: SIMD3<Double> = centre(rgba, p, width: width, height: height)
        misses.append(String(format: "%@ (%.1f, %.1f) is (%.3f, %.3f, %.3f), want %@", name, p.x, p.y, c.x, c.y, c.z,
                             rule))
    }

    /// Whether `c` lies within ``colourTolerance`` of any of `flats`.
    nonisolated static func matchesAny(_ c: SIMD3<Double>, _ flats: [Vec4]) -> Bool {
        for flat in flats where channelDistance(c, rgb(flat)) <= colourTolerance { return true }
        return false
    }

    /// The backdrop patch check at view fraction (`fx`, `fy`): nil when the patch is not measured (outside the
    /// picture or near a triangle), else the miss in words or "" when it passed.
    static func patchResult(_ rgba: [UInt8], fx: Double, fy: Double, _ o: StarlightSurveyorsTestLayout, width: Int,
                            height: Int) -> String? {
        let cx: Int = Swift.min(width - 1, Int(fx * Double(width)))
        let cy: Int = Swift.min(height - 1, Int(fy * Double(height)))
        guard cx - patchHalf >= 0, cy - patchHalf >= 0, cx + patchHalf < width, cy + patchHalf < height else {
            return nil
        }
        let p: SIMD2<Double> = SIMD2<Double>(Double(cx) + 0.5, Double(cy) + 0.5)
        guard o.isClearOfEverything(p, clearance: patchClearance) else { return nil }
        var seen: [SIMD3<Double>] = []
        for y in (cy - patchHalf)...(cy + patchHalf) {
            for x in (cx - patchHalf)...(cx + patchHalf) {
                seen.append(colour(rgba, x: x, y: y, width: width))
            }
        }
        let got: SIMD3<Double> = median(seen)
        let gradient: SIMD3<Double> = o.gradient(y: p.y)
        if channelDistance(got, gradient) <= backdropTolerance { return "" }
        let format: String = "backdrop patch (%ld, %ld) h %.3f: median (%.3f, %.3f, %.3f), gradient (%.3f, %.3f, "
            + "%.3f)"
        return String(format: format, cx, cy, o.backdropHeight(y: p.y) ?? -1, got.x, got.y, got.z, gradient.x,
                      gradient.y, gradient.z)
    }

    /// The point checks of clarification Q5 (see the file header) on `rgba` against `snapshot` drawn at `tier`
    /// (`fallback`: the unlit flat colours).
    static func pointReport(_ rgba: [UInt8], snapshot: Snapshot, tier: Int, fallback: Bool = false,
                            width: Int = width, height: Int = height) -> StarlightSurveyorsCheckReport {
        var report: StarlightSurveyorsCheckReport = StarlightSurveyorsCheckReport()
        let o: StarlightSurveyorsTestLayout = layout(snapshot, tier: tier, fallback: fallback, width: width,
                                                     height: height)
        guard o.backdropTop != nil else {
            report.misses.append("no backdrop on the target")
            return report
        }
        let committed: Bool = snapshot.isCommitted
        let won: Bool = snapshot.isWon
        let plateFloor: Double = plateLuminanceValue
        for group in groups(snapshot) {
            let usesGlow: Bool = group.kind == .plateCorner
            guard let p = qualifying(group, o, glow: usesGlow, width: width, height: height) else { continue }
            let name: String = "\(group.kind) \(group.index)"
            switch group.kind {
            case .plateCorner:
                report.plateChecked = true
                let gradient: SIMD3<Double> = o.gradient(y: p.y)
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat plate" : "dark plate, 0.05 from the backdrop",
                           misses: &report.misses) { (c: SIMD3<Double>) -> Bool in
                    if fallback { return matchesAny(c, [Palette.plate, Palette.plateRim]) }
                    return luminance(c) < plateLuminance && channelDistance(c, gradient) >= difference
                }
            case .bezelPoint:
                report.bezelChecked = true
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat gold" : "red above blue", misses: &report.misses) {
                    (c: SIMD3<Double>) -> Bool in
                    fallback ? matchesAny(c, [Palette.gold, Palette.goldDeep, Palette.goldHighlight]) : isWarm(c)
                }
            case .designatedStar:
                report.starsChecked += 1
                let floor: Double = plateFloor + brightBrightness
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat pearl" : String(format: "luminance %.3f", floor),
                           misses: &report.misses) { (c: SIMD3<Double>) -> Bool in
                    fallback ? matchesAny(c, [Palette.pearl]) : luminance(c) >= floor
                }
            case .brightStar:
                report.starsChecked += 1
                let floor: Double = plateFloor + brightBrightness
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat bright star" : String(format: "warm, luminance %.3f", floor),
                           misses: &report.misses) { (c: SIMD3<Double>) -> Bool in
                    if fallback { return matchesAny(c, [Palette.brightStar, Palette.brightHalo]) }
                    return luminance(c) >= floor && isWarm(c)
                }
            case .plainStar:
                report.starsChecked += 1
                let floor: Double = plateFloor + plainBrightness
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat plain star" : String(format: "luminance %.3f", floor),
                           misses: &report.misses) { (c: SIMD3<Double>) -> Bool in
                    fallback ? matchesAny(c, [Palette.plainStar]) : luminance(c) >= floor
                }
            case .lensPoint:
                report.lensesChecked += 1
                let held: Bool = won && snapshot.isHeld(lens: group.index)
                let floor: Double = plateFloor + brightBrightness
                let plate: SIMD3<Double> = rgb(Palette.plate)
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat lens ring" : (held ? "held, bright" : "0.05 from the plate"),
                           misses: &report.misses) { (c: SIMD3<Double>) -> Bool in
                    if fallback { return matchesAny(c, [Palette.lensRing, Palette.lensHeld]) }
                    if held { return luminance(c) >= floor }
                    return channelDistance(c, plate) >= difference
                }
            case .pip:
                guard won else { continue }
                report.pipsChecked += 1
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat pip" : "red above blue", misses: &report.misses) {
                    (c: SIMD3<Double>) -> Bool in
                    fallback ? matchesAny(c, [Palette.pip]) : isWarm(c)
                }
            case .actionsBar:
                guard group.index == 0, !committed, snapshot.actionsLeft > 0 else { continue }
                report.barChecked = true
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat lit bar" : "red above blue", misses: &report.misses) {
                    (c: SIMD3<Double>) -> Bool in
                    fallback ? matchesAny(c, [Palette.actionsLit]) : isWarm(c)
                }
            case .gaugeMargin:
                report.marginChecked = true
                let gradient: SIMD3<Double> = o.gradient(y: p.y)
                checkPixel(rgba, p, width: width, height: height, name: name,
                           rule: fallback ? "the flat gauge plate" : "0.05 from the backdrop",
                           misses: &report.misses) { (c: SIMD3<Double>) -> Bool in
                    if fallback { return matchesAny(c, [Palette.gaugePlate]) }
                    return channelDistance(c, gradient) >= difference
                }
            }
        }
        for fraction in patchFractions {
            guard let result = patchResult(rgba, fx: fraction.x, fy: fraction.y, o, width: width,
                                           height: height) else { continue }
            report.patchesChecked += 1
            if !result.isEmpty { report.misses.append(result) }
        }
        return report
    }

    /// Runs the checks of clarification Q5 on `rgba` against `snapshot` drawn at `tier` (`fallback`: the unlit flat
    /// colours of the level-2 geometry), recording an issue per failure, and returns the report. The plate, the bezel
    /// and the gauge margin must be measured; a picture of at least 256 × 256 must measure both upper corner patches.
    @discardableResult
    static func checkFrame(_ rgba: [UInt8], snapshot: Snapshot, tier: Int, fallback: Bool = false,
                           width: Int = width, height: Int = height, _ what: String,
                           sourceLocation: SourceLocation = #_sourceLocation) -> StarlightSurveyorsCheckReport {
        #expect(rgba.count == width * height * 4, "\(what): picture size", sourceLocation: sourceLocation)
        guard rgba.count == width * height * 4 else { return StarlightSurveyorsCheckReport() }
        let report: StarlightSurveyorsCheckReport = pointReport(rgba, snapshot: snapshot, tier: tier,
                                                                fallback: fallback, width: width, height: height)
        #expect(report.plateChecked, "\(what): no plate corner was clear", sourceLocation: sourceLocation)
        #expect(report.bezelChecked, "\(what): no bezel point was clear", sourceLocation: sourceLocation)
        #expect(report.marginChecked, "\(what): the gauge margin was not clear", sourceLocation: sourceLocation)
        if width >= 256 && height >= 256 {
            #expect(report.patchesChecked == 2, "\(what): upper corner patches \(report.patchesChecked)",
                    sourceLocation: sourceLocation)
        }
        let shown: [String] = Array(report.misses.prefix(8))
        #expect(report.misses.isEmpty, "\(what): \(shown)", sourceLocation: sourceLocation)
        print("starlight-surveyors \(what): plate \(report.plateChecked); bezel \(report.bezelChecked); stars "
              + "\(report.starsChecked); lenses \(report.lensesChecked) of \(snapshot.level.lenses.count); pips "
              + "\(report.pipsChecked); bar \(report.barChecked); margin \(report.marginChecked); patches "
              + "\(report.patchesChecked)")
        return report
    }
}
#endif
