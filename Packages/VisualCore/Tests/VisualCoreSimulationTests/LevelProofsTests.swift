// LevelProofsTests — R03-F07 T-R03F07-005, T-R03F07-007 (SC-R03F07-003, 004, 005, 007; clarifications Q3–Q5).
// Alterations: every level of a small catalog is broken by dropLast, replaceFirst and a start alteration; a dead rule
// flag survives its removal (notBroken), a live one does not; dropLast does not apply to a 1-move solution; too few
// applicable alterations are a weakness. Progression: a valid sequence passes and band order, band means, band counts,
// flatness and the neighbour rule are each refused. Variety: 5 bands × 4 levels with 6 palettes and 2 ranges keep the
// palette rule, repeat their hashes and match ParameterHash; 2 palettes give a band minimum of 2; bad specs refused.
import Testing
import VisualCoreParameters
@testable import VisualCoreSimulation

/// A walk along a line from a start position to `goal` in steps of 1 or 2; positions above the goal and the optional
/// `wall` position cannot be entered.
struct ProofsLineWalkRules: PuzzleRules {
    let rulesID: String = "proofs-line-walk"
    /// The solved position.
    let goal: Int
    /// A position that cannot be entered, or nil.
    let wall: Int?

    func moves(in state: Int) -> [Int] {
        var legal: [Int] = []
        for step in [1, 2] where apply(step, to: state) != nil {
            legal.append(step)
        }
        return legal
    }

    func apply(_ move: Int, to state: Int) -> Int? {
        guard move == 1 || move == 2 else { return nil }
        let next: Int = state + move
        guard next <= goal, next != wall else { return nil }
        return next
    }

    func isSolved(_ state: Int) -> Bool { state == goal }
}

/// The start moved one position forward, rules unchanged.
private let proofsShiftStart: LevelAlteration<ProofsLineWalkRules> = LevelAlteration(name: "shiftStart") {
    (level: PuzzleLevel<ProofsLineWalkRules>, rules: ProofsLineWalkRules) in
    guard let altered = try? PuzzleLevel<ProofsLineWalkRules>(rulesID: level.rulesID, start: level.start + 1,
                                                              solution: level.solution, uniqueness: level.uniqueness,
                                                              budget: level.budget, seed: level.seed) else {
        return nil
    }
    return (altered, rules)
}

/// The wall removed from the rules, level unchanged; nil when the rules have no wall.
private let proofsRemoveConstraint: LevelAlteration<ProofsLineWalkRules> = LevelAlteration(name: "removeConstraint") {
    (level: PuzzleLevel<ProofsLineWalkRules>, rules: ProofsLineWalkRules) in
    guard rules.wall != nil else { return nil }
    return (level, ProofsLineWalkRules(goal: rules.goal, wall: nil))
}

@Suite("LevelProofs")
struct LevelProofsTests {
    let budget: FairnessBudget
    let openRules: ProofsLineWalkRules = ProofsLineWalkRules(goal: 7, wall: nil)

    init() throws {
        budget = try FairnessBudget(maxLength: 8)
    }

    /// A level of the line walk with the given start, solution and seed.
    func level(start: Int, solution: [Int], seed: UInt64) throws -> PuzzleLevel<ProofsLineWalkRules> {
        try PuzzleLevel<ProofsLineWalkRules>(rulesID: "proofs-line-walk", start: start, solution: solution,
                                             budget: budget, seed: seed)
    }

    /// A manifest of 3 bands of 2 levels each.
    func manifest() throws -> LevelManifest {
        var bands: [LevelBand] = []
        for name in ["easy", "middle", "hard"] {
            bands.append(try LevelBand(name: name, count: 2, budget: budget))
        }
        return try LevelManifest(id: "proofs-progression", seed: 31_007, bands: bands)
    }

    // MARK: Alterations (T-R03F07-005)

    @Test("every level is broken by dropLast, replaceFirst and a start alteration")
    func everyLevelBroken() throws {
        let starts: [Int] = [0, 1, 2, 3]
        let solutions: [[Int]] = [[2, 2, 2, 1], [2, 2, 2], [2, 2, 1], [2, 2]]
        let alterations: [LevelAlteration<ProofsLineWalkRules>] = [.dropLast, .replaceFirst, proofsShiftStart]
        for i in 0..<starts.count {
            let candidate = try level(start: starts[i], solution: solutions[i], seed: 70_001 + UInt64(i))
            #expect(PuzzleValidator.certify(candidate, rules: openRules).isValid)
            let outcomes: [AlterationOutcome] = AlterationProof.outcomes(candidate, rules: openRules,
                                                                          alterations: alterations)
            #expect(outcomes == [AlterationOutcome(name: "dropLast", result: .broken),
                                 AlterationOutcome(name: "replaceFirst", result: .broken),
                                 AlterationOutcome(name: "shiftStart", result: .broken)])
            #expect(AlterationProof.weaknesses(outcomes).isEmpty)
        }
    }

    @Test("a dead rule flag is reported by removeConstraint as notBroken, a live one as broken")
    func deadFlagNotBroken() throws {
        let alterations: [LevelAlteration<ProofsLineWalkRules>] = [.dropLast, .replaceFirst, proofsShiftStart,
                                                                   proofsRemoveConstraint]
        // A wall above the goal can never be entered, so removing it changes nothing.
        let deadRules: ProofsLineWalkRules = ProofsLineWalkRules(goal: 7, wall: 12)
        let dead = try level(start: 0, solution: [2, 2, 2, 1], seed: 70_011)
        #expect(PuzzleValidator.certify(dead, rules: deadRules).isValid)
        let deadOutcomes: [AlterationOutcome] = AlterationProof.outcomes(dead, rules: deadRules,
                                                                          alterations: alterations)
        #expect(deadOutcomes[3] == AlterationOutcome(name: "removeConstraint", result: .notBroken))
        #expect(AlterationProof.weaknesses(deadOutcomes) == ["removeConstraint"])

        // A wall at 2 on the way to 6 makes the shortest solution 4 moves instead of 3.
        let liveRules: ProofsLineWalkRules = ProofsLineWalkRules(goal: 6, wall: 2)
        let live = try level(start: 0, solution: [1, 2, 2, 1], seed: 70_012)
        #expect(PuzzleValidator.certify(live, rules: liveRules).shortest == 4)
        let liveOutcomes: [AlterationOutcome] = AlterationProof.outcomes(live, rules: liveRules,
                                                                          alterations: [proofsRemoveConstraint])
        #expect(liveOutcomes == [AlterationOutcome(name: "removeConstraint", result: .broken)])
    }

    @Test("dropLast does not apply to a 1-move solution, and too few applicable alterations are a weakness")
    func oneMoveSolution() throws {
        let single = try level(start: 5, solution: [2], seed: 70_021)
        #expect(PuzzleValidator.certify(single, rules: openRules).isValid)
        let outcomes: [AlterationOutcome] = AlterationProof.outcomes(single, rules: openRules,
                                                                      alterations: [.dropLast, .replaceFirst])
        #expect(outcomes == [AlterationOutcome(name: "dropLast", result: .notApplicable),
                             AlterationOutcome(name: "replaceFirst", result: .broken)])
        #expect(AlterationProof.weaknesses(outcomes) == ["applicable<3"])
        #expect(AlterationProof.minimumApplicable == 3)
    }

    @Test("replaceFirst does not apply when the start offers no other legal move")
    func replaceFirstWithoutAlternative() throws {
        // From 6 towards 7 only a step of 1 is legal.
        let forced = try level(start: 6, solution: [1], seed: 70_031)
        let outcomes: [AlterationOutcome] = AlterationProof.outcomes(forced, rules: openRules,
                                                                      alterations: [.replaceFirst])
        #expect(outcomes == [AlterationOutcome(name: "replaceFirst", result: .notApplicable)])
    }

    // MARK: Progression (T-R03F07-005)

    @Test("a valid sequence passes with its band sums and counts")
    func progressionValid() throws {
        let report: ProgressionReport = ProgressionProof.check(bands: [0, 0, 1, 1, 2, 2], shortest: [2, 3, 3, 4, 5, 6],
                                                               manifest: try manifest())
        #expect(report.isValid)
        #expect(report.issues.isEmpty)
        #expect(report.bandSums == [5, 7, 11])
        #expect(report.bandCounts == [2, 2, 2])
    }

    @Test("a band whose mean falls below the previous band's is refused (.bandBelow)")
    func progressionBandBelow() throws {
        let report: ProgressionReport = ProgressionProof.check(bands: [0, 0, 1, 1, 2, 2], shortest: [4, 4, 3, 3, 5, 5],
                                                               manifest: try manifest())
        #expect(report.issues == [.bandBelow(band: 1)])
        #expect(!report.isValid)
    }

    @Test("a jump above the neighbour rule is refused (.neighbour)")
    func progressionNeighbour() throws {
        let report: ProgressionReport = ProgressionProof.check(bands: [0, 0, 1, 1, 2, 2], shortest: [1, 1, 1, 5, 5, 5],
                                                               manifest: try manifest())
        #expect(report.issues == [.neighbour(index: 3, isDrop: false)])
    }

    @Test("a missing level is refused (.bandCount)")
    func progressionBandCount() throws {
        let report: ProgressionReport = ProgressionProof.check(bands: [0, 0, 1, 2, 2], shortest: [2, 3, 4, 5, 6],
                                                               manifest: try manifest())
        #expect(report.issues == [.bandCount(band: 1, expected: 2, actual: 1)])
        #expect(report.bandCounts == [2, 1, 2])
    }

    @Test("a last band no harder than the first is refused (.flat)")
    func progressionFlat() throws {
        let report: ProgressionReport = ProgressionProof.check(bands: [0, 0, 1, 1, 2, 2], shortest: [3, 3, 3, 3, 3, 3],
                                                               manifest: try manifest())
        #expect(report.issues == [.flat])
    }

    @Test("a level whose band is below the previous level's is refused (.bandOrder)")
    func progressionBandOrder() throws {
        let report: ProgressionReport = ProgressionProof.check(bands: [0, 1, 0, 1, 2, 2], shortest: [2, 3, 3, 4, 5, 6],
                                                               manifest: try manifest())
        #expect(report.issues == [.bandOrder(index: 2)])
    }

    @Test("band means are compared exactly as integer cross products")
    func progressionExactMeans() throws {
        // Means 7/3 and 7/3 are equal: not below, but flat; 7/3 < 8/3 is rising and valid.
        var bands: [LevelBand] = []
        bands.append(try LevelBand(name: "first", count: 3, budget: budget))
        bands.append(try LevelBand(name: "second", count: 3, budget: budget))
        let sameMeans: LevelManifest = try LevelManifest(id: "proofs-means", seed: 31_008, bands: bands)
        let equal: ProgressionReport = ProgressionProof.check(bands: [0, 0, 0, 1, 1, 1], shortest: [2, 2, 3, 2, 2, 3],
                                                              manifest: sameMeans)
        #expect(equal.issues == [.flat])
        let rising: ProgressionReport = ProgressionProof.check(bands: [0, 0, 0, 1, 1, 1], shortest: [2, 2, 3, 2, 3, 3],
                                                               manifest: sameMeans)
        #expect(rising.isValid)
    }

    // MARK: Variety (T-R03F07-007)

    /// Twenty level seeds derived from one fixed seed.
    func varietySeeds() -> [UInt64] {
        var seeds: [UInt64] = []
        for i in 0..<20 {
            seeds.append(SeedDerivation.derive(90_017, index: UInt64(i)))
        }
        return seeds
    }

    /// Five bands of four levels.
    func varietyBands() -> [Int] {
        var bands: [Int] = []
        for i in 0..<20 {
            bands.append(i / 4)
        }
        return bands
    }

    /// A specification with the given palette count and two ranges.
    func varietySpec(palettes: Int) throws -> VarietySpec {
        var ids: [String] = []
        for p in 0..<palettes {
            ids.append("palette-\(p)")
        }
        let ranges: [VarietyRange] = [try VarietyRange(name: "hue", lower: 0, upper: 1),
                                      try VarietyRange(name: "glow", lower: 0.25, upper: 2)]
        return try VarietySpec(scope: "proofs-variety", palettes: ids, ranges: ranges)
    }

    @Test("5 bands × 4 levels with 6 palettes keep the palette rule and repeat their hashes")
    func varietySixPalettes() throws {
        let spec: VarietySpec = try varietySpec(palettes: 6)
        let seeds: [UInt64] = varietySeeds()
        let bands: [Int] = varietyBands()
        let varieties: [LevelVariety] = LevelVarietyPlanner.plan(spec, seeds: seeds, bands: bands)
        #expect(varieties.count == 20)
        #expect(LevelVarietyPlanner.issues(varieties, spec: spec, bands: bands).isEmpty)

        var adjacentEqual: Int = 0
        var outOfRange: Int = 0
        var palettesByBand: [Int: Set<Int>] = [:]
        for i in 0..<varieties.count {
            let variety: LevelVariety = varieties[i]
            for range in spec.ranges {
                let value: Double = variety.values[range.name] ?? -1
                if value < range.lower || value > range.upper { outOfRange += 1 }
            }
            if i > 0, varieties[i - 1].paletteIndex == variety.paletteIndex { adjacentEqual += 1 }
            palettesByBand[bands[i], default: []].insert(variety.paletteIndex)
            #expect(spec.palettes[variety.paletteIndex] == variety.paletteID)
            #expect(variety.hash == ParameterHash.of(scope: "proofs-variety", seed: seeds[i],
                                                     paletteID: variety.paletteID, values: variety.values))
        }
        #expect(outOfRange == 0)
        #expect(adjacentEqual == 0)
        for band in 0..<5 {
            #expect((palettesByBand[band]?.count ?? 0) >= 3)
        }

        let again: [LevelVariety] = LevelVarietyPlanner.plan(spec, seeds: seeds, bands: bands)
        var sameHashes: Int = 0
        for i in 0..<again.count where again[i].hash == varieties[i].hash {
            sameHashes += 1
        }
        #expect(sameHashes == 20)
        #expect(again == varieties)
    }

    @Test("with 2 palettes the band minimum is min(3, 2, 4) = 2")
    func varietyTwoPalettes() throws {
        let spec: VarietySpec = try varietySpec(palettes: 2)
        let bands: [Int] = varietyBands()
        let varieties: [LevelVariety] = LevelVarietyPlanner.plan(spec, seeds: varietySeeds(), bands: bands)
        #expect(LevelVarietyPlanner.issues(varieties, spec: spec, bands: bands).isEmpty)
        var palettesByBand: [Int: Set<Int>] = [:]
        for i in 0..<varieties.count {
            palettesByBand[bands[i], default: []].insert(varieties[i].paletteIndex)
        }
        for band in 0..<5 {
            #expect(palettesByBand[band]?.count == 2)
        }
    }

    @Test("issues names a shared neighbour palette, an out-of-range value and a band below its minimum")
    func varietyIssues() throws {
        let spec: VarietySpec = try varietySpec(palettes: 6)
        let values: [String: Double] = ["hue": 0.5, "glow": 1]
        let same: LevelVariety = LevelVariety(paletteIndex: 0, paletteID: "palette-0", values: values, hash: "0")
        let high: LevelVariety = LevelVariety(paletteIndex: 0, paletteID: "palette-0",
                                              values: ["hue": 1.5, "glow": 1], hash: "0")
        let found: [String] = LevelVarietyPlanner.issues([same, high, same], spec: spec, bands: [0, 0, 0])
        #expect(found == ["level 1: hue out of range", "levels 0 and 1: same palette palette-0",
                          "levels 1 and 2: same palette palette-0", "band 0: 1 palettes, needs 3"])
    }

    @Test("invalid variety specifications are refused with r3-f07.variety")
    func varietyRefusals() throws {
        let hue: VarietyRange = try VarietyRange(name: "hue", lower: 0, upper: 1)
        #expect(throws: LevelVarietyError.spec("palettes")) {
            try VarietySpec(scope: "proofs-variety", palettes: [], ranges: [hue])
        }
        #expect(throws: LevelVarietyError.spec("palette palette-0 repeated")) {
            try VarietySpec(scope: "proofs-variety", palettes: ["palette-0", "palette-0"], ranges: [hue])
        }
        #expect(throws: LevelVarietyError.spec("range hue order")) {
            try VarietyRange(name: "hue", lower: 2, upper: 1)
        }
        #expect(throws: LevelVarietyError.spec("range hue bounds")) {
            try VarietyRange(name: "hue", lower: Double.nan, upper: 1)
        }
        #expect(throws: LevelVarietyError.spec("range hue repeated")) {
            try VarietySpec(scope: "proofs-variety", palettes: ["palette-0"], ranges: [hue, hue])
        }
        #expect(throws: LevelVarietyError.spec("scope")) {
            try VarietySpec(scope: "", palettes: ["palette-0"], ranges: [hue])
        }
        #expect(LevelVarietyError.spec("palettes").reasonCode == "r3-f07.variety")
    }
}
