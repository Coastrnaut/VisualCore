// PrismSymphonyCompilerTests — feature R03-G03-03 T-R03G0303-007 (agent B) (FR-R03G0303-003 … 009, 011;
// SC-R03G0303-001 … 003, 005, 007; clarifications 2 … 5; research D2, D3, D8; contracts/curriculum.md). The
// compiler's pieces on fixed and seeded inputs, never the full catalog (the curriculum tests compile that, one band
// per case):
// - construction: 7 fixed recipes (one chord; a −1 turn; a diminished then a major junction; a shared prism; a listed
//   pair; a suspended junction at root 9; quartal then augmented) give exactly their parts as a level and their target
//   solves; the level's own refusals pass through;
// - generation: 40 seeded draws per standard band shape stay inside the shape (adjustable count and list lengths,
//   fixed and shared counts, junctions, taught kinds, rooted junctions, pairs, slack), every junction sounds at the
//   target, and the start's turn distance lies in the shape's turns; the same seed gives the same recipe and state;
// - repair: a 3-prism minor level with 4 solving settings becomes unique after exactly 3 added pairs (4 → 3 → 2 → 1
//   solving settings, each pair met by the target), stays ambiguous when the shape allows no pair or only 2; a
//   5-solution level becomes unique with one fixed root (4); the repair is deterministic;
// - acceptance: targetFails (wrong count, out of range, a target that does not sound), trivial, ambiguous,
//   uncertified (73,205 settings, all decided only at full depth, so the certificate would pass 65,536 entries),
//   outOfBand, overBudget and accepted levels; "unsolvable" and "noContrast" cannot follow the target check and the
//   ambiguity check, shown on the levels that would give them; every accepted level's certificate re-checks to 1 with
//   `PrismSymphonyReplay.verifyCertificate` and an in-test brute force over every setting with the public judge finds
//   exactly the witness target at the witness's turn count; seeded band 1 and 2 candidates that pass every check pass
//   the same brute force;
// - geometry key: equal for levels differing only in id and starts, different when a junction changes; ideas: the
//   data model's idea-use rules; ids, the variety plan (research D8), a band outside the manifest and an unfillable
//   band (turns 30 … 30 in band 1, one attempt) refused with the shared filler's counts.
// The expected repairs, turn counts and solution counts come from an independent Python model of the rules. Time:
// about 400 generations, 120 small solves and one solve of 89,310 nodes. Explicit types, plain loops, no mutation
// inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PrismSymphonyCore

@Suite struct PrismSymphonyCompilerTests {
    typealias Compiler = PrismSymphonyCompiler
    typealias Level = PrismSymphonyLevel

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5230_3347_3033_0300
    /// Seeded generate draws per band shape.
    static let drawsPerShape: Int = 40
    /// Seeded attempts per band when looking for accepted candidates.
    static let acceptAttempts: Int = 40
    /// The largest setting count the brute force enumerates.
    static let bruteCap: Int = 4_096

    // MARK: Builders

    /// A prism over `allowed` from index `start`.
    static func prism(_ allowed: [Int], _ start: Int) -> SpectralPrism {
        SpectralPrism(allowed: allowed, start: start)
    }

    /// A voice from `source` along `path`.
    static func voice(_ source: Int, _ path: [Int]) -> SpectralVoice {
        SpectralVoice(source: source, path: path)
    }

    /// A junction at `at` sounding `kind` at `root` (nil: any root).
    static func junction(_ at: [Int], _ kind: ChordKind, _ root: Int?) -> ChordJunction {
        ChordJunction(at: at, kind: kind, root: root)
    }

    /// The pair of positions (va, ka) and (vb, kb).
    static func pair(_ va: Int, _ ka: Int, _ vb: Int, _ kb: Int) -> NeighbourPair {
        NeighbourPair(a: VoicePosition(voice: va, k: ka), b: VoicePosition(voice: vb, k: kb))
    }

    /// A recipe of slack 3 without idea or note.
    static func recipe(_ prisms: [SpectralPrism], _ voices: [SpectralVoice], _ junctions: [ChordJunction],
                       pairs: [NeighbourPair] = [], target: [Int], slack: Int = 3) -> PrismRecipe {
        PrismRecipe(prisms: prisms, voices: voices, junctions: junctions, neighbours: pairs,
                    target: PrismSettings(indices: target), slack: slack, idea: nil, note: nil)
    }

    /// `recipe` with every prism's start replaced by `starts`.
    static func withStarts(_ recipe: PrismRecipe, _ starts: [Int]) -> PrismRecipe {
        var prisms: [SpectralPrism] = []
        for index in 0..<recipe.prisms.count {
            prisms.append(SpectralPrism(allowed: recipe.prisms[index].allowed, start: starts[index]))
        }
        return PrismRecipe(prisms: prisms, voices: recipe.voices, junctions: recipe.junctions,
                           neighbours: recipe.neighbours, target: recipe.target, slack: recipe.slack,
                           idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with `junctions` in place of its own.
    static func withJunctions(_ recipe: PrismRecipe, _ junctions: [ChordJunction]) -> PrismRecipe {
        PrismRecipe(prisms: recipe.prisms, voices: recipe.voices, junctions: junctions, neighbours: recipe.neighbours,
                    target: recipe.target, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with `target` in place of its own.
    static func withTarget(_ recipe: PrismRecipe, _ target: [Int]) -> PrismRecipe {
        PrismRecipe(prisms: recipe.prisms, voices: recipe.voices, junctions: recipe.junctions,
                    neighbours: recipe.neighbours, target: PrismSettings(indices: target), slack: recipe.slack,
                    idea: recipe.idea, note: recipe.note)
    }

    // MARK: Fixed recipes (checked with the Python model of the rules)

    /// One major junction over two adjustable prisms and a fixed one; unique; witness +1, +1 on P1 (2 turns).
    static func oneChord() -> PrismRecipe {
        recipe([prism([1, 5, 8, 11], 0), prism([4, 5, 7, 9], 3), prism([11], 0)],
               [voice(4, [1]), voice(6, [2]), voice(11, [0])], [junction([1, 1, 1], .major, nil)], target: [0, 1, 0])
    }

    /// One minor junction; the witness turns P0 by −1 once and P1 by +1 twice (3 turns).
    static func turnBack() -> PrismRecipe {
        recipe([prism([2, 3, 9, 11], 3), prism([2, 4, 6, 11], 2), prism([2], 0)],
               [voice(11, [0]), voice(10, [2]), voice(3, [1])], [junction([1, 1, 1], .minor, nil)], target: [2, 0, 0])
    }

    /// A diminished junction at the sources, then a major one at the ends (2 turns).
    static func twoChords() -> PrismRecipe {
        recipe([prism([4, 8, 11], 0), prism([1, 10, 11], 0), prism([2, 6, 8], 0)],
               [voice(1, [0]), voice(10, [2]), voice(7, [1])],
               [junction([0, 0, 0], .diminished, nil), junction([1, 1, 1], .major, nil)], target: [1, 1, 0])
    }

    /// P1 shared by A and B (one implied pair); one minor junction (2 turns).
    static func sharedPrism() -> PrismRecipe {
        recipe([prism([5, 9, 11], 0), prism([1, 6, 8], 2), prism([4, 7, 11], 2), prism([10], 0)],
               [voice(3, [1, 2]), voice(10, [1]), voice(3, [3, 0])], [junction([2, 1, 2], .minor, nil)],
               target: [1, 2, 0, 0])
    }

    /// One minor junction and a listed pair (B after P1, C's source) (2 turns).
    static func neighbours() -> PrismRecipe {
        recipe([prism([1, 6, 8], 2), prism([4, 8, 10], 0), prism([1, 4, 11], 2)],
               [voice(9, [0]), voice(1, [1]), voice(0, [2])], [junction([1, 1, 1], .minor, nil)],
               pairs: [pair(1, 1, 2, 0)], target: [0, 0, 0])
    }

    /// One suspended junction at the fixed root 9 (2 turns).
    static func fixedRoot() -> PrismRecipe {
        recipe([prism([2, 5, 10], 0), prism([1, 3, 9], 2), prism([6, 9, 10], 2)],
               [voice(1, [1]), voice(2, [0]), voice(3, [2])], [junction([1, 1, 1], .suspended, 9)], target: [0, 0, 0])
    }

    /// A quartal junction, then an augmented one; the witness turns P0 by −1 and P2 by +1 (2 turns).
    static func newChords() -> PrismRecipe {
        recipe([prism([1, 2, 7, 9], 0), prism([1, 2, 4, 9], 2), prism([2, 3, 4, 5], 0), prism([5], 0)],
               [voice(4, [0]), voice(6, [2]), voice(8, [3, 1])],
               [junction([1, 0, 0], .quartal, nil), junction([1, 1, 2], .augmented, nil)], target: [3, 2, 1, 0])
    }

    /// The 7 fixed recipes, their witness turn counts and the ideas their levels use.
    static func fixtures() -> [(recipe: PrismRecipe, turns: Int, ideas: Set<PrismIdea>)] {
        var result: [(recipe: PrismRecipe, turns: Int, ideas: Set<PrismIdea>)] = []
        let one: Set<PrismIdea> = [.oneChord]
        let back: Set<PrismIdea> = [.oneChord, .turnBack]
        let two: Set<PrismIdea> = [.oneChord, .twoChords]
        let shared: Set<PrismIdea> = [.oneChord, .sharedPrism]
        let pairs: Set<PrismIdea> = [.oneChord, .neighbours]
        let rooted: Set<PrismIdea> = [.oneChord, .fixedRoot]
        let rare: Set<PrismIdea> = [.oneChord, .turnBack, .twoChords, .newChords]
        result.append((recipe: oneChord(), turns: 2, ideas: one))
        result.append((recipe: turnBack(), turns: 3, ideas: back))
        result.append((recipe: twoChords(), turns: 2, ideas: two))
        result.append((recipe: sharedPrism(), turns: 2, ideas: shared))
        result.append((recipe: neighbours(), turns: 2, ideas: pairs))
        result.append((recipe: fixedRoot(), turns: 2, ideas: rooted))
        result.append((recipe: newChords(), turns: 2, ideas: rare))
        return result
    }

    /// Three adjustable 4-lists on separate voices, one minor junction: 4 solving settings.
    static func pairRepairRecipe() -> PrismRecipe {
        recipe([prism([2, 8, 9, 10], 0), prism([3, 4, 5, 8], 2), prism([1, 4, 8, 11], 1)],
               [voice(7, [1]), voice(2, [2]), voice(10, [0])], [junction([1, 1, 1], .minor, nil)], target: [3, 1, 0])
    }

    /// Three adjustable 4-lists on separate voices, one minor junction: 5 solving settings.
    static func rootRepairRecipe() -> PrismRecipe {
        recipe([prism([4, 5, 6, 11], 2), prism([2, 4, 5, 8], 0), prism([4, 5, 9, 11], 3)],
               [voice(0, [1]), voice(10, [2]), voice(6, [0])], [junction([1, 1, 1], .minor, nil)], target: [1, 1, 2])
    }

    /// A repair test shape: 3 adjustable 4-lists, no fixed or shared prism, one major or minor junction, `pairs`
    /// listed pairs, `roots` rooted junctions, turns 2 … 3, slack 3.
    static func repairShape(pairs: ClosedRange<Int>, roots: ClosedRange<Int>) -> PrismBandShape {
        PrismBandShape(name: "repair", adjustable: 3, listLengths: [4], fixed: 0...0, shared: 0...0, junctions: 1...1,
                       kinds: [.major, .minor], fixedRoots: roots, pairs: pairs, turns: 2...3, slack: 3,
                       attempts: 10)
    }

    // MARK: Helpers

    /// The level of `recipe` with id "ps-test" and `budget`, or nil (recorded as an issue).
    static func build(_ recipe: PrismRecipe, budget: Int = 50) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "ps-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    /// The level refusal of `recipe` with `id` and `budget`, or nil when it is accepted.
    static func refusal(_ recipe: PrismRecipe, id: String, budget: Int) -> PrismSymphonyError? {
        do {
            _ = try Compiler.level(from: recipe, id: id, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The product of the allowed-list lengths.
    static func settingCount(_ level: Level) -> Int {
        var total: Int = 1
        for prism in level.prisms { total *= prism.allowed.count }
        return total
    }

    /// The turn distance Σ min(d, n − d) over adjustable prisms from `a` to `b`.
    static func distance(_ level: Level, from a: [Int], to b: [Int]) -> Int {
        var total: Int = 0
        for p in 0..<level.prisms.count {
            let n: Int = level.prisms[p].allowed.count
            let d: Int = ((b[p] - a[p]) % n + n) % n
            total += min(d, n - d)
        }
        return total
    }

    /// Every setting of `level` (odometer order, last prism fastest) judged with the public judge.
    static func bruteSolutions(_ level: Level) -> [[Int]] {
        var solutions: [[Int]] = []
        var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
        for _ in 0..<settingCount(level) {
            if PrismSymphonyField.judge(level, PrismSettings(indices: indices)).isSolved { solutions.append(indices) }
            var p: Int = level.prisms.count - 1
            while p >= 0 {
                indices[p] += 1
                if indices[p] < level.prisms[p].allowed.count { break }
                indices[p] = 0
                p -= 1
            }
        }
        return solutions
    }

    /// The acceptance outcome of `recipe`'s level: the rejection key or "accepted".
    static func outcome(_ recipe: PrismRecipe, turns: ClosedRange<Int>, slack: Int = 3) -> String {
        guard let level = build(recipe) else { return "refused" }
        switch Compiler.accept(level, target: recipe.target, turns: turns, slack: slack) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The witness of an accepted recipe at turns 1 … 50, or nil (recorded as an issue).
    static func acceptedWitness(_ recipe: PrismRecipe, level: Level) -> PrismWitness? {
        switch Compiler.accept(level, target: recipe.target, turns: 1...50, slack: recipe.slack) {
        case .success(let witness):
            return witness
        case .failure(let rejection):
            Issue.record("rejected: \(rejection.reason)")
            return nil
        }
    }

    /// An accepted level's witness against the certificate re-check and the brute force with the public judge.
    static func confirmAccepted(_ level: Level, witness: PrismWitness) {
        #expect(witness.solvingSettings == 1)
        #expect(PrismSymphonyReplay.verify(level, witness: witness))
        if let certificate = witness.certificate {
            do {
                let proven: Int = try PrismSymphonyReplay.verifyCertificate(level, certificate)
                #expect(proven == 1)
            } catch {
                Issue.record("certificate refused: \(error)")
            }
        } else {
            Issue.record("no certificate")
        }
        guard settingCount(level) <= bruteCap else { return }
        let solutions: [[Int]] = bruteSolutions(level)
        let expected: [[Int]] = [witness.target.indices]
        #expect(solutions == expected)
        #expect(distance(level, from: level.startSettings.indices, to: witness.target.indices) == witness.turnCount)
    }

    // MARK: Construction

    @Test func levelsCarryTheirRecipeAndTheTargetSolves() {
        let fixtures: [(recipe: PrismRecipe, turns: Int, ideas: Set<PrismIdea>)] = Self.fixtures()
        #expect(fixtures.count == 7)
        for fixture in fixtures {
            let recipe: PrismRecipe = fixture.recipe
            guard let level = Self.build(recipe, budget: 12) else { continue }
            #expect(level.id == "ps-test")
            #expect(level.budget == 12)
            #expect(level.prisms == recipe.prisms)
            #expect(level.voices == recipe.voices)
            #expect(level.junctions == recipe.junctions)
            #expect(level.neighbours == recipe.neighbours)
            #expect(!level.certifiedImpossible)
            #expect(PrismSymphonyField.judge(level, recipe.target).isSolved)
        }
        let base: PrismRecipe = Self.oneChord()
        #expect(Self.refusal(base, id: "Bad", budget: 50) == .id("Bad"))
        #expect(Self.refusal(base, id: "ps-test", budget: 0) == .budget(0))
        let early: PrismRecipe = Self.withJunctions(base, [Self.junction([1, 1, 0], .major, nil)])
        #expect(Self.refusal(early, id: "ps-test", budget: 50) == .junction(index: 0, reason: "end"))
    }

    // MARK: Generation

    @Test func seededDrawsStayInsideTheirShape() {
        let shapes: [PrismBandShape] = PrismCurriculumManifest.standard.shapes
        #expect(shapes.count == 5)
        for band in 0..<shapes.count {
            let shape: PrismBandShape = shapes[band]
            var produced: Int = 0
            for draw in 0..<Self.drawsPerShape {
                let index: UInt64 = UInt64(band * Self.drawsPerShape + draw)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                guard let recipe = Compiler.generate(shape, random: &random) else { continue }
                produced += 1
                Self.checkInside(recipe, shape: shape)
            }
            // The Python model gives 40, 36, 30, 27 and 29 of 40 for the clarification-2 table at this seed.
            #expect(produced >= 10, "band \(band) produced \(produced)")
        }
    }

    /// The same seed gives the same recipe and leaves the same generator state.
    @Test func generationIsDeterministic() {
        let shapes: [PrismBandShape] = PrismCurriculumManifest.standard.shapes
        for band in 0..<shapes.count {
            var first: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(band)))
            var second: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(band)))
            let a: PrismRecipe? = Compiler.generate(shapes[band], random: &first)
            let b: PrismRecipe? = Compiler.generate(shapes[band], random: &second)
            #expect(a == b)
            #expect(first == second)
        }
    }

    /// Every bound of `shape` on `recipe`, the junctions sounding at the target and the start's turn distance.
    static func checkInside(_ recipe: PrismRecipe, shape: PrismBandShape) {
        #expect(recipe.slack == shape.slack)
        #expect(recipe.idea == nil)
        #expect(recipe.note == nil)
        var adjustable: Int = 0
        var fixed: Int = 0
        for index in 0..<recipe.prisms.count {
            let prism: SpectralPrism = recipe.prisms[index]
            if prism.allowed.count >= 2 {
                adjustable += 1
                #expect(index < shape.adjustable)
                #expect(shape.listLengths.contains(prism.allowed.count))
            } else {
                fixed += 1
                #expect(prism.start == 0)
            }
        }
        #expect(adjustable == shape.adjustable)
        #expect(shape.fixed.contains(fixed))
        var through: [Int] = Array(repeating: 0, count: recipe.prisms.count)
        for voice in recipe.voices {
            for prism in voice.path where prism >= 0 && prism < through.count { through[prism] += 1 }
        }
        var shared: Int = 0
        for count in through {
            #expect(count >= 1 && count <= 2)
            if count == 2 { shared += 1 }
        }
        #expect(shape.shared.contains(shared))
        #expect(shape.junctions.contains(recipe.junctions.count))
        var rooted: Int = 0
        for junction in recipe.junctions {
            #expect(shape.kinds.contains(junction.kind))
            if junction.root != nil { rooted += 1 }
        }
        #expect(shape.fixedRoots.contains(rooted))
        #expect(shape.pairs.contains(recipe.neighbours.count))
        guard let level = build(recipe) else { return }
        #expect(recipe.target.indices.count == level.prisms.count)
        let judgement: PrismJudgement = PrismSymphonyField.judge(level, recipe.target)
        #expect(judgement.firstUnsounded == nil)
        for index in 0..<recipe.junctions.count {
            if let root = recipe.junctions[index].root {
                let roots: [Int] = judgement.junctionRoots[index].map(\.rawValue)
                let expected: [Int] = [root]
                #expect(roots == expected)
            }
        }
        let turns: Int = distance(level, from: level.startSettings.indices, to: recipe.target.indices)
        #expect(shape.turns.contains(turns))
    }

    // MARK: Repair

    @Test func repairAddsPairsUntilUnique() {
        let before: PrismRecipe = Self.pairRepairRecipe()
        guard let original = Self.build(before) else { return }
        #expect(Self.bruteSolutions(original).count == 4)
        let open: PrismBandShape = Self.repairShape(pairs: 0...3, roots: 0...0)
        var stepped: PrismRecipe = before
        let expectedCounts: [Int] = [3, 2, 1]
        for round in 0..<Compiler.maxRepairs {
            guard let next = Compiler.repairStep(stepped, shape: open) else {
                Issue.record("no repair in round \(round)")
                return
            }
            stepped = next
            guard let level = Self.build(stepped) else { return }
            #expect(Self.bruteSolutions(level).count == expectedCounts[round])
            #expect(PrismSymphonyField.judge(level, stepped.target).isSolved)
        }
        let repaired: PrismRecipe = Compiler.repair(before, shape: open)
        #expect(repaired == stepped)
        let expectedPairs: [NeighbourPair] = [Self.pair(0, 1, 2, 0), Self.pair(1, 1, 2, 0), Self.pair(0, 0, 2, 1)]
        #expect(repaired.neighbours == expectedPairs)
        #expect(open.pairs.contains(repaired.neighbours.count))
        #expect(repaired.prisms == before.prisms)
        #expect(repaired.voices == before.voices)
        #expect(repaired.junctions == before.junctions)
        #expect(repaired.target == before.target)
        #expect(repaired.slack == before.slack)
        #expect(Compiler.repair(before, shape: open) == repaired)
        guard let level = Self.build(repaired) else { return }
        switch Compiler.accept(level, target: repaired.target, turns: 2...3, slack: 3) {
        case .success(let witness):
            #expect(witness.turnCount == 3)
            Self.confirmAccepted(level, witness: witness)
        case .failure(let rejection):
            Issue.record("repaired level rejected: \(rejection.reason)")
        }
        #expect(Compiler.repairStep(repaired, shape: open) == nil)
    }

    @Test func repairStaysWithinTheShape() {
        let before: PrismRecipe = Self.pairRepairRecipe()
        let closed: PrismRecipe = Compiler.repair(before, shape: Self.repairShape(pairs: 0...0, roots: 0...0))
        #expect(closed == before)
        #expect(Self.outcome(closed, turns: 2...3) == "ambiguous")
        let two: PrismRecipe = Compiler.repair(before, shape: Self.repairShape(pairs: 0...2, roots: 0...0))
        #expect(two.neighbours.count == 2)
        #expect(Self.outcome(two, turns: 2...3) == "ambiguous")

        let rooted: PrismRecipe = Self.rootRepairRecipe()
        guard let original = Self.build(rooted) else { return }
        #expect(Self.bruteSolutions(original).count == 5)
        let repaired: PrismRecipe = Compiler.repair(rooted, shape: Self.repairShape(pairs: 0...0, roots: 0...1))
        let expectedJunctions: [ChordJunction] = [Self.junction([1, 1, 1], .minor, 4)]
        #expect(repaired.junctions == expectedJunctions)
        #expect(repaired.neighbours.isEmpty)
        #expect(Self.outcome(repaired, turns: 2...3) == "accepted")
        guard let level = Self.build(repaired), let witness = Self.acceptedWitness(repaired, level: level) else {
            return
        }
        #expect(witness.turnCount == 3)
        Self.confirmAccepted(level, witness: witness)
        let unique: PrismRecipe = Self.oneChord()
        #expect(Compiler.repair(unique, shape: Self.repairShape(pairs: 0...3, roots: 0...1)) == unique)
    }

    // MARK: Acceptance

    @Test func fixedRecipesAreAcceptedUniqueAndMinimal() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            #expect(witness.turnCount == fixture.turns)
            #expect(witness.target == fixture.recipe.target)
            #expect(witness.contrast != nil)
            Self.confirmAccepted(level, witness: witness)
        }
    }

    @Test func eachRejectionReason() {
        let base: PrismRecipe = Self.oneChord()
        #expect(Self.outcome(base, turns: 1...10) == "accepted")
        #expect(Self.outcome(Self.withStarts(base, [0, 1, 0]), turns: 1...10) == "trivial")
        #expect(Self.outcome(base, turns: 3...4) == "outOfBand")
        #expect(Self.outcome(base, turns: 1...1) == "outOfBand")
        #expect(Self.outcome(base, turns: 2...2) == "accepted")
        #expect(Self.outcome(base, turns: 1...10, slack: 48) == "accepted")
        #expect(Self.outcome(base, turns: 1...10, slack: 49) == "overBudget")
        #expect(Self.outcome(Self.withTarget(base, [1, 1, 0]), turns: 1...10) == "targetFails")
        #expect(Self.outcome(Self.withTarget(base, [0, 1]), turns: 1...10) == "targetFails")
        #expect(Self.outcome(Self.withTarget(base, [0, 4, 0]), turns: 1...10) == "targetFails")
        #expect(Self.outcome(Self.pairRepairRecipe(), turns: 1...10) == "ambiguous")

        let many: [Int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
        let wide: PrismRecipe = Self.recipe(
            [Self.prism(many, 0), Self.prism(many, 0), Self.prism(many, 0), Self.prism(many, 0),
             Self.prism([1, 2, 3, 4, 5], 0), Self.prism([1], 0)],
            [Self.voice(0, [0, 1, 2, 3]), Self.voice(0, [4]), Self.voice(0, [5])],
            [Self.junction([4, 1, 1], .major, nil)], target: [0, 0, 0, 4, 4, 0])
        guard let level = Self.build(wide) else { return }
        #expect(Self.settingCount(level) == 73_205)
        #expect(Self.outcome(wide, turns: 1...10) == "uncertified")
    }

    /// "unsolvable" and "noContrast" cannot follow the target check and the ambiguity check: a level that no setting
    /// solves fails its target first, and a level where every setting solves is trivial (and ambiguous) first.
    @Test func unreachableKeysStayFailClosed() {
        let even: PrismRecipe = Self.recipe([Self.prism([2, 4], 0), Self.prism([2, 6], 0), Self.prism([4, 8], 1)],
                                            [Self.voice(0, [0]), Self.voice(2, [1]), Self.voice(4, [2])],
                                            [Self.junction([1, 1, 1], .major, nil)], target: [0, 0, 0])
        guard let unsolvable = Self.build(even) else { return }
        #expect(Self.outcome(even, turns: 1...10) == "targetFails")
        do {
            let result: PrismSolverResult = try PrismSymphonySolver.solve(unsolvable, start: nil,
                                                                          budget: Compiler.workBudget)
            if case .unsolvable = result {} else { Issue.record("expected unsolvable, got \(result)") }
        } catch {
            Issue.record("solve refused: \(error)")
        }
        let all: PrismRecipe = Self.recipe([Self.prism([1, 2], 1)],
                                           [Self.voice(0, [0]), Self.voice(4, [0]), Self.voice(7, [0])],
                                           [Self.junction([1, 1, 1], .major, nil)], target: [0])
        guard let everything = Self.build(all) else { return }
        #expect(Self.outcome(all, turns: 1...10) == "trivial")
        do {
            let result: PrismSolverResult = try PrismSymphonySolver.solve(everything, start: nil,
                                                                          budget: Compiler.workBudget)
            if case .trivial(let witness) = result {
                #expect(witness.contrast == nil)
                #expect(witness.solvingSettings == 2)
            } else {
                Issue.record("expected trivial, got \(result)")
            }
        } catch {
            Issue.record("solve refused: \(error)")
        }
    }

    /// Seeded band 1 and 2 candidates that pass every check also pass the brute force.
    @Test func acceptedSeededCandidatesPassTheBruteForce() {
        let shapes: [PrismBandShape] = PrismCurriculumManifest.standard.shapes
        for band in 0..<min(2, shapes.count) {
            let shape: PrismBandShape = shapes[band]
            var accepted: Int = 0
            for attempt in 0..<Self.acceptAttempts where accepted < 3 {
                let index: UInt64 = UInt64(10_000 + band * 100 + attempt)
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
                switch Compiler.candidate(shape, random: &random, seen: []) {
                case .success(let found):
                    let recipe: PrismRecipe = found.value.recipe
                    let witness: PrismWitness = found.value.witness
                    guard let level = Self.build(recipe) else { continue }
                    accepted += 1
                    #expect(found.order == witness.turnCount)
                    let keyed: Level? = try? Compiler.level(from: recipe, id: Compiler.keyID, budget: 50)
                    #expect(found.fingerprint == keyed?.fingerprint)
                    #expect(found.key == Compiler.geometryKey(level))
                    #expect(shape.turns.contains(witness.turnCount))
                    #expect(witness.turnCount + recipe.slack <= 50)
                    Self.confirmAccepted(level, witness: witness)
                case .failure(let rejection):
                    let keys: Set<String> = ["noCandidate", "invalidLevel", "targetFails", "trivial", "unsolvable",
                                             "undecided", "uncertified", "ambiguous", "outOfBand", "overBudget",
                                             "noContrast", "unverified", "duplicate"]
                    #expect(keys.contains(rejection.reason))
                }
            }
            #expect(accepted >= 1, "band \(band) accepted \(accepted)")
        }
    }

    /// A candidate whose fingerprint or geometry key is already seen is a duplicate.
    @Test func seenKeysGiveDuplicates() {
        let shape: PrismBandShape = PrismCurriculumManifest.standard.shapes[0]
        for attempt in 0..<Self.acceptAttempts {
            let index: UInt64 = UInt64(20_000 + attempt)
            var first: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            guard case .success(let found) = Compiler.candidate(shape, random: &first, seen: []) else { continue }
            var byKey: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            var byFingerprint: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: index))
            let keyed: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, random: &byKey, seen: [found.key])
            let printed: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, random: &byFingerprint, seen: [found.fingerprint])
            #expect(Self.reason(keyed) == "duplicate")
            #expect(Self.reason(printed) == "duplicate")
            return
        }
        Issue.record("no accepted candidate")
    }

    /// The rejection key of a candidate result, or "accepted".
    static func reason(_ result: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection>) -> String {
        switch result {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    // MARK: Geometry key and ideas

    @Test func geometryKeyIgnoresIdAndStartsOnly() {
        let base: PrismRecipe = Self.oneChord()
        do {
            let a: Level = try Compiler.level(from: base, id: "ps-a", budget: 50)
            let b: Level = try Compiler.level(from: Self.withStarts(base, [2, 0, 0]), id: "ps-b", budget: 50)
            let minor: PrismRecipe = Self.withJunctions(base, [Self.junction([1, 1, 1], .minor, nil)])
            let rooted: PrismRecipe = Self.withJunctions(base, [Self.junction([1, 1, 1], .major, 5)])
            let c: Level = try Compiler.level(from: minor, id: "ps-a", budget: 50)
            let d: Level = try Compiler.level(from: rooted, id: "ps-a", budget: 50)
            #expect(a.fingerprint != b.fingerprint)
            #expect(Compiler.geometryKey(a) == Compiler.geometryKey(b))
            #expect(Compiler.geometryKey(a) != Compiler.geometryKey(c))
            #expect(Compiler.geometryKey(a) != Compiler.geometryKey(d))
            #expect(Compiler.geometryKey(a).count == 64)
            #expect(Compiler.key(a, budget: 50) == Compiler.geometryKey(b))
        } catch {
            Issue.record("recipe refused: \(error)")
        }
    }

    @Test func ideasFollowTheDefinitions() {
        for fixture in Self.fixtures() {
            guard let level = Self.build(fixture.recipe),
                  let witness = Self.acceptedWitness(fixture.recipe, level: level) else { continue }
            #expect(Compiler.ideas(level, witness: witness) == fixture.ideas)
            #expect(!Compiler.ideas(level, witness: witness).contains(.practice))
        }
        let still: PrismWitness = PrismWitness(target: PrismSettings(indices: [0, 1, 0]), turns: [], fewestSets: 0,
                                               solvingSettings: 1, work: 1, contrast: nil, certificate: nil)
        let back: PrismWitness = PrismWitness(target: PrismSettings(indices: [0, 1, 0]),
                                              turns: [PrismMove(prism: 1, delta: -1)], fewestSets: 1,
                                              solvingSettings: 1, work: 1, contrast: nil, certificate: nil)
        let kinds: [ChordKind] = [.major, .minor, .diminished, .suspended, .augmented, .quartal]
        let roots: [Int?] = [nil, 3, nil, nil, nil, nil]
        let added: [PrismIdea?] = [nil, .fixedRoot, .twoChords, .fixedRoot, .newChords, .newChords]
        for index in 0..<kinds.count {
            let kind: ChordKind = kinds[index]
            let root: Int? = roots[index]
            var expected: Set<PrismIdea> = [.oneChord]
            if let idea = added[index] { expected.insert(idea) }
            let recipe: PrismRecipe = Self.withJunctions(Self.oneChord(), [Self.junction([1, 1, 1], kind, root)])
            guard let level = Self.build(recipe) else { continue }
            #expect(Compiler.ideas(level, witness: still) == expected)
            var withBack: Set<PrismIdea> = expected
            withBack.insert(.turnBack)
            #expect(Compiler.ideas(level, witness: back) == withBack)
        }
    }

    // MARK: Ids, variety and band refusals

    @Test func idsVarietyAndBandRefusals() {
        #expect(Compiler.levelID(0) == "ps-001")
        #expect(Compiler.levelID(41) == "ps-042")
        #expect(Compiler.levelID(99) == "ps-100")
        let manifest: PrismCurriculumManifest = PrismCurriculumManifest.standard
        let varieties: [LevelVariety] = Compiler.plannedVariety(manifest)
        #expect(varieties.count == manifest.shapes.count * PrismCurriculumManifest.perBand)
        var bands: [Int] = []
        for index in 0..<varieties.count { bands.append(index / PrismCurriculumManifest.perBand) }
        #expect(LevelVarietyPlanner.issues(varieties, spec: Compiler.varietySpec, bands: bands).isEmpty)
        #expect(Compiler.varietySpec.scope == "r03-g03")
        let palettes: Set<String> = ["prism", "opal", "nebula", "glacier", "sunset"]
        for variety in varieties {
            #expect(palettes.contains(variety.paletteID))
            let glow: Double = variety.values["glow"] ?? -1
            let hue: Double = variety.values["hueShift"] ?? -1
            let scale: Double = variety.values["tubeScale"] ?? -1
            #expect(glow >= 0.6 && glow <= 1.0)
            #expect(hue >= -0.08 && hue <= 0.08)
            #expect(scale >= 0.8 && scale <= 1.2)
        }
        #expect(Self.bandRefusal(manifest, band: manifest.shapes.count)
                == .shape(band: manifest.shapes.count, reason: "band"))
        #expect(Self.bandRefusal(manifest, band: -1) == .shape(band: -1, reason: "band"))
    }

    /// Band 1 with turns 30 … 30 (beyond its largest distance 4) and one attempt: the first generated level (global
    /// index 2) is exhausted with one "noCandidate", the shared filler's counts passed through unchanged.
    @Test func unfillableBandReportsTheFillerCounts() {
        let standard: PrismCurriculumManifest = PrismCurriculumManifest.standard
        guard let first = standard.shapes.first else {
            Issue.record("no shapes")
            return
        }
        let impossible: PrismBandShape = PrismBandShape(
            name: first.name, adjustable: first.adjustable, listLengths: first.listLengths, fixed: first.fixed,
            shared: first.shared, junctions: first.junctions, kinds: first.kinds, fixedRoots: first.fixedRoots,
            pairs: first.pairs, turns: 30...30, slack: first.slack, attempts: 1)
        var shapes: [PrismBandShape] = standard.shapes
        shapes[0] = impossible
        let manifest: PrismCurriculumManifest
        do {
            manifest = try PrismCurriculumManifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                                   authored: standard.authored)
        } catch {
            Issue.record("manifest refused: \(error)")
            return
        }
        #expect(Self.bandRefusal(manifest, band: 0) == .exhausted(band: 0, level: 2, rejections: ["noCandidate": 1]))
    }

    /// The refusal of `compileBand`, or nil when the band compiles.
    static func bandRefusal(_ manifest: PrismCurriculumManifest, band: Int) -> PrismCurriculumError? {
        do {
            _ = try Compiler.compileBand(manifest, band: band)
            return nil
        } catch {
            return error
        }
    }
}
