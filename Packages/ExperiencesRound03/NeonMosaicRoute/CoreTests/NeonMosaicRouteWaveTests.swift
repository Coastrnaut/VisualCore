// NeonMosaicRouteWaveTests — feature R03-G12-01 T-R03G1201-009 (FR-R03G1201-004 … 007, 011; SC-R03G1201-004, 008;
// spec decisions 1 … 6, 8; research S4 … S6). The square ids, the waves, readouts and judgements against the
// independent evaluation of `MosaicFixtures` (its own neighbour order and its own (h + δ) mod 12), the named mosaics,
// the outcome counts over every arrangement, the prefix form (sound on every partial assignment, exact on every full
// one), the variables and domain, the swaps, the readout hash and the judgement digest.
//
// Predictions of the independent model (outside the repository, 2026-12-22), repeated here:
// - r03-g12-fx-small: of 720 arrangements 1 solves (0 5 10 / 1 8 3 / 6 11 4, route 0, 1, 2, 5, 4, 3, 6, 7, 8); the
//   others stall with 2 squares lit 600 times, 3 lit 96, 5 lit 12, 6 lit 6, 7 lit 4 and 8 lit 1; none forks. The
//   start reads stalled(at: 1, covered: 2) and allows 5 swaps: (2, 5), (3, 6), (5, 8), (6, 7), (7, 8).
// - r03-g12-cx-fork: forked:0:1,3 3 times, stalled:0,1 once, stalled:1,2 once, stalled:3,2 twice, stalled:5,4 3
//   times. r03-g12-cx-revisit: stalled:0,1 twice, stalled:1,2 once, stalled:2,2 once, stalled:3,3 twice. nm-triad:
//   2 of 560 solve and 124 fork.
// - Prefix form: fixture 55,987 prefixes, 55,934 refuted (54,030 by constraint 0); counterexample 2 63, 49 (29);
//   counterexample 3 40, 32 (24); none unsound.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

@Suite struct NeonMosaicRouteWaveTests {
    typealias Level = NeonMosaicRouteLevel
    typealias Wave = NeonMosaicRouteWave
    typealias F = MosaicFixtures
    typealias E = NeonMosaicRouteError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g12-fx-small solution. "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; a "RECORD" pin fails.
    static let pinnedSolutionReadout: String = "ff241fcc53bcca4f27d90d0a1658c87408e88cd8e421068dd9a1d9d58b9eaef9"

    /// The pinned judgement digest of r03-g12-fx-small (720 reachable arrangements). "RECORD" likewise.
    static let pinnedSmallDigest: String = "5d73c72334328e1832701b41db3dc39c28717efa9d9f5912ef571ab2be4d00a5"

    // MARK: Independent helpers

    /// The sorted distinct hues of the movable squares.
    static func plainDomain(_ level: Level) -> [Int] {
        var values: Set<Int> = []
        for square in F.plainMovable(level) { values.insert(level.hues[F.plainOpenIndex(level, square)]) }
        return values.sorted()
    }

    /// The movable hues, sorted (the multiset of the movable tiles).
    static func plainPool(_ level: Level) -> [Int] {
        var values: [Int] = []
        for square in F.plainMovable(level) { values.append(level.hues[F.plainOpenIndex(level, square)]) }
        return values.sorted()
    }

    /// Every vector of `length` entries in 0 ..< `size`, in lexicographic order (an odometer).
    static func vectors(length: Int, size: Int) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: length)
        while true {
            result.append(current)
            var position: Int = length - 1
            while position >= 0 && current[position] == size - 1 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] += 1
        }
    }

    /// Whether the full value vector `values` (domain indices) uses the movable multiset exactly and solves.
    static func plainSolves(_ level: Level, _ values: [Int]) -> Bool {
        let domain: [Int] = plainDomain(level)
        let movable: [Int] = F.plainMovable(level)
        var used: [Int] = []
        var hues: [Int] = level.hues
        for position in 0..<movable.count {
            used.append(domain[values[position]])
            hues[F.plainOpenIndex(level, movable[position])] = domain[values[position]]
        }
        guard used.sorted() == plainPool(level) else { return false }
        return F.plainJudge(level, hues) == "solved"
    }

    /// The readout text by the independent evaluation (the format of `readoutHash`).
    static func plainReadoutText(_ level: Level, _ hues: [Int]) -> String {
        let board: [Int?] = F.plainBoard(level, hues)
        let wave: (route: [Int], ending: String) = F.plainWave(level, hues)
        var parts: [String] = []
        for square in 0..<board.count {
            guard let value = board[square] else {
                parts.append("\(square):#")
                continue
            }
            var flags: String = ""
            if level.pinned.contains(square) { flags += "p" }
            if square == level.source { flags += "s" }
            var index: String = "-"
            if let position = wave.route.firstIndex(of: square) { index = String(position) }
            parts.append("\(square):\(value)\(flags):\(index)")
        }
        var route: [String] = []
        for square in wave.route { route.append(String(square)) }
        return "board \(level.rows)x\(level.columns) delta \(level.delta) source \(level.source)\nsquares "
            + parts.joined(separator: ";") + "\nroute " + route.joined(separator: ",") + "\nending " + wave.ending
            + "\n"
    }

    // MARK: Squares

    @Test func squareIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.ring(), try F.cross()]
        for level in levels {
            var ids: Set<String> = []
            for square in 0..<(level.rows * level.columns) {
                let id: String? = Wave.squareID(level, square: square)
                if level.walls.contains(square) {
                    #expect(id == nil, "\(level.id) wall \(square) has no id")
                    continue
                }
                let expected: String = "r\(square / level.columns)c\(square % level.columns)"
                #expect(id == expected, "\(level.id) square \(square)")
                #expect(Wave.square(level, id: expected) == square, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.hues.count, "\(level.id): one id per open square")
            #expect(Wave.squareID(level, square: -1) == nil && Wave.squareID(level, square: 36) == nil, "outside")
        }
        let small: Level = levels[0]
        #expect(Wave.square(small, id: "r0c0") == 0)
        #expect(Wave.square(small, id: "r2c2") == 8)
        #expect(Wave.square(small, id: "r1c2") == 5)
        let refused: [String] = ["r00c1", "r-1c0", "r+1c0", "R0C0", "r0c", "r9c9", "rc0", "r0c0 ", " r0c0", "r0c01",
                                 "r3c0", "r0c3", "x", "", "c0r0", "r0c0c0", "r1"]
        for text in refused { #expect(Wave.square(small, id: text) == nil, "\(text) is refused") }
        let ring: Level = levels[1]
        #expect(Wave.square(ring, id: "r1c1") == nil && Wave.square(ring, id: "r1c2") == nil, "walls have no id")
        #expect(Wave.square(ring, id: "r1c3") == 7)
    }

    // MARK: Waves and readouts

    @Test func everyArrangementOfTheSmallLevelsMatchesTheIndependentWave() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxFork(), try F.cxRevisit(), try F.triad(), try F.ring()]
        let expectedCounts: [Int] = [720, 10, 6, 560, 720]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let all: [[Int]] = F.plainArrangements(level)
            #expect(all.count == expectedCounts[position], "\(level.id) arrangements")
            var mismatches: Int = 0
            for hues in all {
                let arrangement: MosaicArrangement = MosaicArrangement(hues: hues)
                let wave: MosaicWave = Wave.wave(level, arrangement)
                let plain: (route: [Int], ending: String) = F.plainWave(level, hues)
                if wave.route != plain.route || wave.ending.canonicalText != plain.ending { mismatches += 1 }
                if Wave.physicalJudge(level, arrangement).canonicalText != F.plainJudge(level, hues) { mismatches += 1 }
                if Wave.judge(level, arrangement).canonicalText != F.plainVerdict(level, hues) { mismatches += 1 }
                let readout: MosaicReadout = Wave.readout(level, arrangement)
                if readout.wave != wave || readout.squares.count != level.rows * level.columns { mismatches += 1 }
                let board: [Int?] = F.plainBoard(level, hues)
                for square in 0..<board.count {
                    let item: MosaicSquareReadout = readout.squares[square]
                    var glyph: HueGlyph? = nil
                    if let value = board[square] { glyph = HueStep(value)?.glyph }
                    let isOpen: Bool = board[square] != nil
                    let expected: MosaicSquareReadout = MosaicSquareReadout(
                        square: square, isWall: !isOpen, hue: board[square], glyph: glyph,
                        isPinned: isOpen && level.pinned.contains(square), isSource: square == level.source,
                        routeIndex: plain.route.firstIndex(of: square))
                    if item != expected { mismatches += 1 }
                }
            }
            #expect(mismatches == 0, "\(level.id): waves, judgements and readouts equal the independent evaluation")
        }
    }

    @Test func readoutListsEverySquare() throws {
        let small: Level = try F.fxSmall()
        let start: MosaicReadout = Wave.readout(small, small.startArrangement)
        #expect(start.squares.count == 9)
        #expect(start.wave == MosaicWave(route: [0, 1], ending: .stalled))
        let source: MosaicSquareReadout = start.squares[0]
        #expect(source.hue == 0 && source.glyph == HueStep(0)?.glyph && source.isPinned && source.isSource)
        #expect(source.routeIndex == 0 && !source.isWall)
        let corner: MosaicSquareReadout = start.squares[2]
        #expect(corner.hue == 3 && corner.glyph == HueStep(3)?.glyph && !corner.isPinned && !corner.isSource)
        #expect(corner.routeIndex == nil)
        #expect(start.squares[1].routeIndex == 1 && start.squares[4].isPinned)
        let ring: Level = try F.ring()
        let walled: MosaicReadout = Wave.readout(ring, F.ringSolution)
        #expect(walled.squares.count == 12)
        let wall: MosaicSquareReadout = walled.squares[5]
        #expect(wall.isWall && wall.hue == nil && wall.glyph == nil && !wall.isPinned && wall.routeIndex == nil)
        #expect(walled.squares[4].routeIndex == 9 && walled.squares[4].hue == 9, "the ring ends on r1c0")
        #expect(walled.wave.ending == .complete)
    }

    // MARK: Judgements

    /// One named mosaic: a level, an arrangement and the expected judgement and route.
    struct Named {
        let label: String
        let level: Level
        let arrangement: MosaicArrangement
        let judgement: MosaicJudgement
        let route: [Int]
    }

    /// The fixed mosaics of the task (at least 8), with the independent model's verdicts.
    static func named() throws -> [Named] {
        let small: Level = try F.fxSmall()
        let fork: Level = try F.cxFork()
        let revisit: Level = try F.cxRevisit()
        let triad: Level = try F.triad()
        let ring: Level = try F.ring()
        var result: [Named] = []
        result.append(Named(label: "the fixture's solution", level: small, arrangement: F.fxSolution,
                            judgement: .solved, route: F.fxSolutionRoute))
        result.append(Named(label: "the fixture's start", level: small, arrangement: small.startArrangement,
                            judgement: .stalled(at: 1, covered: 2), route: [0, 1]))
        result.append(Named(label: "a fork at the source (counterexample 2)", level: fork,
                            arrangement: fork.startArrangement, judgement: .forked(at: 0, squares: [1, 3]),
                            route: [0]))
        result.append(Named(label: "a fork after four steps", level: triad, arrangement: F.triadLateFork,
                            judgement: .forked(at: 4, squares: [7, 3]), route: [0, 1, 2, 5, 4]))
        result.append(Named(label: "a stall on a lit square (counterexample 3)", level: revisit,
                            arrangement: revisit.startArrangement, judgement: .stalled(at: 3, covered: 3),
                            route: [0, 1, 3]))
        result.append(Named(label: "a full route that forks earlier", level: triad, arrangement: F.triadEarlyFork,
                            judgement: .forked(at: 1, squares: [2, 4]), route: [0, 1]))
        result.append(Named(label: "solved around the walls", level: ring, arrangement: F.ringSolution,
                            judgement: .solved, route: F.ringSolutionRoute))
        result.append(Named(label: "the ring's start", level: ring, arrangement: ring.startArrangement,
                            judgement: .stalled(at: 1, covered: 2), route: [0, 1]))
        result.append(Named(label: "a stalled solution one swap away", level: small,
                            arrangement: MosaicArrangement(hues: [0, 5, 3, 1, 8, 10, 6, 11, 4]),
                            judgement: .stalled(at: 1, covered: 2), route: [0, 1]))
        return result
    }

    @Test func namedMosaicsMatchTheIndependentEvaluation() throws {
        let mosaics: [Named] = try Self.named()
        #expect(mosaics.count >= 8)
        for mosaic in mosaics {
            let judgement: MosaicJudgement = Wave.judge(mosaic.level, mosaic.arrangement)
            #expect(judgement == mosaic.judgement, "\(mosaic.label): \(judgement.canonicalText)")
            #expect(judgement.canonicalText == F.plainJudge(mosaic.level, mosaic.arrangement.hues), "\(mosaic.label)")
            #expect(Wave.physicalJudge(mosaic.level, mosaic.arrangement) == judgement, "\(mosaic.label) unflagged")
            #expect(Wave.wave(mosaic.level, mosaic.arrangement).route == mosaic.route, "\(mosaic.label) route")
        }
        let triad: Level = try F.triad()
        let late: MosaicWave = Wave.wave(triad, F.triadLateFork)
        #expect(late.ending == .forked(candidates: [7, 3]), "candidates in CellGrid order: south before west")
        #expect(late.ending.canonicalText == "forked:7,3")
        let parity: Level = try F.cxParity()
        #expect(Wave.judge(parity, parity.startArrangement) == .impossible, "impossible before the wave is read")
        #expect(Wave.physicalJudge(parity, parity.startArrangement) == .stalled(at: 0, covered: 2),
                "the wave alone lights r0c1 and r0c0")
        var unflagged: Int = 0
        for hues in F.plainArrangements(parity) {
            let arrangement: MosaicArrangement = MosaicArrangement(hues: hues)
            #expect(Wave.judge(parity, arrangement) == .impossible)
            if Wave.physicalJudge(parity, arrangement) == .solved { unflagged += 1 }
        }
        #expect(unflagged == 0, "no arrangement of counterexample 1 solves")
        #expect(MosaicJudgement.solved.canonicalText == "solved")
        #expect(MosaicJudgement.impossible.canonicalText == "impossible")
        #expect(MosaicJudgement.forked(at: 0, squares: [1, 3]).canonicalText == "forked:0:1,3")
        #expect(MosaicJudgement.stalled(at: 3, covered: 3).canonicalText == "stalled:3,3")
        #expect(MosaicWaveEnding.complete.canonicalText == "complete")
        #expect(MosaicWaveEnding.stalled.canonicalText == "stalled")
    }

    @Test func outcomeCountsOverEveryArrangement() throws {
        let small: Level = try F.fxSmall()
        var covered: [Int: Int] = [:]
        var solved: Int = 0
        var forked: Int = 0
        for hues in F.plainArrangements(small) {
            switch Wave.judge(small, MosaicArrangement(hues: hues)) {
            case .solved: solved += 1
            case .forked: forked += 1
            case let .stalled(_, count): covered[count, default: 0] += 1
            case .impossible: forked += 100
            }
        }
        #expect(solved == 1 && forked == 0)
        let expectedLit: [Int] = [2, 3, 5, 6, 7, 8]
        let expectedTimes: [Int] = [600, 96, 12, 6, 4, 1]
        for index in 0..<expectedLit.count {
            #expect(covered[expectedLit[index]] == expectedTimes[index], "\(expectedLit[index]) lit")
        }
        #expect(covered.count == expectedLit.count)
        let fork: Level = try F.cxFork()
        var forkTexts: [String: Int] = [:]
        for hues in F.plainArrangements(fork) {
            forkTexts[Wave.judge(fork, MosaicArrangement(hues: hues)).canonicalText, default: 0] += 1
        }
        let forkKeys: [String] = ["forked:0:1,3", "stalled:0,1", "stalled:1,2", "stalled:3,2", "stalled:5,4"]
        let forkTimes: [Int] = [3, 1, 1, 2, 3]
        for index in 0..<forkKeys.count {
            #expect(forkTexts[forkKeys[index]] == forkTimes[index], "\(forkKeys[index])")
        }
        let revisit: Level = try F.cxRevisit()
        var revisitTexts: [String: Int] = [:]
        for hues in F.plainArrangements(revisit) {
            revisitTexts[Wave.judge(revisit, MosaicArrangement(hues: hues)).canonicalText, default: 0] += 1
        }
        let revisitKeys: [String] = ["stalled:0,1", "stalled:1,2", "stalled:2,2", "stalled:3,3"]
        let revisitTimes: [Int] = [2, 1, 1, 2]
        for index in 0..<revisitKeys.count {
            #expect(revisitTexts[revisitKeys[index]] == revisitTimes[index], "\(revisitKeys[index])")
        }
        let triad: Level = try F.triad()
        var triadSolved: Int = 0
        var triadForked: Int = 0
        for hues in F.plainArrangements(triad) {
            switch Wave.judge(triad, MosaicArrangement(hues: hues)) {
            case .solved: triadSolved += 1
            case .forked: triadForked += 1
            default: break
            }
        }
        #expect(triadSolved == 2 && triadForked == 124, "nm-triad: 2 solve, 124 fork")
    }

    @Test func shortOrOddArrangementsNeverTrap() throws {
        let small: Level = try F.fxSmall()
        let empty: MosaicArrangement = MosaicArrangement(hues: [])
        #expect(Wave.judge(small, empty) == .stalled(at: 1, covered: 2), "missing entries read the start hues")
        #expect(Wave.hue(small, empty, square: 8) == 11)
        #expect(Wave.swaps(small, empty).isEmpty, "no swap on a short arrangement")
        let wrapped: MosaicArrangement = MosaicArrangement(hues: [12, 5, 3, 1, 8, 4, 10, 6, 11])
        #expect(Wave.judge(small, wrapped) == .stalled(at: 1, covered: 2), "12 steps as 0: on to r0c1 (5)")
        let odd: MosaicArrangement = MosaicArrangement(hues: [0, 17, 3, 1, 8, 4, 10, 6, 11])
        #expect(Wave.judge(small, odd) == .stalled(at: 0, covered: 1), "17 is not the hue 5 the wave needs")
        let shown: MosaicReadout = Wave.readout(small, odd)
        #expect(shown.squares[1].hue == 17 && shown.squares[1].glyph == nil, "no glyph outside 0 … 11")
        let ring: Level = try F.ring()
        #expect(Wave.hue(ring, ring.startArrangement, square: 5) == nil, "a wall has no hue")
        #expect(Wave.hue(ring, ring.startArrangement, square: 7) == 3, "r1c3 holds open entry 5")
        #expect(Wave.hue(ring, ring.startArrangement, square: 12) == nil && Wave.hue(ring, empty, square: -1) == nil)
    }

    // MARK: Prefix form

    @Test func variablesAndDomain() throws {
        let small: Level = try F.fxSmall()
        #expect(Wave.constraintCount(small) == 2)
        #expect(Wave.variables(small) == [2, 3, 5, 6, 7, 8])
        #expect(Wave.domain(small) == [1, 3, 4, 6, 10, 11])
        let fork: Level = try F.cxFork()
        #expect(Wave.variables(fork) == [1, 2, 3, 4, 5] && Wave.domain(fork) == [0, 6])
        let revisit: Level = try F.cxRevisit()
        #expect(Wave.variables(revisit) == [1, 2, 3] && Wave.domain(revisit) == [4, 5, 8])
        let ring: Level = try F.ring()
        #expect(Wave.variables(ring) == [2, 3, 7, 8, 9, 10] && Wave.domain(ring) == [2, 3, 4, 6, 7, 8])
        for level in try F.fixtures() {
            #expect(Wave.variables(level) == F.plainMovable(level), "\(level.id) variables")
            #expect(Wave.domain(level) == Self.plainDomain(level), "\(level.id) domain")
        }
        #expect(Wave.arrangement(small, values: [4, 0, 1, 3, 5, 2]) == F.fxSolution, "the solution's indices")
        #expect(Wave.arrangement(small, values: [1, 0, 2, 4, 3, 5]) == small.startArrangement, "the start's indices")
        #expect(Wave.arrangement(small, values: [4, 0, 1, 3, 5]) == nil, "one entry short")
        #expect(Wave.arrangement(small, values: [4, 0, 1, 3, 5, 2, 0]) == nil, "one entry long")
        #expect(Wave.arrangement(small, values: [4, 0, 1, 3, 5, 6]) == nil, "outside the domain")
        #expect(Wave.arrangement(small, values: [4, 0, 1, 3, 5, -1]) == nil, "negative")
        #expect(Wave.arrangement(small, values: [0, 0, 0, 0, 0, 0]) == nil, "not the movable tiles")
    }

    @Test func prefixFormIsSoundAndExact() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxFork(), try F.cxRevisit()]
        let expectedPrefixes: [Int] = [55_987, 63, 40]
        let expectedRefuted: [Int] = [55_934, 49, 32]
        let expectedByMultiset: [Int] = [54_030, 29, 24]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let length: Int = Wave.variables(level).count
            let size: Int = Wave.domain(level).count
            var solvingPrefixes: Set<[Int]> = []
            var solutions: Int = 0
            for values in Self.vectors(length: length, size: size) where Self.plainSolves(level, values) {
                solutions += 1
                for cut in 0...length { solvingPrefixes.insert(Array(values[0..<cut])) }
            }
            var prefixes: Int = 0
            var refuted: Int = 0
            var byMultiset: Int = 0
            var unsound: Int = 0
            var inexact: Int = 0
            var disordered: Int = 0
            for cut in 0...length {
                for prefix in Self.vectors(length: cut, size: size) {
                    prefixes += 1
                    let first: Int? = Wave.firstViolation(level, prefix: prefix)
                    let zero: Bool = Wave.violates(level, prefix: prefix, constraint: 0)
                    let one: Bool = Wave.violates(level, prefix: prefix, constraint: 1)
                    let lowest: Int? = zero ? 0 : (one ? 1 : nil)
                    if first != lowest { disordered += 1 }
                    if first == 0 { byMultiset += 1 }
                    guard first != nil else {
                        if cut == length && !solvingPrefixes.contains(prefix) { inexact += 1 }
                        continue
                    }
                    refuted += 1
                    if solvingPrefixes.contains(prefix) { unsound += 1 }
                }
            }
            #expect(solutions == (position == 0 ? 1 : 0), "\(level.id) solutions")
            #expect(unsound == 0, "\(level.id): no refuted prefix completes into a solution (sound)")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it does not solve")
            #expect(disordered == 0, "\(level.id): the first violation is the lowest violated constraint")
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
            #expect(refuted == expectedRefuted[position], "\(level.id) refuted prefixes")
            #expect(byMultiset == expectedByMultiset[position], "\(level.id) refuted by the multiset bound")
        }
    }

    @Test func prefixFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Wave.firstViolation(small, prefix: []) == nil, "the empty prefix of the fixture can still solve")
        #expect(Wave.firstViolation(small, prefix: [4, 0, 1, 3, 5, 2]) == nil, "the solution violates nothing")
        #expect(Wave.firstViolation(small, prefix: [1, 0, 2, 4, 3, 5]) == 1, "the start stalls")
        #expect(Wave.firstViolation(small, prefix: [0, 0]) == 0, "hue 1 twice: one tile holds it")
        #expect(Wave.violates(small, prefix: [0, 0], constraint: 1), "its wave also stalls at r0c1")
        #expect(Wave.firstViolation(small, prefix: [1]) == nil, "r1c0 undecided: the wave stops judging at the source")
        #expect(Wave.firstViolation(small, prefix: [4, 0]) == nil, "r0c2 holds 10: the wave waits on r1c2")
        #expect(Wave.firstViolation(small, prefix: [1, 0]) == 1, "r0c2 holds 3: decided neighbours, no hue 10")
        #expect(Wave.firstViolation(small, prefix: [9, 0]) == nil, "an entry outside the domain is undecided")
        #expect(Wave.firstViolation(small, prefix: [-1, 0]) == nil, "a negative entry is undecided")
        #expect(Wave.firstViolation(small, prefix: [4, 0, 1, 3, 5, 2, 7]) == nil, "entries past the variables")
        #expect(Wave.violates(small, prefix: [0, 0], constraint: 2) == false, "no constraint 2")
        #expect(Wave.violates(small, prefix: [0, 0], constraint: -1) == false, "no constraint −1")
        let fork: Level = try F.cxFork()
        #expect(Wave.firstViolation(fork, prefix: []) == nil, "both neighbours of the source undecided")
        #expect(Wave.firstViolation(fork, prefix: [1, 0, 1]) == 1, "r0c1 and r1c0 hold 6: a fork at the source")
        #expect(Wave.firstViolation(fork, prefix: [1, 0, 1, 0, 1]) == 1, "the start forks")
        #expect(Wave.firstViolation(fork, prefix: [0, 0, 0]) == 0, "hue 0 three times: two tiles hold it")
        let revisit: Level = try F.cxRevisit()
        #expect(Wave.firstViolation(revisit, prefix: [0, 1, 2]) == 1, "counterexample 3 stalls on the lit source")
        let parity: Level = try F.cxParity()
        #expect(Wave.firstViolation(parity, prefix: []) == nil, "the certified flag is not a constraint")
    }

    // MARK: Swaps

    @Test func swapsFollowThePairOrderAndRefuseEveryOtherPair() throws {
        let small: Level = try F.fxSmall()
        let start: [CellPair] = Wave.swaps(small, small.startArrangement)
        let expected: [CellPair] = [CellPair(first: 2, second: 5), CellPair(first: 3, second: 6),
                                    CellPair(first: 5, second: 8), CellPair(first: 6, second: 7),
                                    CellPair(first: 7, second: 8)]
        #expect(start == expected, "5 swaps at the fixture's start, in CellGrid.pairs order")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            var plain: [CellPair] = []
            for (first, second) in F.plainSwaps(level, level.hues) {
                plain.append(CellPair(first: first, second: second))
            }
            #expect(Wave.swaps(level, level.startArrangement) == plain, "\(level.id) swaps")
            #expect(plain.count == F.startSwapCounts[index], "\(level.id) swap count")
        }
        let moved: MosaicArrangement? = Wave.swapped(small, small.startArrangement, CellPair(first: 2, second: 5))
        #expect(moved == MosaicArrangement(hues: [0, 5, 4, 1, 8, 3, 10, 6, 11]), "r0c2 and r1c2 exchange 3 and 4")
        var walk: MosaicArrangement = small.startArrangement
        for pair in F.fxWitness {
            guard let next = Wave.swapped(small, walk, pair) else {
                Issue.record("witness swap \(pair) refused")
                return
            }
            walk = next
        }
        #expect(walk == F.fxSolution, "the 4-swap witness reaches the solution")
        let refused: [CellPair] = [CellPair(first: 5, second: 2), CellPair(first: 0, second: 3),
                                   CellPair(first: 1, second: 2), CellPair(first: 4, second: 5),
                                   CellPair(first: 2, second: 3), CellPair(first: 2, second: 8),
                                   CellPair(first: 6, second: 8), CellPair(first: 5, second: 5),
                                   CellPair(first: 8, second: 9), CellPair(first: -1, second: 0),
                                   CellPair(first: 3, second: 7)]
        for pair in refused {
            #expect(Wave.swapped(small, small.startArrangement, pair) == nil, "\(pair) is refused")
        }
        let ring: Level = try F.ring()
        #expect(Wave.swapped(ring, ring.startArrangement, CellPair(first: 2, second: 6)) == nil, "a wall")
        #expect(Wave.swapped(ring, ring.startArrangement, CellPair(first: 5, second: 9)) == nil, "a wall")
        #expect(Wave.swapped(ring, ring.startArrangement, CellPair(first: 3, second: 7)) != nil, "around the walls")
        let triad: Level = try F.triad()
        #expect(Wave.swapped(triad, triad.startArrangement, CellPair(first: 3, second: 6)) == nil, "equal hues 0, 0")
        #expect(Wave.swapped(triad, triad.startArrangement, CellPair(first: 3, second: 4)) != nil, "hues 0 and 4")
        let short: MosaicArrangement = MosaicArrangement(hues: [0, 5, 3])
        #expect(Wave.swapped(small, short, CellPair(first: 2, second: 5)) == nil, "a short arrangement")
    }

    // MARK: Hashes

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let text: String = Self.plainReadoutText(small, F.fxSolution.hues)
        #expect(text == "board 3x3 delta 5 source 0\nsquares 0:0ps:0;1:5p:1;2:10:2;3:1:5;4:8p:4;5:3:3;6:6:6;"
                + "7:11:7;8:4:8\nroute 0,1,2,5,4,3,6,7,8\nending complete\n")
        let hash: String = Wave.readoutHash(small, F.fxSolution)
        #expect(hash == StableHash.sha256Hex(Array(text.utf8)), "the hash of the independent text")
        #expect(hash.count == 64)
        let startText: String = Self.plainReadoutText(small, small.hues)
        #expect(startText.hasSuffix("\nroute 0,1\nending stalled\n"))
        #expect(Wave.readoutHash(small, small.startArrangement) == StableHash.sha256Hex(Array(startText.utf8)))
        let fork: Level = try F.cxFork()
        let forkText: String = Self.plainReadoutText(fork, fork.hues)
        #expect(forkText.hasSuffix("\nroute 0\nending forked:1,3\n"))
        #expect(Wave.readoutHash(fork, fork.startArrangement) == StableHash.sha256Hex(Array(forkText.utf8)))
        let ring: Level = try F.ring()
        let ringText: String = Self.plainReadoutText(ring, ring.hues)
        #expect(ringText.contains(";5:#;6:#;"), "walls in the readout text")
        #expect(Wave.readoutHash(ring, ring.startArrangement) == StableHash.sha256Hex(Array(ringText.utf8)))
        F.checkPin("readout r03-g12-fx-small solution", hash, Self.pinnedSolutionReadout)
    }

    /// The independent digest text: one line per reachable arrangement, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, boards: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for hues in reached {
            var parts: [String] = []
            for value in hues { parts.append(String(value)) }
            text += parts.joined(separator: ",") + " " + F.plainVerdict(level, hues) + "\n"
        }
        return (text, reached.count)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableArrangement() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, boards: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.boards == 720, "720 reachable arrangements")
        let text: String = walk?.text ?? ""
        #expect(text.hasPrefix("0,5,3,1,8,4,10,6,11 stalled:1,2\n0,5,4,1,8,3,10,6,11 stalled:1,2\n"
                               + "0,5,3,10,8,4,1,6,11 stalled:1,2\n"), "the first three lines")
        #expect(text.contains("0,5,10,1,8,3,6,11,4 solved\n"), "the solution is reached")
        let digest: String? = Wave.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Wave.judgementDigest(small) == digest, "repeatable")
        F.checkPin("digest r03-g12-fx-small", digest ?? "nil", Self.pinnedSmallDigest)
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let plain: (text: String, boards: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.boards == F.reachableCounts[index], "\(level.id) reachable arrangements")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Wave.judgementDigest(level) == expected, "\(level.id) digest")
        }
        let parity: Level = try F.cxParity()
        #expect(parity.arrangementCount == 5_040 && Wave.judgementDigest(parity) == nil, "nil above 4,096")
    }

    // MARK: Descriptions

    @Test func descriptionsNameEverySquare() throws {
        let small: Level = try F.fxSmall()
        let start: MosaicArrangement = small.startArrangement
        #expect(Wave.describe(small, start, square: 0) == "r0c0: hue 0 (circle, one mark), source, pinned, lit 1 of 9")
        #expect(Wave.describe(small, start, square: 1) == "r0c1: hue 5 (triangle, three marks), pinned, lit 2 of 9")
        #expect(Wave.describe(small, start, square: 2) == "r0c2: hue 3 (triangle, one mark), movable, unlit")
        #expect(Wave.describe(small, F.fxSolution, square: 8)
                == "r2c2: hue 4 (triangle, two marks), movable, lit 9 of 9")
        #expect(Wave.describe(small, start, square: 9) == "" && Wave.describe(small, start, square: -1) == "")
        let ring: Level = try F.ring()
        #expect(Wave.describe(ring, ring.startArrangement, square: 5) == "r1c1: wall")
        for level in try F.fixtures() {
            for square in 0..<(level.rows * level.columns) {
                let text: String = Wave.describe(level, level.startArrangement, square: square)
                #expect(!text.isEmpty, "\(level.id) square \(square) is described")
                if let id = Wave.squareID(level, square: square) { #expect(text.hasPrefix(id + ": hue ")) }
            }
        }
    }
}
