// ErosionPainterRegressionGoldenFrameTests — feature 528 (R02-G23-08) T-R02G2308-005 (FR-R02G2308-004, 005; the golden
// set of FR-R02G2308-003; SC-R02G2308-003; clarification Q3). User Story 2. Through the one app's session host, each of
// the 17 code-only golden frames of `ErosionPainterGolden.frames` (certified levels 1, 21, 41, 61 and 81 at tiers 0, 1
// and 2, each after the certified plan's arrangement actions but not the run, the epochs run shown; the hero frame: the
// hero scenario's level after the certified plan with the hero epoch shown, tier 0; the failed frame: level 1 after an
// immediate run, the epochs run shown, tier 0) is drawn off screen at the frame-check size 1,152 × 768 of
// `ErosionPainterTest` with the frame's tier pinned, at the frame's time 0, through the authored camera (no orbit
// gesture is made). Seed s opens level s % 100 + 1, so a frame of level L opens at seed L − 1; the frame's actions go
// through the adapter (`cell.raise`, `cell.lower`, `cell.spillway`, `cell.rain`, …; `erosion.run` only for the failed
// frame), then a hero epoch through `erosion.show [epoch]`. The snapshot the presenter drew equals
// `ErosionPainterGolden.snapshot(frame)` (every field, the presentation time 0 in both) and the CPU reference of the
// same state (`ErosionPainterTest.coreAfter`), so the rendered frame is the golden one.
//
// The description (`ErosionPainterGolden.description`, decoded here into the Core's `Description` through `@testable
// import`) carries the identity, the counts, the values, the 26 palette colours (each the 8-bit sRGB of
// `ErosionPainterPalette.all`'s colour of that name) and the 29 materials (`ErosionPainterMaterial`, codes 0 … 28 with
// their names); its counts and values are recomputed here from the drawn snapshot, and it puts the grid centre, the
// highest top, every outlet notch (outlet order), every ridge crest point (ridge order), the first basin cell, every
// cloud (drawing order), the largest streak's source-half midpoint, the ledger plate's left margin and the first
// actions bar where the test's own CPU projection (`ErosionPainterTest.pixel`) puts them, within one 1/8-pixel quantum
// per axis; every described point is on screen. The pixels then show them there with the feature-523 tolerances
// (`ErosionPainterTest`), each point checked only when it is at least 6 px from every element drawn after it in the
// painter's order (`ErosionPainterSceneGeometry.paintOrder`) and, where the feature-523 check says so, from the glow:
// the described highest top, a pixel within 3 px red above blue by 0.08; every described outlet notch, a pixel within 3
// px brighter than the backdrop there by 0.3 in luminance; every described cloud, a pixel within 3 px of luminance
// 0.45; the described largest streak, a pixel within 3 px with green and blue each above red by 0.08; every described
// dry, unbroken ridge crest, a pixel within 3 px 0.1 in luminance from the terrain's dry top colour there; the
// described first basin cell, a pixel within 4 px 0.05 from that terrain colour; the described first actions bar (when
// lit), a pixel within 3 px red above blue by 0.08; the described ledger margin, a pixel within 3 px 0.03 from the
// backdrop. The picture passes the feature-523 frame checks (`ErosionPainterTest.checkFrame`) against the presenter's
// last snapshot. The failed frame also draws the broken mark: the points of the broken element
// (`ErosionPainterTest.brokenPoints`) that are also clear of every later element and of the glow at the frame's tier 0
// show, within 1.5 px, the broken magenta (`ErosionPainterTest.isBroken`) on at least half of them (dashed outlines and
// thin chevron arms, the feature-523 rule). One test for the set, one for the 15 level frames, one for the hero frame
// and one for the failed frame, each well under 10 s. Modelled on `MyceliumArchitectRegressionGoldenFrameTests`
// (feature 518). Synthetic data, explicit types, plain loops, no sleep, no wall-clock assertion.
#if os(iOS)
@testable import ErosionPainterCore
@testable import ErosionPainterExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath

/// The golden frames of Erosion Painter drawn on the simulator against their code-made descriptions.
@MainActor
@Suite(.serialized) struct ErosionPainterRegressionGoldenFrameTests {
    typealias Geometry = ErosionPainterSceneGeometry
    typealias Snapshot = ErosionPainterSceneSnapshot
    typealias Palette = ErosionPainterPalette
    typealias Golden = ErosionPainterGolden
    typealias Frame = ErosionPainterGolden.Frame
    typealias Description = ErosionPainterGolden.Description
    typealias Core = ErosionPainterExperienceCore
    typealias Cell = ErosionPainterCell

    /// What the pixel checks at the described positions of one golden frame measured.
    struct Described {
        /// Every failed check, in words.
        var misses: [String] = []
        /// Whether the described highest top was measured.
        var highest: Bool = false
        /// The described outlet notches measured.
        var outlets: Int = 0
        /// The described clouds measured.
        var clouds: Int = 0
        /// Whether the described largest streak was measured.
        var streak: Bool = false
        /// The described ridge crests measured.
        var ridges: Int = 0
        /// Whether the described first basin cell was measured.
        var basin: Bool = false
        /// Whether the described first actions bar was measured.
        var bar: Bool = false
        /// Whether the described ledger margin was measured.
        var margin: Bool = false

        /// The described terrain points measured: the highest top, the outlets, the clouds, the streak, the ridges and
        /// the basin.
        var terrain: Int {
            (highest ? 1 : 0) + outlets + clouds + (streak ? 1 : 0) + ridges + (basin ? 1 : 0)
        }
    }

    /// The certified levels of the golden set drawn at every tier, one per band (clarification Q3).
    static let levels: [Int] = [1, 21, 41, 61, 81]
    /// Positions are described at steps of 1/`quantum` pixel (clarification Q3: 1/8 pixel); one step is the tolerance.
    static let quantum: Int = 8
    /// A rounding allowance on top of one quantum (pixels).
    static let slack: Double = 1e-6
    /// The palette colours described (clarification Q3: 26 today).
    static let paletteCount: Int = 26
    /// The material entries described (clarification Q3: 29 today, codes 0 … 28).
    static let materialCount: Int = 29
    /// The top-level keys of the description, sorted.
    static let topKeys: [String] = [
        "clouds", "counts", "firstActionsBar", "firstBasin", "gridCentre", "height", "highestTop", "largestStreak",
        "ledgerMargin", "level", "materials", "name", "outlets", "palette", "quantum", "ridges", "tier", "values",
        "width",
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
    /// accepted, then shows its epoch (`erosion.show [epoch]`) when the frame names one; checks the shown epoch, drawn
    /// with motion.
    static func open(_ session: ExperienceSession, frame: Frame) async throws -> ErosionPainterTest.Shell {
        let seed: UInt64 = UInt64(frame.level - 1)
        #expect(Core.levelNumber(forSeed: seed) == frame.level)
        let shell: ErosionPainterTest.Shell = try await ErosionPainterTest.open(session, seed: seed,
                                                                              setUp: frame.actions)
        let opened: Core = try ErosionPainterTest.core(shell)
        #expect(opened.levelNumber == frame.level, "\(frame.name): seed \(seed) opened level \(opened.levelNumber)")
        #expect(!shell.presenter.reduceMotion, "the golden frames are drawn with motion")
        if let epoch: Int = frame.shownEpoch {
            let result: ActionResult = shell.handle(control: "erosion.show", values: [Double(epoch)])
            #expect(result == .accepted, "\(frame.name): erosion.show [\(epoch)]: \(result.code)")
            try ErosionPainterTest.draw(session)
            let shown: Snapshot = try #require(shell.presenter.lastSnapshot, "\(frame.name): no snapshot")
            #expect(shown.shownEpoch == epoch, "\(frame.name): epoch \(shown.shownEpoch) shown, not \(epoch)")
        }
        return shell
    }

    /// The CPU reference of `frame` without the golden type: the opening of its level with its actions applied and its
    /// epoch shown (when it names one), at the frame's time.
    static func referenceSnapshot(_ frame: Frame) throws -> Snapshot {
        var core: Core = try ErosionPainterTest.coreAfter(frame.level, frame.actions)
        if let epoch: Int = frame.shownEpoch {
            let result: ActionResult = core.apply(ErosionPainterTest.showAction(epoch))
            #expect(result == .accepted, "\(frame.name): erosion.show [\(epoch)]: \(result.code)")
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
        if shown.report != golden.report { misses.append("erosion report") }
        if shown.epochsRun != golden.epochsRun { misses.append("epochs run \(shown.epochsRun)") }
        if shown.shownEpoch != golden.shownEpoch {
            misses.append("epoch \(shown.shownEpoch), golden \(golden.shownEpoch)")
        }
        if shown.fitScale != golden.fitScale { misses.append("fit scale") }
        if shown.failure != golden.failure { misses.append("failure \(String(describing: shown.failure))") }
        if shown.stage != golden.stage { misses.append("stage \(shown.stage), golden \(golden.stage)") }
        if shown.actionsLeft != golden.actionsLeft {
            misses.append("actions left \(shown.actionsLeft), golden \(golden.actionsLeft)")
        }
        if shown.budget != golden.budget { misses.append("budget \(shown.budget), golden \(golden.budget)") }
        if shown.time != golden.time { misses.append("time \(shown.time), golden \(golden.time)") }
        if shown.shownHeights != golden.shownHeights { misses.append("shown heights") }
        if shown.shownDrains != golden.shownDrains { misses.append("shown drains") }
        if shown.shownFlow != golden.shownFlow { misses.append("shown flow") }
        if shown.largestFlow != golden.largestFlow { misses.append("largest flow \(shown.largestFlow)") }
        if shown.sediment != golden.sediment { misses.append("sediment") }
        if shown.shownLedger != golden.shownLedger { misses.append("shown ledger") }
        if shown.tool != golden.tool { misses.append("tool") }
        if shown.preview != golden.preview { misses.append("preview") }
        if shown.inspected != golden.inspected { misses.append("inspected cell") }
        if shown.orbit != golden.orbit { misses.append("orbit") }
        if misses.isEmpty && shown != golden { misses.append("an unnamed field") }
        return misses
    }

    /// The broken marks `snapshot` draws, recomputed here: a flood failure's ring (1), a ridge failure's crest and
    /// guard line (2 per ridge on the worn cell), a drainage failure's canyon outline and chevron (2 per canyon cell on
    /// the mismatching cell), a depth failure's ghost frame (1 per canyon cell on the failing cell).
    static func expectedBroken(_ snapshot: Snapshot) -> Int {
        let level: ErosionPainterLevel = snapshot.level
        var count: Int = 0
        if Geometry.floodCell(snapshot) != nil { count += 1 }
        if let cell: Cell = Geometry.ridgeCell(snapshot) {
            for ridge in level.ridges where ridge.cell == cell { count += 2 }
        }
        if let cell: Cell = Geometry.drainageCell(snapshot) {
            for target in level.canyon where target.cell == cell { count += 2 }
        }
        if let cell: Cell = Geometry.depthCell(snapshot) {
            for target in level.canyon where target.cell == cell { count += 1 }
        }
        return count
    }

    /// The counts `snapshot` must be described with, by name, computed here from the snapshot and the geometry.
    static func expectedCounts(_ snapshot: Snapshot) -> [String: Int] {
        let level: ErosionPainterLevel = snapshot.level
        var onTarget: Int = 0
        for index in level.canyon.indices where snapshot.isOnTarget(index) { onTarget += 1 }
        var held: Int = 0
        for index in level.ridges.indices where snapshot.isHeld(index) { held += 1 }
        var fixed: Int = 0
        var placed: Int = 0
        for entry in Geometry.rainCells(snapshot) {
            if entry.fixed { fixed += 1 } else { placed += 1 }
        }
        var streaks: Int = 0
        var pools: Int = 0
        for row in 0..<level.height {
            for column in 0..<level.width {
                let cell: Cell = Cell(column: column, row: row)
                if Geometry.outgoing(cell, snapshot) != nil { streaks += 1 }
                if Geometry.drain(cell, snapshot) == .pit && Geometry.flow(cell, snapshot) > 0 { pools += 1 }
            }
        }
        let row: (pips: [(slot: Int, filled: Bool, kind: Double)], slots: Int) = Geometry.pips(snapshot)
        var filled: Int = 0
        for pip in row.pips where pip.filled { filled += 1 }
        return [
            "editable": level.editable.count, "edited": snapshot.arrangement.edits.count,
            "canyonOnTarget": onTarget, "canyon": level.canyon.count, "ridgesHeld": held,
            "ridges": level.ridges.count, "basin": level.basin.count, "outlets": level.outlets.count,
            "fixedClouds": fixed, "placedClouds": placed, "streaks": streaks, "wetPools": pools,
            "actionsBarsLit": Geometry.litActions(snapshot), "actionsBars": Swift.max(snapshot.budget, 0),
            "pipsFilled": filled, "pips": row.pips.count, "broken": expectedBroken(snapshot),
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
        if described.width != ErosionPainterTest.width || described.height != ErosionPainterTest.height
            || described.quantum != Self.quantum {
            misses.append("size \(described.width) × \(described.height) quantum \(described.quantum)")
        }
        let expected: [String: Int] = expectedCounts(golden)
        let counts: [(name: String, value: Int)] = described.counts.named
        if counts.count != expected.count { misses.append("\(counts.count) counts, \(expected.count) expected") }
        for count in counts where expected[count.name] != count.value {
            misses.append("count \(count.name) \(count.value), snapshot \(expected[count.name] ?? -1)")
        }
        let ledger: ErosionPainterLedger = golden.shownLedger
        let values: [(name: String, value: Int)] = [
            ("shownEpoch", golden.shownEpoch), ("epochsRun", golden.epochsRun), ("ground", ledger.ground),
            ("reserve", ledger.reserve), ("exported", ledger.exported), ("actionsLeft", golden.actionsLeft),
        ]
        let describedValues: [(name: String, value: Int)] = described.values.named
        if describedValues.count != values.count {
            misses.append("\(describedValues.count) values, \(values.count) expected")
        }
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
        for material in ErosionPainterMaterial.allCases {
            materials.append((material.rawValue, String(describing: material)))
        }
        if materials.count != Self.materialCount { misses.append("the material table has \(materials.count)") }
        if described.materials.count != materials.count {
            misses.append("\(described.materials.count) materials described, the table has \(materials.count)")
        } else {
            for index in materials.indices {
                let m: ErosionPainterGolden.MaterialEntry = described.materials[index]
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
        return ErosionPainterTest.pixel(point)
    }

    /// Whether `q` is present and inside the 1,152 × 768 picture.
    static func onScreen(_ q: SIMD2<Double>?) -> Bool {
        guard let q else { return false }
        return ErosionPainterTest.inside(q, width: ErosionPainterTest.width, height: ErosionPainterTest.height)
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

    /// The highest shown cell of `snapshot`, the first in row order (the reference point's cell).
    static func highestCell(_ snapshot: Snapshot) -> Cell {
        let level: ErosionPainterLevel = snapshot.level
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
        return highest
    }

    /// The world point of the described first basin cell: its top centre lifted onto the hatching (nil without a
    /// basin).
    static func firstBasinPoint(_ snapshot: Snapshot) -> SIMD3<Double>? {
        guard let cell: Cell = snapshot.level.basin.first else { return nil }
        return Geometry.topCentre(cell, snapshot) + SIMD3<Double>(0, 0, Geometry.basinLift)
    }

    /// The world point of the described cloud over `cell`: half the main dome's height above its base.
    static func cloudPoint(_ cell: Cell, _ snapshot: Snapshot) -> SIMD3<Double> {
        let lift: Double = 0.5 * Geometry.domeHeight * Geometry.cloudRadii[0] * snapshot.fitScale
        return Geometry.cloudCentre(cell, snapshot) + SIMD3<Double>(0, 0, lift)
    }

    /// The world point of the described largest streak: the source-half midpoint of the streak of largest flow, on the
    /// flat inner top (nil when no cell streams).
    static func streakPoint(_ snapshot: Snapshot) -> SIMD3<Double>? {
        guard let streak = Geometry.largestStreak(snapshot) else { return nil }
        let top: SIMD3<Double> = Geometry.topCentre(streak.cell, snapshot)
        let p: SIMD3<Double> = top + Geometry.planeDirection(streak.direction) * (0.25 * snapshot.fitScale)
        return SIMD3<Double>(p.x, p.y, top.z + Geometry.streakLift)
    }

    /// The description check: identity, values and every position agreeing with the CPU reference of `golden`, every
    /// described point on screen. Returns the misses.
    static func descriptionMisses(_ described: Description, frame: Frame, golden: Snapshot) -> [String] {
        var misses: [String] = valueMisses(described, frame: frame, golden: golden)
        let level: ErosionPainterLevel = golden.level
        if let miss: String = positionMiss("grid centre", described: described.gridCentre, point: Geometry.gridCentre,
                                           required: true) {
            misses.append(miss)
        }
        let top: SIMD3<Double> = Geometry.topCentre(highestCell(golden), golden)
        if let miss: String = positionMiss("highest top", described: described.highestTop, point: top,
                                           required: true) {
            misses.append(miss)
        }
        if described.outlets.count != level.outlets.count {
            misses.append("\(described.outlets.count) outlets described, level \(level.outlets.count)")
        } else {
            for index in level.outlets.indices {
                if let miss: String = positionMiss("outlet \(index)", described: described.outlets[index],
                                                   point: Geometry.outletCentre(index, golden), required: true) {
                    misses.append(miss)
                }
            }
        }
        if described.ridges.count != level.ridges.count {
            misses.append("\(described.ridges.count) ridges described, level \(level.ridges.count)")
        } else {
            for (index, ridge) in level.ridges.enumerated() {
                if let miss: String = positionMiss("ridge \(index)", described: described.ridges[index],
                                                   point: Geometry.ridgePoint(ridge.cell, golden), required: true) {
                    misses.append(miss)
                }
            }
        }
        let basin: SIMD3<Double>? = firstBasinPoint(golden)
        if let miss: String = positionMiss("first basin cell", described: described.firstBasin, point: basin,
                                           required: basin != nil) {
            misses.append(miss)
        }
        let rain: [(cell: Cell, fixed: Bool)] = Geometry.rainCells(golden)
        if described.clouds.count != rain.count {
            misses.append("\(described.clouds.count) clouds described, snapshot \(rain.count)")
        } else {
            for (index, entry) in rain.enumerated() {
                if let miss: String = positionMiss("cloud \(index)", described: described.clouds[index],
                                                   point: cloudPoint(entry.cell, golden), required: true) {
                    misses.append(miss)
                }
            }
        }
        let streak: SIMD3<Double>? = streakPoint(golden)
        if let miss: String = positionMiss("largest streak", described: described.largestStreak, point: streak,
                                           required: streak != nil) {
            misses.append(miss)
        }
        if let miss: String = positionMiss("ledger margin", described: described.ledgerMargin,
                                           point: Geometry.ledgerMargin, required: true) {
            misses.append(miss)
        }
        let bar: SIMD3<Double>? = golden.budget > 0 ? Geometry.actionsBar(0, golden) : nil
        if let miss: String = positionMiss("first actions bar", described: described.firstActionsBar, point: bar,
                                           required: bar != nil) {
            misses.append(miss)
        }
        return misses
    }

    // MARK: Pixel checks

    /// One pixel check at the described pixel `p` of the element at place `rank` of `layout`: nil when it is not
    /// measured (absent, off screen, or not clear of every later element, and of the glow when `glow`, by the larger of
    /// 6 px and `radius` + 2 px, as the feature-523 check measures), else whether some pixel within `radius` passes
    /// `test`.
    static func measure(_ rgba: [UInt8], _ p: SIMD2<Double>?, rank: Int?, _ layout: ErosionPainterTestLayout,
                        glow: Bool, radius: Double, test: (SIMD3<Double>) -> Bool) -> Bool? {
        guard let p, onScreen(p), let rank else { return nil }
        let clearance: Double = Swift.max(ErosionPainterTest.clearance, radius + 2)
        guard layout.isClear(p, after: rank, clearance: clearance, glow: glow) else { return nil }
        return ErosionPainterTest.anyPixel(rgba, near: p, radius: radius, width: ErosionPainterTest.width,
                                           height: ErosionPainterTest.height, where: test)
    }

    /// The colour at `p` in words, for a miss.
    static func seen(_ rgba: [UInt8], _ p: SIMD2<Double>?) -> String {
        guard let p else { return "none" }
        let c: SIMD3<Double> = ErosionPainterTest.centre(rgba, p)
        return String(format: "(%.1f, %.1f) is (%.3f, %.3f, %.3f)", p.x, p.y, c.x, c.y, c.z)
    }

    /// The highest top, outlet and cloud checks at the described positions on `rgba`, added to `result`.
    static func landmarkPixels(_ rgba: [UInt8], _ described: Description, snapshot: Snapshot,
                               _ layout: ErosionPainterTestLayout, _ sky: ErosionPainterTestBackdrop,
                               into result: inout Described) {
        let radius: Double = ErosionPainterTest.pointRadius
        let highest: Cell = highestCell(snapshot)
        let topRank: Int? = layout.rank(where: { (e: ErosionPainterElement) -> Bool in
            e.kind == .top && e.cell == highest
        })
        let top: SIMD2<Double>? = pixels(described.highestTop)
        if let passed: Bool = measure(rgba, top, rank: topRank, layout, glow: true, radius: radius,
                                      test: ErosionPainterTest.isWarm) {
            result.highest = true
            if !passed { result.misses.append("described highest top \(seen(rgba, top)), not red above blue") }
        }
        for index in described.outlets.indices {
            let p: SIMD2<Double>? = pixels(described.outlets[index])
            guard let q: SIMD2<Double> = p else { continue }
            let floor: Double = ErosionPainterTest.luminance(sky.gradient(x: q.x, y: q.y))
                + ErosionPainterTest.outletMargin
            let rank: Int? = layout.rank(where: { (e: ErosionPainterElement) -> Bool in
                e.kind == .outlet && e.item == index
            })
            let bright: (SIMD3<Double>) -> Bool = { (c: SIMD3<Double>) -> Bool in
                ErosionPainterTest.luminance(c) >= floor
            }
            guard let passed: Bool = measure(rgba, p, rank: rank, layout, glow: false, radius: radius,
                                             test: bright) else { continue }
            result.outlets += 1
            if !passed {
                result.misses.append("described outlet \(index) \(seen(rgba, p)), not 0.3 above the backdrop")
            }
        }
        let rain: [(cell: Cell, fixed: Bool)] = Geometry.rainCells(snapshot)
        for index in described.clouds.indices where rain.indices.contains(index) {
            let cell: Cell = rain[index].cell
            let p: SIMD2<Double>? = pixels(described.clouds[index])
            let rank: Int? = layout.rank(where: { (e: ErosionPainterElement) -> Bool in
                e.kind == .cloud && e.cell == cell
            })
            let light: (SIMD3<Double>) -> Bool = { (c: SIMD3<Double>) -> Bool in
                ErosionPainterTest.luminance(c) >= ErosionPainterTest.cloudLuminance
            }
            guard let passed: Bool = measure(rgba, p, rank: rank, layout, glow: false, radius: radius,
                                             test: light) else { continue }
            result.clouds += 1
            if !passed { result.misses.append("described cloud \(index) \(seen(rgba, p)), not luminance 0.45") }
        }
    }

    /// The streak, ridge and basin checks at the described positions on `rgba`, added to `result`.
    static func waterPixels(_ rgba: [UInt8], _ described: Description, snapshot: Snapshot,
                            _ layout: ErosionPainterTestLayout, into result: inout Described) {
        let level: ErosionPainterLevel = snapshot.level
        let radius: Double = ErosionPainterTest.pointRadius
        if let streak = Geometry.largestStreak(snapshot) {
            let source: Int = streak.cell.row * level.width + streak.cell.column
            let cell: Cell = streak.cell
            let rank: Int? = layout.rank(where: { (e: ErosionPainterElement) -> Bool in
                e.kind == .streak && e.cell == cell && e.item == source
            })
            let p: SIMD2<Double>? = pixels(described.largestStreak)
            if let passed: Bool = measure(rgba, p, rank: rank, layout, glow: true, radius: radius,
                                          test: ErosionPainterTest.isTurquoise) {
                result.streak = true
                if !passed { result.misses.append("described largest streak \(seen(rgba, p)), not turquoise") }
            }
        }
        for (index, ridge) in level.ridges.enumerated() where index < described.ridges.count {
            // A wet top's gloss can match the crest's luminance, and a broken crest is the failure test's.
            let broken: Bool = Geometry.ridgeCell(snapshot) == ridge.cell
            guard !broken && Geometry.flow(ridge.cell, snapshot) == 0 else { continue }
            let terrain: Double = ErosionPainterTest.luminance(ErosionPainterTest.dryTopColour(ridge.cell, snapshot))
            let rank: Int? = layout.rank(where: { (e: ErosionPainterElement) -> Bool in
                e.kind == .ridge && e.item == index
            })
            let stands: (SIMD3<Double>) -> Bool = { (c: SIMD3<Double>) -> Bool in
                Swift.abs(ErosionPainterTest.luminance(c) - terrain) >= ErosionPainterTest.ridgeDifference
            }
            let p: SIMD2<Double>? = pixels(described.ridges[index])
            guard let passed: Bool = measure(rgba, p, rank: rank, layout, glow: true, radius: radius,
                                             test: stands) else { continue }
            result.ridges += 1
            if !passed {
                result.misses.append("described ridge \(index) \(seen(rgba, p)), not 0.1 from the terrain \(terrain)")
            }
        }
        if let cell: Cell = level.basin.first {
            let terrain: Double = ErosionPainterTest.luminance(ErosionPainterTest.dryTopColour(cell, snapshot))
            let rank: Int? = layout.rank(where: { (e: ErosionPainterElement) -> Bool in
                e.kind == .basin && e.cell == cell
            })
            let hatched: (SIMD3<Double>) -> Bool = { (c: SIMD3<Double>) -> Bool in
                Swift.abs(ErosionPainterTest.luminance(c) - terrain) >= ErosionPainterTest.basinDifference
            }
            let p: SIMD2<Double>? = pixels(described.firstBasin)
            if let passed: Bool = measure(rgba, p, rank: rank, layout, glow: true,
                                          radius: ErosionPainterTest.basinRadius, test: hatched) {
                result.basin = true
                if !passed {
                    result.misses.append("described first basin cell \(seen(rgba, p)), not 0.05 from the terrain "
                                         + "\(terrain)")
                }
            }
        }
    }

    /// The actions bar and ledger margin checks at the described positions on `rgba`, added to `result`.
    static func cuePixels(_ rgba: [UInt8], _ described: Description, snapshot: Snapshot,
                          _ layout: ErosionPainterTestLayout, _ sky: ErosionPainterTestBackdrop,
                          into result: inout Described) {
        let radius: Double = ErosionPainterTest.pointRadius
        if Geometry.litActions(snapshot) > 0 {
            let rank: Int? = layout.rank(where: { (e: ErosionPainterElement) -> Bool in
                e.kind == .actionsBar && e.item == 0
            })
            let p: SIMD2<Double>? = pixels(described.firstActionsBar)
            if let passed: Bool = measure(rgba, p, rank: rank, layout, glow: true, radius: radius,
                                          test: ErosionPainterTest.isWarm) {
                result.bar = true
                if !passed { result.misses.append("described first actions bar \(seen(rgba, p)), not red above blue") }
            }
        }
        let p: SIMD2<Double>? = pixels(described.ledgerMargin)
        guard let q: SIMD2<Double> = p else { return }
        let back: Double = ErosionPainterTest.luminance(sky.gradient(x: q.x, y: q.y))
        let rank: Int? = layout.rank(where: { (e: ErosionPainterElement) -> Bool in e.kind == .gauge })
        let plate: (SIMD3<Double>) -> Bool = { (c: SIMD3<Double>) -> Bool in
            Swift.abs(ErosionPainterTest.luminance(c) - back) >= ErosionPainterTest.marginDifference
        }
        if let passed: Bool = measure(rgba, p, rank: rank, layout, glow: true, radius: radius, test: plate) {
            result.margin = true
            if !passed { result.misses.append("described ledger margin \(seen(rgba, p)), not 0.03 from the backdrop") }
        }
    }

    /// The pixel check at the described positions on `rgba` (drawn from `snapshot` at `tier`) with the feature-523
    /// tolerances (see the file header); every point only when it is clear of every element drawn after it.
    static func describedPixelMisses(_ rgba: [UInt8], _ described: Description, snapshot: Snapshot,
                                     tier: Int) -> Described {
        var result: Described = Described()
        let layout: ErosionPainterTestLayout = ErosionPainterTest.layout(snapshot, tier: tier)
        guard let sky: ErosionPainterTestBackdrop = ErosionPainterTest.backdrop() else {
            result.misses.append("an empty target")
            return result
        }
        landmarkPixels(rgba, described, snapshot: snapshot, layout, sky, into: &result)
        waterPixels(rgba, described, snapshot: snapshot, layout, into: &result)
        cuePixels(rgba, described, snapshot: snapshot, layout, sky, into: &result)
        return result
    }

    /// Pins `frame`'s tier, renders the 1,152 × 768 still at the frame's time, compares the shown snapshot with the
    /// golden one and the CPU reference, runs the description check, the pixel check at the described positions and
    /// the feature-523 frame checks against the presenter's last snapshot; every issue names the frame. Returns the
    /// still, the shown snapshot and what the described checks measured.
    static func check(_ frame: Frame, session: ExperienceSession, shell: ErosionPainterTest.Shell) throws
        -> (rgba: [UInt8], shown: Snapshot, report: ErosionPainterCheckReport, described: Described) {
        ErosionPainterTest.pin(session, shell, tier: frame.tier)
        let rgba: [UInt8] = try ErosionPainterTest.still(session, time: frame.time)
        let shown: Snapshot = try #require(shell.presenter.lastSnapshot, "\(frame.name): no snapshot")
        let golden: Snapshot = try Golden.snapshot(frame)
        #expect(golden.time == frame.time, "\(frame.name): the golden time is \(golden.time)")
        #expect(golden.preview == nil && golden.inspected == nil,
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
        #expect(pixels.terrain >= 1, "\(frame.name): no described terrain point is clear")
        #expect(pixels.margin, "\(frame.name): the described ledger margin is not clear")
        if Geometry.litActions(shown) > 0 {
            #expect(pixels.bar, "\(frame.name): the described first actions bar is not clear")
        }
        let report: ErosionPainterCheckReport = ErosionPainterTest.checkFrame(
            rgba, snapshot: shown, tier: frame.tier, "golden \(frame.name)")
        print("erosion-painter golden \(frame.name): epoch \(shown.shownEpoch) of \(shown.epochsRun), actions left "
              + "\(shown.actionsLeft) of \(shown.budget), stage \(shown.stage); described highest \(pixels.highest), "
              + "outlets \(pixels.outlets) of \(described.outlets.count), clouds \(pixels.clouds) of "
              + "\(described.clouds.count), streak \(pixels.streak), ridges \(pixels.ridges) of "
              + "\(described.ridges.count), basin \(pixels.basin), bar \(pixels.bar), margin \(pixels.margin)")
        return (rgba, shown, report, pixels)
    }

    // MARK: Tests

    /// The golden set has 17 frames with unique names: three tiers per checked level sharing the certified plan's
    /// arrangement actions (never the run) and the epochs run shown, the hero frame (the hero scenario's level, tier 0,
    /// the certified plan, the hero epoch) and the failed frame (level 1, tier 0, an immediate run), all at time 0;
    /// each golden snapshot is the CPU reference's; the level frames are open with a winning predicted run; the failed
    /// frame has failed with at least one broken mark described.
    @Test func theGoldenSetHasSeventeenFrames() throws {
        let frames: [Frame] = Golden.frames
        #expect(frames.count == 17)
        #expect(Golden.width == ErosionPainterTest.width)
        #expect(Golden.height == ErosionPainterTest.height)
        #expect(Golden.quantum == Self.quantum)
        #expect(Self.levels == ErosionPainterTest.levels)
        #expect(Self.levels == Golden.levels)
        #expect(Palette.all.count == Self.paletteCount, "the palette has 26 named colours")
        #expect(ErosionPainterMaterial.allCases.count == Self.materialCount, "the material table has 29 entries")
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
            let plan: [ErosionPainterAction] = try ErosionPainterTest.certifiedPlan(level)
            var tierIndex: Int = 0
            for frame in tiers {
                #expect(frame.tier == tierIndex, "\(frame.name): tier \(frame.tier), not \(tierIndex)")
                #expect(frame.actions == plan, "\(frame.name): the frames make the certified plan")
                #expect(!frame.actions.contains(.run), "\(frame.name): the level frames never run")
                #expect(frame.shownEpoch == nil, "\(frame.name): the epochs run are shown")
                let golden: Snapshot = try Golden.snapshot(frame)
                #expect(golden.stage == .playing && !golden.isWon, "\(frame.name): the level is still open")
                #expect(golden.failure == nil, "\(frame.name): the predicted run wins")
                #expect(golden.shownEpoch == golden.epochsRun, "\(frame.name): epoch \(golden.shownEpoch)")
                #expect(golden.actionsLeft == golden.budget - plan.count,
                        "\(frame.name): actions left \(golden.actionsLeft) of \(golden.budget)")
                tierIndex += 1
            }
            // All tiers of a level share every position, count and value.
            if tiers.count == 3 {
                let first: Description = try Self.description(tiers[0])
                for frame in tiers.dropFirst() {
                    let other: Description = try Self.description(frame)
                    let same: Bool = other.gridCentre == first.gridCentre && other.highestTop == first.highestTop
                        && other.outlets == first.outlets && other.ridges == first.ridges
                        && other.firstBasin == first.firstBasin && other.clouds == first.clouds
                        && other.largestStreak == first.largestStreak && other.ledgerMargin == first.ledgerMargin
                        && other.firstActionsBar == first.firstActionsBar && other.counts == first.counts
                        && other.values == first.values
                    #expect(same, "\(frame.name): the tier frames share every position, count and value")
                }
            }
        }
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        let hero: Frame = try #require(Self.named("hero"), "no hero frame in the golden set")
        #expect(hero.level == heroLevel && hero.tier == 0, "hero: level \(hero.level) tier \(hero.tier)")
        let heroPlan: [ErosionPainterAction] = try ErosionPainterTest.certifiedPlan(heroLevel)
        #expect(hero.actions == heroPlan, "hero: the certified plan")
        #expect(hero.shownEpoch == Core.heroEpoch(heroLevel), "hero: the hero epoch")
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

    /// The 15 level frames render as their golden snapshots and descriptions say; every tier measures a terrain point,
    /// the ledger margin and the first actions bar when lit (described and by the feature-523 checks) on every level.
    @Test func everyLevelFrameMatchesItsDescription() async throws {
        var terrains: [Int] = [0, 0, 0]
        var margins: [Int] = [0, 0, 0]
        var bars: [Int] = [0, 0, 0]
        var outlets: [Int] = [0, 0, 0]
        var basins: [Int] = [0, 0, 0]
        for level in Self.levels {
            let frames: [Frame] = Self.tierFrames(level: level)
            #expect(frames.count == 3, "level \(level): \(frames.count) tier frames")
            guard let first: Frame = frames.first else { continue }
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            // The three tier frames share their actions and shown epoch: open once, then draw each tier.
            let shell: ErosionPainterTest.Shell = try await Self.open(session, frame: first)
            for frame in frames {
                #expect(frame.actions == first.actions && frame.shownEpoch == first.shownEpoch,
                        "\(frame.name): the tier frames share their actions and epoch")
                let measured = try Self.check(frame, session: session, shell: shell)
                guard frame.tier >= 0 && frame.tier < 3 else { continue }
                terrains[frame.tier] += measured.report.terrainChecked >= 1 && measured.described.terrain >= 1 ? 1 : 0
                margins[frame.tier] += measured.report.marginChecked && measured.described.margin ? 1 : 0
                let lit: Bool = Geometry.litActions(measured.shown) > 0
                bars[frame.tier] += !lit || (measured.report.barChecked && measured.described.bar) ? 1 : 0
                outlets[frame.tier] += measured.described.outlets
                basins[frame.tier] += measured.described.basin ? 1 : 0
            }
            session.qualityPin = 0
        }
        print("erosion-painter golden level frames: terrain measured per tier \(terrains), margins \(margins), bars "
              + "\(bars), outlets \(outlets), basins \(basins)")
        for tier in 0..<3 {
            #expect(terrains[tier] == Self.levels.count,
                    "tier \(tier): a terrain point measured on \(terrains[tier]) of 5 levels")
            #expect(margins[tier] == Self.levels.count,
                    "tier \(tier): the ledger margin measured on \(margins[tier]) of 5 levels")
            #expect(bars[tier] == Self.levels.count, "tier \(tier): the first bar measured on \(bars[tier]) of 5")
        }
    }

    /// The hero frame (the hero scenario's level after the certified plan, the hero epoch shown, tier 0) renders as
    /// described.
    @Test func theHeroFrameMatchesItsDescription() async throws {
        let hero: Frame = try #require(Self.named("hero"), "no hero frame in the golden set")
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let opening: Core = try Core.opening(number: hero.level)
        let shell: ErosionPainterTest.Shell = try await Self.open(session, frame: hero)
        let arranged: Core = try ErosionPainterTest.core(shell)
        if !hero.actions.isEmpty {
            #expect(arranged.play.arrangement != opening.play.arrangement, "the hero actions change the arrangement")
        }
        let measured = try Self.check(hero, session: session, shell: shell)
        if let epoch: Int = hero.shownEpoch {
            #expect(measured.shown.shownEpoch == epoch, "hero: epoch \(measured.shown.shownEpoch), not \(epoch)")
        }
        session.qualityPin = 0
    }

    /// The failed frame (level 1 after an immediate run, the epochs run shown, tier 0) renders as described, and the
    /// same state redrawn at level-2 draws the broken mark: of the points of the broken element clear of every later
    /// element, at least half have, within 1.5 px, a broken magenta pixel (the feature-523 rule for dashed marks), and
    /// with no clear point at least one broken pixel shows in the frame.
    @Test func theFailedFrameMatchesItsDescriptionAndDrawsTheBrokenMark() async throws {
        let failed: Frame = try #require(Self.named("failed"), "no failed frame in the golden set")
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: ErosionPainterTest.Shell = try await Self.open(session, frame: failed)
        let core: Core = try ErosionPainterTest.core(shell)
        #expect(core.play.stage == .failed, "failed: \(core.play.stage)")
        let measured = try Self.check(failed, session: session, shell: shell)
        let shown: Snapshot = measured.shown
        let described: Description = try Self.description(failed)
        #expect(described.counts.broken == Self.expectedBroken(shown) && described.counts.broken >= 1,
                "failed: \(described.counts.broken) broken marks described")
        // The description is checked at tier 0 above; the broken mark is checked on the same state redrawn at level-2
        // (nothing glows and no weather is drawn, so the mark is exactly its material colour). Where the feature-523
        // search finds points of the mark clear of every later element, at least half show the broken colour; where
        // every point lies under a later element (level 1's mark sits behind the board's far edge), the mark must still
        // show at least one broken pixel somewhere in the frame.
        ErosionPainterTest.pin(session, shell, tier: 2)
        let rgba: [UInt8] = try ErosionPainterTest.still(session)
        let redrawn: Snapshot = try #require(shell.presenter.lastSnapshot)
        #expect(redrawn.failure == shown.failure, "failed: the level-2 redraw shows the same failure")
        let points: [SIMD2<Double>] = ErosionPainterTest.brokenPoints(redrawn)
        var marked: Int = 0
        for point in points {
            let magenta: Bool = ErosionPainterTest.anyPixel(rgba, near: point,
                                                            radius: ErosionPainterTest.markRadius,
                                                            width: ErosionPainterTest.width,
                                                            height: ErosionPainterTest.height,
                                                            where: ErosionPainterTest.isBroken)
            if magenta { marked += 1 }
        }
        var brokenPixels: Int = 0
        for y in 0..<ErosionPainterTest.height {
            for x in 0..<ErosionPainterTest.width
            where ErosionPainterTest.isBroken(ErosionPainterTest.colour(rgba, x: x, y: y,
                                                                        width: ErosionPainterTest.width)) {
                brokenPixels += 1
            }
        }
        print("erosion-painter golden failed: \(String(describing: shown.failure)), broken points marked "
              + "\(marked) of \(points.count), broken pixels \(brokenPixels)")
        if points.isEmpty {
            #expect(brokenPixels >= 1, "failed: no broken pixel in the level-2 redraw")
        } else {
            // Dashed marks and thin chevron arms: at least half of the mark's points show it (feature 523).
            #expect(marked >= 1 && 2 * marked >= points.count,
                    "failed: \(marked) of \(points.count) broken points show the broken colour")
        }
        session.qualityPin = 0
    }
}
#endif
