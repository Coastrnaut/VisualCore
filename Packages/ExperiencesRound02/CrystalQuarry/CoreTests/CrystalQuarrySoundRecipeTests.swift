// CrystalQuarrySoundRecipeTests — feature 536 (R02-G24-06) T-R02G2406-004 (FR-R02G2406-006; SC-R02G2406-004;
// clarification Q4; research R7, R8). The audition: the column step n = 2 × min(column, 7) for every column 0 … 7,
// clamped outside; the tone 220 Hz × 2^(n / 12), a whole tone per column, every column 0 … 7 a distinct tone; over
// every column and both answers of "can act": a cell that can act sounds its tone and its fifth (ratio 3/2), any other
// its tone and a partial 3 Hz above, a 3 Hz beat; each at gain 0.04; 0.6 s; pure (equal inputs equal) and different
// whenever (n, can act) differs — the 16 distinct auditions; `canAct(_:play:)` equal to membership of `split(p,
// selected plane)` or `lift(p)` in `CrystalQuarryPuzzle.moves(in:)` for the piece p holding the cell, over real plays
// of the seed level (2_546 → level 47: the opening, every plane of the opening selected, every step of the certified
// plan, the won and the failed commit, a spent budget), and against the kernel's own play accepting the action. The
// ambient recipe: the root step at its boundaries against an independent fraction comparison for every budget the
// kernel allows (1 … 24); the reached quarters ⌊4t / n⌋ of the target gems exposed and the energy share max(e, 0) / E
// recomputed independently; pure; different for every change of the root step, the quarters, the energy share and the
// stage among playing, won and failed; the documented partials (root 110 Hz × (1, 9/8, 5/4, 4/3), a partial per quarter
// at the root × (5/4, 3/2, 2, 5/2), the energy partial at the root × 3 with the base amplitude × the share, the octave
// merged when won, halved amplitudes and gain when failed, at most 6 partials); the loop the longest of 4 … 16 s with
// whole cycles; and the 400 ambient recipes of the catalog's 100 levels — each level's start plan, its certified plan,
// the won commit and a failed commit — valid `AmbientLoopRecipe`s within the shared player's limits, equal to the
// recipe of their independently computed keys. Explicit types, plain loops, short runs, no clocks, no wall-clock
// asserts. Modelled on ErosionPainterSoundRecipeTests (feature 526).
import Foundation
import Testing
import VisualCoreAudioDSP
@testable import CrystalQuarryCore

@Suite struct CrystalQuarrySoundRecipeTests {
    typealias Recipe = CrystalQuarrySoundRecipe
    typealias Audition = CrystalQuarryAudition
    typealias Play = CrystalQuarryPlay
    typealias Core = CrystalQuarryExperienceCore
    typealias Cell = CrystalQuarryCell
    /// The feature's fixture seed.
    static let seed: UInt64 = 2_546
    /// The level the seed opens (47).
    static let number: Int = Core.levelNumber(forSeed: seed)
    /// The stages whose sound differs.
    static let stages: [CrystalQuarryStage] = [.playing, .won, .failed]
    /// Energy shares covering the domain's edges and interior.
    static let shares: [Double] = [0, 0.25, 0.5, 2.0 / 3, 1]

    /// Whether `value` is a whole number (within a rounding tolerance far below one cycle).
    static func isWhole(_ value: Double) -> Bool { abs(value - value.rounded()) < 1e-6 }

    /// The tone of column step `step` by the documented formula.
    static func hertz(step: Int) -> Double { 220 * pow(2, Double(step) / 12) }

    /// Checks that `recipe` is valid and within the shared player's limits, with whole cycles for `frequencies`.
    static func expectValid(_ recipe: AmbientLoopRecipe, frequencies: [Double], _ label: String) {
        #expect(recipe.isValid, "\(label)")
        #expect(AmbientLoopRecipe.secondsRange.contains(recipe.seconds), "\(label)")
        #expect(AmbientLoopRecipe.partialCountRange.contains(recipe.partials.count), "\(label)")
        #expect(recipe.partials.count <= 6, "\(label)")
        #expect(AmbientLoopRecipe.gainRange.contains(recipe.gain) && recipe.gain <= 0.2, "\(label)")
        #expect(AmbientLoopRecipe.sampleRate == 48_000, "\(label)")
        #expect(recipe.partials.count == frequencies.count, "\(label)")
        for (index, partial) in recipe.partials.enumerated() where index < frequencies.count {
            let cycles: Double = frequencies[index] * Double(recipe.seconds)
            #expect(Self.isWhole(cycles) && Int(cycles.rounded()) == partial.cyclesPerLoop, "\(label) partial \(index)")
            #expect(partial.amplitude > 0 && partial.amplitude <= 1, "\(label) partial \(index)")
        }
    }

    // MARK: Audition

    @Test func theColumnStepsAndTheirTones() {
        #expect(Audition.duration == 0.6 && Audition.toneGain == 0.04 && Audition.maxColumn == 7)
        #expect(Audition.baseHertz == 220 && Audition.fifthRatio == 1.5 && Audition.beatHertz == 3)
        #expect(Audition.semitonesPerColumn == 2)
        #expect(Audition.step(column: 0) == 0 && Audition.step(column: 7) == 14)
        #expect(Audition.tone(column: 0) == 220)
        #expect(abs(Audition.tone(column: 7) - 493.883_301_256_124_1) < 1e-9)
        var tones: [Double] = []
        for column in 0...7 {
            let step: Int = Audition.step(column: column)
            #expect(step == 2 * column, "column \(column)")
            let tone: Double = Audition.tone(column: column)
            #expect(abs(tone - Self.hertz(step: step)) < 1e-9, "column \(column)")
            // A whole tone above the previous column; every tone distinct.
            if let previous = tones.last {
                #expect(abs(tone / previous - pow(2, 2.0 / 12)) < 1e-12, "column \(column)")
                #expect(tone > previous)
            }
            for earlier in tones { #expect(tone != earlier, "column \(column)") }
            tones.append(tone)
        }
        #expect(Audition.step(column: -1) == 0 && Audition.step(column: -9) == 0)
        #expect(Audition.step(column: 8) == 14 && Audition.step(column: 11) == 14)
        #expect(Audition.tone(column: 11) == Audition.tone(column: 7))
    }

    @Test func aCellThatCanActIsAConsonantFifthAndAnyOtherBeats() {
        var auditions: [Audition] = []
        for column in 0...7 {
            for canAct in [true, false] {
                let audition: Audition = Audition.of(column: column, canAct: canAct)
                #expect(audition == Audition.of(column: column, canAct: canAct), "pure")
                #expect(audition.partials.count == 2)
                let tone: Double = Audition.tone(column: column)
                #expect(audition.partials[0].frequency == tone)
                for partial in audition.partials { #expect(partial.gain == 0.04) }
                if canAct {
                    #expect(abs(audition.partials[1].frequency / tone - 1.5) < 1e-12, "a clean fifth, \(column)")
                } else {
                    #expect(abs(audition.partials[1].frequency - tone - 3) < 1e-9, "a 3 Hz beat, \(column)")
                }
                for earlier in auditions { #expect(audition != earlier, "column \(column), \(canAct)") }
                auditions.append(audition)
            }
        }
        #expect(auditions.count == 16)
        // Clamped columns sound like their clamp.
        #expect(Audition.of(column: -3, canAct: true) == Audition.of(column: 0, canAct: true))
        #expect(Audition.of(column: 11, canAct: false) == Audition.of(column: 7, canAct: false))
    }

    /// Whether `cell` can act in `play` by membership in the puzzle's legal moves, decided here independently: the
    /// play is playing and `moves(in:)` holds `split(p, selected)` or `lift(p)` for the piece p holding the cell in the
    /// play's report.
    static func byMembership(_ cell: Cell, _ play: Play) -> Bool {
        guard play.stage == .playing, play.level.contains(cell) else { return false }
        let piece: Cell = play.report.pieces[cell.row][cell.column]
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: play.level)
        let position: CrystalQuarryPuzzle.Position = CrystalQuarryPuzzle.Position(plan: play.plan,
                                                                                  actionsSpent: play.actionsSpent)
        let moves: Set<CrystalQuarryMove> = Set(puzzle.moves(in: position))
        return moves.contains(.split(piece, play.selected)) || moves.contains(.lift(piece))
    }

    /// Whether the kernel's own play accepts `split(cell)` or `lift(cell)` from `play` with an action left.
    static func byThePlay(_ cell: Cell, _ play: Play) -> Bool {
        guard play.stage == .playing, play.actionsLeft > 0 else { return false }
        let candidates: [CrystalQuarryAction] = [.split(cell), .lift(cell)]
        for action in candidates {
            var copy: Play = play
            if (try? copy.apply(action, expecting: copy.fingerprint)) != nil { return true }
        }
        return false
    }

    /// Every cell of `level`, row by row.
    static func cells(_ level: CrystalQuarryLevel) -> [Cell] {
        var result: [Cell] = []
        for row in 0..<level.height {
            for column in 0..<level.width { result.append(Cell(column: column, row: row)) }
        }
        return result
    }

    @Test func canActEqualsMembershipInTheLegalMovesOverRealPlays() throws {
        let certified: CrystalQuarryGeneratedLevel = try Core.generated(number: Self.number)
        let level: CrystalQuarryLevel = certified.level
        let opening: Play = try Core.freshPlay(of: level)
        var plays: [Play] = [opening]
        // Every plane of the opening selected (a split depends on the selected plane).
        for plane in level.planes where plane != opening.selected {
            var selected: Play = opening
            try selected.apply(.select(plane), expecting: selected.fingerprint)
            plays.append(selected)
        }
        var play: Play = opening
        for action in certified.solution.actions where action != .commit {
            try play.apply(action, expecting: play.fingerprint)
            plays.append(play)
        }
        var won: Play = play
        try won.apply(.commit, expecting: won.fingerprint)
        #expect(won.stage == .won)
        var failed: Play = opening
        try failed.apply(.commit, expecting: failed.fingerprint)
        #expect(failed.stage == .failed, "a certified level's start never wins")
        plays.append(won)
        plays.append(failed)
        let board: [Cell] = Self.cells(level)
        var anyTrue: Bool = false
        var anyFalse: Bool = false
        for (index, candidate) in plays.enumerated() {
            for cell in board {
                let expected: Bool = Self.byMembership(cell, candidate)
                #expect(Audition.canAct(cell, play: candidate) == expected, "play \(index), \(cell)")
                #expect(Self.byThePlay(cell, candidate) == expected, "play \(index), \(cell): the play agrees")
                if expected { anyTrue = true } else { anyFalse = true }
            }
        }
        #expect(anyTrue && anyFalse)
        for cell in board { #expect(!Audition.canAct(cell, play: won) && !Audition.canAct(cell, play: failed)) }
        // Off-lattice cells never act.
        #expect(!Audition.canAct(Cell(column: -1, row: 0), play: opening))
        #expect(!Audition.canAct(Cell(column: level.width, row: 0), play: opening))
        #expect(!Audition.canAct(Cell(column: 0, row: level.height), play: opening))
        // A spent budget leaves nothing to act on: drain it with the first legal move each time.
        var drained: Play = opening
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: level)
        var guardCount: Int = 0
        while drained.actionsLeft > 0 && guardCount < CrystalQuarryLevel.budgets.upperBound {
            let position: CrystalQuarryPuzzle.Position = CrystalQuarryPuzzle.Position(
                plan: drained.plan, actionsSpent: drained.actionsSpent)
            guard let move = puzzle.moves(in: position).first else { break }
            switch move {
            case .split(let cell, let plane):
                if plane != drained.selected { try drained.apply(.select(plane), expecting: drained.fingerprint) }
                try drained.apply(.split(cell), expecting: drained.fingerprint)
            case .lift(let cell):
                try drained.apply(.lift(cell), expecting: drained.fingerprint)
            }
            guardCount += 1
        }
        // Drained: either no action is left, or no legal move remains before the budget is spent; in both cases
        // no cell can act.
        let drainedPosition: CrystalQuarryPuzzle.Position = CrystalQuarryPuzzle.Position(
            plan: drained.plan, actionsSpent: drained.actionsSpent)
        #expect(drained.actionsLeft == 0 || puzzle.moves(in: drainedPosition).isEmpty)
        for cell in board {
            #expect(!Audition.canAct(cell, play: drained))
            #expect(!Self.byMembership(cell, drained))
        }
    }

    // MARK: Ambient recipe

    @Test func theRootStepFollowsTheActionsLeftInIntegers() {
        for budget in CrystalQuarryLevel.budgets {
            for left in 0...budget {
                // Independently: the share left as an exact fraction against 3/4, 1/2 and 1/4.
                let expected: Int
                if left * 4 > budget * 3 {
                    expected = 0
                } else if left * 2 > budget {
                    expected = 1
                } else if left * 4 > budget {
                    expected = 2
                } else {
                    expected = 3
                }
                #expect(Recipe.rootStep(actionsLeft: left, budget: budget) == expected, "\(left) of \(budget)")
            }
        }
        #expect(Recipe.rootStep(actionsLeft: 4, budget: 4) == 0)
        #expect(Recipe.rootStep(actionsLeft: 3, budget: 4) == 1)
        #expect(Recipe.rootStep(actionsLeft: 2, budget: 4) == 2)
        #expect(Recipe.rootStep(actionsLeft: 1, budget: 4) == 3)
        #expect(Recipe.rootStep(actionsLeft: 0, budget: 0) == 3)
    }

    @Test func theDocumentedPartialsAndWholeCyclesOverTheWholeDomain() {
        var recipes: Set<AmbientLoopRecipe> = []
        var count: Int = 0
        let rootRatios: [Double] = [1.0, 9.0 / 8, 5.0 / 4, 4.0 / 3]
        let ratios: [Double] = [1.25, 1.5, 2, 2.5]
        #expect(Recipe.stepRatios == rootRatios && Recipe.quarterRatios == ratios && Recipe.energyRatio == 3)
        #expect(Recipe.rootHertz == 110 && Recipe.baseAmplitude == 0.6 && Recipe.baseGain == 0.2)
        for step in Recipe.rootSteps {
            let root: Double = 110 * rootRatios[step]
            for quarters in 0...4 {
                for e in Self.shares {
                    for stage in Self.stages {
                        let recipe: AmbientLoopRecipe = Recipe.recipe(rootStep: step, quarters: quarters, energy: e,
                                                                      stage: stage)
                        #expect(recipe == Recipe.recipe(rootStep: step, quarters: quarters, energy: e, stage: stage),
                                "pure")
                        // The documented frequencies, in order, the octave merged.
                        var expected: [Double] = [root]
                        for q in 0..<quarters { expected.append(root * ratios[q]) }
                        if e > 0 { expected.append(root * 3) }
                        if stage == .won && quarters < 3 { expected.append(root * 2) }
                        let frequencies: [Double] = Recipe.frequencies(rootStep: step, quarters: quarters, energy: e,
                                                                       stage: stage)
                        #expect(frequencies.count == expected.count)
                        for (index, value) in frequencies.enumerated() where index < expected.count {
                            #expect(abs(value - expected[index]) < 1e-9)
                        }
                        let label: String = "step \(step), q \(quarters), e \(e), \(stage)"
                        Self.expectValid(recipe, frequencies: frequencies, label)
                        #expect(recipe.seconds == (step == 3 ? 15 : 16), "\(label)")
                        // Amplitudes: base, the energy partial × e, halved when failed, the merged octave capped.
                        let scale: Double = stage == .failed ? 0.5 : 1
                        #expect(recipe.partials[0].amplitude == 0.6 * scale)
                        if e > 0 {
                            #expect(abs(recipe.partials[1 + quarters].amplitude - 0.6 * scale * e) < 1e-12)
                        }
                        if stage == .won && quarters >= 3 { #expect(recipe.partials[3].amplitude == 1) }
                        #expect(recipe.gain == 0.2 * scale)
                        #expect(recipe.swellCycles == (stage == .won ? 2 : 1))
                        recipes.insert(recipe)
                        count += 1
                    }
                }
            }
        }
        // Different inputs give different recipes.
        #expect(recipes.count == count)
        // Clamping: outside the domain the recipe equals its clamp.
        #expect(Recipe.recipe(rootStep: 9, quarters: 9, energy: 7, stage: .playing)
                    == Recipe.recipe(rootStep: 3, quarters: 4, energy: 1, stage: .playing))
        #expect(Recipe.recipe(rootStep: -2, quarters: -1, energy: .nan, stage: .playing)
                    == Recipe.recipe(rootStep: 0, quarters: 0, energy: 0, stage: .playing))
        // Every other stage sounds as playing.
        let others: [CrystalQuarryStage] = [.loading, .tutorial, .paused, .result]
        for stage in others {
            #expect(Recipe.recipe(rootStep: 1, quarters: 2, energy: 0.5, stage: stage)
                        == Recipe.recipe(rootStep: 1, quarters: 2, energy: 0.5, stage: .playing))
        }
        // The quarters and the share helpers.
        #expect(Recipe.quarters(exposed: 0, targets: 0) == 0 && Recipe.quarters(exposed: 3, targets: 3) == 4)
        #expect(Recipe.quarters(exposed: 1, targets: 3) == 1 && Recipe.quarters(exposed: 2, targets: 3) == 2)
        #expect(Recipe.quarters(exposed: -1, targets: 3) == 0 && Recipe.quarters(exposed: 9, targets: 3) == 4)
        #expect(Recipe.quarters(exposed: 1, targets: 5) == 0 && Recipe.quarters(exposed: 4, targets: 5) == 3)
        #expect(Recipe.share(left: 0, energy: 12) == 0 && Recipe.share(left: 6, energy: 12) == 0.5)
        #expect(Recipe.share(left: 13, energy: 12) == 1 && Recipe.share(left: 4, energy: 0) == 0)
        #expect(Recipe.share(left: -4, energy: 12) == 0)
    }

    /// The four plays of level `number` whose ambient recipes the catalog reaches (400 over the 100 levels): the start
    /// plan, the certified plan, the won commit and a failed commit (the start plan committed: a certified level's
    /// start never wins).
    static func reachablePlays(number: Int) throws -> [Play] {
        let certified: CrystalQuarryGeneratedLevel = try Core.generated(number: number)
        let start: Play = try Core.freshPlay(of: certified.level)
        var planned: Play = start
        for action in certified.solution.actions where action != .commit {
            try planned.apply(action, expecting: planned.fingerprint)
        }
        var won: Play = planned
        try won.apply(.commit, expecting: won.fingerprint)
        var failed: Play = start
        try failed.apply(.commit, expecting: failed.fingerprint)
        return [start, planned, won, failed]
    }

    /// Checks `play`'s recipe against its keys computed here independently (the target nodes among the report's
    /// exposed nodes and the report's energy left); returns the recipe and its key.
    static func checkKeys(_ play: Play, _ label: String) -> (recipe: AmbientLoopRecipe, key: String) {
        let level: CrystalQuarryLevel = play.level
        var targets: Int = 0
        var exposed: Int = 0
        for (index, node) in level.nodes.enumerated() where node.kind == .target {
            targets += 1
            if play.report.exposedNodes.contains(index) { exposed += 1 }
        }
        let quarters: Int = targets == 0 ? 0 : min(4, 4 * exposed / targets)
        #expect(Recipe.reachedQuarters(play) == quarters, "\(label)")
        let left: Int = play.report.energyLeft
        let share: Double = left <= 0 || level.energy <= 0 ? 0 : Double(min(left, level.energy)) / Double(level.energy)
        #expect(Recipe.energyShare(play) == share, "\(label)")
        let step: Int = Recipe.rootStep(actionsLeft: play.actionsLeft, budget: level.budget)
        let recipe: AmbientLoopRecipe = Recipe.recipe(play: play)
        #expect(recipe == Recipe.recipe(rootStep: step, quarters: quarters, energy: share, stage: play.stage),
                "\(label)")
        #expect(Recipe.loopSeconds(play: play) == recipe.seconds, "\(label)")
        Self.expectValid(recipe, frequencies: Recipe.frequencies(rootStep: step, quarters: quarters, energy: share,
                                                                 stage: play.stage), label)
        let soundStage: String = play.stage == .won || play.stage == .failed ? play.stage.rawValue : "playing"
        return (recipe, "\(step) \(quarters) \(share) \(soundStage)")
    }

    @Test func theRecipeOfTheSeedLevelsPlaysFollowsItsKeys() throws {
        #expect(Self.number == 47)
        let plays: [Play] = try Self.reachablePlays(number: Self.number)
        #expect(plays[0].stage == .playing && plays[1].stage == .playing)
        #expect(plays[2].stage == .won && plays[3].stage == .failed)
        var keys: [String] = []
        var recipes: [AmbientLoopRecipe] = []
        for (index, candidate) in plays.enumerated() {
            let (recipe, key): (AmbientLoopRecipe, String) = Self.checkKeys(candidate, "play \(index)")
            for (other, earlier) in keys.enumerated() {
                #expect((key == earlier) == (recipe == recipes[other]), "play \(index) against \(other)")
            }
            keys.append(key)
            recipes.append(recipe)
        }
        // A won play sounds its won swell with every target exposed; a failed commit halves the sound.
        #expect(Recipe.recipe(play: plays[2]).swellCycles == 2)
        #expect(Recipe.reachedQuarters(plays[2]) == 4, "a won commit exposes every target gem")
        #expect(Recipe.recipe(play: plays[3]).gain == 0.1)
        #expect(recipes[0] != recipes[3], "a failed commit halves the sound")
    }

    @Test func the400RecipesOfTheHundredLevelsAreValid() throws {
        var numbers: [Int] = []
        for number in Core.levelNumbers { numbers.append(number) }
        #expect(numbers.count == 100)
        #if DEBUG || VISUALCORE_AUTOMATION
        Core.prewarm(numbers)
        #endif
        var checked: Int = 0
        var distinct: Set<AmbientLoopRecipe> = []
        var stages: [CrystalQuarryStage: Int] = [:]
        for number in numbers {
            let plays: [Play] = try Self.reachablePlays(number: number)
            #expect(plays.count == 4, "level \(number)")
            for (index, play) in plays.enumerated() {
                let (recipe, _): (AmbientLoopRecipe, String) = Self.checkKeys(play, "level \(number) play \(index)")
                distinct.insert(recipe)
                stages[play.stage, default: 0] += 1
                checked += 1
            }
        }
        #expect(checked == 400)
        #expect(stages[.playing] == 200 && stages[.won] == 100 && stages[.failed] == 100)
        #expect(distinct.count > 10)
    }
}
