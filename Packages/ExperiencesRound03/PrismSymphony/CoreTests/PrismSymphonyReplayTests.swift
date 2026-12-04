// PrismSymphonyReplayTests — feature R03-G03-02 T-R03G0302-009 and T-R03G0302-011 (agent C) (FR-R03G0302-007 … 010,
// 012; SC-R03G0302-004 … 007; clarifications 3, 5, 8 and 9; research D5, D7 … D9; contracts/prism-symphony-solver.md).
// The public checks of Prism Symphony's solver output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the small levels is accepted by `verifyCertificate`, which returns the count of
//   an independent brute force over every setting judged by `PrismSymphonyField.judge`; the triad level is proven
//   unique (1), the shared level multi-solution (3) and two levels unsolvable (0). Refused: domain sizes of another
//   level (size), a dead end naming a constraint its prefix does not decide or that holds (notViolated), a dead end
//   hiding a solving setting under every constraint number (notViolated), a removed entry (gap), a repeated entry
//   (overlap) and a dead end expanded into listed settings that do not solve (notSolved).
// - Contrast: every reported contrast is the first non-solving puzzle move from the target, its block equals the
//   play's block of the judgement, and played after the set actions and committed it gives exactly that block; the
//   minimal level reports `noContrast` and every single move from its target solves.
// - Witness checks: `verify` is true for every witness and for hand witnesses; false for a wrong turn count, the long
//   way round, a target off by one, a turn by 2 or of a fixed prism, a target needing more sets than the budget and a
//   level marked impossible. `turnActions` and `setActions` give the stated lists.
// - Replay digest: a fixed 20-action list on the puzzle fixture (5 refusals, undo, redo, restart, commits) has a
//   pinned digest; it equals `FingerprintChain.digest` of the fingerprints collected here and the SHA-256 of their
//   LF-joined text; one changed action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness turns gives `valid` with shortest equal
//   to the turn count on at least 5 small levels; `pipelineParts` gives (turns, turn count, work).
//
// Pinning rule (tasks.md T-R03G0302-011): a pinned value "RECORD" prints the computed digest and records an issue; the
// lead pins the value after two host runs agree.
//
// Levels (each at most 4,096 settings): the R03-G03-01 fixtures except the maximal one; the puzzle fixture
// (`PrismPuzzleFixture`, solved only at [3, 0, 1]); and four built here (sources and paths in their builders):
// `replay-one-up` (A ends at 8 + δ, B 4, C 7: δ = 4 at index 3 of [1 … 7] from 0, three turns up), `replay-down` (the
// same from index 6: three turns down), `replay-two` (the puzzle fixture with P2 from index 0: four turns) and
// `replay-root-dead` (sources 0, 0, 0 never sound the first junction, which depends on fixed prisms only: unsolvable
// with one dead end over the whole space; its listed pair (B, 1)–(C, 1) carries 4 and 7, so it holds at depth 0).
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PrismSymphonyCore

@Suite struct PrismSymphonyReplayTests {
    typealias Action = PrismSymphonyAction
    typealias Play = PrismSymphonyPlay
    typealias Level = PrismSymphonyLevel
    typealias Replay = PrismSymphonyReplay
    typealias Fixture = PrismPuzzleFixture
    typealias Levels = PrismSymphonyLevelTests

    /// The pinned digest of ``script()`` on ``scriptLevel()``. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs (T-R03G0302-012).
    static let pinnedDigest: String = "d510a65c76749de5a63054671174d79a60b8247192f63061007d4b9075c858a9"

    // MARK: - Levels

    /// A level with A from 8 through P0 [1 … 7] from `start`, B from 0 through P1 [4], C from 0 through P2 [7], and a
    /// C major junction (root 0) at the ends: solved exactly at P0 index 3.
    static func onePrism(id: String, start: Int, budget: Int = 10) throws -> Level {
        let prisms: [SpectralPrism] = [
            SpectralPrism(allowed: [1, 2, 3, 4, 5, 6, 7], start: start), SpectralPrism(allowed: [4], start: 0),
            SpectralPrism(allowed: [7], start: 0),
        ]
        let voices: [SpectralVoice] = [
            SpectralVoice(source: 8, path: [0]), SpectralVoice(source: 0, path: [1]),
            SpectralVoice(source: 0, path: [2]),
        ]
        let junctions: [ChordJunction] = [ChordJunction(at: [1, 1, 1], kind: .major, root: 0)]
        return try Level(id: id, prisms: prisms, voices: voices, junctions: junctions, neighbours: [], budget: budget)
    }

    /// The puzzle fixture with P2 [3, 7] from index 0: solved only at [3, 0, 1], three turns of P0 and one of P2.
    static func twoPrisms() throws -> Level {
        let prisms: [SpectralPrism] = [
            SpectralPrism(allowed: [1, 2, 3, 4, 5, 6, 7], start: 0), SpectralPrism(allowed: [4], start: 0),
            SpectralPrism(allowed: [3, 7], start: 0),
        ]
        let voices: [SpectralVoice] = [
            SpectralVoice(source: 8, path: [0]), SpectralVoice(source: 0, path: [1]),
            SpectralVoice(source: 0, path: [2]),
        ]
        let junctions: [ChordJunction] = [ChordJunction(at: [1, 1, 1], kind: .major, root: 0)]
        return try Level(id: "replay-two", prisms: prisms, voices: voices, junctions: junctions, neighbours: [],
                         budget: 10)
    }

    /// An unsolvable level decided at the root: A from 0 through P0 [1, 2], B from 0 through P1 [4], C from 0 through
    /// P2 [7]; junction 0 major at the sources (0, 0, 0 never sound), junction 1 major at the ends; the listed pair
    /// (B, 1)–(C, 1) carries 4 and 7. Constraints: 0 and 1 the junctions, 2 the pair (no implied pair).
    static func rootDead() throws -> Level {
        let prisms: [SpectralPrism] = [
            SpectralPrism(allowed: [1, 2], start: 0), SpectralPrism(allowed: [4], start: 0),
            SpectralPrism(allowed: [7], start: 0),
        ]
        let voices: [SpectralVoice] = [
            SpectralVoice(source: 0, path: [0]), SpectralVoice(source: 0, path: [1]),
            SpectralVoice(source: 0, path: [2]),
        ]
        let junctions: [ChordJunction] = [
            ChordJunction(at: [0, 0, 0], kind: .major, root: nil),
            ChordJunction(at: [1, 1, 1], kind: .major, root: nil),
        ]
        let pair: NeighbourPair = NeighbourPair(a: VoicePosition(voice: 1, k: 1), b: VoicePosition(voice: 2, k: 1))
        return try Level(id: "replay-root-dead", prisms: prisms, voices: voices, junctions: junctions,
                         neighbours: [pair], budget: 5)
    }

    /// The small levels: the R03-G03-01 fixtures but the maximal one, the puzzle fixture and the four built here.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try Levels.fixtures() where settingCount(level) <= PrismSymphonyField.digestLimit {
            result.append(level)
        }
        result.append(try Fixture.level(id: "replay-fixture", budget: 10))
        result.append(try onePrism(id: "replay-one-up", start: 0))
        result.append(try onePrism(id: "replay-down", start: 6))
        result.append(try twoPrisms())
        result.append(try rootDead())
        return result
    }

    /// The solvable small levels whose witness the tests check: the small levels not marked impossible.
    static func playableLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try smallLevels() where !level.certifiedImpossible { result.append(level) }
        return result
    }

    // MARK: - Helpers

    /// The number of settings of `level`: the product of the allowed-list lengths.
    static func settingCount(_ level: Level) -> Int {
        var total: Int = 1
        for prism in level.prisms {
            total *= prism.allowed.count
            if total > 1_000_000 { return total }
        }
        return total
    }

    /// The independent brute force: the number of settings (every prism, odometer order) the public judge solves.
    static func bruteForceCount(_ level: Level) -> Int {
        let total: Int = settingCount(level)
        var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
        var count: Int = 0
        for _ in 0..<total {
            if PrismSymphonyField.judge(level, PrismSettings(indices: indices)).isSolved { count += 1 }
            var prism: Int = level.prisms.count - 1
            while prism >= 0 {
                indices[prism] += 1
                if indices[prism] < level.prisms[prism].allowed.count { break }
                indices[prism] = 0
                prism -= 1
            }
        }
        return count
    }

    /// The solver's witness of `level` (solved or trivial), or nil.
    static func witness(_ level: Level) throws -> PrismWitness? {
        switch try PrismSymphonySolver.solve(level) {
        case .solved(let found), .trivial(let found): found
        case .unsolvable, .undecided: nil
        }
    }

    /// The certificate the solver gives for `level` (in a witness or an unsolvable result), or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        switch try PrismSymphonySolver.solve(level) {
        case .solved(let found), .trivial(let found): found.certificate
        case .unsolvable(_, let certificate): certificate
        case .undecided: nil
        }
    }

    /// A witness of `target` and `turns` with placeholder counts, no contrast and no certificate.
    static func handWitness(target: PrismSettings, turns: [PrismMove]) -> PrismWitness {
        PrismWitness(target: target, turns: turns, fewestSets: 0, solvingSettings: 1, work: 1, contrast: nil,
                     certificate: nil)
    }

    /// `witness` with its target and turns replaced, every other field kept.
    static func rebuilt(_ witness: PrismWitness, target: PrismSettings, turns: [PrismMove]) -> PrismWitness {
        PrismWitness(target: target, turns: turns, fewestSets: witness.fewestSets,
                     solvingSettings: witness.solvingSettings, work: witness.work, contrast: witness.contrast,
                     certificate: witness.certificate)
    }

    /// The refusal of `certificate` for `level`, or nil when it is accepted.
    static func refusal(_ level: Level, _ certificate: ProductRefutation) -> RefutationError? {
        do {
            _ = try Replay.verifyCertificate(level, certificate)
            return nil
        } catch {
            return error
        }
    }

    /// Whether `error` is a `notViolated` refusal.
    static func isNotViolated(_ error: RefutationError?) -> Bool {
        if case .notViolated = error { return true }
        return false
    }

    /// The values of an entry: a dead end's prefix or a solution's setting.
    static func values(_ entry: RefutationEntry) -> [Int] {
        switch entry {
        case .deadEnd(let prefix, _): prefix
        case .solution(let setting): setting
        }
    }

    /// Every full setting that starts with `prefix`, in odometer order over the remaining domains.
    static func expanded(_ prefix: [Int], sizes: [Int]) -> [[Int]] {
        var tail: [Int] = Array(repeating: 0, count: sizes.count - prefix.count)
        var result: [[Int]] = []
        while true {
            result.append(prefix + tail)
            var position: Int = tail.count - 1
            while position >= 0 {
                tail[position] += 1
                if tail[position] < sizes[prefix.count + position] { break }
                tail[position] = 0
                position -= 1
            }
            if position < 0 { return result }
        }
    }

    /// The number of constraints of `level`: junctions, listed pairs, implied pairs.
    static func constraintCount(_ level: Level) -> Int {
        level.junctions.count + level.neighbours.count + level.impliedPairs.count
    }

    // MARK: - Certificates (T-R03G0302-009)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        for level in try Self.smallLevels() {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let expected: Int = Self.bruteForceCount(level)
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == expected, "\(level.id): proven count")
            if let found = try Self.witness(level) {
                #expect(found.solvingSettings == expected, "\(level.id): solving settings")
                #expect(found.isUnique == (expected == 1), "\(level.id): uniqueness flag")
            } else {
                #expect(expected == 0, "\(level.id): no witness only when nothing solves")
            }
            checked += 1
        }
        #expect(checked >= 12)
    }

    @Test func uniqueMultiAndUnsolvableAreProven() throws {
        let triad: Level = try Levels.base(id: "ps-01-triad")
        let shared: Level = try Levels.shared(id: "ps-03-shared")
        let dead: Level = try Self.rootDead()
        let cases: [(Level, Int)] = [(triad, 1), (shared, 3), (dead, 0)]
        for (level, count) in cases {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
            #expect(certificate.solutions.count == count, "\(level.id): listed solutions")
        }
        let expectedDead: [RefutationEntry] = [.deadEnd(prefix: [], constraint: 0)]
        let deadEntries: [RefutationEntry] = try Self.certificate(dead)?.entries ?? []
        #expect(deadEntries == expectedDead)
    }

    @Test func dependenciesAreComputedFromThePaths() throws {
        let triad: Level = try Levels.base(id: "ps-01-triad")
        let triadExpected: [[Int]] = [[0, 1, 2], [0, 1, 2, 3]]
        #expect(Replay.dependencies(triad) == triadExpected)
        let dead: Level = try Self.rootDead()
        let deadExpected: [[Int]] = [[], [0], []]
        #expect(Replay.dependencies(dead) == deadExpected)
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let triad: Level = try Levels.base(id: "ps-01-triad")
        guard let certificate = try Self.certificate(triad) else {
            Issue.record("no triad certificate")
            return
        }
        let other: Level = try Self.rootDead()
        let error: RefutationError? = Self.refusal(other, certificate)
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
    }

    @Test func deadEndWhoseConstraintHoldsIsRefused() throws {
        let dead: Level = try Self.rootDead()
        let sizes: [Int] = [2]
        // Constraint 1 depends on P0, which the empty prefix leaves unassigned; constraint 2 is decided at the root
        // and holds (4 ≠ 7); constraint 3 does not exist.
        for constraint in [1, 2, 3, -1] {
            let tampered: ProductRefutation = ProductRefutation(
                domainSizes: sizes, entries: [.deadEnd(prefix: [], constraint: constraint)])
            let error: RefutationError? = Self.refusal(dead, tampered)
            #expect(error == RefutationError.notViolated(entry: 0), "constraint \(constraint)")
        }
        let triad: Level = try Levels.base(id: "ps-01-triad")
        guard let certificate = try Self.certificate(triad),
              case .deadEnd(let prefix, _) = certificate.entries.first else {
            Issue.record("the triad certificate starts with a dead end")
            return
        }
        #expect(prefix.count == 3)
        var entries: [RefutationEntry] = certificate.entries
        entries[0] = .deadEnd(prefix: prefix, constraint: 1)
        let tampered: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes, entries: entries)
        #expect(Self.refusal(triad, tampered) == RefutationError.notViolated(entry: 0))
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        for level in [try Levels.base(id: "ps-01-triad"), try Levels.shared(id: "ps-03-shared")] {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let n: Int = certificate.domainSizes.count
            guard let solution = certificate.solutions.first, n >= 1 else {
                Issue.record("\(level.id): a listed solution")
                continue
            }
            let block: [Int] = Array(solution[0..<(n - 1)])
            var first: Int = -1
            var kept: [RefutationEntry] = []
            for (index, entry) in certificate.entries.enumerated() {
                let entryValues: [Int] = Self.values(entry)
                if entryValues.count == n && Array(entryValues[0..<(n - 1)]) == block {
                    if first < 0 { first = index }
                    continue
                }
                kept.append(entry)
            }
            #expect(first >= 0, "\(level.id): the solution's block")
            if first < 0 { continue }
            for constraint in 0...Self.constraintCount(level) {
                var entries: [RefutationEntry] = kept
                entries.insert(.deadEnd(prefix: block, constraint: constraint), at: first)
                let tampered: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                    entries: entries)
                let error: RefutationError? = Self.refusal(level, tampered)
                #expect(error == RefutationError.notViolated(entry: first), "\(level.id): constraint \(constraint)")
            }
        }
    }

    @Test func gapIsRefused() throws {
        let triad: Level = try Levels.base(id: "ps-01-triad")
        guard let certificate = try Self.certificate(triad) else {
            Issue.record("no triad certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        var entries: [RefutationEntry] = certificate.entries
        entries.remove(at: 1)
        let error: RefutationError? = Self.refusal(triad, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                            entries: entries))
        if case .gap = error {} else { Issue.record("expected a gap, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.gap")
    }

    @Test func overlapIsRefused() throws {
        let triad: Level = try Levels.base(id: "ps-01-triad")
        guard let certificate = try Self.certificate(triad) else {
            Issue.record("no triad certificate")
            return
        }
        var entries: [RefutationEntry] = certificate.entries
        entries.insert(entries[1], at: 2)
        let error: RefutationError? = Self.refusal(triad, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                            entries: entries))
        if case .overlap = error {} else { Issue.record("expected an overlap, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.overlap")
    }

    @Test func unsolvedListedSolutionIsRefused() throws {
        let triad: Level = try Levels.base(id: "ps-01-triad")
        guard let certificate = try Self.certificate(triad) else {
            Issue.record("no triad certificate")
            return
        }
        var index: Int = -1
        var prefix: [Int] = []
        for (position, entry) in certificate.entries.enumerated() {
            if case .deadEnd(let found, _) = entry {
                index = position
                prefix = found
                break
            }
        }
        #expect(index >= 0)
        if index < 0 { return }
        var entries: [RefutationEntry] = certificate.entries
        entries.remove(at: index)
        var insert: Int = index
        for setting in Self.expanded(prefix, sizes: certificate.domainSizes) {
            entries.insert(.solution(setting), at: insert)
            insert += 1
        }
        let error: RefutationError? = Self.refusal(triad, ProductRefutation(domainSizes: certificate.domainSizes,
                                                                            entries: entries))
        #expect(error == RefutationError.notSolved(entry: index))
        #expect(error?.reasonCode == "vc.refutation.notSolved")
    }

    // MARK: - Contrast (T-R03G0302-009)

    @Test func contrastIsTheFirstFailingMoveWithItsBlock() throws {
        var blocked: Int = 0
        for level in try Self.playableLevels() {
            guard let found = try Self.witness(level), let contrast = found.contrast else { continue }
            let puzzle: PrismSymphonyPuzzle = PrismSymphonyPuzzle(level: level)
            var firstFailing: PrismMove? = nil
            for move in puzzle.moves(in: found.target) {
                guard let next = puzzle.apply(move, to: found.target) else { continue }
                if !puzzle.isSolved(next) {
                    firstFailing = move
                    break
                }
            }
            #expect(firstFailing == contrast.move, "\(level.id): first failing move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is a legal move")
                continue
            }
            let judged: PrismBlock = Play.block(of: PrismSymphonyField.judge(level, moved))
            #expect(judged == contrast.block, "\(level.id): block of the judgement")

            var actions: [Action] = Replay.setActions(level, witness: found)
            actions.removeLast()
            let n: Int = actions.count
            actions.append(.turn(prism: contrast.move.prism, by: contrast.move.delta, tick: n))
            actions.append(.commit(tick: n + 1))
            var play: Play = Play(level: level)
            var refused: Int = 0
            for action in actions {
                if case .failure = play.apply(action) { refused += 1 }
            }
            if n + 1 < level.budget {
                #expect(refused == 0, "\(level.id): every action accepted")
                #expect(play.state.status == .blocked(contrast.block), "\(level.id): blocked by the contrast")
                blocked += 1
            } else {
                #expect(play.state.status != .solved, "\(level.id): the contrast never solves")
            }
        }
        #expect(blocked >= 6)
    }

    @Test func minimalLevelHasNoContrast() throws {
        let level: Level = try Levels.minimal()
        guard let found = try Self.witness(level) else {
            Issue.record("the minimal level is solvable")
            return
        }
        #expect(found.contrast == nil)
        let puzzle: PrismSymphonyPuzzle = PrismSymphonyPuzzle(level: level)
        var moves: Int = 0
        for move in puzzle.moves(in: found.target) {
            guard let next = puzzle.apply(move, to: found.target) else {
                Issue.record("move \(move) is legal")
                continue
            }
            #expect(puzzle.isSolved(next), "move \(move) still solves")
            moves += 1
        }
        #expect(moves == 2)
    }

    // MARK: - Witness checks (T-R03G0302-009)

    @Test func everyWitnessVerifies() throws {
        var verified: Int = 0
        for level in try Self.playableLevels() {
            guard let found = try Self.witness(level) else { continue }
            var changed: Int = 0
            for prism in 0..<level.prisms.count
            where found.target.indices[prism] != level.startSettings.indices[prism] {
                changed += 1
            }
            #expect(changed >= found.fewestSets, "\(level.id): fewest sets is a minimum")
            #expect(Replay.verify(level, witness: found) == (changed <= level.budget), "\(level.id): verify")
            if changed <= level.budget { verified += 1 }
            if found.turnCount <= level.budget {
                var play: Play = Play(level: level)
                var refused: Int = 0
                for action in Replay.turnActions(for: found) {
                    if case .failure = play.apply(action) { refused += 1 }
                }
                #expect(refused == 0, "\(level.id): turns accepted")
                #expect(play.state.status == .solved, "\(level.id): turns solve")
            }
        }
        #expect(verified >= 9)
    }

    @Test func handWitnessesVerifyAndTamperedOnesDoNot() throws {
        let up: PrismMove = PrismMove(prism: 0, delta: 1)
        let down: PrismMove = PrismMove(prism: 0, delta: -1)
        let target: PrismSettings = PrismSettings(indices: [3, 0, 0])
        let oneUp: Level = try Self.onePrism(id: "replay-one-up", start: 0)
        #expect(Replay.verify(oneUp, witness: Self.handWitness(target: target, turns: [up, up, up])))
        let short: PrismWitness = Self.handWitness(target: target, turns: [up, up])
        #expect(!Replay.verify(oneUp, witness: short), "a turn missing")
        let extra: PrismWitness = Self.handWitness(target: target, turns: [up, up, up, up, down])
        #expect(!Replay.verify(oneUp, witness: extra), "a wrong turn count")
        let double: PrismWitness = Self.handWitness(target: target, turns: [PrismMove(prism: 0, delta: 2), up])
        #expect(!Replay.verify(oneUp, witness: double), "a turn by 2")
        let fixed: PrismWitness = Self.handWitness(target: target, turns: [up, up, PrismMove(prism: 1, delta: 1)])
        #expect(!Replay.verify(oneUp, witness: fixed), "a turn of a fixed prism")
        let offByOne: PrismWitness = Self.handWitness(target: PrismSettings(indices: [4, 0, 0]),
                                                      turns: [up, up, up])
        #expect(!Replay.verify(oneUp, witness: offByOne), "a target off by one")
        let downLevel: Level = try Self.onePrism(id: "replay-down", start: 6)
        #expect(Replay.verify(downLevel, witness: Self.handWitness(target: target, turns: [down, down, down])))
        let longWay: PrismWitness = Self.handWitness(target: target, turns: [up, up, up, up])
        #expect(!Replay.verify(downLevel, witness: longWay), "the long way round")
        let wrongSize: PrismWitness = Self.handWitness(target: PrismSettings(indices: [3, 0]), turns: [up, up, up])
        #expect(!Replay.verify(oneUp, witness: wrongSize), "a target of the wrong size")
    }

    @Test func tamperedSolverWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.playableLevels() {
            guard let found = try Self.witness(level), !found.turns.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var turns: [PrismMove] = found.turns
            turns.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, turns: turns)),
                    "\(level.id): one turn removed")
            var target: PrismSettings = found.target
            let prism: Int = found.turns[0].prism
            target.indices[prism] = (target.indices[prism] + 1) % level.prisms[prism].allowed.count
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, turns: found.turns)),
                    "\(level.id): target off by one")
            tampered += 1
        }
        #expect(tampered >= 6)
    }

    @Test func targetBeyondTheBudgetDoesNotVerify() throws {
        // The triad's only solving setting changes three prisms from the start: 3 sets.
        let tight: Level = try Levels.base(id: "replay-tight", budget: 2)
        guard let found = try Self.witness(tight) else {
            Issue.record("the triad is solvable")
            return
        }
        #expect(found.fewestSets == 3)
        #expect(found.fewestSets > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        let roomy: Level = try Levels.base(id: "replay-tight", budget: 3)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let marked: Level = try Levels.base(id: "ps-08-impossible", impossible: true)
        let witness: PrismWitness = Self.handWitness(
            target: PrismSettings(indices: [1, 1, 1, 0, 0, 0]),
            turns: [PrismMove(prism: 0, delta: 1), PrismMove(prism: 1, delta: 1), PrismMove(prism: 2, delta: 1)])
        #expect(!Replay.verify(marked, witness: witness))
        let plain: Level = try Levels.base(id: "ps-01-triad")
        #expect(Replay.verify(plain, witness: witness))
    }

    @Test func actionListsAreAsStated() throws {
        let triad: Level = try Levels.base(id: "ps-01-triad")
        let turns: [PrismMove] = [
            PrismMove(prism: 0, delta: 1), PrismMove(prism: 2, delta: -1), PrismMove(prism: 3, delta: 1),
        ]
        let witness: PrismWitness = Self.handWitness(target: PrismSettings(indices: [1, 0, 2, 1, 0, 0]), turns: turns)
        let turnExpected: [Action] = [
            .turn(prism: 0, by: 1, tick: 0), .turn(prism: 2, by: -1, tick: 1), .turn(prism: 3, by: 1, tick: 2),
            .commit(tick: 3),
        ]
        #expect(Replay.turnActions(for: witness) == turnExpected)
        let setExpected: [Action] = [
            .set(prism: 0, index: 1, tick: 0), .set(prism: 2, index: 2, tick: 1), .set(prism: 3, index: 1, tick: 2),
            .commit(tick: 3),
        ]
        #expect(Replay.setActions(triad, witness: witness) == setExpected)
        let none: PrismWitness = Self.handWitness(target: triad.startSettings, turns: [])
        let commitOnly: [Action] = [.commit(tick: 0)]
        #expect(Replay.turnActions(for: none) == commitOnly)
        #expect(Replay.setActions(triad, witness: none) == commitOnly)
    }

    // MARK: - Replay digest (T-R03G0302-011)

    /// The level of the digest script: the puzzle fixture with a budget of 6 moves.
    static func scriptLevel() throws -> Level {
        try Fixture.level(id: "replay-script", budget: 6)
    }

    /// The fixed 20 actions (comments give the expected settings, moves and status; 5 are refused).
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.turn(prism: 0, by: 1, tick: 0))       // [1, 0, 1], 1 move
        s.append(.turn(prism: 0, by: 1, tick: 1))       // [2, 0, 1], 2 moves
        s.append(.turn(prism: 0, by: 2, tick: 2))       // refused: invalid amount
        s.append(.turn(prism: 1, by: 1, tick: 2))       // refused: fixed prism
        s.append(.set(prism: 0, index: 3, tick: 2))     // [3, 0, 1], 3 moves
        s.append(.turn(prism: 2, by: 1, tick: 1))       // refused: stale tick
        s.append(.undo(tick: 3))                        // [2, 0, 1], 2 moves
        s.append(.redo(tick: 3))                        // [3, 0, 1], 3 moves
        s.append(.commit(tick: 4))                      // solved
        s.append(.turn(prism: 0, by: 1, tick: 5))       // refused: level ended
        s.append(.undo(tick: 5))                        // [3, 0, 1], 3 moves, playing
        s.append(.turn(prism: 2, by: 1, tick: 6))       // [3, 0, 0], 4 moves
        s.append(.commit(tick: 7))                      // blocked: junction 0 ({0, 4, 3} is not C major)
        s.append(.restart(tick: 8))                     // [0, 0, 1], 0 moves
        s.append(.undo(tick: 9))                        // [3, 0, 0], 4 moves, blocked
        s.append(.redo(tick: 9))                        // [0, 0, 1], 0 moves, playing
        s.append(.set(prism: 0, index: 7, tick: 10))    // refused: index out of range
        s.append(.turn(prism: 0, by: -1, tick: 10))     // [6, 0, 1], 1 move
        s.append(.set(prism: 0, index: 3, tick: 11))    // [3, 0, 1], 2 moves
        s.append(.commit(tick: 12))                     // solved
        return s
    }

    /// The fingerprints of a fresh play of `level`, then after each action, collected here.
    static func fingerprints(_ level: Level, actions: [Action]) -> [String] {
        var play: Play = Play(level: level)
        var lines: [String] = [play.state.fingerprint]
        for action in actions {
            _ = play.apply(action)
            lines.append(play.state.fingerprint)
        }
        return lines
    }

    @Test func scriptHasRefusalsUndoRedoAndRestart() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: [Int] = []
        var statuses: [PrismStatus] = []
        for index in 0..<actions.count {
            if case .failure = play.apply(actions[index]) { refused.append(index) }
            statuses.append(play.state.status)
        }
        let expectedRefused: [Int] = [2, 3, 5, 9, 16]
        #expect(refused == expectedRefused)
        #expect(statuses[8] == .solved)
        #expect(statuses[12] == .blocked(.unsoundedChord(junction: 0)))
        #expect(play.state.status == .solved)
        #expect(play.state.settings == Fixture.settings(3, 1))
        #expect(play.state.movesSpent == 2)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try Self.scriptLevel()
        let hash: String = Replay.digest(level, actions: Self.script())
        if Self.pinnedDigest == "RECORD" {
            print("PrismSymphonyReplayTests pin digest: \(hash)")
            Issue.record("replay digest not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        let lines: [String] = Self.fingerprints(level, actions: actions)
        #expect(lines.count == 21)
        #expect(value == FingerprintChain.digest(lines))
        var text: String = ""
        for line in lines {
            #expect(line.count == 64)
            text += line + "\n"
        }
        #expect(value == StableHash.sha256Hex(Array(text.utf8)))
        #expect(value.count == 64)
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).state.fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try Self.scriptLevel()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        #expect(Replay.digest(level, actions: actions) == first)
        var changed: [Action] = actions
        changed[0] = .turn(prism: 0, by: -1, tick: 0)
        #expect(Replay.digest(level, actions: changed) != first)
        var lastChanged: [Action] = actions
        lastChanged[18] = .set(prism: 0, index: 2, tick: 11)
        #expect(Replay.digest(level, actions: lastChanged) != first)
    }

    // MARK: - Shared pipeline (T-R03G0302-011)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        for level in try Self.playableLevels() {
            guard let found = try Self.witness(level), found.turnCount >= 1 else { continue }
            let rules: PrismSymphonyPuzzle = PrismSymphonyPuzzle(level: level)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.turnCount)
            let puzzle: PuzzleLevel<PrismSymphonyPuzzle> = try PuzzleLevel<PrismSymphonyPuzzle>(
                rulesID: rules.rulesID, start: level.startSettings, solution: found.turns, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzle, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.turnCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.turnCount { certified += 1 }
        }
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryTurnsCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.playableLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [PrismMove], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.turns, "\(level.id): solution")
            #expect(parts.shortest == found.turnCount, "\(level.id): shortest")
            #expect(parts.shortest == found.turns.count, "\(level.id): shortest is the turn count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked >= 9)
    }
}

// MARK: - The solver's small levels through the same proofs (T-R03G0302-019; SC-R03G0302-001, 004, 005)

extension PrismSymphonyReplayTests {
    /// Every one of the solver tests' 22 small levels: the certificate proves the brute-force count from the level
    /// alone, every witness verifies and its turns replay to solved, and every contrast blocks on commit.
    @Test func solverSmallLevelsPassEveryProof() throws {
        var certified: Int = 0
        var verified: Int = 0
        var blocked: Int = 0
        for level in try PrismSymphonySolverTests.smallLevels() {
            let expected: Int = Self.bruteForceCount(level)
            if let certificate = try Self.certificate(level) {
                let proven: Int = try Replay.verifyCertificate(level, certificate)
                #expect(proven == expected, "\(level.id): proven count")
                certified += 1
            } else {
                Issue.record("\(level.id): no certificate")
            }
            guard let found = try Self.witness(level) else {
                #expect(expected == 0, "\(level.id): no witness only when nothing solves")
                continue
            }
            #expect(found.solvingSettings == expected, "\(level.id): solving settings")
            if level.certifiedImpossible { continue }
            #expect(Replay.verify(level, witness: found), "\(level.id): verify")
            var play: Play = Play(level: level)
            var refused: Int = 0
            for action in Replay.turnActions(for: found) {
                if case .failure = play.apply(action) { refused += 1 }
            }
            #expect(refused == 0, "\(level.id): turns accepted")
            #expect(play.state.status == .solved, "\(level.id): turns solve")
            verified += 1
            guard let contrast = found.contrast else { continue }
            var actions: [Action] = Replay.setActions(level, witness: found)
            actions.removeLast()
            let n: Int = actions.count
            actions.append(.turn(prism: contrast.move.prism, by: contrast.move.delta, tick: n))
            actions.append(.commit(tick: n + 1))
            var contrasted: Play = Play(level: level)
            var contrastRefused: Int = 0
            for action in actions {
                if case .failure = contrasted.apply(action) { contrastRefused += 1 }
            }
            #expect(contrastRefused == 0, "\(level.id): contrast actions accepted")
            #expect(contrasted.state.status == .blocked(contrast.block), "\(level.id): blocked by the contrast")
            blocked += 1
        }
        #expect(certified == 22)
        #expect(verified >= 15)
        #expect(blocked >= 10)
    }
}
