// MoireObservatoryLookTests — feature R03-G22-05 T-R03G2205-004, 011, 015, 019, 023 and 027 (agent B)
// (FR-R03G2205-001 … 011; SC-R03G2205-001 … 005 and 008; contracts/look.md §Host tests, data-model.md, spec §Star
// visibility rule and §Counterexamples 1 … 3). Host tests of the CPU side of the lit look:
// - table: encoding, the four tiers, the 22 refusals, governor, play untouched;
// - variety, lengths and the codes of every vertex against the shapes of `MoireSceneModel`;
// - visibility: the spec's rule on a depth-tested footprint with the lattices blended over it, for every witness
//   setting with a star, on tiers 0 and 3 in both contrast modes; light per class;
// - moiré: weight 1 exactly at the stars, low elsewhere;
// - lines: steady light, widths at three picture sizes, the vertex rules against their rule written again;
// - tooth and change: mirrored bits, waiting stars, parallel gratings.
//
// Expected numbers are the g2205 model's (`.autonomy/private/lead-scripts/g2205`) or literals of the documents, never
// the Swift output. `MoireLookMeasure` holds the measurements that `MoireObservatoryLookProbeTests` prints as well; it
// judges nothing. Each sweep and each scene is made once per process by the first test that needs it, on at most eight
// cores, so the time of a single test depends on the order. Most of it is the mesh check of the scene compiler.
//
// Readings of the documents, stated so that nobody has to guess them:
// - The model counts widened bars with g on their front plane, 0.02 before the middle plane that the vertex rule uses,
//   so `MoireLookMeasure.bars` does the same (on the middle plane 762 instead of 761 are widened at 256 pixels).
// - The model takes the pixel size of a star at its cap's middle, contract and shader at each vertex's own height.
//   `starProblems` follows the contract; the least figures of the visibility rule are the model's and are compared
//   within 0.002, which covers that difference.
// - The lattices blended by the visibility rule are the rule written again here (`MoireLatticeRule`), not the meshes.
//
// Pin (tasks.md §RECORD rule): `pinnedLookDigest` is "RECORD" until two agreeing host runs have printed the digest;
// while it is, `MoireObservatoryLookPinTests` fails.
//
// Explicit types, plain loops, no random source, no clock, no rendering.
import Dispatch
import Foundation
import MoireObservatoryCore
import Testing
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
@testable import MoireObservatoryScene

// MARK: - Shared measurements

/// One star of one drawn setting: what the visibility rule says about its cap.
struct MoireStarSight: Sendable {
    /// `star`, `stray` or `fault`.
    let surface: MoireSurface
    /// The front pixels of the cap.
    let pixels: Int
    /// (L1 + 0.05) ÷ (L2 + 0.05): the cap's mean against the brightest pixel within 3 pixels; caps, rods and the
    /// backdrop left out. 21 when nothing else is there.
    let contrast: Double
    /// The same against the brightest rod pixel; nil without a rod within 3 pixels.
    let rod: Double?
}

/// One drawn setting in one contrast mode.
struct MoireSceneSight: Sendable {
    /// The level id.
    let id: String
    /// The witness step, 0 the start.
    let step: Int
    /// The quality tier.
    let tier: Int
    /// Whether the values for increased contrast were used.
    let high: Bool
    /// The stars in row-major order.
    let stars: [MoireStarSight]
    /// The connected groups of pixels of luminance 0.30 or more, rods left out.
    let groups: Int
    /// The stars that glow: all but the forbidden ones.
    let glowing: Int
    /// The least distance between the drawn outlines of two caps in world units; infinity for a single cap.
    let gap: Double
}

/// What the lattices do at one place, written again from the rule text (spec Q1): the reference of the gratings.
///
/// Range: a layer of a compiled setting. Cost: O(bars) to make, O(1) per place. Deterministic.
struct MoireLatticeRule {
    /// The normal (a, b) and its length.
    let a: Double, b: Double, length: Double
    /// The middle of the sky's box: (W − 1) ÷ 2, (H − 1) ÷ 2.
    let middle: Vec2
    /// The front plane of the bars.
    let z: Double
    /// Per value of a x + b y with a bar: where it begins and ends along (−b, a) ÷ length.
    let bars: [Int: ClosedRange<Double>]
    /// The points with a ball.
    let lit: Set<MoirePoint>

    /// The rule of layer `k` of `level` at `setting`.
    init(_ level: MoireObservatoryLevel, _ setting: MoireSetting, _ k: Int, _ truth: MoireSceneTruth) {
        let normal: (a: Int, b: Int) = MoireSceneModel.normals[setting.rotations[k]]
        a = Double(normal.a)
        b = Double(normal.b)
        length = (a * a + b * b).squareRoot()
        middle = Vec2(Double(level.width - 1) / 2, Double(level.height - 1) / 2)
        z = MoireSceneModel.plane(k) + 0.02
        var spans: [Int: ClosedRange<Double>] = [:]
        for line in truth.lines[k] {
            var ends: [Double] = []
            for p in [line.first, line.last] {
                ends.append((a * (Double(p.y) - middle.y) - b * (Double(p.x) - middle.x)) / length)
            }
            spans[line.value] = (min(ends[0], ends[1]) - 0.35)...(max(ends[0], ends[1]) + 0.35)
        }
        bars = spans
        lit = Set(truth.lit[k])
    }

    /// The opacities of the bar and the ball at (x, y) of the front plane, where a pixel spans `g` world units.
    func opacities(x: Double, y: Double, g: Double) -> (bar: Double, ball: Double) {
        let value: Double = a * (x + middle.x) + b * (y + middle.y)
        var bar: Double = 0
        for i in [Int(value.rounded(.down)), Int(value.rounded(.down)) + 1] {
            guard let span = bars[i], span.contains((a * y - b * x) / length) else { continue }
            let width: Double = max(0.09, min(0.30, 1.25 * g))
            let edge: Double = min(max(0.5 + (width / 2 - abs(value - Double(i)) / length) / g, 0), 1)
            bar = max(bar, 0.85 * edge * min(max(0.09 / (1.25 * g), 0.6), 1))
        }
        let px: Double = (x + middle.x + 0.5).rounded(.down)
        let py: Double = (y + middle.y + 0.5).rounded(.down)
        guard lit.contains(MoirePoint(x: Int(px), y: Int(py))) else { return (bar, 0) }
        let dx: Double = x + middle.x - px
        let dy: Double = y + middle.y - py
        let radius: Double = max(0.07, min(0.15, 0.9 * g))
        return (bar, 0.85 * min(max(0.5 + (radius - (dx * dx + dy * dy).squareRoot()) / g, 0), 1))
    }
}

/// The light of one opaque sample and of the lattices in front of it, for one scene, tier and contrast mode.
///
/// Range: a snapshot of its level. Cost: O(layers) per pixel. Deterministic: the breath and the shine are arguments.
struct MoireSceneLight {
    typealias RGB = SIMD3<Double>
    /// The level.
    let level: MoireObservatoryLevel
    /// The drawn setting.
    let setting: MoireSetting
    /// The look.
    let look: MoireLook
    /// The values of the contrast mode.
    let levels: MoireLevels
    /// The level's variety.
    let variety: MoireVariety
    /// The four layer colours and the star light, linear.
    let colours: [RGB]
    /// The view.
    let view: MoireView
    /// The lattices from layer 0 on.
    let lattices: [MoireLatticeRule]
    /// The breath of the stars.
    let breath: Double

    /// The light of `entry` at `setting`.
    init(_ entry: MoireObservatoryCurriculumEntry, _ setting: MoireSetting, _ truth: MoireSceneTruth,
         look: MoireLook, high: Bool, view: MoireView, breath: Double) {
        self.level = entry.level
        self.setting = setting
        self.look = look
        self.levels = look.levels(increasedContrast: high)
        self.variety = MoireVariety(entry: entry)
        self.colours = look.colours(MoirePalette(name: entry.palette))
        self.view = view
        self.breath = breath
        var rules: [MoireLatticeRule] = []
        for k in 0..<entry.level.layerCount { rules.append(MoireLatticeRule(entry.level, setting, k, truth)) }
        self.lattices = rules
    }

    /// The linear light of an opaque sample before the lattices; `fringed` false leaves the moiré out.
    func opaque(_ sample: MoireFootprint.Sample, _ shape: MoireFootprint.Shape, fringed: Bool) -> RGB {
        let eye: Vec3 = view.camera.eye
        let away: Vec3 = eye - sample.position
        var inputs: MoireShadeInputs = MoireShadeInputs(
            normal: RGB(sample.normal.x, sample.normal.y, sample.normal.z), toViewer: RGB(away.x, away.y, away.z),
            light: look.light)
        inputs.colour = colours[min(shape.state.index, 3)]
        inputs.firstColour = colours[0]
        inputs.starLight = colours[4]
        inputs.breath = breath
        inputs.postShare = Double(shape.code) / Double(level.layerCount)
        if fringed, shape.surface == .sky, sample.position.z > -1e-6, sample.normal.normalized.z > 0.5 {
            let x: Double = sample.position.x + Double(level.width - 1) / 2
            let y: Double = sample.position.y + Double(level.height - 1) / 2
            let weight: Double = MoireShading.fringe(level: level, setting: setting, x: x, y: y, look: look)
            inputs.fringe = weight * levels.fringeLevel * variety.fringeGlow
        }
        return MoireShading.colour(shape.surface, inputs: inputs, look: look, levels: levels)
    }

    /// The luminance of the finished pixel: `sample` encoded, the lattices in front of it blended over it far to near
    /// at shine 1, then decoded.
    func finished(_ sample: MoireFootprint.Sample, _ shape: MoireFootprint.Shape) -> Double {
        var value: RGB = MoireShading.encoded(opaque(sample, shape, fringed: true))
        let eye: Vec3 = view.camera.eye
        let away: Vec3 = sample.position - eye
        for (k, lattice) in lattices.enumerated() where lattice.z > sample.position.z {
            let at: Vec3 = eye + away * ((lattice.z - eye.z) / away.z)
            if abs(at.x) > lattice.middle.x + 1.2 || abs(at.y) > lattice.middle.y + 1.2 { continue }
            let g: Double = view.unitsPerPixel(at: at, nx: lattice.a / lattice.length, ny: lattice.b / lattice.length)
            let over: (bar: Double, ball: Double) = lattice.opacities(x: at.x, y: at.y, g: g)
            var inputs: MoireShadeInputs = MoireShadeInputs()
            inputs.colour = colours[k]
            if over.bar > 0 {
                let bar: RGB = MoireShading.colour(.bar, inputs: inputs, look: look, levels: levels)
                value = MoireShading.encoded(bar) * over.bar + value * (1 - over.bar)
            }
            if over.ball > 0 {
                let ball: RGB = MoireShading.colour(.ball, inputs: inputs, look: look, levels: levels)
                value = MoireShading.encoded(ball) * over.ball + value * (1 - over.ball)
            }
        }
        return LitShading.luminance(MoireObservatoryLookTests.linear(value))
    }
}

/// Work on several cores. Debug code shares the runtime's generic metadata, and beyond a few workers they mostly wait
/// for each other, so this uses at most eight.
enum MoireParallel {
    /// Held by the sweep that is running: tests run side by side, their sweeps one after the other.
    private static let gate: NSLock = NSLock()

    /// Calls `body` once for every index below `count`. A body must not start another sweep.
    static func run(_ count: Int, _ body: @Sendable (Int) -> Void) {
        let workers: Int = min(count, 8)
        guard workers > 0 else { return }
        gate.lock()
        defer { gate.unlock() }
        DispatchQueue.concurrentPerform(iterations: workers) { (worker: Int) in
            var index: Int = worker
            while index < count {
                body(index)
                index += workers
            }
        }
    }
}

/// The compiled scenes of the curriculum, each made once per process: compiling and checking the meshes is the largest
/// part of the work of these tests, and most sweeps need the same scenes.
///
/// Range: settings of the 100 levels. Cost: one compilation per level, setting and tier. Deterministic; the lock of a
/// level guards its cache, so any thread may ask.
final class MoireSceneStore: @unchecked Sendable {
    /// One store per level, in catalog order.
    static let levels: [MoireSceneStore] = MoireObservatorySceneFixtures.entries.map { MoireSceneStore($0.level) }

    private let lock: NSLock = NSLock()
    private let cache: MoireSceneCache
    private var scenes: [String: MoireSceneSnapshot] = [:]

    private init(_ level: MoireObservatoryLevel) { cache = MoireSceneCache(level: level) }

    /// The scene of `setting` on `tier`; nil when the compiler refuses it.
    func scene(_ setting: MoireSetting, tier: Int) -> MoireSceneSnapshot? {
        let key: String = "\(tier) \(setting.rotations) \(setting.offsets)"
        lock.lock()
        defer { lock.unlock() }
        if let known = scenes[key] { return known }
        let made: MoireSceneSnapshot? = try? cache.snapshot(setting, tier: tier)
        scenes[key] = made
        return made
    }
}

/// The measurements that the look tests judge and the probe prints. Each is made once per process, on several cores,
/// and knows no expected number.
enum MoireLookMeasure {
    typealias Level = MoireObservatoryLevel
    typealias Entry = MoireObservatoryCurriculumEntry
    typealias Fixtures = MoireObservatorySceneFixtures
    typealias Model = MoireSceneModel

    /// The look of `tier`; the standard table has all four.
    static func look(_ tier: Int) -> MoireLook { MoireLookTable.standard.looks[tier] }

    /// The 100 targets on tier 3, in catalog order.
    static let targets: [MoireSceneSnapshot] = buildTargets()

    /// See ``targets``.
    static func buildTargets() -> [MoireSceneSnapshot] {
        let entries: [Entry] = Fixtures.entries
        let box: MoireIndexBox<MoireSceneSnapshot> = MoireIndexBox(count: entries.count)
        MoireParallel.run(entries.count) { (index: Int) in
            let entry: Entry = entries[index]
            if let scene = MoireSceneStore.levels[index].scene(entry.target, tier: 3) { box.set(index, scene) }
        }
        return box.all()
    }

    // MARK: Visibility

    /// Every witness setting with a star on tiers 0 and 3 in both contrast modes, at 256 × 256, shine 1 and the
    /// lowest breath.
    static let sights: [MoireSceneSight] = buildSights()

    /// See ``sights``.
    static func buildSights() -> [MoireSceneSight] {
        let entries: [Entry] = Fixtures.entries
        let witnesses: [[MoireSetting]] = Fixtures.witnesses
        let box: MoireIndexBox<[MoireSceneSight]> = MoireIndexBox(count: 2 * entries.count)
        MoireParallel.run(2 * entries.count) { (index: Int) in
            let tier: Int = index < entries.count ? 0 : 3
            let entry: Entry = entries[index % entries.count]
            var rows: [MoireSceneSight] = []
            for (step, setting) in witnesses[index % entries.count].enumerated() {
                rows += sight(entry, setting, step: step, tier: tier, look: look(tier),
                              store: MoireSceneStore.levels[index % entries.count])
            }
            box.set(index, rows)
        }
        return box.all().flatMap { $0 }
    }

    /// One setting in both contrast modes; empty without a star or after an error (the counts of the tests show it).
    static func sight(_ entry: Entry, _ setting: MoireSetting, step: Int, tier: Int, look: MoireLook,
                      store: MoireSceneStore) -> [MoireSceneSight] {
        let level: Level = entry.level
        let truth: MoireSceneTruth = Model.truth(level, setting)
        guard !truth.stars.isEmpty, let scene = store.scene(setting, tier: tier) else { return [] }
        let view: MoireView = MoireView(snapshot: scene, width: 256, height: 256)
        let lens: MoireFootprintLens = MoireFootprintLens(view: view)
        let z: Double = Model.plane(level.layerCount - 1) + 0.28
        var boxes: [(x: ClosedRange<Int>, y: ClosedRange<Int>)] = []
        for p in truth.stars {
            let low: Vec3 = Model.place(level, p, z: z - 0.13)
            let high: Vec3 = Model.place(level, p, z: z + 0.13)
            guard let seen = lens.bounds(low, high, margin: 0.40) else { return [] }
            boxes.append((x: (Int(seen.low.x) - 4)...(Int(seen.high.x) + 4),
                          y: (Int(seen.low.y) - 4)...(Int(seen.high.y) + 4)))
        }
        guard let print = try? MoireFootprint(snapshot: scene, level: level, look: look, view: view,
                                              boxes: boxes) else {
            return []
        }
        let gap: Double = capGap(level, truth, view: view, look: look)
        var rows: [MoireSceneSight] = []
        for high in [false, true] {
            let light: MoireSceneLight = MoireSceneLight(entry, setting, truth, look: look, high: high, view: view,
                                                         breath: 0.95)
            rows.append(judge(print, boxes, light, truth, id: level.id, step: step, tier: tier, high: high, gap: gap))
        }
        return rows
    }

    /// The least distance between the drawn outlines of two caps, by `MoireShading.capRadius` at their centres.
    static func capGap(_ level: Level, _ truth: MoireSceneTruth, view: MoireView, look: MoireLook) -> Double {
        let z: Double = Model.plane(level.layerCount - 1) + 0.28
        var radii: [Double] = []
        for p in truth.stars {
            let pixel: Double = view.pixel(at: Model.place(level, p, z: z))
            radii.append(MoireShading.capRadius(cap(level, p), unitsPerPixel: pixel, shortSide: view.shortSide,
                                                look: look))
        }
        var least: Double = .infinity
        for (i, p) in truth.stars.enumerated() {
            for (j, q) in truth.stars.enumerated() where j > i {
                let dx: Double = Double(p.x - q.x)
                let dy: Double = Double(p.y - q.y)
                least = min(least, (dx * dx + dy * dy).squareRoot() - radii[i] - radii[j])
            }
        }
        return least
    }

    /// The class of the cap at `p`.
    static func cap(_ level: Level, _ p: MoirePoint) -> MoireSurface {
        switch Model.starClass(level, p) {
        case "t": return .star
        case "f": return .fault
        default: return .stray
        }
    }

    /// The visibility rule of the spec on one footprint.
    static func judge(_ print: MoireFootprint, _ boxes: [(x: ClosedRange<Int>, y: ClosedRange<Int>)],
                      _ light: MoireSceneLight, _ truth: MoireSceneTruth, id: String, step: Int, tier: Int,
                      high: Bool, gap: Double) -> MoireSceneSight {
        let caps: Set<MoireSurface> = [.star, .stray, .fault]
        let width: Int = print.width
        var lums: [Double] = [Double](repeating: 0, count: print.samples.count)
        var own: [[Int]] = [[Int]](repeating: [], count: truth.stars.count)
        var bright: Set<Int> = []
        // Per pixel the last star that counted it, from 1; −1 for a pixel that is lit.
        var seen: [Int] = [Int](repeating: 0, count: print.samples.count)
        for box in boxes {
            for y in max(0, box.y.lowerBound)...min(print.height - 1, box.y.upperBound) {
                for x in max(0, box.x.lowerBound)...min(width - 1, box.x.upperBound) where seen[y * width + x] == 0 {
                    let pixel: Int = y * width + x
                    seen[pixel] = -1
                    let sample: MoireFootprint.Sample = print.samples[pixel]
                    guard sample.shape >= 0 else { continue }
                    let shape: MoireFootprint.Shape = print.shapes[sample.shape]
                    let lum: Double = light.finished(sample, shape)
                    lums[pixel] = lum
                    if caps.contains(shape.surface) { own[shape.number / 2].append(pixel) }
                    if lum >= 0.30 && shape.surface != .rod { bright.insert(pixel) }
                }
            }
        }
        var stars: [MoireStarSight] = []
        for (index, p) in truth.stars.enumerated() {
            var sum: Double = 0
            var near: [Int] = []
            for pixel in own[index] {
                sum += lums[pixel]
                let x: Int = pixel % width
                let y: Int = pixel / width
                for v in max(0, y - 3)...min(print.height - 1, y + 3) {
                    for u in max(0, x - 3)...min(width - 1, x + 3) where seen[v * width + u] != index + 1 {
                        seen[v * width + u] = index + 1
                        near.append(v * width + u)
                    }
                }
            }
            var other: Double = 0
            var rod: Double = 0
            for pixel in near where print.samples[pixel].shape >= 0 {
                let surface: MoireSurface = print.shapes[print.samples[pixel].shape].surface
                if surface == .rod {
                    rod = max(rod, lums[pixel])
                } else if !caps.contains(surface) {
                    other = max(other, lums[pixel])
                }
            }
            let mean: Double = own[index].isEmpty ? 0 : sum / Double(own[index].count)
            stars.append(MoireStarSight(surface: cap(light.level, p), pixels: own[index].count,
                                        contrast: (mean + 0.05) / (other + 0.05),
                                        rod: rod > 0 ? (mean + 0.05) / (rod + 0.05) : nil))
        }
        let glowing: Int = stars.filter { $0.surface != .fault }.count
        return MoireSceneSight(id: id, step: step, tier: tier, high: high, stars: stars,
                               groups: groups(bright, width: width), glowing: glowing, gap: gap)
    }

    /// The connected groups of `pixels` over the 8 neighbours. Cost: O(pixels).
    static func groups(_ pixels: Set<Int>, width: Int) -> Int {
        var open: Set<Int> = pixels
        var count: Int = 0
        while let first = open.popFirst() {
            count += 1
            var stack: [Int] = [first]
            while let pixel = stack.popLast() {
                for step in [-width - 1, -width, -width + 1, -1, 1, width - 1, width, width + 1]
                where open.remove(pixel + step) != nil {
                    stack.append(pixel + step)
                }
            }
        }
        return count
    }

    /// The least pixels and the least contrast of the caps of `surface` in `rows`, and how many there are.
    static func least(_ rows: [MoireSceneSight], _ surface: MoireSurface)
        -> (count: Int, pixels: Int, contrast: Double, rods: Int, rod: Double) {
        var result: (count: Int, pixels: Int, contrast: Double, rods: Int, rod: Double) = (0, .max, .infinity, 0,
                                                                                          .infinity)
        for row in rows {
            for star in row.stars where star.surface == surface {
                result.count += 1
                result.pixels = min(result.pixels, star.pixels)
                result.contrast = min(result.contrast, star.contrast)
                if let rod = star.rod {
                    result.rods += 1
                    result.rod = min(result.rod, rod)
                }
            }
        }
        return result
    }

    // MARK: Lines

    /// The bars of the 100 targets at one picture size.
    struct Bars: Sendable {
        /// The bars.
        var count: Int = 0
        /// How many are drawn wider than 0.09.
        var widened: Int = 0
        /// How many stop at the limit 0.30.
        var limited: Int = 0
        /// The least opacity in the middle of a bar.
        var opacity: Double = .infinity
        /// The largest half strip, (width + g) ÷ 2.
        var strip: Double = 0
        /// The largest width of a bar that is not widened, minus 0.09.
        var excess: Double = 0
    }

    /// Bars at `width` × `height`: g in the middle of each bar on its front plane, as the model takes it.
    static func bars(width: Int, height: Int) -> Bars {
        let look: MoireLook = look(0)
        let rule: MoireLineRule = MoireLineRule(pixels: look.linePixels, limit: look.lineLimit,
                                                fadeFloor: look.fadeFloor)
        var result: Bars = Bars()
        for (index, scene) in targets.enumerated() {
            let entry: Entry = Fixtures.entries[index]
            let view: MoireView = MoireView(snapshot: scene, width: width, height: height)
            let truth: MoireSceneTruth = Model.truth(entry.level, entry.target)
            for k in 0..<entry.level.layerCount {
                let normal: (a: Int, b: Int) = Model.normals[entry.target.rotations[k]]
                let length: Double = Double(normal.a * normal.a + normal.b * normal.b).squareRoot()
                for line in truth.lines[k] {
                    let first: Vec3 = Model.place(entry.level, line.first, z: Model.plane(k) + 0.02)
                    let last: Vec3 = Model.place(entry.level, line.last, z: Model.plane(k) + 0.02)
                    let g: Double = view.unitsPerPixel(at: (first + last) * 0.5, nx: Double(normal.a) / length,
                                                       ny: Double(normal.b) / length)
                    let drawn: Double = rule.width(world: 0.09, unitsPerPixel: g)
                    let fade: Double = rule.fade(world: 0.09, unitsPerPixel: g)
                    let edge: Double = MoireLineRule.edge(width: drawn, distance: 0, unitsPerPixel: g)
                    result.count += 1
                    if 1.25 * g > 0.09 {
                        result.widened += drawn > 0.09 ? 1 : 0
                    } else {
                        result.excess = max(result.excess, abs(drawn - 0.09))
                    }
                    result.limited += 1.25 * g > 0.30 && drawn == 0.30 ? 1 : 0
                    result.opacity = min(result.opacity, look.barAlpha * fade * edge)
                    result.strip = max(result.strip, (drawn + g) / 2)
                }
            }
        }
        return result
    }

    // MARK: Fringe

    /// The fringe weight over the 200 start and target scenes.
    struct Fringe: Sendable {
        /// The stars.
        var stars: Int = 0
        /// The whole points of weight 1 within 1e-9, the ring one step outside the sky included.
        var ones: Int = 0
        /// The whole points where weight 1 and star disagree.
        var wrong: Int = 0
        /// The points of the outer ring where the plain product is 1.
        var ring: Int = 0
        /// The scenes without a star.
        var dark: Int = 0
        /// The largest weight at a grid place whose nearest whole points are no stars.
        var other: Double = 0
        /// The largest weight at a crossing of lines that is no sky point.
        var crossing: Double = 0
        /// The scenes with such a crossing, starts and targets.
        var starts: Int = 0
        var targets: Int = 0
        /// The grid places beyond the sky's cells with a weight other than 0.
        var beyond: Int = 0
        /// The least and largest weight anywhere.
        var low: Double = 0
        var high: Double = 0
    }

    /// See ``Fringe``; the grid has 16 places per unit.
    static let fringe: Fringe = buildFringe()

    /// See ``fringe``.
    static func buildFringe() -> Fringe {
        let entries: [Entry] = Fixtures.entries
        let box: MoireIndexBox<Fringe> = MoireIndexBox(count: 2 * entries.count)
        MoireParallel.run(2 * entries.count) { (index: Int) in
            let entry: Entry = entries[index % entries.count]
            let isTarget: Bool = index >= entries.count
            box.set(index, fringe(entry.level, isTarget ? entry.target : entry.level.startSetting, isTarget))
        }
        var total: Fringe = Fringe()
        for row in box.all() {
            total.stars += row.stars
            total.ones += row.ones
            total.wrong += row.wrong
            total.ring += row.ring
            total.dark += row.dark
            total.other = max(total.other, row.other)
            total.crossing = max(total.crossing, row.crossing)
            total.starts += row.starts
            total.targets += row.targets
            total.beyond += row.beyond
            total.low = min(total.low, row.low)
            total.high = max(total.high, row.high)
        }
        return total
    }

    /// One scene of ``fringe``.
    static func fringe(_ level: Level, _ setting: MoireSetting, _ isTarget: Bool) -> Fringe {
        let look: MoireLook = look(0)
        let stars: Set<MoirePoint> = Set(Model.truth(level, setting).stars)
        var result: Fringe = Fringe()
        result.stars = stars.count
        result.dark = stars.isEmpty ? 1 : 0
        for y in -1...level.height {
            for x in -1...level.width {
                let weight: Double = MoireShading.fringe(level: level, setting: setting, x: Double(x), y: Double(y),
                                                         look: look)
                let isOne: Bool = abs(weight - 1) <= 1e-9
                result.ones += isOne ? 1 : 0
                result.wrong += isOne != stars.contains(MoirePoint(x: x, y: y)) ? 1 : 0
                if x < 0 || y < 0 || x == level.width || y == level.height {
                    let plain: Double = MoireShading.product(level: level, setting: setting, x: Double(x),
                                                             y: Double(y))
                    result.ring += abs(plain - 1) <= 1e-9 ? 1 : 0
                    result.beyond += weight != 0 ? 1 : 0
                }
            }
        }
        // The board reaches half a unit past the cells, so the grid does too.
        for row in -16...(16 * level.height) {
            for column in -16...(16 * level.width) {
                let x: Double = Double(column) / 16
                let y: Double = Double(row) / 16
                let weight: Double = MoireShading.fringe(level: level, setting: setting, x: x, y: y, look: look)
                result.low = min(result.low, weight)
                result.high = max(result.high, weight)
                if column < -8 || row < -8 || column > 16 * level.width - 8 || row > 16 * level.height - 8 {
                    result.beyond += weight != 0 ? 1 : 0
                } else if weight > result.other && !nearStar(column, row, stars) {
                    result.other = weight
                }
            }
        }
        let crossings: [MoireCrossing] = Model.crossings(level, setting)
        result.starts = crossings.isEmpty || isTarget ? 0 : 1
        result.targets = crossings.isEmpty || !isTarget ? 0 : 1
        for q in crossings {
            let weight: Double = MoireShading.fringe(level: level, setting: setting, x: Double(q.x) / Double(q.d),
                                                     y: Double(q.y) / Double(q.d), look: look)
            result.crossing = max(result.crossing, weight)
        }
        return result
    }

    /// Whether a whole point nearest to the place (column, row) ÷ 16 is a star; at half a unit both sides count.
    static func nearStar(_ column: Int, _ row: Int, _ stars: Set<MoirePoint>) -> Bool {
        for x in [(column + 8) >> 4, (column + 7) >> 4] {
            for y in [(row + 8) >> 4, (row + 7) >> 4] where stars.contains(MoirePoint(x: x, y: y)) { return true }
        }
        return false
    }

    // MARK: Changes

    /// The 391 witness edits over all their lengths.
    struct Changes: Sendable {
        /// The edits that make a change.
        var edits: Int = 0
        /// The compared frames and those with a bit that differs from the mirrored frame of the undo.
        var frames: Int = 0
        var unequal: Int = 0
        /// The turns of 18.4 and of 26.6 degrees, other turns, and the slides.
        var small: Int = 0
        var large: Int = 0
        var odd: Int = 0
        var slides: Int = 0
        /// The stars that come, go and stay.
        var come: Int = 0
        var go: Int = 0
        var stay: Int = 0
        /// The frames that draw a coming star at share 0.6 or before, or a going one at 0.4 or after.
        var early: Int = 0
        var late: Int = 0
        /// The edits whose verdict stays.
        var verdicts: Int = 0
        /// The edits of a locked layer.
        var locked: Int = 0
        /// The largest differences: of a frame from the rule written again, of the angles of the two gratings, and of
        /// the lines of a slide.
        var rule: Double = 0
        var angle: Double = 0
        var line: Double = 0
        /// The lengths 17 and 61 that were accepted.
        var badLengths: Int = 0
    }

    /// See ``Changes``.
    static let changes: Changes = buildChanges()

    /// See ``changes``.
    static func buildChanges() -> Changes {
        var total: Changes = Changes()
        for (index, entry) in Fixtures.entries.enumerated() {
            let settings: [MoireSetting] = Fixtures.witnesses[index]
            for step in 1..<max(1, settings.count) {
                measure(entry.level, settings[step - 1], settings[step], &total)
            }
        }
        return total
    }

    /// Adds the edit `old` → `new` to `total`.
    static func measure(_ level: Level, _ old: MoireSetting, _ new: MoireSetting, _ total: inout Changes) {
        let look: MoireLook = look(0)
        guard let forth = MoireChange(level: level, from: old, to: new),
              let back = MoireChange(level: level, from: new, to: old) else { return }
        total.edits += 1
        total.locked += level.locked.contains(forth.layer) ? 1 : 0
        total.verdicts += forth.sameVerdict ? 1 : 0
        let degrees: Double = abs(forth.turn) * 180 / Double.pi
        if forth.turn == 0 {
            total.slides += 1
        } else if abs(degrees - 18.4) < 0.05 {
            total.small += 1
        } else if abs(degrees - 26.6) < 0.05 {
            total.large += 1
        } else {
            total.odd += 1
        }
        let before: Set<MoirePoint> = Set(Model.truth(level, old).stars)
        let after: Set<MoirePoint> = Set(Model.truth(level, new).stars)
        let kept: Set<MoirePoint> = MoirePartCodes.kept(level: level, lower: forth.lower, upper: forth.upper)
        total.stay += kept.count
        total.come += after.subtracting(kept).count
        total.go += before.subtracting(kept).count
        for length in [17, 61] where forth.frame(3, of: length, look: look) != nil { total.badLengths += 1 }
        for length in 22...27 {
            for i in 0...length {
                guard let a = forth.frame(i, of: length, look: look),
                      let b = back.frame(length - i, of: length, look: look) else { continue }
                total.frames += 1
                total.unequal += bits(a) == bits(b) ? 0 : 1
                let p: Double = forth.forward ? a.progress : 1 - a.progress
                let come: Double = forth.forward ? a.upperStars : a.lowerStars
                let go: Double = forth.forward ? a.lowerStars : a.upperStars
                total.early += come > 1e-12 && p <= 0.6 - 1e-9 ? 1 : 0
                total.late += go > 1e-12 && p >= 0.4 + 1e-9 ? 1 : 0
                compare(level, forth, a, share: Double(i) / Double(length), &total)
            }
        }
    }

    /// The seven values of a frame as bits.
    static func bits(_ f: MoireChangeFrame) -> [UInt64] {
        let values: [Double] = [f.progress, f.lowerMotion, f.upperMotion, f.lowerWeight, f.upperWeight, f.lowerStars,
                                f.upperStars]
        return values.map { $0.bitPattern }
    }

    /// Compares frame `f`, the part `share` of the way through its edit, with the rule written again, and the two
    /// gratings with each other.
    static func compare(_ level: Level, _ change: MoireChange, _ f: MoireChangeFrame, share: Double,
                        _ total: inout Changes) {
        let stored: Double = change.forward ? share : 1 - share
        let q: Double = (1 - cos(Double.pi * stored)) / 2
        let amount: Double = change.turn != 0 ? change.turn : change.slide
        let out: Double = 1 - min(max(q / 0.4, 0), 1)
        let into: Double = min(max((q - 0.6) / 0.4, 0), 1)
        let expected: [Double] = [q, q * amount, -(1 - q) * amount, 1 - q, q, out, into]
        let found: [Double] = [f.progress, f.lowerMotion, f.upperMotion, f.lowerWeight, f.upperWeight, f.lowerStars,
                               f.upperStars]
        for (a, b) in zip(expected, found) { total.rule = max(total.rule, abs(a - b)) }
        let k: Int = change.layer
        var angles: [Double] = []
        var places: [Double] = []
        for (setting, motion) in [(change.lower, f.lowerMotion), (change.upper, f.upperMotion)] {
            let normal: (a: Int, b: Int) = Model.normals[setting.rotations[k]]
            let length: Double = Double(normal.a * normal.a + normal.b * normal.b).squareRoot()
            angles.append(atan2(Double(normal.b), Double(normal.a)) + (change.turn != 0 ? motion : 0))
            // A line a x + b y = −o lies at −o ÷ |n| along the normal; lines repeat every p ÷ |n|.
            places.append((motion * length - Double(setting.offsets[k])) / Double(level.periods[k]))
        }
        total.angle = max(total.angle, apart(angles[0] / Double.pi, angles[1] / Double.pi) * Double.pi)
        if change.turn == 0 { total.line = max(total.line, apart(places[0], places[1])) }
    }

    /// The distance of two numbers modulo 1, 0 … 0.5.
    static func apart(_ a: Double, _ b: Double) -> Double {
        let d: Double = a - b
        return abs(d - d.rounded())
    }

    // MARK: The tooth

    /// Every place of a raised offset sector: each offset of each layer of the 100 levels.
    struct Tooth: Sendable {
        /// The places.
        var places: Int = 0
        /// The least drawn length on 390 × 844, in points.
        var points: Double = .infinity
        /// The least length of the tooth divided by that of a low sector on the same picture.
        var ratio: Double = .infinity
        /// The largest distance of the tooth's inner end from 0.14 P, in units of P.
        var error: Double = 0
    }

    /// See ``Tooth``: the inner end is `MoireShading.moved`'s, in the middle of the sector.
    static let tooth: Tooth = buildTooth()

    /// See ``tooth``.
    static func buildTooth() -> Tooth {
        let look: MoireLook = look(0)
        var result: Tooth = Tooth()
        for (index, scene) in targets.enumerated() {
            let level: Level = Fixtures.entries[index].level
            let view: MoireView = MoireView(snapshot: scene, width: 390, height: 844)
            let lens: MoireFootprintLens = MoireFootprintLens(view: view)
            let p: Double = Model.pitch(level)
            for k in 0..<level.layerCount {
                guard let part = Fixtures.part(scene, .dial, k) else { continue }
                let state: MoirePartState = MoirePartState(part: part, snapshot: scene, level: level)
                let centre: Vec3 = Model.dialCentre(level, k, offset: true)
                for offset in 0..<level.periods[k] {
                    let angle: Double = 2 * Double.pi * Double(offset) / Double(level.periods[k])
                    let way: Vec3 = Vec3(sin(angle), cos(angle), 0)
                    let top: Vec3 = centre + Vec3(0, 0, max(0.16, 0.10 * p))
                    let inner: Vec3 = MoireShading.moved(top + way * (0.24 * p), code: state.raisedOffset, state: state,
                                                         view: view, look: look)
                    let a: MoireFootprintLens.Point = lens.point(inner)
                    let b: MoireFootprintLens.Point = lens.point(top + way * (0.24 * p))
                    let c: MoireFootprintLens.Point = lens.point(top + way * (0.40 * p))
                    let short: Double = hypot(b.x - c.x, b.y - c.y)
                    result.places += 1
                    result.points = min(result.points, hypot(a.x - b.x, a.y - b.y))
                    result.ratio = min(result.ratio, hypot(a.x - c.x, a.y - c.y) / short)
                    result.error = max(result.error, (inner - top - way * (0.14 * p)).length / p)
                }
            }
        }
        return result
    }
}

// MARK: - The tests

/// The look tests of Moire Observatory (R03-G22-05): table, twin, visibility, fringe, lines, codes, change. Every
/// member is deterministic.
@Suite("MoireObservatoryLookTests") struct MoireObservatoryLookTests {
    typealias Level = MoireObservatoryLevel
    typealias Entry = MoireObservatoryCurriculumEntry
    typealias Fixtures = MoireObservatorySceneFixtures
    typealias Model = MoireSceneModel
    typealias Measure = MoireLookMeasure
    typealias RGB = SIMD3<Double>

    /// The pinned digest of `MoireLookTable.standard` (tasks.md §RECORD rule); read by the pin suite only.
    static let pinnedLookDigest: String = "4943cfa06446e91499e54078a8133ec6c70ba66a5bf18aaf24ad2e8f38af4427"

    // MARK: Literals of the spec and the model

    /// The palettes in encoding order: names, entries of the curriculum, sRGB stops, backdrop middles.
    static let paletteNames: [String] = ["dusk", "aurora", "nebula", "ember", "deepfield"]
    static let paletteCounts: [Int] = [18, 21, 21, 19, 21]
    static let stops: [[RGB]] = [
        [RGB(1.00, 0.70, 0.52), RGB(0.66, 0.72, 1.00), RGB(1.00, 0.62, 0.80), RGB(0.62, 0.90, 0.86),
         RGB(1.00, 0.94, 0.78)],
        [RGB(0.52, 0.96, 0.72), RGB(0.52, 0.80, 1.00), RGB(0.84, 0.70, 1.00), RGB(0.94, 0.92, 0.54),
         RGB(0.92, 1.00, 0.92)],
        [RGB(0.84, 0.64, 1.00), RGB(1.00, 0.64, 0.82), RGB(0.56, 0.86, 1.00), RGB(1.00, 0.84, 0.60),
         RGB(1.00, 0.92, 0.98)],
        [RGB(1.00, 0.72, 0.36), RGB(1.00, 0.60, 0.48), RGB(0.98, 0.90, 0.60), RGB(0.64, 0.82, 0.96),
         RGB(1.00, 0.92, 0.72)],
        [RGB(0.56, 0.74, 1.00), RGB(0.52, 0.92, 0.92), RGB(0.80, 0.78, 1.00), RGB(1.00, 0.80, 0.70),
         RGB(0.92, 0.96, 1.00)],
    ]
    static let inners: [RGB] = [
        RGB(0.030, 0.018, 0.022), RGB(0.006, 0.026, 0.020), RGB(0.024, 0.012, 0.034), RGB(0.034, 0.018, 0.008),
        RGB(0.006, 0.012, 0.032),
    ]
    /// The constants line without its word: five colours, then 22 numbers.
    static let constants: [Double] = [
        0.90, 0.92, 0.95, 0.78, 0.80, 0.85, 0.10, 0.11, 0.13, 1.0, 0.20, 0.15, 0.72, 0.58, 0.36,
        0.30, 0.40, 0.10, 0.50, 0.50, 0.10, 0.35, 0.50, 0.03, 0.20, 0.20, 0.90, 0.10, 0.30, 0.50, 0.16, 0.15, 0.90,
        0.75, 0.50, 0.02, 0.55,
    ]
    /// The 32 fields in schema order; the shimmer (index 26) is the tier's.
    static let fields: [Double] = [
        0.25, 0.02, 0.08, 0.10, 0.12, 0.16, 0.20, 0.08, 0.12, 0.16, 0.85, 1.25, 0.30, 0.6, 0.015625, 0.40, 0.14,
        0.115, 0.25, 4, 0.20, 0.44, 0.76, 0.42, 0.25, 0.30, 0, 0.05, 240, 24, 0.4, 0.6,
    ]
    /// The indices in ``fields`` that are written without a point: fringePower, beatPeriod, changeFrames.
    static let wholeFields: [Int] = [19, 28, 29]
    static let shimmers: [Double] = [0.12, 0.12, 0.08, 0]
    /// The glow of tiers 0 … 2; tier 3 has none.
    static let glows: [[Double]] = [[0.55, 0.5, 1.0, 8, 0], [0.55, 0.5, 0.9, 6, 0], [0.55, 0.5, 0.8, 4, 1]]
    /// The 14 values for increased contrast, in the order of `MoireLevels`.
    static let highValues: [Double] = [
        0.01, 0.08, 0.10, 0.105, 0.105, 0.11, 0.04, 0.10, 0.105, 0, 0.76, 0.50, 0.25, 0.30,
    ]
    /// Two whole frames beside the stills (pictures.py `FORBIDDEN`, `MANY`): mo-061 with a lit forbidden point and
    /// mo-019 with more strays than allowed.
    static let forbiddenLine: String = "0/0,0/0,6/2"
    static let manyLine: String = "2/1,0/0"
    /// Per level of research D3 a setting that lights a forbidden point near the console, and that point (model).
    static let consoleCases: [(id: String, line: String, x: Int, y: Int)] = [
        ("mo-025", "0/2,0/1,0/1", 2, 3), ("mo-031", "0/2,0/3,0/2", 1, 0), ("mo-032", "0/0,0/0,0/1", 3, 0),
        ("mo-051", "0/0,6/2,0/1", 3, 5), ("mo-062", "0/1,0/0,0/0", 5, 0), ("mo-075", "0/1,0/3,0/2", 7, 0),
        ("mo-078", "0/2,0/3,0/2", 7, 0), ("mo-084", "0/2,0/0,0/2,6/2", 6, 1),
    ]
    /// The linear colours of the 24 classes from the model's twin (twin.py `shade`), dusk on a facing plane: layer 1 of
    /// three, two lattices on the post, half the fringe, shine and breath 1.
    static let facing: [[Double]] = [
        [0.083764434542, 0.077194166722, 0.062083284998],
        [0.018067088422, 0.020109782972, 0.024604158166],
        [0.095988839270, 0.078246915138, 0.050285028591],
        [0.181419234445, 0.158980322223, 0.107029699490],
        [0.435704282813, 0.087492918096, 0.066403524257],
        [0.053819813277, 0.055671494591, 0.059518148500],
        [0.094932775811, 0.115187609501, 0.241483567138],
        [0.126577034415, 0.153583479335, 0.321978089517],
        [0.125940697123, 0.153420386451, 0.325467415539],
        [0.157425871403, 0.191775483064, 0.406834269424],
        [0.185847997584, 0.198419808252, 0.257325053354],
        [0.077122491514, 0.080042686278, 0.088050264240],
        [0.195305145575, 0.200441977081, 0.209446316372],
        [0.192996886566, 0.200111091843, 0.219520900687],
        [0.116869729349, 0.120260225868, 0.126639639880],
        [0.868347531322, 0.754506637384, 0.495376285095],
        [0.457659236355, 0.410698266200, 0.401249949653],
        [0.681272191366, 0.136613734053, 0.103260242672],
        [0.077764999427, 0.080171138679, 0.084885910505],
        [0.195019733125, 0.200437459072, 0.210331495972],
        [0.544226582069, 0.109444484347, 0.083417360764],
        [0.342768762364, 0.297831567388, 0.195543270432],
        [0.156244116460, 0.160353581665, 0.167557053098],
        [0.435704282813, 0.087492918096, 0.066403524257],
    ]
    /// The same with increased contrast, ember, on a slanted face.
    static let slanted: [[Double]] = [
        [0.004410895548, 0.005077485102, 0.006858664212],
        [0.004410895548, 0.005077485102, 0.006858664212],
        [0.038110137531, 0.032126633011, 0.022791868765],
        [0.123416686433, 0.103778980789, 0.062865448814],
        [0.285862314854, 0.057426824407, 0.043684308115],
        [0.046780211089, 0.050042234556, 0.059062617281],
        [0.219985490194, 0.070075669136, 0.043115875609],
        [0.230984764704, 0.073579452592, 0.045271669389],
        [0.230336562421, 0.073699407661, 0.045992111779],
        [0.241304970155, 0.077208903263, 0.048182212340],
        [0.134046673648, 0.103352715989, 0.105038984862],
        [0.037232188282, 0.039961625506, 0.048530224504],
        [0.107360249663, 0.110234295294, 0.115452118103],
        [0.078447976433, 0.083083463009, 0.097252179447],
        [0.101927629542, 0.105206064230, 0.112005662354],
        [0.905928781669, 0.749720234095, 0.432127833689],
        [0.543337242530, 0.491011478292, 0.461427880386],
        [0.681278311080, 0.136607407535, 0.103304891908],
        [0.038578857369, 0.040070524123, 0.043486095163],
        [0.107082875027, 0.110225470605, 0.116356290753],
        [0.299087344775, 0.060234409035, 0.046182564530],
        [0.357603466448, 0.295942197669, 0.170576776456],
        [0.102480238315, 0.105223645508, 0.110204294553],
        [0.285862314854, 0.057426824407, 0.043684308115],
    ]
    /// The same for aurora and a normal of length zero.
    static let degenerate: [[Double]] = [
        [0.051667816760, 0.062394527107, 0.052967816760],
        [0.001625000000, 0.001925000000, 0.002925000000],
        [0.014040000000, 0.012180000000, 0.009720000000],
        [0.098894714228, 0.121000000000, 0.105101495456],
        [0.435920545194, 0.087435843714, 0.066332086810],
        [0.017550000000, 0.019320000000, 0.025650000000],
        [0.050510750641, 0.130887951501, 0.216763871191],
        [0.067347667522, 0.174517268668, 0.289018494921],
        [0.067070312060, 0.174300385041, 0.291983604909],
        [0.083837890075, 0.217875481302, 0.364979506137],
        [0.079653645121, 0.097930087801, 0.122872500000],
        [0.015210000000, 0.016800000000, 0.022950000000],
        [0.195481321422, 0.200402324851, 0.209320337012],
        [0.043680000000, 0.046400000000, 0.056100000000],
        [0.116787803920, 0.120198918214, 0.127488179780],
        [0.661435491082, 0.799249401761, 0.661435491082],
        [0.365258888643, 0.437527465590, 0.407566715850],
        [0.681585797753, 0.136539536646, 0.103071783771],
        [0.077379581309, 0.080092003639, 0.086804709298],
        [0.195098006369, 0.200369825216, 0.210770981320],
        [0.319500000000, 0.064200000000, 0.049050000000],
        [0.261092957006, 0.315493184906, 0.261092957006],
        [0.156385057138, 0.160321859881, 0.167456269610],
        [0.435920545194, 0.087435843714, 0.066332086810],
    ]

    // MARK: Helpers

    /// The linear colour of an sRGB one (IEC 61966-2-1), written out.
    static func linear(_ c: RGB) -> RGB {
        var out: RGB = .zero
        for k in 0..<3 { out[k] = c[k] <= 0.04045 ? c[k] / 12.92 : pow((c[k] + 0.055) / 1.055, 2.4) }
        return out
    }

    /// The largest channel difference of two colours; infinity when a channel is not a number.
    static func difference(_ a: RGB, _ b: RGB) -> Double {
        let d: RGB = a - b
        guard d.x.isFinite, d.y.isFinite, d.z.isFinite else { return .infinity }
        return max(abs(d.x), abs(d.y), abs(d.z))
    }

    /// The entry of `id`.
    static func entry(_ id: String) throws -> Entry { try MoireObservatorySceneTests.entry(id) }

    /// The setting of `level` at its start with layer `layer` set.
    static func setting(_ level: Level, _ layer: Int, rotation: Int? = nil, offset: Int? = nil) -> MoireSetting {
        var rotations: [Int] = level.rotations
        var offsets: [Int] = level.offsets
        if let rotation { rotations[layer] = rotation }
        if let offset { offsets[layer] = offset }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }

    /// `entry` with other variety values.
    static func varied(_ entry: Entry, _ variety: [String: Double]) -> Entry {
        Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier, slot: entry.slot,
              attempt: entry.attempt, authored: entry.authored, level: entry.level, target: entry.target,
              moves: entry.moves, moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
              repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea, note: entry.note,
              palette: entry.palette, variety: variety)
    }

    /// `rows` as text for a failure, at most four.
    static func sample(_ rows: [String]) -> String { "\(rows.count): " + rows.prefix(4).joined(separator: " | ") }

    // MARK: Table (T-R03G2205-027)

    /// FR-010: six lines, their fields in the order of data-model.md with the values of the spec, whole numbers without
    /// a point, one LF at each end. Numbers are parsed back and compared within 1e-12.
    @Test func encodingHasTheContractsFields() {
        let lines: [String] = MoireLookTable.standard.lines()
        var words: [[String]] = []
        for line in lines {
            #expect(line.hasSuffix("\n") && !line.contains("  ") && !line.dropLast().contains("\n"))
            words.append(line.dropLast().split(separator: " ").map(String.init))
        }
        #expect(words.map(\.count) == [2, 38, 179, 179, 179, 175])
        guard words.count == 6 else { return }
        #expect(words[0] == ["mo-look", "1"] && words[1].first == "constants")
        var problems: [String] = Self.compare(Array(words[1].dropFirst()), Self.constants, "constants")
        let key: Double = (0.35 * 0.35 + 0.45 * 0.45 + 0.82 * 0.82).squareRoot()
        for tier in 0..<4 {
            var expected: [Double] = [Double(tier), 0.35 / key, 0.45 / key, 0.82 / key]
            expected += [0.9, 0.10, 0.11, 0.14, 0.03, 0.03, 0.04, 48, 0.35]
            var values: [Double] = Self.fields
            values[26] = Self.shimmers[tier]
            expected += values
            for palette in Self.stops {
                for stop in palette { expected += [stop.x, stop.y, stop.z] }
            }
            for inner in Self.inners { expected += [inner.x, inner.y, inner.z, 0.002, 0.002, 0.004, 1, 1.5] }
            let found: [String] = words[tier + 2]
            var whole: [Int] = [0] + Self.wholeFields.map { 13 + $0 }
            if tier < 3 {
                expected += Self.glows[tier]
                whole += [163, 164]
            } else {
                #expect(found.count > 160 && found[160] == "none")
                expected.append(.nan)
            }
            expected += Self.highValues
            problems += Self.compare(found, expected, "tier \(tier)")
            for place in whole where place < found.count && Int(found[place]) == nil {
                problems.append("tier \(tier) value \(place) is \(found[place])")
            }
        }
        #expect(problems.isEmpty, "\(Self.sample(problems))")
        #expect(MoireLookTable.standard.encoded() == lines.joined())
        #expect(MoireLookTable.standard.digest == LookEncoding.digest(lines))
    }

    /// The places where `found` is not `expected` within 1e-12; NaN stands for a word that is no number.
    static func compare(_ found: [String], _ expected: [Double], _ name: String) -> [String] {
        if found.count != expected.count { return ["\(name): \(found.count) values, expected \(expected.count)"] }
        var problems: [String] = []
        for (place, value) in expected.enumerated() where !value.isNaN {
            let read: Double = Double(found[place]) ?? .infinity
            if !(abs(read - value) <= 1e-12) {
                problems.append("\(name) value \(place): \(found[place]), not \(value)")
            }
        }
        return problems
    }

    /// FR-010: four tiers, one per detail row of the scene; every tier passes the checked init again, and only the
    /// shimmer and the glow differ.
    @Test func standardTableIsLegalAndMatchesTheSceneTiers() throws {
        let table: MoireLookTable = MoireLookTable.standard
        #expect(table.looks.count == 4 && table.looks.count == MoireSceneDetail.table.count)
        for tier in 0..<4 {
            let look: MoireLook = try table.look(tier: tier)
            #expect(look.tier == tier && look.shimmerAmplitude == Self.shimmers[tier])
            #expect(try MoireLookFields(look).make() == look)
            var plain: MoireLookFields = MoireLookFields(look)
            plain.tier = 0
            plain.shimmerAmplitude = table.looks[0].shimmerAmplitude
            plain.glow = table.looks[0].glow
            #expect(try plain.make() == table.looks[0], "tier \(tier) differs in more than shimmer and glow")
            #expect(look.levels(increasedContrast: false) == look.levels)
            #expect(look.levels(increasedContrast: true) == look.highLevels)
            #expect((look.glowGraph(reduceFlashing: false) != nil) == (tier < 3))
            #expect(look.glowGraph(reduceFlashing: true) == look.glow?.graph(reduceFlashing: true))
            for (index, palette) in MoirePalette.allCases.enumerated() {
                for (stop, colour) in look.colours(palette).enumerated() {
                    #expect(Self.difference(colour, Self.linear(Self.stops[index][stop])) <= 1e-12)
                }
                let night: RGB = look.backdrop(palette, increasedContrast: false).color(at: 0)
                #expect(Self.difference(night, Self.inners[index]) <= 1e-12)
                for q in [0.0, 0.5, 1.0] {
                    #expect(look.backdrop(palette, increasedContrast: true).color(at: q) == .zero)
                }
            }
        }
        for tier in [-1, 4] {
            #expect(throws: MoireLookError.tier(tier)) { try table.look(tier: tier) }
        }
    }

    /// The first refused field of `fields`, or nil for a legal look.
    static func refused(_ fields: MoireLookFields) -> String? {
        do {
            _ = try fields.make()
            return nil
        } catch {
            guard let refusal = error as? MoireLookError else { return "\(error)" }
            if refusal.reasonCode != "r3-g22.look" { return "reason \(refusal.reasonCode)" }
            switch refusal {
            case .tier: return "tier"
            case .range(let field, _): return field
            case .codes(let part): return "codes \(part)"
            }
        }
    }

    /// FR-011: the 22 bad looks of the model's `BAD`, each through `MoireLook.init`, name their field; the second one
    /// has two faults and names the non-finite one.
    @Test func refusalsNameTheFirstField() throws {
        let good: MoireLookFields = MoireLookFields(MoireLookTable.standard.looks[0])
        #expect(Self.refused(good) == nil)
        let night: RadialGradient = try RadialGradient(inner: RGB(0.051, 0, 0), outer: RGB(0.002, 0.002, 0.004),
                                                       radius: 1, falloff: 1.5)
        let glare: GlowSetting = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1, radius: 8, quality: 0,
                                                 softStartAbove: 0)
        typealias Change = (inout MoireLookFields) -> Void
        let bad: [(name: String, change: Change)] = [
            ("tier", { $0.tier = 4 }),
            ("ballLevel", { $0.levels[8] = .nan; $0.boardAlbedo = 2 }),
            ("boardAlbedo", { $0.boardAlbedo = 1.1 }),
            ("barLevel", { $0.levels[7] = 0.17 }),
            ("lineLimit", { $0.lineLimit = 0.05 }),
            ("capShare", { $0.capShare = 0.07 }),
            ("toothInner", { $0.toothInner = 0.12 }),
            ("fringePower", { $0.fringePower = 9 }),
            ("windowInner", { $0.windowInner = 0.44 }),
            ("beatPeriod", { $0.beatPeriod = 59 }),
            ("changeFrames", { $0.changeFrames = 17 }),
            ("starOut", { $0.starOut = 0.55 }),
            ("starIn", { $0.starIn = 0.7 }),
            ("backdrop", { $0.backdrops[0] = night }),
            ("glow", { $0.glow = glare }),
            ("hi.barLevel", { $0.highLevels[7] = 0.11 }),
            ("starLevel", { $0.levels[10] = 0.60 }),
            ("strayLevel", { $0.levels[11] = 0.39 }),
            ("faultCap", { $0.levels[12] = 0.23 }),
            ("rodLevel", { $0.levels[13] = 0.45 }),
            ("hi.starLevel", { $0.highLevels[5] = 0.13 }),
            ("fringeLevel", { $0.levels[9] = 0.12 }),
        ]
        #expect(bad.count == 22)
        for item in bad {
            var fields: MoireLookFields = good
            item.change(&fields)
            let name: String = Self.refused(fields) ?? "accepted"
            #expect(name == item.name)
        }
        // A look without a change (0 frames) is legal.
        var still: MoireLookFields = good
        still.changeFrames = 0
        #expect(Self.refused(still) == nil)
    }

    /// FR-010: a governor of four levels; 30 frames over the budget give one step down, and level 3 stays.
    @Test func governorStepsDownTheTable() throws {
        for start in 0..<4 {
            var governor: FrameTimeGovernor = try MoireLookTable.standard.governor(level: start)
            #expect(governor.levelCount == 4 && governor.level == start)
            for _ in 0..<29 { governor.step(delta: 0.020) }
            #expect(governor.level == start)
            governor.step(delta: 0.020)
            #expect(governor.level == min(start + 1, 3))
        }
        var fast: FrameTimeGovernor = try MoireLookTable.standard.governor(level: 0, budget: 1.0 / 120)
        for _ in 0..<30 { fast.step(delta: 0.010) }
        #expect(fast.level == 1)
        #expect(throws: (any Error).self) { try MoireLookTable.standard.governor(level: 4) }
    }

    /// FR-011: coding, twin and change read records only: the play keeps its fingerprint over every witness edit of the
    /// five still levels, and their five scene digests stay the committed ones.
    @Test func looksNeverTouchThePlay() throws {
        let look: MoireLook = Measure.look(0)
        for index in Fixtures.pinnedIndices {
            let entry: Entry = try #require(Fixtures.entries.indices.contains(index) ? Fixtures.entries[index] : nil)
            let level: Level = entry.level
            var play: MoireObservatoryPlay = MoireObservatoryPlay(level: level)
            for (step, move) in entry.moves.enumerated() {
                let action: MoireObservatoryAction = move.dial == .rotation
                    ? .setRotation(layer: "l\(move.layer)", value: move.value, tick: step)
                    : .setOffset(layer: "l\(move.layer)", value: move.value, tick: step)
                let old: MoireSetting = play.setting
                _ = try play.apply(action).get()
                let before: MoireObservatoryPlay = play
                let fingerprint: String = play.fingerprint
                let change: MoireChange = try #require(MoireChange(level: level, from: old, to: play.setting))
                #expect(change.frame(5, of: 24, look: look) != nil)
                _ = MoireShading.fringe(level: level, setting: play.setting, x: 1, y: 1, look: look)
                #expect(play == before && play.fingerprint == fingerprint, "\(level.id) step \(step)")
            }
            let scene: MoireSceneSnapshot = try MoireObservatorySceneCompiler.compile(level, setting: entry.target,
                                                                                      tier: 0)
            let kept: Set<MoirePoint> = MoirePartCodes.kept(level: level, lower: entry.target, upper: entry.target)
            for part in scene.parts { _ = try MoirePartCodes.coded(part, snapshot: scene, level: level, kept: kept) }
            #if DEBUG
            #expect(scene.digest == MoireObservatorySceneTests.pinnedDigests[level.id], "\(level.id)")
            #endif
        }
    }

    // MARK: Variety, lengths, codes (T-R03G2205-004)

    /// FR-002, FR-010: each value at, below and above its bounds; a refusal names `variety.<name>`; no entry, a missing
    /// value and a refused one give 1, 1, 1; an unknown palette is deepfield; the 100 stored entries are taken as they
    /// are.
    @Test func varietyIsCheckedAndNeutralByDefault() throws {
        let bounds: [(name: String, low: Double, high: Double)] = [
            ("fringeGlow", 0.8, 1.2), ("shimmer", 0.85, 1.15), ("driftPace", 0.9, 1.1),
        ]
        for (place, bound) in bounds.enumerated() {
            for value in [bound.low, bound.high, bound.low - 0.001, bound.high + 0.001, .infinity] {
                var values: [Double] = [1, 1, 1]
                values[place] = value
                let isLegal: Bool = value >= bound.low && value <= bound.high
                do {
                    let made: MoireVariety = try MoireVariety(fringeGlow: values[0], shimmer: values[1],
                                                              driftPace: values[2])
                    #expect(isLegal && [made.fringeGlow, made.shimmer, made.driftPace] == values)
                } catch {
                    #expect(!isLegal && error == .range(field: "variety." + bound.name, value: value))
                }
            }
        }
        let neutral: MoireVariety = MoireVariety.neutral
        #expect([neutral.fringeGlow, neutral.shimmer, neutral.driftPace] == [1, 1, 1])
        #expect(MoireVariety(entry: nil) == neutral)
        let first: Entry = try Self.entry("mo-001")
        #expect(MoireVariety(entry: Self.varied(first, [:])) == neutral)
        let wrong: [String: Double] = ["fringeGlow": 1.1, "shimmer": 1.3, "driftPace": 1]
        #expect(MoireVariety(entry: Self.varied(first, wrong)) == neutral)
        #expect(MoirePalette.allCases.map(\.rawValue) == Self.paletteNames)
        for name in ["", "Dusk", "void"] { #expect(MoirePalette(name: name) == .deepfield) }
        var counts: [Int] = [0, 0, 0, 0, 0]
        for entry in Fixtures.entries {
            let variety: MoireVariety = MoireVariety(entry: entry)
            #expect(entry.variety["fringeGlow"] == variety.fringeGlow && entry.variety["shimmer"] == variety.shimmer
                    && entry.variety["driftPace"] == variety.driftPace, "\(entry.level.id)")
            #expect(MoirePalette(name: entry.palette).rawValue == entry.palette)
            if let place = Self.paletteNames.firstIndex(of: entry.palette) { counts[place] += 1 }
        }
        #expect(counts == Self.paletteCounts)
    }

    /// FR-007, FR-010: the change takes 22 … 27 frames, in 21, 28, 16, 15, 18 and 2 levels; 18 ÷ 1.1 is held at 18 and
    /// 0 stays 0; the beat lasts 218 … 267 ticks; the breath stays in 0.95 … 1.05 and the shine in (1 − w) ÷ (1 + w) …
    /// 1.
    @Test func changeAndBeatFollowThePace() throws {
        let look: MoireLook = Measure.look(0)
        var lengths: [Int: Int] = [:]
        for entry in Fixtures.entries {
            let variety: MoireVariety = MoireVariety(entry: entry)
            lengths[look.changeLength(variety: variety), default: 0] += 1
            #expect((218...267).contains(look.beatPeriod(variety: variety)))
        }
        #expect(lengths == [22: 21, 23: 28, 24: 16, 25: 15, 26: 18, 27: 2])
        let fast: MoireVariety = try MoireVariety(fringeGlow: 1, shimmer: 1.15, driftPace: 1.1)
        let slow: MoireVariety = try MoireVariety(fringeGlow: 1, shimmer: 1, driftPace: 0.9)
        #expect(look.changeLength(variety: fast) == 22 && look.changeLength(variety: slow) == 27)
        #expect(look.beatPeriod(variety: fast) == 218 && look.beatPeriod(variety: slow) == 267)
        var fields: MoireLookFields = MoireLookFields(look)
        fields.changeFrames = 18
        #expect(try fields.make().changeLength(variety: fast) == 18)
        fields.changeFrames = 0
        #expect(try fields.make().changeLength(variety: fast) == 0)
        var breaths: [Double] = []
        var shines: [Double] = []
        for beat in 0..<240 {
            breaths.append(MoireShading.breath(look: look, beat: beat, period: 240))
            shines.append(MoireShading.shine(look: look, variety: fast, place: 0.13, beat: beat, period: 240))
        }
        #expect(abs((breaths.min() ?? 0) - 0.95) <= 1e-9 && abs((breaths.max() ?? 0) - 1.05) <= 1e-9)
        let wave: Double = 0.12 * 1.15
        #expect((shines.min() ?? 0) >= (1 - wave) / (1 + wave) - 1e-12 && (shines.max() ?? 2) <= 1 + 1e-12)
        #expect((shines.min() ?? 0) < 0.76 && (shines.max() ?? 0) > 0.999)
        #expect(MoireShading.shine(look: look, variety: fast, place: 0.13, beat: 240, period: 240) == shines[0])
    }

    /// The codes of one part, a code per vertex, from the shapes of the model and the contract's table.
    static func codes(_ level: Level, _ setting: MoireSetting, _ key: MoirePartKey, row: Int, _ truth: MoireSceneTruth,
                      kept: Bool) -> [Int] {
        var seen: [String: Int] = [:]
        var codes: [Int] = []
        let late: Int = kept ? 0 : 4
        for shape in Model.shapes(level, setting, key, row: row, truth) {
            let place: Int = seen[shape.name, default: 0]
            seen[shape.name] = place + 1
            let code: Int
            switch shape.name {
            case "console", "square", "ball": code = 1
            case "foot", "tag", "diamond": code = 2
            case "field": code = truth.counts[place / level.width][place % level.width]
            case "rotation": code = place
            case "needle": code = 8
            case "offset": code = 9 + place
            case "glyph": code = 15
            case "lock-ball", "lock-cube": code = 16
            case "mast": code = late
            case "cap-star": code = late + 1
            case "cap-ball": code = late + 2
            case "cap-cube": code = late + 3
            case "pip": code = place < truth.strays.count ? 1 : 0
            default: code = 0
            }
            codes += [Int](repeating: code, count: shape.count.v)
        }
        return codes
    }

    /// The problems of the codes of `level` at `setting` on four rows, and the codes found per kind.
    static func codeProblems(_ level: Level, _ setting: MoireSetting,
                             scenes: (Int) -> MoireSceneSnapshot?) -> (problems: [String], found: [String]) {
        let truth: MoireSceneTruth = Model.truth(level, setting)
        let all: Set<MoirePoint> = MoirePartCodes.kept(level: level, lower: setting, upper: setting)
        var problems: [String] = all == Set(truth.stars) ? [] : ["\(level.id): kept"]
        var found: Set<String> = []
        for tier in 0..<4 {
            guard let scene = scenes(tier) else { return (["\(level.id): no scene"], []) }
            for part in scene.parts {
                let key: MoirePartKey = MoirePartKey(kind: part.kind, index: part.index)
                let name: String = "\(level.id) tier \(tier) \(part.kind.rawValue) \(part.index)"
                for isKept in part.kind == .stars ? [true, false] : [true] {
                    guard let mesh = try? MoirePartCodes.coded(part, snapshot: scene, level: level,
                                                               kept: isKept ? all : []) else {
                        problems.append(name + " refused")
                        continue
                    }
                    if part.kind == .frame || part.kind == .verdict {
                        if mesh != part.mesh { problems.append(name + " changed") }
                        continue
                    }
                    var read: [Int] = []
                    for uv in mesh.uvs { read.append(VertexCode.code(uvx: uv.x, scale: 64)) }
                    if read != codes(level, setting, key, row: scene.detailTier, truth, kept: isKept) {
                        problems.append(name + " codes")
                    }
                    if mesh.positions != part.mesh.positions || mesh.indices != part.mesh.indices {
                        problems.append(name + " mesh")
                    }
                    for code in Set(read) { found.insert("\(part.kind.rawValue) \(code)") }
                    guard part.kind == .stars else { continue }
                    let changing: Int = MoirePartCodes.changingStars(mesh).indices.count
                    if changing != (isKept ? 0 : mesh.indices.count) { problems.append(name + " changing") }
                }
            }
        }
        return (problems, found.sorted())
    }

    /// FR-008: every vertex of the 200 start and target scenes and of the fixture `full` decodes, on detail rows 0 … 3,
    /// to the shape the model puts there; every code of the contract's table occurs; one vertex too many is refused
    /// with the part's name; frame and verdict come back as they are; an empty `kept` puts every star on 4 … 7.
    @Test func codesCoverEveryPart() throws {
        let entries: [Entry] = Fixtures.entries
        let box: MoireIndexBox<(problems: [String], found: [String])> = MoireIndexBox(count: 2 * entries.count)
        MoireParallel.run(2 * entries.count) { (index: Int) in
            let entry: Entry = entries[index % entries.count]
            let setting: MoireSetting = index < entries.count ? entry.level.startSetting : entry.target
            box.set(index, Self.codeProblems(entry.level, setting) { (tier: Int) in
                MoireSceneStore.levels[index % entries.count].scene(setting, tier: tier)
            })
        }
        var problems: [String] = []
        var found: Set<String> = []
        for row in box.all() {
            problems += row.problems
            found.formUnion(row.found)
        }
        #expect(problems.isEmpty, "\(Self.sample(problems))")
        let table: [(kind: String, last: Int)] = [("board", 2), ("marks", 1), ("field", 4), ("dial", 16), ("stars", 7),
                                                  ("tally", 2), ("grating", 2)]
        var expected: Set<String> = []
        for row in table {
            for code in 0...row.last { expected.insert("\(row.kind) \(code)") }
        }
        #expect(found == expected, "\(found.symmetricDifference(expected).sorted())")
        #expect(MoirePartCodes.scale == 64)

        let full: Level = try Fixtures.full()
        let own: MoireSceneCache = MoireSceneCache(level: full)
        let wrong: [String] = Self.codeProblems(full, full.startSetting) { (tier: Int) in
            try? own.snapshot(full.startSetting, tier: tier)
        }.problems
        #expect(wrong.isEmpty, "\(Self.sample(wrong))")
        let scene: MoireSceneSnapshot = try MoireObservatorySceneCompiler.compile(full, setting: full.startSetting,
                                                                                 tier: 0)
        #expect(scene.vertexCount == 34_026 && Model.truth(full, full.startSetting).stars.count == 72)
        let plain: [MoirePartKind: MoireSurface] = [
            .board: .console, .marks: .ring, .field: .post, .dial: .sector, .stars: .mast, .tally: .freePip,
            .grating: .bar,
        ]
        for part in scene.parts where part.kind != .frame && part.kind != .verdict {
            var mesh: Mesh = part.mesh
            mesh.positions.append(Vec3(0, 0, 0))
            mesh.normals.append(Vec3(0, 0, 1))
            mesh.uvs.append(Vec2(0, 0))
            let longer: MoireScenePart = MoireScenePart(kind: part.kind, index: part.index, mesh: mesh,
                                                        records: part.records, role: part.role)
            #expect(throws: MoireLookError.codes(part: "\(part.kind.rawValue) \(part.index)")) {
                try MoirePartCodes.coded(longer, snapshot: scene, level: full, kept: [])
            }
            // An uncoded part has the class of the table's last column.
            let state: MoirePartState = MoirePartState(part: part, snapshot: scene, level: full, coded: false)
            for code in [0, 1, 2, 15] { #expect(MoireShading.surface(code: code, state: state) == plain[part.kind]) }
        }
        for kind in MoirePartKind.allCases {
            #expect(MoireProgram.translucent.contains(MoireProgram(kind: kind).rawValue) == (kind == .grating))
        }
        #expect(MoireProgram.allCases.map(\.rawValue) == Array(0..<10))
    }

    // MARK: Visibility and light (T-R03G2205-011)

    /// SC-001: the visibility rule of the spec for the 333 witness settings with a star, on tiers 0 and 3, in both
    /// contrast modes. Bounds of the spec, then the model's least figures. May take some seconds in a debug build: it
    /// makes the shared sweep.
    @Test func everyStarIsFound() {
        let figures: [(surface: MoireSurface, count: Int, pixels: Int, normal: Double, high: Double)] = [
            (.star, 395, 10, 3.088, 4.825), (.stray, 482, 6, 2.238, 3.548), (.fault, 5, 21, 1.429, 1.935),
        ]
        let bounds: [(pixels: Int, normal: Double, high: Double)] = [(8, 3.0, 4.5), (5, 1.8, 3.0), (5, 1.4, 1.8)]
        for tier in [0, 3] {
            for high in [false, true] {
                let rows: [MoireSceneSight] = Measure.sights.filter { $0.tier == tier && $0.high == high }
                #expect(rows.count == 333)
                let wrong: [String] = rows.filter { $0.groups != $0.glowing }.map { "\($0.id) step \($0.step)" }
                #expect(wrong.isEmpty, "bright groups: \(Self.sample(wrong))")
                var gap: Double = .infinity
                for row in rows { gap = min(gap, row.gap) }
                #expect(gap >= 0.20 - 1e-9, "two caps \(gap) apart")
                for (figure, bound) in zip(figures, bounds) {
                    let name: String = "tier \(tier) \(high ? "high" : "normal") \(figure.surface)"
                    let least = Measure.least(rows, figure.surface)
                    #expect(least.count == figure.count, "\(name)")
                    #expect(least.pixels >= bound.pixels && least.pixels == figure.pixels, "\(name) \(least.pixels)")
                    #expect(least.contrast >= (high ? bound.high : bound.normal), "\(name) \(least.contrast)")
                    #expect(abs(least.contrast - (high ? figure.high : figure.normal)) <= 0.002,
                            "\(name) \(least.contrast)")
                }
                let star = Measure.least(rows, .star)
                let stray = Measure.least(rows, .stray)
                #expect(star.rods == 68 && star.rod >= 2.2 && abs(star.rod - 2.206) <= 0.002, "\(star.rod)")
                #expect(stray.rods == 15 && stray.rod >= 1.3 && abs(stray.rod - (high ? 1.571 : 1.343)) <= 0.002,
                        "\(stray.rod)")
                #expect(Measure.least(rows, .fault).rods == 0)
            }
        }
    }

    /// Counterexample 2: without the size rule (capShare 0) the caps of mo-082 and mo-081 are drawn and not seen: least
    /// 5 pixels on a target of either and 2 on a stray of mo-082 (model); with the rule both levels pass.
    @Test func drawnIsNotSeen() throws {
        var fields: MoireLookFields = MoireLookFields(Measure.look(0))
        fields.capShare = 0
        let bare: MoireLook = try fields.make()
        let expected: [(id: String, stars: Int, strays: Int)] = [("mo-081", 5, .max), ("mo-082", 5, 2)]
        for item in expected {
            let entry: Entry = try Self.entry(item.id)
            let rows: [MoireSceneSight] = Measure.sight(entry, entry.target, step: 0, tier: 0, look: bare,
                                                        store: MoireSceneStore.levels[entry.index])
            #expect(rows.count == 2)
            for row in rows {
                let star: Int = Measure.least([row], .star).pixels
                let stray: Int = Measure.least([row], .stray).pixels
                #expect(star == item.stars && star < 8 && stray == item.strays, "\(item.id): \(star), \(stray)")
            }
            let steps: Int = entry.moves.count
            let kept: [MoireSceneSight] = Measure.sights.filter { $0.id == item.id && $0.step == steps }
            #expect(kept.count == 4)
            #expect(Measure.least(kept, .star).pixels >= 8 && Measure.least(kept, .stray).pixels >= 5)
        }
    }

    /// Research D3: where a forbidden point lies near the console, a lit star there still has 1.4 (1.8 with increased
    /// contrast); the model's least of the eight is 1.4286 and 1.9355.
    @Test func forbiddenStarsStandClearOfTheConsole() throws {
        var least: [Double] = [.infinity, .infinity]
        for item in Self.consoleCases {
            let entry: Entry = try Self.entry(item.id)
            let setting: MoireSetting = Fixtures.setting(item.line)
            let stars: [MoirePoint] = Model.truth(entry.level, setting).stars
            let place: Int = try #require(stars.firstIndex(of: MoirePoint(x: item.x, y: item.y)), "\(item.id)")
            let rows: [MoireSceneSight] = Measure.sight(entry, setting, step: 0, tier: 0, look: Measure.look(0),
                                                        store: MoireSceneStore.levels[entry.index])
            #expect(rows.count == 2)
            for (mode, row) in rows.enumerated() {
                let star: MoireStarSight = row.stars[place]
                #expect(star.surface == .fault && star.pixels >= 5, "\(item.id) \(star.pixels)")
                #expect(star.contrast >= (mode == 0 ? 1.4 : 1.8), "\(item.id) \(star.contrast)")
                #expect(row.groups == row.glowing, "\(item.id)")
                least[mode] = min(least[mode], star.contrast)
            }
        }
        #expect(abs(least[0] - 1.4286) <= 0.002 && abs(least[1] - 1.9355) <= 0.002, "\(least)")
    }

    /// The largest light of every class over eleven whole frames at 256 × 256 before lattices, fringe and glow, by
    /// mode; posts by their count of layers ("post c/n").
    static func classLight() throws -> [[String: Double]] {
        var frames: [(entry: Entry, setting: MoireSetting)] = []
        for index in Fixtures.pinnedIndices { frames.append((Fixtures.entries[index], Fixtures.entries[index].target)) }
        let hidden: Entry = try entry("mo-082")
        let early: Entry = try entry("mo-004")
        frames.append((hidden, hidden.target))
        frames.append((hidden, Fixtures.walk(hidden.level, from: hidden.level.startSetting, hidden.moves)[4]))
        frames.append((early, early.target))
        frames.append((early, early.level.startSetting))
        frames.append((try entry("mo-061"), Fixtures.setting(forbiddenLine)))
        frames.append((try entry("mo-019"), Fixtures.setting(manyLine)))
        let work: [(entry: Entry, setting: MoireSetting)] = frames
        let box: MoireIndexBox<[[String: Double]]> = MoireIndexBox(count: work.count)
        MoireParallel.run(work.count) { (index: Int) in
            let entry: Entry = work[index].entry
            let setting: MoireSetting = work[index].setting
            let look: MoireLook = Measure.look(0)
            guard let scene = MoireSceneStore.levels[entry.index].scene(setting, tier: 0) else {
                return
            }
            let view: MoireView = MoireView(snapshot: scene, width: 256, height: 256)
            guard let print = try? MoireFootprint(snapshot: scene, level: entry.level, look: look, view: view) else {
                return
            }
            var modes: [[String: Double]] = []
            for high in [false, true] {
                let light: MoireSceneLight = MoireSceneLight(entry, setting, Model.truth(entry.level, setting),
                                                             look: look, high: high, view: view, breath: 1)
                var top: [Double] = [Double](repeating: -1, count: print.shapes.count)
                for sample in print.samples where sample.shape >= 0 {
                    let linear: RGB = light.opaque(sample, print.shapes[sample.shape], fringed: false)
                    top[sample.shape] = max(top[sample.shape], LitShading.luminance(linear))
                }
                var largest: [String: Double] = [:]
                for (place, shape) in print.shapes.enumerated() where top[place] >= 0 {
                    var name: String = "\(shape.surface)"
                    if shape.surface == .post { name += " \(shape.code)/\(entry.level.layerCount)" }
                    largest[name] = max(largest[name] ?? 0, top[place])
                }
                modes.append(largest)
            }
            box.set(index, modes)
        }
        let rows: [[[String: Double]]] = box.all()
        try #require(rows.count == work.count)
        var result: [[String: Double]] = [[:], [:]]
        for row in rows {
            for (mode, largest) in row.enumerated() {
                for (name, value) in largest { result[mode][name] = max(result[mode][name] ?? 0, value) }
            }
        }
        return result
    }

    /// FR-001, FR-006: every opaque class of the table is drawn in the eleven frames and its largest light is the one
    /// of data-model.md §Light at rest, so the order of the light follows the meaning; a used pip has at least 2.4
    /// times the light of a free one (R2).
    @Test func lightFollowsMeaning() throws {
        let table: [(names: [MoireSurface], normal: Double, high: Double)] = [
            ([.star], 0.76, 0.76), ([.stray], 0.42, 0.50), ([.rod], 0.30, 0.30), ([.fault], 0.25, 0.25),
            ([.raised, .consoleGlyph, .lockBall, .lockCube, .usedPip, .diamond], 0.20, 0.11),
            ([.ring, .redMark, .tag, .hoop, .redHoop], 0.16, 0.105), ([.mast], 0.12, 0.105), ([.frame], 0.08, 0.08),
            ([.sector, .freePip], 0.08, 0.04), ([.sky, .console], 0.02, 0.01),
        ]
        let light: [[String: Double]] = try Self.classLight()
        for mode in 0..<2 {
            var names: Set<String> = []
            for row in table {
                let limit: Double = mode == 0 ? row.normal : row.high
                for surface in row.names {
                    let value: Double = light[mode]["\(surface)"] ?? -1
                    names.insert("\(surface)")
                    #expect(abs(value - limit) <= 1e-6, "mode \(mode) \(surface): \(value), not \(limit)")
                }
            }
            var posts: Int = 0
            for (name, value) in light[mode] where !names.contains(name) {
                #expect(name.hasPrefix("post "), "\(name)")
                let numbers: [Double] = name.dropFirst(5).split(separator: "/").compactMap { Double($0) }
                guard numbers.count == 2 else { continue }
                posts += 1
                let share: Double = (numbers[0] / numbers[1]) * (numbers[0] / numbers[1])
                let limit: Double = mode == 0 ? 0.02 + 0.08 * share : 0.01 + 0.09 * share
                #expect(value <= limit + 1e-9, "mode \(mode) \(name): \(value), at most \(limit)")
            }
            #expect(posts >= 5)
            let used: Double = light[mode]["usedPip"] ?? 0
            #expect(used >= 2.4 * (light[mode]["freePip"] ?? 1), "mode \(mode)")
        }
    }

    /// FR-001, FR-002: the 24 classes at three normals (facing, slanted with increased contrast, zero length) equal the
    /// literals of the model's twin; over five palettes, both modes and 27 normals no channel leaves 0 … 1 or is no
    /// number; the backdrop runs from its middle to the shared rim and is black with increased contrast.
    @Test func everyClassHasItsLight() {
        let look: MoireLook = Measure.look(0)
        #expect(MoireSurface.allCases.count == 24)
        let cases: [(name: String, normal: RGB, high: Bool, palette: MoirePalette, values: [[Double]])] = [
            ("facing", RGB(0, 0, 1), false, .dusk, Self.facing),
            ("slanted", RGB(-0.6, -0.48, 0.64), true, .ember, Self.slanted),
            ("degenerate", .zero, false, .aurora, Self.degenerate),
        ]
        for item in cases {
            #expect(item.values.count == 24)
            for surface in MoireSurface.allCases where surface.rawValue < item.values.count {
                let value: [Double] = item.values[surface.rawValue]
                let found: RGB = Self.shade(surface, item.normal, item.palette, high: item.high, look: look, breath: 1)
                let error: Double = Self.difference(found, RGB(value[0], value[1], value[2]))
                #expect(error <= 1e-9, "\(item.name) \(surface): \(found), not \(value)")
            }
        }
        var top: Double = 0
        var problems: [String] = []
        for palette in MoirePalette.allCases {
            for high in [false, true] {
                for index in 0..<27 {
                    let normal: RGB = RGB(Double(index % 3 - 1), Double(index / 3 % 3 - 1), Double(index / 9 - 1))
                    for surface in MoireSurface.allCases {
                        let c: RGB = Self.shade(surface, normal, palette, high: high, look: look, breath: 1.05)
                        let isGood: Bool = c.x >= 0 && c.y >= 0 && c.z >= 0 && c.x <= 1 && c.y <= 1 && c.z <= 1
                        if !isGood { problems.append("\(palette) \(surface) \(normal): \(c)") }
                        top = max(top, c.x, c.y, c.z)
                    }
                }
            }
            let q: RGB = MoireShading.backdropColour(q: 0, look: look, palette: palette, increasedContrast: false)
            let rim: RGB = MoireShading.backdropColour(q: 1, look: look, palette: palette, increasedContrast: false)
            let place: Int = Self.paletteNames.firstIndex(of: palette.rawValue) ?? 0
            #expect(Self.difference(q, Self.inners[place]) <= 1e-12)
            #expect(Self.difference(rim, RGB(0.002, 0.002, 0.004)) <= 1e-12)
            #expect(MoireShading.backdropColour(q: 0, look: look, palette: palette, increasedContrast: true) == .zero)
        }
        #expect(problems.isEmpty, "\(Self.sample(problems))")
        // The largest channel is a star's at its highest breath: 0.951, ember (model).
        #expect(abs(top - 0.951225) <= 1e-5, "\(top)")
    }

    /// The colour of `surface` as the model's literals take it: layer 1 of three, two of three lattices on a post, half
    /// the fringe, and the authored direction to the viewer.
    static func shade(_ surface: MoireSurface, _ normal: RGB, _ palette: MoirePalette, high: Bool, look: MoireLook,
                      breath: Double) -> RGB {
        let viewer: RGB = RGB(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6))
        let colours: [RGB] = look.colours(palette)
        let levels: MoireLevels = look.levels(increasedContrast: high)
        var inputs: MoireShadeInputs = MoireShadeInputs(normal: normal, toViewer: viewer, light: look.light)
        inputs.colour = colours[1]
        inputs.firstColour = colours[0]
        inputs.starLight = colours[4]
        inputs.fringe = 0.5 * levels.fringeLevel
        inputs.postShare = 2.0 / 3
        inputs.breath = breath
        return MoireShading.colour(surface, inputs: inputs, look: look, levels: levels)
    }

    // MARK: The moiré (T-R03G2205-015)

    /// SC-002: over the 200 start and target scenes the weight is 1 within 1e-9 at the 510 stars and at no other whole
    /// point of the board, the ring one step outside the sky included, where 228 points would shine without the cells'
    /// limit; 33 starts have no star.
    @Test func fringeIsOneExactlyAtTheStars() {
        let found: MoireLookMeasure.Fringe = Measure.fringe
        #expect(found.stars == 510 && found.ones == 510 && found.wrong == 0, "\(found.ones) \(found.wrong)")
        #expect(found.ring == 228 && found.dark == 33, "\(found.ring) \(found.dark)")
    }

    /// SC-002: at 16 places per unit over the whole board the weight stays at 0.487 or less (model 0.4648) where no
    /// nearest whole point is a star, and is 0 beyond the sky's cells; at the crossings of 5 targets and 16 starts it
    /// is at most 0.25. May take some seconds in a debug build: it makes the shared sweep.
    @Test func fringeStaysLowElsewhere() {
        let found: MoireLookMeasure.Fringe = Measure.fringe
        #expect(found.other <= 0.487 && abs(found.other - 0.4648) <= 0.0001, "\(found.other)")
        #expect(found.beyond == 0 && found.low >= 0 && found.high <= 1 + 1e-9, "\(found.beyond) \(found.high)")
        #expect(found.targets == 5 && found.starts == 16, "\(found.targets) \(found.starts)")
        #expect(found.crossing <= 0.25 + 1e-9 && found.crossing > 0.2499, "\(found.crossing)")
    }

    /// Counterexample 1: mo-066's target has six places between the points where whole lines of all layers cross. The
    /// plain product is 1 there, as at a star; the weight is at most 0.25. The lit board stays at 0.16 at every
    /// variety.
    @Test func crossingsAreNoPools() throws {
        let look: MoireLook = Measure.look(0)
        let entry: Entry = try Self.entry("mo-066")
        #expect(entry.target == Fixtures.setting("6/3,2/3,2/3"))
        let crossings: [MoireCrossing] = Model.crossings(entry.level, entry.target)
        #expect(crossings.count == 6 && crossings.contains(MoireCrossing(x: 1, y: 3, d: 2)))
        #expect(Model.truth(entry.level, entry.target).stars.count == 7)
        for q in crossings {
            let x: Double = Double(q.x) / Double(q.d)
            let y: Double = Double(q.y) / Double(q.d)
            let plain: Double = MoireShading.product(level: entry.level, setting: entry.target, x: x, y: y)
            let weight: Double = MoireShading.fringe(level: entry.level, setting: entry.target, x: x, y: y, look: look)
            #expect(abs(plain - 1) <= 1e-9 && weight <= 0.25 + 1e-9, "\(q): \(plain) \(weight)")
        }
        for palette in MoirePalette.allCases {
            for glow in [0.8, 1.0, 1.2] {
                var inputs: MoireShadeInputs = MoireShadeInputs(normal: RGB(0, 0, 1), toViewer: RGB(0.3, 0.3, 0.9),
                                                                light: look.light)
                inputs.starLight = look.colours(palette)[4]
                inputs.fringe = look.levels.fringeLevel * glow
                let lum: Double = LitShading.luminance(MoireShading.colour(.sky, inputs: inputs, look: look,
                                                                           levels: look.levels))
                #expect(lum <= 0.16 + 1e-9 && abs(lum - (0.02 + 0.115 * glow)) <= 1e-6, "\(palette) \(glow) \(lum)")
            }
        }
    }

    // MARK: Lines (T-R03G2205-019)

    /// The light of a line of 0.09 units and `pixels` pixels at 64 positions between the pixel centres that it crosses
    /// at `degrees`; with a hard edge the count of centres inside it.
    static func lineLight(_ rule: MoireLineRule, pixels: Double, degrees: Double, hard: Bool) -> [Double] {
        let step: Double = sin(degrees * Double.pi / 180)
        let g: Double = 0.09 / pixels
        let width: Double = rule.width(world: 0.09, unitsPerPixel: g)
        let fade: Double = rule.fade(world: 0.09, unitsPerPixel: g)
        var sums: [Double] = []
        for phase in 0..<64 {
            var sum: Double = 0
            for n in -12...12 {
                let distance: Double = abs((Double(n) + Double(phase) / 64) * step) * g
                if hard {
                    sum += distance < 0.045 ? 1 : 0
                } else {
                    sum += fade * MoireLineRule.edge(width: width, distance: distance, unitsPerPixel: g)
                }
            }
            sums.append(sum)
        }
        return sums
    }

    static let lineWidths: [Double] = [0.55, 0.75, 1.0, 1.33]
    static let lineDirections: [Double] = [90, 63.43, 45, 26.57]

    /// SC-003: the light of a line changes by at most 10 % (8.95 %, model) while it moves across the pixels, for four
    /// widths and four directions; its width, fade and middle opacity run on without a jump while the distance grows.
    @Test func lineLightIsSteady() {
        let look: MoireLook = Measure.look(0)
        let rule: MoireLineRule = MoireLineRule(pixels: look.linePixels, limit: look.lineLimit,
                                                fadeFloor: look.fadeFloor)
        var worst: Double = 0
        for pixels in Self.lineWidths {
            for degrees in Self.lineDirections {
                let sums: [Double] = Self.lineLight(rule, pixels: pixels, degrees: degrees, hard: false)
                let most: Double = sums.max() ?? 0
                worst = max(worst, (most - (sums.min() ?? 0)) / most)
            }
        }
        #expect(worst <= 0.10 && abs(worst - 0.0895) <= 0.0001, "\(worst)")
        // g from 0.01 to 0.30 in steps of 0.0005; the steepest fade is 0.09 ÷ 1.25 ÷ 0.072², 13.9 per unit.
        var last: [Double] = []
        var jump: Double = 0
        var faintest: Double = 1
        for index in 20...600 {
            let g: Double = Double(index) * 0.0005
            let width: Double = rule.width(world: 0.09, unitsPerPixel: g)
            let fade: Double = rule.fade(world: 0.09, unitsPerPixel: g)
            let middle: Double = look.barAlpha * fade * MoireLineRule.edge(width: width, distance: 0, unitsPerPixel: g)
            let next: [Double] = [width, fade, middle]
            for (a, b) in zip(last, next) { jump = max(jump, abs(a - b)) }
            last = next
            faintest = min(faintest, middle)
        }
        #expect(jump <= 0.0075, "\(jump)")
        #expect(faintest >= 0.51 - 1e-12, "\(faintest)")
        // Total where a pixel spans nothing: the line keeps its width and is whole inside it.
        #expect(rule.width(world: 0.09, unitsPerPixel: 0) == 0.09 && rule.fade(world: 0.09, unitsPerPixel: 0) == 1)
        #expect(MoireLineRule.edge(width: 0.09, distance: 0.01, unitsPerPixel: 0) == 1)
    }

    /// Counterexample 3: with a hard edge the same line of 0.55 pixels lights one pixel centre and then none, straight,
    /// at 63.4 and at 45 degrees (model).
    @Test func aHardLineComesAndGoes() {
        let rule: MoireLineRule = MoireLineRule(pixels: 1.25, limit: 0.30, fadeFloor: 0.6)
        for degrees in Self.lineDirections.prefix(3) {
            let sums: [Double] = Self.lineLight(rule, pixels: 0.55, degrees: degrees, hard: true)
            #expect(sums.min() == 0 && sums.max() == 1, "\(degrees)")
        }
    }

    /// World units per pixel across (nx, ny) at `p`, from central differences of the projection.
    static func measuredUnits(_ view: MoireView, _ p: Vec3, nx: Double, ny: Double) -> Double {
        let lens: MoireFootprintLens = MoireFootprintLens(view: view)
        let h: Double = 1e-4
        let left: MoireFootprintLens.Point = lens.point(p - Vec3(h, 0, 0))
        let right: MoireFootprintLens.Point = lens.point(p + Vec3(h, 0, 0))
        let below: MoireFootprintLens.Point = lens.point(p - Vec3(0, h, 0))
        let above: MoireFootprintLens.Point = lens.point(p + Vec3(0, h, 0))
        let a: Vec2 = Vec2((right.x - left.x) / (2 * h), (right.y - left.y) / (2 * h))
        let b: Vec2 = Vec2((above.x - below.x) / (2 * h), (above.y - below.y) / (2 * h))
        let det: Double = a.x * b.y - a.y * b.x
        return hypot(nx * b.y - ny * a.y, ny * a.x - nx * b.x) / abs(det)
    }

    /// The clip w of `p` over the focal length: the plain pixel size, written again.
    static func pixel(_ view: MoireView, _ p: Vec3) -> Double {
        1 / MoireFootprintLens(view: view).point(p).near / (Double(view.height) / 2 / tan(view.camera.fovY / 2))
    }

    /// FR-003: of the 909 bars of the 100 targets 761, 423 and 0 are widened at the three sizes and 1, 0 and 0 stop at
    /// the limit; every other bar keeps 0.09, no middle is fainter than 0.51 and no two strips of a layer touch. An
    /// edge-on plane gives at most 0.30. Then the vertex rules of rings, masts, caps, bars and balls.
    @Test func barsAreWidenedOnlyWhenThin() throws {
        let sizes: [(width: Int, height: Int)] = [(256, 256), (390, 844), (1_170, 2_532)]
        var widened: [Int] = []
        var limited: [Int] = []
        for size in sizes {
            let found: MoireLookMeasure.Bars = Measure.bars(width: size.width, height: size.height)
            #expect(found.count == 909 && found.excess == 0)
            #expect(found.opacity >= 0.51 - 1e-12, "\(found.opacity)")
            #expect(found.strip < 1 / 5.0.squareRoot(), "\(found.strip)")
            widened.append(found.widened)
            limited.append(found.limited)
        }
        #expect(widened == [761, 423, 0] && limited == [1, 0, 0], "\(widened) \(limited)")

        // Edge on: the eye lies in the plane of the bars.
        let look: MoireLook = Measure.look(0)
        let side: OrbitCamera = OrbitCamera(target: Vec3(0, 0, 0.3), distance: 10, yaw: Double.pi / 2, pitch: 0)
        let flat: MoireView = MoireView(camera: side, width: 256, height: 256)
        let rule: MoireLineRule = MoireLineRule(pixels: look.linePixels, limit: look.lineLimit,
                                                fadeFloor: look.fadeFloor)
        for way in [Vec2(1, 0), Vec2(0, 1), Vec2(0.6, 0.8)] {
            for z in [0.3, 0.3001] {
                let g: Double = flat.unitsPerPixel(at: Vec3(0.5, 0.5, z), nx: way.x, ny: way.y)
                let width: Double = rule.width(world: 0.09, unitsPerPixel: g)
                #expect(g.isFinite && width >= 0.09 && width <= 0.30, "\(way) \(z): \(g) \(width)")
            }
        }

        // The vertex rules, over all targets and sizes.
        var problems: [String] = []
        var rings: [[Int]] = []
        for size in sizes {
            var count: [Int] = [0, 0, 0, 0]
            for (index, scene) in Measure.targets.enumerated() {
                let level: Level = Fixtures.entries[index].level
                let view: MoireView = MoireView(snapshot: scene, width: size.width, height: size.height)
                problems += try Self.markProblems(level, scene, view, look, &count)
                problems += try Self.starProblems(level, scene, view, look)
            }
            rings.append(count)
        }
        #expect(problems.isEmpty, "\(Self.sample(problems))")
        // Rings, rings widened, frames widened, either at the limit 0.16 (model).
        #expect(rings == [[312, 256, 56, 79], [312, 92, 22, 0], [312, 0, 0, 0]], "\(rings)")
        var lattice: [String] = []
        for index in Fixtures.pinnedIndices { lattice += try Self.latticeProblems(Fixtures.entries[index], look) }
        #expect(lattice.isEmpty, "\(Self.sample(lattice))")
    }

    /// The runs of `part` at rest: the vertices and the code of each.
    static func runs(_ part: MoireScenePart, _ scene: MoireSceneSnapshot, _ level: Level) throws
        -> [(range: Range<Int>, code: Int)] {
        let kept: Set<MoirePoint> = MoirePartCodes.kept(level: level, lower: scene.setting, upper: scene.setting)
        let runs: [VertexCodeRun] = try #require(MoirePartCodes.runs(part, snapshot: scene, level: level, kept: kept))
        var start: Int = 0
        var result: [(range: Range<Int>, code: Int)] = []
        for run in runs {
            result.append((start..<(start + run.count), run.code))
            start += run.count
        }
        return result
    }

    /// Marks: the outer edge stays and the ring is max(own width, min(0.16, 1.25 pixels)) wide. Adds to `count` the
    /// rings, the widened rings, the widened frames and those at the limit.
    static func markProblems(_ level: Level, _ scene: MoireSceneSnapshot, _ view: MoireView, _ look: MoireLook,
                             _ count: inout [Int]) throws -> [String] {
        guard let part = Fixtures.part(scene, .marks, 0) else { return ["\(level.id): no marks"] }
        let state: MoirePartState = MoirePartState(part: part, snapshot: scene, level: level)
        let points: [MoirePoint] = Model.targets(level) + Model.forbidden(level)
        var problems: [String] = []
        for (place, run) in try runs(part, scene, level).enumerated() {
            let outer: Double = run.code == 0 ? 0.38 : 0.40
            let centre: Vec3 = Model.place(level, points[place], z: 0)
            let limit: Double = min(0.16, 1.25 * pixel(view, centre))
            let width: Double = max(outer - 0.30, limit)
            for vertex in run.range {
                let p: Vec3 = part.mesh.positions[vertex]
                let q: Vec3 = MoireShading.moved(p, code: run.code, state: state, view: view, look: look)
                let old: Double = hypot(p.x - centre.x, p.y - centre.y)
                let new: Double = hypot(q.x - centre.x, q.y - centre.y)
                let expected: Double = old > outer - 0.02 ? outer : outer - width
                if abs(new - expected) > 1e-9 || q.z != p.z { problems.append("\(level.id) mark \(place): \(new)") }
            }
            count[0] += run.code == 0 ? 1 : 0
            if limit > outer - 0.30 { count[1 + run.code] += 1 }
            count[3] += limit == 0.16 ? 1 : 0
        }
        return problems
    }

    /// Stars: a mast grows to 1.25 pixels, a star to min(0.40, short side ÷ 64 pixels), a ball or cube to 0.75 of that,
    /// with the pixel at each vertex's own height (contract); nothing shrinks and no height changes.
    static func starProblems(_ level: Level, _ scene: MoireSceneSnapshot, _ view: MoireView,
                             _ look: MoireLook) throws -> [String] {
        guard let part = Fixtures.part(scene, .stars, 0) else { return ["\(level.id): no stars"] }
        let state: MoirePartState = MoirePartState(part: part, snapshot: scene, level: level)
        let points: [MoirePoint] = Model.truth(level, scene.setting).stars
        let radii: [Double] = [0.035, 0.26, 0.13, 0.13 * 2.0.squareRoot()]
        var problems: [String] = []
        for (place, run) in try runs(part, scene, level).enumerated() {
            for vertex in run.range {
                let p: Vec3 = part.mesh.positions[vertex]
                let centre: Vec3 = Model.place(level, points[place / 2], z: p.z)
                let unit: Double = pixel(view, centre)
                var size: Double = 1.25 * unit / 2
                if run.code > 0 {
                    size = min(0.40, Double(min(view.width, view.height)) / 64 * unit) * (run.code == 1 ? 1 : 0.75)
                }
                let scale: Double = max(1, size / radii[run.code])
                let expected: Vec3 = Vec3(centre.x + (p.x - centre.x) * scale, centre.y + (p.y - centre.y) * scale, p.z)
                let q: Vec3 = MoireShading.moved(p, code: run.code, state: state, view: view, look: look)
                if (q - expected).length > 1e-9 { problems.append("\(level.id) star \(place) code \(run.code)") }
            }
        }
        return problems
    }

    /// Bars and balls of a target at 256 × 256 on detail rows 0 … 3.
    static func latticeProblems(_ entry: Entry, _ look: MoireLook) throws -> [String] {
        var problems: [String] = []
        for tier in 0..<4 {
            let scene: MoireSceneSnapshot = try MoireObservatorySceneCompiler.compile(
                entry.level, setting: entry.target, tier: tier)
            let view: MoireView = MoireView(snapshot: scene, width: 256, height: 256)
            for part in scene.parts where part.kind == .grating {
                let state: MoirePartState = MoirePartState(part: part, snapshot: scene, level: entry.level)
                let name: String = "\(entry.level.id) tier \(tier) layer \(part.index) "
                for run in try runs(part, scene, entry.level) {
                    let points: [Vec3] = Array(part.mesh.positions[run.range])
                    let found: [String]
                    switch run.code {
                    case 0: found = barProblems(points, state, view, look)
                    case 1: found = ballProblems(points, state, view, look, outline: tier < 2 ? 0.8436 : 0.9239)
                    default:
                        found = points.filter {
                            MoireShading.moved($0, code: 2, state: state, view: view, look: look) != $0
                        }.map { "tag moved \($0)" }
                    }
                    problems += found.map { name + $0 }
                }
            }
        }
        return problems
    }

    /// The middle of the box of `points`.
    static func middle(_ points: [Vec3]) -> Vec3 {
        var low: Vec3 = points[0]
        var high: Vec3 = points[0]
        for p in points {
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
        }
        return (low + high) * 0.5
    }

    /// One bar: every vertex lies (width + g) ÷ 2 to its side of the line, with g as differences of the projection give
    /// it on the middle plane; the opacity is 0 there and 0.85 times the fade in the middle.
    static func barProblems(_ points: [Vec3], _ state: MoirePartState, _ view: MoireView,
                            _ look: MoireLook) -> [String] {
        let m: Vec2 = Vec2(state.normal.x, state.normal.y) / hypot(state.normal.x, state.normal.y)
        let centre: Vec3 = middle(points)
        var problems: [String] = []
        for p in points {
            let q: Vec3 = MoireShading.moved(p, code: 0, state: state, view: view, look: look)
            let line: SIMD4<Double> = MoireShading.lineValues(p, code: 0, state: state, view: view, look: look)
            let offset: Double = m.x * (q.x - centre.x) + m.y * (q.y - centre.y)
            let foot: Vec3 = Vec3(q.x - m.x * offset, q.y - m.y * offset, Model.plane(state.index))
            let units: Double = measuredUnits(view, foot, nx: m.x, ny: m.y)
            let g: Double = line.z
            if abs(g - units) > 1e-5 * units { problems.append("bar g \(g), not \(units)") }
            let half: Double = (max(0.09, min(0.30, 1.25 * g)) + g) / 2
            if abs(abs(offset) - half) > 1e-9 || abs(line.x - offset) > 1e-9 || q.z != p.z {
                problems.append("strip \(offset), not \(half)")
            }
            let rim: Double = MoireShading.gratingOpacity(code: 0, line: line, state: state, look: look)
            let core: SIMD4<Double> = SIMD4<Double>(0, 0, g, line.w)
            let full: Double = MoireShading.gratingOpacity(code: 0, line: core, state: state, look: look)
            let fade: Double = max(0.6, min(1, 0.09 / (1.25 * g)))
            if abs(rim) > 1e-9 || abs(full - 0.85 * fade) > 1e-9 { problems.append("bar light \(rim) \(full)") }
        }
        return problems
    }

    /// The least distance from the origin to an edge of the convex outline of `points`, which surround it.
    static func reach(_ points: [Vec2]) -> Double {
        let sorted: [Vec2] = points.sorted { $0.x != $1.x ? $0.x < $1.x : $0.y < $1.y }
        var least: Double = .infinity
        for side in [1.0, -1.0] {
            var chain: [Vec2] = []
            for p in sorted {
                while chain.count > 1 {
                    let a: Vec2 = chain[chain.count - 2]
                    let b: Vec2 = chain[chain.count - 1]
                    if ((b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)) * side > 1e-12 { break }
                    chain.removeLast()
                }
                chain.append(p)
            }
            for i in 1..<max(1, chain.count) {
                let a: Vec2 = chain[i - 1]
                let b: Vec2 = chain[i]
                least = min(least, abs(a.x * b.y - a.y * b.x) / hypot(b.x - a.x, b.y - a.y))
            }
        }
        return least
    }

    /// One ball: the disc r + g ÷ 2 lies inside its moved mesh, whose outline reaches `outline` of the drawn radius
    /// before the inset 0.84 (model: 0.8436 on rows 0 and 1, 0.9239 on rows 2 and 3); the opacity is half at r.
    static func ballProblems(_ points: [Vec3], _ state: MoirePartState, _ view: MoireView, _ look: MoireLook,
                             outline: Double) -> [String] {
        let m: Vec2 = Vec2(state.normal.x, state.normal.y) / hypot(state.normal.x, state.normal.y)
        let c: Vec3 = middle(points)
        let g: Double = measuredUnits(view, Vec3(c.x, c.y, Model.plane(state.index)), nx: m.x, ny: m.y)
        let radius: Double = max(0.07, min(0.15, 0.9 * g))
        var problems: [String] = []
        var moved: [Vec2] = []
        for p in points {
            let q: Vec3 = MoireShading.moved(p, code: 1, state: state, view: view, look: look)
            let line: SIMD4<Double> = MoireShading.lineValues(p, code: 1, state: state, view: view, look: look)
            moved.append(Vec2(q.x - c.x, q.y - c.y))
            if abs(line.z - g) > 1e-5 * g { problems.append("ball g \(line.z), not \(g)") }
            if hypot(line.x - q.x + c.x, line.y - q.y + c.y) > 1e-9 { problems.append("ball line") }
        }
        let share: Double = reach(moved) / (radius + g / 2)
        if share < 1 || abs(share * 0.84 - outline) > 0.0005 { problems.append("disc \(share * 0.84)") }
        let edge: SIMD4<Double> = SIMD4<Double>(radius, 0, g, 0)
        let half: Double = MoireShading.gratingOpacity(code: 1, line: edge, state: state, look: look)
        if abs(half - 0.425) > 1e-9 { problems.append("ball light \(half)") }
        return problems
    }

    // MARK: Tooth and change (T-R03G2205-023)

    /// SC-004: one sector of every offset dial of the 200 scenes reaches in to 0.14 P, the one at the offset's angle;
    /// everything else of the dial stays. At all 1,136 places the tooth is at least 1.6 times as long as a low sector
    /// (1.616, model) and 3.5 points long on 390 × 844 (3.65), and its corners stay outside the glyph's. On the front
    /// face its light is at least 2.4 times that of a low sector, in both modes (R3).
    @Test func toothMarksTheOffset() throws {
        let look: MoireLook = Measure.look(0)
        let found: MoireLookMeasure.Tooth = Measure.tooth
        #expect(found.places == 1_136 && found.error <= 1e-12, "\(found.places) \(found.error)")
        #expect(found.ratio >= 1.6 && abs(found.ratio - 1.616) <= 0.001, "\(found.ratio)")
        #expect(found.points >= 3.5 && abs(found.points - 3.65) <= 0.01, "\(found.points)")

        let entries: [Entry] = Fixtures.entries
        let box: MoireIndexBox<[String]> = MoireIndexBox(count: 2 * entries.count)
        MoireParallel.run(2 * entries.count) { (index: Int) in
            let entry: Entry = entries[index % entries.count]
            let setting: MoireSetting = index < entries.count ? entry.level.startSetting : entry.target
            let store: MoireSceneStore = MoireSceneStore.levels[index % entries.count]
            box.set(index, Self.toothProblems(entry.level, setting, store, look))
        }
        let problems: [String] = box.all().flatMap { $0 }
        #expect(box.all().count == 200 && problems.isEmpty, "\(Self.sample(problems))")

        for palette in MoirePalette.allCases {
            for high in [false, true] {
                for layer in 0..<4 {
                    var inputs: MoireShadeInputs = MoireShadeInputs(
                        normal: RGB(0, 0, 1), toViewer: RGB(cos(0.35) * sin(0.6), sin(0.35), cos(0.35) * cos(0.6)),
                        light: look.light)
                    inputs.colour = look.colours(palette)[layer]
                    let levels: MoireLevels = look.levels(increasedContrast: high)
                    let tooth: RGB = MoireShading.colour(.raised, inputs: inputs, look: look, levels: levels)
                    let low: RGB = MoireShading.colour(.sector, inputs: inputs, look: look, levels: levels)
                    let ratio: Double = LitShading.luminance(tooth) / LitShading.luminance(low)
                    #expect(ratio >= 2.4 && abs(ratio - (high ? 2.75 : 2.5)) <= 0.001, "\(palette) \(layer) \(ratio)")
                }
            }
        }
    }

    /// The problems of the moved dials of one scene on tier 3.
    static func toothProblems(_ level: Level, _ setting: MoireSetting, _ store: MoireSceneStore,
                              _ look: MoireLook) -> [String] {
        guard let scene = store.scene(setting, tier: 3) else {
            return ["\(level.id): no scene"]
        }
        let view: MoireView = MoireView(snapshot: scene, width: 390, height: 844)
        let p: Double = Model.pitch(level)
        var problems: [String] = []
        for part in scene.parts where part.kind == .dial {
            let k: Int = part.index
            let name: String = "\(level.id) dial \(k)"
            let state: MoirePartState = MoirePartState(part: part, snapshot: scene, level: level)
            let raised: Int = 9 + setting.offsets[k]
            if state.raisedOffset != raised || state.raisedRotation != setting.rotations[k]
                || state.locked != level.locked.contains(k) { problems.append(name + " state") }
            guard let runs = try? runs(part, scene, level) else { return [name + " runs"] }
            let centre: Vec3 = Model.dialCentre(level, k, offset: true)
            let angle: Double = 2 * Double.pi * Double(setting.offsets[k]) / Double(level.periods[k])
            for run in runs {
                var least: Double = .infinity
                var most: Double = 0
                var way: Vec2 = Vec2(0, 0)
                for vertex in run.range {
                    let old: Vec3 = part.mesh.positions[vertex]
                    let new: Vec3 = MoireShading.moved(old, code: run.code, state: state, view: view, look: look)
                    let isMoved: Bool = run.code == raised && hypot(old.x - centre.x, old.y - centre.y) < 0.32 * p
                    if !isMoved && new != old { problems.append(name + " code \(run.code) moved") }
                    if new.z != old.z { problems.append(name + " height") }
                    let radius: Double = hypot(new.x - centre.x, new.y - centre.y)
                    least = min(least, radius)
                    most = max(most, radius)
                    if isMoved { way += Vec2(new.x - centre.x, new.y - centre.y) }
                }
                if run.code == raised {
                    let off: Double = abs(sin(angle) * way.y - cos(angle) * way.x) / max(1e-12, hypot(way.x, way.y))
                    if abs(least - 0.14 * p) > 1e-9 || off > 1e-9 || way.x * sin(angle) + way.y * cos(angle) <= 0 {
                        problems.append(name + ": tooth at \(least / p), \(off) off its angle")
                    }
                } else if run.code == 15 && most >= 0.14 * p {
                    problems.append(name + ": glyph to \(most / p)")
                }
            }
        }
        return problems
    }

    /// SC-005: over the 391 witness edits and the lengths 22 … 27 all 59,823 frames of an edit equal, bit for bit, the
    /// mirrored frame of its undo, and the rule written again within 1e-12; 204 turns (62 by 18.4° and 142 by 26.6°)
    /// and 187 slides; no edit of a locked layer; a length of 17 or 61 gives nil. The part states of both sides are
    /// equal too, for every edit at length 22.
    @Test func editsAreMirrored() {
        let found: MoireLookMeasure.Changes = Measure.changes
        #expect(found.edits == 391 && found.frames == 59_823 && found.unequal == 0, "\(found.frames) \(found.unequal)")
        #expect(found.small == 62 && found.large == 142 && found.odd == 0 && found.slides == 187)
        #expect(found.locked == 0 && found.badLengths == 0 && found.rule <= 1e-12, "\(found.rule)")
        let entries: [Entry] = Fixtures.entries
        let witnesses: [[MoireSetting]] = Fixtures.witnesses
        let box: MoireIndexBox<[String]> = MoireIndexBox(count: entries.count)
        MoireParallel.run(entries.count) { (index: Int) in
            box.set(index, Self.stateProblems(entries[index].level, witnesses[index],
                                              MoireSceneStore.levels[index]))
        }
        let problems: [String] = box.all().flatMap { $0 }
        #expect(box.all().count == 100 && problems.isEmpty, "\(Self.sample(problems))")
    }

    /// The problems of the part states of both sides of every edit in `settings`, 23 frames each.
    static func stateProblems(_ level: Level, _ settings: [MoireSetting], _ store: MoireSceneStore) -> [String] {
        let look: MoireLook = Measure.look(0)
        var problems: [String] = []
        for step in 1..<max(1, settings.count) {
            let name: String = "\(level.id) step \(step)"
            guard let forth = MoireChange(level: level, from: settings[step - 1], to: settings[step]),
                  let back = MoireChange(level: level, from: settings[step], to: settings[step - 1]),
                  let lower = store.scene(forth.lower, tier: 3),
                  let upper = store.scene(forth.upper, tier: 3) else {
                problems.append(name + ": no change")
                continue
            }
            if forth.lower != back.lower || forth.upper != back.upper || forth.forward == back.forward
                || forth.turn != back.turn || forth.slide != back.slide { problems.append(name + ": stored order") }
            for i in 0...22 {
                guard let a = forth.frame(i, of: 22, look: look), let b = back.frame(22 - i, of: 22, look: look) else {
                    problems.append(name + ": no frame \(i)")
                    continue
                }
                for (scene, side) in [(lower, MoireSide.lower), (upper, MoireSide.upper)] {
                    for part in scene.parts {
                        let isGrating: Bool = part.kind == .grating && part.index == forth.layer
                        let isJudged: Bool = part.kind == .stars || part.kind == .verdict || part.kind == .board
                        guard isGrating || isJudged else { continue }
                        let s: MoirePartState = MoirePartState(part: part, snapshot: scene, level: level, side: side,
                                                               change: forth, frame: a)
                        let t: MoirePartState = MoirePartState(part: part, snapshot: scene, level: level, side: side,
                                                               change: back, frame: b)
                        if s != t || !follows(s, a, forth, isLower: side == .lower) {
                            problems.append(name + " \(part.kind) \(side) frame \(i)")
                        }
                    }
                }
            }
        }
        return problems
    }

    /// Whether state `s` of one side holds what the contract says for frame `f`: motion, weight and tag of the changing
    /// grating, the share of the stars, and that of a verdict that changes; a share below 0.02 is stored as 0, since
    /// nothing is drawn then.
    static func follows(_ s: MoirePartState, _ f: MoireChangeFrame, _ change: MoireChange, isLower: Bool) -> Bool {
        let motion: Double = isLower ? f.lowerMotion : f.upperMotion
        let raw: Double = isLower ? f.lowerStars : f.upperStars
        let share: Double = raw < 0.02 ? 0 : raw
        let isTurn: Bool = change.turn != 0
        guard s.mix == f.progress else { return false }
        switch s.kind {
        case .grating:
            return s.turn == (isTurn ? motion : 0) && s.slide == (isTurn ? 0 : motion)
                && s.weight == (isLower ? f.lowerWeight : f.upperWeight) && s.tagWeight == (isLower ? 0 : 1)
        case .stars: return s.share == share
        case .verdict: return change.sameVerdict ? (isLower || s.share == 1) : s.share == share
        default: return s.share == 1 && s.weight == 1
        }
    }

    /// SC-005: over the witness edits 674 stars come, 420 go and 80 stay; none is drawn before share 0.6 or after 0.4;
    /// 256 edits keep their verdict. At length 22 what goes is gone at frame 10, what comes starts at frame 13, and no
    /// share moves by more than 0.167 in a frame. A part whose share is below 0.02 is not drawn.
    @Test func starsWaitForTheLattice() throws {
        let look: MoireLook = Measure.look(0)
        let found: MoireLookMeasure.Changes = Measure.changes
        #expect(found.come == 674 && found.go == 420 && found.stay == 80,
                "\(found.come) \(found.go) \(found.stay)")
        #expect(found.early == 0 && found.late == 0 && found.verdicts == 256, "\(found.verdicts)")
        let entry: Entry = try Self.entry("mo-001")
        let settings: [MoireSetting] = Fixtures.walk(entry.level, from: entry.level.startSetting, entry.moves)
        let change: MoireChange = try #require(MoireChange(level: entry.level, from: settings[0], to: settings[1]))
        let scene: MoireSceneSnapshot = try MoireObservatorySceneCompiler.compile(entry.level, setting: change.upper,
                                                                                 tier: 3)
        var goes: [Double] = []
        var comes: [Double] = []
        for i in 0...22 {
            let frame: MoireChangeFrame = try #require(change.frame(i, of: 22, look: look))
            goes.append(change.forward ? frame.lowerStars : frame.upperStars)
            comes.append(change.forward ? frame.upperStars : frame.lowerStars)
            for part in scene.parts where part.kind == .stars {
                let state: MoirePartState = MoirePartState(part: part, snapshot: scene, level: entry.level,
                                                           side: .upper, change: change, frame: frame)
                for code in 0..<8 {
                    #expect(MoireFootprint.isDrawn(state, code: code) == (code < 4 || frame.upperStars >= 0.02))
                }
            }
        }
        #expect(goes.first == 1 && goes.last == 0 && comes.first == 0 && comes.last == 1)
        #expect(goes.firstIndex { $0 == 0 } == 10 && comes.firstIndex { $0 > 0 } == 13, "\(goes) \(comes)")
        var step: Double = 0
        for i in 1...22 { step = max(step, abs(goes[i] - goes[i - 1]), abs(comes[i] - comes[i - 1])) }
        #expect(abs(step - 0.167103) <= 1e-5, "\(step)")
    }

    /// FR-007: nil for equal settings, two layers, both dials of one layer, and settings of another level; every pair
    /// of rotations turns by −90° … 90° with 90° positive, every pair of offsets slides by half a period or less, half
    /// a period toward the higher offset. The gratings are drawn far to near from both sides of the planes, the
    /// changing layer's lower one first.
    @Test func onlyOneLayerMoves() throws {
        let level: Level = try Fixtures.wide()
        let start: MoireSetting = level.startSetting
        #expect(MoireChange(level: level, from: start, to: start) == nil)
        var rotations: [Int] = level.rotations
        rotations[0] = 1
        rotations[1] = 1
        let two: MoireSetting = MoireSetting(rotations: rotations, offsets: level.offsets)
        #expect(MoireChange(level: level, from: start, to: two) == nil)
        #expect(MoireChange(level: level, from: start, to: Self.setting(level, 0, rotation: 1, offset: 1)) == nil)
        let small: Level = try Fixtures.fxSmall()
        #expect(MoireChange(level: small, from: start, to: Self.setting(level, 0, rotation: 1)) == nil)
        #expect(MoireChange(level: level, from: small.startSetting, to: start) == nil)

        for a in 0..<8 {
            for b in (a + 1)..<max(8, a + 1) {
                let change: MoireChange = try #require(MoireChange(
                    level: level, from: Self.setting(level, 2, rotation: b), to: Self.setting(level, 2, rotation: a)))
                #expect(change.layer == 2 && !change.forward && change.slide == 0)
                #expect(change.lower.rotations[2] == a && change.upper.rotations[2] == b)
                let m: (a: Int, b: Int) = Model.normals[a]
                let n: (a: Int, b: Int) = Model.normals[b]
                var angle: Double = atan2(Double(n.b), Double(n.a)) - atan2(Double(m.b), Double(m.a))
                if angle > Double.pi / 2 + 1e-9 { angle -= Double.pi }
                if m.a * n.a + m.b * n.b == 0 { angle = Double.pi / 2 }
                #expect(abs(change.turn - angle) <= 1e-12, "\(a) to \(b): \(change.turn)")
            }
        }
        for layer in 0..<4 {
            let period: Int = level.periods[layer]
            let normal: (a: Int, b: Int) = Model.normals[level.rotations[layer]]
            let length: Double = hypot(Double(normal.a), Double(normal.b))
            for a in 0..<period {
                for b in (a + 1)..<max(period, a + 1) {
                    let change: MoireChange = try #require(MoireChange(
                        level: level, from: Self.setting(level, layer, offset: a),
                        to: Self.setting(level, layer, offset: b)))
                    let steps: Int = 2 * (b - a) <= period ? a - b : period - (b - a)
                    #expect(change.forward && change.turn == 0 && change.lower.offsets[layer] == a)
                    #expect(abs(change.slide - Double(steps) / length) <= 1e-12, "layer \(layer) \(a) to \(b)")
                }
            }
        }

        let turn: MoireChange = try #require(MoireChange(level: level, from: start,
                                                         to: Self.setting(level, 1, rotation: 0)))
        for (z, order) in [(20.0, [0, 1, 2, 3]), (-20.0, [3, 2, 1, 0])] {
            let eye: Vec3 = Vec3(0.5, 0.2, z)
            let rest: [MoireGratingSlot] = MoirePartCodes.gratingOrder(level: level, eye: eye, change: nil)
            #expect(rest == order.map { MoireGratingSlot(layer: $0, side: .single) })
            var expected: [MoireGratingSlot] = []
            for k in order {
                for side in k == 1 ? [MoireSide.lower, .upper] : [.single] {
                    expected.append(MoireGratingSlot(layer: k, side: side))
                }
            }
            #expect(MoirePartCodes.gratingOrder(level: level, eye: eye, change: turn) == expected)
        }
    }

    /// FR-007: in every frame of every witness edit the two gratings of the changing layer have one direction within
    /// 1e-12, and in a slide their lines coincide within 1e-12 of a period. The distances of the lines of a turn differ
    /// (period ÷ |n|), so they are not compared.
    @Test func gratingsStayParallel() {
        let found: MoireLookMeasure.Changes = Measure.changes
        #expect(found.edits == 391 && found.angle <= 1e-12 && found.line <= 1e-12, "\(found.angle) \(found.line)")
    }
}

// MARK: - Altered looks

/// The values of a look as variables, so that a test can alter one and send it through the checked init again.
struct MoireLookFields {
    var tier: Int
    var light: LitLight
    /// The 14 values of each mode in the order of `MoireLevels`.
    var levels: [Double]
    var highLevels: [Double]
    var boardAlbedo: Double, barAlpha: Double, linePixels: Double, lineLimit: Double, fadeFloor: Double
    var capShare: Double, capLimit: Double, toothInner: Double, fringeVeil: Double
    var fringePower: Int
    var windowInner: Double, windowOuter: Double, shimmerAmplitude: Double, rhythmAmplitude: Double
    var beatPeriod: Int
    var changeFrames: Int
    var starOut: Double, starIn: Double
    var palettes: [Palette]
    var backdrops: [RadialGradient]
    var glow: GlowSetting?

    /// The values of `look`.
    init(_ look: MoireLook) {
        tier = look.tier
        light = look.light
        levels = Self.values(look.levels)
        highLevels = Self.values(look.highLevels)
        boardAlbedo = look.boardAlbedo
        barAlpha = look.barAlpha
        linePixels = look.linePixels
        lineLimit = look.lineLimit
        fadeFloor = look.fadeFloor
        capShare = look.capShare
        capLimit = look.capLimit
        toothInner = look.toothInner
        fringeVeil = look.fringeVeil
        fringePower = look.fringePower
        windowInner = look.windowInner
        windowOuter = look.windowOuter
        shimmerAmplitude = look.shimmerAmplitude
        rhythmAmplitude = look.rhythmAmplitude
        beatPeriod = look.beatPeriod
        changeFrames = look.changeFrames
        starOut = look.starOut
        starIn = look.starIn
        palettes = look.palettes
        backdrops = look.backdrops
        glow = look.glow
    }

    /// The 14 values of a mode in order.
    static func values(_ v: MoireLevels) -> [Double] {
        [v.boardCap, v.frameCap, v.postCap, v.mastCap, v.skyCap, v.consoleCap, v.sectorLow, v.barLevel, v.ballLevel,
         v.fringeLevel, v.starLevel, v.strayLevel, v.faultCap, v.rodLevel]
    }

    /// The mode of 14 values.
    static func mode(_ v: [Double]) -> MoireLevels {
        MoireLevels(boardCap: v[0], frameCap: v[1], postCap: v[2], mastCap: v[3], skyCap: v[4], consoleCap: v[5],
                    sectorLow: v[6], barLevel: v[7], ballLevel: v[8], fringeLevel: v[9], starLevel: v[10],
                    strayLevel: v[11], faultCap: v[12], rodLevel: v[13])
    }

    /// The look of these values, checked.
    func make() throws -> MoireLook {
        try MoireLook(tier: tier, light: light, levels: Self.mode(levels), highLevels: Self.mode(highLevels),
                      boardAlbedo: boardAlbedo, barAlpha: barAlpha, linePixels: linePixels, lineLimit: lineLimit,
                      fadeFloor: fadeFloor, capShare: capShare, capLimit: capLimit, toothInner: toothInner,
                      fringeVeil: fringeVeil, fringePower: fringePower, windowInner: windowInner,
                      windowOuter: windowOuter, shimmerAmplitude: shimmerAmplitude, rhythmAmplitude: rhythmAmplitude,
                      beatPeriod: beatPeriod, changeFrames: changeFrames, starOut: starOut, starIn: starIn,
                      palettes: palettes, backdrops: backdrops, glow: glow)
    }
}

// MARK: - Pin

/// The look-digest pin (tasks.md §RECORD rule). Compared in debug only: a digest is never pinned across optimisers.
@Suite("MoireObservatoryLookPinTests") struct MoireObservatoryLookPinTests {
    #if DEBUG
    /// Compares the digest of `MoireLookTable.standard` with the pin; fails while the pin is "RECORD". The probe suite
    /// prints the digest.
    @Test func pinnedLookDigest() {
        #expect(MoireLookTable.standard.digest == MoireObservatoryLookTests.pinnedLookDigest, "the pinned look digest")
    }
    #endif
}
