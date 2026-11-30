// StarlightSurveyorsSoundRecipeTests — feature 546 (R02-G25-06) T-R02G2506-004 (FR-R02G2506-006; clarification Q4;
// research R9, R10). The audition: the quarters ⌊4 · i / n⌋ clamped to 0 … 4; the tone 220 Hz × 2^(3 · q / 12), a minor
// third per quarter from A3 to A4; over every quarter and both answers of "passes": a passing pose sounds its tone and
// its fifth (ratio 3/2), any other its tone and a partial 3 Hz above, a 3 Hz beat, never silence; each at gain 0.04;
// 0.6 s; pure (equal inputs equal) and different whenever (q, passes) differs — the 10 distinct auditions; `passes(_:)`
// equal to `StarlightSurveyorsSolver.passes` for the next checkpoint (the report winning with every checkpoint locked)
// over real plays of the seed level (2_556 → level 57: the opening, every step of the certified plan and every turn and
// zoom one step away from each, the won and the failed commit), and `of(play:)` the audition of the play's own counts.
// The ambient recipe: the root step at its boundaries against an independent fraction comparison for every budget the
// kernel allows (1 … 24); the locked quarters ⌊4c / K⌋ and the inside share i / n recomputed independently; pure;
// different for every change of the root step, the quarters, the share and the stage among playing, won and failed;
// the documented partials (root 110 Hz × (1, 9/8, 5/4, 4/3), a partial per quarter at the root × (5/4, 3/2, 2,
// 5/2), the share partial at the root × 3 with the base amplitude × the share, the octave merged when won, halved
// amplitudes and gain when failed, at most 6 partials); the loop the longest of 4 … 16 s with whole cycles; and the 400
// ambient recipes of the catalog's 100 levels — each level's opening, its certified plan applied before the commit, the
// won commit and a failed commit — valid `AmbientLoopRecipe`s within the shared player's limits, equal to the recipe of
// their independently computed keys. Explicit types, plain loops, short runs, no clocks, no wall-clock asserts.
// Modelled on CrystalQuarrySoundRecipeTests (feature 536).
import Foundation
import Testing
import VisualCoreAudioDSP
@testable import StarlightSurveyorsCore

@Suite struct StarlightSurveyorsSoundRecipeTests {
    typealias Recipe = StarlightSurveyorsSoundRecipe
    typealias Audition = StarlightSurveyorsAudition
    typealias Play = StarlightSurveyorsPlay
    typealias Core = StarlightSurveyorsExperienceCore
    typealias Action = StarlightSurveyorsAction
    /// The feature's fixture seed.
    static let seed: UInt64 = 2_556
    /// The level the seed opens (57).
    static let number: Int = Core.levelNumber(forSeed: seed)
    /// The stages whose sound differs.
    static let stages: [StarlightSurveyorsStage] = [.playing, .won, .failed]
    /// Inside shares covering the domain's edges and interior.
    static let shares: [Double] = [0, 0.25, 0.5, 2.0 / 3, 1]

    /// Whether `value` is a whole number (within a rounding tolerance far below one cycle).
    static func isWhole(_ value: Double) -> Bool { abs(value - value.rounded()) < 1e-6 }

    /// Checks that `recipe` is valid and within the shared player's limits, with whole cycles for `frequencies`.
    static func expectValid(_ recipe: AmbientLoopRecipe, frequencies: [Double], _ label: String) {
        #expect(recipe.isValid, "\(label)")
        #expect(AmbientLoopRecipe.secondsRange.contains(recipe.seconds), "\(label)")
        #expect(AmbientLoopRecipe.partialCountRange.contains(recipe.partials.count), "\(label)")
        #expect(recipe.partials.count <= 6, "\(label)")
        #expect(AmbientLoopRecipe.gainRange.contains(recipe.gain) && recipe.gain <= 0.2, "\(label)")
        #expect(recipe.partials.count == frequencies.count, "\(label)")
        for (index, partial) in recipe.partials.enumerated() where index < frequencies.count {
            let cycles: Double = frequencies[index] * Double(recipe.seconds)
            #expect(Self.isWhole(cycles) && Int(cycles.rounded()) == partial.cyclesPerLoop, "\(label) partial \(index)")
            #expect(partial.amplitude > 0 && partial.amplitude <= 1, "\(label) partial \(index)")
        }
    }

    /// The opening play of level `number`.
    static func opening(_ number: Int) throws -> Play {
        try Core.freshPlay(of: try Core.generated(number: number).level)
    }

    /// The counts of `play`'s next checkpoint, decided here independently: the preview's pairs projected, inside the
    /// viewport and inside their lens, and its pairs; nil with every checkpoint locked.
    static func counts(_ play: Play) -> (inside: Int, total: Int)? {
        guard play.locks.count < play.level.checkpoints.count, let preview = play.report.preview else { return nil }
        var inside: Int = 0
        for pair in preview.pairs where pair.projected && pair.insideViewport && pair.insideLens { inside += 1 }
        return (inside, preview.pairs.count)
    }

    /// The plays of the seed level the audition is checked on: the opening, every step of the certified plan, every
    /// accepted turn and zoom one step away from each, the won and the failed commit.
    static func auditionPlays() throws -> [Play] {
        let certified: StarlightSurveyorsGeneratedLevel = try Core.generated(number: number)
        var play: Play = try opening(number)
        var plan: [Play] = [play]
        for action in certified.solution.actions where action != .commit {
            try play.apply(action, expecting: play.fingerprint)
            plan.append(play)
        }
        var result: [Play] = plan
        for base in plan {
            var steps: [Action] = [.zoom(.down), .zoom(.up)]
            for axis in StarlightSurveyorsAxis.allCases {
                steps.append(.turn(axis, .down))
                steps.append(.turn(axis, .up))
            }
            for step in steps {
                var moved: Play = base
                if (try? moved.apply(step, expecting: moved.fingerprint)) != nil { result.append(moved) }
            }
        }
        var won: Play = play
        try won.apply(.commit, expecting: won.fingerprint)
        var failed: Play = plan[0]
        try failed.apply(.commit, expecting: failed.fingerprint)
        #expect(won.stage == .won && failed.stage == .failed)
        result.append(won)
        result.append(failed)
        return result
    }

    // MARK: Audition

    @Test func theQuartersAndTheirTones() {
        #expect(Audition.duration == 0.6 && Audition.toneGain == 0.04 && Audition.maxQuarter == 4)
        #expect(Audition.baseHertz == 220 && Audition.fifthRatio == 1.5 && Audition.beatHertz == 3)
        #expect(Audition.semitonesPerQuarter == 3)
        #expect(Audition.tone(quarters: 0) == 220)
        #expect(abs(Audition.tone(quarters: 4) - 440) < 1e-9)
        var tones: [Double] = []
        for q in 0...4 {
            let tone: Double = Audition.tone(quarters: q)
            #expect(abs(tone - 220 * pow(2, Double(3 * q) / 12)) < 1e-9, "quarter \(q)")
            if let previous = tones.last {
                #expect(abs(tone / previous - pow(2, 3.0 / 12)) < 1e-12, "a minor third, quarter \(q)")
                #expect(tone > previous)
            }
            tones.append(tone)
        }
        #expect(Audition.tone(quarters: -2) == 220 && Audition.tone(quarters: 9) == Audition.tone(quarters: 4))
        for total in 1...4 {
            for inside in 0...total {
                #expect(Audition.quarters(inside: inside, total: total) == 4 * inside / total, "\(inside)/\(total)")
            }
        }
        #expect(Audition.quarters(inside: 1, total: 3) == 1 && Audition.quarters(inside: 2, total: 3) == 2)
        #expect(Audition.quarters(inside: 3, total: 4) == 3 && Audition.quarters(inside: 4, total: 4) == 4)
        #expect(Audition.quarters(inside: -1, total: 3) == 0 && Audition.quarters(inside: 9, total: 3) == 4)
        #expect(Audition.quarters(inside: 2, total: 0) == 0)
    }

    @Test func aPassingPoseIsAConsonantFifthAndAnyOtherBeats() {
        var auditions: [Audition] = []
        for q in 0...4 {
            for passes in [true, false] {
                let audition: Audition = Audition.of(quarters: q, passes: passes)
                #expect(audition == Audition.of(quarters: q, passes: passes), "pure")
                #expect(audition.partials.count == 2, "never silence")
                let tone: Double = Audition.tone(quarters: q)
                #expect(audition.partials[0].frequency == tone)
                for partial in audition.partials { #expect(partial.gain == 0.04 && partial.frequency > 0) }
                if passes {
                    #expect(abs(audition.partials[1].frequency / tone - 1.5) < 1e-12, "a clean fifth, \(q)")
                } else {
                    #expect(abs(audition.partials[1].frequency - tone - 3) < 1e-9, "a 3 Hz beat, \(q)")
                }
                for earlier in auditions { #expect(audition != earlier, "quarter \(q), \(passes)") }
                auditions.append(audition)
            }
        }
        #expect(auditions.count == 10)
        #expect(Audition.of(quarters: -3, passes: true) == Audition.of(quarters: 0, passes: true))
        #expect(Audition.of(quarters: 7, passes: false) == Audition.of(quarters: 4, passes: false))
    }

    @Test func passesIsTheSolversVerdictOverRealPlays() throws {
        #expect(Self.number == 57)
        let plays: [Play] = try Self.auditionPlays()
        #expect(plays.count > 10)
        var sawPass: Bool = false
        var sawFail: Bool = false
        for (index, play) in plays.enumerated() {
            let level: StarlightSurveyorsLevel = play.level
            let expected: Bool
            if play.locks.count < level.checkpoints.count {
                expected = StarlightSurveyorsSolver.passes(level, checkpoint: play.locks.count, pose: play.pose)
                // The solver's verdict is the preview's: every pair inside its lens and no glare.
                if let preview = play.report.preview, let counts = Self.counts(play) {
                    #expect(expected == (counts.inside == counts.total && preview.glare.isEmpty), "play \(index)")
                }
            } else {
                expected = play.report.wins
            }
            #expect(Audition.passes(play) == expected, "play \(index)")
            if expected { sawPass = true } else { sawFail = true }
            // The audition of the play is the audition of its own counts.
            let q: Int
            if let counts = Self.counts(play) {
                q = counts.total == 0 ? 0 : min(4, 4 * counts.inside / counts.total)
            } else {
                q = 4
            }
            let audition: Audition = Audition.of(play: play)
            #expect(audition == Audition.of(quarters: q, passes: expected), "play \(index)")
            #expect(audition.partials.count == 2 && audition.partials[0].frequency == Audition.tone(quarters: q))
        }
        #expect(sawPass && sawFail)
    }

    // MARK: Ambient recipe

    @Test func theRootStepFollowsTheActionsLeftInIntegers() {
        for budget in StarlightSurveyorsLevel.budgets {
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
        #expect(Recipe.stepRatios == rootRatios && Recipe.quarterRatios == ratios && Recipe.shareRatio == 3)
        #expect(Recipe.rootHertz == 110 && Recipe.baseAmplitude == 0.6 && Recipe.baseGain == 0.2)
        #expect(Recipe.baseSwellCycles == 1 && Recipe.wonSwellCycles == 2 && Recipe.maxQuarterPartials == 4)
        #expect(Recipe.rootSteps == 0...3)
        for step in Recipe.rootSteps {
            let root: Double = 110 * rootRatios[step]
            for quarters in 0...4 {
                for share in Self.shares {
                    for stage in Self.stages {
                        let recipe: AmbientLoopRecipe = Recipe.recipe(rootStep: step, quarters: quarters, share: share,
                                                                      stage: stage)
                        #expect(recipe == Recipe.recipe(rootStep: step, quarters: quarters, share: share,
                                                        stage: stage), "pure")
                        // The documented frequencies, in order, the octave merged.
                        var expected: [Double] = [root]
                        for q in 0..<quarters { expected.append(root * ratios[q]) }
                        if share > 0 { expected.append(root * 3) }
                        if stage == .won && quarters < 3 { expected.append(root * 2) }
                        let frequencies: [Double] = Recipe.frequencies(rootStep: step, quarters: quarters,
                                                                       share: share, stage: stage)
                        #expect(frequencies.count == expected.count)
                        for (index, value) in frequencies.enumerated() where index < expected.count {
                            #expect(abs(value - expected[index]) < 1e-9)
                        }
                        let label: String = "step \(step), q \(quarters), share \(share), \(stage)"
                        Self.expectValid(recipe, frequencies: frequencies, label)
                        #expect(recipe.seconds == (step == 3 ? 15 : 16), "\(label)")
                        // Amplitudes: base, the share partial × the share, halved when failed, the merged octave
                        // capped.
                        let scale: Double = stage == .failed ? 0.5 : 1
                        #expect(recipe.partials[0].amplitude == 0.6 * scale)
                        if share > 0 {
                            #expect(abs(recipe.partials[1 + quarters].amplitude - 0.6 * scale * share) < 1e-12)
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
        #expect(Recipe.recipe(rootStep: 9, quarters: 9, share: 7, stage: .playing)
                    == Recipe.recipe(rootStep: 3, quarters: 4, share: 1, stage: .playing))
        #expect(Recipe.recipe(rootStep: -2, quarters: -1, share: .nan, stage: .playing)
                    == Recipe.recipe(rootStep: 0, quarters: 0, share: 0, stage: .playing))
        // Every other stage sounds as playing.
        let others: [StarlightSurveyorsStage] = [.loading, .tutorial, .paused, .result]
        for stage in others {
            #expect(Recipe.recipe(rootStep: 1, quarters: 2, share: 0.5, stage: stage)
                        == Recipe.recipe(rootStep: 1, quarters: 2, share: 0.5, stage: .playing))
        }
        // The quarters and the share helpers.
        #expect(Recipe.quarters(locked: 0, total: 0) == 0 && Recipe.quarters(locked: 3, total: 3) == 4)
        #expect(Recipe.quarters(locked: 1, total: 3) == 1 && Recipe.quarters(locked: 2, total: 3) == 2)
        #expect(Recipe.quarters(locked: -1, total: 3) == 0 && Recipe.quarters(locked: 9, total: 3) == 4)
        #expect(Recipe.quarters(locked: 1, total: 5) == 0 && Recipe.quarters(locked: 4, total: 5) == 3)
        #expect(Recipe.share(inside: 0, total: 4) == 0 && Recipe.share(inside: 2, total: 4) == 0.5)
        #expect(Recipe.share(inside: 5, total: 4) == 1 && Recipe.share(inside: 4, total: 0) == 0)
        #expect(Recipe.share(inside: -4, total: 4) == 0)
    }

    /// The four plays of level `number` whose ambient recipes the catalog reaches (400 over the 100 levels): the
    /// opening, the certified plan applied before the commit, the won commit and a failed commit (the opening
    /// committed: a certified level's start never wins).
    static func reachablePlays(number: Int) throws -> [Play] {
        let certified: StarlightSurveyorsGeneratedLevel = try Core.generated(number: number)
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

    /// Checks `play`'s recipe against its keys computed here independently (the locks against the level's
    /// checkpoints, the next checkpoint's counts and the actions left); returns the recipe and its key.
    static func checkKeys(_ play: Play, _ label: String) -> (recipe: AmbientLoopRecipe, key: String) {
        let level: StarlightSurveyorsLevel = play.level
        let total: Int = level.checkpoints.count
        let quarters: Int = total == 0 ? 0 : min(4, 4 * play.locks.count / total)
        #expect(Recipe.lockedQuarters(play) == quarters, "\(label)")
        var share: Double = 0
        if let counts = Self.counts(play), counts.total > 0, counts.inside > 0 {
            share = Double(counts.inside) / Double(counts.total)
        }
        #expect(Recipe.insideShare(play) == share, "\(label)")
        let step: Int = Recipe.rootStep(actionsLeft: play.actionsLeft, budget: level.budget)
        let recipe: AmbientLoopRecipe = Recipe.recipe(play: play)
        #expect(recipe == Recipe.recipe(rootStep: step, quarters: quarters, share: share, stage: play.stage),
                "\(label)")
        #expect(Recipe.loopSeconds(play: play) == recipe.seconds, "\(label)")
        let frequencies: [Double] = Recipe.frequencies(rootStep: step, quarters: quarters, share: share,
                                                       stage: play.stage)
        Self.expectValid(recipe, frequencies: frequencies, label)
        // At most 1 + 3 + 1 partials while a checkpoint is next, 1 + 4 with every checkpoint locked.
        #expect(recipe.partials.count <= 5, "\(label)")
        let soundStage: String = play.stage == .won || play.stage == .failed ? play.stage.rawValue : "playing"
        return (recipe, "\(step) \(quarters) \(share) \(soundStage)")
    }

    @Test func theRecipeOfTheSeedLevelsPlaysFollowsItsKeysAndEachInputChangesIt() throws {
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
        // A won play sounds its won swell with every checkpoint locked; a failed commit halves the sound.
        #expect(Recipe.recipe(play: plays[2]).swellCycles == 2)
        #expect(Recipe.lockedQuarters(plays[2]) == 4, "a won commit locks every checkpoint")
        #expect(Recipe.recipe(play: plays[3]).gain == 0.1)
        #expect(recipes[0] != recipes[3], "a failed commit halves the sound")
        // Each input changes the recipe: the root step, the locked quarters, the share and the stage.
        let base: AmbientLoopRecipe = Recipe.recipe(rootStep: 0, quarters: 1, share: 0.5, stage: .playing)
        #expect(Recipe.recipe(rootStep: 1, quarters: 1, share: 0.5, stage: .playing) != base)
        #expect(Recipe.recipe(rootStep: 0, quarters: 2, share: 0.5, stage: .playing) != base)
        #expect(Recipe.recipe(rootStep: 0, quarters: 1, share: 0.75, stage: .playing) != base)
        #expect(Recipe.recipe(rootStep: 0, quarters: 1, share: 0.5, stage: .failed) != base)
        #expect(Recipe.recipe(rootStep: 0, quarters: 1, share: 0.5, stage: .won) != base)
        // Over the plan: a turn that changes the inside count, or a lock, changes the recipe exactly when a key does.
        let certified: StarlightSurveyorsGeneratedLevel = try Core.generated(number: Self.number)
        var play: Play = try Self.opening(Self.number)
        var previous: (recipe: AmbientLoopRecipe, key: String) = Self.checkKeys(play, "opening")
        var changes: Int = 0
        for (index, action) in certified.solution.actions.enumerated() where action != .commit {
            try play.apply(action, expecting: play.fingerprint)
            let next: (recipe: AmbientLoopRecipe, key: String) = Self.checkKeys(play, "step \(index)")
            #expect((next.key == previous.key) == (next.recipe == previous.recipe), "step \(index)")
            if next.recipe != previous.recipe { changes += 1 }
            previous = next
        }
        #expect(changes > 0)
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
        var keys: Set<String> = []
        var stages: [StarlightSurveyorsStage: Int] = [:]
        for number in numbers {
            let plays: [Play] = try Self.reachablePlays(number: number)
            #expect(plays.count == 4, "level \(number)")
            for (index, play) in plays.enumerated() {
                let (recipe, key): (AmbientLoopRecipe, String) = Self.checkKeys(play,
                                                                                "level \(number) play \(index)")
                distinct.insert(recipe)
                keys.insert(key)
                stages[play.stage, default: 0] += 1
                checked += 1
            }
        }
        #expect(checked == 400)
        #expect(stages[.playing] == 200 && stages[.won] == 100 && stages[.failed] == 100)
        // One recipe per distinct key (the reachable keys are few: the openings, the locked plans, won and failed).
        #expect(distinct.count == keys.count && distinct.count >= 4, "\(distinct.count) recipes, \(keys.count) keys")
    }
}
