// StarlightSurveyorsLevelTests — feature 541 (R02-G25-01) T-R02G2501-002 (FR-R02G2501-001 … 005, 009, 011, 013, 014;
// SC-R02G2501-001, 003, 004, 005). Ranges, the table's symmetry, turns and wrapping, exact fractions, every level
// refusal, the stored form (round trips, damaged, edited and newer forms, wrong tuple lengths), hand cases of the
// projection and the commit judge, the 500 fixtures and the words. Explicit types, plain loops.
//
// The hand level has near depth 16, zooms [4, 8] starting at 8, start (0, 0, 0), turnable y and x, budget 3 and four
// stars: 1 designated (0, 0, 500), 2 designated (250, 125, 500), 3 bright (−300, −300, 400), 4 plain (0, 0, −100)
// (the opposite ray of star 1, allowed); lens 1 centre (0, 0), lens 2 centre (128, 64)/256, both radius 32/256.
// Checkpoint 1 needs star 1 in lens 1, checkpoint 2 star 2 in lens 2. At pose (0, 0, 0) the basis is 16384·I, so c = w:
// at zoom 1× star 2 sits exactly on lens 2's centre (u = 1/2, v = 1/4); at the starting zoom 2× it lies on the right
// edge (u = 1, inside) and outside lens 2 (residual 5/16 against 1/64), so the start does not win. Its known winning
// sequence is zoom −1, lock, lock.
import Foundation
import VisualCoreMath
import XCTest
@testable import StarlightSurveyorsCore

final class StarlightSurveyorsLevelTests: XCTestCase {
    typealias Level = StarlightSurveyorsLevel
    typealias Star = StarlightSurveyorsStar
    typealias Lens = StarlightSurveyorsLens
    typealias Pair = StarlightSurveyorsPair
    typealias Pose = StarlightSurveyorsPose
    typealias Fraction = StarlightSurveyorsFraction
    typealias Sky = StarlightSurveyorsSky

    static let stars: [Star] = [Star(x: 0, y: 0, z: 500, kind: .designated),
                                Star(x: 250, y: 125, z: 500, kind: .designated),
                                Star(x: -300, y: -300, z: 400, kind: .bright),
                                Star(x: 0, y: 0, z: -100, kind: .plain)]
    static let lenses: [Lens] = [Lens(x: 0, y: 0, radius: 32), Lens(x: 128, y: 64, radius: 32)]
    static let checkpoints: [[Pair]] = [[Pair(star: 0, lens: 0)], [Pair(star: 1, lens: 1)]]
    static let one = Pose(x: 0, y: 0, z: 0, zoom: 4)

    /// The hand level, with `stars` replaceable (the glare variant).
    static func hand(stars: [Star] = StarlightSurveyorsLevelTests.stars) throws -> Level {
        try Level(id: "hand", seed: 1, difficulty: 1, stars: stars, lenses: lenses, near: 16, zooms: [4, 8], zoom: 8,
                  start: (x: 0, y: 0, z: 0), turnable: [.y, .x], checkpoints: checkpoints, budget: 3, tutorial: false)
    }

    /// The hand level whose bright star sits at (5, 5, 500), inside lens 1 at zoom 1×.
    static func glaring() throws -> Level {
        var stars: [Star] = StarlightSurveyorsLevelTests.stars
        stars[2] = Star(x: 5, y: 5, z: 500, kind: .bright)
        return try hand(stars: stars)
    }

    // MARK: Ranges, table, turns and fractions

    func testRangesAndTheTable() {
        XCTAssertEqual(Level.schema, 1)
        XCTAssertEqual(Level.difficulties, 1...5)
        XCTAssertEqual(Level.starCounts, 2...24)
        XCTAssertEqual(Level.designatedCounts, 1...8)
        XCTAssertEqual(Level.brightCounts, 0...4)
        XCTAssertEqual(Level.coordinates, -1024...1024)
        XCTAssertEqual(Level.lensCounts, 1...8)
        XCTAssertEqual(Level.lensCentres, -256...256)
        XCTAssertEqual(Level.lensRadii, 4...128)
        XCTAssertEqual(Level.nears, 1...256)
        XCTAssertEqual(Level.zoomSettings, [4, 5, 6, 8, 10, 12, 16])
        XCTAssertEqual(Level.zoomCounts, 1...7)
        XCTAssertEqual(Level.turnableCounts, 1...3)
        XCTAssertEqual(Level.checkpointCounts, 1...6)
        XCTAssertEqual(Level.pairCounts, 1...4)
        XCTAssertEqual(Level.budgets, 1...24)
        XCTAssertEqual(Pose.stepsPerTurn, 72)
        XCTAssertEqual(Pose.angles, 0...71)
        XCTAssertEqual(Pose.tilts, -17...17)
        XCTAssertEqual(Sky.scale, 16_384)
        XCTAssertEqual(Sky.sineTable.count, 19)
        XCTAssertEqual(Sky.sineTable.first, 0)
        XCTAssertEqual(Sky.sineTable.last, 16_384)
        for a in 0..<72 {
            XCTAssertEqual(Sky.sine(-a), -Sky.sine(a), "sin(−a) = −sin a at \(a)")
            XCTAssertEqual(Sky.sine(a + 18), Sky.cosine(a), "sin(90° + a) = cos a at \(a)")
            XCTAssertEqual(Sky.sine(a + 72), Sky.sine(a), "a full turn at \(a)")
            XCTAssertEqual(Sky.sine(36 - a), Sky.sine(a), "sin(180° − a) = sin a at \(a)")
        }
        XCTAssertEqual(Sky.sine(0), 0)
        XCTAssertEqual(Sky.cosine(0), 16_384)
        XCTAssertEqual(Sky.sine(18), 16_384)
        XCTAssertEqual(Sky.sine(6), 8192, "sin 30° = 1/2 exactly")
        XCTAssertEqual(Sky.sine(-6), -8192)
        XCTAssertEqual(Sky.cosine(36), -16_384)
        XCTAssertEqual(Sky.basis(Self.one), [[16_384, 0, 0], [0, 16_384, 0], [0, 0, 16_384]])
        XCTAssertEqual(Sky.basis(Pose(x: 0, y: 0, z: 0, zoom: 16)), Sky.basis(Self.one), "the zoom plays no part")
        XCTAssertEqual(Sky.basis(Pose(x: 36, y: 0, z: 0, zoom: 4)), [[16_384, 0, 0], [0, -16_384, 0], [0, 0, -16_384]])
        XCTAssertEqual(Sky.basis(Pose(x: 0, y: 0, z: 18, zoom: 4)), [[0, -16_384, 0], [16_384, 0, 0], [0, 0, 16_384]])
        let w = Star(x: -7, y: 1024, z: 3, kind: .plain)
        XCTAssertEqual(Sky.camera(w, basis: Sky.basis(Self.one)), StarlightSurveyorsCamera(x: -7, y: 1024, z: 3))
        XCTAssertEqual(Sky.rounded(5, by: 10), 1, "half away from zero")
        XCTAssertEqual(Sky.rounded(-5, by: 10), -1)
        XCTAssertEqual(Sky.rounded(4, by: 10), 0)
        XCTAssertEqual(Sky.rounded(-4, by: 10), 0)
        XCTAssertEqual(Sky.rounded(-15, by: 10), -2)
    }

    func testAxesStepsTurnsAndWrapping() {
        var raw: [Int] = []
        for axis in StarlightSurveyorsAxis.allCases { raw.append(axis.rawValue) }
        XCTAssertEqual(raw, [0, 1, 2])
        XCTAssertTrue(StarlightSurveyorsAxis.x < .y && StarlightSurveyorsAxis.y < .z)
        XCTAssertEqual(StarlightSurveyorsStep.down.rawValue, -1)
        XCTAssertEqual(StarlightSurveyorsStep.up.rawValue, 1)
        let pose = Pose(x: 71, y: 17, z: 0, zoom: 8)
        XCTAssertEqual(pose.angle(.x), 71)
        XCTAssertEqual(pose.angle(.y), 17)
        XCTAssertEqual(pose.angle(.z), 0)
        XCTAssertEqual(pose.turned(.x, .up), Pose(x: 0, y: 17, z: 0, zoom: 8), "x wraps 71 → 0")
        XCTAssertEqual(pose.turned(.z, .down), Pose(x: 71, y: 17, z: 71, zoom: 8), "z wraps 0 → 71")
        XCTAssertNil(pose.turned(.y, .up), "y never wraps")
        XCTAssertEqual(pose.turned(.y, .down), Pose(x: 71, y: 16, z: 0, zoom: 8))
        XCTAssertNil(Pose(x: 0, y: -17, z: 0, zoom: 4).turned(.y, .down))
        XCTAssertEqual(pose.zoomed(12), Pose(x: 71, y: 17, z: 0, zoom: 12))
    }

    func testFractionsReduceOrderAndRead() throws {
        XCTAssertEqual(Fraction(6, -8), Fraction(-3, 4))
        XCTAssertEqual(Fraction(6, -8).denominator, 4)
        XCTAssertEqual(Fraction(0, -5).numerator, 0)
        XCTAssertEqual(Fraction(0, -5).denominator, 1)
        XCTAssertTrue(Fraction(1, 3) < Fraction(1, 2))
        XCTAssertTrue(Fraction(-1, 2) < Fraction(-1, 3))
        XCTAssertFalse(Fraction(2, 4) < Fraction(1, 2))
        // Products beyond 64 bits still compare exactly.
        let big = Fraction(31_000_000_000_001, 620_000_000_000)
        XCTAssertTrue(Fraction(50, 1) < big)
        XCTAssertTrue(Fraction(30_999_999_999_999, 620_000_000_001) < big)
        XCTAssertFalse(big < Fraction(31_000_000_000_000, 620_000_000_000))
        XCTAssertEqual(Fraction(5, 16).words, "5/16")
        XCTAssertEqual(Fraction(-2, 16).words, "−1/8")
        XCTAssertEqual(Fraction(0, 7).words, "0")
        XCTAssertEqual(Fraction(4, 4).words, "1")
        let decoded = try JSONDecoder().decode(Fraction.self, from: Data("{\"denominator\":-8,\"numerator\":6}".utf8))
        XCTAssertEqual(decoded, Fraction(-3, 4), "a decoded fraction is reduced")
        XCTAssertThrowsError(try JSONDecoder().decode(Fraction.self,
                                                      from: Data("{\"denominator\":0,\"numerator\":6}".utf8)))
    }

    // MARK: Hand cases of the projection and the judge

    func testTheHandLevelProjectsAndJudgesExactly() throws {
        let level = try Self.hand()
        XCTAssertEqual(level.turnable, [.x, .y], "turnable sorted ascending")
        XCTAssertEqual(level.start, Pose(x: 0, y: 0, z: 0, zoom: 8), "the start takes the starting zoom")
        let start: StarlightSurveyorsReport = level.startReport
        XCTAssertEqual(start.checkpoints, [])
        XCTAssertEqual(start.preview?.checkpoint, 0)
        XCTAssertEqual(start.preview?.locked, false)
        XCTAssertEqual(start.failure, .unfinished(checkpoint: 0, locked: 0, total: 2))
        XCTAssertFalse(start.wins)

        // The known winning poses: zoom 1× at both checkpoints.
        let won: StarlightSurveyorsReport = Sky.report(level, pose: Self.one, locks: [Self.one, Self.one])
        XCTAssertTrue(won.wins)
        XCTAssertNil(won.preview)
        XCTAssertEqual(won.checkpoints.count, 2)
        let centre = StarlightSurveyorsPairReport(
            checkpoint: 1, pair: 0, star: 1, lens: 1, camera: StarlightSurveyorsCamera(x: 250, y: 125, z: 500),
            projected: true, insideViewport: true, edge: nil, overshoot: nil, u: Fraction(1, 2), v: Fraction(1, 4),
            n: 0, limit: 256_000_000, residual: Fraction(0, 1), error: Fraction(0, 1), insideLens: true)
        XCTAssertEqual(won.checkpoints[1].pairs, [centre])
        XCTAssertEqual(won.checkpoints[1].glare, [])

        // At the starting zoom both checkpoints lock outside lens 2: N = 64000² + 32000² against (500·32)².
        let missed: StarlightSurveyorsReport = Sky.report(level, pose: level.start, locks: [level.start, level.start])
        XCTAssertEqual(missed.failure, .aperture(checkpoint: 1, star: 1, lens: 1, residual: Fraction(5, 16),
                                                 allowed: Fraction(1, 64)))
        let outside: StarlightSurveyorsPairReport = missed.checkpoints[1].pairs[0]
        XCTAssertEqual(outside.n, 5_120_000_000)
        XCTAssertEqual(outside.limit, 256_000_000)
        XCTAssertEqual(outside.error, Fraction(19, 64))
        XCTAssertEqual(outside.u, Fraction(1, 1), "on the right edge, which counts as inside the viewport")
        XCTAssertTrue(outside.insideViewport)
        XCTAssertFalse(outside.insideLens)

        // Turned half a turn about x, star 1 lies behind the observatory.
        let flipped = Pose(x: 36, y: 0, z: 0, zoom: 4)
        let behind: StarlightSurveyorsReport = Sky.report(level, pose: flipped, locks: [flipped])
        XCTAssertEqual(behind.failure, .depth(checkpoint: 0, star: 0, depth: -500, near: 16))
        let hidden: StarlightSurveyorsPairReport = behind.checkpoints[0].pairs[0]
        XCTAssertFalse(hidden.projected)
        XCTAssertFalse(hidden.insideViewport)
        XCTAssertNil(hidden.u)
        XCTAssertNil(hidden.edge)
        XCTAssertEqual(hidden.n, 0)
        XCTAssertEqual(hidden.residual, Fraction(0, 1))
        XCTAssertFalse(hidden.insideLens)
        XCTAssertEqual(behind.preview?.checkpoint, 1, "the preview never decides the failure")

        // Zoom 2.5×: star 2 projects 1/4 beyond the right edge; turned a quarter about z, 1/4 beyond the bottom.
        let right: StarlightSurveyorsReport = Sky.report(level, pose: Self.one,
                                                         locks: [Self.one, Pose(x: 0, y: 0, z: 0, zoom: 10)])
        XCTAssertEqual(right.failure, .edge(checkpoint: 1, star: 1, edge: .right, overshoot: Fraction(1, 4)))
        let bottom: StarlightSurveyorsReport = Sky.report(level, pose: Self.one,
                                                          locks: [Self.one, Pose(x: 0, y: 0, z: 18, zoom: 10)])
        XCTAssertEqual(bottom.failure, .edge(checkpoint: 1, star: 1, edge: .bottom, overshoot: Fraction(1, 4)))
        XCTAssertEqual(bottom.checkpoints[1].pairs[0].camera, StarlightSurveyorsCamera(x: 125, y: -250, z: 500))

        // The glare variant: the bright star inside lens 1 at checkpoint 1 fails after the pairs pass.
        let glaring = try Self.glaring()
        let glared: StarlightSurveyorsReport = Sky.report(glaring, pose: Self.one, locks: [Self.one, Self.one])
        XCTAssertEqual(glared.failure, .glare(checkpoint: 0, star: 2, lens: 0, residual: Fraction(1, 5000),
                                              allowed: Fraction(1, 64)))
        XCTAssertEqual(glared.checkpoints[0].glare, [StarlightSurveyorsGlare(
            checkpoint: 0, star: 2, lens: 0, n: 3_276_800, limit: 256_000_000, residual: Fraction(1, 5000))])
        XCTAssertEqual(glared.checkpoints[1].glare, [], "lens 1 is not in use at checkpoint 2")
        // A checkpoint report of a checkpoint that does not exist holds nothing.
        XCTAssertEqual(Sky.checkpointReport(level, checkpoint: 5, pose: Self.one, locked: false).pairs, [])
    }

    // MARK: Refusals

    func testEveryLevelRefusal() {
        typealias T = StarlightSurveyorsLevelTests
        func refusal(id: String = "hand", difficulty: Int = 1, stars: [Star] = T.stars, lenses: [Lens] = T.lenses,
                     near: Int = 16, zooms: [Int] = [4, 8], zoom: Int = 8, start: (x: Int, y: Int, z: Int) = (0, 0, 0),
                     turnable: [StarlightSurveyorsAxis] = [.x, .y], checkpoints: [[Pair]] = T.checkpoints,
                     budget: Int = 3) -> String? {
            do {
                _ = try Level(id: id, seed: 1, difficulty: difficulty, stars: stars, lenses: lenses, near: near,
                              zooms: zooms, zoom: zoom, start: start, turnable: turnable, checkpoints: checkpoints,
                              budget: budget, tutorial: false)
                return nil
            } catch {
                if case let .level(name) = error { return name }
                return error.reasonCode
            }
        }
        func replacing(_ index: Int, with star: Star) -> [Star] {
            var stars: [Star] = T.stars
            stars[index] = star
            return stars
        }
        XCTAssertNil(refusal())
        XCTAssertEqual(refusal(id: "Bad"), "id")
        XCTAssertEqual(refusal(id: ""), "id")
        XCTAssertEqual(refusal(id: "a--b"), "id")
        XCTAssertEqual(refusal(difficulty: 0), "difficulty")
        XCTAssertEqual(refusal(difficulty: 6), "difficulty")
        XCTAssertEqual(refusal(budget: 0), "budget")
        XCTAssertEqual(refusal(budget: 25), "budget")
        XCTAssertEqual(refusal(near: 0), "near")
        XCTAssertEqual(refusal(near: 257), "near")
        // Stars.
        XCTAssertEqual(refusal(stars: [T.stars[0]]), "star count")
        var many: [Star] = T.stars
        for index in 0..<21 { many.append(Star(x: index + 1, y: 7, z: 900, kind: .plain)) }
        XCTAssertEqual(refusal(stars: many), "star count", "25 stars")
        XCTAssertEqual(refusal(stars: replacing(3, with: Star(x: 1025, y: 0, z: 0, kind: .plain))), "star")
        XCTAssertEqual(refusal(stars: replacing(3, with: Star(x: 0, y: -1025, z: 0, kind: .plain))), "star")
        XCTAssertEqual(refusal(stars: replacing(3, with: Star(x: 0, y: 0, z: 0, kind: .plain))), "star zero")
        var noneDesignated: [Star] = T.stars
        noneDesignated[0] = Star(x: 0, y: 0, z: 500, kind: .plain)
        noneDesignated[1] = Star(x: 250, y: 125, z: 500, kind: .plain)
        XCTAssertEqual(refusal(stars: noneDesignated), "designated count")
        var nine: [Star] = T.stars
        for index in 0..<7 { nine.append(Star(x: index + 1, y: 9, z: 800, kind: .designated)) }
        XCTAssertEqual(refusal(stars: nine), "designated count", "9 designated")
        var fiveBright: [Star] = T.stars
        for index in 0..<4 { fiveBright.append(Star(x: index + 1, y: -9, z: 800, kind: .bright)) }
        XCTAssertEqual(refusal(stars: fiveBright), "bright count", "5 bright")
        XCTAssertEqual(refusal(stars: replacing(3, with: Star(x: 0, y: 0, z: 250, kind: .plain))), "star ray")
        XCTAssertEqual(refusal(stars: replacing(3, with: Star(x: 500, y: 250, z: 1000, kind: .plain))), "star ray")
        XCTAssertEqual(refusal(stars: replacing(3, with: T.stars[2])), "star ray", "a repeated star")
        // Lenses.
        XCTAssertEqual(refusal(lenses: []), "lens count")
        var nineLenses: [Lens] = T.lenses
        for index in 0..<7 { nineLenses.append(Lens(x: index * 20 - 60, y: -100, radius: 8)) }
        XCTAssertEqual(refusal(lenses: nineLenses), "lens count")
        XCTAssertEqual(refusal(lenses: [T.lenses[0], Lens(x: 128, y: 64, radius: 3)]), "lens")
        XCTAssertEqual(refusal(lenses: [T.lenses[0], Lens(x: 128, y: 64, radius: 129)]), "lens")
        XCTAssertEqual(refusal(lenses: [T.lenses[0], Lens(x: 257, y: 0, radius: 8)]), "lens")
        XCTAssertEqual(refusal(lenses: [T.lenses[0], Lens(x: 250, y: 0, radius: 8)]), "lens viewport")
        XCTAssertEqual(refusal(lenses: [T.lenses[0], Lens(x: 0, y: -249, radius: 8)]), "lens viewport")
        XCTAssertNil(refusal(lenses: [T.lenses[0], T.lenses[1], Lens(x: 0, y: -248, radius: 8)]),
                     "touching the viewport edge is inside")
        XCTAssertEqual(refusal(lenses: [T.lenses[0], T.lenses[1], T.lenses[0]]), "lens repeated")
        // Zooms and the start.
        XCTAssertEqual(refusal(zooms: [], zoom: 8), "zoom count")
        XCTAssertEqual(refusal(zooms: [8, 4]), "zooms")
        XCTAssertEqual(refusal(zooms: [4, 7, 8]), "zooms")
        XCTAssertEqual(refusal(zooms: [4, 8, 8]), "zooms")
        XCTAssertEqual(refusal(zooms: [4, 8], zoom: 5), "zoom")
        XCTAssertEqual(refusal(start: (72, 0, 0)), "start")
        XCTAssertEqual(refusal(start: (0, 18, 0)), "start")
        XCTAssertEqual(refusal(start: (0, -18, 0)), "start")
        XCTAssertEqual(refusal(start: (0, 0, -1)), "start")
        // Gimbals.
        XCTAssertEqual(refusal(turnable: []), "turnable count")
        XCTAssertEqual(refusal(turnable: [.x, .y, .z, .x]), "turnable count")
        XCTAssertEqual(refusal(turnable: [.z, .z]), "turnable")
        // Checkpoints and pairs.
        XCTAssertEqual(refusal(checkpoints: []), "checkpoint count")
        var seven: [[Pair]] = []
        for _ in 0..<7 { seven.append([Pair(star: 0, lens: 0), Pair(star: 1, lens: 1)]) }
        XCTAssertEqual(refusal(checkpoints: seven), "checkpoint count")
        XCTAssertEqual(refusal(checkpoints: [[Pair(star: 0, lens: 0)], []]), "pair count")
        let five: [Pair] = [Pair(star: 0, lens: 0), Pair(star: 1, lens: 1), Pair(star: 0, lens: 0),
                            Pair(star: 1, lens: 1), Pair(star: 0, lens: 0)]
        XCTAssertEqual(refusal(checkpoints: [five]), "pair count")
        XCTAssertEqual(refusal(checkpoints: [[Pair(star: 0, lens: 0)], [Pair(star: 4, lens: 1)]]), "pair star")
        XCTAssertEqual(refusal(checkpoints: [[Pair(star: 0, lens: 0)], [Pair(star: -1, lens: 1)]]), "pair star")
        XCTAssertEqual(refusal(checkpoints: [[Pair(star: 0, lens: 0)],
                                             [Pair(star: 1, lens: 1), Pair(star: 2, lens: 0)]]),
                       "pair designated", "a bright star is never required")
        XCTAssertEqual(refusal(checkpoints: [[Pair(star: 0, lens: 0)],
                                             [Pair(star: 1, lens: 1), Pair(star: 3, lens: 0)]]),
                       "pair designated", "nor a plain star")
        XCTAssertEqual(refusal(checkpoints: [[Pair(star: 0, lens: 0)], [Pair(star: 1, lens: 2)]]), "pair lens")
        XCTAssertEqual(refusal(checkpoints: [[Pair(star: 0, lens: 0), Pair(star: 1, lens: 0)]]), "pair lens repeated")
        XCTAssertEqual(refusal(checkpoints: [[Pair(star: 0, lens: 0)]]), "designated unused")
        // A start pose that wins with every checkpoint locked there.
        XCTAssertEqual(refusal(zooms: [4, 8], zoom: 4), "start wins")
        XCTAssertNil(refusal(checkpoints: [[Pair(star: 0, lens: 0)], [Pair(star: 0, lens: 0), Pair(star: 1, lens: 1)]]),
                     "a star may be required at several checkpoints")
    }

    // MARK: Stored form

    func testTheStoredFormRoundTripsAndRefusesDamage() throws {
        let fixtures: [StarlightSurveyorsFixture] = StarlightSurveyorsFixture.all(count: 20)
        XCTAssertEqual(fixtures.count, 20)
        for fixture in fixtures {
            let data: Data = fixture.level.encoded()
            XCTAssertEqual(try Level.decode(data), fixture.level)
            XCTAssertEqual(try JSONDecoder().decode(Level.self, from: data), fixture.level)
        }
        let hand = try Self.hand()
        XCTAssertEqual(try Level.decode(hand.encoded()), hand)
        let text: String = String(decoding: hand.encoded(), as: UTF8.self)
        XCTAssertTrue(text.hasPrefix("{\"budget\":3,\"checkpoints\":[[[0,0]],[[1,1]]],"), "sorted keys, arrays")
        XCTAssertTrue(text.contains("\"stars\":[[0,0,500,1],[250,125,500,1],[-300,-300,400,2],[0,0,-100,0]]"))
        XCTAssertTrue(text.hasSuffix("\"start\":[0,0,0],\"turnable\":[0,1],\"tutorial\":false,\"zoom\":8,"
                                     + "\"zooms\":[4,8]}"))
        XCTAssertFalse(text.contains(" "), "no whitespace")
        let json: [String: Any] = try XCTUnwrap(JSONSerialization.jsonObject(with: hand.encoded()) as? [String: Any])
        let keys: [String] = json.keys.sorted()
        XCTAssertEqual(keys, ["budget", "checkpoints", "difficulty", "fingerprint", "id", "lenses", "near", "schema",
                              "seed", "stars", "start", "turnable", "tutorial", "zoom", "zooms"])
        // The fingerprint covers the JSON without the fingerprint key.
        var content: [String: Any] = json
        content.removeValue(forKey: "fingerprint")
        let bare: Data = try JSONSerialization.data(withJSONObject: content, options: [.sortedKeys])
        XCTAssertEqual(json["fingerprint"] as? String, StableHash.sha256Hex(Array(bare)))

        func stored(_ change: (inout [String: Any]) -> Void) throws -> Data {
            var edited: [String: Any] = json
            change(&edited)
            return try JSONSerialization.data(withJSONObject: edited, options: [.sortedKeys])
        }
        XCTAssertEqual(Self.error(Data("{".utf8)), .malformed("unreadable"))
        let edited: Data = try stored { $0["budget"] = 2 }
        XCTAssertEqual(Self.error(edited), .malformed("fingerprint"))
        let newer: Data = try stored { $0["schema"] = 2 }
        XCTAssertEqual(Self.error(newer), .newerSchema(2))
        let older: Data = try stored { $0["schema"] = 0 }
        XCTAssertEqual(Self.error(older), .malformed("schema 0"))
        let lacking: Data = try stored { $0.removeValue(forKey: "lenses") }
        XCTAssertEqual(Self.error(lacking), .malformed("unreadable"))
        let invalid: Data = try stored { $0["budget"] = 99 }
        XCTAssertEqual(Self.error(invalid), .level("budget"))
        // Tuples of the wrong length are malformed, before any value is checked.
        let shortStar: Data = try stored { $0["stars"] = [[0, 0, 500], [250, 125, 500, 1], [-300, -300, 400, 2],
                                                          [0, 0, -100, 0]] }
        XCTAssertEqual(Self.error(shortStar), .malformed("shape"))
        let longLens: Data = try stored { $0["lenses"] = [[0, 0, 32, 1], [128, 64, 32]] }
        XCTAssertEqual(Self.error(longLens), .malformed("shape"))
        let shortStart: Data = try stored { $0["start"] = [0, 0] }
        XCTAssertEqual(Self.error(shortStart), .malformed("shape"))
        let longPair: Data = try stored { $0["checkpoints"] = [[[0, 0, 0]], [[1, 1]]] }
        XCTAssertEqual(Self.error(longPair), .malformed("shape"))
        let kind: Data = try stored { $0["stars"] = [[0, 0, 500, 1], [250, 125, 500, 1], [-300, -300, 400, 7],
                                                     [0, 0, -100, 0]] }
        XCTAssertEqual(Self.error(kind), .level("star kind"))
        let axis: Data = try stored { $0["turnable"] = [0, 5] }
        XCTAssertEqual(Self.error(axis), .level("turnable"))
        let unsorted: Data = try stored { $0["turnable"] = [1, 0] }
        XCTAssertEqual(try Level.decode(unsorted), hand, "the initializer sorts; the canonical content is the same")
        let wins: Data = try stored { $0["zoom"] = 4 }
        XCTAssertEqual(Self.error(wins), .level("start wins"))
        let corrupt: [Data] = [edited, newer, older, lacking, invalid, shortStar, kind]
        for data in corrupt { XCTAssertThrowsError(try JSONDecoder().decode(Level.self, from: data)) }
    }

    /// The refusal of decoding `data`, or nil when it decodes.
    static func error(_ data: Data) -> StarlightSurveyorsError? {
        do {
            _ = try Level.decode(data)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Fixtures and words

    func testFixturesWinWithTheirKnownPosesAndNotAtTheStart() {
        let fixtures: [StarlightSurveyorsFixture] = StarlightSurveyorsFixture.all(count: 500)
        XCTAssertEqual(fixtures.count, 500, "seed \(StarlightSurveyorsFixture.seed)")
        var designatedSeen: Int = 0
        var brightSeen: Int = 0
        var checkpointsSeen: Set<Int> = []
        for fixture in fixtures {
            let level: Level = fixture.level
            XCTAssertEqual(fixture.locks.count, level.checkpoints.count, level.id)
            XCTAssertLessThanOrEqual(fixture.winningActions, level.budget, level.id)
            let replayed = StarlightSurveyorsFixture.walk(level, fixture.steps)
            XCTAssertEqual(replayed?.locks, fixture.locks, level.id)
            XCTAssertEqual(replayed?.actions, fixture.winningActions, level.id)
            XCTAssertTrue(Sky.report(level, pose: fixture.finalPose, locks: fixture.locks).wins, level.id)
            XCTAssertFalse(level.startReport.wins, level.id)
            var atStart: [Pose] = []
            for _ in 0..<level.checkpoints.count { atStart.append(level.start) }
            XCTAssertFalse(Sky.report(level, pose: level.start, locks: atStart).wins, level.id)
            // Every lock short of the last leaves the commit unfinished.
            for count in 0..<fixture.locks.count {
                let partial: [Pose] = Array(fixture.locks.prefix(count))
                XCTAssertEqual(Sky.report(level, pose: fixture.finalPose, locks: partial).failure?.code, "unfinished")
            }
            for star in level.stars {
                if star.kind == .designated { designatedSeen += 1 }
                if star.kind == .bright { brightSeen += 1 }
            }
            checkpointsSeen.insert(level.checkpoints.count)
        }
        XCTAssertGreaterThan(designatedSeen, 500)
        XCTAssertGreaterThan(brightSeen, 100, "bright stars that glare through no lens in use")
        XCTAssertEqual(checkpointsSeen, [1, 2, 3])
        let again: [StarlightSurveyorsFixture] = StarlightSurveyorsFixture.all(count: 5)
        for index in 0..<again.count {
            XCTAssertEqual(again[index].level, fixtures[index].level, "the fixtures are deterministic")
            XCTAssertEqual(again[index].steps, fixtures[index].steps)
        }
    }

    func testWords() throws {
        let level = try Self.hand()
        XCTAssertEqual(Pose(x: 6, y: -3, z: 0, zoom: 10).words, "x 30°, y −15°, z 0°, zoom 2.5×")
        XCTAssertEqual(Pose(x: 71, y: 17, z: 36, zoom: 5).words, "x 355°, y 85°, z 180°, zoom 1.25×")
        XCTAssertEqual(Pose.zoomWords(4), "1×")
        XCTAssertEqual(Pose.zoomWords(6), "1.5×")
        XCTAssertEqual(Pose.zoomWords(16), "4×")
        XCTAssertEqual(StarlightSurveyorsAxis.y.words, "gimbal y")
        XCTAssertEqual(Star.Kind.plain.words, "star")
        XCTAssertEqual(Star.Kind.designated.words, "designated star")
        XCTAssertEqual(Star.Kind.bright.words, "bright star")

        XCTAssertEqual(level.starDescription(1, pose: Self.one, locks: [Self.one]),
                       "star 2: designated, depth 500, upper-right quarter (1/2, 1/4); lens 2 at checkpoint 2; "
                           + "residual 0 of 1/64 allowed")
        XCTAssertEqual(level.starDescription(1, pose: level.start, locks: [level.start]),
                       "star 2: designated, depth 500, upper-right quarter (1, 1/2); lens 2 at checkpoint 2; "
                           + "residual 5/16 of 1/64 allowed, error 19/64")
        XCTAssertEqual(level.starDescription(0, pose: Self.one, locks: []),
                       "star 1: designated, depth 500, at the centre (0, 0); lens 1 at checkpoint 1; "
                           + "residual 0 of 1/64 allowed")
        XCTAssertEqual(level.starDescription(3, pose: Self.one, locks: []),
                       "star 4: plain, depth −100, not beyond near depth 16")
        XCTAssertEqual(level.starDescription(2, pose: Self.one, locks: []),
                       "star 3: bright, depth 400, lower-left quarter (−3/4, −3/4)")
        XCTAssertEqual(level.starDescription(1, pose: Pose(x: 0, y: 0, z: 0, zoom: 10), locks: []),
                       "star 2: designated, depth 500, outside the viewport (5/4, 5/8); lens 2 at checkpoint 2")
        XCTAssertEqual(level.starDescription(9, pose: Self.one, locks: []), "star 10: not in this level")
        XCTAssertEqual(level.lensDescription(1, pose: Self.one, locks: []),
                       "lens 2: centre (1/2, 1/4), radius 1/8; star 2 at checkpoint 2")
        XCTAssertEqual(level.lensDescription(2, pose: Self.one, locks: []), "lens 3: not in this level")
        let twice = try Level(id: "twice", seed: 2, difficulty: 2, stars: Self.stars, lenses: Self.lenses, near: 16,
                              zooms: [4, 8], zoom: 8, start: (x: 0, y: 0, z: 0), turnable: [.x],
                              checkpoints: [[Pair(star: 0, lens: 0)], [Pair(star: 1, lens: 1)],
                                            [Pair(star: 0, lens: 0)]], budget: 3, tutorial: true)
        XCTAssertEqual(twice.lensDescription(0, pose: Self.one, locks: []),
                       "lens 1: centre (0, 0), radius 1/8; star 1 at checkpoints 1 and 3")
        XCTAssertEqual(twice.starDescription(0, pose: Self.one, locks: [Self.one]),
                       "star 1: designated, depth 500, at the centre (0, 0); lens 1 at checkpoints 1 and 3")
        let glaring = try Self.glaring()
        XCTAssertEqual(glaring.lensDescription(0, pose: Self.one, locks: []),
                       "lens 1: centre (0, 0), radius 1/8; star 1 at checkpoint 1; bright star 3 glares through it")
        XCTAssertEqual(glaring.starDescription(2, pose: Self.one, locks: []),
                       "star 3: bright, depth 500, upper-right quarter (1/100, 1/100); glares through lens 1")

        let won: StarlightSurveyorsReport = Sky.report(level, pose: Self.one, locks: [Self.one, Self.one])
        XCTAssertEqual(level.pairDescription(won.checkpoints[1].pairs[0]),
                       "checkpoint 2: star 2 inside lens 2, residual 0 of 1/64 allowed")
        let missed: StarlightSurveyorsReport = Sky.report(level, pose: level.start, locks: [level.start, level.start])
        XCTAssertEqual(level.pairDescription(missed.checkpoints[1].pairs[0]),
                       "checkpoint 2: star 2 outside lens 2, residual 5/16 of 1/64 allowed, error 19/64")
        let right: StarlightSurveyorsReport = Sky.report(level, pose: Self.one,
                                                         locks: [Self.one, Pose(x: 0, y: 0, z: 0, zoom: 10)])
        XCTAssertEqual(level.pairDescription(right.checkpoints[1].pairs[0]),
                       "checkpoint 2: star 2 projects 1/4 beyond the right edge")
        let flipped = Pose(x: 36, y: 0, z: 0, zoom: 4)
        let behind: StarlightSurveyorsReport = Sky.report(level, pose: flipped, locks: [flipped])
        XCTAssertEqual(level.pairDescription(behind.checkpoints[0].pairs[0]),
                       "checkpoint 1: star 1 depth −500, not beyond near depth 16")

        XCTAssertEqual(level.failureDescription(.depth(checkpoint: 0, star: 0, depth: -500, near: 16)),
                       "checkpoint 1: star 1 depth −500, not beyond near depth 16")
        XCTAssertEqual(level.failureDescription(.edge(checkpoint: 1, star: 2, edge: .right, overshoot: Fraction(1, 4))),
                       "checkpoint 2: star 3 projects 1/4 beyond the right edge")
        XCTAssertEqual(level.failureDescription(.aperture(checkpoint: 1, star: 1, lens: 1, residual: Fraction(5, 16),
                                                          allowed: Fraction(1, 64))),
                       "checkpoint 2: star 2 outside lens 2, residual 5/16 of 1/64 allowed")
        XCTAssertEqual(level.failureDescription(.glare(checkpoint: 0, star: 2, lens: 0, residual: Fraction(1, 5000),
                                                       allowed: Fraction(1, 64))),
                       "checkpoint 1: bright star 3 glares through lens 1, residual 1/5000 within 1/64")
        XCTAssertEqual(level.failureDescription(.unfinished(checkpoint: 2, locked: 2, total: 3)),
                       "checkpoint 3 not locked: 2 of 3 locked")
        XCTAssertEqual(level.progressDescription(pose: Pose(x: 6, y: -3, z: 0, zoom: 10), report: level.startReport,
                                                 actionsLeft: 2),
                       "gimbal x at 30°, gimbal y at −15°, zoom 2.5×; checkpoints locked 0 of 2; actions left 2 of 3")
        XCTAssertEqual(level.progressDescription(pose: Self.one, report: won, actionsLeft: 0),
                       "gimbal x at 0°, gimbal y at 0°, zoom 1×; checkpoints locked 2 of 2; actions left 0 of 3")

        var codes: [String] = []
        let errors: [StarlightSurveyorsError] = [.level("x"), .action("x"), .budget, .stage, .stale, .newerSchema(2),
                                                 .malformed("x")]
        for error in errors { codes.append(error.reasonCode) }
        XCTAssertEqual(codes, ["r02-g25.level", "r02-g25.action", "r02-g25.budget", "r02-g25.stage", "r02-g25.stale",
                               "r02-g25.newer-schema", "r02-g25.malformed"])
        var failureCodes: [String] = []
        let failures: [StarlightSurveyorsFailure] = [
            .depth(checkpoint: 0, star: 0, depth: 1, near: 2),
            .edge(checkpoint: 0, star: 0, edge: .top, overshoot: Fraction(1, 2)),
            .aperture(checkpoint: 0, star: 0, lens: 0, residual: Fraction(1, 2), allowed: Fraction(1, 4)),
            .glare(checkpoint: 0, star: 0, lens: 0, residual: Fraction(1, 8), allowed: Fraction(1, 4)),
            .unfinished(checkpoint: 0, locked: 0, total: 1),
        ]
        for failure in failures { failureCodes.append(failure.code) }
        XCTAssertEqual(failureCodes, ["viewport", "viewport", "aperture", "glare", "unfinished"])
        for failure in failures {
            let data: Data = try JSONEncoder().encode(failure)
            XCTAssertEqual(try JSONDecoder().decode(StarlightSurveyorsFailure.self, from: data), failure)
        }
    }
}

