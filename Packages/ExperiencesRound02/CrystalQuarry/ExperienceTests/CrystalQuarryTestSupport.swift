// CrystalQuarryTestSupport — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-001 ... 007, 010; clarifications
// Q1–Q5). Shared helpers of the Crystal Quarry experience tests, following Erosion Painter's harness (feature 523, as
// recorded at R02-G23-03): opening the experience through the one app's session host (seed `s` prepares certified
// level `s % 100 + 1`; a session without a quality pin is pinned to level 0), making set-up actions (each level's
// certified plan, the generator's minimal plan `CrystalQuarryExperienceCore.generated(number:).solution.actions`
// without its closing `commit`, then the commit), issuing kernel actions through the shell, drawing live frames,
// drawing an off-screen still (RGBA8, rows top-down, the orientation of the Core's CPU projection
// `CrystalQuarrySceneGeometry.project`, origin top left, y down, scaled here to pixels), the engine digest and the
// frame checks of clarification Q5 at 1,152 × 768.
//
// The lift fraction: the presenter notes the first frame after a commit (`liftStart`) and the lifted pieces rise over
// the next 0.5 s, so a settled frame (f = 1) is a still at ``CrystalQuarryTest/settledTime(_:)``, at least 0.5 s after
// that frame; a frame while planning is drawn at time 0. Only the dashes of the unselected plane lines and of a
// planned lift outline, the sparkle (twinkling inside its quads) and the dust (drifting by at most
// `CrystalQuarryShaders.dustDrift`, covered by the footprints below) move by time, so every check holds at every
// frame time.
//
// The CPU reference: the painter's order of `CrystalQuarrySceneGeometry.paintOrder` (depth testing is off, so a later
// element covers an earlier one) with every element's projected footprint, the convex hull of points that bound it
// (every flat at its full quad, which is also what the unlit fallback draws): the backdrop none (it lies under
// everything); the floor its plate; a cell's side, top, bevel and front the cell's box (x and z ±s/2 around its place,
// raised by the lift when lifted, y −0.2 … 0.2); a groove, a chunk edge, a fracture, a seam and a plane line its strip
// (a fracture the whole 0.15·s quad of its zigzag); a gem its square (0.32·s target, 0.3·s critical ring, 0.14·s
// plain); an outline the strips of its boundary edges (and a failure's cross its square); the sparkle and the dust each
// point's square (the dust widened by its drift) of the tier drawn (of every tier when no tier is named); the gauge its
// plate; a pip or an actions bar its quad. The glow (drawn last, additive) has the footprint of each item's outermost
// shell at the tier drawn: a gem's annulus 0.32·s … (0.32 + 0.09 · shells)·s (a point inside the annulus' hole is
// clear by its distance to the hole's edge), a band's strip; it is kept away from every check except a gem's own
// annulus at its own centre and ring point (the annulus begins outside the ring, so the gem's own glow never covers
// them), and the brightness rules (plain gems, the selected plane) ignore the glow, which only brightens.
// A point is checked only when it projects into the picture at least 6 px from every element drawn after it (the
// position tolerance); "within 3 px" means some pixel whose centre lies within 3 px:
//   - the largest chunk's reference cell centre: luminance below 0.25 and 0.05 from the backdrop there (slate);
//   - every critical gem's ring point (0.27·s right of its centre): red above green and above blue by 0.08 (rose);
//   - every plain gem's centre: luminance above the lit slate's by 0.15;
//   - the selected plane's midpoint: luminance above the lit slate's by 0.3;
//   - the first actions bar, when lit: red above blue by 0.08 (the amber of an action left);
//   - the gauge plate's left margin (−0.925, −0.34, −0.08): 0.05 from the backdrop there;
//   - after a commit: every exposed target's centre green above red and above blue by 0.08 (emerald), the first
//     fracture's midpoint red above blue by 0.08 and every lifted piece's centre 0.05 from the backdrop there;
//   - the backdrop: 9 × 9 patches at 3 % from the two upper corners of the picture, 24 px from every footprint; the
//     per-channel median of each is within 0.06 of the gradient at its height
//     (`CrystalQuarrySceneGeometry.backdropHeight(view:camera:)`); both are measured on a picture of at least
//     256 × 256.
// "0.05 from the backdrop" is the largest per-channel difference from the gradient's colour at the pixel's height (the
// gauge plate #1A1E26 lies only about 0.05 above the backdrop in luminance there, its blue a little more). The lit
// slate is the slate colour under the key light on the front face (ambient + diffuse · key). In the unlit fallback each
// sampled element instead matches its flat palette colour within 0.1 per channel (the chunk's slate mixed by its hash,
// or bedrock; the critical rose; the plain gem; an exposed target's emerald deep facet or emerald; the selected plane;
// the fracture; the gauge plate; the lit actions bar), and the patches the same gradient. Every frame measures a slab
// point (the largest chunk or a gem), the gauge margin and (when lit) the first actions bar. Luminance is the Rec. 709
// weighting of the stored 0 … 1 channel values. Positions come from the presenter's `lastSnapshot`. Short runs only (no
// sleep, no wall-clock assertion). The geometry's sizes are read through `@testable import CrystalQuarryCore`.
//
// The checked levels are catalog levels 1, 21, 41, 61 and 81 (seeds 0, 20, 40, 60, 80).
#if os(iOS)
import CoreGraphics
@testable import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// What the point checks of one frame found.
struct CrystalQuarryCheckReport {
    /// Whether the largest chunk's centre was measured.
    var chunkChecked: Bool = false
    /// The gem centres and ring points measured.
    var gemsChecked: Int = 0
    /// Whether the selected plane's midpoint was measured.
    var planeChecked: Bool = false
    /// Whether the first fracture's midpoint was measured.
    var fractureChecked: Bool = false
    /// The lifted piece centres measured.
    var liftedChecked: Int = 0
    /// Whether the first actions bar was measured.
    var barChecked: Bool = false
    /// Whether the gauge plate's left margin was measured.
    var marginChecked: Bool = false
    /// The upper-corner backdrop patches measured.
    var patchesChecked: Int = 0
    /// Every failed check, in words.
    var misses: [String] = []

    /// The slab points measured: the largest chunk and the gems.
    var slabChecked: Int { (chunkChecked ? 1 : 0) + gemsChecked }
}

/// The projected footprint of one drawn element (pixels, y down): convex polygons.
struct CrystalQuarryTestFootprint {
    /// Convex polygons (corners in the order `convexHull` gives them).
    var hulls: [[SIMD2<Double>]] = []

    /// The signed distance (pixels) of `p` from the footprint: negative inside, infinite for an empty footprint.
    func distance(_ p: SIMD2<Double>) -> Double {
        var best: Double = Double.infinity
        for hull in hulls { best = Swift.min(best, CrystalQuarryTest.hullDistance(hull, p)) }
        return best
    }
}

/// One glow item's footprint: its outermost shell, the hole of a gem's annulus and the gem's cell.
struct CrystalQuarryTestGlow {
    /// The outer hull (the annulus' outer circle, or the band's strip).
    var outer: [SIMD2<Double>] = []
    /// The hole of a gem's annulus (inscribed polygon); empty for a band.
    var hole: [SIMD2<Double>] = []
    /// The gem's cell, or nil for a band.
    var cell: CrystalQuarryCell?

    /// The distance (pixels) of `p` from the drawn shell: negative inside the shell; a point in the hole is at its
    /// distance from the hole's edge.
    func distance(_ p: SIMD2<Double>) -> Double {
        let out: Double = CrystalQuarryTest.hullDistance(outer, p)
        guard hole.count >= 3 else { return out }
        return Swift.max(out, -CrystalQuarryTest.hullDistance(hole, p))
    }
}

/// The painter's order of one snapshot on one target with every element's footprint (same indices) and the glow's.
struct CrystalQuarryTestLayout {
    /// The elements in painter's order.
    var order: [CrystalQuarryElement] = []
    /// The footprint of each element of `order` (empty for the backdrop and the glow elements).
    var footprints: [CrystalQuarryTestFootprint] = []
    /// The glow items' footprints at the tier drawn (drawn last, additive).
    var glow: [CrystalQuarryTestGlow] = []

    /// The place of the first element that `match` accepts in the painter's order, or nil.
    func rank(where match: (CrystalQuarryElement) -> Bool) -> Int? {
        for (place, element) in order.enumerated() where match(element) { return place }
        return nil
    }

    /// Whether `p` lies at least `clearance` pixels from every element painted after place `rank` and, when `glow`,
    /// from every glow item but those of the gem at `own`.
    func isClear(_ p: SIMD2<Double>, after rank: Int, clearance: Double, glow withGlow: Bool,
                 own: CrystalQuarryCell? = nil) -> Bool {
        if withGlow {
            for item in glow where own == nil || item.cell != own {
                if item.distance(p) < clearance { return false }
            }
        }
        var place: Int = rank + 1
        while place < order.count {
            if footprints[place].distance(p) < clearance { return false }
            place += 1
        }
        return true
    }

    /// The smallest distance (pixels) of `p` from any footprint, the glow's included.
    func minimumDistance(_ p: SIMD2<Double>) -> Double {
        var best: Double = Double.infinity
        for item in glow { best = Swift.min(best, item.distance(p)) }
        for footprint in footprints { best = Swift.min(best, footprint.distance(p)) }
        return best
    }
}

/// The backdrop's colour coordinates on one target.
struct CrystalQuarryTestBackdrop {
    /// The camera of the target.
    var camera: CrystalQuarryCamera
    /// The target's width in pixels.
    var width: Int
    /// The target's height in pixels.
    var height: Int

    /// The backdrop's height h (0 at the quad's bottom, 1 at its top) at pixel (`x`, `y`).
    func heightAt(x: Double, y: Double) -> Double {
        let view: SIMD2<Double> = SIMD2<Double>(x / Double(width), y / Double(height))
        return CrystalQuarrySceneGeometry.backdropHeight(view: view, camera: camera)
    }

    /// The gradient colour (quarry low to quarry high) at pixel (`x`, `y`).
    func gradient(x: Double, y: Double) -> SIMD3<Double> {
        let c: Vec4 = CrystalQuarrySceneGeometry.backdropColour(height: heightAt(x: x, y: y))
        return SIMD3<Double>(c.x, c.y, c.z)
    }
}

/// Building, opening, drawing and measuring Crystal Quarry.
@MainActor
enum CrystalQuarryTest {
    /// The geometry.
    typealias Geometry = CrystalQuarrySceneGeometry
    /// The palette.
    typealias Palette = CrystalQuarryPalette
    /// The scene snapshot.
    typealias Snapshot = CrystalQuarrySceneSnapshot
    /// The experience's shell.
    typealias Shell = ExperienceShell<CrystalQuarryPresenter>
    /// A drawn element.
    typealias Element = CrystalQuarryElement
    /// A lattice cell.
    typealias Cell = CrystalQuarryCell

    /// The experience id `r02-g24.crystal-quarry`.
    static var id: ExperienceID {
        CrystalQuarryExperience.id ?? ExperienceID(rawValue: "r02-g24.unknown")!
    }

    /// The frame-check width of clarification Q5 (aspect 1.5).
    nonisolated static let width: Int = 1_152
    /// The frame-check height of clarification Q5.
    nonisolated static let height: Int = 768
    /// The checked catalog levels.
    nonisolated static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The checked levels' seeds (seed = level − 1).
    nonisolated static let seeds: [UInt64] = [0, 20, 40, 60, 80]
    /// The feature's own seed (level 2_533 % 100 + 1 = 34).
    nonisolated static let featureSeed: UInt64 = 2_533
    /// The search radius (pixels) of the point checks.
    nonisolated static let pointRadius: Double = 3
    /// The clearance (pixels) of every checked point from every element drawn after it.
    nonisolated static let clearance: Double = 6
    /// A hue margin: red above blue, rose above green and blue, emerald above red and blue.
    nonisolated static let hueMargin: Double = 0.08
    /// The slate's luminance stays below this.
    nonisolated static let slateLuminance: Double = 0.25
    /// The slate, the gauge margin and a lifted piece differ from the backdrop by at least this (per channel).
    nonisolated static let backdropDifference: Double = 0.05
    /// A plain gem's centre is brighter than the lit slate by at least this.
    nonisolated static let gemBrightness: Double = 0.15
    /// The selected plane's midpoint is brighter than the lit slate by at least this.
    nonisolated static let planeBrightness: Double = 0.3
    /// The per-channel bound of a backdrop patch's median.
    nonisolated static let backdropTolerance: Double = 0.06
    /// The per-channel bound of a flat colour (the fallback's elements).
    nonisolated static let colourTolerance: Double = 0.1
    /// A broken (violet magenta) pixel has red and blue each above green by at least this.
    nonisolated static let brokenMargin: Double = 0.2
    /// A backdrop patch's half side (pixels; 9 × 9).
    nonisolated static let patchHalf: Int = 4
    /// A backdrop patch's clearance from every footprint.
    nonisolated static let patchClearance: Double = 24
    /// The backdrop patch centres (fractions of the view, origin top left): the two upper corners at 3 %.
    nonisolated static let patchFractions: [(x: Double, y: Double)] = [(0.03, 0.03), (0.97, 0.03)]
    /// The samples of a circle bound.
    nonisolated static let circleSamples: Int = 16
    /// The time after the lift start at which a still is settled (f = 1): the rise's 0.5 s and a margin.
    nonisolated static let settleMargin: Double = 0.25

    /// Opens Crystal Quarry with `seed` in `session` through the factory, lays the view out at `size` points, draws
    /// one frame, makes the actions `setUp` through the shell and draws again (the frame that starts a commit's rise).
    /// A session without a quality pin is pinned to level 0. `configure` runs on the presenter before its first
    /// `setup` (the fallback seam).
    static func open(_ session: ExperienceSession, seed: UInt64 = 0, setUp: [CrystalQuarryAction] = [],
                     reduceMotion: Bool = false, reduceFlashing: Bool = false,
                     size: CGSize = CGSize(width: 48, height: 32),
                     configure: ((CrystalQuarryPresenter) -> Void)? = nil) async throws -> Shell {
        let id: ExperienceID = self.id
        var made: Shell?
        if session.qualityPin == nil { session.qualityPin = 0 }
        let request = ExperienceOpenRequest(id: id, seed: seed) {
            let shell: Shell = CrystalQuarryExperience.make(id: id, reduceMotion: reduceMotion,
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

    /// The frame time of a settled still of `shell` (f = 1 after a commit): ``settleMargin`` plus the rise's
    /// `liftSeconds` after the presenter's lift start (0 while planning).
    static func settledTime(_ shell: Shell) -> Double {
        (shell.presenter.liftStart ?? 0) + CrystalQuarryExperienceCore.liftSeconds + settleMargin
    }

    /// The engine digest of `shell`'s state (hex).
    static func digest(_ shell: Shell) throws -> String {
        try shell.engine.digest().hex
    }

    /// The current core of `shell`.
    static func core(_ shell: Shell) throws -> CrystalQuarryExperienceCore {
        try #require(shell.engine.core)
    }

    /// Pins `session` to quality level `tier` and checks that the engine took it.
    static func pin(_ session: ExperienceSession, _ shell: Shell, tier: Int,
                    sourceLocation: SourceLocation = #_sourceLocation) {
        session.qualityPin = tier
        #expect(shell.engine.qualityTier == tier, "pinned tier \(tier)", sourceLocation: sourceLocation)
    }

    // MARK: Actions

    /// The control and values that issue the kernel action `action` on `level` through the shell (a selected plane by
    /// its index in the level's planes).
    nonisolated static func control(_ action: CrystalQuarryAction,
                                    level: CrystalQuarryLevel) -> (control: String, values: [Double]) {
        switch action {
        case let .select(plane):
            return ("plane.select", [Double(level.planes.firstIndex(of: plane) ?? level.planes.count)])
        case .rotate:
            return ("plane.rotate", [])
        case let .split(cell):
            return ("cell.split", [Double(cell.column), Double(cell.row)])
        case .unsplit:
            return ("plan.unsplit", [])
        case let .lift(cell):
            return ("cell.lift", [Double(cell.column), Double(cell.row)])
        case let .unlift(cell):
            return ("cell.unlift", [Double(cell.column), Double(cell.row)])
        case .commit:
            return ("quarry.commit", [])
        }
    }

    /// The host action of `action` on `level` (step 0).
    nonisolated static func experienceAction(_ action: CrystalQuarryAction,
                                             level: CrystalQuarryLevel) -> ExperienceAction {
        let issued: (control: String, values: [Double]) = control(action, level: level)
        return ExperienceAction(control: issued.control, values: issued.values, step: 0)
    }

    /// The certified plan of level `number` (the generator's minimal plan): its selections, splits and lifts, the
    /// closing commit not included.
    nonisolated static func certifiedPlan(_ number: Int) throws -> [CrystalQuarryAction] {
        let actions: [CrystalQuarryAction] = try CrystalQuarryExperienceCore.generated(number: number).solution.actions
        var plan: [CrystalQuarryAction] = []
        for action in actions where action != .commit { plan.append(action) }
        return plan
    }

    /// The certified plan of level `number` followed by its commit (the won set-up).
    nonisolated static func committedPlan(_ number: Int) throws -> [CrystalQuarryAction] {
        try certifiedPlan(number) + [.commit]
    }

    /// Issues `actions` through the shell, each expected to be accepted; returns how many were.
    @discardableResult
    static func issue(_ shell: Shell, _ actions: [CrystalQuarryAction],
                      sourceLocation: SourceLocation = #_sourceLocation) -> Int {
        var accepted: Int = 0
        for (index, action) in actions.enumerated() {
            guard let level = shell.engine.core?.play.level else { return accepted }
            let issued: (control: String, values: [Double]) = control(action, level: level)
            let result: ActionResult = shell.handle(control: issued.control, values: issued.values)
            #expect(result == .accepted, "action \(index) \(issued.control) \(issued.values): \(result.code)",
                    sourceLocation: sourceLocation)
            if result == .accepted { accepted += 1 }
        }
        return accepted
    }

    /// The opening core of level `number` with `actions` applied (no host): the CPU reference of that state.
    static func coreAfter(_ number: Int, _ actions: [CrystalQuarryAction]) throws -> CrystalQuarryExperienceCore {
        var core: CrystalQuarryExperienceCore = try CrystalQuarryExperienceCore.opening(number: number)
        for action in actions {
            let result: ActionResult = core.apply(experienceAction(action, level: core.play.level))
            #expect(result == .accepted, "level \(number) \(action): \(result.code)")
        }
        return core
    }

    /// The snapshot a frame of `core` at time `time` draws when settled: lift fraction 1 after a commit, 0 while
    /// planning.
    static func settledSnapshot(_ core: CrystalQuarryExperienceCore, time: Double) -> Snapshot {
        let committed: Bool = core.play.stage == .won || core.play.stage == .failed || core.play.stage == .result
        return Snapshot(play: core.play, liftFraction: committed ? 1 : 0, levelNumber: core.levelNumber, time: time)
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

    /// Whether `c` is the broken colour (`CrystalQuarryPalette.broken`, #C34CFF) drawn flat or lit: red and blue each
    /// above green by 0.2 (no other colour of the palette is).
    nonisolated static func isBroken(_ c: SIMD3<Double>) -> Bool {
        c.x - c.y >= brokenMargin && c.z - c.y >= brokenMargin
    }

    /// Whether `c` has red above blue by at least 0.08 (a fracture; the amber of a lit actions bar).
    nonisolated static func isWarm(_ c: SIMD3<Double>) -> Bool {
        c.x - c.z >= hueMargin
    }

    /// Whether `c` has red above green and above blue by at least 0.08 (molten rose).
    nonisolated static func isRose(_ c: SIMD3<Double>) -> Bool {
        c.x - c.y >= hueMargin && c.x - c.z >= hueMargin
    }

    /// Whether `c` has green above red and above blue by at least 0.08 (emerald).
    nonisolated static func isEmerald(_ c: SIMD3<Double>) -> Bool {
        c.y - c.x >= hueMargin && c.y - c.z >= hueMargin
    }

    /// The luminance of the slate lit by the key light on the front face (normal (0, −1, 0)).
    nonisolated static var litSlateLuminance: Double {
        let light: SIMD3<Double> = CrystalQuarryShaders.lightDirection
        let share: Double = CrystalQuarryShaders.ambient + CrystalQuarryShaders.diffuse * Swift.max(-light.y, 0)
        return luminance(rgb(Palette.slate)) * share
    }

    /// The number of pixels brighter than quarry low by 0.1 in luminance (anything bright drawn on it).
    static func drawnPixels(_ rgba: [UInt8]) -> Int {
        let floor: Double = luminance(rgb(Palette.quarryLow)) + 0.1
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
    static func camera(width: Int, height: Int) -> CrystalQuarryCamera {
        Geometry.camera(aspect: Double(width) / Double(Swift.max(height, 1)))
    }

    /// The pixel of world point `point` through `camera` on a `width` × `height` target (nil without a projection).
    static func project(_ point: SIMD3<Double>, _ camera: CrystalQuarryCamera, width: Int,
                        height: Int) -> SIMD2<Double>? {
        guard let v = Geometry.project(point, camera: camera) else { return nil }
        return SIMD2<Double>(v.x * Double(width), v.y * Double(height))
    }

    /// The pixel of world point `point` on a `width` × `height` target (origin top left, y down; nil without a
    /// projection or for an empty target).
    static func pixel(_ point: SIMD3<Double>, width: Int = width, height: Int = height) -> SIMD2<Double>? {
        guard width > 0, height > 0 else { return nil }
        return project(point, camera(width: width, height: height), width: width, height: height)
    }

    /// The pixels of the geometry's reference points (`referencePoints`) in their order (nil without a projection);
    /// empty for an empty target.
    static func referencePixels(_ snapshot: Snapshot, width: Int = width, height: Int = height) -> [SIMD2<Double>?] {
        var result: [SIMD2<Double>?] = []
        guard width > 0, height > 0 else { return result }
        let cam: CrystalQuarryCamera = camera(width: width, height: height)
        for point in Geometry.referencePoints(snapshot) {
            result.append(project(point.centre, cam, width: width, height: height))
        }
        return result
    }

    /// The number of reference points `snapshot` has: the largest chunk's cell, every gem, every critical gem's ring
    /// point, the selected plane (when it is one of the level's), the first fracture (when there is one), every
    /// lifted piece, the gauge margin and the first actions bar (with a budget).
    static func referenceCount(_ snapshot: Snapshot) -> Int {
        let level: CrystalQuarryLevel = snapshot.level
        var count: Int = level.nodes.count + 1 + snapshot.report.lifted.count
        if Geometry.largestChunkCell(Geometry.Layout(snapshot)) != nil { count += 1 }
        for node in level.nodes where node.kind == .critical { count += 1 }
        if level.planes.contains(snapshot.selected) { count += 1 }
        if !snapshot.fractureEdges.isEmpty { count += 1 }
        if snapshot.budget > 0 { count += 1 }
        return count
    }

    /// The convex hull of `points` (Andrew's monotone chain).
    nonisolated static func convexHull(_ points: [SIMD2<Double>]) -> [SIMD2<Double>] {
        let sorted: [SIMD2<Double>] = points.sorted { (a: SIMD2<Double>, b: SIMD2<Double>) -> Bool in
            a.x != b.x ? a.x < b.x : a.y < b.y
        }
        guard sorted.count > 2 else { return sorted }
        var lower: [SIMD2<Double>] = []
        for p in sorted {
            while lower.count >= 2, turn(lower[lower.count - 2], lower[lower.count - 1], p) <= 0 { lower.removeLast() }
            lower.append(p)
        }
        var upper: [SIMD2<Double>] = []
        for p in sorted.reversed() {
            while upper.count >= 2, turn(upper[upper.count - 2], upper[upper.count - 1], p) <= 0 { upper.removeLast() }
            upper.append(p)
        }
        return Array(lower.dropLast()) + Array(upper.dropLast())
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

    /// The signed distance (pixels) of `p` from the convex polygon `hull` (corners in the order `convexHull` gives
    /// them): negative inside (infinite for fewer than three corners).
    nonisolated static func hullDistance(_ hull: [SIMD2<Double>], _ p: SIMD2<Double>) -> Double {
        guard hull.count >= 3 else { return Double.infinity }
        var inside: Bool = true
        var best: Double = Double.infinity
        for i in hull.indices {
            let a: SIMD2<Double> = hull[i]
            let b: SIMD2<Double> = hull[(i + 1) % hull.count]
            let ab: SIMD2<Double> = b - a
            let ap: SIMD2<Double> = p - a
            if ab.x * ap.y - ab.y * ap.x < 0 { inside = false }
            best = Swift.min(best, segmentDistance(p, a, b))
        }
        return inside ? -best : best
    }

    /// Whether `p` lies inside a `width` × `height` picture.
    static func inside(_ p: SIMD2<Double>, width: Int, height: Int) -> Bool {
        p.x >= 0 && p.y >= 0 && p.x < Double(width) && p.y < Double(height)
    }

    // MARK: Bounding points (world)

    /// The corners of a flat facing the camera (in the plane y = `centre.y`) of half sizes `half` (x, z).
    nonisolated static func flat(_ centre: SIMD3<Double>, half: SIMD2<Double>) -> [SIMD3<Double>] {
        [centre + SIMD3<Double>(-half.x, 0, -half.y), centre + SIMD3<Double>(half.x, 0, -half.y),
         centre + SIMD3<Double>(half.x, 0, half.y), centre + SIMD3<Double>(-half.x, 0, half.y)]
    }

    /// The corners of a square flat of half side `half` around `centre`.
    nonisolated static func square(_ centre: SIMD3<Double>, half: Double) -> [SIMD3<Double>] {
        flat(centre, half: SIMD2<Double>(half, half))
    }

    /// A polygon around the flat circle of `radius` at `centre`: circumscribed when `outer`, inscribed otherwise.
    nonisolated static func flatCircle(_ centre: SIMD3<Double>, radius: Double, outer: Bool) -> [SIMD3<Double>] {
        let n: Int = circleSamples
        let reach: Double = outer ? radius / cos(Double.pi / Double(n)) : radius
        var points: [SIMD3<Double>] = []
        for k in 0..<n {
            let a: Double = 2 * Double.pi * Double(k) / Double(n)
            points.append(centre + SIMD3<Double>(cos(a), 0, sin(a)) * reach)
        }
        return points
    }

    /// The corners of the strip `half` wide on each side of the segment `from` … `to` in its plane y = const,
    /// extended by `half` past both ends.
    nonisolated static func strip(_ from: SIMD3<Double>, _ to: SIMD3<Double>, half: Double) -> [SIMD3<Double>] {
        let d: SIMD3<Double> = to - from
        let size: Double = (d.x * d.x + d.z * d.z).squareRoot()
        let along: SIMD3<Double> = size > 0 ? SIMD3<Double>(d.x / size, 0, d.z / size) : SIMD3<Double>(1, 0, 0)
        let across: SIMD3<Double> = SIMD3<Double>(-along.z, 0, along.x)
        let a: SIMD3<Double> = from - along * half
        let b: SIMD3<Double> = to + along * half
        return [a - across * half, a + across * half, b + across * half, b - across * half]
    }

    /// The eight corners of the box `low` ... `high`.
    nonisolated static func box(_ low: SIMD3<Double>, _ high: SIMD3<Double>) -> [SIMD3<Double>] {
        var corners: [SIMD3<Double>] = []
        for index in 0..<8 {
            corners.append(SIMD3<Double>(index & 1 == 0 ? low.x : high.x, index & 2 == 0 ? low.y : high.y,
                                         index & 4 == 0 ? low.z : high.z))
        }
        return corners
    }

    /// The convex hull of the pixels of `points` (world) through `camera` on a `width` × `height` target.
    static func hull(_ points: [SIMD3<Double>], _ camera: CrystalQuarryCamera, width: Int,
                     height: Int) -> [SIMD2<Double>] {
        var projected: [SIMD2<Double>] = []
        for point in points {
            if let p = project(point, camera, width: width, height: height) { projected.append(p) }
        }
        return convexHull(projected)
    }

    // MARK: Footprints

    /// The box of `cell` at its drawn height (x and z ±s/2 around its place, y −0.2 … 0.2).
    static func cellBox(_ cell: Cell, _ layout: Geometry.Layout) -> [SIMD3<Double>] {
        let h: Double = layout.s / 2
        let c: SIMD3<Double> = layout.front(cell)
        return box(SIMD3<Double>(c.x - h, Geometry.frontY, c.z - h), SIMD3<Double>(c.x + h, Geometry.backY, c.z + h))
    }

    /// The strips of the outline of `cells` raised by `lift`: one per cell side whose neighbour is not in `cells`.
    static func outlineGroups(_ cells: [Cell], lift: Double, _ layout: Geometry.Layout) -> [[SIMD3<Double>]] {
        let set: Set<Cell> = Set(cells)
        let h: Double = layout.s / 2
        let half: Double = Geometry.outlineShare * layout.s / 2
        var groups: [[SIMD3<Double>]] = []
        for cell in cells {
            let p: SIMD3<Double> = layout.place(cell) + SIMD3<Double>(0, -Geometry.outlineLift, lift)
            let sides: [(dc: Int, dr: Int, out: SIMD3<Double>, along: SIMD3<Double>)] = [
                (1, 0, SIMD3<Double>(1, 0, 0), SIMD3<Double>(0, 0, 1)),
                (-1, 0, SIMD3<Double>(-1, 0, 0), SIMD3<Double>(0, 0, 1)),
                (0, 1, SIMD3<Double>(0, 0, -1), SIMD3<Double>(1, 0, 0)),
                (0, -1, SIMD3<Double>(0, 0, 1), SIMD3<Double>(1, 0, 0)),
            ]
            for side in sides {
                let neighbour: Cell = Cell(column: cell.column + side.dc, row: cell.row + side.dr)
                guard !set.contains(neighbour) else { continue }
                let centre: SIMD3<Double> = p + side.out * h
                groups.append(strip(centre - side.along * h, centre + side.along * h, half: half))
            }
        }
        return groups
    }

    /// The bounding point groups of `element` drawn at any of `tiers` (see the file header).
    static func footprintGroups(_ element: Element, _ layout: Geometry.Layout,
                                tiers: [CrystalQuarryTier]) -> [[SIMD3<Double>]] {
        let snapshot: Snapshot = layout.snapshot
        let s: Double = layout.s
        let c: SIMD3<Double> = element.centre
        var groups: [[SIMD3<Double>]] = []
        switch element.kind {
        case .backdrop, .glow:
            break
        case .floor:
            groups.append(box(SIMD3<Double>(-Geometry.floorHalfX, -Geometry.floorHalfY, 0),
                              SIMD3<Double>(Geometry.floorHalfX, Geometry.floorHalfY, Geometry.slabBase)))
        case .groove:
            let ends: (from: SIMD3<Double>, to: SIMD3<Double>) = layout.edgeLine(element.item, fracture: true)
            let back: SIMD3<Double> = SIMD3<Double>(0, Geometry.grooveY - ends.from.y, 0)
            groups.append(strip(ends.from + back, ends.to + back, half: Geometry.insetShare * s))
        case .side, .top, .bevel, .front:
            guard let cell = element.cell else { break }
            groups.append(cellBox(cell, layout))
        case .chunkEdge:
            let ends: (from: SIMD3<Double>, to: SIMD3<Double>) = layout.edgeLine(element.item, fracture: false)
            groups.append(strip(ends.from, ends.to, half: Geometry.chunkEdgeShare * s / 2))
        case .fracture:
            let ends: (from: SIMD3<Double>, to: SIMD3<Double>) = layout.edgeLine(element.item, fracture: true)
            groups.append(strip(ends.from, ends.to, half: Geometry.fractureShare * s / 2))
        case .seam:
            guard snapshot.level.seams.indices.contains(element.item) else { break }
            let seam: CrystalQuarrySeam = snapshot.level.seams[element.item]
            groups.append(strip(layout.seamEnd(seam.a), layout.seamEnd(seam.b), half: Geometry.seamShare * s / 2))
        case .gem:
            guard snapshot.level.nodes.indices.contains(element.item) else { break }
            let kind: CrystalQuarryNode.Kind = snapshot.level.nodes[element.item].kind
            let radius: Double = kind == .target ? Geometry.targetRadius
                : (kind == .critical ? Geometry.ringRadius : Geometry.plainRadius)
            groups.append(square(layout.gemCentre(element.item), half: radius * s))
        case .plane:
            guard snapshot.level.planes.indices.contains(element.item) else { break }
            let line: (from: SIMD3<Double>, to: SIMD3<Double>) = Geometry.planeLine(element.item, layout)
            let selected: Bool = snapshot.level.planes[element.item] == snapshot.selected
            let share: Double = selected ? Geometry.selectedShare : Geometry.planeShare
            groups.append(strip(line.from, line.to, half: share * s / 2))
        case .liftOutline:
            if element.item == 0, let name = element.cell {
                groups += outlineGroups(layout.pieceCells[name] ?? [], lift: layout.lift, layout)
            } else {
                groups += outlineGroups(layout.failureOutline, lift: 0, layout)
                if let cross = layout.failureCross {
                    let arm: Double = Geometry.crossShare * s / (2 * 2.0.squareRoot())
                    let reach: Double = arm + Geometry.outlineShare * s
                    groups.append(square(layout.place(cross) + SIMD3<Double>(0, -Geometry.crossLift, 0), half: reach))
                }
            }
        case .sparkle:
            for tier in tiers {
                for point in Geometry.decoration(layout, tier: tier).sparkle {
                    groups.append(square(point.centre, half: Geometry.sparkleHalf))
                }
            }
        case .dust:
            let reach: Double = Geometry.dustHalf + Swift.max(Geometry.dustDrift, CrystalQuarryShaders.dustDrift)
            for tier in tiers {
                for point in Geometry.decoration(layout, tier: tier).dust {
                    groups.append(square(point.centre, half: reach))
                }
            }
        case .gauge:
            let middle: SIMD3<Double> = SIMD3<Double>((Geometry.plateLeft + Geometry.plateRight) / 2, Geometry.plateY,
                                                      (Geometry.plateLow + Geometry.plateHigh) / 2)
            groups.append(flat(middle, half: SIMD2<Double>((Geometry.plateRight - Geometry.plateLeft) / 2,
                                                           (Geometry.plateHigh - Geometry.plateLow) / 2)))
        case .pip:
            let slots: Int = Geometry.pips(snapshot).slots
            groups.append(square(c, half: Geometry.pipSize(slots) / 2))
        case .actionsBar:
            groups.append(flat(c, half: SIMD2<Double>(Geometry.barFill * Geometry.actionsSlot(snapshot) / 2,
                                                      Geometry.actionsHeight / 2)))
        }
        return groups
    }

    /// The projected footprint of `element` drawn at any of `tiers` (see the file header).
    static func footprint(_ element: Element, _ layout: Geometry.Layout, tiers: [CrystalQuarryTier],
                          _ cam: CrystalQuarryCamera, width: Int, height: Int) -> CrystalQuarryTestFootprint {
        var f: CrystalQuarryTestFootprint = CrystalQuarryTestFootprint()
        for group in footprintGroups(element, layout, tiers: tiers) {
            let polygon: [SIMD2<Double>] = hull(group, cam, width: width, height: height)
            if polygon.count >= 3 { f.hulls.append(polygon) }
        }
        return f
    }

    /// The glow footprints at the richest of `tiers` (the most shells): the outermost shell of every glow item.
    static func glowFootprints(_ layout: Geometry.Layout, tiers: [CrystalQuarryTier], _ cam: CrystalQuarryCamera,
                               width: Int, height: Int) -> [CrystalQuarryTestGlow] {
        var result: [CrystalQuarryTestGlow] = []
        var shells: Int = 0
        for tier in tiers { shells = Swift.max(shells, tier.glowShells) }
        guard shells > 0 else { return result }
        let s: Double = layout.s
        for item in Geometry.glowItems(layout) {
            var glow: CrystalQuarryTestGlow = CrystalQuarryTestGlow()
            if item.band {
                let growth: Double = item.kind == .seam ? Geometry.seamGlowGrowth : Geometry.fractureGlowGrowth
                let half: Double = item.radius + growth * s * Double(shells)
                glow.outer = hull(strip(item.from, item.to, half: half), cam, width: width, height: height)
            } else {
                let outer: Double = item.radius + Geometry.gemGlowGrowth * s * Double(shells)
                glow.outer = hull(flatCircle(item.centre, radius: outer, outer: true), cam, width: width,
                                  height: height)
                glow.hole = hull(flatCircle(item.centre, radius: item.radius, outer: false), cam, width: width,
                                 height: height)
                glow.cell = item.cell
            }
            if glow.outer.count >= 3 { result.append(glow) }
        }
        return result
    }

    /// The tiers a layout covers: tier `tier` (clamped), or every tier when nil.
    static func tiers(_ tier: Int?) -> [CrystalQuarryTier] {
        guard let tier else { return CrystalQuarryTier.all }
        return [CrystalQuarryTier.of(tier)]
    }

    /// The painter's order of `snapshot` drawn at `tier` (every tier when nil) on a `width` × `height` target with
    /// every element's footprint and the glow's; empty for an empty target.
    static func layout(_ snapshot: Snapshot, tier: Int? = nil, width: Int = width,
                       height: Int = height) -> CrystalQuarryTestLayout {
        var result: CrystalQuarryTestLayout = CrystalQuarryTestLayout()
        guard width > 0, height > 0 else { return result }
        let cam: CrystalQuarryCamera = camera(width: width, height: height)
        let drawn: [CrystalQuarryTier] = tiers(tier)
        let scene: Geometry.Layout = Geometry.Layout(snapshot)
        result.order = Geometry.paintOrder(snapshot)
        for element in result.order {
            result.footprints.append(footprint(element, scene, tiers: drawn, cam, width: width, height: height))
        }
        result.glow = glowFootprints(scene, tiers: drawn, cam, width: width, height: height)
        return result
    }

    /// The backdrop's colour coordinates on a `width` × `height` target; nil for an empty target.
    static func backdrop(width: Int = width, height: Int = height) -> CrystalQuarryTestBackdrop? {
        guard width > 0, height > 0 else { return nil }
        return CrystalQuarryTestBackdrop(camera: camera(width: width, height: height), width: width, height: height)
    }

    /// The flat (fallback) colour of `cell`'s front face: bedrock, or the slate mixed toward slate deep by its chunk's
    /// hash.
    static func faceColour(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        let chunk: Int = snapshot.report.chunks[cell.row][cell.column]
        if snapshot.level.isBedrock(chunk: chunk) { return rgb(Palette.bedrock) }
        return rgb(CrystalQuarryMaterial.slate.colour(value: Geometry.chunkValue(chunk)))
    }

    // MARK: Checks

    /// One point check: `point` (world) of the element at place `rank`, measured when it projects into the picture
    /// clear of every later element (and of the glow but `own`'s when `glow`); `test` decides a pixel and `rule`
    /// names it. Returns whether the point was measured; a miss is added to `misses`.
    static func checkPoint(_ rgba: [UInt8], _ point: SIMD3<Double>, rank: Int?, _ o: CrystalQuarryTestLayout,
                           glow: Bool, own: Cell? = nil, radius: Double = pointRadius, width: Int, height: Int,
                           name: String, rule: String, misses: inout [String],
                           test: (SIMD2<Double>, SIMD3<Double>) -> Bool) -> Bool {
        guard let rank, let p = pixel(point, width: width, height: height), inside(p, width: width, height: height),
              o.isClear(p, after: rank, clearance: Swift.max(clearance, radius + 2), glow: glow, own: own) else {
            return false
        }
        let passed: Bool = anyPixel(rgba, near: p, radius: radius, width: width, height: height) {
            (c: SIMD3<Double>) -> Bool in test(p, c)
        }
        if !passed {
            let c: SIMD3<Double> = centre(rgba, p, width: width, height: height)
            misses.append(String(format: "%@ (%.1f, %.1f) is (%.3f, %.3f, %.3f), want %@", name, p.x, p.y, c.x, c.y,
                                 c.z, rule))
        }
        return true
    }

    /// The backdrop patch check at view fraction (`fx`, `fy`): nil when the patch is not measured (outside the
    /// picture or near a footprint), else the miss in words or "" when it passed.
    static func patchResult(_ rgba: [UInt8], fx: Double, fy: Double, sky: CrystalQuarryTestBackdrop,
                            _ o: CrystalQuarryTestLayout, width: Int, height: Int) -> String? {
        let cx: Int = Swift.min(width - 1, Int(fx * Double(width)))
        let cy: Int = Swift.min(height - 1, Int(fy * Double(height)))
        guard cx - patchHalf >= 0, cy - patchHalf >= 0, cx + patchHalf < width, cy + patchHalf < height else {
            return nil
        }
        let p: SIMD2<Double> = SIMD2<Double>(Double(cx) + 0.5, Double(cy) + 0.5)
        guard o.minimumDistance(p) >= patchClearance else { return nil }
        var seen: [SIMD3<Double>] = []
        for y in (cy - patchHalf)...(cy + patchHalf) {
            for x in (cx - patchHalf)...(cx + patchHalf) {
                seen.append(colour(rgba, x: x, y: y, width: width))
            }
        }
        let got: SIMD3<Double> = median(seen)
        let gradient: SIMD3<Double> = sky.gradient(x: p.x, y: p.y)
        if channelDistance(got, gradient) <= backdropTolerance { return "" }
        let format: String = "backdrop patch (%ld, %ld) h %.3f: median (%.3f, %.3f, %.3f), gradient (%.3f, %.3f, "
            + "%.3f)"
        return String(format: format, cx, cy, sky.heightAt(x: p.x, y: p.y), got.x, got.y, got.z, gradient.x,
                      gradient.y, gradient.z)
    }

    /// The largest chunk, gem and ring checks of clarification Q5 on `rgba` against `snapshot`, added to `report`.
    static func checkStone(_ rgba: [UInt8], _ snapshot: Snapshot, _ o: CrystalQuarryTestLayout,
                           _ sky: CrystalQuarryTestBackdrop, fallback: Bool, width: Int, height: Int,
                           into report: inout CrystalQuarryCheckReport) {
        let scene: Geometry.Layout = Geometry.Layout(snapshot)
        if let cell = Geometry.largestChunkCell(scene) {
            let flat: SIMD3<Double> = faceColour(cell, snapshot)
            report.chunkChecked = checkPoint(
                rgba, scene.front(cell), rank: o.rank(where: { $0.kind == .front && $0.cell == cell }), o, glow: true,
                width: width, height: height, name: "largest chunk \(cell.words)",
                rule: fallback ? "its flat colour" : "slate", misses: &report.misses,
                test: { (p: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                    if fallback { return channelDistance(c, flat) <= colourTolerance }
                    return luminance(c) < slateLuminance
                        && channelDistance(c, sky.gradient(x: p.x, y: p.y)) >= backdropDifference
                })
        }
        let committed: Bool = snapshot.isCommitted
        for (index, node) in snapshot.level.nodes.enumerated() {
            let rank: Int? = o.rank(where: { $0.kind == .gem && $0.item == index })
            let centre: SIMD3<Double> = scene.gemCentre(index)
            let name: String = "\(node.kind.rawValue) gem \(node.cell.words)"
            switch node.kind {
            case .target:
                guard committed, snapshot.isExposed(node: index) else { continue }
                let deep: SIMD3<Double> = rgb(Palette.emeraldDeep)
                let bright: SIMD3<Double> = rgb(Palette.emerald)
                if checkPoint(rgba, centre, rank: rank, o, glow: true, own: node.cell, width: width, height: height,
                              name: name, rule: fallback ? "its flat emerald" : "emerald", misses: &report.misses,
                              test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                                  if fallback {
                                      return channelDistance(c, deep) <= colourTolerance
                                          || channelDistance(c, bright) <= colourTolerance
                                  }
                                  return isEmerald(c)
                              }) {
                    report.gemsChecked += 1
                }
            case .critical:
                let ring: SIMD3<Double> = centre + SIMD3<Double>(Geometry.ringPoint * scene.s, 0, 0)
                let flat: SIMD3<Double> = rgb(Palette.moltenRose)
                if checkPoint(rgba, ring, rank: rank, o, glow: true, own: node.cell, width: width, height: height,
                              name: name + " ring", rule: fallback ? "its flat rose" : "molten rose",
                              misses: &report.misses, test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                                  fallback ? channelDistance(c, flat) <= colourTolerance : isRose(c)
                              }) {
                    report.gemsChecked += 1
                }
            case .plain:
                let flat: SIMD3<Double> = rgb(Palette.plainGem)
                let floor: Double = litSlateLuminance + gemBrightness
                if checkPoint(rgba, centre, rank: rank, o, glow: false, width: width, height: height, name: name,
                              rule: fallback ? "its flat colour" : String(format: "luminance %.3f", floor),
                              misses: &report.misses, test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                                  fallback ? channelDistance(c, flat) <= colourTolerance : luminance(c) >= floor
                              }) {
                    report.gemsChecked += 1
                }
            }
        }
    }

    /// The selected plane, fracture and lifted piece checks of clarification Q5 on `rgba` against `snapshot`, added
    /// to `report`.
    static func checkPlan(_ rgba: [UInt8], _ snapshot: Snapshot, _ o: CrystalQuarryTestLayout,
                          _ sky: CrystalQuarryTestBackdrop, fallback: Bool, width: Int, height: Int,
                          into report: inout CrystalQuarryCheckReport) {
        let scene: Geometry.Layout = Geometry.Layout(snapshot)
        if let plane = snapshot.level.planes.firstIndex(of: snapshot.selected) {
            let line: (from: SIMD3<Double>, to: SIMD3<Double>) = Geometry.planeLine(plane, scene)
            let flat: SIMD3<Double> = rgb(Palette.selectedPlane)
            let floor: Double = litSlateLuminance + planeBrightness
            report.planeChecked = checkPoint(
                rgba, (line.from + line.to) / 2, rank: o.rank(where: { $0.kind == .plane && $0.item == plane }), o,
                glow: false, width: width, height: height, name: "selected plane \(snapshot.selected.words)",
                rule: fallback ? "its flat colour" : String(format: "luminance %.3f", floor), misses: &report.misses,
                test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                    fallback ? channelDistance(c, flat) <= colourTolerance : luminance(c) >= floor
                })
        }
        guard snapshot.isCommitted else { return }
        if !scene.fractureEdges.isEmpty {
            let flat: SIMD3<Double> = rgb(Geometry.marksFailure(snapshot) && scene.brokenEdges.contains(
                scene.fractureKey(0)) ? Palette.broken : Palette.fracture)
            report.fractureChecked = checkPoint(
                rgba, scene.edgeMidpoint(0, fracture: true),
                rank: o.rank(where: { $0.kind == .fracture && $0.item == 0 }), o, glow: true, width: width,
                height: height, name: "first fracture", rule: fallback ? "its flat colour" : "red above blue",
                misses: &report.misses, test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                    fallback ? channelDistance(c, flat) <= colourTolerance : isWarm(c)
                })
        }
        for name in snapshot.report.lifted {
            let flat: SIMD3<Double> = faceColour(name, snapshot)
            if checkPoint(rgba, scene.front(name),
                          rank: o.rank(where: { $0.kind == .front && $0.cell == name && $0.lifted }), o, glow: true,
                          width: width, height: height, name: "lifted piece \(name.words)",
                          rule: fallback ? "its flat colour" : "0.05 from the backdrop", misses: &report.misses,
                          test: { (p: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                              if fallback { return channelDistance(c, flat) <= colourTolerance }
                              return channelDistance(c, sky.gradient(x: p.x, y: p.y)) >= backdropDifference
                          }) {
                report.liftedChecked += 1
            }
        }
    }

    /// The actions bar and gauge margin checks of clarification Q5 on `rgba` against `snapshot`, added to `report`.
    static func checkCues(_ rgba: [UInt8], _ snapshot: Snapshot, _ o: CrystalQuarryTestLayout,
                          _ sky: CrystalQuarryTestBackdrop, fallback: Bool, width: Int, height: Int,
                          into report: inout CrystalQuarryCheckReport) {
        if Geometry.litActions(snapshot) > 0 {
            let flat: SIMD3<Double> = rgb(Palette.actionsLit)
            report.barChecked = checkPoint(
                rgba, Geometry.actionsBar(0, snapshot), rank: o.rank(where: { $0.kind == .actionsBar && $0.item == 0 }),
                o, glow: true, width: width, height: height, name: "actions bar 0",
                rule: fallback ? "the flat lit colour" : "red above blue", misses: &report.misses,
                test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                    fallback ? channelDistance(c, flat) <= colourTolerance : isWarm(c)
                })
        }
        let flat: SIMD3<Double> = rgb(Palette.gaugePlate)
        report.marginChecked = checkPoint(
            rgba, Geometry.gaugeMargin, rank: o.rank(where: { $0.kind == .gauge }), o, glow: true, width: width,
            height: height, name: "gauge margin", rule: fallback ? "the flat plate colour" : "0.05 from the backdrop",
            misses: &report.misses, test: { (p: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                if fallback { return channelDistance(c, flat) <= colourTolerance }
                return channelDistance(c, sky.gradient(x: p.x, y: p.y)) >= backdropDifference
            })
    }

    /// The point checks of clarification Q5 (see the file header) on `rgba` against `snapshot` drawn at `tier`
    /// (`fallback`: the unlit flat colours).
    static func pointReport(_ rgba: [UInt8], snapshot: Snapshot, tier: Int?, fallback: Bool = false,
                            width: Int = width, height: Int = height) -> CrystalQuarryCheckReport {
        var report: CrystalQuarryCheckReport = CrystalQuarryCheckReport()
        let o: CrystalQuarryTestLayout = layout(snapshot, tier: tier, width: width, height: height)
        guard let sky = backdrop(width: width, height: height) else {
            report.misses.append("an empty target")
            return report
        }
        checkStone(rgba, snapshot, o, sky, fallback: fallback, width: width, height: height, into: &report)
        checkPlan(rgba, snapshot, o, sky, fallback: fallback, width: width, height: height, into: &report)
        checkCues(rgba, snapshot, o, sky, fallback: fallback, width: width, height: height, into: &report)
        for fraction in patchFractions {
            guard let result = patchResult(rgba, fx: fraction.x, fy: fraction.y, sky: sky, o, width: width,
                                           height: height) else { continue }
            report.patchesChecked += 1
            if !result.isEmpty { report.misses.append(result) }
        }
        return report
    }

    /// Runs the checks of clarification Q5 on `rgba` against `snapshot` drawn at `tier` (nil: footprints of every
    /// tier; `fallback`: the unlit flat colours), recording an issue per failure, and returns the report. A slab point
    /// must be measured, as must the gauge margin and (when lit) the first actions bar; a picture of at least
    /// 256 × 256 must measure both upper corner patches.
    @discardableResult
    static func checkFrame(_ rgba: [UInt8], snapshot: Snapshot, tier: Int?, fallback: Bool = false,
                           width: Int = width, height: Int = height, _ what: String,
                           sourceLocation: SourceLocation = #_sourceLocation) -> CrystalQuarryCheckReport {
        #expect(rgba.count == width * height * 4, "\(what): picture size", sourceLocation: sourceLocation)
        guard rgba.count == width * height * 4 else { return CrystalQuarryCheckReport() }
        let report: CrystalQuarryCheckReport = pointReport(rgba, snapshot: snapshot, tier: tier, fallback: fallback,
                                                           width: width, height: height)
        #expect(report.slabChecked >= 1, "\(what): no slab point was clear", sourceLocation: sourceLocation)
        #expect(report.marginChecked, "\(what): the gauge margin was not clear", sourceLocation: sourceLocation)
        if Geometry.litActions(snapshot) > 0 {
            #expect(report.barChecked, "\(what): the first actions bar was not clear", sourceLocation: sourceLocation)
        }
        if width >= 256 && height >= 256 {
            #expect(report.patchesChecked == 2, "\(what): upper corner patches \(report.patchesChecked)",
                    sourceLocation: sourceLocation)
        }
        let shown: [String] = Array(report.misses.prefix(8))
        #expect(report.misses.isEmpty, "\(what): \(shown)", sourceLocation: sourceLocation)
        print("crystal-quarry \(what): chunk \(report.chunkChecked); gems \(report.gemsChecked) of "
              + "\(snapshot.level.nodes.count); plane \(report.planeChecked); fracture \(report.fractureChecked); "
              + "lifted \(report.liftedChecked) of \(snapshot.report.lifted.count); bar \(report.barChecked); margin "
              + "\(report.marginChecked); patches \(report.patchesChecked)")
        return report
    }
}
#endif
