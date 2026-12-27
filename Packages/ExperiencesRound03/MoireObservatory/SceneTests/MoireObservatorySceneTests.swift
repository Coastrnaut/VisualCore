// MoireObservatorySceneTests — feature R03-G22-04 T-R03G2204-012, 016, 018, 020, 021, 022 and 023 (agent C)
// (FR-R03G2204-001 … 012; SC-R03G2204-001 … 005, 007, 008; spec US1 … US4, edge cases, counterexamples 1 … 3;
// contracts/scene.md §2 … §6, §8; data-model.md §Part contents). The levels, the scene written again from the rule
// text (`MoireSceneModel`) and the shared walks are in MoireObservatorySceneFixtures.swift. This file adds one more
// shared static, computed once per process, in parallel, stored by index, no mesh kept:
// - `measures`: seventeen named scenes on four rows (tasks.md §Fixtures and the starts of `r03-g22-locked` and
//   `r03-g22-tight`), cut into their shapes: positions shared by two shapes, the twelve gaps of contract §8 and the
//   centre of every shape.
//
// Expected numbers are the spec's and the g2204 model's (`probe.txt`, 354 lines), never the Swift output. No test
// asserts a time.
//
// The RECORD rule (tasks.md §Pin rule): `pinnedDigests` starts as "RECORD"; `digestsArePinned` prints
// `PROBE scene-digest <id> <hex>` and compares only with a recorded pin, in debug builds only;
// `MoireObservatoryScenePinSetTests` fails while a pin reads "RECORD". Neither reads `sweep`.
//
// The table at the end of the file maps the eleven reasons that cannot fire to their tests.
import Dispatch
import Foundation
import MoireObservatoryCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import MoireObservatoryScene

/// What one compiled scene, cut into its shapes, showed.
struct MoireMeasure: Sendable {
    /// "<level> <line> tier <tier>".
    let name: String
    /// The tier.
    let tier: Int
    /// Failures: "shared: …", "gap <name>: …" or "cut: …".
    var lines: [String] = []
    /// How often each gap was measured.
    var met: [String: Int] = [:]
    /// Per shape that no segment count moves (every shape but the sectors) "<kind> <index> <name>" and its centre.
    var centres: [(name: String, at: Vec3)] = []
    /// The least gap between two four-cornered marks on neighbouring points; infinite without such a pair.
    var frameToFrame: Double = Double.infinity

    /// Records one measured gap, which must be at least `formula` less 1e-9.
    mutating func gap(_ gap: String, _ measured: Double, atLeast formula: Double) {
        met[gap, default: 0] += 1
        if !(measured >= formula - 1e-9) { lines.append("gap \(gap): \(name) \(measured), formula \(formula)") }
    }
}

/// A cell of the position weld.
struct MoireWeldCell: Hashable {
    /// The cell's column.
    let x: Int
    /// The cell's row.
    let y: Int
    /// The cell's layer.
    let z: Int
}

/// The scene compiler's tests (R03-G22-04).
@Suite struct MoireObservatorySceneTests {
    typealias Compiler = MoireObservatorySceneCompiler
    typealias Level = MoireObservatoryLevel
    typealias Scene = MoireSceneSnapshot
    typealias SceneError = MoireObservatorySceneError
    typealias Fixtures = MoireObservatorySceneFixtures
    typealias Model = MoireSceneModel

    /// The scene digests of the five still levels at their targets, tier 0 (RECORD rule).
    static let pinnedDigests: [String: String] = [
        "mo-001": "1341ed16c34788eb8c93db620fbe06afa44b9fe638d70d41384ad08f36397952",
        "mo-021": "9065bf9596ae73a4bfac38403b3a93035975099869f37b43cbd57b34c2d7b7e9",
        "mo-041": "7b2ac1d46f195f9fa0c2ccd4d2f88d7d33a04c0c522f39a0d95cb7029ffa7b0f",
        "mo-061": "0cd6628bc3621c80470ed64c23dd22a725f8abd5fe2968375d267c426e973ed8",
        "mo-081": "e93f28018f16eb61613d167d660dc2af502f1e74bbb5f3597e380e2074b52a09",
    ]
    /// "Wave mathematics" per tier: instances, draw calls, vertices.
    static let budgets: [[Int]] = [[4_096, 48, 262_144], [2_457, 48, 157_286], [1_433, 48, 91_750],
                                   [819, 48, 52_428]]

    // MARK: Helpers

    /// The compile failures of `rows`.
    static func failures(_ rows: [MoireSweepRow]) -> [String] {
        var found: [String] = []
        for row in rows {
            if let failure = row.failure { found.append("\(row.id) \(row.line) tier \(row.tier): \(failure)") }
        }
        return found
    }

    /// Requires no failure and no mismatch of `category` in the 800, the 491 and the 60 named scenes.
    static func expectNone(_ category: String) {
        let named: [MoireSweepRow] = Fixtures.knownRows.flatMap { $0 }
        let steps: [MoireSweepRow] = Fixtures.witnessSweep.flatMap { $0.rows }
        #expect(Fixtures.sweep.count == 800 && steps.count == 491 && named.count == 60)
        for rows in [Fixtures.sweep, steps, named] {
            var found: [String] = []
            for row in rows {
                for line in row.mismatches where line.hasPrefix(category + ":") { found.append(line) }
            }
            #expect(found.isEmpty, "\(found.count) \(category): \(found.prefix(3))")
            let failed: [String] = failures(rows)
            #expect(failed.isEmpty, "\(failed.count) failed: \(failed.prefix(3))")
        }
    }

    /// The refusal of `compile`, or nil.
    static func refusal(_ level: Level, _ setting: MoireSetting, tier: Int) -> SceneError? {
        do throws(SceneError) {
            _ = try Compiler.compile(level, setting: setting, tier: tier)
            return nil
        } catch {
            return error
        }
    }

    /// The entry of `id` "mo-NNN".
    static func entry(_ id: String) throws -> MoireObservatoryCurriculumEntry {
        let index: Int? = Fixtures.entries.firstIndex { $0.level.id == id }
        return Fixtures.entries[try #require(index, "no entry \(id)")]
    }

    /// The compiled shapes of one part of `scene`.
    static func pieces(_ level: Level, _ scene: Scene, _ kind: MoirePartKind, _ index: Int = 0) throws
        -> [MoirePiece] {
        let part: MoireScenePart = try #require(Fixtures.part(scene, kind, index), "no \(kind.rawValue) \(index)")
        let truth: MoireSceneTruth = Model.truth(level, scene.setting)
        let shapes: [MoireShape] = Model.shapes(level, scene.setting, MoirePartKey(kind: kind, index: index),
                                                row: scene.detailTier, truth)
        return try #require(Model.cut(part.mesh, shapes), "\(level.id) \(kind.rawValue) \(index): vertex count")
    }

    /// The pieces called `name`.
    static func named(_ name: String, _ pieces: [MoirePiece]) -> [MoirePiece] {
        pieces.filter { $0.shape.name == name }
    }

    /// Whether two values lie within 1e-9.
    static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 1e-9 }

    /// Whether two points lie within 1e-9 componentwise.
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { near(a.x, b.x) && near(a.y, b.y) && near(a.z, b.z) }

    /// Whether a piece fills the box `low` … `high`.
    static func fills(_ piece: MoirePiece, _ low: Vec3, _ high: Vec3) -> Bool {
        near(piece.low, low) && near(piece.high, high)
    }

    /// The direction of the long side of a rectangular prism, from its corners alone: from one corner the three others
    /// lie at the width, the length and the diagonal.
    static func longSide(_ piece: MoirePiece) throws -> Vec2 {
        var corners: [Vec2] = []
        for p in piece.points {
            var known: Bool = false
            for q in corners where near(p.x, q.x) && near(p.y, q.y) { known = true }
            if !known { corners.append(Vec2(p.x, p.y)) }
        }
        try #require(corners.count == 4)
        let first: Vec2 = corners[0]
        let others: [Vec2] = corners.dropFirst().sorted { $0.distance(to: first) < $1.distance(to: first) }
        let side: Vec2 = others[1] - first
        return side / side.length
    }

    /// Whether two unit directions are parallel or opposite.
    static func parallel(_ a: Vec2, _ b: Vec2) -> Bool { near(a.x * b.y - a.y * b.x, 0) }

    /// Tier 0's budget with at most `vertices` vertices.
    static func budget(_ vertices: Int) throws -> FamilyBudget {
        try FamilyBudget(family: .waveMathematics, tier: 0, maxInstances: budgets[0][0], maxDrawCalls: budgets[0][1],
                         maxVertices: vertices)
    }

    // MARK: Measured scenes

    /// Seventeen named scenes, each on tiers 0 … 3: scene · 4 + tier.
    static let measures: [MoireMeasure] = buildMeasures()

    /// One job per scene and tier.
    static func buildMeasures() -> [MoireMeasure] {
        var jobs: [(level: Level, setting: MoireSetting)] = []
        for scene in Fixtures.known {
            if let level = Fixtures.level(scene.id) { jobs.append((level, Fixtures.setting(scene.line))) }
        }
        for id in ["r03-g22-locked", "r03-g22-tight"] {
            if let level = Fixtures.level(id) { jobs.append((level, level.startSetting)) }
        }
        let work: [(level: Level, setting: MoireSetting)] = jobs
        let box: MoireIndexBox<MoireMeasure> = MoireIndexBox(count: 4 * work.count)
        DispatchQueue.concurrentPerform(iterations: 4 * work.count) { (job: Int) in
            box.set(job, measure(work[job / 4].level, work[job / 4].setting, tier: job % 4))
        }
        return box.all()
    }

    /// Compiles one scene and measures it.
    static func measure(_ level: Level, _ setting: MoireSetting, tier: Int) -> MoireMeasure {
        var measure: MoireMeasure = MoireMeasure(name: "\(level.id) \(setting.line) tier \(tier)", tier: tier)
        do {
            let scene: Scene = try Compiler.compile(level, setting: setting, tier: tier)
            var parts: [MoirePartKey: [MoirePiece]] = [:]
            for part in scene.parts {
                let cut: [MoirePiece] = try pieces(level, scene, part.kind, part.index)
                parts[MoirePartKey(kind: part.kind, index: part.index)] = cut
                if let line = shared(cut) {
                    measure.lines.append("shared: \(measure.name) \(part.kind.rawValue) \(part.index) \(line)")
                }
                for piece in cut where piece.shape.name != "rotation" && piece.shape.name != "offset" {
                    let name: String = "\(part.kind.rawValue) \(part.index) \(piece.shape.name)"
                    measure.centres.append((name: name, at: piece.centre))
                }
            }
            for k in 0..<level.layerCount { measureLayer(level, setting, k, parts, &measure) }
            measureDials(level, parts, &measure)
            measureMarks(parts, &measure)
            measureStars(parts, &measure)
            measureTally(parts, &measure)
        } catch {
            measure.lines.append("cut: \(measure.name): \(error)")
        }
        return measure
    }

    /// The first position two shapes of a part share under the validation's weld, 1e-9 · (1 + the largest coordinate),
    /// or nil. Cells of 1,024 tolerances; a neighbour is searched only from within one tolerance of a cell's side.
    static func shared(_ pieces: [MoirePiece]) -> String? {
        var largest: Double = 0
        for piece in pieces {
            for p in piece.points { largest = max(largest, abs(p.x), abs(p.y), abs(p.z)) }
        }
        let tolerance: Double = 1e-9 * (1 + largest)
        var cells: [MoireWeldCell: [(at: Vec3, owner: Int)]] = [:]
        for (owner, piece) in pieces.enumerated() {
            for p in piece.points {
                let x: [Int] = cellRange(p.x, tolerance)
                let y: [Int] = cellRange(p.y, tolerance)
                let z: [Int] = cellRange(p.z, tolerance)
                var mine: Bool = false
                for cx in x {
                    for cy in y {
                        for cz in z {
                            for other in cells[MoireWeldCell(x: cx, y: cy, z: cz)] ?? [] {
                                let d: Vec3 = other.at - p
                                if max(abs(d.x), abs(d.y), abs(d.z)) > tolerance { continue }
                                if other.owner != owner {
                                    return "\(pieces[other.owner].shape.name) \(other.owner) and "
                                        + "\(piece.shape.name) \(owner) at \(p)"
                                }
                                if other.at == p { mine = true }
                            }
                        }
                    }
                }
                if !mine { cells[MoireWeldCell(x: x[0], y: y[0], z: z[0]), default: []].append((p, owner)) }
            }
        }
        return nil
    }

    /// The cell of a coordinate, then the neighbour within one tolerance. The phase keeps round numbers off the sides.
    static func cellRange(_ value: Double, _ tolerance: Double) -> [Int] {
        let scaled: Double = value / (1_024 * tolerance) + 0.37
        let cell: Double = scaled.rounded(.down)
        let inside: Double = (scaled - cell) * 1_024
        if inside <= 1 { return [Int(cell), Int(cell) - 1] }
        if inside >= 1_023 { return [Int(cell), Int(cell) + 1] }
        return [Int(cell)]
    }

    /// `bar_end_to_rail`, `bar_to_bar` and `tag_to_post` of layer `k`.
    static func measureLayer(_ level: Level, _ setting: MoireSetting, _ k: Int,
                             _ parts: [MoirePartKey: [MoirePiece]], _ measure: inout MoireMeasure) {
        let frame: [MoirePiece] = parts[MoirePartKey(kind: .frame, index: 0)] ?? []
        let grating: [MoirePiece] = parts[MoirePartKey(kind: .grating, index: k)] ?? []
        let rails: [MoirePiece] = Array(named("rail", frame)[(4 * k)..<(4 * k + 4)])
        let posts: [MoirePiece] = named("post", frame)
        let bars: [MoirePiece] = named("bar", grating)
        for bar in bars {
            let low: Vec3 = bar.low
            let high: Vec3 = bar.high
            let sides: [Double] = [low.y - rails[0].high.y, rails[1].low.y - high.y, low.x - rails[2].high.x,
                                   rails[3].low.x - high.x]
            for side in sides { measure.gap("bar_end_to_rail", side, atLeast: Model.gapBarEnd) }
        }
        let a: Double = Double(Model.normals[setting.rotations[k]].a)
        let b: Double = Double(Model.normals[setting.rotations[k]].b)
        let length: Double = (a * a + b * b).squareRoot()
        for index in 1..<max(1, bars.count) {
            let before: Double = bars[index - 1].span(a / length, b / length).high
            let after: Double = bars[index].span(a / length, b / length).low
            measure.gap("bar_to_bar", after - before, atLeast: Model.gaps[4].value)
        }
        for tag in named("tag", grating) {
            let left: Double = min(posts[0].low.x, posts[2].low.x)
            measure.gap("tag_to_post", left - tag.high.x, atLeast: Model.gaps[1].value)
        }
    }

    /// `needle_to_ring`, `lock_to_dial` and `dial_to_dial`, in units of the level's own pitch.
    static func measureDials(_ level: Level, _ parts: [MoirePartKey: [MoirePiece]], _ measure: inout MoireMeasure) {
        let p: Double = Model.pitch(level)
        var dials: [(centre: Vec3, reach: Double)] = []
        for k in 0..<level.layerCount {
            let dial: [MoirePiece] = parts[MoirePartKey(kind: .dial, index: k)] ?? []
            let upper: [MoirePiece] = named("rotation", dial)
            let lower: [MoirePiece] = named("offset", dial)
            let above: Vec3 = mean(upper)
            let below: Vec3 = mean(lower)
            let inner: Double = reach(upper, about: above).inner
            for needle in named("needle", dial) {
                let far: Double = needle.radii(x: above.x, y: above.y).outer
                measure.gap("needle_to_ring", inner - far, atLeast: p * Model.needleShare)
            }
            for mark in dial where mark.shape.name.hasPrefix("lock") {
                var bottom: Double = Double.infinity
                var top: Double = -Double.infinity
                for sector in upper { bottom = min(bottom, sector.low.y) }
                for sector in lower { top = max(top, sector.high.y) }
                measure.gap("lock_to_dial", bottom - mark.high.y, atLeast: p * Model.lockShare)
                measure.gap("lock_to_dial", mark.low.y - top, atLeast: p * Model.lockShare)
            }
            dials.append((above, reach(upper, about: above).outer))
            dials.append((below, reach(lower, about: below).outer))
        }
        for i in 0..<dials.count {
            for j in 0..<i {
                let apart: Double = (dials[i].centre - dials[j].centre).length - dials[i].reach - dials[j].reach
                measure.gap("dial_to_dial", apart, atLeast: p * (1 - 2 * 0.40))
            }
        }
    }

    /// The mean of all positions of `pieces` in x and y, at z 0: the centre of a ring of equal sectors.
    static func mean(_ pieces: [MoirePiece]) -> Vec3 {
        var x: Double = 0
        var y: Double = 0
        var count: Int = 0
        for piece in pieces {
            for p in piece.points {
                x += p.x
                y += p.y
                count += 1
            }
        }
        return Vec3(x / Double(max(1, count)), y / Double(max(1, count)), 0)
    }

    /// The least and greatest distance of `pieces` from the axis through `centre`.
    static func reach(_ pieces: [MoirePiece], about centre: Vec3) -> (inner: Double, outer: Double) {
        var inner: Double = Double.infinity
        var outer: Double = 0
        for piece in pieces {
            let radii: (inner: Double, outer: Double) = piece.radii(x: centre.x, y: centre.y)
            inner = min(inner, radii.inner)
            outer = max(outer, radii.outer)
        }
        return (inner, outer)
    }

    /// The distance of two shapes' centres in x and y less the reach of both.
    static func apart(_ a: MoirePiece, _ b: MoirePiece) -> Double {
        let p: Vec3 = a.centre
        let q: Vec3 = b.centre
        let distance: Double = Vec2(p.x, p.y).distance(to: Vec2(q.x, q.y))
        return distance - a.radii(x: p.x, y: p.y).outer - b.radii(x: q.x, y: q.y).outer
    }

    /// `mark_to_mark`, and the gap of two four-cornered frames, held to 0.20.
    static func measureMarks(_ parts: [MoirePartKey: [MoirePiece]], _ measure: inout MoireMeasure) {
        let marks: [MoirePiece] = parts[MoirePartKey(kind: .marks, index: 0)] ?? []
        for i in 0..<marks.count {
            for j in 0..<i {
                let gap: Double = apart(marks[i], marks[j])
                if marks[i].shape.name == "square" && marks[j].shape.name == "square" {
                    measure.frameToFrame = min(measure.frameToFrame, gap)
                } else {
                    measure.gap("mark_to_mark", gap, atLeast: Model.gaps[5].value)
                }
            }
        }
    }

    /// `cap_to_cap`, `hoop_to_cap` and `cap_front_to_post_tip`.
    static func measureStars(_ parts: [MoirePartKey: [MoirePiece]], _ measure: inout MoireMeasure) {
        var caps: [MoirePiece] = []
        for piece in parts[MoirePartKey(kind: .stars, index: 0)] ?? [] where piece.shape.name.hasPrefix("cap") {
            caps.append(piece)
        }
        var front: Double = -Double.infinity
        for (i, cap) in caps.enumerated() {
            front = max(front, cap.high.z)
            for j in 0..<i { measure.gap("cap_to_cap", apart(cap, caps[j]), atLeast: Model.gaps[6].value) }
            for hoop in parts[MoirePartKey(kind: .verdict, index: 0)] ?? [] where hoop.shape.name.hasPrefix("hoop") {
                let d: Vec3 = hoop.centre - cap.centre
                if max(abs(d.x), abs(d.y)) > 0.5 {
                    measure.gap("hoop_to_cap", apart(hoop, cap), atLeast: Model.gaps[7].value)
                }
            }
        }
        if caps.isEmpty { return }
        for post in named("post", parts[MoirePartKey(kind: .frame, index: 0)] ?? []) {
            measure.gap("cap_front_to_post_tip", post.high.z - front, atLeast: Model.gaps[8].value)
        }
    }

    /// `tally_to_rod` and `pip_to_diamond`.
    static func measureTally(_ parts: [MoirePartKey: [MoirePiece]], _ measure: inout MoireMeasure) {
        let tally: [MoirePiece] = parts[MoirePartKey(kind: .tally, index: 0)] ?? []
        let rods: [MoirePiece] = named("rod", parts[MoirePartKey(kind: .verdict, index: 0)] ?? [])
        for piece in tally where rods.count == 4 {
            measure.gap("tally_to_rod", rods[1].low.y - piece.high.y, atLeast: Model.gaps[2].value)
        }
        if let diamond = named("diamond", tally).first, let pip = named("pip", tally).last {
            measure.gap("pip_to_diamond", diamond.low.x - pip.high.x, atLeast: Model.gaps[3].value)
        }
    }

    // MARK: T-R03G2204-012 — every dial setting becomes a scene (US1)

    /// The rebuilt levels are R03-G22-01's: ten fingerprints and the two new ones; the witnesses reach their targets.
    @Test func fixturesAreR03G2201s() throws {
        let levels: [Level] = try Fixtures.all()
        #expect(levels.count == 12 && Fixtures.fingerprints.count == 12)
        for (index, level) in levels.enumerated() {
            #expect(level.fingerprint == Fixtures.fingerprints[index], "\(level.id)")
        }
        let small: Level = try Fixtures.fxSmall()
        var lines: [String] = []
        var judged: [String] = []
        for setting in Fixtures.walk(small, from: small.startSetting, Fixtures.fxEdits) {
            lines.append(setting.line)
            judged.append(Model.truth(small, setting).physical)
        }
        #expect(lines == ["2/1,7/0,5/3", "2/1,7/1,5/3", "2/1,0/1,5/3", "2/1,0/1,5/1", "2/1,0/1,2/1"])
        #expect(judged == ["missing:5.2", "missing:5.2", "missing:5.2", "missing:2.5", "solved:2"])
        #expect(Fixtures.fxSmallSolution.line == lines.last)
        #expect(Fixtures.entries.count == 100 && Fixtures.witnesses.count == 100)
        var settings: Int = 0
        for (index, walk) in Fixtures.witnesses.enumerated() {
            settings += walk.count
            #expect(walk.last == Fixtures.entries[index].target, "\(Fixtures.entries[index].level.id): target")
        }
        #expect(settings == 491)
    }

    /// SC-001: 800 scenes with the model's kinds, part counts, row sums, largest and least scenes and named scenes.
    @Test func everyCurriculumLevelCompiles() {
        Self.expectNone("keys")
        var parts: [[Int: Int]] = [[:], [:], [:], [:]]
        var sums: [Int] = [0, 0, 0, 0]
        var largestPart: Int = 0
        for row in Fixtures.sweep {
            parts[row.tier][row.kinds.count, default: 0] += 1
            sums[row.tier] += row.vertexCount
            largestPart = max(largestPart, row.vertices.max() ?? 0)
            var order: [Int] = []
            for kind in row.kinds { order.append(MoirePartKind.allCases.firstIndex(of: kind) ?? -1) }
            #expect(order == order.sorted(), "\(row.id) \(row.label): scene order")
        }
        for tier in 0...3 {
            #expect(parts[tier] == [9: 1, 10: 21, 11: 24, 12: 42, 13: 84, 14: 20, 15: 8], "tier \(tier)")
        }
        #expect(sums == [1_879_780, 1_665_900, 1_198_248, 1_084_240], "row sums \(sums)")
        #expect(largestPart == 3_456)
        let words: [String] = MoirePartKind.allCases.map { $0.rawValue }
        #expect(words == ["board", "frame", "marks", "field", "grating", "dial", "stars", "tally", "verdict"])
        #expect(Fixtures.knownRows.count == 15)
        for (index, rows) in Fixtures.knownRows.enumerated() where index < Fixtures.known.count {
            Self.compare(rows, Fixtures.known[index])
        }
        let largest: [Int] = [17_943, 16_315, 11_215, 10_323]
        let least: [Int] = [4_493, 3_853, 2_821, 2_487]
        for tier in 0...3 {
            let rows: [MoireSweepRow] = Fixtures.sweep.filter { $0.tier == tier }
            let most: [MoireSweepRow] = rows.filter { $0.vertexCount >= largest[tier] }
            let few: [MoireSweepRow] = rows.filter { $0.vertexCount <= least[tier] }
            #expect(most.map { "\($0.id) \($0.label) \($0.vertexCount)" } == ["mo-082 target \(largest[tier])"])
            let expected: [String] = tier == 3 ? ["mo-004 start 2487", "mo-015 start 2487"]
                : ["mo-005 start \(least[tier])"]
            #expect(few.map { "\($0.id) \($0.label) \($0.vertexCount)" } == expected, "row \(tier)")
        }
    }

    /// Compares the four rows of a named scene with the model's numbers.
    static func compare(_ rows: [MoireSweepRow], _ scene: MoireKnownScene) {
        let name: String = "\(scene.id) \(scene.label)"
        var vertices: [Int] = []
        var triangles: [Int] = []
        for row in rows {
            vertices.append(row.vertexCount)
            triangles.append(row.triangleCount)
            #expect(row.id == scene.id && row.line == scene.line && row.kinds.count == scene.parts,
                    "\(name): \(row.line), \(row.kinds.count) parts")
            #expect(row.judgement == scene.judgement && row.recordsDigest.hasPrefix(scene.digest),
                    "\(name): \(row.judgement), records \(row.recordsDigest)")
        }
        #expect(vertices == scene.vertices, "\(name): \(vertices)")
        #expect(triangles == scene.triangles, "\(name): \(triangles)")
    }

    /// SC-001: the 491 witness settings on tier 3.
    @Test func everyWitnessSettingCompiles() {
        let rows: [MoireSweepRow] = Fixtures.witnessSweep.flatMap { $0.rows }
        #expect(rows.count == 491 && Self.failures(rows).isEmpty)
        var sum: Int = 0
        for row in rows { sum += row.vertexCount }
        #expect(sum == 2_905_432, "\(sum) vertices")
        let most: [String] = rows.filter { $0.vertexCount >= 10_323 }.map { "\($0.id) \($0.line) \($0.vertexCount)" }
        #expect(most == ["mo-082 0/0,0/0,0/0,3/0 10323"], "\(most)")
    }

    /// FR-002: sky points, layer planes, console columns, boards, foot, posts and rails on the 2 × 2 sky (P = 1.30) and
    /// the 12 × 12 sky with four layers (P = 5.86).
    @Test func layoutStandsUpright() throws {
        Self.expectNone("board")
        Self.expectNone("frame")
        let small: Level = try Fixtures.empty()
        let large: Level = try Fixtures.wide()
        #expect(Self.near(Compiler.position(MoirePoint(x: 0, y: 0), layer: 0, in: small), Vec3(-0.5, -0.5, 0.28)))
        #expect(Self.near(Compiler.position(MoirePoint(x: 1, y: 0), layer: 1, in: small), Vec3(0.5, -0.5, 0.44)))
        #expect(Self.near(Compiler.position(MoirePoint(x: 11, y: 0), layer: 3, in: large), Vec3(5.5, -5.5, 0.76)))
        #expect(Self.near(Compiler.position(MoirePoint(x: 0, y: 11), layer: 2, in: large), Vec3(-5.5, 5.5, 0.60)))

        let first: Scene = try Compiler.compile(small, setting: small.startSetting, tier: 3)
        let boards: [MoirePiece] = try Self.pieces(small, first, .board)
        #expect(boards.count == 3)
        #expect(Self.fills(boards[0], Vec3(-1.5, -1.5, -0.10), Vec3(1.5, 1.5, 0)), "sky board")
        #expect(Self.fills(boards[1], Vec3(-1.3, -4.2, -0.10), Vec3(1.3, -1.6, 0)), "console board")
        #expect(Self.fills(boards[2], Vec3(-1.5, -4.3, -0.60), Vec3(1.5, -4.2, 1.00)), "foot")
        let frame: [MoirePiece] = try Self.pieces(small, first, .frame)
        #expect(frame.count == 4 + 4 * 2)
        #expect(Self.near(frame[0].low.z, -0.04) && Self.near(frame[0].high.z, 0.86), "a post from 0 to its tip")
        #expect(Self.near(frame[0].centre.x, -0.92) && Self.near(frame[0].centre.y, -0.92))
        for rail in frame[4..<8] { #expect(Self.near(rail.centre.z, 0.28), "the rails of layer 0") }
        for rail in frame[8..<12] { #expect(Self.near(rail.centre.z, 0.44), "the rails of layer 1") }

        let second: Scene = try Compiler.compile(large, setting: large.startSetting, tier: 3)
        let wide: [MoirePiece] = try Self.pieces(large, second, .board)
        #expect(Self.fills(wide[0], Vec3(-6.5, -6.5, -0.10), Vec3(6.5, 6.5, 0)), "sky board")
        #expect(Self.fills(wide[1], Vec3(-11.72, -18.32, -0.10), Vec3(11.72, -6.6, 0)), "console board")
        #expect(Self.fills(wide[2], Vec3(-11.72, -18.42, -0.60), Vec3(11.72, -18.32, 1.00)), "foot")
        let columns: [Double] = [-8.79, -2.93, 2.93, 8.79]
        #expect(second.dials.count == 8)
        for (index, dial) in second.dials.enumerated() {
            let y: Double = index % 2 == 0 ? -9.53 : -15.39
            #expect(Self.near(dial.centre, Vec3(columns[index / 2], y, 0)), "dial \(index)")
        }
    }

    /// FR-003: one round ring per target and one four-cornered frame per forbidden point, at their points.
    @Test func marksShowThePattern() throws {
        Self.expectNone("marks")
        let small: Level = try Fixtures.fxSmall()
        let scene: Scene = try Compiler.compile(small, setting: small.startSetting, tier: 0)
        let marks: [MoirePiece] = try Self.pieces(small, scene, .marks)
        #expect(marks.map { $0.shape.name } == ["ring", "ring", "square"])
        // Targets 5.2 and 2.5, forbidden 6.5 on the 8 × 7 sky.
        let places: [Vec3] = [Vec3(1.5, -1, 0.025), Vec3(-1.5, 2, 0.025), Vec3(2.5, 2, 0.025)]
        for (index, mark) in marks.enumerated() {
            let at: Vec3 = places[index]
            let radii: (inner: Double, outer: Double) = mark.radii(x: at.x, y: at.y)
            #expect(Self.near(mark.centre, at) && Self.near(radii.inner, 0.30), "mark \(index)")
            #expect(Self.near(radii.outer, index < 2 ? 0.38 : 0.40), "mark \(index)")
        }
        // The frame stands on its corner: four corners, left, right, up and down.
        #expect(marks[2].points.count == 25 && marks[0].points.count == 125)
        for p in marks[2].points { #expect(Self.near(p.x, 2.5) || Self.near(p.y, 2)) }
        let wide: Level = try Fixtures.wide()
        let large: Scene = try Compiler.compile(wide, setting: wide.startSetting, tier: 3)
        let many: [MoirePiece] = try Self.pieces(wide, large, .marks)
        #expect(Self.named("ring", many).count == 4 && Self.named("square", many).count == 4)
    }

    /// FR-004: one post per sky point, 0.03 + 0.03 c high; the digits are the spec's records of fx-small's solution.
    @Test func fieldCountsTheLayers() throws {
        Self.expectNone("field")
        let small: Level = try Fixtures.fxSmall()
        let scene: Scene = try Compiler.compile(small, setting: Fixtures.fxSmallSolution, tier: 3)
        let posts: [MoirePiece] = try Self.pieces(small, scene, .field)
        let text: String = "01120202103011200211030120202110011202021030112002110301"
        let digits: [Int] = text.compactMap { $0.wholeNumberValue }
        #expect(posts.count == 56 && digits.count == 56)
        for (index, post) in posts.enumerated() where index < digits.count {
            let x: Double = Double(index % 8) - 3.5
            let y: Double = Double(index / 8) - 3
            let height: Double = 0.03 + 0.03 * Double(digits[index])
            #expect(Self.fills(post, Vec3(x - 0.08, y - 0.08, 0), Vec3(x + 0.08, y + 0.08, height)), "post \(index)")
        }
    }

    /// FR-004: one bar per line with a lit point, 0.35 beyond both ends, and one ball per lit point on its plane.
    @Test func gratingsFollowTheReadout() throws {
        Self.expectNone("grating")
        let small: Level = try Fixtures.fxSmall()
        let start: MoireSetting = small.startSetting
        let scene: Scene = try Compiler.compile(small, setting: start, tier: 0)
        let readout: MoireReadout = MoireObservatorySky.readout(small, start)
        for k in 0..<3 {
            let grating: [MoirePiece] = try Self.pieces(small, scene, .grating, k)
            let balls: [MoirePiece] = Self.named("ball", grating)
            #expect(balls.count == readout.lit[k].count && Self.named("tag", grating).count == 1)
            for (ball, p) in zip(balls, readout.lit[k]) {
                let z: Double = 0.28 + 0.16 * Double(k)
                #expect(Self.near(ball.centre, Vec3(Double(p.x) - 3.5, Double(p.y) - 3, z)), "ball \(p.text)")
            }
            #expect(Self.named("bar", grating).count == scene.gratings[k].count)
            #expect(Compiler.lines(readout.lit[k], rotation: start.rotations[k]) == scene.gratings[k])
        }
        // The line of one lit point, 7.0, in layer 2: a bar of length 0.70 along (−2, −1) ÷ √5.
        let lone: Int = try #require(scene.gratings[2].firstIndex { $0.first == MoirePoint(x: 7, y: 0) })
        let line: MoireGratingLine = scene.gratings[2][lone]
        #expect(line.count == 1 && line.last == line.first)
        let bar: MoirePiece = Self.named("bar", try Self.pieces(small, scene, .grating, 2))[lone]
        let root: Double = 5.0.squareRoot()
        let long: (low: Double, high: Double) = bar.span(-2 / root, -1 / root)
        let wide: (low: Double, high: Double) = bar.span(-1 / root, 2 / root)
        #expect(Self.near(long.high - long.low, 0.70) && Self.near(wide.high - wide.low, 0.09))
        #expect(Self.near(bar.centre, Vec3(3.5, -3, 0.60)) && Self.near(bar.high.z - bar.low.z, 0.04))
        // The seven bars of the spec's records text, first point, last point and count.
        let solved: Scene = try Compiler.compile(small, setting: Fixtures.fxSmallSolution, tier: 3)
        var texts: [String] = []
        for l in solved.gratings[0] { texts.append("\(l.first.text)>\(l.last.text)#\(l.count)") }
        #expect(texts == ["1.0>0.1#2", "3.0>0.3#4", "5.0>0.5#6", "7.0>1.6#7", "7.2>3.6#5", "7.4>5.6#3", "7.6>7.6#1"])
    }

    /// Edge case: a layer that lights nothing keeps its part, which holds the glyph tag alone.
    @Test func emptyLayerKeepsItsTag() throws {
        let level: Level = try Fixtures.empty()
        for tier in 0...3 {
            let scene: Scene = try Compiler.compile(level, setting: level.startSetting, tier: tier)
            var names: [String] = []
            for part in scene.parts { names.append("\(part.kind.rawValue) \(part.index)") }
            #expect(names == ["board 0", "frame 0", "marks 0", "field 0", "grating 0", "grating 1", "dial 0", "dial 1",
                              "verdict 0"])
            #expect(scene.gratings[0].isEmpty && Fixtures.part(scene, .grating, 0)?.records == "6,0,3|-")
            let grating: [MoirePiece] = try Self.pieces(level, scene, .grating, 0)
            #expect(grating.count == 1 && grating[0].shape.name == "tag" && grating[0].points.count == 72)
            #expect(Self.near(grating[0].centre, Vec3(-1.16, 0.5, 0.28)), "the circle at the left")
        }
        #expect(Compiler.lines([], rotation: 0).isEmpty)
    }

    /// FR-005: 8 and p sectors with exactly one tall, the layer's glyph, and a ball or a cube as the lock mark.
    @Test func dialsShowTheSetting() throws {
        Self.expectNone("dial")
        // The tall sector is 0.16 deep on the 2 × 2 sky (P = 1.30) and 0.28 on the 7 × 7 sky (P = 2.80).
        let cases: [(level: Level, tall: Double, marks: [String])] = [
            (try Fixtures.empty(), 0.16, ["lock-ball", "lock-ball"]),
            (try Fixtures.locked(), 0.28, ["lock-cube", "lock-cube", "lock-ball"]),
        ]
        let corners: [Int] = [12, 3, 4]
        for item in cases {
            let start: MoireSetting = item.level.startSetting
            let scene: Scene = try Compiler.compile(item.level, setting: start, tier: 0)
            for k in 0..<item.level.layerCount {
                let dial: [MoirePiece] = try Self.pieces(item.level, scene, .dial, k)
                let values: [(name: String, count: Int, value: Int)] = [
                    ("rotation", 8, start.rotations[k]), ("offset", item.level.periods[k], start.offsets[k]),
                ]
                for ring in values {
                    let sectors: [MoirePiece] = Self.named(ring.name, dial)
                    #expect(sectors.count == ring.count, "\(item.level.id) \(ring.name) \(k)")
                    for (j, sector) in sectors.enumerated() {
                        let depth: Double = j == ring.value ? item.tall : 0.05
                        #expect(Self.near(sector.low.z, 0) && Self.near(sector.high.z, depth),
                                "\(item.level.id) \(ring.name) \(k), sector \(j)")
                    }
                }
                #expect(Self.named("glyph", dial).first?.points.count == 6 * corners[k])
                #expect(dial.last?.shape.name == item.marks[k] && dial.last.map { Self.near($0.low.z, 0) } == true)
            }
        }
        // A cube has corners farther out than its faces, a ball has none.
        let locked: Level = try Fixtures.locked()
        let scene: Scene = try Compiler.compile(locked, setting: locked.startSetting, tier: 0)
        let cube: MoirePiece = try #require(try Self.pieces(locked, scene, .dial, 0).last)
        let ball: MoirePiece = try #require(try Self.pieces(locked, scene, .dial, 2).last)
        #expect(cube.points.count == 380 && ball.points.count == 145)
        #expect(cube.radii(x: cube.centre.x, y: cube.centre.y).outer > 1.2 * (cube.high.x - cube.low.x) / 2)
        #expect(ball.radii(x: ball.centre.x, y: ball.centre.y).outer <= (ball.high.y - ball.low.y) / 2 + 1e-9)
    }

    /// FR-005: needle and bars have one direction, (−b, a), for all eight rotations of a free layer.
    @Test func needleIsParallelToTheBars() throws {
        let small: Level = try Fixtures.fxSmall()
        let normals: [(a: Double, b: Double)] = [(1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (-1, 2), (-1, 1), (-2, 1)]
        for (rotation, normal) in normals.enumerated() {
            let setting: MoireSetting = MoireSetting(rotations: [2, rotation, 5], offsets: [1, 0, 3])
            let scene: Scene = try Compiler.compile(small, setting: setting, tier: 3)
            let length: Double = (normal.a * normal.a + normal.b * normal.b).squareRoot()
            let along: Vec2 = Vec2(-normal.b / length, normal.a / length)
            let needles: [MoirePiece] = Self.named("needle", try Self.pieces(small, scene, .dial, 1))
            let needle: Vec2 = try Self.longSide(try #require(needles.first))
            #expect(Self.parallel(needle, along), "rotation \(rotation): needle \(needle)")
            let bars: [MoirePiece] = Self.named("bar", try Self.pieces(small, scene, .grating, 1))
            #expect(!bars.isEmpty)
            for bar in bars {
                let side: Vec2 = try Self.longSide(bar)
                #expect(Self.parallel(side, needle), "rotation \(rotation): bar \(side)")
            }
        }
    }

    /// FR-006: masts exactly on the readout's stars with the cap of their class; no part without a star.
    @Test func starsStandOnTheReadout() throws {
        Self.expectNone("stars")
        let full: Level = try Fixtures.full()
        let many: Scene = try Compiler.compile(full, setting: full.startSetting, tier: 3)
        let sky: [MoirePiece] = try Self.pieces(full, many, .stars)
        #expect(Self.named("mast", sky).count == 72 && Self.named("cap-ball", sky).count == 72)
        let subject: Level = try Self.entry("mo-061").level
        let cases: [(level: Level, setting: MoireSetting)] = [
            (try Fixtures.fxSmall(), Fixtures.fxSmallSolution), (subject, Fixtures.setting("0/0,0/0,6/2")),
        ]
        var caps: [String: Int] = [:]
        for item in cases {
            let scene: Scene = try Compiler.compile(item.level, setting: item.setting, tier: 0)
            let shown: [MoirePoint] = MoireObservatorySky.stars(item.level, item.setting)
            let pieces: [MoirePiece] = try Self.pieces(item.level, scene, .stars)
            #expect(pieces.count == 2 * shown.count)
            let top: Double = 0.28 + 0.16 * Double(item.level.layerCount - 1)
            for (index, p) in shown.enumerated() where 2 * index + 1 < pieces.count {
                let x: Double = Double(p.x) - Double(item.level.width - 1) / 2
                let y: Double = Double(p.y) - Double(item.level.height - 1) / 2
                let mast: MoirePiece = pieces[2 * index]
                let cap: MoirePiece = pieces[2 * index + 1]
                #expect(Self.near(mast.centre, Vec3(x, y, (0.10 + top + 0.12) / 2)), "mast \(p.text)")
                #expect(Self.near(cap.centre, Vec3(x, y, top + 0.28)), "cap \(p.text)")
                // By the vertices: a star has 60, a cube 24, a ball of row 0 145.
                var expected: Int = 145
                if item.level.targets.contains(p) { expected = 60 }
                if item.level.forbidden.contains(p) { expected = 24 }
                #expect(cap.points.count == expected, "cap \(p.text)")
                caps[cap.shape.name, default: 0] += 1
            }
        }
        // fx-small: 2.1s 5.2t 2.5t 5.6s; mo-061: four targets, the forbidden 3.1 and two more strays.
        #expect(caps == ["cap-star": 6, "cap-ball": 4, "cap-cube": 1], "\(caps)")
        var starless: Int = 0
        for row in Fixtures.sweep where row.tier == 0 && row.label == "start" && !row.kinds.contains(.stars) {
            starless += 1
        }
        #expect(starless == 33, "\(starless) starts without a star")
    }

    /// FR-006: one pip per allowed stray, high when used, and the diamond when the allowance is exceeded.
    @Test func tallyShowsTheStrays() throws {
        Self.expectNone("tally")
        let small: Level = try Fixtures.fxSmall()
        // Three strays of two allowed: two high pips and the diamond.
        let start: Scene = try Compiler.compile(small, setting: small.startSetting, tier: 3)
        let over: [MoirePiece] = try Self.pieces(small, start, .tally)
        #expect(Fixtures.part(start, .tally, 0)?.records == "3/2")
        #expect(over.map { $0.shape.name } == ["pip", "pip", "diamond"])
        for (index, piece) in over.enumerated() {
            let x: Double = 0.30 * Double(index - 1)
            #expect(Self.near(piece.centre, Vec3(x, 3.75, 0.08)) && Self.near(piece.high.z, 0.16), "slot \(index)")
        }
        // Two of two: no diamond.
        let solved: Scene = try Compiler.compile(small, setting: Fixtures.fxSmallSolution, tier: 3)
        #expect(try Self.pieces(small, solved, .tally).map { $0.shape.name } == ["pip", "pip"])
        // mo-061 starts without a star and allows three strays: three low pips.
        let dark: Level = try Self.entry("mo-061").level
        let few: Scene = try Compiler.compile(dark, setting: dark.startSetting, tier: 3)
        let pips: [MoirePiece] = try Self.pieces(dark, few, .tally)
        #expect(Fixtures.part(few, .tally, 0)?.records == "0/3" && pips.count == 3)
        for (index, pip) in pips.enumerated() {
            #expect(Self.near(pip.centre.x, 0.30 * Double(index) - 0.45) && Self.near(pip.high.z, 0.05), "\(index)")
        }
        // mo-019 allows none and shows one: the diamond alone. mo-001 allows and shows none: no part.
        let nineteen: Level = try Self.entry("mo-019").level
        let one: Scene = try Compiler.compile(nineteen, setting: Fixtures.setting("2/1,0/0"), tier: 3)
        #expect(try Self.pieces(nineteen, one, .tally).map { $0.shape.name } == ["diamond"])
        let first: MoireObservatoryCurriculumEntry = try Self.entry("mo-001")
        let none: Scene = try Compiler.compile(first.level, setting: first.target, tier: 3)
        #expect(first.level.allowance == 0 && Fixtures.part(none, .tally, 0) == nil)
    }

    /// FR-007: rods when solved, a round hoop at the missing target, a four-cornered hoop at the forbidden star, no
    /// part for too many strays.
    @Test func verdictFollowsThePhysicalJudge() throws {
        Self.expectNone("verdict")
        let small: Level = try Fixtures.fxSmall()
        let solved: Scene = try Compiler.compile(small, setting: Fixtures.fxSmallSolution, tier: 0)
        let rods: [MoirePiece] = try Self.pieces(small, solved, .verdict)
        #expect(solved.verdict == "solved:2" && rods.map { $0.shape.name } == ["rod", "rod", "rod", "rod"])
        // The 8 × 7 sky's board is 9 × 8; the rods' axes run 0.05 inside its edge.
        #expect(Self.near(rods[0].centre, Vec3(0, -3.95, 0.05)) && Self.near(rods[1].centre, Vec3(0, 3.95, 0.05)))
        #expect(Self.near(rods[2].centre, Vec3(-4.45, 0, 0.05)) && Self.near(rods[3].centre, Vec3(4.45, 0, 0.05)))
        let start: Scene = try Compiler.compile(small, setting: small.startSetting, tier: 0)
        let hoop: [MoirePiece] = try Self.pieces(small, start, .verdict)
        #expect(start.verdict == "missing:5.2" && hoop.count == 1 && hoop[0].points.count == 125)
        #expect(Self.near(hoop[0].centre, Vec3(1.5, -1, 0.84)) && Self.near(hoop[0].low.z, 0.80))
        let sixtyOne: Level = try Self.entry("mo-061").level
        let cube: Scene = try Compiler.compile(sixtyOne, setting: Fixtures.setting("0/0,0/0,6/2"), tier: 0)
        let frame: [MoirePiece] = try Self.pieces(sixtyOne, cube, .verdict)
        let at: Vec3 = Vec3(3 - Double(sixtyOne.width - 1) / 2, 1 - Double(sixtyOne.height - 1) / 2, 0.84)
        #expect(cube.verdict == "forbidden:3.1" && frame.count == 1 && frame[0].points.count == 25)
        #expect(Self.near(frame[0].centre, at) && Self.near(frame[0].high.x - at.x, 0.52))
        let nineteen: Level = try Self.entry("mo-019").level
        let strays: Scene = try Compiler.compile(nineteen, setting: Fixtures.setting("2/1,0/0"), tier: 0)
        #expect(strays.verdict == nil && Fixtures.part(strays, .verdict, 0) == nil && strays.judgement == "strays:1")
    }

    /// FR-011: 2 n places, layer order, rotation before offset, radius 0.40 P, on the console's face; each is the
    /// centre of its ring's vertices. Locked layers are listed.
    @Test func dialPlacesMatchTheMeshes() throws {
        for level in try Fixtures.all() {
            let scene: Scene = try Compiler.compile(level, setting: level.startSetting, tier: 3)
            #expect(scene.dials == Compiler.dialPlaces(level) && scene.dials.count == 2 * level.layerCount)
            for (index, place) in scene.dials.enumerated() {
                let rotation: Bool = index % 2 == 0
                #expect(place.layer == index / 2 && place.dial == (rotation ? .rotation : .offset))
                let dial: [MoirePiece] = try Self.pieces(level, scene, .dial, place.layer)
                let ring: [MoirePiece] = Self.named(rotation ? "rotation" : "offset", dial)
                #expect(Self.near(Self.mean(ring), place.centre) && place.centre.z == 0, "\(level.id) dial \(index)")
                #expect(Self.near(Self.reach(ring, about: place.centre).outer, place.radius), "\(level.id) \(index)")
            }
        }
    }

    /// SC-008: on a 390 × 844 screen any two dial centres are at least 44 points apart for all 363 combinations.
    @Test func dialCentresAreTouchable() {
        #expect(Fixtures.dialGaps.count == 363)
        var wrong: [String] = []
        for gap in Fixtures.dialGaps where !(gap.least >= 44) || !gap.onScreen {
            wrong.append("\(gap.width) × \(gap.height), \(gap.layers) layers: \(gap.least)")
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
    }

    // MARK: T-R03G2204-016 — bounded geometry on every tier (US2)

    /// SC-002: every scene fits its own tier's row with one draw call and one instance per part, at most 15; the shared
    /// batch planner agrees on the six still and largest targets and `r03-g22-full`.
    @Test func everySceneFitsItsTier() throws {
        Self.expectNone("counts")
        for rows in [Fixtures.sweep, Fixtures.knownRows.flatMap { $0 }] {
            var over: [String] = []
            for row in rows {
                let budget: [Int] = Self.budgets[row.tier]
                let fits: Bool = row.vertexCount <= budget[2] && row.drawCalls <= budget[1]
                    && row.drawCalls <= budget[0] && row.drawCalls <= 15 && row.drawCalls == row.kinds.count
                if !fits || row.detailRow != row.tier { over.append("\(row.id) \(row.label) \(row.tier)") }
            }
            #expect(over.isEmpty, "\(over.count) step-downs or misfits: \(over.prefix(3))")
        }
        for scene in Fixtures.known.prefix(6) + Fixtures.known.suffix(1) {
            let level: Level = try #require(Fixtures.level(scene.id))
            for tier in 0...3 {
                let made: Scene = try Compiler.compile(level, setting: Fixtures.setting(scene.line), tier: tier)
                var items: [DrawItem] = []
                for part in made.parts { items.append(DrawItem(mesh: part.mesh, models: [Mat4.identity])) }
                let plan: BatchPlan = try BatchPlanner.plan(
                    items, view: Mat4.identity, budget: try FamilyBudget.round3(.waveMathematics, tier: tier))
                #expect(plan.drawCalls == scene.parts && plan.instanceCount == scene.parts, "\(scene.id) \(tier)")
                #expect(plan.vertexCount == scene.vertices[tier], "\(scene.id) \(tier)")
            }
        }
    }

    /// SC-002: strictly fewer vertices per row; the same parts and records, and every shape at the same place on the
    /// four rows. (A sector's place is proved on every row by `dialsShowTheSetting`: its mean depends on the arc
    /// steps.)
    @Test func rowsShrink() {
        var groups: [[MoireSweepRow]] = Fixtures.knownRows
        for start in stride(from: 0, to: Fixtures.sweep.count, by: 4) {
            groups.append(Array(Fixtures.sweep[start..<(start + 4)]))
        }
        #expect(groups.count == 215)
        for rows in groups {
            for tier in 1..<rows.count {
                let coarse: MoireSweepRow = rows[tier]
                let fine: MoireSweepRow = rows[tier - 1]
                let name: String = "\(fine.id) \(fine.label) row \(tier)"
                #expect(coarse.vertexCount < fine.vertexCount && coarse.triangleCount < fine.triangleCount, "\(name)")
                #expect(coarse.kinds == fine.kinds && coarse.indices == fine.indices
                        && coarse.recordsText == fine.recordsText, "\(name): same parts and records")
            }
        }
        let measures: [MoireMeasure] = Self.measures
        #expect(measures.count == 68)
        for start in stride(from: 0, to: measures.count, by: 4) {
            let fine: MoireMeasure = measures[start]
            for coarse in measures[(start + 1)..<(start + 4)] {
                var moved: Int = 0
                for (a, b) in zip(fine.centres, coarse.centres) where a.name != b.name || !Self.near(a.at, b.at) {
                    moved += 1
                }
                #expect(fine.centres.count == coarse.centres.count && moved == 0, "\(coarse.name): \(moved) moved")
            }
        }
    }

    /// The rules bound (contract §2): 15 closed parts within every tier's budget and `MeshBudget.default`.
    @Test func rulesBoundFitsEveryTier() throws {
        let vertices: [Int] = [38_257, 33_197, 21_545, 18_653]
        let triangles: [Int] = [52_820, 44_928, 24_540, 19_528]
        let largest: [Int] = [13_608, 10_440, 6_264, 4_432]
        let order: [String] = ["board 0", "frame 0", "marks 0", "field 0", "grating 0", "grating 1", "grating 2",
                               "grating 3", "dial 0", "dial 1", "dial 2", "dial 3", "stars 0", "tally 0", "verdict 0"]
        for row in 0...3 {
            var names: [String] = []
            var total: MoireCount = MoireCount(v: 0, t: 0)
            var most: Int = 0
            for part in try Compiler.rulesBoundParts(row: row) {
                let name: String = "\(part.kind.rawValue) \(part.index)"
                names.append(name)
                let count: MoireCount = MoireCount(v: part.mesh.positions.count, t: part.mesh.triangleCount)
                total = total + count
                most = max(most, count.v)
                #expect(Model.closureProblem(part.mesh) == nil && part.role == Model.role(part.kind), "\(row) \(name)")
                #expect(3 * count.t <= MeshBudget.default.maxIndices, "\(row) \(name)")
            }
            #expect(names == order, "row \(row): \(names)")
            #expect(total == MoireCount(v: vertices[row], t: triangles[row]), "row \(row): \(total)")
            #expect(most == largest[row] && most <= MeshBudget.default.maxVertices, "row \(row): largest \(most)")
            #expect(total.v <= Self.budgets[row][2] && names.count <= Self.budgets[row][1], "row \(row) fits")
        }
    }

    /// The "Wave mathematics" budgets exist for tiers 0 … 3 and the detail table is spec D10's.
    @Test func budgetsExistForEveryTier() throws {
        #expect(MoireSceneDetail.table.count == 4)
        for tier in 0...3 {
            let budget: FamilyBudget = try FamilyBudget.round3(.waveMathematics, tier: tier)
            #expect([budget.maxInstances, budget.maxDrawCalls, budget.maxVertices] == Self.budgets[tier])
            let detail: MoireSceneDetail = MoireSceneDetail.table[tier]
            let expected: Model.Detail = Model.details[tier]
            #expect(detail.tier == tier && detail.bevelSegments == expected.bevel
                    && detail.sphereSegments == expected.sphere && detail.capsuleSegments == expected.capsule)
            #expect(detail.ringSegments == expected.ring && detail.arcSteps == expected.arc
                    && detail.beadSegments == expected.bead, "detail row \(tier)")
        }
        #expect(throws: BatchPlanError.self) { try FamilyBudget.round3(.waveMathematics, tier: 4) }
        // The tier is checked before the lookup, so an unknown budget cannot be the cause of a `.tier`.
        let entry: MoireObservatoryCurriculumEntry = try Self.entry("mo-001")
        #expect(Self.refusal(entry.level, entry.target, tier: 4) == .tier(4))
    }

    /// FR-008: a reduced budget steps down to the first row that fits, drops nothing, and is refused past row 3.
    @Test func stepDownSeam() throws {
        let entry: MoireObservatoryCurriculumEntry = try Self.entry("mo-082")
        let full: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        #expect(full.detailTier == 0 && full.vertexCount == 17_943)
        let limits: [Int] = [17_000, 12_000, 11_000]
        let vertices: [Int] = [16_315, 11_215, 10_323]
        for step in 0..<3 {
            let name: String = "budget \(limits[step])"
            let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0,
                                                    budget: try Self.budget(limits[step]))
            #expect(scene.tier == 0 && scene.detailTier == step + 1 && scene.vertexCount == vertices[step], "\(name)")
            let coarse: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: step + 1)
            #expect(scene.parts == coarse.parts, "\(name): the meshes of tier \(step + 1)")
            #expect(scene.recordsText == full.recordsText && scene.gratings == full.gratings
                    && scene.parts.count == full.parts.count, "\(name): nothing is dropped")
            #expect(scene.digest != full.digest && scene.digest != coarse.digest, "\(name): the digest names the row")
        }
        var refused: SceneError?
        let tiny: FamilyBudget = try Self.budget(10_000)
        do throws(SceneError) {
            _ = try Compiler.compile(entry.level, setting: entry.target, tier: 0, budget: tiny)
        } catch {
            refused = error
        }
        #expect(refused == .budget(tier: 0, vertices: 10_323) && refused?.reasonCode == "r3-g22.scene")
    }

    // MARK: T-R03G2204-018 — well-formed meshes (US3)

    /// SC-003: every part of the 800, 491 and 60 scenes is valid with closure required and has the formula's counts.
    /// The shared validation refuses a boundary or non-manifold edge.
    @Test func everyPartIsClosed() {
        Self.expectNone("counts")
        var parts: [Int] = []
        var open: [String] = []
        for rows in [Fixtures.sweep, Fixtures.knownRows.flatMap { $0 }, Fixtures.witnessSweep.flatMap { $0.rows }] {
            var count: Int = 0
            for row in rows {
                count += row.closure.count
                for (position, problem) in row.closure.enumerated() {
                    if let problem { open.append("\(row.id) \(row.line) \(row.tier) part \(position): \(problem)") }
                }
            }
            parts.append(count)
        }
        #expect(open.isEmpty, "\(open.count): \(open.prefix(3))")
        // 4 × (9 + 21 · 10 + 24 · 11 + 42 · 12 + 84 · 13 + 20 · 14 + 8 · 15) and 4 × 184 parts.
        #expect(parts[0] == 9_916 && parts[1] == 736 && parts[2] >= 491 * 9, "\(parts)")
        for (rows, scene) in zip(Fixtures.knownRows, Fixtures.known) { Self.compare(rows, scene) }
    }

    /// FR-009: no two shapes of a part share a position under the weld; the twelve gaps of contract §8, measured on the
    /// compiled parts of seventeen scenes on four rows, are at least their formulas; two neighbouring four-cornered
    /// frames stand 0.20 apart.
    @Test func noTwoShapesShareAPosition() {
        let measures: [MoireMeasure] = Self.measures
        #expect(measures.count == 68)
        var lines: [String] = []
        var met: [String: Int] = [:]
        for measure in measures {
            lines += measure.lines
            for (name, count) in measure.met { met[name, default: 0] += count }
            let wide: Bool = measure.name.hasPrefix("r03-g22-wide")
            #expect(measure.frameToFrame >= 0.20 - 1e-9, "\(measure.name): \(measure.frameToFrame)")
            if wide { #expect(Self.near(measure.frameToFrame, 0.20), "\(measure.name): \(measure.frameToFrame)") }
        }
        #expect(lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
        for gap in Model.gaps {
            #expect(gap.value > 0 && (met[gap.name] ?? 0) > 0, "\(gap.name) was not measured")
        }
        #expect(met.count == 12)
    }

    /// SC-001: "<id> <word> <kinds> <v0> <t0> … <v3> <t3>" per scene, hashed.
    @Test func countsDigest() {
        var text: String = ""
        for (index, row) in Fixtures.sweep.enumerated() {
            if index % 4 == 0 { text += "\(row.id) \(row.label) \(row.codes)" }
            text += " \(row.vertexCount) \(row.triangleCount)"
            if index % 4 == 3 { text += "\n" }
        }
        #expect(text.hasPrefix("mo-001 start b,r,m,f,g0,g1,d0,d1,s,t,v 6157 6832 5341 5960 3757 3456 3313 2960\n"))
        #expect(Model.sha(text) == "8e485f813b46f7fddbdc25f114703f093a80ddc430a2fde84d3d365866797874")
    }

    /// FR-003: one bounding sphere per level over its witness; the five still radii; the framing camera.
    @Test func boundsFollowTheLevelOnly() throws {
        Self.expectNone("bounds")
        var moved: [String] = []
        for walk in Fixtures.witnessSweep {
            guard let first = walk.rows.first else { continue }
            for row in walk.rows
            where row.boundsCentre != first.boundsCentre || row.boundsRadius != first.boundsRadius {
                moved.append("\(row.id) \(row.line)")
            }
        }
        #expect(moved.isEmpty, "\(moved.count): \(moved.prefix(3))")
        let radii: [Double] = [6.845, 8.118, 9.032, 9.946, 16.416]
        for (position, index) in Fixtures.pinnedIndices.enumerated() {
            for tier in 0...3 {
                let row: MoireSweepRow = try #require(Fixtures.sweep.dropFirst(8 * index + 4 + tier).first)
                #expect(abs(row.boundsRadius - radii[position]) <= 0.001, "\(row.id): \(row.boundsRadius)")
            }
        }
        let entry: MoireObservatoryCurriculumEntry = try Self.entry("mo-001")
        let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 3)
        let framed: OrbitCamera = SphereFraming.authoredCamera(centre: scene.boundsCentre, radius: scene.boundsRadius)
        #expect(Compiler.camera(scene) == framed)
    }

    // MARK: T-R03G2204-020 — records and truth (US4)

    /// The records text of fx-small at `2/1,0/1,2/1` in full, as the spec prints it.
    @Test func recordsTextOfFxSmall() throws {
        let small: Level = try Fixtures.fxSmall()
        let expected: [String] = [
            "board 0 8,7,3",
            "frame 0 3",
            "marks 0 5.2,2.5|6.5",
            "field 0 01120202/10301120/02110301/20202110/01120202/10301120/02110301",
            "grating 0 2,2,1|1.0>0.1#2,3.0>0.3#4,5.0>0.5#6,7.0>1.6#7,7.2>3.6#5,7.4>5.6#3,7.6>7.6#1",
            "grating 1 3,0,1|2.0>2.6#7,5.0>5.6#7",
            "grating 2 4,2,1|3.0>0.3#4,7.0>1.6#7,7.4>5.6#3",
            "dial 0 2/8,1/2*",
            "dial 1 0/8,1/3",
            "dial 2 2/8,1/4",
            "stars 0 2.1s,5.2t,2.5t,5.6s",
            "tally 0 2/2",
            "verdict 0 solved:2",
            "readout 299b159023472fd16e0f4e760b7cb001f1d0496f5e43b4b9ae2d90f59dc8bdaa",
            "judgement solved:2",
        ]
        for tier in 0...3 {
            let scene: Scene = try Compiler.compile(small, setting: Fixtures.fxSmallSolution, tier: tier)
            #expect(scene.recordsText == expected.joined(separator: "\n") + "\n", "tier \(tier)")
            #expect(scene.recordsDigest == "3ac3ff27495314da43295187b2be4405732f91f791ebe94d73f94f414e6a4f4b")
        }
    }

    /// SC-004: the 200 records texts in catalog order, start before target, hash to the model's digest on every tier,
    /// in debug and release builds.
    @Test func recordsDigestOfTheCurriculum() {
        for tier in 0...3 {
            var text: String = ""
            var count: Int = 0
            for row in Fixtures.sweep where row.tier == tier {
                text += row.recordsText
                count += 1
            }
            #expect(count == 200)
            #expect(Model.sha(text) == "0fd8ae84c08b063615caadee96b291e867e3fca38e45c6b0c7f6be8310d2e8dc",
                    "tier \(tier)")
        }
    }

    /// SC-004: every line, count, star, tally, verdict, readout hash and judgement is the kernel's and the model's; a
    /// certified level judges `impossible` and shows its physical sky.
    @Test func readoutIsTheCores() throws {
        Self.expectNone("records")
        let small: Level = try Fixtures.fxSmall()
        let start: Scene = try Compiler.compile(small, setting: small.startSetting, tier: 3)
        #expect(start.readout == "f2ef54a9e8bdd4d56b5f8b626c3ac2d5164c827dc5f6e1b2b305bbfce35ac4ba")
        let parity: Level = try Fixtures.cxParity()
        #expect(parity.certifiedImpossible)
        let scene: Scene = try Compiler.compile(parity, setting: parity.startSetting, tier: 3)
        #expect(scene.judgement == "impossible" && scene.verdict == "missing:2.2")
        #expect(scene.recordsText.hasSuffix("\njudgement impossible\n"))
        #expect(Fixtures.part(scene, .verdict, 0)?.records == "missing:2.2")
        let truth: MoireSceneTruth = Model.truth(parity, parity.startSetting)
        #expect(scene.recordsText == Model.recordsText(parity, parity.startSetting, truth))
    }

    /// FR-012: compiling, caching and refusing leave the play and its fingerprint as they were.
    @Test func compilingLeavesThePlayStateUnchanged() throws {
        #expect(Fixtures.entries.count == 100)
        for index in Fixtures.pinnedIndices where index < Fixtures.entries.count {
            let entry: MoireObservatoryCurriculumEntry = Fixtures.entries[index]
            var play: MoireObservatoryPlay = MoireObservatoryPlay(level: entry.level)
            let cache: MoireSceneCache = MoireSceneCache(level: entry.level)
            for (step, move) in entry.moves.enumerated() {
                let action: MoireObservatoryAction = move.dial == .rotation
                    ? .setRotation(layer: "l\(move.layer)", value: move.value, tick: step)
                    : .setOffset(layer: "l\(move.layer)", value: move.value, tick: step)
                _ = try play.apply(action).get()
                let before: MoireObservatoryPlay = play
                let fingerprint: String = play.fingerprint
                let scene: Scene = try Compiler.compile(play.level, setting: play.setting, tier: 3)
                let cached: Scene = try cache.snapshot(play.setting, tier: 3)
                #expect(Self.refusal(play.level, play.setting, tier: 4) == .tier(4))
                #expect(scene == cached && scene.setting == before.setting)
                #expect(play == before && play.fingerprint == fingerprint, "\(entry.level.id) step \(step)")
            }
            #expect(play.setting == entry.target, "\(entry.level.id) reaches its target")
        }
    }

    // MARK: T-R03G2204-021 — cache, steps and replay (US4)

    /// FR-010: cached scenes equal `compile` on four rows; the level-only parts are built once per row, every other
    /// cached part once per key; a second replay builds nothing, so nothing was evicted.
    @Test func cacheEqualsCompile() throws {
        var cases: [(level: Level, settings: [MoireSetting])] = []
        for index in Fixtures.pinnedIndices where index < Fixtures.entries.count {
            cases.append((Fixtures.entries[index].level, Fixtures.witnesses[index]))
        }
        let wide: Level = try Fixtures.wide()
        let turn: MoireDialEdit = MoireDialEdit(layer: 0, dial: .rotation, value: 1)
        cases.append((wide, Fixtures.walk(wide, from: wide.startSetting, [turn])))
        #expect(cases.map { $0.settings.count } == [2, 4, 5, 6, 7, 2])
        let work: [(level: Level, settings: [MoireSetting])] = cases
        let box: MoireIndexBox<[String]> = MoireIndexBox(count: work.count)
        DispatchQueue.concurrentPerform(iterations: work.count) { (index: Int) in
            box.set(index, Self.cacheLines(work[index].level, work[index].settings))
        }
        let lines: [String] = box.all().flatMap { $0 }
        #expect(box.all().count == 6 && lines.isEmpty, "\(lines.count): \(lines.prefix(3))")
    }

    /// The differences between one cache and `compile` over `settings` on four rows.
    static func cacheLines(_ level: Level, _ settings: [MoireSetting]) -> [String] {
        var lines: [String] = []
        let keys: Int = Model.cacheKeys(level, settings).count
        let cache: MoireSceneCache = MoireSceneCache(level: level)
        if cache.levelBuilds != 0 || cache.partBuilds != 0 { lines.append("\(level.id): a new cache built") }
        for pass in 0..<2 {
            for tier in 0...3 {
                for setting in settings {
                    let name: String = "\(level.id) \(setting.line) tier \(tier)"
                    do {
                        let cached: Scene = try cache.snapshot(setting, tier: tier)
                        if pass == 1 { continue }
                        let compiled: Scene = try Compiler.compile(level, setting: setting, tier: tier)
                        if cached != compiled { lines.append("\(name): cache != compile") }
                    } catch {
                        lines.append("\(name): \(error)")
                    }
                }
                let rows: Int = pass == 0 ? tier + 1 : 4
                if cache.levelBuilds != rows || cache.partBuilds != keys * rows {
                    lines.append("\(level.id) pass \(pass) tier \(tier): \(cache.levelBuilds) level and "
                        + "\(cache.partBuilds) part builds, expected \(rows) and \(keys * rows)")
                }
            }
        }
        return lines
    }

    /// SC-005, US1 scenario 3: an edit of layer k changes grating k and dial k and otherwise only the field, the stars,
    /// the tally and the verdict; 2,206 keys per row over the 100 witnesses, at most 33 in one level.
    @Test func witnessStepsRebuildOnlyTheirParts() {
        var changed: [String: Int] = [:]
        var wrong: [String] = []
        var edits: Int = 0
        for walk in Fixtures.witnessSweep {
            for step in walk.steps {
                edits += 1
                let grating: String = "grating \(step.layer)"
                let dial: String = "dial \(step.layer)"
                let allowed: Set<String> = [grating, dial, "field 0", "stars 0", "tally 0", "verdict 0"]
                let parts: Set<String> = Set(step.changed)
                if !parts.isSubset(of: allowed) || !parts.contains(grating) || !parts.contains(dial)
                    || !step.unexplained.isEmpty {
                    wrong.append("\(step.id) \(step.step): \(step.changed), unexplained \(step.unexplained)")
                }
                for name in step.changed { changed[String(name.dropLast(2)), default: 0] += 1 }
            }
        }
        #expect(edits == 391 && wrong.isEmpty, "\(edits) edits, \(wrong.count) wrong: \(wrong.prefix(3))")
        let expected: [String: Int] = ["grating": 391, "dial": 391, "field": 391, "stars": 336, "tally": 244,
                                       "verdict": 135]
        #expect(changed == expected, "\(changed)")
        var keys: Int = 0
        var most: Int = 0
        for walk in Fixtures.cacheWalk {
            #expect(walk.errors.isEmpty && walk.keys == walk.modelKeys && walk.levelBuilds == 1,
                    "\(walk.id): \(walk.keys) builds of \(walk.modelKeys)")
            keys += walk.keys
            most = max(most, walk.keys)
        }
        #expect(Fixtures.cacheWalk.count == 100 && keys == 2_206 && most == 33, "\(keys) keys, at most \(most)")
    }

    /// With room for 4 parts a repeated scene of 10 keys rebuilds all 10, with the default room none; every scene is
    /// equal.
    @Test func sceneCacheEvictsOldestPastItsCap() throws {
        let wide: Level = try Fixtures.wide()
        let compiled: Scene = try Compiler.compile(wide, setting: wide.startSetting, tier: 3)
        let capped: MoireSceneCache = MoireSceneCache(level: wide, partCap: 4)
        let roomy: MoireSceneCache = MoireSceneCache(level: wide)
        var cappedBuilds: [Int] = []
        var roomyBuilds: [Int] = []
        for _ in 0..<2 {
            let a: Scene = try capped.snapshot(wide.startSetting, tier: 3)
            let b: Scene = try roomy.snapshot(wide.startSetting, tier: 3)
            #expect(a == compiled && b == compiled, "the cache equals compile")
            cappedBuilds.append(capped.partBuilds)
            roomyBuilds.append(roomy.partBuilds)
        }
        #expect(cappedBuilds == [10, 20] && roomyBuilds == [10, 10], "\(cappedBuilds) and \(roomyBuilds)")
        #expect(capped.levelBuilds == 1 && roomy.levelBuilds == 1)
    }

    /// Contract §6: the key is (row · 10 + slot) · 48⁴ + code; 40 disjoint ranges, the largest key 212,336,639; two
    /// settings of one level never share a field or star key.
    @Test func keysAreExact() {
        let span: UInt64 = 48 * 48 * 48 * 48
        let low: MoireSetting = MoireSetting(rotations: [0, 0, 0, 0], offsets: [0, 0, 0, 0])
        let high: MoireSetting = MoireSetting(rotations: [7, 7, 7, 7], offsets: [5, 5, 5, 5])
        var slots: [(kind: MoirePartKind, index: Int)] = []
        for k in 0..<4 { slots.append((.grating, k)) }
        for k in 0..<4 { slots.append((.dial, k)) }
        slots.append((.field, 0))
        slots.append((.stars, 0))
        for row in 0...3 {
            for (slot, part) in slots.enumerated() {
                let base: UInt64 = UInt64(row * 10 + slot) * span
                let first: UInt64 = MoireSceneCache.key(row: row, kind: part.kind, index: part.index, setting: low)
                let last: UInt64 = MoireSceneCache.key(row: row, kind: part.kind, index: part.index, setting: high)
                #expect(first == base && last == base + (slot < 8 ? 47 : span - 1), "row \(row) slot \(slot)")
            }
        }
        #expect(MoireSceneCache.key(row: 3, kind: .stars, index: 0, setting: high) == 212_336_639)
        // One layer: rotation · 6 + offset, and no other layer's values.
        let one: MoireSetting = MoireSetting(rotations: [1, 5, 2, 3], offsets: [4, 3, 1, 0])
        for k in 0..<4 {
            let code: Int = one.rotations[k] * 6 + one.offsets[k]
            let grating: UInt64 = MoireSceneCache.key(row: 0, kind: .grating, index: k, setting: one)
            #expect(grating == UInt64(k) * span + UInt64(code), "grating \(k)")
        }
        // Every setting of two layers, and 6⁴ settings of four layers.
        let few: [Int] = [0, 1, 6, 23, 41, 47]
        for (layers, codes) in [(2, Array(0..<48)), (4, few)] {
            var settings: [[Int]] = [[]]
            for _ in 0..<layers {
                var longer: [[Int]] = []
                for start in settings {
                    for code in codes { longer.append(start + [code]) }
                }
                settings = longer
            }
            var fields: Set<UInt64> = []
            var stars: Set<UInt64> = []
            for codes in settings {
                let setting: MoireSetting = MoireSetting(rotations: codes.map { $0 / 6 }, offsets: codes.map { $0 % 6 })
                fields.insert(MoireSceneCache.key(row: 1, kind: .field, index: 0, setting: setting))
                stars.insert(MoireSceneCache.key(row: 1, kind: .stars, index: 0, setting: setting))
            }
            #expect(fields.count == settings.count && stars.count == settings.count, "\(layers) layers")
            #expect(fields.isDisjoint(with: stars))
        }
    }

    /// SC-005: 29 settings (the five still witnesses and fx-small's four edits) at tier 3, compiled twice, one digest
    /// each. The other witnesses are bounded by spec §Replay strategy.
    @Test func replayGivesOneScenePerSetting() throws {
        var cases: [(level: Level, settings: [MoireSetting])] = []
        for index in Fixtures.pinnedIndices where index < Fixtures.entries.count {
            cases.append((Fixtures.entries[index].level, Fixtures.witnesses[index]))
        }
        let small: Level = try Fixtures.fxSmall()
        cases.append((small, Fixtures.walk(small, from: small.startSetting, Fixtures.fxEdits)))
        var counts: [Int] = []
        for item in cases {
            var digests: Set<String> = []
            for setting in item.settings {
                let first: Scene = try Compiler.compile(item.level, setting: setting, tier: 3)
                let second: Scene = try Compiler.compile(item.level, setting: setting, tier: 3)
                #expect(first == second && first.digest == second.digest, "\(item.level.id) \(setting.line)")
                digests.insert(first.digest)
            }
            #expect(digests.count == item.settings.count, "\(item.level.id): one digest per setting")
            counts.append(item.settings.count)
        }
        #expect(counts == [2, 4, 5, 6, 7, 5], "29 settings: \(counts)")
    }

    // MARK: T-R03G2204-022 — refusals and counterexamples (US4)

    /// FR-012, SC-007: every reason with `r3-g22.scene`, on `compile` and on a fresh cache, which builds nothing; the
    /// first failing check wins; the play is unchanged.
    @Test func refusals() throws {
        let small: Level = try Fixtures.fxSmall()
        let locked: Level = try Fixtures.locked()
        let start: MoireSetting = small.startSetting
        var cases: [(level: Level, setting: MoireSetting, tier: Int, expected: SceneError)] = [
            (small, start, -1, .tier(-1)), (small, start, 4, .tier(4)),
        ]
        for line in [MoireSetting(rotations: [2, 7, 5, 0], offsets: [1, 0, 3]),
                     MoireSetting(rotations: [2, 7], offsets: [1, 0, 3]),
                     MoireSetting(rotations: [2, 7, 5], offsets: [1, 0, 3, 0]),
                     MoireSetting(rotations: [2, 7, 5], offsets: [1, 0])] {
            cases.append((small, line, 0, .setting(reason: "layers")))
        }
        // Periods 2 and 3 of layers 0 and 1; layer 0 is locked too, and its dial is checked first.
        for line in ["-1/1,7/0,5/3", "8/1,7/0,5/3", "2/-1,7/0,5/3", "2/2,7/0,5/3"] {
            cases.append((small, Fixtures.setting(line), 0, .setting(reason: "dial 0")))
        }
        for line in ["2/1,-1/0,5/3", "2/1,8/0,5/3", "2/1,7/-1,5/3", "2/1,7/3,5/3"] {
            cases.append((small, Fixtures.setting(line), 0, .setting(reason: "dial 1")))
        }
        cases.append((locked, Fixtures.setting("3/2,5/0,7/1"), 0, .setting(reason: "locked 0")))
        cases.append((locked, Fixtures.setting("4/2,5/1,7/1"), 0, .setting(reason: "locked 1")))
        // The first failing check wins: tier, layers, dials, locks.
        cases.append((small, MoireSetting(rotations: [], offsets: []), 4, .tier(4)))
        cases.append((small, MoireSetting(rotations: [9], offsets: [9]), 0, .setting(reason: "layers")))
        cases.append((locked, Fixtures.setting("3/2,5/0,7/5"), 0, .setting(reason: "dial 2")))
        cases.append((locked, Fixtures.setting("3/2,5/1,7/1"), 0, .setting(reason: "locked 0")))
        #expect(cases.count == 20)
        for item in cases {
            let play: MoireObservatoryPlay = MoireObservatoryPlay(level: item.level)
            let fingerprint: String = play.fingerprint
            let refused: SceneError? = Self.refusal(item.level, item.setting, tier: item.tier)
            #expect(refused == item.expected, "\(item.expected): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g22.scene")
            let cache: MoireSceneCache = MoireSceneCache(level: item.level)
            var cached: SceneError?
            do throws(SceneError) {
                _ = try cache.snapshot(item.setting, tier: item.tier)
            } catch {
                cached = error
            }
            #expect(cached == item.expected && cache.levelBuilds == 0 && cache.partBuilds == 0, "\(item.expected)")
            #expect(play.fingerprint == fingerprint)
        }
        // A free layer may take every value of its dials.
        #expect(Self.refusal(locked, Fixtures.setting("4/2,5/0,0/4"), tier: 3) == nil)
        let others: [SceneError] = [.budget(tier: 0, vertices: 1), .mesh(part: "field 0", reason: "open")]
        for error in others { #expect(error.reasonCode == "r3-g22.scene") }
    }

    /// FR-012: 5,136 settings around the starts; `settingReason` is nil exactly where `isBoard` holds.
    @Test func refusalPopulation() {
        var tally: [String: Int] = [:]
        var wrong: [String] = []
        for entry in Fixtures.entries {
            let puzzle: MoireObservatoryPuzzle = MoireObservatoryPuzzle(level: entry.level)
            for setting in Model.refusalSettings(entry.level) {
                let reason: String? = Compiler.settingReason(entry.level, setting: setting)
                if (reason == nil) != puzzle.isBoard(setting) || reason != Model.expectedReason(entry.level, setting) {
                    wrong.append("\(entry.level.id) \(setting.line): \(reason ?? "board")")
                }
                let word: String = String((reason ?? "board").prefix(while: { $0 != " " }))
                tally[word, default: 0] += 1
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(3))")
        #expect(tally == ["board": 3_148, "layers": 400, "dial": 1_200, "locked": 388], "\(tally)")
    }

    /// SC-007: the three counterexamples of the spec on compiled scenes.
    @Test func counterexamples() throws {
        // 1: lines of all layers meet between the sky points of five targets and sixteen starts; nothing stands there.
        var targets: [String: Int] = [:]
        var starts: [String] = []
        for entry in Fixtures.entries {
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let points: [MoireCrossing] = Model.crossings(level, setting)
                if points.isEmpty { continue }
                if setting == entry.target { targets[level.id] = points.count } else { starts.append(level.id) }
                let found: [String] = try Self.centredOn(points, level, setting)
                #expect(found.isEmpty, "\(level.id) \(setting.line): \(found.prefix(3))")
            }
        }
        #expect(targets == ["mo-045": 3, "mo-049": 3, "mo-066": 6, "mo-077": 5, "mo-095": 2], "\(targets)")
        #expect(starts == ["mo-001", "mo-005", "mo-006", "mo-012", "mo-013", "mo-014", "mo-015", "mo-017", "mo-019",
                           "mo-035", "mo-043", "mo-047", "mo-062", "mo-063", "mo-081", "mo-092"], "\(starts)")
        let sixtySix: MoireObservatoryCurriculumEntry = try Self.entry("mo-066")
        #expect(sixtySix.target.line == "6/3,2/3,2/3")
        let six: [MoireCrossing] = Model.crossings(sixtySix.level, sixtySix.target)
        #expect(six.contains(MoireCrossing(x: 1, y: 3, d: 2)) && six.contains(MoireCrossing(x: 11, y: 13, d: 2)))
        let seven: Scene = try Compiler.compile(sixtySix.level, setting: sixtySix.target, tier: 0)
        #expect(Self.named("mast", try Self.pieces(sixtySix.level, seven, .stars)).count == 7)

        // 2: the lines of mo-001's layer 0 pass rows 2 and 5; the turned sign would pass 1 and 4.
        let first: MoireObservatoryCurriculumEntry = try Self.entry("mo-001")
        #expect(first.target.line == "4/1,0/0")
        let scene: Scene = try Compiler.compile(first.level, setting: first.target, tier: 0)
        var rows: [Int] = []
        for line in scene.gratings[0] { rows.append(line.first.y) }
        #expect(rows == [2, 5] && scene.verdict == "solved:0", "rows \(rows)")
        let bars: [MoirePiece] = Self.named("bar", try Self.pieces(first.level, scene, .grating, 0))
        for (bar, row) in zip(bars, [2.0, 5.0]) {
            #expect(Self.near(bar.centre.y, row - Double(first.level.height - 1) / 2), "row \(row)")
        }
        var broken: Int = 0
        for entry in Fixtures.entries {
            let setting: MoireSetting = Model.turned(entry.level, entry.target)
            if !Model.truth(entry.level, setting).physical.hasPrefix("solved") { broken += 1 }
        }
        #expect(broken == 84)
        let turned: MoireSceneTruth = Model.truth(first.level, Model.turned(first.level, first.target))
        #expect(turned.physical == "missing:0.2")

        // 3: every target has a mast, and there is no bright frame.
        for (id, line, judged) in [("mo-061", "0/0,0/0,6/2", "forbidden:3.1"), ("mo-019", "2/1,0/0", "strays:1")] {
            let level: Level = try Self.entry(id).level
            let shown: Scene = try Compiler.compile(level, setting: Fixtures.setting(line), tier: 0)
            let stars: [MoirePiece] = try Self.pieces(level, shown, .stars)
            #expect(Self.named("cap-star", stars).count == level.targets.count && shown.judgement == judged, "\(id)")
            if Fixtures.part(shown, .verdict, 0) != nil {
                #expect(Self.named("rod", try Self.pieces(level, shown, .verdict)).isEmpty, "\(id)")
            }
        }
    }

    /// The masts, caps, balls and posts of a compiled scene that are centred on one of `points`, and those that are
    /// centred on no sky point.
    static func centredOn(_ points: [MoireCrossing], _ level: Level, _ setting: MoireSetting) throws -> [String] {
        let scene: Scene = try Compiler.compile(level, setting: setting, tier: 3)
        var found: [String] = []
        for part in scene.parts where part.kind == .grating || part.kind == .field || part.kind == .stars {
            for piece in try pieces(level, scene, part.kind, part.index) {
                if piece.shape.name == "bar" || piece.shape.name == "tag" { continue }
                let centre: Vec3 = piece.centre
                let x: Double = centre.x + Double(level.width - 1) / 2
                let y: Double = centre.y + Double(level.height - 1) / 2
                if !near(x, x.rounded()) || !near(y, y.rounded()) {
                    found.append("\(piece.shape.name) at (\(x), \(y)) is on no sky point")
                }
                for p in points
                where abs(x - Double(p.x) / Double(p.d)) < 1e-6 && abs(y - Double(p.y) / Double(p.d)) < 1e-6 {
                    found.append("\(piece.shape.name) on the crossing (\(p.x) ÷ \(p.d), \(p.y) ÷ \(p.d))")
                }
            }
        }
        return found
    }

    // MARK: T-R03G2204-023 — the pins

    /// SC-005: the five still scenes at tier 0: the digest as contract §4 defines it, equal on a second compile, equal
    /// to its pin once recorded. Prints `PROBE scene-digest <id> <hex>`.
    @Test func digestsArePinned() throws {
        for id in ["mo-001", "mo-021", "mo-041", "mo-061", "mo-081"] {
            let entry: MoireObservatoryCurriculumEntry = try Self.entry(id)
            let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let again: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
            let digest: String = scene.digest
            print("PROBE scene-digest \(id) \(digest)")
            #expect(scene == again && again.digest == digest, "\(id): a second compile is equal")
            #expect(digest == Self.sceneDigest(scene), "\(id): contract §4's definition")
            let pin: String = Self.pinnedDigests[id] ?? "missing"
            #if DEBUG   // the optimiser changes last bits of sin and cos, so a mesh digest is a debug value
            if pin != "RECORD" { #expect(digest == pin, "\(id): pinned scene digest") }
            #else
            #expect(pin != "missing", "\(id): pinned scene digest")
            #endif
        }
    }

    /// The scene digest written again from contract §4.
    static func sceneDigest(_ scene: Scene) -> String {
        var text: String = "mo-scene 1\n\(scene.tier) \(scene.detailTier)\n"
        for part in scene.parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) \(part.records)\n"
        }
        return Model.sha(text + "readout \(scene.readout)\njudgement \(scene.judgement)\n")
    }

    /// SC-008: prints `PROBE compile-ms <ms>` of the largest curriculum scene, mo-082's target at tier 0. The time is
    /// read from the release run and never asserted.
    @Test func probeCompileTimeOfTheLargestLevel() throws {
        let entry: MoireObservatoryCurriculumEntry = try Self.entry("mo-082")
        _ = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let scene: Scene = try Compiler.compile(entry.level, setting: entry.target, tier: 0)
        let elapsed: Duration = clock.now - started
        let seconds: Double = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print("PROBE compile-ms \(String(format: "%.3f", seconds * 1_000))")
        #expect(scene.vertexCount == 17_943)
    }
}

// Reasons that cannot fire on valid input (spec §Reasons that cannot fire) and the test that asserts each argument:
//
//  1. `.budget` at tiers 0 … 3                            rulesBoundFitsEveryTier
//  2. `.mesh` on a curriculum level                       everyCurriculumLevelCompiles, everyPartIsClosed
//  3. extrusion refusals (bars, posts, boards, glyphs)    gratingsFollowTheReadout, fieldCountsTheLayers
//  4. sector-ring refusals                                dialsShowTheSetting
//  5. frame refusals of `framed` and `aligned`            layoutStandsUpright
//  6. capsule, sphere and box refusals                    starsStandOnTheReadout
//  7. band refusals                                       marksShowThePattern
//  8. `Mesh.beads` for a layer that lights nothing        emptyLayerKeepsItsTag
//  9. `Mesh.merged` over its limit                        rulesBoundFitsEveryTier
// 10. unknown budget                                      budgetsExistForEveryTier
// 11. cache eviction in a witness replay                  cacheEqualsCompile
