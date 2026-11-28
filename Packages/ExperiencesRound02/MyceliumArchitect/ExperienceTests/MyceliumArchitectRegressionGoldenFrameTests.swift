// MyceliumArchitectRegressionGoldenFrameTests — feature 518 (R02-G22-08) T-R02G2208-005 (FR-R02G2208-003, 004;
// SC-R02G2208-003; clarification Q3). User Story 2. Through the one app's session host, each of the 17 code-only golden
// frames of `MyceliumArchitectGolden.frames` (certified levels 1, 21, 41, 61 and 81 at tiers 0, 1 and 2, each after
// the certified plan's arrangement actions but not the run, the full growth shown; the hero frame: the hero scenario's
// level after the certified plan with the hero pulse shown, tier 0; the failed frame: level 1 after an immediate run,
// the full growth shown, tier 0) is drawn off screen at the frame-check size 1,152 × 768 of `MyceliumArchitectTest`
// with the frame's tier pinned, at the frame's time 0, through the authored camera (no orbit gesture is made). Seed s
// opens level s % 100 + 1, so a frame of level L opens at seed L − 1; the frame's actions go through the adapter
// (`cell.nutrient`, `cell.blocker`, `root.seed`, …; `growth.run` only for the failed frame), then a hero pulse through
// `growth.show [pulse]`. The snapshot the presenter drew equals `MyceliumArchitectGolden.snapshot(frame)` (every field,
// the presentation time 0 in both) and the CPU reference of the same state (`MyceliumArchitectTest.coreAfter`), so the
// rendered frame is the golden one.
//
// The description (`MyceliumArchitectGolden.description`, decoded here into the Core's `Description` through
// `@testable import`) carries the identity, the counts, the values, the 24 palette colours (each the 8-bit sRGB of
// `MyceliumArchitectPalette.all`'s colour of that name) and the 24 materials (`MyceliumArchitectMaterial`, codes 0 …
// 23 with their names); its counts and values are recomputed here from the drawn snapshot, and it puts the root's
// centre, every terminal's centre (terminal order), the first site, the weight gauge plate's left end, the first
// actions bar and the first terminal pip where the test's own CPU projection (`MyceliumArchitectTest.pixel`) puts them,
// within one 1/8-pixel quantum per axis; the root, every terminal, the gauge's left end, the first actions bar and the
// first terminal pip are on screen. The pixels then show them there with the feature-513 tolerances
// (`MyceliumArchitectTest`), each point checked only when it is at least 6 px from every element drawn after it in the
// painter's order (`MyceliumArchitectSceneGeometry.paintOrder`): the described root centre, a pixel within 3 px brighter
// than the backdrop there by 0.15 in luminance; every described terminal centre, when reached brighter by 0.3, when not
// 0.05 from the backdrop; the described first actions bar (lit), a pixel within 3 px with red above blue by 0.08; the
// described gauge left end, a pixel within 3 px 0.05 from the backdrop; the described first terminal pip (a filled disc
// when reached, a hollow ring when not), a pixel 0.05 from the backdrop within the larger of 3 px and the pip's
// projected half diagonal; the described first site (a dashed outline whose centre is empty), when clear and outside
// the glow, a pixel within 0.1 per channel of the site colour within the site's projected half diagonal. The picture
// passes the feature-513 frame checks (`MyceliumArchitectTest.checkFrame`) against the presenter's last snapshot. The
// failed frame also draws the broken mark: points of the broken ring around the unreached terminal clear of every later
// element (`MyceliumArchitectTest.brokenPoints`) and outside the level-0 glow each have, within 1.5 px, a pixel within
// 0.1 per channel of `MyceliumArchitectPalette.broken`. One test for the set, one for the 15 level frames, one for the
// hero frame and one for the failed frame, each well under 10 s. Modelled on `BinaryGardensRegressionGoldenFrameTests`
// (feature 508). Synthetic data, explicit types, plain loops, no sleep, no wall-clock assertion.
#if os(iOS)
import Foundation
@testable import MyceliumArchitectCore
import Testing
@testable import MyceliumArchitectExperience
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath

@MainActor
@Suite(.serialized) struct MyceliumArchitectRegressionGoldenFrameTests {
    typealias Geometry = MyceliumArchitectSceneGeometry
    typealias Snapshot = MyceliumArchitectSceneSnapshot
    typealias Palette = MyceliumArchitectPalette
    typealias Golden = MyceliumArchitectGolden
    typealias Frame = MyceliumArchitectGolden.Frame
    typealias Description = MyceliumArchitectGolden.Description
    typealias Core = MyceliumArchitectExperienceCore

    /// What the pixel checks at the described positions of one golden frame measured.
    struct Described {
        /// Every failed check, in words.
        var misses: [String] = []
        /// Whether the described root centre was measured.
        var root: Bool = false
        /// The described terminal centres measured.
        var terminals: Int = 0
        /// Whether the described first actions bar was measured.
        var bar: Bool = false
        /// Whether the described gauge left end was measured.
        var gauge: Bool = false
        /// Whether the described first terminal pip was measured.
        var pip: Bool = false
        /// Whether the described first site was measured.
        var site: Bool = false

        /// Whether the root or at least one terminal was measured.
        var cap: Bool { root || terminals >= 1 }
    }

    /// The certified levels of the golden set drawn at every tier, one per band (clarification Q3).
    static let levels: [Int] = [1, 21, 41, 61, 81]
    /// Positions are described at steps of 1/`quantum` pixel (clarification Q3: 1/8 pixel); one step is the tolerance.
    static let quantum: Int = 8
    /// A rounding allowance on top of one quantum (pixels).
    static let slack: Double = 1e-6
    /// The palette colours described (clarification Q3: 24 today).
    static let paletteCount: Int = 24
    /// The material entries described (clarification Q3: 24 today, codes 0 … 23).
    static let materialCount: Int = 24
    /// The top-level keys of the description, sorted.
    static let topKeys: [String] = [
        "counts", "firstActionsBar", "firstSite", "firstTerminalPip", "gaugeLeft", "height", "level", "materials",
        "name", "palette", "quantum", "root", "terminals", "tier", "values", "width",
    ]

    // MARK: Frames

    /// The golden frames of `level` drawn at its tiers (the hero and failed frames excluded), in their fixed order.
    static func tierFrames(level: Int) -> [Frame] {
        var list: [Frame] = []
        for frame in Golden.frames where frame.level == level && frame.name.hasPrefix("level-") {
            list.append(frame)
        }
        return list
    }

    /// The golden frame named `name` (nil when absent).
    static func named(_ name: String) -> Frame? {
        for frame in Golden.frames where frame.name == name { return frame }
        return nil
    }

    /// Opens `frame`'s level (seed level − 1), makes the frame's actions through the adapter, each expected to be
    /// accepted, then shows its pulse (`growth.show [pulse]`) when the frame names one; checks the shown pulse, drawn
    /// with motion.
    static func open(_ session: ExperienceSession, frame: Frame) async throws -> MyceliumArchitectTest.Shell {
        let seed: UInt64 = UInt64(frame.level - 1)
        #expect(Core.levelNumber(forSeed: seed) == frame.level)
        let shell: MyceliumArchitectTest.Shell = try await MyceliumArchitectTest.open(session, seed: seed,
                                                                                      setUp: frame.actions)
        let opened: Core = try MyceliumArchitectTest.core(shell)
        #expect(opened.levelNumber == frame.level, "\(frame.name): seed \(seed) opened level \(opened.levelNumber)")
        #expect(!shell.presenter.reduceMotion, "the golden frames are drawn with motion")
        if let pulse: Int = frame.shownPulse {
            let result: ActionResult = shell.handle(control: "growth.show", values: [Double(pulse)])
            #expect(result == .accepted, "\(frame.name): growth.show [\(pulse)]: \(result.code)")
            try MyceliumArchitectTest.draw(session)
            let shown: Snapshot = try #require(shell.presenter.lastSnapshot, "\(frame.name): no snapshot")
            #expect(shown.shownPulse == pulse, "\(frame.name): pulse \(shown.shownPulse) shown, not \(pulse)")
        }
        return shell
    }

    /// The CPU reference of `frame` without the golden type: the opening of its level with its actions applied and its
    /// pulse shown (when it names one), at the frame's time.
    static func referenceSnapshot(_ frame: Frame) throws -> Snapshot {
        var core: Core = try MyceliumArchitectTest.coreAfter(frame.level, frame.actions)
        if let pulse: Int = frame.shownPulse {
            let result: ActionResult = core.apply(MyceliumArchitectTest.showAction(pulse))
            #expect(result == .accepted, "\(frame.name): growth.show [\(pulse)]: \(result.code)")
        }
        return core.snapshot(time: frame.time)
    }

    /// The description of `frame`, decoded from its JSON; also checks its top-level keys.
    static func description(_ frame: Frame) throws -> Description {
        let data: Data = try Golden.description(frame)
        let parsed: Any = try JSONSerialization.jsonObject(with: data)
        let object: [String: Any] = try #require(parsed as? [String: Any], "\(frame.name): not a JSON object")
        let keys: [String] = object.keys.sorted()
        #expect(keys == Self.topKeys, "\(frame.name): keys \(keys)")
        return try JSONDecoder().decode(Description.self, from: data)
    }

    // MARK: Description checks

    /// The fields of `shown` that differ from `golden`, in words.
    static func snapshotMisses(_ shown: Snapshot, _ golden: Snapshot) -> [String] {
        var misses: [String] = []
        if shown.levelNumber != golden.levelNumber {
            misses.append("level \(shown.levelNumber), golden \(golden.levelNumber)")
        }
        if shown.level != golden.level { misses.append("level rules") }
        if shown.arrangement != golden.arrangement { misses.append("arrangement") }
        if shown.grown != golden.grown { misses.append("grown cells") }
        if shown.grownPulses != golden.grownPulses { misses.append("grown pulses") }
        if shown.parents != golden.parents { misses.append("parents") }
        if shown.pathWeights != golden.pathWeights { misses.append("path weights") }
        if shown.consumed != golden.consumed { misses.append("consumed") }
        if shown.totalWeight != golden.totalWeight { misses.append("weight \(shown.totalWeight)") }
        if shown.terminalPulses != golden.terminalPulses { misses.append("terminal pulses") }
        if shown.pulsesRun != golden.pulsesRun { misses.append("pulses run \(shown.pulsesRun)") }
        if shown.shownPulse != golden.shownPulse {
            misses.append("pulse \(shown.shownPulse), golden \(golden.shownPulse)")
        }
        if shown.fitScale != golden.fitScale { misses.append("fit scale") }
        if shown.failure != golden.failure { misses.append("failure \(String(describing: shown.failure))") }
        if shown.stage != golden.stage { misses.append("stage \(shown.stage), golden \(golden.stage)") }
        if shown.actionsLeft != golden.actionsLeft {
            misses.append("actions left \(shown.actionsLeft), golden \(golden.actionsLeft)")
        }
        if shown.time != golden.time { misses.append("time \(shown.time), golden \(golden.time)") }
        if shown.preview != golden.preview { misses.append("preview") }
        if shown.inspectedCell != golden.inspectedCell { misses.append("inspected cell") }
        if shown.orbit != golden.orbit { misses.append("orbit") }
        if shown.tool != golden.tool { misses.append("tool") }
        if misses.isEmpty && shown != golden { misses.append("an unnamed field") }
        return misses
    }

    /// The broken marks `snapshot` draws, recomputed here: a toxic failure's ring (1), a starved failure's site and
    /// budget end tick (2), an unreached failure's ring (1), an overweight failure's fill past the limit tick (1).
    static func expectedBroken(_ snapshot: Snapshot) -> Int {
        var count: Int = 0
        if Geometry.toxicCell(snapshot) != nil { count += 1 }
        if Geometry.starvedCell(snapshot) != nil { count += 2 }
        if Geometry.unreachedTerminal(snapshot) != nil { count += 1 }
        if Geometry.isOverweight(snapshot) {
            let budget: Int = Swift.max(snapshot.nutrientBudget, 1)
            if Geometry.weightX(snapshot.totalWeight, budget: budget)
                > Geometry.weightX(snapshot.weightLimit, budget: budget) {
                count += 1
            }
        }
        return count
    }

    /// The counts `snapshot` must be described with, by name, computed here from the snapshot and the geometry.
    static func expectedCounts(_ snapshot: Snapshot) -> [String: Int] {
        let level: MyceliumArchitectLevel = snapshot.level
        var grown: Int = 0
        for index in snapshot.grown.indices where snapshot.isShown(index) { grown += 1 }
        var reached: Int = 0
        for index in level.terminals.indices where snapshot.isReached(index) { reached += 1 }
        return [
            "sites": (level.sites ?? []).count, "rocks": level.rocks.count, "toxins": level.toxins.count,
            "fixedNutrients": level.fixedNutrients.count, "placedNutrients": snapshot.arrangement.nutrients.count,
            "blockers": snapshot.arrangement.blockers.count, "seeds": snapshot.arrangement.seeds.count,
            "grownCells": grown, "blooms": Geometry.shownBlooms(snapshot).count, "openTerminals": reached,
            "actionsBarsLit": Geometry.litActions(snapshot), "actionsBars": Swift.max(snapshot.budget, 0),
            "terminalPipsLit": reached, "terminalPips": level.terminals.count, "broken": expectedBroken(snapshot),
        ]
    }

    /// `c` in 8 bits per channel, `[r, g, b]`.
    static func bytes(_ c: Vec4) -> [Int] {
        var result: [Int] = []
        for v in [c.x, c.y, c.z] { result.append(Int((Swift.min(Swift.max(v, 0), 1) * 255).rounded())) }
        return result
    }

    /// The identity, counts, values, colours and materials of `described` against `frame` and `golden`; the misses.
    static func valueMisses(_ described: Description, frame: Frame, golden: Snapshot) -> [String] {
        var misses: [String] = []
        if described.name != frame.name || described.level != frame.level || described.tier != frame.tier {
            misses.append("identity \(described.name) level \(described.level) tier \(described.tier)")
        }
        if described.width != MyceliumArchitectTest.width || described.height != MyceliumArchitectTest.height
            || described.quantum != Self.quantum {
            misses.append("size \(described.width) × \(described.height) quantum \(described.quantum)")
        }
        let expected: [String: Int] = expectedCounts(golden)
        let counts: [(name: String, value: Int)] = described.counts.named
        if counts.count != expected.count { misses.append("\(counts.count) counts, \(expected.count) expected") }
        for count in counts where expected[count.name] != count.value {
            misses.append("count \(count.name) \(count.value), snapshot \(expected[count.name] ?? -1)")
        }
        let values: [(name: String, value: Int)] = [
            ("shownPulse", golden.shownPulse), ("pulsesRun", golden.pulsesRun), ("weight", golden.totalWeight),
            ("weightLimit", golden.weightLimit), ("actionsLeft", golden.actionsLeft),
        ]
        let describedValues: [(name: String, value: Int)] = described.values.named
        for (index, value) in values.enumerated() {
            guard describedValues.indices.contains(index), describedValues[index].name == value.name,
                  describedValues[index].value == value.value else {
                misses.append("value \(value.name): snapshot \(value.value)")
                continue
            }
        }
        if Palette.all.count != Self.paletteCount { misses.append("the palette has \(Palette.all.count) colours") }
        if described.palette.count != Palette.all.count {
            misses.append("\(described.palette.count) colours described, the palette has \(Palette.all.count)")
        }
        for entry in Palette.all where described.palette[entry.name] != bytes(entry.colour) {
            misses.append("colour \(entry.name) \(described.palette[entry.name] ?? []), palette \(bytes(entry.colour))")
        }
        var materials: [(code: Int, name: String)] = []
        for material in MyceliumArchitectMaterial.allCases {
            materials.append((material.rawValue, String(describing: material)))
        }
        if materials.count != Self.materialCount { misses.append("the material table has \(materials.count)") }
        if described.materials.count != materials.count {
            misses.append("\(described.materials.count) materials described, the table has \(materials.count)")
        } else {
            for index in materials.indices {
                let m: MyceliumArchitectGolden.MaterialEntry = described.materials[index]
                if m.code != materials[index].code || m.code != index || m.name != materials[index].name {
                    misses.append("material \(index) is \(m.code) \(m.name), table \(materials[index].code) "
                                  + materials[index].name)
                }
            }
        }
        return misses
    }

    /// The described position `[x, y]` (eighths of a pixel) in pixels; nil for null or malformed.
    static func pixels(_ position: [Int]?) -> SIMD2<Double>? {
        guard let position, position.count == 2 else { return nil }
        let scale: Double = 1 / Double(Self.quantum)
        return SIMD2<Double>(Double(position[0]) * scale, Double(position[1]) * scale)
    }

    /// The reference pixel of world point `point` at 1,152 × 768 (nil when it does not project).
    static func referencePixel(_ point: SIMD3<Double>?) -> SIMD2<Double>? {
        guard let point else { return nil }
        return MyceliumArchitectTest.pixel(point)
    }

    /// Whether `q` is present and inside the 1,152 × 768 picture.
    static func onScreen(_ q: SIMD2<Double>?) -> Bool {
        guard let q else { return false }
        return MyceliumArchitectTest.inside(q, width: MyceliumArchitectTest.width, height: MyceliumArchitectTest.height)
    }

    /// The miss of the described position `described` (eighths) of `name` against the reference pixel of `point`
    /// (within one quantum per axis; both absent agree), and off screen when `required`; nil when it agrees.
    static func positionMiss(_ name: String, described: [Int]?, point: SIMD3<Double>?, required: Bool) -> String? {
        let q: SIMD2<Double>? = pixels(described)
        let p: SIMD2<Double>? = referencePixel(point)
        if q == nil && p == nil {
            return required ? "\(name) is described as absent" : nil
        }
        guard let q, let p else {
            return "\(name) described \(String(describing: q)), reference \(String(describing: p))"
        }
        let tolerance: Double = 1 / Double(Self.quantum) + Self.slack
        if Swift.abs(q.x - p.x) > tolerance || Swift.abs(q.y - p.y) > tolerance {
            return "\(name) described at (\(q.x), \(q.y)), reference (\(p.x), \(p.y))"
        }
        if required && !onScreen(q) { return "\(name) at (\(q.x), \(q.y)) is off screen" }
        return nil
    }

    /// The description check: identity, values and every position agreeing with the CPU reference of `golden` (the
    /// root, every terminal, the gauge's left end, the first actions bar with a budget and the first terminal pip also
    /// on screen). Returns the misses.
    static func descriptionMisses(_ described: Description, frame: Frame, golden: Snapshot) -> [String] {
        var misses: [String] = valueMisses(described, frame: frame, golden: golden)
        let level: MyceliumArchitectLevel = golden.level
        if let miss: String = positionMiss("root", described: described.root,
                                           point: Geometry.centre(level.root, golden), required: true) {
            misses.append(miss)
        }
        if described.terminals.count != level.terminals.count {
            misses.append("\(described.terminals.count) terminals described, level \(level.terminals.count)")
        } else {
            for (index, cell) in level.terminals.enumerated() {
                if let miss: String = positionMiss("terminal \(index)", described: described.terminals[index],
                                                   point: Geometry.centre(cell, golden), required: true) {
                    misses.append(miss)
                }
            }
        }
        let sites: [MyceliumArchitectCell] = level.sites ?? []
        let site: SIMD3<Double>? = sites.isEmpty ? nil : Geometry.centre(sites[0], golden)
        if let miss: String = positionMiss("first site", described: described.firstSite, point: site,
                                           required: false) {
            misses.append(miss)
        }
        let gauge: SIMD3<Double> = SIMD3<Double>(Geometry.plateLeft, Geometry.gaugeY, 0)
        if let miss: String = positionMiss("gauge left end", described: described.gaugeLeft, point: gauge,
                                           required: true) {
            misses.append(miss)
        }
        let bar: SIMD3<Double>? = golden.budget > 0 ? Geometry.actionsBar(0, golden) : nil
        if let miss: String = positionMiss("first actions bar", described: described.firstActionsBar, point: bar,
                                           required: bar != nil) {
            misses.append(miss)
        }
        let pip: SIMD3<Double>? = level.terminals.isEmpty ? nil : Geometry.rowPip(0, count: level.terminals.count)
        if let miss: String = positionMiss("first terminal pip", described: described.firstTerminalPip, point: pip,
                                           required: pip != nil) {
            misses.append(miss)
        }
        return misses
    }

    // MARK: Pixel checks

    /// Whether some pixel within `radius` of `p` is at least 0.05 from the backdrop gradient there in luminance.
    static func offBackdrop(_ rgba: [UInt8], _ p: SIMD2<Double>, radius: Double,
                            sky: MyceliumArchitectTestBackdrop) -> Bool {
        let back: Double = MyceliumArchitectTest.luminance(sky.gradient(x: p.x, y: p.y))
        return MyceliumArchitectTest.anyPixel(
            rgba, near: p, radius: radius, width: MyceliumArchitectTest.width, height: MyceliumArchitectTest.height,
            where: { (c: SIMD3<Double>) -> Bool in
                Swift.abs(MyceliumArchitectTest.luminance(c) - back) >= MyceliumArchitectTest.marginDifference
            })
    }

    /// Whether some pixel within 3 px of `p` is brighter than the backdrop there by `margin` in luminance.
    static func brighter(_ rgba: [UInt8], _ p: SIMD2<Double>, margin: Double,
                         sky: MyceliumArchitectTestBackdrop) -> Bool {
        let floor: Double = MyceliumArchitectTest.luminance(sky.gradient(x: p.x, y: p.y)) + margin
        return MyceliumArchitectTest.anyPixel(
            rgba, near: p, radius: MyceliumArchitectTest.pointRadius, width: MyceliumArchitectTest.width,
            height: MyceliumArchitectTest.height,
            where: { (c: SIMD3<Double>) -> Bool in MyceliumArchitectTest.luminance(c) >= floor })
    }

    /// The largest pixel distance from the projection of `centre` to the projections of the corners of the board-plane
    /// square of half side `half` around it (0 when it does not project).
    static func projectedHalfDiagonal(_ centre: SIMD3<Double>, half: Double) -> Double {
        guard let a: SIMD2<Double> = MyceliumArchitectTest.pixel(centre) else { return 0 }
        var best: Double = 0
        for corner in MyceliumArchitectTest.square(centre, half: half) {
            guard let b: SIMD2<Double> = MyceliumArchitectTest.pixel(corner) else { continue }
            let d: SIMD2<Double> = b - a
            best = Swift.max(best, (d.x * d.x + d.y * d.y).squareRoot())
        }
        return best
    }

    /// The pixel check at the described positions on `rgba` (drawn from `snapshot` at `tier`) with the feature-513
    /// tolerances (see the file header); every point only when it is clear of every element drawn after it.
    static func describedPixelMisses(_ rgba: [UInt8], _ described: Description, snapshot: Snapshot,
                                     tier: Int) -> Described {
        let width: Int = MyceliumArchitectTest.width
        let height: Int = MyceliumArchitectTest.height
        let clearance: Double = MyceliumArchitectTest.clearance
        var result: Described = Described()
        let layout: MyceliumArchitectTestLayout = MyceliumArchitectTest.layout(snapshot, tier: tier, width: width,
                                                                               height: height)
        guard let sky: MyceliumArchitectTestBackdrop = MyceliumArchitectTest.backdrop(width: width, height: height)
        else {
            result.misses.append("an empty target")
            return result
        }
        if let p: SIMD2<Double> = pixels(described.root), onScreen(p), let rank: Int = layout.rank(.root, 0),
           layout.isClear(p, after: rank, clearance: clearance) {
            result.root = true
            if !brighter(rgba, p, margin: MyceliumArchitectTest.rootMargin, sky: sky) {
                let c: SIMD3<Double> = MyceliumArchitectTest.centre(rgba, p)
                result.misses.append("described root at (\(p.x), \(p.y)) is \(c), not 0.15 above the backdrop")
            }
        }
        for index in described.terminals.indices {
            guard let p: SIMD2<Double> = pixels(described.terminals[index]), onScreen(p),
                  let rank: Int = layout.rank(.terminal, index),
                  layout.isClear(p, after: rank, clearance: clearance) else { continue }
            result.terminals += 1
            let passed: Bool
            if snapshot.isReached(index) {
                passed = brighter(rgba, p, margin: MyceliumArchitectTest.reachedMargin, sky: sky)
            } else {
                passed = offBackdrop(rgba, p, radius: MyceliumArchitectTest.pointRadius, sky: sky)
            }
            if !passed {
                let c: SIMD3<Double> = MyceliumArchitectTest.centre(rgba, p)
                let rule: String = snapshot.isReached(index) ? "0.3 above the backdrop" : "0.05 from the backdrop"
                result.misses.append("described terminal \(index) at (\(p.x), \(p.y)) is \(c), not " + rule)
            }
        }
        if Geometry.litActions(snapshot) > 0, let p: SIMD2<Double> = pixels(described.firstActionsBar), onScreen(p),
           let rank: Int = layout.rank(.actions, 0), layout.isClear(p, after: rank, clearance: clearance) {
            result.bar = true
            let found: Bool = MyceliumArchitectTest.anyPixel(rgba, near: p, radius: MyceliumArchitectTest.pointRadius,
                                                             width: width, height: height,
                                                             where: MyceliumArchitectTest.isCopper)
            if !found {
                let c: SIMD3<Double> = MyceliumArchitectTest.centre(rgba, p)
                result.misses.append("described first actions bar at (\(p.x), \(p.y)) is \(c), not red above blue")
            }
        }
        if let p: SIMD2<Double> = pixels(described.gaugeLeft), onScreen(p), let rank: Int = layout.rank(.gauge, 0),
           layout.isClear(p, after: rank, clearance: clearance) {
            result.gauge = true
            if !offBackdrop(rgba, p, radius: MyceliumArchitectTest.pointRadius, sky: sky) {
                result.misses.append("described gauge left end at (\(p.x), \(p.y)) is backdrop-coloured")
            }
        }
        let terminals: Int = snapshot.level.terminals.count
        if terminals > 0, let p: SIMD2<Double> = pixels(described.firstTerminalPip), onScreen(p),
           let rank: Int = layout.rank(.pip, 0), layout.isClear(p, after: rank, clearance: clearance) {
            result.pip = true
            let reach: Double = projectedHalfDiagonal(Geometry.rowPip(0, count: terminals), half: Geometry.pipHalf)
            let radius: Double = Swift.max(MyceliumArchitectTest.pointRadius, reach)
            if !offBackdrop(rgba, p, radius: radius, sky: sky) {
                let c: SIMD3<Double> = MyceliumArchitectTest.centre(rgba, p)
                result.misses.append("described first terminal pip at (\(p.x), \(p.y)) is \(c): no pixel within "
                                     + "\(radius) px is 0.05 from the backdrop")
            }
        }
        let sites: [MyceliumArchitectCell] = snapshot.level.sites ?? []
        if let first: MyceliumArchitectCell = sites.first, let p: SIMD2<Double> = pixels(described.firstSite),
           onScreen(p), let rank: Int = layout.rank(.site, 0), layout.isClear(p, after: rank, clearance: clearance),
           layout.glow.distance(p) >= clearance {
            result.site = true
            let centre: SIMD3<Double> = Geometry.centre(first, snapshot)
            let radius: Double = projectedHalfDiagonal(centre, half: Geometry.siteHalf * snapshot.fitScale) + 1
            let site: SIMD3<Double> = MyceliumArchitectTest.rgb(Palette.site)
            let found: Bool = MyceliumArchitectTest.anyPixel(
                rgba, near: p, radius: radius, width: width, height: height,
                where: { (c: SIMD3<Double>) -> Bool in
                    MyceliumArchitectTest.channelDistance(c, site) <= MyceliumArchitectTest.colourTolerance
                })
            if !found {
                result.misses.append("described first site at (\(p.x), \(p.y)): no pixel within \(radius) px is "
                                     + "the site colour")
            }
        }
        return result
    }

    /// Pins `frame`'s tier, renders the 1,152 × 768 still at the frame's time, compares the shown snapshot with the
    /// golden one and the CPU reference, runs the description check, the pixel check at the described positions and
    /// the feature-513 frame checks against the presenter's last snapshot; every issue names the frame. Returns the
    /// still, the shown snapshot and what the described checks measured.
    static func check(_ frame: Frame, session: ExperienceSession, shell: MyceliumArchitectTest.Shell) throws
        -> (rgba: [UInt8], shown: Snapshot, report: MyceliumArchitectCheckReport, described: Described) {
        MyceliumArchitectTest.pin(session, shell, tier: frame.tier)
        let rgba: [UInt8] = try MyceliumArchitectTest.still(session, time: frame.time)
        let shown: Snapshot = try #require(shell.presenter.lastSnapshot, "\(frame.name): no snapshot")
        let golden: Snapshot = try Golden.snapshot(frame)
        #expect(golden.time == frame.time, "\(frame.name): the golden time is \(golden.time)")
        #expect(golden.preview == nil && golden.inspectedCell == nil,
                "\(frame.name): the golden frame previews and inspects nothing")
        let differences: [String] = Self.snapshotMisses(shown, golden)
        #expect(differences.isEmpty, "\(frame.name): the shown snapshot differs from the golden one: \(differences)")
        let reference: Snapshot = try Self.referenceSnapshot(frame)
        let referenceDifferences: [String] = Self.snapshotMisses(shown, reference)
        #expect(referenceDifferences.isEmpty,
                "\(frame.name): the shown snapshot differs from the CPU reference: \(referenceDifferences)")
        #expect(shell.presenter.fallbackReason == nil, "\(frame.name): \(shell.presenter.fallbackReason ?? "")")
        #expect(shell.presenter.tierLog.last?.tier == frame.tier, "\(frame.name): drawn tier")
        let described: Description = try Self.description(frame)
        let misses: [String] = Self.descriptionMisses(described, frame: frame, golden: golden)
        #expect(misses.isEmpty, "\(frame.name): description \(misses.prefix(6))")
        let pixels: Described = Self.describedPixelMisses(rgba, described, snapshot: shown, tier: frame.tier)
        #expect(pixels.misses.isEmpty, "\(frame.name): \(pixels.misses.prefix(4))")
        #expect(pixels.cap, "\(frame.name): neither the described root nor a described terminal is clear")
        #expect(pixels.gauge, "\(frame.name): the described gauge left end is not clear")
        #expect(pixels.pip, "\(frame.name): the described first terminal pip is not clear")
        if Geometry.litActions(shown) > 0 {
            #expect(pixels.bar, "\(frame.name): the described first actions bar is not clear")
        }
        let report: MyceliumArchitectCheckReport = MyceliumArchitectTest.checkFrame(
            rgba, snapshot: shown, tier: frame.tier, "golden \(frame.name)")
        print("mycelium-architect golden \(frame.name): pulse \(shown.shownPulse) of \(shown.pulsesRun), actions left "
              + "\(shown.actionsLeft) of \(shown.budget), stage \(shown.stage); described root \(pixels.root), "
              + "terminals \(pixels.terminals) of \(described.terminals.count), bar \(pixels.bar), gauge "
              + "\(pixels.gauge), pip \(pixels.pip), site \(pixels.site)")
        return (rgba, shown, report, pixels)
    }

    // MARK: Tests

    /// The golden set has 17 frames with unique names: three tiers per checked level sharing the certified plan's
    /// arrangement actions (never the run) and the full growth, the hero frame (the hero scenario's level, tier 0, the
    /// certified plan, the hero pulse) and the failed frame (level 1, tier 0, an immediate run), all at time 0; each
    /// golden snapshot is the CPU reference's; the level frames are open with a winning predicted run; the failed frame
    /// has failed with at least one broken mark described.
    @Test func theGoldenSetHasSeventeenFrames() throws {
        let frames: [Frame] = Golden.frames
        #expect(frames.count == 17)
        #expect(Golden.width == MyceliumArchitectTest.width)
        #expect(Golden.height == MyceliumArchitectTest.height)
        #expect(Golden.quantum == Self.quantum)
        #expect(Self.levels == MyceliumArchitectTest.levels)
        #expect(Self.levels == Golden.levels)
        #expect(Palette.all.count == Self.paletteCount, "the palette has 24 named colours")
        #expect(MyceliumArchitectMaterial.allCases.count == Self.materialCount, "the material table has 24 entries")
        var names: [String] = []
        for entry in Palette.all { names.append(entry.name) }
        #expect(names == Golden.colourNames, "the described colour names")
        for frame in frames {
            #expect(frame.time == 0, "\(frame.name): time \(frame.time)")
            let digest: String = try Golden.digest(frame)
            #expect(digest.count == 64, "\(frame.name): digest \(digest)")
            let golden: Snapshot = try Golden.snapshot(frame)
            let reference: Snapshot = try Self.referenceSnapshot(frame)
            let message: String = "\(frame.name): the golden snapshot is the CPU reference's: "
                + "\(Self.snapshotMisses(golden, reference))"
            #expect(golden == reference, Comment(rawValue: message))
            #expect(golden.levelNumber == frame.level, "\(frame.name): level \(golden.levelNumber)")
        }
        for level in Self.levels {
            let tiers: [Frame] = Self.tierFrames(level: level)
            #expect(tiers.count == 3, "level \(level) has three tier frames")
            let plan: [MyceliumArchitectAction] = try MyceliumArchitectTest.certifiedPlan(level)
            var tierIndex: Int = 0
            for frame in tiers {
                #expect(frame.tier == tierIndex, "\(frame.name): tier \(frame.tier), not \(tierIndex)")
                #expect(frame.actions == plan, "\(frame.name): the frames make the certified plan")
                #expect(!frame.actions.contains(.run), "\(frame.name): the level frames never run")
                #expect(frame.shownPulse == nil, "\(frame.name): the full growth is shown")
                let golden: Snapshot = try Golden.snapshot(frame)
                #expect(golden.stage == .playing && !golden.isWon, "\(frame.name): the level is still open")
                #expect(golden.failure == nil, "\(frame.name): the predicted run wins")
                #expect(golden.shownPulse == golden.pulsesRun, "\(frame.name): pulse \(golden.shownPulse)")
                #expect(golden.actionsLeft == golden.budget - plan.count,
                        "\(frame.name): actions left \(golden.actionsLeft) of \(golden.budget)")
                tierIndex += 1
            }
            // All tiers of a level share every position, count and value.
            if tiers.count == 3 {
                let first: Description = try Self.description(tiers[0])
                for frame in tiers.dropFirst() {
                    let other: Description = try Self.description(frame)
                    let same: Bool = other.root == first.root && other.terminals == first.terminals
                        && other.firstSite == first.firstSite && other.gaugeLeft == first.gaugeLeft
                        && other.firstActionsBar == first.firstActionsBar
                        && other.firstTerminalPip == first.firstTerminalPip && other.counts == first.counts
                        && other.values == first.values
                    #expect(same, "\(frame.name): the tier frames share every position, count and value")
                }
            }
        }
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        let hero: Frame = try #require(Self.named("hero"), "no hero frame in the golden set")
        #expect(hero.level == heroLevel && hero.tier == 0, "hero: level \(hero.level) tier \(hero.tier)")
        let heroPlan: [MyceliumArchitectAction] = try MyceliumArchitectTest.certifiedPlan(heroLevel)
        #expect(hero.actions == heroPlan, "hero: the certified plan")
        #expect(hero.shownPulse == Core.heroPulse(heroLevel), "hero: the hero pulse")
        let failed: Frame = try #require(Self.named("failed"), "no failed frame in the golden set")
        #expect(failed.level == Golden.failedLevel && failed.tier == 0 && failed.actions == [.run],
                "failed: level \(failed.level) tier \(failed.tier) actions \(failed.actions)")
        let failedSnapshot: Snapshot = try Golden.snapshot(failed)
        #expect(failedSnapshot.stage == .failed && failedSnapshot.failure != nil, "failed: \(failedSnapshot.stage)")
        let failedDescription: Description = try Self.description(failed)
        #expect(failedDescription.counts.broken >= 1, "failed: \(failedDescription.counts.broken) broken marks")
        var unique: Set<String> = []
        for frame in frames { unique.insert(frame.name) }
        #expect(unique.count == 17, "frame names are unique")
    }

    /// The 15 level frames render as their golden snapshots and descriptions say; every tier measures a cap, the
    /// gauge's left end, the first terminal pip and the first actions bar (described and by the feature-513 checks) on
    /// every level.
    @Test func everyLevelFrameMatchesItsDescription() async throws {
        var caps: [Int] = [0, 0, 0]
        var gauges: [Int] = [0, 0, 0]
        var pips: [Int] = [0, 0, 0]
        var bars: [Int] = [0, 0, 0]
        var sites: [Int] = [0, 0, 0]
        for level in Self.levels {
            let frames: [Frame] = Self.tierFrames(level: level)
            #expect(frames.count == 3, "level \(level): \(frames.count) tier frames")
            guard let first: Frame = frames.first else { continue }
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            // The three tier frames share their actions and growth: open once, then draw each tier.
            let shell: MyceliumArchitectTest.Shell = try await Self.open(session, frame: first)
            for frame in frames {
                #expect(frame.actions == first.actions && frame.shownPulse == first.shownPulse,
                        "\(frame.name): the tier frames share their actions and pulse")
                let measured = try Self.check(frame, session: session, shell: shell)
                guard frame.tier >= 0 && frame.tier < 3 else { continue }
                caps[frame.tier] += measured.report.capChecked && measured.described.cap ? 1 : 0
                gauges[frame.tier] += measured.report.marginChecked && measured.described.gauge ? 1 : 0
                pips[frame.tier] += measured.described.pip ? 1 : 0
                bars[frame.tier] += measured.report.barChecked && measured.described.bar ? 1 : 0
                sites[frame.tier] += measured.described.site ? 1 : 0
            }
            session.qualityPin = 0
        }
        print("mycelium-architect golden level frames: caps measured per tier \(caps), gauges \(gauges), pips "
              + "\(pips), bars \(bars), sites \(sites)")
        for tier in 0..<3 {
            #expect(caps[tier] == Self.levels.count, "tier \(tier): a cap measured on \(caps[tier]) of 5 levels")
            #expect(gauges[tier] == Self.levels.count,
                    "tier \(tier): the gauge measured on \(gauges[tier]) of 5 levels")
            #expect(pips[tier] == Self.levels.count, "tier \(tier): the first pip measured on \(pips[tier]) of 5")
            #expect(bars[tier] == Self.levels.count, "tier \(tier): the first bar measured on \(bars[tier]) of 5")
        }
    }

    /// The hero frame (the hero scenario's level after the certified plan, the hero pulse shown, tier 0) renders as
    /// described.
    @Test func theHeroFrameMatchesItsDescription() async throws {
        let hero: Frame = try #require(Self.named("hero"), "no hero frame in the golden set")
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let opening: Core = try Core.opening(number: hero.level)
        let shell: MyceliumArchitectTest.Shell = try await Self.open(session, frame: hero)
        let arranged: Core = try MyceliumArchitectTest.core(shell)
        if !hero.actions.isEmpty {
            #expect(arranged.play.arrangement != opening.play.arrangement, "the hero actions change the arrangement")
        }
        let measured = try Self.check(hero, session: session, shell: shell)
        if let pulse: Int = hero.shownPulse {
            #expect(measured.shown.shownPulse == pulse, "hero: pulse \(measured.shown.shownPulse), not \(pulse)")
        }
        session.qualityPin = 0
    }

    /// The failed frame (level 1 after an immediate run, the full growth shown, tier 0) renders as described and draws
    /// the broken mark: every point of the broken element clear of every later element and outside the level-0 glow
    /// has, within 1.5 px, a pixel within 0.1 per channel of the broken colour.
    @Test func theFailedFrameMatchesItsDescriptionAndDrawsTheBrokenMark() async throws {
        let failed: Frame = try #require(Self.named("failed"), "no failed frame in the golden set")
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: MyceliumArchitectTest.Shell = try await Self.open(session, frame: failed)
        let core: Core = try MyceliumArchitectTest.core(shell)
        #expect(core.play.stage == .failed, "failed: \(core.play.stage)")
        let measured = try Self.check(failed, session: session, shell: shell)
        let shown: Snapshot = measured.shown
        let described: Description = try Self.description(failed)
        #expect(described.counts.broken == Self.expectedBroken(shown) && described.counts.broken >= 1,
                "failed: \(described.counts.broken) broken marks described")
        // The broken points come from the level-2 layout; the elements after a terminal, the toxins and the gauge are
        // the same at every tier (fuzz and spores are drawn before them), so only the level-0 glow is excluded here.
        let layout: MyceliumArchitectTestLayout = MyceliumArchitectTest.layout(shown, tier: failed.tier)
        var points: [SIMD2<Double>] = []
        for point in MyceliumArchitectTest.brokenPoints(shown)
            where layout.glow.distance(point) >= MyceliumArchitectTest.clearance {
            points.append(point)
        }
        #expect(!points.isEmpty, "failed: no point of the broken element is clear at tier \(failed.tier)")
        var marked: Int = 0
        for point in points {
            let red: Bool = MyceliumArchitectTest.anyPixel(measured.rgba, near: point,
                                                           radius: MyceliumArchitectTest.markRadius,
                                                           width: MyceliumArchitectTest.width,
                                                           height: MyceliumArchitectTest.height,
                                                           where: MyceliumArchitectTest.isBroken)
            if red {
                marked += 1
            } else {
                let seen: SIMD3<Double> = MyceliumArchitectTest.centre(measured.rgba, point)
                Issue.record("failed: the broken mark at (\(point.x), \(point.y)) is \(seen), not the broken colour")
            }
        }
        print("mycelium-architect golden failed: \(String(describing: shown.failure)), broken points marked "
              + "\(marked) of \(points.count)")
        session.qualityPin = 0
    }
}
#endif
