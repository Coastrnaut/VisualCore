// StarlightSurveyorsRegressionGoldenFrameTests — feature 548 (R02-G25-08) T-R02G2508-005 (agent C; FR-R02G2508-004,
// 008; the golden set of FR-R02G2508-003; SC-R02G2508-003; clarification Q3; research R7, R9, R15). User Story 2.
// Through the one app's session host, each of the 17 code-only golden frames of `StarlightSurveyorsGolden.frames`
// (certified levels 1, 21, 41, 61 and 81 at tiers 0, 1 and 2, each after the witness plan less its final lock and the
// commit: stage playing, every earlier checkpoint locked and drawn as ghosts, the last checkpoint's pairs in the
// preview, crystal fraction 0; the hero frame: the hero scenario's level after the witness plan and its commit, won,
// tier 0, crystal fraction 1; the failed frame: level 1 after an immediate commit, failing `unfinished`, tier 0,
// crystal fraction 0) is drawn off screen at the frame-check size 1,152 × 768 of `StarlightSurveyorsTest` with the
// frame's tier pinned, through the authored camera (no orbit gesture is made). Seed s opens level s % 100 + 1, so a
// frame of level L opens at seed L − 1 (`StarlightSurveyorsExperienceCore.seed(forLevel:)`, checked against
// `levelNumber(forSeed:)`); the frame's actions go through the adapter (`gimbal.turn`, `zoom.step`,
// `checkpoint.lock`), then `alignment.commit` when the frame commits. The 15 level frames and the failed frame are
// drawn at time 0 (crystal fraction 0); the hero at the settled time of `StarlightSurveyorsTest.settledTime` after one
// settling still (crystal fraction 1, the glow faded in by the frame clock since feature 546). The snapshot the
// presenter drew equals `StarlightSurveyorsGolden.snapshot(frame)` in every field but the presentation time (equal too
// for a frame drawn at time 0) and the CPU reference of the same state (`StarlightSurveyorsTest.coreAfter`,
// `settledSnapshot`), so the rendered frame is the golden one.
//
// The description (`StarlightSurveyorsGolden.description`, read here as plain JSON so that only the public API and the
// key names of data-model.md are relied on) carries the identity, the counts (every one of the 28 element kinds of
// `paintOrder`, the drawn and ghost pairs, held lenses, locked and total checkpoints and the broken pieces), the values
// (stage, crystal fraction in millionths, pose, failure, actions left, budget), the 26 palette colours (each the 8-bit
// sRGB of `StarlightSurveyorsPalette.all`'s colour of that name) and the 32 materials (`StarlightSurveyorsMaterial`,
// codes 0 … 31 with their names); its counts and values are recomputed here from the drawn snapshot, and it puts every
// reference point of `referencePoints` (designated, bright and plain stars, lens points, bezel points, plate corners,
// pips, the first actions bar and the gauge margin, by kind and in order) where the test's own CPU projection
// (`StarlightSurveyorsTest.referencePixels`) puts them, within one 1/8-pixel quantum per axis; every described point
// is on screen. Since the described points are the reference pixels within 1/8 pixel, the pixels are then checked at
// them by the feature-543 frame checks (`StarlightSurveyorsTest.checkFrame`: the 6-pixel clearance, the 3-pixel
// search radius and the colour tolerances) against the presenter's last snapshot. The presenter's `fallbackReason`
// must be nil: a fallback frame fails naming the reason. The failed frame also draws the broken mark: the first
// checkpoint's pip shows the broken violet (`StarlightSurveyorsTest.isBroken`) inside its projected diameter, measured
// at tier 0 when its centre is clear of every later triangle and the glow, else on a level-2 still of the same state
// (no glow, sparkle or dust). One test for the set and the descriptions, one per level for its three tier frames, one
// for the hero frame and one for the failed frame, each well under 10 s. Modelled on
// `CrystalQuarryRegressionGoldenFrameTests` (feature 538) and the feature-543 `StarlightSurveyorsRenderTests`.
// Synthetic data, explicit types, plain loops, no sleep, no wall-clock assertion.
#if os(iOS)
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath

/// The golden frames of Starlight Surveyors drawn on the simulator against their code-made descriptions.
@MainActor
@Suite(.serialized) struct StarlightSurveyorsRegressionGoldenFrameTests {
    typealias Geometry = StarlightSurveyorsSceneGeometry
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    typealias Palette = StarlightSurveyorsPalette
    typealias Golden = StarlightSurveyorsGolden
    typealias Frame = StarlightSurveyorsGolden.Frame
    typealias Core = StarlightSurveyorsExperienceCore
    typealias Point = StarlightSurveyorsReferencePoint

    /// The described positions of one frame, in pixels (nil for a null position), by reference point kind in order.
    struct Positions {
        /// The positions of every list kind, by kind.
        var lists: [Point.Kind: [SIMD2<Double>?]] = [:]
        /// The first actions bar.
        var actionsBar: SIMD2<Double>?
        /// The gauge plate's left margin.
        var gaugeMargin: SIMD2<Double>?
    }

    /// The certified levels of the golden set drawn at every tier, one per band (clarification Q3).
    static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The number of golden frames (clarification Q3).
    static let frameCount: Int = 17
    /// Positions are described at steps of 1/`quantum` pixel (clarification Q3: 1/8 pixel); one step is the tolerance.
    static let quantum: Int = 8
    /// A rounding allowance on top of one quantum (pixels).
    static let slack: Double = 1e-6
    /// The palette colours described (clarification Q3: 26 today).
    static let paletteCount: Int = 26
    /// The material entries described (clarification Q3: 32 today, codes 0 … 31).
    static let materialCount: Int = 32
    /// The element kinds counted (clarification Q3: 28).
    static let elementCount: Int = 28
    /// The top-level keys of the description, sorted (data-model.md "Description").
    static let topKeys: [String] = [
        "counts", "height", "level", "materials", "name", "palette", "positions", "quantum", "tier", "values", "width",
    ]
    /// The position keys of the description, sorted.
    static let positionKeys: [String] = [
        "actionsBar", "bezelPoints", "brightStars", "designatedStars", "gaugeMargin", "lensPoints", "pips",
        "plainStars", "plateCorners",
    ]
    /// The list position keys with their reference point kinds and words, in the reference order.
    static let listKeys: [(key: String, kind: Point.Kind, word: String)] = [
        ("designatedStars", .designatedStar, "designated star"), ("brightStars", .brightStar, "bright star"),
        ("plainStars", .plainStar, "plain star"), ("lensPoints", .lensPoint, "lens point"),
        ("bezelPoints", .bezelPoint, "bezel point"), ("plateCorners", .plateCorner, "plate corner"),
        ("pips", .pip, "pip"),
    ]
    /// The count names of the description (data-model.md "Description").
    static let countNames: [String] = [
        "broken", "checkpoints", "drawnPairs", "elements", "ghostPairs", "heldLenses", "lockedCheckpoints",
    ]
    /// The value names of the description (data-model.md "Description").
    static let valueNames: [String] = ["actionsLeft", "budget", "crystalFraction", "failure", "pose", "stage"]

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

    /// The kernel actions `frame` makes through the adapter: its actions, then the commit when it commits.
    static func setUp(_ frame: Frame) -> [StarlightSurveyorsAction] {
        frame.commits ? frame.actions + [.commit] : frame.actions
    }

    /// The frame time `frame` is drawn at: the settled time for the won hero, 0 for every other frame.
    static func time(_ frame: Frame, _ shell: StarlightSurveyorsTest.Shell) -> Double {
        frame.name == "hero" ? StarlightSurveyorsTest.settledTime(shell) : frame.time
    }

    /// Opens `frame`'s level (seed level − 1) and makes the frame's actions through the adapter, each expected to be
    /// accepted (the commit included when the frame commits); checks the level and that motion is on.
    static func open(_ session: ExperienceSession, frame: Frame) async throws -> StarlightSurveyorsTest.Shell {
        let seed: UInt64 = Core.seed(forLevel: frame.level)
        #expect(seed == UInt64(frame.level - 1), "\(frame.name): seed \(seed) is not level − 1")
        #expect(Core.levelNumber(forSeed: seed) == frame.level, "\(frame.name): seed \(seed)")
        let shell: StarlightSurveyorsTest.Shell = try await StarlightSurveyorsTest.open(session, seed: seed,
                                                                                    setUp: setUp(frame))
        let opened: Core = try StarlightSurveyorsTest.core(shell)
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

    /// The described positions of `object`; a malformed or missing position object is a miss.
    static func describedPositions(_ object: [String: Any], misses: inout [String]) -> Positions {
        var p: Positions = Positions()
        guard let positions = object["positions"] as? [String: Any] else {
            misses.append("no positions object")
            return p
        }
        let keys: [String] = positions.keys.sorted()
        if keys != Self.positionKeys { misses.append("position keys \(keys)") }
        var malformed: Bool = false
        for entry in Self.listKeys {
            p.lists[entry.kind] = Self.positions(positions[entry.key], malformed: &malformed)
        }
        p.actionsBar = position(positions["actionsBar"], malformed: &malformed)
        p.gaugeMargin = position(positions["gaugeMargin"], malformed: &malformed)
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
        if shown.pose != golden.pose { misses.append("pose") }
        if shown.locks != golden.locks { misses.append("locks \(shown.locks.count), golden \(golden.locks.count)") }
        if shown.report != golden.report { misses.append("report") }
        if shown.failure != golden.failure { misses.append("failure \(String(describing: shown.failure))") }
        if shown.actionsLeft != golden.actionsLeft {
            misses.append("actions left \(shown.actionsLeft), golden \(golden.actionsLeft)")
        }
        if shown.budget != golden.budget { misses.append("budget \(shown.budget), golden \(golden.budget)") }
        if shown.crystalFraction != golden.crystalFraction {
            misses.append("crystal fraction \(shown.crystalFraction), golden \(golden.crystalFraction)")
        }
        if shown.preview != golden.preview { misses.append("preview") }
        if shown.grabbed != golden.grabbed { misses.append("grabbed ring") }
        if shown.inspected != golden.inspected { misses.append("inspected target") }
        if shown.orbit != golden.orbit { misses.append("orbit") }
        if time && shown.time != golden.time { misses.append("time \(shown.time), golden \(golden.time)") }
        if time && misses.isEmpty && shown != golden { misses.append("an unnamed field") }
        return misses
    }

    /// The broken pieces `snapshot` draws, recomputed here from the tier-0 layout: the instrument and sprite pieces
    /// that carry the broken mark.
    static func expectedBroken(_ snapshot: Snapshot) -> Int {
        let layout: Geometry.Layout = Geometry.Layout(snapshot)
        var count: Int = 0
        for piece in Geometry.instrumentPieces(layout) where piece.broken { count += 1 }
        for piece in Geometry.spritePieces(layout) where piece.broken { count += 1 }
        return count
    }

    /// The element counts `snapshot` must be described with, by kind name (every kind, zero kept).
    static func expectedElements(_ snapshot: Snapshot) -> [String: Int] {
        var result: [String: Int] = [:]
        for kind in StarlightSurveyorsElement.Kind.allCases { result[String(describing: kind)] = 0 }
        for element in Geometry.paintOrder(snapshot) {
            let key: String = String(describing: element.kind)
            result[key] = (result[key] ?? 0) + 1
        }
        return result
    }

    /// The plain counts `snapshot` must be described with, by name.
    static func expectedCounts(_ snapshot: Snapshot) -> [String: Int] {
        var held: Int = 0
        for index in snapshot.level.lenses.indices where snapshot.isHeld(lens: index) { held += 1 }
        return [
            "drawnPairs": snapshot.drawnPairs.count, "ghostPairs": snapshot.ghostPairs.count, "heldLenses": held,
            "lockedCheckpoints": snapshot.locks.count, "checkpoints": snapshot.level.checkpoints.count,
            "broken": expectedBroken(snapshot),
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
        let width: Int = StarlightSurveyorsTest.width
        let height: Int = StarlightSurveyorsTest.height
        if integer(object["width"]) != width || integer(object["height"]) != height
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
        for name in Self.countNames where name != "elements" {
            let described: Int? = integer(counts[name])
            if described != expected[name] {
                let shown: String = described.map { String($0) } ?? "missing"
                misses.append("count \(name) \(shown), snapshot \(expected[name] ?? -1)")
            }
        }
        guard let elements = counts["elements"] as? [String: Any] else {
            misses.append("no elements object")
            return misses
        }
        if elements.count != Self.elementCount { misses.append("\(elements.count) element kinds") }
        let drawn: [String: Int] = expectedElements(golden)
        for name in drawn.keys.sorted() where integer(elements[name]) != drawn[name] {
            let shown: String = integer(elements[name]).map { String($0) } ?? "missing"
            misses.append("count elements.\(name) \(shown), paint order \(drawn[name] ?? -1)")
        }
        return misses
    }

    /// The case name of a failure, as the description names it.
    static func caseName(_ failure: StarlightSurveyorsFailure) -> String {
        switch failure {
        case .depth: "depth"
        case .edge: "edge"
        case .aperture: "aperture"
        case .glare: "glare"
        case .unfinished: "unfinished"
        }
    }

    /// The values of `object` against `golden`; the misses.
    static func valueMisses(_ object: [String: Any], golden: Snapshot) -> [String] {
        var misses: [String] = []
        guard let values = object["values"] as? [String: Any] else { return ["no values object"] }
        let keys: [String] = values.keys.sorted()
        if keys != Self.valueNames { misses.append("value names \(keys)") }
        let integers: [(name: String, value: Int)] = [
            ("crystalFraction", Int((golden.crystalFraction * 1_000_000).rounded())),
            ("actionsLeft", golden.actionsLeft), ("budget", golden.budget),
        ]
        for entry in integers where integer(values[entry.name]) != entry.value {
            misses.append("value \(entry.name) \(String(describing: values[entry.name])), snapshot \(entry.value)")
        }
        if let stage = values["stage"] as? String, stage != golden.stage.rawValue {
            misses.append("value stage \(stage), snapshot \(golden.stage.rawValue)")
        } else if values["stage"] == nil {
            misses.append("value stage missing")
        }
        var expectedFailure: String?
        if golden.stage == .failed || golden.stage == .result, let failure = golden.failure {
            expectedFailure = caseName(failure)
        }
        let failure: String? = values["failure"] as? String
        if failure != expectedFailure {
            misses.append("value failure \(failure ?? "null"), snapshot \(expectedFailure ?? "null")")
        }
        guard let pose = values["pose"] as? [String: Any] else {
            misses.append("value pose is not an object")
            return misses
        }
        let angles: [(name: String, value: Int)] = [
            ("x", golden.pose.x), ("y", golden.pose.y), ("z", golden.pose.z), ("zoom", golden.pose.zoom),
        ]
        for angle in angles where integer(pose[angle.name]) != angle.value {
            misses.append("value pose.\(angle.name) \(String(describing: pose[angle.name])), snapshot \(angle.value)")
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
        let cases: [StarlightSurveyorsMaterial] = StarlightSurveyorsMaterial.allCases
        if materials.count != Self.materialCount || cases.count != Self.materialCount {
            misses.append("\(materials.count) materials described, \(cases.count) cases")
        }
        for (index, material) in cases.enumerated() {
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
        let pixels: [SIMD2<Double>?] = StarlightSurveyorsTest.referencePixels(snapshot)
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
            ("actions bar", .actionsBar, p.actionsBar), ("gauge margin", .gaugeMargin, p.gaugeMargin),
        ]
        for single in singles {
            let expected: SIMD2<Double>? = reference[single.kind]?.first ?? nil
            if !near(single.described, expected) {
                misses.append("\(single.word) at \(text(single.described)), projected \(text(expected))")
            }
        }
        var all: [SIMD2<Double>?] = [p.actionsBar, p.gaugeMargin]
        for entry in Self.listKeys {
            let described: [SIMD2<Double>?] = p.lists[entry.kind] ?? []
            let expected: [SIMD2<Double>?] = reference[entry.kind] ?? []
            all += described
            if described.count != expected.count {
                misses.append("\(described.count) \(entry.word) points, projected \(expected.count)")
                continue
            }
            for index in expected.indices where !near(described[index], expected[index]) {
                misses.append("\(entry.word) \(index) at \(text(described[index])), projected "
                              + "\(text(expected[index]))")
            }
        }
        let width: Int = StarlightSurveyorsTest.width
        let height: Int = StarlightSurveyorsTest.height
        for point in all {
            guard let point else {
                misses.append("a described point does not project")
                continue
            }
            if !StarlightSurveyorsTest.inside(point, width: width, height: height) {
                misses.append("described point \(text(point)) is off screen")
            }
        }
        if p.gaugeMargin == nil { misses.append("no gauge margin described") }
        let pips: Int = (p.lists[.pip] ?? []).count
        if pips != snapshot.level.checkpoints.count {
            misses.append("\(pips) pips described, \(snapshot.level.checkpoints.count) checkpoints")
        }
        return misses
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
        /// What the frame checks measured.
        var report: StarlightSurveyorsCheckReport
    }

    /// Draws `frame` through the session and checks it against its golden snapshot, the CPU reference, its
    /// description and the feature-543 frame checks; returns what it drew. `session` stays open for further stills.
    static func drawAndCheck(_ session: ExperienceSession, _ frame: Frame) async throws
        -> (shell: StarlightSurveyorsTest.Shell, drawn: Drawn) {
        let shell: StarlightSurveyorsTest.Shell = try await open(session, frame: frame)
        StarlightSurveyorsTest.pin(session, shell, tier: frame.tier)
        let time: Double = Self.time(frame, shell)
        let settles: Bool = frame.name == "hero"
        if settles { _ = try StarlightSurveyorsTest.still(session, time: time) }
        let rgba: [UInt8] = try StarlightSurveyorsTest.still(session, time: time)
        if let reason = shell.presenter.fallbackReason {
            Issue.record("\(frame.name): drawn by the fallback: \(reason)")
        }
        let drawn: Snapshot = try #require(shell.presenter.lastSnapshot, "\(frame.name): no snapshot")
        let golden: Snapshot = try Golden.snapshot(frame)
        let misses: [String] = snapshotMisses(drawn, golden, time: !settles)
        #expect(misses.isEmpty, "\(frame.name): the drawn snapshot differs from the golden one: \(misses)")
        #expect(golden.time == frame.time && golden.crystalFraction == frame.crystalFraction,
                "\(frame.name): golden time \(golden.time), crystal \(golden.crystalFraction)")
        #expect(drawn.time == time, "\(frame.name): drawn at \(drawn.time), not \(time)")
        let reference: Snapshot = StarlightSurveyorsTest.settledSnapshot(
            try StarlightSurveyorsTest.coreAfter(frame.level, setUp(frame)), time: time)
        #expect(drawn == reference, "\(frame.name): the drawn snapshot is not the CPU reference's")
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
        // The described points are the reference pixels within 1/8 pixel: the frame checks measure the pixels there.
        let report: StarlightSurveyorsCheckReport = StarlightSurveyorsTest.checkFrame(
            rgba, snapshot: drawn, tier: frame.tier, "golden \(frame.name)")
        if !drawn.isCommitted && drawn.actionsLeft > 0 {
            #expect(report.barChecked, "\(frame.name): the described first actions bar was not clear")
        }
        return (shell, Drawn(rgba: rgba, snapshot: drawn, time: time, report: report))
    }

    // MARK: Tests

    /// The golden set is the 17 frames of clarification Q3 in their fixed order with their actions and crystal
    /// fractions; every description is complete and the API agrees with itself (digest, manifest, compare).
    @Test func theGoldenSetIsTheSeventeenFramesOfQ3() throws {
        let frames: [Frame] = Golden.frames
        #expect(frames.count == Self.frameCount, "\(frames.count) golden frames")
        #expect(Golden.width == StarlightSurveyorsTest.width && Golden.height == StarlightSurveyorsTest.height)
        #expect(Golden.quantum == Self.quantum && Golden.levels == Self.levels && Golden.time == 0)
        #expect(Golden.writeSwitch == "STARLIGHT_SURVEYORS_WRITE_GOLDEN" && Golden.failedLevel == 1)
        var expectedNames: [String] = []
        for level in Self.levels {
            for tier in 0..<3 { expectedNames.append(Self.frameName(level: level, tier: tier)) }
        }
        expectedNames += ["hero", "failed"]
        var names: [String] = []
        for frame in frames { names.append(frame.name) }
        #expect(names == expectedNames, "names \(names)")
        for level in Self.levels {
            let plan: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.certifiedPlan(level)
            #expect(plan.last == .lock, "level \(level): the witness plan ends with the final lock")
            let open: [StarlightSurveyorsAction] = Array(plan.dropLast())
            let list: [Frame] = Self.tierFrames(level: level)
            #expect(list.count == 3, "level \(level): \(list.count) tier frames")
            for (tier, frame) in list.enumerated() {
                #expect(frame.tier == tier && frame.time == 0, "\(frame.name): tier \(frame.tier), time \(frame.time)")
                #expect(frame.actions == open, "\(frame.name): not the witness plan less its final lock")
                #expect(!frame.commits && frame.crystalFraction == 0, "\(frame.name): open, crystal fraction 0")
                #expect(!frame.actions.contains(.commit), "\(frame.name): the commit is not an action")
            }
        }
        let hero: Frame = try #require(Self.named("hero"))
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        #expect(hero.level == heroLevel && hero.tier == 0 && hero.commits && hero.crystalFraction == 1)
        let heroPlan: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.certifiedPlan(heroLevel)
        #expect(hero.actions == heroPlan, "hero: the witness plan")
        let failed: Frame = try #require(Self.named("failed"))
        #expect(failed.level == 1 && failed.tier == 0 && failed.actions.isEmpty && failed.commits
                && failed.crystalFraction == 0, "failed: level 1, an immediate commit, crystal fraction 0")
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
    /// changes no snapshot and no reference pixel.
    @Test(arguments: [1, 21, 41, 61, 81])
    func theLevelFramesMatchTheirDescriptions(level: Int) async throws {
        let frames: [Frame] = Self.tierFrames(level: level)
        #expect(frames.count == 3, "level \(level): \(frames.count) tier frames")
        var snapshots: [Snapshot] = []
        for frame in frames {
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            let result: (shell: StarlightSurveyorsTest.Shell, drawn: Drawn) = try await Self.drawAndCheck(session,
                                                                                                          frame)
            let drawn: Snapshot = result.drawn.snapshot
            let checkpoints: Int = drawn.level.checkpoints.count
            #expect(drawn.stage == .playing, "\(frame.name): \(drawn.stage)")
            #expect(drawn.crystalFraction == 0 && drawn.time == 0, "\(frame.name): crystal \(drawn.crystalFraction)")
            #expect(drawn.locks.count == checkpoints - 1, "\(frame.name): \(drawn.locks.count) locks")
            #expect(!drawn.drawnPairs.isEmpty, "\(frame.name): the last checkpoint's pairs are previewed")
            #expect(Self.expectedBroken(drawn) == 0, "\(frame.name): no broken mark while playing")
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
        let result: (shell: StarlightSurveyorsTest.Shell, drawn: Drawn) = try await Self.drawAndCheck(session, frame)
        let drawn: Snapshot = result.drawn.snapshot
        #expect(drawn.stage == .won && drawn.isWon, "hero: \(drawn.stage)")
        #expect(drawn.crystalFraction == 1, "hero: crystal \(drawn.crystalFraction)")
        #expect(drawn.locks.count == drawn.level.checkpoints.count, "hero: every checkpoint locked")
        #expect(Self.expectedBroken(drawn) == 0, "hero: no broken mark on a won level")
        print("starlight-surveyors golden hero: pips measured \(result.drawn.report.pipsChecked) of "
              + "\(drawn.level.checkpoints.count)")
        session.qualityPin = 0
    }

    /// The failed frame draws level 1 after an immediate commit (failing `unfinished`), matches its description and
    /// shows the broken mark on the first checkpoint's pip.
    @Test func theFailedFrameMatchesItsDescriptionAndDrawsTheBrokenMark() async throws {
        typealias T = StarlightSurveyorsTest
        let frame: Frame = try #require(Self.named("failed"))
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let result: (shell: T.Shell, drawn: Drawn) = try await Self.drawAndCheck(session, frame)
        let drawn: Snapshot = result.drawn.snapshot
        #expect(drawn.stage == .failed && drawn.crystalFraction == 0,
                "failed: \(drawn.stage), crystal \(drawn.crystalFraction)")
        let failure: StarlightSurveyorsFailure = try #require(drawn.failure, "failed: no failure")
        guard case let .unfinished(checkpoint, locked, _) = failure else {
            Issue.record("failed: the opening commit fails unfinished, not \(failure)")
            return
        }
        #expect(checkpoint == 0 && locked == 0, "failed: checkpoint \(checkpoint), locked \(locked)")
        #expect(Self.expectedBroken(drawn) > 0, "failed: the broken mark is counted")
        var pipCentre: SIMD3<Double>?
        for point in Geometry.referencePoints(drawn) where point.kind == .pip && point.index == 0 {
            pipCentre = point.centre
        }
        let centre: SIMD3<Double> = try #require(pipCentre, "failed: the first pip is a reference point")
        let count: Int = Swift.max(drawn.level.checkpoints.count, 1)
        let diameter: Double = Swift.min(0.06, 1.4 / (2 * Double(count)))
        let p: SIMD2<Double> = try #require(T.pixel(centre), "failed: the first pip does not project")
        let q: SIMD2<Double> = try #require(T.pixel(centre + SIMD3<Double>(diameter, 0, 0)))
        let radius: Double = ((q - p) * (q - p)).sum().squareRoot()
        let o: StarlightSurveyorsTestLayout = T.layout(drawn, tier: frame.tier)
        var clear: Bool = false
        if let run = o.ownRun(p, materials: T.pipMaterials) {
            clear = o.isClear(p, after: run.upperBound, clearance: T.clearance, glow: true)
        }
        let w: Int = T.width
        let h: Int = T.height
        if clear {
            let marked: Bool = T.anyPixel(result.drawn.rgba, near: p, radius: radius, width: w, height: h,
                                          where: T.isBroken)
            #expect(marked, "failed: the first pip is broken at tier \(frame.tier)")
        } else {
            // Something drawn later (sparkle, dust or a glow) may cover the pip at tier 0; level-2 draws none of
            // them, so the broken material shows exactly there (feature 543's failed-commit check).
            T.pin(session, result.shell, tier: 2)
            let plain: [UInt8] = try T.still(session, time: result.drawn.time)
            let marked: Bool = T.anyPixel(plain, near: p, radius: radius, width: w, height: h, where: T.isBroken)
            #expect(marked, "failed: the first pip is broken at tier 2")
        }
        print("starlight-surveyors golden failed: broken mark measured at tier \(clear ? frame.tier : 2)")
        session.qualityPin = 0
    }
}
#endif
