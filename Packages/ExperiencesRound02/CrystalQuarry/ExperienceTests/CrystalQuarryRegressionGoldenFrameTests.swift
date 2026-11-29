// CrystalQuarryRegressionGoldenFrameTests — feature 538 (R02-G24-08) T-R02G2408-005 (agent C2; FR-R02G2408-004, 005;
// the golden set of FR-R02G2408-003; SC-R02G2408-003; clarification Q3; research R6, R7, R13). User Story 2. Through
// the one app's session host, each of the 17 code-only golden frames of `CrystalQuarryGolden.frames` (certified levels
// 1, 21, 41, 61 and 81 at tiers 0, 1 and 2, each after all of the certified plan's planning actions but not the
// commit: stage playing, the predicted report drawn as ghosts, lift fraction 0; the hero frame: the hero scenario's
// level after the certified plan and its commit, won, tier 0, lift fraction 1; the failed frame: level 1 after an
// immediate commit of the start plan, failing `buried`, tier 0, lift fraction 1) is drawn off screen at the
// frame-check size 1,152 × 768 of `CrystalQuarryTest` with the frame's tier pinned, through the authored camera (no
// orbit gesture is made). Seed s opens level s % 100 + 1, so a frame of level L opens at seed L − 1; the frame's
// actions go through the adapter (`plane.select`, `plane.rotate`, `cell.split`, `cell.lift`, …), then
// `quarry.commit` when the frame commits. An open level is drawn at time 0 (the ghost lift does not depend on time),
// a committed one at the settled time of `CrystalQuarryTest.settledTime` (lift fraction 1) after one settling still
// (the won blaze and the glow fade in by the frame clock since feature 536). The snapshot the presenter drew equals
// `CrystalQuarryGolden.snapshot(frame)` in every field but the presentation time (equal too for an open frame) and the
// CPU reference of the same state (`CrystalQuarryTest.coreAfter`, `settledSnapshot`), so the rendered frame is the
// golden one.
//
// The description (`CrystalQuarryGolden.description`, read here as plain JSON so that only the public API and the
// key names of data-model.md are relied on) carries the identity, the counts, the values, the 27 palette colours (each
// the 8-bit sRGB of `CrystalQuarryPalette.all`'s colour of that name) and the 30 materials (`CrystalQuarryMaterial`,
// codes 0 … 29 with their names); its counts and values are recomputed here from the drawn snapshot, and it puts the
// largest chunk's cell, every gem (node order), every critical ring point (critical node order), the selected plane,
// the first fracture, every lifted piece (lift order), the gauge margin and the first actions bar where the test's own
// CPU projection (`CrystalQuarryTest.referencePixels`) puts them, within one 1/8-pixel quantum per axis; every
// described point is on screen. The pixels then show them there with the feature-533 tolerances of
// `CrystalQuarryTest`, each point checked only when it lies at least 6 px from every element drawn after it in the
// painter's order (`CrystalQuarrySceneGeometry.paintOrder`) and, where the feature-533 check says so, from the glow:
// the described largest chunk cell, a pixel within 3 px of luminance below 0.25 and 0.05 from the backdrop; every
// described critical ring point, a pixel within 3 px of molten rose; every described plain gem, a pixel within 3 px
// brighter than the lit slate by 0.15; every described exposed target after a commit, emerald; the described selected
// plane, brighter than the lit slate by 0.3; after a commit the described first fracture (when not marked broken) red
// above blue by 0.08 and every described lifted piece 0.05 from the backdrop; the described gauge margin 0.05 from the
// backdrop; the described first actions bar (when lit) red above blue by 0.08. The picture passes the feature-533
// frame checks (`CrystalQuarryTest.checkFrame`) against the presenter's last snapshot. The failed frame also draws the
// broken mark: the buried target shows the broken violet magenta (`CrystalQuarryTest.isBroken`) inside its projected
// radius, measured at the frame's tier 0 when its centre is clear of every later element and the glow, else on a
// level-2 still of the same state (no glow, sparkle or dust). One test for the set and the descriptions, one per level
// for its three tier frames, one for the hero frame and one for the failed frame, each well under 10 s. Modelled on
// `ErosionPainterRegressionGoldenFrameTests` (feature 528). Synthetic data, explicit types, plain loops, no sleep, no
// wall-clock assertion.
#if os(iOS)
@testable import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath

/// The golden frames of Crystal Quarry drawn on the simulator against their code-made descriptions.
@MainActor
@Suite(.serialized) struct CrystalQuarryRegressionGoldenFrameTests {
    typealias Geometry = CrystalQuarrySceneGeometry
    typealias Snapshot = CrystalQuarrySceneSnapshot
    typealias Palette = CrystalQuarryPalette
    typealias Golden = CrystalQuarryGolden
    typealias Frame = CrystalQuarryGolden.Frame
    typealias Core = CrystalQuarryExperienceCore
    typealias Cell = CrystalQuarryCell
    typealias Point = CrystalQuarryReferencePoint

    /// The described positions of one frame, in pixels (nil for a null position), read from the description.
    struct Positions {
        /// The largest chunk's reference cell.
        var largestChunk: SIMD2<Double>?
        /// Every gem's centre, node order.
        var gems: [SIMD2<Double>?] = []
        /// Every critical gem's ring point, critical node order.
        var criticalRings: [SIMD2<Double>?] = []
        /// The selected plane's midpoint.
        var selectedPlane: SIMD2<Double>?
        /// The first fracture's midpoint.
        var firstFracture: SIMD2<Double>?
        /// Every lifted piece's front-face centre, lift order.
        var lifted: [SIMD2<Double>?] = []
        /// The gauge plate's left margin.
        var gaugeMargin: SIMD2<Double>?
        /// The first actions bar.
        var firstActionsBar: SIMD2<Double>?
    }

    /// What the pixel checks at the described positions of one golden frame measured.
    struct Described {
        /// Every failed check, in words.
        var misses: [String] = []
        /// Whether the described largest chunk cell was measured.
        var chunk: Bool = false
        /// The described gem centres and ring points measured.
        var gems: Int = 0
        /// Whether the described selected plane was measured.
        var plane: Bool = false
        /// Whether the described first fracture was measured.
        var fracture: Bool = false
        /// The described lifted pieces measured.
        var lifted: Int = 0
        /// Whether the described gauge margin was measured.
        var margin: Bool = false
        /// Whether the described first actions bar was measured.
        var bar: Bool = false

        /// The slab points measured: the largest chunk and the gems.
        var slab: Int { (chunk ? 1 : 0) + gems }
    }

    /// The certified levels of the golden set drawn at every tier, one per band (clarification Q3).
    static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The number of golden frames (clarification Q3).
    static let frameCount: Int = 17
    /// Positions are described at steps of 1/`quantum` pixel (clarification Q3: 1/8 pixel); one step is the tolerance.
    static let quantum: Int = 8
    /// A rounding allowance on top of one quantum (pixels).
    static let slack: Double = 1e-6
    /// The palette colours described (clarification Q3: 27 today).
    static let paletteCount: Int = 27
    /// The material entries described (clarification Q3: 30 today, codes 0 … 29).
    static let materialCount: Int = 30
    /// The top-level keys of the description, sorted (data-model.md "Description").
    static let topKeys: [String] = [
        "counts", "criticalRings", "firstActionsBar", "firstFracture", "gaugeMargin", "gems", "height",
        "largestChunk", "level", "lifted", "materials", "name", "palette", "quantum", "selectedPlane", "tier",
        "values", "width",
    ]
    /// The count names of the description (data-model.md "Description").
    static let countNames: [String] = [
        "actionsBars", "actionsBarsLit", "broken", "chunkEdges", "criticalGems", "fractureEdges", "gaugeTicks",
        "grooves", "lifted", "pieces", "pips", "pipsFilled", "plainGems", "planes", "seams", "seamsExposed",
        "supported", "targetGems", "targets", "targetsExposed",
    ]
    /// The value names of the description (data-model.md "Description").
    static let valueNames: [String] = [
        "actionsLeft", "budget", "energy", "energyLeft", "energySpent", "fitScale", "liftFraction", "selectedPlane",
        "stage",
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

    /// `level-NN-tier-T`.
    static func frameName(level: Int, tier: Int) -> String {
        let digits: String = String(level)
        return "level-" + String(repeating: "0", count: Swift.max(0, 2 - digits.count)) + digits + "-tier-\(tier)"
    }

    /// The kernel actions `frame` makes through the adapter: its planning actions, then the commit when it commits.
    static func setUp(_ frame: Frame) -> [CrystalQuarryAction] {
        frame.commits ? frame.actions + [.commit] : frame.actions
    }

    /// Opens `frame`'s level (seed level − 1) and makes the frame's actions through the adapter, each expected to be
    /// accepted (the commit included when the frame commits); checks the level and that motion is on.
    static func open(_ session: ExperienceSession, frame: Frame) async throws -> CrystalQuarryTest.Shell {
        let seed: UInt64 = UInt64(frame.level - 1)
        #expect(Core.levelNumber(forSeed: seed) == frame.level)
        let shell: CrystalQuarryTest.Shell = try await CrystalQuarryTest.open(session, seed: seed,
                                                                            setUp: setUp(frame))
        let opened: Core = try CrystalQuarryTest.core(shell)
        #expect(opened.levelNumber == frame.level, "\(frame.name): seed \(seed) opened level \(opened.levelNumber)")
        #expect(!shell.presenter.reduceMotion, "the golden frames are drawn with motion")
        return shell
    }

    // MARK: JSON

    /// An integer of a decoded JSON value (nil when it is not an integral number).
    static func integer(_ value: Any?) -> Int? {
        guard let number = value as? NSNumber else { return nil }
        let double: Double = number.doubleValue
        guard double.isFinite, double == double.rounded(), Swift.abs(double) < 1e15 else { return nil }
        return Int(double)
    }

    /// A position of a decoded JSON value in pixels: `[x, y]` in 1/``quantum`` pixel, or nil for null or a malformed
    /// value (`malformed` is then set for a malformed one).
    static func position(_ value: Any?, malformed: inout Bool) -> SIMD2<Double>? {
        if value == nil || value is NSNull { return nil }
        guard let pair = value as? [Any], pair.count == 2, let x = integer(pair[0]), let y = integer(pair[1]) else {
            malformed = true
            return nil
        }
        return SIMD2<Double>(Double(x) / Double(quantum), Double(y) / Double(quantum))
    }

    /// A list of positions of a decoded JSON value (empty when it is not a list; `malformed` set then).
    static func positions(_ value: Any?, malformed: inout Bool) -> [SIMD2<Double>?] {
        guard let list = value as? [Any] else {
            malformed = true
            return []
        }
        var result: [SIMD2<Double>?] = []
        for item in list { result.append(position(item, malformed: &malformed)) }
        return result
    }

    /// The description of `frame` as a JSON object; checks its top-level keys.
    static func description(_ frame: Frame) throws -> [String: Any] {
        let data: Data = try Golden.description(frame)
        let parsed: Any = try JSONSerialization.jsonObject(with: data)
        let object: [String: Any] = try #require(parsed as? [String: Any], "\(frame.name): not a JSON object")
        let keys: [String] = object.keys.sorted()
        #expect(keys == Self.topKeys, "\(frame.name): keys \(keys)")
        return object
    }

    /// The described positions of `object`; a malformed position is a miss.
    static func describedPositions(_ object: [String: Any], misses: inout [String]) -> Positions {
        var malformed: Bool = false
        var p: Positions = Positions()
        p.largestChunk = position(object["largestChunk"], malformed: &malformed)
        p.gems = positions(object["gems"], malformed: &malformed)
        p.criticalRings = positions(object["criticalRings"], malformed: &malformed)
        p.selectedPlane = position(object["selectedPlane"], malformed: &malformed)
        p.firstFracture = position(object["firstFracture"], malformed: &malformed)
        p.lifted = positions(object["lifted"], malformed: &malformed)
        p.gaugeMargin = position(object["gaugeMargin"], malformed: &malformed)
        p.firstActionsBar = position(object["firstActionsBar"], malformed: &malformed)
        if malformed { misses.append("a malformed position") }
        return p
    }

    // MARK: Snapshot checks

    /// The fields of `shown` that differ from `golden`, in words; the presentation time only when `time`.
    static func snapshotMisses(_ shown: Snapshot, _ golden: Snapshot, time: Bool) -> [String] {
        var misses: [String] = []
        if shown.levelNumber != golden.levelNumber {
            misses.append("level \(shown.levelNumber), golden \(golden.levelNumber)")
        }
        if shown.level != golden.level { misses.append("level rules") }
        if shown.stage != golden.stage { misses.append("stage \(shown.stage), golden \(golden.stage)") }
        if shown.plan != golden.plan { misses.append("plan") }
        if shown.selected != golden.selected { misses.append("selected plane \(shown.selected.words)") }
        if shown.report != golden.report { misses.append("report") }
        if shown.failure != golden.failure { misses.append("failure \(String(describing: shown.failure))") }
        if shown.fitScale != golden.fitScale { misses.append("fit scale") }
        if shown.actionsLeft != golden.actionsLeft {
            misses.append("actions left \(shown.actionsLeft), golden \(golden.actionsLeft)")
        }
        if shown.budget != golden.budget { misses.append("budget \(shown.budget), golden \(golden.budget)") }
        if shown.liftFraction != golden.liftFraction {
            misses.append("lift fraction \(shown.liftFraction), golden \(golden.liftFraction)")
        }
        if shown.preview != golden.preview { misses.append("preview") }
        if shown.inspected != golden.inspected { misses.append("inspected cell") }
        if shown.orbit != golden.orbit { misses.append("orbit") }
        if time && shown.time != golden.time { misses.append("time \(shown.time), golden \(golden.time)") }
        if time && misses.isEmpty && shown != golden { misses.append("an unnamed field") }
        return misses
    }

    /// The broken marks `snapshot` draws, recomputed here from the layout: its broken fracture edges, plus one each
    /// for a broken seam, a broken node, a broken lifted outline, a broken remaining outline and a collapse cross.
    static func expectedBroken(_ snapshot: Snapshot) -> Int {
        let scene: Geometry.Layout = Geometry.Layout(snapshot)
        var count: Int = scene.brokenEdges.count
        if scene.brokenSeam != nil { count += 1 }
        if scene.brokenNode != nil { count += 1 }
        if scene.brokenLifted != nil { count += 1 }
        if !scene.failureOutline.isEmpty { count += 1 }
        if scene.failureCross != nil { count += 1 }
        return count
    }

    /// The counts `snapshot` must be described with, by name, computed here from the snapshot and the geometry.
    static func expectedCounts(_ snapshot: Snapshot) -> [String: Int] {
        let level: CrystalQuarryLevel = snapshot.level
        var targets: Int = 0
        var critical: Int = 0
        var plain: Int = 0
        var exposedTargets: Int = 0
        for (index, node) in level.nodes.enumerated() {
            switch node.kind {
            case .target:
                targets += 1
                if snapshot.isExposed(node: index) { exposedTargets += 1 }
            case .critical:
                critical += 1
            case .plain:
                plain += 1
            }
        }
        var grooves: Int = 0
        for element in Geometry.paintOrder(snapshot) where element.kind == .groove { grooves += 1 }
        let row: (pips: [(slot: Int, filled: Bool)], slots: Int) = Geometry.pips(snapshot)
        var filled: Int = 0
        for pip in row.pips where pip.filled { filled += 1 }
        return [
            "pieces": snapshot.report.pieceNames.count, "lifted": snapshot.report.lifted.count,
            "supported": snapshot.report.supported.count, "chunkEdges": snapshot.chunkEdges.count,
            "fractureEdges": snapshot.fractureEdges.count, "grooves": grooves, "targetGems": targets,
            "criticalGems": critical, "plainGems": plain, "targetsExposed": exposedTargets, "targets": targets,
            "seamsExposed": snapshot.report.exposedSeams.count, "seams": level.seams.count,
            "planes": level.planes.count, "gaugeTicks": Geometry.gaugeTicks(snapshot).count,
            "pipsFilled": filled, "pips": row.pips.count, "actionsBarsLit": Geometry.litActions(snapshot),
            "actionsBars": Swift.max(snapshot.budget, 0), "broken": expectedBroken(snapshot),
        ]
    }

    /// `c` in 8 bits per channel, `[r, g, b]`.
    static func bytes(_ c: Vec4) -> [Int] {
        var result: [Int] = []
        for v in [c.x, c.y, c.z] { result.append(Int((Swift.min(Swift.max(v, 0), 1) * 255).rounded())) }
        return result
    }

    /// The identity of `object` against `frame`; the misses.
    static func identityMisses(_ object: [String: Any], frame: Frame) -> [String] {
        var misses: [String] = []
        let name: String = object["name"] as? String ?? "?"
        if name != frame.name || integer(object["level"]) != frame.level || integer(object["tier"]) != frame.tier {
            let level: Int = integer(object["level"]) ?? -1
            let tier: Int = integer(object["tier"]) ?? -1
            misses.append("identity \(name) level \(level) tier \(tier)")
        }
        if integer(object["width"]) != CrystalQuarryTest.width || integer(object["height"]) != CrystalQuarryTest.height
            || integer(object["quantum"]) != Self.quantum {
            misses.append("size \(integer(object["width"]) ?? -1) × \(integer(object["height"]) ?? -1) quantum "
                          + "\(integer(object["quantum"]) ?? -1)")
        }
        return misses
    }

    /// The counts of `object` against `golden`; the misses.
    static func countMisses(_ object: [String: Any], golden: Snapshot) -> [String] {
        var misses: [String] = []
        guard let counts = object["counts"] as? [String: Any] else { return ["no counts object"] }
        let keys: [String] = counts.keys.sorted()
        if keys != Self.countNames { misses.append("count names \(keys)") }
        let expected: [String: Int] = expectedCounts(golden)
        for name in Self.countNames {
            let described: Int? = integer(counts[name])
            if described != expected[name] {
                let shown: String = described.map { String($0) } ?? "missing"
                misses.append("count \(name) \(shown), snapshot \(expected[name] ?? -1)")
            }
        }
        return misses
    }

    /// The values of `object` against `golden`; the misses.
    static func valueMisses(_ object: [String: Any], golden: Snapshot) -> [String] {
        var misses: [String] = []
        guard let values = object["values"] as? [String: Any] else { return ["no values object"] }
        let keys: [String] = values.keys.sorted()
        if keys != Self.valueNames { misses.append("value names \(keys)") }
        let report: CrystalQuarryReport = golden.report
        let integers: [(name: String, value: Int)] = [
            ("energySpent", report.energySpent), ("energyLeft", report.energyLeft), ("energy", golden.level.energy),
            ("actionsLeft", golden.actionsLeft), ("budget", golden.budget),
            ("fitScale", Int((golden.fitScale * 1_000_000).rounded())),
        ]
        for entry in integers where integer(values[entry.name]) != entry.value {
            misses.append("value \(entry.name) \(String(describing: values[entry.name])), snapshot \(entry.value)")
        }
        let lift: Double? = (values["liftFraction"] as? NSNumber)?.doubleValue
        if lift != golden.liftFraction {
            misses.append("value liftFraction \(String(describing: lift)), snapshot \(golden.liftFraction)")
        }
        if let stage = values["stage"] as? String, stage != golden.stage.rawValue {
            misses.append("value stage \(stage), snapshot \(golden.stage.rawValue)")
        } else if values["stage"] == nil {
            misses.append("value stage missing")
        }
        guard let plane = values["selectedPlane"] as? [String: Any] else {
            misses.append("value selectedPlane is not an object")
            return misses
        }
        let selected: CrystalQuarryPlane = golden.selected
        if integer(plane["offset"]) != selected.offset {
            misses.append("selected plane offset \(String(describing: plane["offset"])), snapshot \(selected.offset)")
        }
        let index: Int? = golden.level.planes.firstIndex(of: selected)
        if let index, integer(plane["index"]) != index {
            misses.append("selected plane index \(String(describing: plane["index"])), snapshot \(index)")
        }
        let direction: Any? = plane["direction"]
        let directionMatches: Bool = integer(direction) == selected.direction.rawValue
            || (direction as? String) == selected.direction.words
            || (direction as? String) == String(describing: selected.direction)
        if !directionMatches {
            misses.append("selected plane direction \(String(describing: direction)), snapshot "
                          + selected.direction.words)
        }
        return misses
    }

    /// The palette and the material table of `object`; the misses.
    static func tableMisses(_ object: [String: Any]) -> [String] {
        var misses: [String] = []
        let palette: [String: Any] = object["palette"] as? [String: Any] ?? [:]
        if palette.count != Self.paletteCount || Palette.all.count != Self.paletteCount {
            misses.append("\(palette.count) colours described, \(Palette.all.count) in the palette")
        }
        for entry in Palette.all {
            var described: [Int] = []
            for value in palette[entry.name] as? [Any] ?? [] { described.append(integer(value) ?? -1) }
            if described != bytes(entry.colour) { misses.append("colour \(entry.name) \(described)") }
        }
        let materials: [Any] = object["materials"] as? [Any] ?? []
        if materials.count != Self.materialCount || CrystalQuarryMaterial.allCases.count != Self.materialCount {
            misses.append("\(materials.count) materials described, \(CrystalQuarryMaterial.allCases.count) cases")
        }
        for (index, material) in CrystalQuarryMaterial.allCases.enumerated() {
            guard materials.indices.contains(index), let entry = materials[index] as? [String: Any] else {
                misses.append("material \(index) missing")
                continue
            }
            let name: String = String(describing: material)
            if integer(entry["code"]) != material.rawValue || entry["name"] as? String != name {
                misses.append("material \(index): \(entry), want \(material.rawValue) \(name)")
            }
        }
        return misses
    }

    // MARK: Position checks

    /// Whether `a` and `b` lie within one quantum (plus a rounding allowance) on each axis; both nil also counts.
    static func near(_ a: SIMD2<Double>?, _ b: SIMD2<Double>?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        let step: Double = 1 / Double(quantum) + slack
        return Swift.abs(a.x - b.x) <= step && Swift.abs(a.y - b.y) <= step
    }

    /// A pixel position in words.
    static func text(_ p: SIMD2<Double>?) -> String {
        guard let p else { return "none" }
        return String(format: "(%.3f, %.3f)", p.x, p.y)
    }

    /// The reference pixels of `snapshot` by kind, in their order (the test's own CPU projection).
    static func referenceByKind(_ snapshot: Snapshot) -> [Point.Kind: [SIMD2<Double>?]] {
        let points: [Point] = Geometry.referencePoints(snapshot)
        let pixels: [SIMD2<Double>?] = CrystalQuarryTest.referencePixels(snapshot)
        var result: [Point.Kind: [SIMD2<Double>?]] = [:]
        for index in 0..<Swift.min(points.count, pixels.count) {
            result[points[index].kind, default: []].append(pixels[index])
        }
        return result
    }

    /// The described positions against the test's projection of `snapshot`'s reference points, within one quantum;
    /// every described point on screen; the misses.
    static func positionMisses(_ p: Positions, snapshot: Snapshot) -> [String] {
        var misses: [String] = []
        let reference: [Point.Kind: [SIMD2<Double>?]] = referenceByKind(snapshot)
        let singles: [(word: String, kind: Point.Kind, described: SIMD2<Double>?)] = [
            ("largest chunk", .largestChunk, p.largestChunk), ("selected plane", .selectedPlane, p.selectedPlane),
            ("first fracture", .fracture, p.firstFracture), ("gauge margin", .gaugeMargin, p.gaugeMargin),
            ("first actions bar", .actionsBar, p.firstActionsBar),
        ]
        for single in singles {
            let expected: SIMD2<Double>? = reference[single.kind]?.first ?? nil
            if !near(single.described, expected) {
                misses.append("\(single.word) at \(text(single.described)), projected \(text(expected))")
            }
        }
        let lists: [(word: String, kind: Point.Kind, described: [SIMD2<Double>?])] = [
            ("gem", .gem, p.gems), ("critical ring", .criticalRing, p.criticalRings),
            ("lifted piece", .lifted, p.lifted),
        ]
        for list in lists {
            let expected: [SIMD2<Double>?] = reference[list.kind] ?? []
            if list.described.count != expected.count {
                misses.append("\(list.described.count) \(list.word) points, projected \(expected.count)")
                continue
            }
            for index in expected.indices where !near(list.described[index], expected[index]) {
                misses.append("\(list.word) \(index) at \(text(list.described[index])), projected "
                              + "\(text(expected[index]))")
            }
        }
        var all: [SIMD2<Double>?] = [p.largestChunk, p.selectedPlane, p.firstFracture, p.gaugeMargin,
                                     p.firstActionsBar]
        all += p.gems
        all += p.criticalRings
        all += p.lifted
        for point in all {
            guard let point else { continue }
            if !CrystalQuarryTest.inside(point, width: CrystalQuarryTest.width, height: CrystalQuarryTest.height) {
                misses.append("described point \(text(point)) is off screen")
            }
        }
        if p.gaugeMargin == nil { misses.append("no gauge margin described") }
        if p.gems.count != snapshot.level.nodes.count {
            misses.append("\(p.gems.count) gems described, \(snapshot.level.nodes.count) nodes")
        }
        return misses
    }

    // MARK: Pixel checks at the described positions

    /// One pixel check at the described pixel `p` of the element at place `rank`: measured when `p` lies inside the
    /// picture clear of every later element by the 6-pixel clearance (and of the glow but `own`'s when `glow`); `test`
    /// decides a pixel within 3 px and `rule` names it. Returns whether the point was measured; a miss is added.
    static func measure(_ rgba: [UInt8], _ p: SIMD2<Double>?, rank: Int?, _ o: CrystalQuarryTestLayout, glow: Bool,
                        own: Cell? = nil, name: String, rule: String, misses: inout [String],
                        test: (SIMD2<Double>, SIMD3<Double>) -> Bool) -> Bool {
        let w: Int = CrystalQuarryTest.width
        let h: Int = CrystalQuarryTest.height
        let radius: Double = CrystalQuarryTest.pointRadius
        guard let p, let rank, CrystalQuarryTest.inside(p, width: w, height: h),
              o.isClear(p, after: rank, clearance: Swift.max(CrystalQuarryTest.clearance, radius + 2), glow: glow,
                        own: own) else {
            return false
        }
        let passed: Bool = CrystalQuarryTest.anyPixel(rgba, near: p, radius: radius, width: w, height: h) {
            (c: SIMD3<Double>) -> Bool in test(p, c)
        }
        if !passed {
            let c: SIMD3<Double> = CrystalQuarryTest.centre(rgba, p)
            misses.append(String(format: "described %@ (%.2f, %.2f) is (%.3f, %.3f, %.3f), want %@", name, p.x, p.y,
                                 c.x, c.y, c.z, rule))
        }
        return true
    }

    /// The slab checks at the described largest chunk cell, gem centres and ring points, added to `found`.
    static func checkDescribedSlab(_ rgba: [UInt8], _ p: Positions, _ snapshot: Snapshot, _ o: CrystalQuarryTestLayout,
                                   _ sky: CrystalQuarryTestBackdrop, into found: inout Described) {
        typealias T = CrystalQuarryTest
        let scene: Geometry.Layout = Geometry.Layout(snapshot)
        if let cell: Cell = Geometry.largestChunkCell(scene) {
            found.chunk = measure(rgba, p.largestChunk, rank: o.rank(where: { $0.kind == .front && $0.cell == cell }),
                                  o, glow: true, name: "largest chunk \(cell.words)", rule: "slate",
                                  misses: &found.misses, test: { (q: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                                      T.luminance(c) < T.slateLuminance
                                          && T.channelDistance(c, sky.gradient(x: q.x, y: q.y)) >= T.backdropDifference
                                  })
        }
        var critical: Int = 0
        for (index, node) in snapshot.level.nodes.enumerated() {
            let rank: Int? = o.rank(where: { $0.kind == .gem && $0.item == index })
            let gem: SIMD2<Double>? = p.gems.indices.contains(index) ? p.gems[index] : nil
            let name: String = "\(node.kind.rawValue) gem \(node.cell.words)"
            var measured: Bool = false
            switch node.kind {
            case .target:
                guard snapshot.isCommitted, snapshot.isExposed(node: index) else { break }
                measured = measure(rgba, gem, rank: rank, o, glow: true, own: node.cell, name: name, rule: "emerald",
                                   misses: &found.misses, test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                                       T.isEmerald(c)
                                   })
            case .critical:
                let ring: SIMD2<Double>? = p.criticalRings.indices.contains(critical) ? p.criticalRings[critical] : nil
                critical += 1
                measured = measure(rgba, ring, rank: rank, o, glow: true, own: node.cell, name: name + " ring",
                                   rule: "molten rose", misses: &found.misses,
                                   test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in T.isRose(c) })
            case .plain:
                let floor: Double = T.litSlateLuminance + T.gemBrightness
                measured = measure(rgba, gem, rank: rank, o, glow: false, name: name,
                                   rule: String(format: "luminance %.3f", floor), misses: &found.misses,
                                   test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in T.luminance(c) >= floor })
            }
            if measured { found.gems += 1 }
        }
    }

    /// The plan and cue checks at the described selected plane, first fracture, lifted pieces, gauge margin and first
    /// actions bar, added to `found`.
    static func checkDescribedPlan(_ rgba: [UInt8], _ p: Positions, _ snapshot: Snapshot, _ o: CrystalQuarryTestLayout,
                                   _ sky: CrystalQuarryTestBackdrop, into found: inout Described) {
        typealias T = CrystalQuarryTest
        let scene: Geometry.Layout = Geometry.Layout(snapshot)
        if let plane: Int = snapshot.level.planes.firstIndex(of: snapshot.selected) {
            let floor: Double = T.litSlateLuminance + T.planeBrightness
            found.plane = measure(rgba, p.selectedPlane, rank: o.rank(where: { $0.kind == .plane && $0.item == plane }),
                                  o, glow: false, name: "selected plane \(snapshot.selected.words)",
                                  rule: String(format: "luminance %.3f", floor), misses: &found.misses,
                                  test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in T.luminance(c) >= floor })
        }
        if snapshot.isCommitted {
            let broken: Bool = Geometry.marksFailure(snapshot) && !scene.fractureEdges.isEmpty
                && scene.brokenEdges.contains(scene.fractureKey(0))
            if !scene.fractureEdges.isEmpty && !broken {
                found.fracture = measure(rgba, p.firstFracture,
                                         rank: o.rank(where: { $0.kind == .fracture && $0.item == 0 }), o, glow: true,
                                         name: "first fracture", rule: "red above blue", misses: &found.misses,
                                         test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in T.isWarm(c) })
            }
            for (index, piece) in snapshot.report.lifted.enumerated() {
                let at: SIMD2<Double>? = p.lifted.indices.contains(index) ? p.lifted[index] : nil
                if measure(rgba, at, rank: o.rank(where: { $0.kind == .front && $0.cell == piece && $0.lifted }), o,
                           glow: true, name: "lifted piece \(piece.words)", rule: "0.05 from the backdrop",
                           misses: &found.misses, test: { (q: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                               T.channelDistance(c, sky.gradient(x: q.x, y: q.y)) >= T.backdropDifference
                           }) {
                    found.lifted += 1
                }
            }
        }
        found.margin = measure(rgba, p.gaugeMargin, rank: o.rank(where: { $0.kind == .gauge }), o, glow: true,
                               name: "gauge margin", rule: "0.05 from the backdrop", misses: &found.misses,
                               test: { (q: SIMD2<Double>, c: SIMD3<Double>) -> Bool in
                                   T.channelDistance(c, sky.gradient(x: q.x, y: q.y)) >= T.backdropDifference
                               })
        if Geometry.litActions(snapshot) > 0 {
            let bar: Int? = o.rank(where: { $0.kind == .actionsBar && $0.item == 0 })
            found.bar = measure(rgba, p.firstActionsBar, rank: bar, o, glow: true, name: "actions bar 0",
                                rule: "red above blue", misses: &found.misses,
                                test: { (_: SIMD2<Double>, c: SIMD3<Double>) -> Bool in T.isWarm(c) })
        }
    }

    /// The pixel checks at every described position of `p` on `rgba` (`snapshot` drawn at `tier`).
    static func describedReport(_ rgba: [UInt8], _ p: Positions, snapshot: Snapshot, tier: Int) -> Described {
        var found: Described = Described()
        let o: CrystalQuarryTestLayout = CrystalQuarryTest.layout(snapshot, tier: tier)
        guard let sky: CrystalQuarryTestBackdrop = CrystalQuarryTest.backdrop() else {
            found.misses.append("an empty target")
            return found
        }
        checkDescribedSlab(rgba, p, snapshot, o, sky, into: &found)
        checkDescribedPlan(rgba, p, snapshot, o, sky, into: &found)
        return found
    }

    // MARK: Drawing one frame

    /// What drawing one golden frame produced.
    struct Drawn {
        /// The picture (RGBA8, rows top-down).
        var rgba: [UInt8]
        /// The snapshot the presenter drew.
        var snapshot: Snapshot
        /// The frame time of the picture.
        var time: Double
        /// What the described-position checks measured.
        var described: Described
    }

    /// Draws `frame` through the session and checks it against its golden snapshot, the CPU reference, its
    /// description and the feature-533 frame checks; returns what it drew. `session` stays open for further stills.
    static func drawAndCheck(_ session: ExperienceSession, _ frame: Frame) async throws
        -> (shell: CrystalQuarryTest.Shell, drawn: Drawn) {
        let shell: CrystalQuarryTest.Shell = try await open(session, frame: frame)
        CrystalQuarryTest.pin(session, shell, tier: frame.tier)
        let time: Double = frame.commits ? CrystalQuarryTest.settledTime(shell) : frame.time
        if frame.commits { _ = try CrystalQuarryTest.still(session, time: time) }
        let rgba: [UInt8] = try CrystalQuarryTest.still(session, time: time)
        let drawn: Snapshot = try #require(shell.presenter.lastSnapshot, "\(frame.name): no snapshot")
        let golden: Snapshot = try Golden.snapshot(frame)
        let misses: [String] = snapshotMisses(drawn, golden, time: !frame.commits)
        #expect(misses.isEmpty, "\(frame.name): the drawn snapshot differs from the golden one: \(misses)")
        #expect(golden.time == frame.time && golden.liftFraction == frame.liftFraction,
                "\(frame.name): golden time \(golden.time), lift \(golden.liftFraction)")
        #expect(drawn.time == time, "\(frame.name): drawn at \(drawn.time), not \(time)")
        let reference: Snapshot = CrystalQuarryTest.settledSnapshot(
            try CrystalQuarryTest.coreAfter(frame.level, setUp(frame)), time: time)
        #expect(drawn == reference, "\(frame.name): the drawn snapshot is not the CPU reference's")
        #expect(shell.presenter.fallbackReason == nil, "\(frame.name): \(shell.presenter.fallbackReason ?? "")")
        #expect(shell.presenter.tierLog.last?.tier == frame.tier, "\(frame.name): tier log")
        let object: [String: Any] = try description(frame)
        var valueMissed: [String] = identityMisses(object, frame: frame)
        valueMissed += countMisses(object, golden: drawn)
        valueMissed += valueMisses(object, golden: drawn)
        valueMissed += tableMisses(object)
        #expect(valueMissed.isEmpty, "\(frame.name): \(Array(valueMissed.prefix(8)))")
        var positionMissed: [String] = []
        let positions: Positions = describedPositions(object, misses: &positionMissed)
        positionMissed += positionMisses(positions, snapshot: drawn)
        #expect(positionMissed.isEmpty, "\(frame.name): \(Array(positionMissed.prefix(8)))")
        let found: Described = describedReport(rgba, positions, snapshot: drawn, tier: frame.tier)
        #expect(found.slab >= 1, "\(frame.name): no described slab point was clear")
        #expect(found.margin, "\(frame.name): the described gauge margin was not clear")
        if Geometry.litActions(drawn) > 0 {
            #expect(found.bar, "\(frame.name): the described first actions bar was not clear")
        }
        #expect(found.misses.isEmpty, "\(frame.name): \(Array(found.misses.prefix(8)))")
        print("crystal-quarry golden \(frame.name): chunk \(found.chunk); gems \(found.gems); plane \(found.plane); "
              + "fracture \(found.fracture); lifted \(found.lifted); margin \(found.margin); bar \(found.bar)")
        CrystalQuarryTest.checkFrame(rgba, snapshot: drawn, tier: frame.tier, "golden \(frame.name)")
        return (shell, Drawn(rgba: rgba, snapshot: drawn, time: time, described: found))
    }

    // MARK: Tests

    /// The golden set is the 17 frames of clarification Q3 in their fixed order with their actions and lift
    /// fractions; every description is complete and the API agrees with itself (digest, manifest, compare).
    @Test func theGoldenSetIsTheSeventeenFramesOfQ3() throws {
        let frames: [Frame] = Golden.frames
        #expect(frames.count == Self.frameCount, "\(frames.count) golden frames")
        #expect(Golden.width == CrystalQuarryTest.width && Golden.height == CrystalQuarryTest.height)
        #expect(Golden.quantum == Self.quantum && Golden.levels == Self.levels && Golden.time == 0)
        #expect(Golden.writeSwitch == "CRYSTAL_QUARRY_WRITE_GOLDEN" && Golden.failedLevel == 1)
        var expectedNames: [String] = []
        for level in Self.levels {
            for tier in 0..<3 { expectedNames.append(Self.frameName(level: level, tier: tier)) }
        }
        expectedNames += ["hero", "failed"]
        var names: [String] = []
        for frame in frames { names.append(frame.name) }
        #expect(names == expectedNames, "names \(names)")
        for level in Self.levels {
            let plan: [CrystalQuarryAction] = try CrystalQuarryTest.certifiedPlan(level)
            let list: [Frame] = Self.tierFrames(level: level)
            #expect(list.count == 3, "level \(level): \(list.count) tier frames")
            for (tier, frame) in list.enumerated() {
                #expect(frame.tier == tier && frame.time == 0, "\(frame.name): tier \(frame.tier), time \(frame.time)")
                #expect(frame.actions == plan, "\(frame.name): not the certified plan's planning actions")
                #expect(!frame.commits && frame.liftFraction == 0, "\(frame.name): open, lift fraction 0")
                #expect(!frame.actions.contains(.commit), "\(frame.name): the commit is not an action")
            }
        }
        let hero: Frame = try #require(Self.named("hero"))
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        #expect(hero.level == heroLevel && hero.tier == 0 && hero.commits && hero.liftFraction == 1)
        let heroPlan: [CrystalQuarryAction] = try CrystalQuarryTest.certifiedPlan(heroLevel)
        #expect(hero.actions == heroPlan, "hero: the certified plan")
        let failed: Frame = try #require(Self.named("failed"))
        #expect(failed.level == 1 && failed.tier == 0 && failed.actions.isEmpty && failed.commits
                && failed.liftFraction == 1, "failed: level 1, an immediate commit, lift fraction 1")
        let manifest: Data = try Golden.manifest()
        for frame in frames {
            let object: [String: Any] = try Self.description(frame)
            let identity: [String] = Self.identityMisses(object, frame: frame)
            #expect(identity.isEmpty, "\(frame.name): \(identity)")
            let tables: [String] = Self.tableMisses(object)
            #expect(tables.isEmpty, "\(frame.name): \(Array(tables.prefix(8)))")
            let digest: String = try Golden.digest(frame)
            let again: String = try Golden.digest(frame)
            #expect(digest.count == 64 && digest == again, "\(frame.name): digest \(digest)")
            let compared: String? = try Golden.compare(frame, pinned: manifest)
            #expect(compared == nil, "\(frame.name): \(compared ?? "")")
        }
    }

    /// The three tier frames of each golden level draw their golden snapshot and match their description; the tier
    /// changes no description position, count or value.
    @Test(arguments: [1, 21, 41, 61, 81])
    func theLevelFramesMatchTheirDescriptions(level: Int) async throws {
        let frames: [Frame] = Self.tierFrames(level: level)
        #expect(frames.count == 3, "level \(level): \(frames.count) tier frames")
        var snapshots: [Snapshot] = []
        for frame in frames {
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            let result: (shell: CrystalQuarryTest.Shell, drawn: Drawn) = try await Self.drawAndCheck(session, frame)
            let drawn: Snapshot = result.drawn.snapshot
            #expect(drawn.stage == .playing && drawn.failure == nil, "\(frame.name): \(drawn.stage), predicted win")
            #expect(drawn.liftFraction == 0 && drawn.time == 0, "\(frame.name): lift \(drawn.liftFraction)")
            snapshots.append(drawn)
            session.qualityPin = 0
        }
        if snapshots.count == 3 {
            #expect(snapshots[0] == snapshots[1] && snapshots[1] == snapshots[2], "level \(level): tier snapshots")
        }
    }

    /// The hero frame draws the hero scenario's committed, settled level and matches its description.
    @Test func theHeroFrameMatchesItsDescription() async throws {
        let frame: Frame = try #require(Self.named("hero"))
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let result: (shell: CrystalQuarryTest.Shell, drawn: Drawn) = try await Self.drawAndCheck(session, frame)
        let drawn: Snapshot = result.drawn.snapshot
        #expect(drawn.stage == .won && drawn.isWon && drawn.failure == nil, "hero: \(drawn.stage)")
        #expect(drawn.liftFraction == 1, "hero: lift \(drawn.liftFraction)")
        #expect(Self.expectedBroken(drawn) == 0, "hero: no broken mark on a won level")
        #expect(!drawn.report.lifted.isEmpty, "hero: the won plan lifts pieces")
        session.qualityPin = 0
    }

    /// The failed frame draws level 1 after an immediate commit (failing `buried`), matches its description and shows
    /// the broken mark on the buried target.
    @Test func theFailedFrameMatchesItsDescriptionAndDrawsTheBrokenMark() async throws {
        typealias T = CrystalQuarryTest
        let frame: Frame = try #require(Self.named("failed"))
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let result: (shell: T.Shell, drawn: Drawn) = try await Self.drawAndCheck(session, frame)
        let drawn: Snapshot = result.drawn.snapshot
        #expect(drawn.stage == .failed && drawn.liftFraction == 1, "failed: \(drawn.stage), lift \(drawn.liftFraction)")
        let failure: CrystalQuarryFailure = try #require(drawn.failure, "failed: no failure")
        guard case let .buried(node) = failure else {
            Issue.record("failed: the start plan fails buried, not \(failure)")
            return
        }
        #expect(Self.expectedBroken(drawn) > 0, "failed: the broken mark is counted")
        let scene: Geometry.Layout = Geometry.Layout(drawn)
        let centre: SIMD3<Double> = scene.gemCentre(node)
        let p: SIMD2<Double> = try #require(T.pixel(centre), "failed: the buried target does not project")
        let edge: SIMD3<Double> = centre + SIMD3<Double>(Geometry.targetRadius * scene.s, 0, 0)
        let q: SIMD2<Double> = try #require(T.pixel(edge))
        let radius: Double = ((q - p) * (q - p)).sum().squareRoot()
        let o: CrystalQuarryTestLayout = T.layout(drawn, tier: frame.tier)
        let rank: Int? = o.rank(where: { $0.kind == .gem && $0.item == node })
        let clear: Bool = rank.map {
            o.isClear(p, after: $0, clearance: T.clearance, glow: true, own: drawn.level.nodes[node].cell)
        } ?? false
        let w: Int = T.width
        let h: Int = T.height
        if clear {
            let marked: Bool = T.anyPixel(result.drawn.rgba, near: p, radius: radius, width: w, height: h,
                                          where: T.isBroken)
            #expect(marked, "failed: the buried target's star is broken at tier \(frame.tier)")
        } else {
            // Something drawn later (sparkle, dust or a glow) may cover the star at tier 0; level-2 draws none of
            // them, so the broken material shows exactly there (feature 533's failed-commit check).
            T.pin(session, result.shell, tier: 2)
            let plain: [UInt8] = try T.still(session, time: result.drawn.time)
            let marked: Bool = T.anyPixel(plain, near: p, radius: radius, width: w, height: h, where: T.isBroken)
            #expect(marked, "failed: the buried target's star is broken at tier 2")
        }
        print("crystal-quarry golden failed: broken mark measured at tier \(clear ? frame.tier : 2)")
        session.qualityPin = 0
    }
}
#endif
