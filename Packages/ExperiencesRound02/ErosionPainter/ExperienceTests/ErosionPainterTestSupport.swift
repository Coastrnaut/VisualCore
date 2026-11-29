// ErosionPainterTestSupport - feature 523 (R02-G23-03) T-R02G2303-005 (FR-R02G2303-001 ... 007, 010; clarifications
// Q1-Q5). Shared helpers of the Erosion Painter experience tests, following Mycelium Architect's harness (feature 513):
// opening the experience through the one app's session host (seed `s` prepares certified level `s % 100 + 1`; a
// session without a quality pin is pinned to level 0), making set-up actions (each level's certified plan, the
// generator's minimal plan `ErosionPainterExperienceCore.generated(number:).solution.actions` without its closing
// `run`, so the predicted run is the winning one), issuing kernel actions through the shell, drawing live frames,
// drawing an off-screen still (RGBA8, rows top-down, the orientation of the Core's CPU projection
// `ErosionPainterSceneGeometry.project`, origin top left, y down, scaled here to pixels), the engine digest, the frame
// checks of clarification Q5 at 1,152 x 768 at the shown epoch (the epochs run, which every opening and every accepted
// action shows), and a short search for a failing run whose broken mark is clear of every later element.
//
// Only the water dashes, the falling rain, the pool ripples, the weather particles and wisps and the sky drift move by
// time (their shaders read `u_time` times `u_motion`); the dashes, rain and ripples change colours inside their own
// shapes only, the particles drift by at most `ErosionPainterShaders.weatherDrift` and the footprints below cover that
// reach, so every check here holds at every frame time. Every still here is drawn at frame time 0 unless a test says
// otherwise.
//
// The CPU reference: the painter's order of `ErosionPainterSceneGeometry.paintOrder` (the scene draws with depth
// testing off, so a later element covers an earlier one) with every element's projected footprint, the convex hull of
// points that bound it (every flat at its full quad, which is also what the unlit fallback draws): the backdrop none
// (it lies under everything); the bedrock its plate; a cell's top the box of its column, from z = 0 to its top and, at
// a bevelled tier, its highest rim point (the skirt and the level-2 walls drawn just before it lie inside); a sediment
// or basin overlay its inner square; a canyon cell its outline square and its ghost square; a ridge the box of its
// crest and its guard square; a streak half its ribbon through every section (and at level-2 its fall strip); a pool
// its disc's square, or the flood ring's; the rain of a cell each falling streak's quad; an outlet its notch quad; a
// cloud the box of each dome and its anchor bar; the weather each particle's square widened by the drift; the gauge its
// plate; a pip or an actions bar its quad. The rain and the weather are those of the tier drawn (of every tier when no
// tier is named). The glow elements of the order have no footprint there; the additive glow (drawn last) only
// brightens, so it is kept away from the colour checks of the hue and contrast rules and from the backdrop patches (its
// extent at the tier drawn: each glowing element's outermost shell), but not from the brightness rules of the outlets
// and the clouds.
// A point is checked only when it projects into the picture at least 6 px from every element drawn after it (the
// position tolerance); "within 3 px" means some pixel whose centre lies within 3 px:
//   - the top centre of the highest shown cell: red above blue by 0.08 (the vermilion strata; a clear top is dry);
//   - every outlet notch's centre: brighter than the backdrop there by 0.3 in luminance;
//   - every cloud's centre (half the main dome's height above its base): luminance at least 0.45;
//   - the source-half midpoint of the streak of largest flow: green and blue each above red by 0.08 (turquoise);
//   - every dry, unbroken ridge's crest point: 0.1 from the terrain beside it in luminance (the CPU colour of its dry
//     top: violet shadow mixed into vermilion by t, lit from straight above), so the shape stands out;
//   - every basin cell's centre: within 4 px (a hatch period) a pixel 0.05 from the terrain beside it in luminance;
//   - the first actions bar, when lit: within 3 px red above blue by 0.08 (the amber of an action left);
//   - the ledger plate's left margin (-0.925, -1.12, 0): within 3 px a pixel ``marginDifference`` (0.03) from the
//     backdrop in luminance (the gauge plate #1E1A33 lies only 0.048 above the sky there and its feathered edge covers
//     0.8 ... 0.94 of the pixels near the margin, so the 0.05 of clarification Q5 cannot be met; 0.03 still tells the
//     plate from the bare sky);
//   - the backdrop: 9 x 9 patches at 3 % from the two lower corners of the picture, 24 px from every footprint; the
//     per-channel median of each is within 0.06 of the gradient (sky low at the bottom of the backdrop quad, sky high
//     at its top, with the sunset band) at its height (`ErosionPainterSceneGeometry.backdropHeight(view:camera:)`); the
//     lower corners lie at heights 0.21 ... 0.40, below the weather wisps and the sunset band; both are measured on a
//     picture of at least 256 x 256.
// In the unlit fallback each sampled element instead matches its flat palette colour within 0.1 per channel (the
// highest top its strata colour, an outlet, a cloud, the streak's water, a ridge (broken: the broken colour), a basin,
// the ledger plate and the lit actions bar), and the patches the same gradient. Every frame measures at least one of
// the terrain points (an outlet notch is clear on every checked level), the ledger margin and (when lit) the first
// actions bar. "The backdrop there" is the gradient's colour at the pixel's height. Luminance is the Rec. 709 weighting
// of the stored 0 ... 1 channel values. Positions come from the presenter's `lastSnapshot`. Short runs only (no sleep,
// no wall-clock assertion). The geometry's sizes are read through `@testable import ErosionPainterCore`.
//
// The checked levels are catalog levels 1, 21, 41, 61 and 81 (seeds 0, 20, 40, 60, 80).
#if os(iOS)
import CoreGraphics
@testable import ErosionPainterCore
@testable import ErosionPainterExperience
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// What the point checks of one frame found.
struct ErosionPainterCheckReport {
    /// Whether the highest top's centre was measured.
    var highestChecked: Bool = false
    /// The outlet notches measured.
    var outletsChecked: Int = 0
    /// The clouds measured.
    var cloudsChecked: Int = 0
    /// Whether the largest streak's midpoint was measured.
    var streakChecked: Bool = false
    /// The ridge crests measured.
    var ridgesChecked: Int = 0
    /// The basin centres measured.
    var basinsChecked: Int = 0
    /// Whether the first actions bar was measured.
    var barChecked: Bool = false
    /// Whether the ledger plate's left margin was measured.
    var marginChecked: Bool = false
    /// The lower-corner backdrop patches measured.
    var patchesChecked: Int = 0
    /// Every failed check, in words.
    var misses: [String] = []

    /// The terrain points measured: the highest top, the outlets, the clouds, the streak, the ridges and the basins.
    var terrainChecked: Int {
        (highestChecked ? 1 : 0) + outletsChecked + cloudsChecked + (streakChecked ? 1 : 0) + ridgesChecked
            + basinsChecked
    }
}

/// The projected footprint of one drawn element (pixels, y down): convex polygons.
struct ErosionPainterTestFootprint {
    /// Convex polygons (corners in the order `convexHull` gives them).
    var hulls: [[SIMD2<Double>]] = []

    /// The signed distance (pixels) of `p` from the footprint: negative inside, infinite for an empty footprint.
    func distance(_ p: SIMD2<Double>) -> Double {
        var best: Double = Double.infinity
        for hull in hulls { best = Swift.min(best, ErosionPainterTest.hullDistance(hull, p)) }
        return best
    }
}

/// The painter's order of one snapshot on one target with every element's footprint (same indices) and the glow's.
struct ErosionPainterTestLayout {
    /// The elements in painter's order.
    var order: [ErosionPainterElement] = []
    /// The footprint of each element of `order` (empty for the glow elements).
    var footprints: [ErosionPainterTestFootprint] = []
    /// The glow's footprint at the tier drawn (drawn last, additive).
    var glow: ErosionPainterTestFootprint = ErosionPainterTestFootprint()

    /// The place of the first element that `match` accepts in the painter's order, or nil.
    func rank(where match: (ErosionPainterElement) -> Bool) -> Int? {
        for (place, element) in order.enumerated() where match(element) { return place }
        return nil
    }

    /// Whether `p` lies at least `clearance` pixels from every element painted after place `rank` (and, when
    /// `glow`, from the glow).
    func isClear(_ p: SIMD2<Double>, after rank: Int, clearance: Double, glow withGlow: Bool) -> Bool {
        if withGlow && glow.distance(p) < clearance { return false }
        var place: Int = rank + 1
        while place < order.count {
            if footprints[place].distance(p) < clearance { return false }
            place += 1
        }
        return true
    }

    /// The smallest distance (pixels) of `p` from any footprint, the glow's included.
    func minimumDistance(_ p: SIMD2<Double>) -> Double {
        var best: Double = glow.distance(p)
        for footprint in footprints { best = Swift.min(best, footprint.distance(p)) }
        return best
    }
}

/// The backdrop's colour coordinates on one target.
struct ErosionPainterTestBackdrop {
    /// The camera of the target.
    var camera: ErosionPainterCamera
    /// The target's width in pixels.
    var width: Int
    /// The target's height in pixels.
    var height: Int

    /// The backdrop's height h (0 at the quad's bottom, 1 at its top) at pixel (`x`, `y`).
    func heightAt(x: Double, y: Double) -> Double {
        let view: SIMD2<Double> = SIMD2<Double>(x / Double(width), y / Double(height))
        return ErosionPainterSceneGeometry.backdropHeight(view: view, camera: camera)
    }

    /// The gradient colour (sky low to sky high, with the sunset band) at pixel (`x`, `y`): the CPU reference without
    /// the wisps.
    func gradient(x: Double, y: Double) -> SIMD3<Double> {
        let c: Vec4 = ErosionPainterSceneGeometry.backdropColour(height: heightAt(x: x, y: y))
        return SIMD3<Double>(c.x, c.y, c.z)
    }
}

/// A run that fails with a broken mark clear of every later element: the level, the set-up before the run, the
/// failure's code and the checked points of the broken mark at the check size (level-2).
struct ErosionPainterFailureCase {
    /// The catalog level number.
    var number: Int
    /// The actions made before the run.
    var setUp: [ErosionPainterAction]
    /// The failure's code (`flood`, `ridge`, `drainage` or `depth`).
    var code: String
    /// The checked points of the broken mark (pixels at 1,152 x 768).
    var points: [SIMD2<Double>]
}

/// Building, opening, drawing and measuring Erosion Painter.
@MainActor
enum ErosionPainterTest {
    /// The geometry.
    typealias Geometry = ErosionPainterSceneGeometry
    /// The palette.
    typealias Palette = ErosionPainterPalette
    /// The scene snapshot.
    typealias Snapshot = ErosionPainterSceneSnapshot
    /// The experience's shell.
    typealias Shell = ExperienceShell<ErosionPainterPresenter>
    /// A drawn element.
    typealias Element = ErosionPainterElement
    /// A grid cell.
    typealias Cell = ErosionPainterCell

    /// The experience id `r02-g23.erosion-painter`.
    static var id: ExperienceID {
        ErosionPainterExperience.id ?? ExperienceID(rawValue: "r02-g23.unknown")!
    }

    /// The frame-check width of clarification Q5 (aspect 1.5).
    nonisolated static let width: Int = 1_152
    /// The frame-check height of clarification Q5.
    nonisolated static let height: Int = 768
    /// The checked catalog levels.
    nonisolated static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The checked levels' seeds (seed = level - 1).
    nonisolated static let seeds: [UInt64] = [0, 20, 40, 60, 80]
    /// The feature's own seed (level 2_523 % 100 + 1 = 24).
    nonisolated static let featureSeed: UInt64 = 2_523
    /// The search radius (pixels) of the point checks.
    nonisolated static let pointRadius: Double = 3
    /// The search radius (pixels) of a basin centre: a hatch period at the checked levels.
    nonisolated static let basinRadius: Double = 4
    /// The search radius (pixels) at a broken mark.
    nonisolated static let markRadius: Double = 1.5
    /// The clearance (pixels) of every checked point from every element drawn after it.
    nonisolated static let clearance: Double = 6
    /// The highest top's red above blue.
    nonisolated static let hueMargin: Double = 0.08
    /// An outlet notch is brighter than the backdrop there by at least this.
    nonisolated static let outletMargin: Double = 0.3
    /// A cloud's centre has at least this luminance.
    nonisolated static let cloudLuminance: Double = 0.45
    /// A ridge crest differs from the terrain beside it by at least this.
    nonisolated static let ridgeDifference: Double = 0.1
    /// A basin centre differs from the terrain beside it by at least this.
    nonisolated static let basinDifference: Double = 0.05
    /// The ledger plate's left margin differs from the backdrop by at least this in luminance (see the header).
    nonisolated static let marginDifference: Double = 0.03
    /// The per-channel bound of a backdrop patch's median.
    nonisolated static let backdropTolerance: Double = 0.06
    /// The per-channel bound of a flat colour (the fallback's elements).
    nonisolated static let colourTolerance: Double = 0.1
    /// A broken (magenta) pixel has red and blue each above green by at least this.
    nonisolated static let brokenMargin: Double = 0.2
    /// A backdrop patch's half side (pixels; 9 x 9).
    nonisolated static let patchHalf: Int = 4
    /// A backdrop patch's clearance from every footprint.
    nonisolated static let patchClearance: Double = 24
    /// The backdrop patch centres (fractions of the view, origin top left): the two lower corners at 3 %.
    nonisolated static let patchFractions: [(x: Double, y: Double)] = [(0.03, 0.97), (0.97, 0.97)]
    /// The samples of a circle bound (its polygon is scaled out so it holds the circle).
    nonisolated static let circleSamples: Int = 16
    /// The dashes of a canyon outline or ghost frame (`ErosionPainterShaders.outlineDashes`).
    nonisolated static let frameDashes: Int = 16

    /// Opens Erosion Painter with `seed` in `session` through the factory, lays the view out at `size` points, draws
    /// one frame, makes the actions `setUp` through the shell and draws again (each accepted action shows the epochs
    /// run). A session without a quality pin is pinned to level 0. `configure` runs on the presenter before its first
    /// `setup` (the fallback seam).
    static func open(_ session: ExperienceSession, seed: UInt64 = 0, setUp: [ErosionPainterAction] = [],
                     reduceMotion: Bool = false, reduceFlashing: Bool = false,
                     size: CGSize = CGSize(width: 48, height: 32),
                     configure: ((ErosionPainterPresenter) -> Void)? = nil) async throws -> Shell {
        let id: ExperienceID = self.id
        var made: Shell?
        if session.qualityPin == nil { session.qualityPin = 0 }
        let request = ExperienceOpenRequest(id: id, seed: seed) {
            let shell: Shell = ErosionPainterExperience.make(id: id, reduceMotion: reduceMotion,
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

    /// An off-screen still of `session` at `width` x `height` and frame time `time` seconds, RGBA8 rows top-down.
    static func still(_ session: ExperienceSession, width: Int = width, height: Int = height,
                      time: Double = 0) throws -> [UInt8] {
        let host = try #require(session.renderHost)
        return try host.renderOffscreen(width: width, height: height, time: time).rgba
    }

    /// The engine digest of `shell`'s state (hex).
    static func digest(_ shell: Shell) throws -> String {
        try shell.engine.digest().hex
    }

    /// The current core of `shell`.
    static func core(_ shell: Shell) throws -> ErosionPainterExperienceCore {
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
    nonisolated static func control(_ action: ErosionPainterAction) -> (control: String, values: [Double]) {
        switch action {
        case let .raise(cell):
            return ("cell.raise", [Double(cell.column), Double(cell.row)])
        case let .lower(cell):
            return ("cell.lower", [Double(cell.column), Double(cell.row)])
        case let .spillway(cell):
            return ("cell.spillway", [Double(cell.column), Double(cell.row)])
        case let .rain(cell):
            return ("cell.rain", [Double(cell.column), Double(cell.row)])
        case let .clearRain(cell):
            return ("cell.clear", [Double(cell.column), Double(cell.row)])
        case .run:
            return ("erosion.run", [])
        }
    }

    /// The host action of `action` (step 0).
    nonisolated static func experienceAction(_ action: ErosionPainterAction) -> ExperienceAction {
        let issued: (control: String, values: [Double]) = control(action)
        return ExperienceAction(control: issued.control, values: issued.values, step: 0)
    }

    /// The host action showing epoch `epoch` (step 0).
    nonisolated static func showAction(_ epoch: Int) -> ExperienceAction {
        ExperienceAction(control: "erosion.show", values: [Double(epoch)], step: 0)
    }

    /// The certified plan of level `number` (the generator's minimal plan): its arrangement actions, the closing run
    /// not included.
    nonisolated static func certifiedPlan(_ number: Int) throws -> [ErosionPainterAction] {
        let actions: [ErosionPainterAction] = try ErosionPainterExperienceCore.generated(number: number)
            .solution.actions
        var plan: [ErosionPainterAction] = []
        for action in actions where action != .run { plan.append(action) }
        return plan
    }

    /// Issues `actions` through the shell, each expected to be accepted; returns how many were.
    @discardableResult
    static func issue(_ shell: Shell, _ actions: [ErosionPainterAction],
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
    static func coreAfter(_ number: Int, _ actions: [ErosionPainterAction]) throws -> ErosionPainterExperienceCore {
        var core: ErosionPainterExperienceCore = try ErosionPainterExperienceCore.opening(number: number)
        for action in actions {
            let result: ActionResult = core.apply(experienceAction(action))
            #expect(result == .accepted, "level \(number) \(action): \(result.code)")
        }
        return core
    }

    /// The set-ups tried before the run in ``failureCase(candidates:)``: none (the opening: an immediate run, which
    /// never wins, since a certified level refuses a winning start), then every proper prefix of the certified plan.
    static func setUps(_ number: Int) throws -> [[ErosionPainterAction]] {
        var result: [[ErosionPainterAction]] = [[]]
        let plan: [ErosionPainterAction] = try certifiedPlan(number)
        var length: Int = 1
        while length < plan.count {
            result.append(Array(plan.prefix(length)))
            length += 1
        }
        return result
    }

    /// The first run over `candidates` (level numbers) after one of ``setUps(_:)`` that fails and whose broken mark has
    /// a point that projects into the level-2 picture clear of every later element; nil when none does.
    static func failureCase(candidates: [Int]) throws -> ErosionPainterFailureCase? {
        for number in candidates {
            for setUp in try setUps(number) {
                var core: ErosionPainterExperienceCore = try ErosionPainterExperienceCore.opening(number: number)
                var accepted: Bool = true
                let actions: [ErosionPainterAction] = setUp + [.run]
                for action in actions where accepted {
                    let result: ActionResult = core.apply(experienceAction(action))
                    if result != .accepted { accepted = false }
                }
                guard accepted, core.play.stage == .failed, let failure = core.play.failure else { continue }
                let snapshot: Snapshot = core.snapshot(time: 0)
                let points: [SIMD2<Double>] = brokenPoints(snapshot)
                guard !points.isEmpty else { continue }
                return ErosionPainterFailureCase(number: number, setUp: setUp, code: failure.code, points: points)
            }
        }
        return nil
    }

    /// The pixels of `candidates` (world) that project into the picture clear of every element after place `rank`.
    static func clearPixels(_ candidates: [SIMD3<Double>], after rank: Int, _ o: ErosionPainterTestLayout,
                            width: Int, height: Int) -> [SIMD2<Double>] {
        var result: [SIMD2<Double>] = []
        for point in candidates {
            guard let p = pixel(point, width: width, height: height), inside(p, width: width, height: height),
                  o.isClear(p, after: rank, clearance: clearance, glow: true) else { continue }
            result.append(p)
        }
        return result
    }

    /// The world points at the middle of a square frame of half `half` around `centre` (the band 0.8 ... 1 of the
    /// half, `ErosionPainterShaders.outlineWidth`): the four corners and the four edge midpoints.
    nonisolated static func framePoints(_ centre: SIMD3<Double>, half: Double) -> [SIMD3<Double>] {
        let reach: Double = half * (1 - ErosionPainterShaders.outlineWidth / 2)
        var points: [SIMD3<Double>] = []
        for (x, y) in [(-1.0, -1.0), (0.0, -1.0), (1.0, -1.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0), (-1.0, 1.0),
                       (-1.0, 0.0)] {
            points.append(centre + SIMD3<Double>(x, y, 0) * reach)
        }
        return points
    }

    /// The world points at the middle of a dashed square frame of half `half` around `centre`: the middle of the
    /// band at the centre of each of its ``frameDashes`` dashes (the angle of dash k is (k + 0.5) / 16 of a turn).
    nonisolated static func dashPoints(_ centre: SIMD3<Double>, half: Double) -> [SIMD3<Double>] {
        let reach: Double = 1 - ErosionPainterShaders.outlineWidth / 2
        var points: [SIMD3<Double>] = []
        for k in 0..<frameDashes {
            let a: Double = 2 * Double.pi * (Double(k) + 0.5) / Double(frameDashes)
            let c: Double = cos(a)
            let s: Double = sin(a)
            let scale: Double = reach / Swift.max(Swift.abs(c), Swift.abs(s))
            points.append(centre + SIMD3<Double>(c * scale * half, s * scale * half, 0))
        }
        return points
    }

    /// The world points of a canyon cell's chevron (quad-local (0, 0.4), (0.3, 0.1) and (-0.3, 0.1): the middle of its
    /// two arms and its tip) for canyon cell `index` of `snapshot`.
    static func chevronPoints(_ index: Int, _ snapshot: Snapshot) -> [SIMD3<Double>] {
        guard snapshot.level.canyon.indices.contains(index) else { return [] }
        let target: ErosionPainterCanyonCell = snapshot.level.canyon[index]
        let s: Double = snapshot.fitScale
        let top: SIMD3<Double> = Geometry.topCentre(target.cell, snapshot)
        let along: SIMD3<Double> = Geometry.planeDirection(target.drain)
        let across: SIMD3<Double> = SIMD3<Double>(along.y, -along.x, 0)
        let lift: SIMD3<Double> = SIMD3<Double>(0, 0, Geometry.chevronLift)
        let centre: SIMD3<Double> = top + along * (Geometry.chevronOffset * s) + lift
        let half: Double = Geometry.chevronHalf * s
        var points: [SIMD3<Double>] = []
        for (u, v) in [(0.0, 0.4), (0.3, 0.1), (-0.3, 0.1)] {
            points.append(centre + across * (u * half) + along * (v * half))
        }
        return points
    }

    /// Up to `limit` points of the broken mark of the failed `snapshot` at the check size and level-2 (no glow and no
    /// weather), each clear of every later element (clarification Q3): on a flood failure points of the broken ring
    /// around the flooded basin pit; on a ridge failure the worn crest's point and points of its broken guard line; on
    /// a drainage failure the first mismatching canyon cell's chevron and the dashes of its outline; on a depth failure
    /// the dashes of the canyon cell's ghost frame. Empty without a marked failure or without a clear point.
    static func brokenPoints(_ snapshot: Snapshot, width: Int = width, height: Int = height,
                             limit: Int = 8) -> [SIMD2<Double>] {
        var result: [SIMD2<Double>] = []
        guard Geometry.marksFailure(snapshot) else { return result }
        let o: ErosionPainterTestLayout = layout(snapshot, tier: 2, width: width, height: height)
        let level: ErosionPainterLevel = snapshot.level
        let s: Double = snapshot.fitScale
        if let cell = Geometry.floodCell(snapshot),
           let rank = o.rank(where: { $0.kind == .pool && $0.cell == cell }) {
            let c: SIMD3<Double> = Geometry.topCentre(cell, snapshot) + SIMD3<Double>(0, 0, Geometry.ringLift)
            let radius: Double = Geometry.floodRing * s * (1 - ErosionPainterShaders.ringHalf)
            var ring: [SIMD3<Double>] = []
            for k in 0..<8 {
                let a: Double = 2 * Double.pi * (Double(k) + 0.5) / 8
                ring.append(c + SIMD3<Double>(cos(a), sin(a), 0) * radius)
            }
            result += clearPixels(ring, after: rank, o, width: width, height: height)
        }
        if let cell = Geometry.ridgeCell(snapshot), let index = level.ridges.firstIndex(where: { $0.cell == cell }),
           let rank = o.rank(where: { $0.kind == .ridge && $0.item == index }) {
            let top: SIMD3<Double> = Geometry.topCentre(cell, snapshot)
            let guardZ: Double = Geometry.topZ(level.ridges[index].guardHeight, floor: level.floor) + Geometry.guardLift
            let marks: [SIMD3<Double>] = [Geometry.ridgePoint(cell, snapshot)]
                + framePoints(SIMD3<Double>(top.x, top.y, guardZ), half: Geometry.guardHalf * s)
            result += clearPixels(marks, after: rank, o, width: width, height: height)
        }
        if let cell = Geometry.drainageCell(snapshot), let index = level.canyon.firstIndex(where: { $0.cell == cell }),
           let rank = o.rank(where: { $0.kind == .canyon && $0.item == index }) {
            let top: SIMD3<Double> = Geometry.topCentre(cell, snapshot) + SIMD3<Double>(0, 0, Geometry.canyonLift)
            let marks: [SIMD3<Double>] = chevronPoints(index, snapshot)
                + dashPoints(top, half: Geometry.canyonHalf * s)
            result += clearPixels(marks, after: rank, o, width: width, height: height)
        }
        if let cell = Geometry.depthCell(snapshot), let index = level.canyon.firstIndex(where: { $0.cell == cell }),
           let rank = o.rank(where: { $0.kind == .canyon && $0.item == index }) {
            let top: SIMD3<Double> = Geometry.topCentre(cell, snapshot)
            let ghostZ: Double = Geometry.topZ(level.canyon[index].targetHeight, floor: level.floor)
                + Geometry.canyonLift
            let marks: [SIMD3<Double>] = dashPoints(SIMD3<Double>(top.x, top.y, ghostZ), half: Geometry.canyonHalf * s)
            result += clearPixels(marks, after: rank, o, width: width, height: height)
        }
        return Array(result.prefix(limit))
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

    /// Whether `c` is magenta, the broken colour (`ErosionPainterPalette.broken`, #FF4FD8) drawn flat, lit or at half
    /// coverage: red and blue each above green by 0.2 (no other colour of the palette is).
    nonisolated static func isBroken(_ c: SIMD3<Double>) -> Bool {
        c.x - c.y >= brokenMargin && c.z - c.y >= brokenMargin
    }

    /// Whether `c` has red above blue by at least 0.08 (the vermilion strata of a top; the amber of a lit actions bar).
    nonisolated static func isWarm(_ c: SIMD3<Double>) -> Bool {
        c.x - c.z >= hueMargin
    }

    /// Whether `c` has green and blue each above red by at least 0.08 (the turquoise water).
    nonisolated static func isTurquoise(_ c: SIMD3<Double>) -> Bool {
        c.y - c.x >= hueMargin && c.z - c.x >= hueMargin
    }

    /// The number of pixels brighter than the sky's low colour by 0.1 in luminance (anything drawn on it).
    static func drawnPixels(_ rgba: [UInt8]) -> Int {
        let floor: Double = luminance(rgb(Palette.skyLow)) + 0.1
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

    /// The camera the scene uses on a `width` x `height` target (independent of the snapshot, the tier and the time).
    static func camera(width: Int, height: Int) -> ErosionPainterCamera {
        Geometry.camera(aspect: Double(width) / Double(Swift.max(height, 1)))
    }

    /// The pixel of world point `point` through `camera` on a `width` x `height` target (nil without a projection).
    static func project(_ point: SIMD3<Double>, _ camera: ErosionPainterCamera, width: Int,
                        height: Int) -> SIMD2<Double>? {
        guard let v = Geometry.project(point, camera: camera) else { return nil }
        return SIMD2<Double>(v.x * Double(width), v.y * Double(height))
    }

    /// The pixel of world point `point` on a `width` x `height` target (origin top left, y down; nil without a
    /// projection or for an empty target).
    static func pixel(_ point: SIMD3<Double>, width: Int = width, height: Int = height) -> SIMD2<Double>? {
        guard width > 0, height > 0 else { return nil }
        return project(point, camera(width: width, height: height), width: width, height: height)
    }

    /// The pixels of the geometry's reference points (`referencePoints`: the grid centre, the highest top, every
    /// outlet, ridge, basin cell and cloud, the largest streak, the ledger margin and the first actions bar; never a
    /// rain streak or a weather particle) in their order (nil without a projection); empty for an empty target.
    static func referencePixels(_ snapshot: Snapshot, width: Int = width, height: Int = height) -> [SIMD2<Double>?] {
        var result: [SIMD2<Double>?] = []
        guard width > 0, height > 0 else { return result }
        let cam: ErosionPainterCamera = camera(width: width, height: height)
        for point in Geometry.referencePoints(snapshot) {
            result.append(project(point.centre, cam, width: width, height: height))
        }
        return result
    }

    /// The number of reference points `snapshot` has: the grid centre, the highest top, its outlets, ridges, basin
    /// cells and rain cells, the largest streak (when a cell streams), the ledger margin and the first actions bar
    /// (with a budget).
    static func referenceCount(_ snapshot: Snapshot) -> Int {
        let level: ErosionPainterLevel = snapshot.level
        var count: Int = 3 + level.outlets.count + level.ridges.count + level.basin.count
        count += Geometry.rainCells(snapshot).count
        if Geometry.largestStreak(snapshot) != nil { count += 1 }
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

    /// Whether `p` lies inside a `width` x `height` picture.
    static func inside(_ p: SIMD2<Double>, width: Int, height: Int) -> Bool {
        p.x >= 0 && p.y >= 0 && p.x < Double(width) && p.y < Double(height)
    }

    // MARK: Bounding points (world)

    /// The corners of a rectangle of half sizes `half` along the unit axes `u` and `v` around `centre`.
    nonisolated static func rectangle(_ centre: SIMD3<Double>, u: SIMD3<Double>, v: SIMD3<Double>,
                                      half: SIMD2<Double>) -> [SIMD3<Double>] {
        let a: SIMD3<Double> = u * half.x
        let b: SIMD3<Double> = v * half.y
        return [centre - a - b, centre + a - b, centre + a + b, centre - a + b]
    }

    /// The corners of a level rectangle of half sizes `half` around `centre` (at `centre.z`).
    nonisolated static func flatRectangle(_ centre: SIMD3<Double>, half: SIMD2<Double>) -> [SIMD3<Double>] {
        rectangle(centre, u: SIMD3<Double>(1, 0, 0), v: SIMD3<Double>(0, 1, 0), half: half)
    }

    /// The corners of a level square of half side `half` around `centre`.
    nonisolated static func square(_ centre: SIMD3<Double>, half: Double) -> [SIMD3<Double>] {
        flatRectangle(centre, half: SIMD2<Double>(half, half))
    }

    /// A polygon holding the level circle of `radius` around `centre`.
    nonisolated static func flatCircle(_ centre: SIMD3<Double>, radius: Double) -> [SIMD3<Double>] {
        let n: Int = circleSamples
        let reach: Double = radius / cos(Double.pi / Double(n))
        var points: [SIMD3<Double>] = []
        for k in 0..<n {
            let a: Double = 2 * Double.pi * Double(k) / Double(n)
            points.append(centre + SIMD3<Double>(cos(a), sin(a), 0) * reach)
        }
        return points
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

    /// The convex hull of the pixels of `points` (world) through `camera` on a `width` x `height` target.
    static func hull(_ points: [SIMD3<Double>], _ camera: ErosionPainterCamera, width: Int,
                     height: Int) -> [SIMD2<Double>] {
        var projected: [SIMD2<Double>] = []
        for point in points {
            if let p = project(point, camera, width: width, height: height) { projected.append(p) }
        }
        return convexHull(projected)
    }

    // MARK: Footprints

    /// The highest z of `cell`'s solid: its shown top and, at a bevelled tier, every rim point around it.
    static func solidTop(_ cell: Cell, _ snapshot: Snapshot, bevelled: Bool) -> Double {
        var z: Double = Geometry.shownZ(cell, snapshot) ?? Geometry.heightBase
        guard bevelled else { return z }
        for dx in -1...1 {
            for dy in -1...1 where dx != 0 || dy != 0 {
                z = Swift.max(z, Geometry.rimZ(cell, dx: dx, dy: dy, snapshot))
            }
        }
        return z
    }

    /// The bounding point groups of the streak half of `source` (a cell index row * W + column) drawn with `cell` at
    /// each of `tiers`: the ribbon's corners at every section and, at level-2 for an incoming half from a higher donor,
    /// the fall strip.
    static func streakGroups(_ cell: Cell, source: Int, _ snapshot: Snapshot,
                             tiers: [ErosionPainterTier]) -> [[SIMD3<Double>]] {
        let width: Int = Swift.max(snapshot.level.width, 1)
        let donor: Cell = Cell(column: source % width, row: source / width)
        let s: Double = snapshot.fitScale
        let half: Double = Geometry.streakWidth(Geometry.flow(donor, snapshot), snapshot) / 2
        let top: SIMD3<Double> = Geometry.topCentre(cell, snapshot)
        let lift: SIMD3<Double> = SIMD3<Double>(0, 0, Geometry.streakLift)
        var groups: [[SIMD3<Double>]] = []
        var direction: ErosionPainterDirection = .north
        if donor == cell {
            guard let out = Geometry.outgoing(cell, snapshot) else { return groups }
            direction = out.direction
        } else {
            for d in ErosionPainterDirection.allCases where cell.moved(d) == donor { direction = d }
        }
        let dir: SIMD3<Double> = Geometry.planeDirection(direction)
        let across: SIMD3<Double> = SIMD3<Double>(-dir.y, dir.x, 0) * half
        let edge: SIMD3<Double> = top + dir * (0.5 * s)
        for tier in tiers {
            var sections: [SIMD3<Double>] = [top + lift]
            if tier.bevelled { sections.append(top + dir * (Geometry.innerHalf * s) + lift) }
            let edgeZ: Double = Geometry.edgeZ(cell, toward: direction, snapshot, tier: tier)
            sections.append(SIMD3<Double>(edge.x, edge.y, edgeZ) + lift)
            var group: [SIMD3<Double>] = []
            for p in sections {
                group.append(p + across)
                group.append(p - across)
            }
            groups.append(group)
            if donor != cell, !tier.bevelled, let high = Geometry.shownZ(donor, snapshot), high > top.z + 1e-12 {
                let foot: SIMD3<Double> = SIMD3<Double>(edge.x, edge.y, top.z) - dir * Geometry.streakLift
                let crown: SIMD3<Double> = SIMD3<Double>(foot.x, foot.y, high)
                groups.append([foot + across, foot - across, crown + across, crown - across])
            }
        }
        return groups
    }

    /// The bounding point groups of the falling rain onto `cell` at each of `tiers`: each streak's quad from the top
    /// to the cloud base, at the geometry's hashed offsets.
    static func rainGroups(_ cell: Cell, _ snapshot: Snapshot, tiers: [ErosionPainterTier]) -> [[SIMD3<Double>]] {
        let s: Double = snapshot.fitScale
        let top: SIMD3<Double> = Geometry.topCentre(cell, snapshot)
        let seed: Int = cell.row * 64 + cell.column
        let foot: Double = top.z + Geometry.streakLift
        var groups: [[SIMD3<Double>]] = []
        guard Geometry.cloudAltitude > foot else { return groups }
        let halfWidth: Double = Swift.max(Geometry.rainHalf * s, 0.001)
        for tier in tiers {
            for k in 0..<Swift.max(tier.rainStreaks, 0) {
                let x: Double = top.x + (2 * Geometry.hash(seed, k) - 1) * Geometry.rainSpread * s
                let y: Double = top.y + (2 * Geometry.hash(k + 31, seed) - 1) * Geometry.rainSpread * s
                groups.append([SIMD3<Double>(x - halfWidth, y, foot), SIMD3<Double>(x + halfWidth, y, foot),
                               SIMD3<Double>(x - halfWidth, y, Geometry.cloudAltitude),
                               SIMD3<Double>(x + halfWidth, y, Geometry.cloudAltitude)])
            }
        }
        return groups
    }

    /// The bounding point groups of `element` of `snapshot` drawn at any of `tiers` (see the file header).
    static func footprintGroups(_ element: Element, _ snapshot: Snapshot,
                                tiers: [ErosionPainterTier]) -> [[SIMD3<Double>]] {
        let c: SIMD3<Double> = element.centre
        let s: Double = snapshot.fitScale
        let level: ErosionPainterLevel = snapshot.level
        var groups: [[SIMD3<Double>]] = []
        switch element.kind {
        case .backdrop, .glow, .skirt, .wall:
            break
        case .bedrock:
            groups.append(box(SIMD3<Double>(Geometry.bedrockLow.x, Geometry.bedrockLow.y, 0),
                              SIMD3<Double>(Geometry.bedrockHigh.x, Geometry.bedrockHigh.y, 0)))
        case .top:
            guard let cell = element.cell else { break }
            var z: Double = 0
            for tier in tiers { z = Swift.max(z, solidTop(cell, snapshot, bevelled: tier.bevelled)) }
            let base: SIMD3<Double> = Geometry.centre(cell, snapshot)
            groups.append(box(base - SIMD3<Double>(0.5 * s, 0.5 * s, 0), base + SIMD3<Double>(0.5 * s, 0.5 * s, z)))
        case .sediment, .basin:
            groups.append(square(c, half: Geometry.innerHalf * s))
        case .canyon:
            guard level.canyon.indices.contains(element.item) else { break }
            let target: ErosionPainterCanyonCell = level.canyon[element.item]
            let top: SIMD3<Double> = Geometry.topCentre(target.cell, snapshot)
            let ghost: Double = Geometry.topZ(target.targetHeight, floor: level.floor) + Geometry.canyonLift
            groups.append(square(top + SIMD3<Double>(0, 0, Geometry.canyonLift), half: Geometry.canyonHalf * s)
                          + square(SIMD3<Double>(top.x, top.y, ghost), half: Geometry.canyonHalf * s))
        case .ridge:
            guard level.ridges.indices.contains(element.item) else { break }
            let ridge: ErosionPainterRidge = level.ridges[element.item]
            let top: SIMD3<Double> = Geometry.topCentre(ridge.cell, snapshot)
            let a: Double = Geometry.ridgeLength * s / 2
            let w: Double = Geometry.ridgeHalfWidth * s
            groups.append(box(top - SIMD3<Double>(a, w, 0), top + SIMD3<Double>(a, w, Geometry.ridgeHeight * s)))
            let guardZ: Double = Geometry.topZ(ridge.guardHeight, floor: level.floor) + Geometry.guardLift
            groups.append(square(SIMD3<Double>(top.x, top.y, guardZ), half: Geometry.guardHalf * s))
        case .streak:
            guard let cell = element.cell else { break }
            groups += streakGroups(cell, source: element.item, snapshot, tiers: tiers)
        case .pool:
            guard let cell = element.cell else { break }
            let top: SIMD3<Double> = Geometry.topCentre(cell, snapshot)
            let half: Double = Geometry.floodCell(snapshot) == cell ? Geometry.floodRing : Geometry.poolRadius
            groups.append(square(top + SIMD3<Double>(0, 0, Geometry.poolLift), half: half * s))
        case .rain:
            guard let cell = element.cell else { break }
            groups += rainGroups(cell, snapshot, tiers: tiers)
        case .outlet:
            guard level.outlets.indices.contains(element.item) else { break }
            let out: SIMD3<Double> = Geometry.planeDirection(Geometry.outletEdge(level.outlets[element.item], snapshot))
            let along: SIMD3<Double> = SIMD3<Double>(-out.y, out.x, 0)
            groups.append(rectangle(c, u: along, v: out,
                                    half: SIMD2<Double>(Geometry.notchHalfAlong * s, Geometry.notchHalfOut * s)))
        case .cloud:
            guard let cell = element.cell else { break }
            let base: SIMD3<Double> = Geometry.cloudCentre(cell, snapshot)
            var domes: [(centre: SIMD3<Double>, radius: Double)] = [(base, Geometry.cloudRadii[0] * s)]
            for k in 0..<Geometry.cloudOffsets.count {
                let o: SIMD2<Double> = Geometry.cloudOffsets[k]
                domes.append((base + SIMD3<Double>(o.x * s, o.y * s, 0), Geometry.cloudRadii[k + 1] * s))
            }
            for dome in domes {
                let r: Double = dome.radius
                groups.append(box(dome.centre - SIMD3<Double>(r, r, 0),
                                  dome.centre + SIMD3<Double>(r, r, Geometry.domeHeight * r)))
            }
            if element.item == 1 {
                let anchor: SIMD3<Double> = base + SIMD3<Double>(0, Geometry.anchorOffset * s, -Geometry.anchorDrop)
                groups.append(flatRectangle(anchor, half: SIMD2<Double>(Geometry.anchorHalf.x * s,
                                                                        Geometry.anchorHalf.y * s)))
            }
        case .weather:
            let reach: Double = Geometry.weatherHalf + ErosionPainterShaders.weatherDrift
            for tier in tiers {
                for particle in Geometry.particles(tier) { groups.append(square(particle.centre, half: reach)) }
            }
        case .gauge:
            let half: Double = Swift.max(Geometry.plateHalf, Geometry.tickHalfHeight)
            groups.append(box(SIMD3<Double>(Geometry.plateLeft, Geometry.gaugeY - half, 0),
                              SIMD3<Double>(Geometry.plateRight, Geometry.gaugeY + half, 0)))
        case .pip:
            let slots: Int = Geometry.pips(snapshot).slots
            groups.append(square(c, half: Swift.min(Geometry.pipHalf, 0.3 * Geometry.pipSlotStep(slots))))
        case .actionsBar:
            groups.append(flatRectangle(c, half: SIMD2<Double>(Geometry.barFill * Geometry.actionsSlot(snapshot) / 2,
                                                               Geometry.actionsHeight / 2)))
        }
        return groups
    }

    /// The projected footprint of `element` of `snapshot` drawn at any of `tiers` (see the file header).
    static func footprint(_ element: Element, _ snapshot: Snapshot, tiers: [ErosionPainterTier],
                          _ cam: ErosionPainterCamera, width: Int, height: Int) -> ErosionPainterTestFootprint {
        var f: ErosionPainterTestFootprint = ErosionPainterTestFootprint()
        for group in footprintGroups(element, snapshot, tiers: tiers) {
            let polygon: [SIMD2<Double>] = hull(group, cam, width: width, height: height)
            if polygon.count >= 3 { f.hulls.append(polygon) }
        }
        return f
    }

    /// The glow's footprint at the richest of `tiers` (the most shells): the outermost shell around every outlet,
    /// the first four pools and, on a won level, every canyon outline.
    static func glowFootprint(_ snapshot: Snapshot, tiers: [ErosionPainterTier], _ cam: ErosionPainterCamera,
                              width: Int, height: Int) -> ErosionPainterTestFootprint {
        var f: ErosionPainterTestFootprint = ErosionPainterTestFootprint()
        var shells: Int = 0
        for tier in tiers { shells = Swift.max(shells, tier.glowShells) }
        guard shells > 0 else { return f }
        let grow: Double = Geometry.glowGrowth * snapshot.fitScale * Double(shells)
        for item in Geometry.glowItems(snapshot) {
            let polygon: [SIMD2<Double>] = hull(flatCircle(item.centre, radius: item.radius + grow), cam,
                                                width: width, height: height)
            if polygon.count >= 3 { f.hulls.append(polygon) }
        }
        return f
    }

    /// The tiers a layout covers: tier `tier` (clamped), or every tier when nil.
    static func tiers(_ tier: Int?) -> [ErosionPainterTier] {
        guard let tier else { return ErosionPainterTier.all }
        return [ErosionPainterTier.of(tier)]
    }

    /// The painter's order of `snapshot` drawn at `tier` (every tier when nil) on a `width` x `height` target with
    /// every element's footprint and the glow's; empty for an empty target.
    static func layout(_ snapshot: Snapshot, tier: Int? = nil, width: Int = width,
                       height: Int = height) -> ErosionPainterTestLayout {
        var result: ErosionPainterTestLayout = ErosionPainterTestLayout()
        guard width > 0, height > 0 else { return result }
        let cam: ErosionPainterCamera = camera(width: width, height: height)
        let drawn: [ErosionPainterTier] = tiers(tier)
        result.order = Geometry.paintOrder(snapshot)
        for element in result.order {
            result.footprints.append(footprint(element, snapshot, tiers: drawn, cam, width: width, height: height))
        }
        result.glow = glowFootprint(snapshot, tiers: drawn, cam, width: width, height: height)
        return result
    }

    /// The backdrop's colour coordinates on a `width` x `height` target; nil for an empty target.
    static func backdrop(width: Int = width, height: Int = height) -> ErosionPainterTestBackdrop? {
        guard width > 0, height > 0 else { return nil }
        return ErosionPainterTestBackdrop(camera: camera(width: width, height: height), width: width, height: height)
    }

    /// The colour the board program gives the dry top of `cell` seen at its centre: violet shadow mixed into vermilion
    /// by its strata share t, lit by the sunset light from straight above (ambient plus diffuse).
    static func dryTopColour(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        let t: Double = Geometry.strata(cell, snapshot)
        let light: SIMD3<Double> = ErosionPainterShaders.lightDirection
        let sun: Double = Swift.max(light.z, 0)
        let diffuse: Double = ErosionPainterShaders.ambient + (1 - ErosionPainterShaders.ambient) * sun
        let base: Vec4 = Geometry.mix(Palette.violetShadow, Palette.vermilion, t)
        return rgb(base) * diffuse
    }

    // MARK: Checks

    /// One point check: `point` (world) of the element at place `rank`, measured when it projects into the picture
    /// clear of every later element (and of the glow when `glow`); `test` decides a pixel and `rule` names it.
    /// Returns whether the point was measured; a miss is added to `misses`.
    static func checkPoint(_ rgba: [UInt8], _ point: SIMD3<Double>, rank: Int?, _ o: ErosionPainterTestLayout,
                           glow: Bool, radius: Double = pointRadius, width: Int, height: Int, name: String,
                           rule: String, misses: inout [String], test: (SIMD3<Double>) -> Bool) -> Bool {
        guard let rank, let p = pixel(point, width: width, height: height), inside(p, width: width, height: height),
              o.isClear(p, after: rank, clearance: Swift.max(clearance, radius + 2), glow: glow) else { return false }
        if !anyPixel(rgba, near: p, radius: radius, width: width, height: height, where: test) {
            let c: SIMD3<Double> = centre(rgba, p, width: width, height: height)
            misses.append(String(format: "%@ (%.1f, %.1f) is (%.3f, %.3f, %.3f), want %@", name, p.x, p.y, c.x, c.y,
                                 c.z, rule))
        }
        return true
    }

    /// The backdrop patch check at view fraction (`fx`, `fy`): nil when the patch is not measured (outside the
    /// picture or near a footprint), else the miss in words or "" when it passed.
    static func patchResult(_ rgba: [UInt8], fx: Double, fy: Double, sky: ErosionPainterTestBackdrop,
                            _ o: ErosionPainterTestLayout, width: Int, height: Int) -> String? {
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

    /// The highest top, outlet and cloud checks of clarification Q5 on `rgba` against `snapshot`, added to `report`.
    static func checkLandmarks(_ rgba: [UInt8], _ snapshot: Snapshot, _ o: ErosionPainterTestLayout,
                               _ sky: ErosionPainterTestBackdrop, fallback: Bool, width: Int, height: Int,
                               into report: inout ErosionPainterCheckReport) {
        let level: ErosionPainterLevel = snapshot.level
        // The highest shown top (the first in row order): the reference point's cell.
        var highest: Cell = Cell(column: 0, row: 0)
        var best: Int = Int.min
        for row in 0..<level.height {
            for column in 0..<level.width {
                let height: Int = snapshot.shownHeight(Cell(column: column, row: row)) ?? Int.min
                if height > best {
                    best = height
                    highest = Cell(column: column, row: row)
                }
            }
        }
        let strata: SIMD3<Double> = rgb(Geometry.mix(Palette.violetShadow, Palette.vermilion,
                                                     Geometry.strata(highest, snapshot)))
        report.highestChecked = checkPoint(
            rgba, Geometry.topCentre(highest, snapshot), rank: o.rank(where: { $0.kind == .top && $0.cell == highest }),
            o, glow: true, width: width, height: height, name: "highest top \(highest.words)",
            rule: fallback ? "its flat strata colour" : "red above blue", misses: &report.misses,
            test: { (c: SIMD3<Double>) -> Bool in
                fallback ? channelDistance(c, strata) <= colourTolerance : isWarm(c)
            })
        for index in level.outlets.indices {
            let point: SIMD3<Double> = Geometry.outletCentre(index, snapshot)
            let floor: Double = pixel(point, width: width, height: height).map { (p: SIMD2<Double>) -> Double in
                luminance(sky.gradient(x: p.x, y: p.y)) + outletMargin
            } ?? outletMargin
            let flat: SIMD3<Double> = rgb(Palette.outlet)
            if checkPoint(rgba, point, rank: o.rank(where: { $0.kind == .outlet && $0.item == index }), o, glow: false,
                          width: width, height: height, name: "outlet \(index)",
                          rule: fallback ? "the flat outlet colour" : String(format: "luminance %.3f", floor),
                          misses: &report.misses, test: { (c: SIMD3<Double>) -> Bool in
                              fallback ? channelDistance(c, flat) <= colourTolerance : luminance(c) >= floor
                          }) {
                report.outletsChecked += 1
            }
        }
        let rain: [(cell: Cell, fixed: Bool)] = Geometry.rainCells(snapshot)
        for reference in Geometry.referencePoints(snapshot) where reference.kind == .cloud {
            guard rain.indices.contains(reference.index) else { continue }
            let cell: Cell = rain[reference.index].cell
            let flat: SIMD3<Double> = rgb(Palette.cloud)
            if checkPoint(rgba, reference.centre, rank: o.rank(where: { $0.kind == .cloud && $0.cell == cell }), o,
                          glow: false, width: width, height: height, name: "cloud \(cell.words)",
                          rule: fallback ? "the flat cloud colour" : "luminance 0.45", misses: &report.misses,
                          test: { (c: SIMD3<Double>) -> Bool in
                              fallback ? channelDistance(c, flat) <= colourTolerance : luminance(c) >= cloudLuminance
                          }) {
                report.cloudsChecked += 1
            }
        }
    }

    /// The streak, ridge and basin checks of clarification Q5 on `rgba` against `snapshot`, added to `report`.
    static func checkWater(_ rgba: [UInt8], _ snapshot: Snapshot, _ o: ErosionPainterTestLayout, fallback: Bool,
                           width: Int, height: Int, into report: inout ErosionPainterCheckReport) {
        let level: ErosionPainterLevel = snapshot.level
        if let streak = Geometry.largestStreak(snapshot),
           let reference = Geometry.referencePoints(snapshot).first(where: { $0.kind == .streak }) {
            let source: Int = streak.cell.row * level.width + streak.cell.column
            let flat: SIMD3<Double> = rgb(Palette.water)
            report.streakChecked = checkPoint(
                rgba, reference.centre,
                rank: o.rank(where: { $0.kind == .streak && $0.cell == streak.cell && $0.item == source }), o,
                glow: true, width: width, height: height, name: "streak \(streak.cell.words)",
                rule: fallback ? "the flat water colour" : "turquoise", misses: &report.misses,
                test: { (c: SIMD3<Double>) -> Bool in
                    fallback ? channelDistance(c, flat) <= colourTolerance : isTurquoise(c)
                })
        }
        for (index, ridge) in level.ridges.enumerated() {
            let broken: Bool = Geometry.ridgeCell(snapshot) == ridge.cell
            // A wet top's gloss can match the crest's luminance, and a broken crest is the failure test's.
            guard fallback || (!broken && Geometry.flow(ridge.cell, snapshot) == 0) else { continue }
            let terrain: Double = luminance(dryTopColour(ridge.cell, snapshot))
            let flat: SIMD3<Double> = rgb(broken ? Palette.broken : Palette.ridge)
            if checkPoint(rgba, Geometry.ridgePoint(ridge.cell, snapshot),
                          rank: o.rank(where: { $0.kind == .ridge && $0.item == index }), o, glow: true,
                          width: width, height: height, name: "ridge \(ridge.cell.words)",
                          rule: fallback ? "its flat colour" : String(format: "0.1 from %.3f", terrain),
                          misses: &report.misses, test: { (c: SIMD3<Double>) -> Bool in
                              fallback ? channelDistance(c, flat) <= colourTolerance
                                  : Swift.abs(luminance(c) - terrain) >= ridgeDifference
                          }) {
                report.ridgesChecked += 1
            }
        }
        for cell in level.basin {
            let terrain: Double = luminance(dryTopColour(cell, snapshot))
            let flat: SIMD3<Double> = rgb(Palette.basin)
            let point: SIMD3<Double> = Geometry.topCentre(cell, snapshot) + SIMD3<Double>(0, 0, Geometry.basinLift)
            if checkPoint(rgba, point, rank: o.rank(where: { $0.kind == .basin && $0.cell == cell }), o, glow: true,
                          radius: basinRadius, width: width, height: height, name: "basin \(cell.words)",
                          rule: fallback ? "the flat basin colour" : String(format: "0.05 from %.3f", terrain),
                          misses: &report.misses, test: { (c: SIMD3<Double>) -> Bool in
                              fallback ? channelDistance(c, flat) <= colourTolerance
                                  : Swift.abs(luminance(c) - terrain) >= basinDifference
                          }) {
                report.basinsChecked += 1
            }
        }
    }

    /// The actions bar and ledger margin checks of clarification Q5 on `rgba` against `snapshot`, added to `report`.
    static func checkCues(_ rgba: [UInt8], _ snapshot: Snapshot, _ o: ErosionPainterTestLayout,
                          _ sky: ErosionPainterTestBackdrop, fallback: Bool, width: Int, height: Int,
                          into report: inout ErosionPainterCheckReport) {
        if Geometry.litActions(snapshot) > 0 {
            let flat: SIMD3<Double> = rgb(Palette.actionsLit)
            report.barChecked = checkPoint(
                rgba, Geometry.actionsBar(0, snapshot), rank: o.rank(where: { $0.kind == .actionsBar && $0.item == 0 }),
                o, glow: true, width: width, height: height, name: "actions bar 0",
                rule: fallback ? "the flat lit colour" : "red above blue", misses: &report.misses,
                test: { (c: SIMD3<Double>) -> Bool in
                    fallback ? channelDistance(c, flat) <= colourTolerance : isWarm(c)
                })
        }
        let point: SIMD3<Double> = Geometry.ledgerMargin
        let back: Double = pixel(point, width: width, height: height).map { (p: SIMD2<Double>) -> Double in
            luminance(sky.gradient(x: p.x, y: p.y))
        } ?? 0
        let flat: SIMD3<Double> = rgb(Palette.gaugePlate)
        report.marginChecked = checkPoint(
            rgba, point, rank: o.rank(where: { $0.kind == .gauge }), o, glow: true, width: width, height: height,
            name: "ledger margin", rule: fallback ? "the flat plate colour" : String(format: "0.03 from %.3f", back),
            misses: &report.misses, test: { (c: SIMD3<Double>) -> Bool in
                fallback ? channelDistance(c, flat) <= colourTolerance
                    : Swift.abs(luminance(c) - back) >= marginDifference
            })
    }

    /// The point checks of clarification Q5 (see the file header) on `rgba` against `snapshot` drawn at `tier`
    /// (`fallback`: the unlit flat colours).
    static func pointReport(_ rgba: [UInt8], snapshot: Snapshot, tier: Int?, fallback: Bool = false,
                            width: Int = width, height: Int = height) -> ErosionPainterCheckReport {
        var report: ErosionPainterCheckReport = ErosionPainterCheckReport()
        let o: ErosionPainterTestLayout = layout(snapshot, tier: tier, width: width, height: height)
        guard let sky = backdrop(width: width, height: height) else {
            report.misses.append("an empty target")
            return report
        }
        checkLandmarks(rgba, snapshot, o, sky, fallback: fallback, width: width, height: height, into: &report)
        checkWater(rgba, snapshot, o, fallback: fallback, width: width, height: height, into: &report)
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
    /// tier; `fallback`: the unlit flat colours), recording an issue per failure, and returns the report. A terrain
    /// point must be measured, as must the ledger margin and (when lit) the first actions bar; a picture of at least
    /// 256 x 256 must measure both lower corner patches.
    @discardableResult
    static func checkFrame(_ rgba: [UInt8], snapshot: Snapshot, tier: Int?, fallback: Bool = false,
                           width: Int = width, height: Int = height, _ what: String,
                           sourceLocation: SourceLocation = #_sourceLocation) -> ErosionPainterCheckReport {
        #expect(rgba.count == width * height * 4, "\(what): picture size", sourceLocation: sourceLocation)
        guard rgba.count == width * height * 4 else { return ErosionPainterCheckReport() }
        let report: ErosionPainterCheckReport = pointReport(rgba, snapshot: snapshot, tier: tier, fallback: fallback,
                                                            width: width, height: height)
        #expect(report.terrainChecked >= 1, "\(what): no terrain point was clear", sourceLocation: sourceLocation)
        #expect(report.marginChecked, "\(what): the ledger margin was not clear", sourceLocation: sourceLocation)
        if Geometry.litActions(snapshot) > 0 {
            #expect(report.barChecked, "\(what): the first actions bar was not clear", sourceLocation: sourceLocation)
        }
        if width >= 256 && height >= 256 {
            #expect(report.patchesChecked == 2, "\(what): lower corner patches \(report.patchesChecked)",
                    sourceLocation: sourceLocation)
        }
        let shown: [String] = Array(report.misses.prefix(8))
        #expect(report.misses.isEmpty, "\(what): \(shown)", sourceLocation: sourceLocation)
        print("erosion-painter \(what): highest \(report.highestChecked); outlets \(report.outletsChecked) of "
              + "\(snapshot.level.outlets.count); clouds \(report.cloudsChecked); streak \(report.streakChecked); "
              + "ridges \(report.ridgesChecked) of \(snapshot.level.ridges.count); basins \(report.basinsChecked) of "
              + "\(snapshot.level.basin.count); bar \(report.barChecked); margin \(report.marginChecked); patches "
              + "\(report.patchesChecked)")
        return report
    }
}
#endif
