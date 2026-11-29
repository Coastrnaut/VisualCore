// ErosionPainterSoundRecipeTests — feature 526 (R02-G23-06) T-R02G2306-004 (FR-R02G2306-006; SC-R02G2306-004;
// clarification Q3; research R6, R7). The audition: the column step n = 2 × min(column, 7) for every column 0 … 7,
// clamped outside; the tone 220 Hz × 2^(n / 12), a whole tone per column, every column 0 … 7 a distinct tone; over
// every column and both answers of "can change": a changeable cell sounds its tone and its fifth (ratio 3/2), any other
// its tone and a partial 3 Hz above, a 3 Hz beat; each at gain 0.04; 0.6 s; pure (equal inputs equal) and different
// whenever (n, can change) differs — the 16 distinct auditions; `canChange(_:play:)` true exactly when the play is
// playing and the puzzle's legal moves hold a raise, lower, spillway, rain or clearRain on the cell, against an
// independent check over real plays of the seed level (2_526 → level 27: the opening, every plan step, the failed run,
// the won run, a spent budget). The ambient recipe: the root step at its boundaries against an independent fraction
// comparison for every budget the kernel allows (1 … 24); the reached quarters ⌊4t / n⌋ of the canyon cells on target
// and the ridge share held / ridges recomputed independently (through the snapshot of the epochs run, `isOnTarget(_:)`
// and `isHeld(_:)`); pure; different for every change of the root step, the quarters, the ridge share and the stage
// among playing, won and failed; the documented partials (root 110 Hz × (1, 9/8, 5/4, 4/3), a partial per quarter at
// the root × (5/4, 3/2, 2, 5/2), the ridge partial at the root × 3 with the base amplitude × the share, the octave
// merged when won, halved amplitudes and gain when failed); the loop the longest of 4 … 16 s with whole cycles; and
// every recipe the catalog's 100 levels reach — the start arrangement, every step to the certified arrangement, the won
// run and the result after it, the failed run and its undo — a valid `AmbientLoopRecipe` within the shared player's
// limits, equal to the recipe of its independently computed keys. Explicit types, plain loops, short runs, no clocks.
// Modelled on MyceliumArchitectSoundRecipeTests (feature 516).
import Foundation
import Testing
import VisualCoreAudioDSP
@testable import ErosionPainterCore

@Suite struct ErosionPainterSoundRecipeTests {
    typealias Recipe = ErosionPainterSoundRecipe
    typealias Audition = ErosionPainterAudition
    typealias Play = ErosionPainterPlay
    typealias Core = ErosionPainterExperienceCore
    typealias Cell = ErosionPainterCell
    /// The feature's fixture seed.
    static let seed: UInt64 = 2_526
    /// The level the seed opens (27).
    static let number: Int = Core.levelNumber(forSeed: seed)
    /// The stages whose sound differs.
    static let stages: [ErosionPainterStage] = [.playing, .won, .failed]
    /// Ridge shares covering the domain's edges and interior.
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
        #expect(AmbientLoopRecipe.gainRange.contains(recipe.gain) && recipe.gain <= 0.2, "\(label)")
        #expect(AmbientLoopRecipe.sampleRate == 48_000, "\(label)")
        #expect(recipe.partials.count == frequencies.count, "\(label)")
        for (index, partial) in recipe.partials.enumerated() where index < frequencies.count {
            let cycles: Double = frequencies[index] * Double(recipe.seconds)
            #expect(Self.isWhole(cycles) && Int(cycles.rounded()) == partial.cyclesPerLoop, "\(label) partial \(index)")
            #expect(partial.amplitude > 0 && partial.amplitude <= 1, "\(label) partial \(index)")
        }
    }

    @Test func theColumnStepsAndTheirTones() {
        #expect(Audition.duration == 0.6 && Audition.toneGain == 0.04 && Audition.maxColumn == 7)
        #expect(Audition.baseHertz == 220 && Audition.fifthRatio == 1.5 && Audition.beatHertz == 3)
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
        #expect(Audition.step(column: 8) == 14 && Audition.step(column: 15) == 14)
        #expect(Audition.tone(column: 12) == Audition.tone(column: 7))
    }

    @Test func aChangeableCellIsAConsonantFifthAndAnyOtherBeats() {
        var auditions: [Audition] = []
        for column in 0...7 {
            for canChange in [true, false] {
                let audition: Audition = Audition.of(column: column, canChange: canChange)
                #expect(audition == Audition.of(column: column, canChange: canChange), "pure")
                #expect(audition.partials.count == 2)
                let tone: Double = Audition.tone(column: column)
                #expect(audition.partials[0].frequency == tone)
                for partial in audition.partials { #expect(partial.gain == 0.04) }
                if canChange {
                    #expect(abs(audition.partials[1].frequency / tone - 1.5) < 1e-12, "a clean fifth, \(column)")
                } else {
                    #expect(abs(audition.partials[1].frequency - tone - 3) < 1e-9, "a 3 Hz beat, \(column)")
                }
                for earlier in auditions { #expect(audition != earlier, "column \(column), \(canChange)") }
                auditions.append(audition)
            }
        }
        #expect(auditions.count == 16)
        // Clamped columns sound like their clamp.
        #expect(Audition.of(column: -3, canChange: true) == Audition.of(column: 0, canChange: true))
        #expect(Audition.of(column: 20, canChange: false) == Audition.of(column: 7, canChange: false))
    }

    /// Whether a change can be made on `cell` in `play`, decided here independently: playing, an action left, and a
    /// raise, lower, spillway, rain or clearRain on the cell the kernel accepts.
    static func independentCanChange(_ cell: Cell, _ play: Play) -> Bool {
        guard play.stage == .playing, play.actionsLeft > 0 else { return false }
        let candidates: [ErosionPainterAction] = [.raise(cell), .lower(cell), .spillway(cell), .rain(cell),
                                                  .clearRain(cell)]
        for action in candidates {
            var copy: Play = play
            if (try? copy.apply(action, expecting: copy.fingerprint)) != nil { return true }
        }
        return false
    }

    /// Every cell of `level`, row by row.
    static func cells(_ level: ErosionPainterLevel) -> [Cell] {
        var result: [Cell] = []
        for row in 0..<level.height {
            for column in 0..<level.width { result.append(Cell(column: column, row: row)) }
        }
        return result
    }

    @Test func canChangeFollowsTheLegalMovesOverRealPlays() throws {
        let level: ErosionPainterLevel = try Core.level(number: Self.number)
        let plan: [ErosionPainterAction] = try Core.opening(number: Self.number).certifiedPlan
        var play: Play = try Core.freshPlay(of: level)
        var plays: [Play] = [play]
        for action in plan {
            try play.apply(action, expecting: play.fingerprint)
            plays.append(play)
        }
        var won: Play = play
        try won.apply(.run, expecting: won.fingerprint)
        #expect(won.stage == .won)
        var failed: Play = try Core.freshPlay(of: level)
        try failed.apply(.run, expecting: failed.fingerprint)
        #expect(failed.stage == .failed)
        let board: [Cell] = Self.cells(level)
        var anyTrue: Bool = false
        var anyFalse: Bool = false
        for (index, candidate) in plays.enumerated() {
            for cell in board {
                let expected: Bool = Self.independentCanChange(cell, candidate)
                #expect(Audition.canChange(cell, play: candidate) == expected, "play \(index), \(cell)")
                if expected { anyTrue = true } else { anyFalse = true }
            }
        }
        #expect(anyTrue && anyFalse)
        for cell in board { #expect(!Audition.canChange(cell, play: won) && !Audition.canChange(cell, play: failed)) }
        // Off-board cells never change; an outlet takes no rain and is never editable.
        #expect(!Audition.canChange(Cell(column: -1, row: 0), play: plays[0]))
        #expect(!Audition.canChange(Cell(column: level.width, row: 0), play: plays[0]))
        for outlet in level.outlets where !level.editable.contains(outlet) {
            #expect(!Audition.canChange(outlet, play: plays[0]), "outlet \(outlet)")
        }
        // A spent budget leaves nothing to change: drain it with the first legal move each time.
        var drained: Play = try Core.freshPlay(of: level)
        let puzzle: ErosionPainterPuzzle = ErosionPainterPuzzle(level: level)
        while drained.actionsLeft > 0 {
            let position: ErosionPainterPuzzle.Position = ErosionPainterPuzzle.Position(
                arrangement: drained.arrangement, actionsSpent: drained.actionsSpent)
            guard let move = puzzle.moves(in: position).first else { break }
            try drained.apply(move, expecting: drained.fingerprint)
        }
        #expect(drained.actionsLeft == 0)
        for cell in board { #expect(!Audition.canChange(cell, play: drained)) }
    }

    @Test func theRootStepFollowsTheActionsLeftInIntegers() {
        for budget in ErosionPainterLevel.budgets {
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
        #expect(Recipe.stepRatios == rootRatios && Recipe.quarterRatios == ratios && Recipe.ridgeRatio == 3)
        for step in Recipe.rootSteps {
            let root: Double = 110 * rootRatios[step]
            for quarters in 0...4 {
                for r in Self.shares {
                    for stage in Self.stages {
                        let recipe: AmbientLoopRecipe = Recipe.recipe(rootStep: step, quarters: quarters, ridge: r,
                                                                      stage: stage)
                        #expect(recipe == Recipe.recipe(rootStep: step, quarters: quarters, ridge: r, stage: stage),
                                "pure")
                        // The documented frequencies, in order, the octave merged.
                        var expected: [Double] = [root]
                        for q in 0..<quarters { expected.append(root * ratios[q]) }
                        if r > 0 { expected.append(root * 3) }
                        if stage == .won && quarters < 3 { expected.append(root * 2) }
                        let frequencies: [Double] = Recipe.frequencies(rootStep: step, quarters: quarters, ridge: r,
                                                                       stage: stage)
                        #expect(frequencies.count == expected.count)
                        for (index, value) in frequencies.enumerated() where index < expected.count {
                            #expect(abs(value - expected[index]) < 1e-9)
                        }
                        let label: String = "step \(step), q \(quarters), r \(r), \(stage)"
                        Self.expectValid(recipe, frequencies: frequencies, label)
                        #expect(recipe.seconds == (step == 3 ? 15 : 16), "\(label)")
                        // Amplitudes: base, the ridge partial × r, halved when failed, the merged octave capped.
                        let scale: Double = stage == .failed ? 0.5 : 1
                        #expect(recipe.partials[0].amplitude == 0.6 * scale)
                        if r > 0 {
                            #expect(abs(recipe.partials[1 + quarters].amplitude - 0.6 * scale * r) < 1e-12)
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
        #expect(Recipe.recipe(rootStep: 9, quarters: 9, ridge: 7, stage: .playing)
                    == Recipe.recipe(rootStep: 3, quarters: 4, ridge: 1, stage: .playing))
        #expect(Recipe.recipe(rootStep: -2, quarters: -1, ridge: .nan, stage: .playing)
                    == Recipe.recipe(rootStep: 0, quarters: 0, ridge: 0, stage: .playing))
        // Every other stage sounds as playing.
        let others: [ErosionPainterStage] = [.loading, .tutorial, .paused, .result]
        for stage in others {
            #expect(Recipe.recipe(rootStep: 1, quarters: 2, ridge: 0.5, stage: stage)
                        == Recipe.recipe(rootStep: 1, quarters: 2, ridge: 0.5, stage: .playing))
        }
        // The quarters and the share helpers.
        #expect(Recipe.quarters(onTarget: 0, cells: 0) == 0 && Recipe.quarters(onTarget: 3, cells: 3) == 4)
        #expect(Recipe.quarters(onTarget: 1, cells: 3) == 1 && Recipe.quarters(onTarget: 2, cells: 3) == 2)
        #expect(Recipe.quarters(onTarget: -1, cells: 3) == 0 && Recipe.quarters(onTarget: 9, cells: 3) == 4)
        #expect(Recipe.quarters(onTarget: 1, cells: 5) == 0 && Recipe.quarters(onTarget: 4, cells: 5) == 3)
        #expect(Recipe.share(held: 0, ridges: 2) == 0 && Recipe.share(held: 1, ridges: 2) == 0.5)
        #expect(Recipe.share(held: 3, ridges: 2) == 1 && Recipe.share(held: 4, ridges: 0) == 0)
        #expect(Recipe.share(held: -4, ridges: 2) == 0)
    }

    /// The plays of level `number` whose recipes the catalog reaches: the start, every step of the certified plan up to
    /// the certified arrangement, the won run, the result after it, the failed run and its undo.
    static func reachablePlays(number: Int) throws -> [Play] {
        let certified: ErosionPainterGeneratedLevel = try Core.generated(number: number)
        let level: ErosionPainterLevel = certified.level
        var plays: [Play] = []
        var play: Play = try Core.freshPlay(of: level)
        plays.append(play)
        for action in Core.arrangementPlan(of: certified) {
            try play.apply(action, expecting: play.fingerprint)
            plays.append(play)
        }
        var won: Play = play
        try won.apply(.run, expecting: won.fingerprint)
        plays.append(won)
        var wonResult: Play = won
        try wonResult.handle(.showResult)
        plays.append(wonResult)
        var failed: Play = try Core.freshPlay(of: level)
        try failed.apply(.run, expecting: failed.fingerprint)
        plays.append(failed)
        var undone: Play = failed
        try undone.undo()
        plays.append(undone)
        return plays
    }

    /// Checks `play`'s recipe against its keys computed here independently (the canyon cells on target and the ridges
    /// held through the snapshot of the epochs run); returns the recipe and its key.
    static func checkKeys(_ play: Play, _ label: String) -> (recipe: AmbientLoopRecipe, key: String) {
        let level: ErosionPainterLevel = play.level
        let final: ErosionPainterSceneSnapshot = ErosionPainterSceneSnapshot(
            play: play, shownEpoch: play.report.epochs.count, levelNumber: 1, time: 0)
        var onTarget: Int = 0
        for index in level.canyon.indices where final.isOnTarget(index) { onTarget += 1 }
        let quarters: Int = level.canyon.isEmpty ? 0 : min(4, 4 * onTarget / level.canyon.count)
        #expect(Recipe.reachedQuarters(play) == quarters, "\(label)")
        var held: Int = 0
        for index in level.ridges.indices where final.isHeld(index) { held += 1 }
        let share: Double = level.ridges.isEmpty || held == 0 ? 0 : Double(held) / Double(level.ridges.count)
        #expect(Recipe.ridgeShare(play) == share, "\(label)")
        let step: Int = Recipe.rootStep(actionsLeft: play.actionsLeft, budget: level.budget)
        let recipe: AmbientLoopRecipe = Recipe.recipe(play: play)
        #expect(recipe == Recipe.recipe(rootStep: step, quarters: quarters, ridge: share, stage: play.stage),
                "\(label)")
        #expect(Recipe.loopSeconds(play: play) == recipe.seconds, "\(label)")
        Self.expectValid(recipe, frequencies: Recipe.frequencies(rootStep: step, quarters: quarters, ridge: share,
                                                                 stage: play.stage), label)
        let soundStage: String = play.stage == .won || play.stage == .failed ? play.stage.rawValue : "playing"
        return (recipe, "\(step) \(quarters) \(share) \(soundStage)")
    }

    @Test func theRecipeOfTheSeedLevelsPlaysFollowsItsKeys() throws {
        let plays: [Play] = try Self.reachablePlays(number: Self.number)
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
        // A won play sounds its won swell; a failed run halves the sound.
        let won: Play = plays[plays.count - 4]
        #expect(won.stage == .won && Recipe.recipe(play: won).swellCycles == 2)
        #expect(recipes[plays.count - 2] != recipes[plays.count - 1], "a failed run halves the sound")
    }

    @Test func everyRecipeTheHundredLevelsReachIsValid() throws {
        var numbers: [Int] = []
        for number in Core.levelNumbers { numbers.append(number) }
        #expect(numbers.count == 100)
        #if DEBUG || VISUALCORE_AUTOMATION
        Core.prewarm(numbers)
        #endif
        var checked: Int = 0
        var distinct: Set<AmbientLoopRecipe> = []
        var withRidges: Int = 0
        for number in numbers {
            let plays: [Play] = try Self.reachablePlays(number: number)
            if !plays[0].level.ridges.isEmpty { withRidges += 1 }
            for (index, play) in plays.enumerated() {
                let (recipe, _): (AmbientLoopRecipe, String) = Self.checkKeys(play, "level \(number) play \(index)")
                distinct.insert(recipe)
                checked += 1
            }
        }
        #expect(checked >= 100 * 6)
        #expect(distinct.count > 10)
        #expect(withRidges > 0, "some level has ridges, so the ridge partial is heard")
    }
}
