// StarlightSurveyorsPuzzleTests — feature 541 (R02-G25-01) T-R02G2501-005 (agent C; research R15, spec clarification
// Q5). The R02-F23 puzzle contract of Starlight Surveyors: the rules id and the start position; a constructed level's
// known move sequence, applied move by move, is solved and nothing before its last lock is; the legal moves in the
// order of research R15 (turn x −1, x +1, y −1, y +1, z −1, z +1, zoom −1, zoom +1, lock) compared with an independent
// enumeration written from data-model.md's action rules; all nine at once on a level that allows them; at most 9;
// refusals (an axis not turnable, y beyond ±17, either end of the zoom list, no action left for turns and zooms, a lock
// with every checkpoint locked; a lock never checks the budget); x and z wrapping; determinism, coding; and agreement
// with the play on 200 seeded walks (seed 2_541 + quarter, four quarters of 50): every move the puzzle accepts the play
// accepts in `playing` from the same pose, locks and actions spent with the same result, every move it refuses the
// play refuses without a change, refused moves are never listed, and the goal test equals the play's commit outcome.
// The levels are built here from the contract only (stars placed with `StarlightSurveyorsSky.basis` and `camera` at
// each checkpoint pose of a random walk from the start, a lens around each projection), seed 2_541, bounded retries.
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

@Suite struct StarlightSurveyorsPuzzleTests {
    typealias Puzzle = StarlightSurveyorsPuzzle
    typealias Position = StarlightSurveyorsPuzzle.Position
    typealias Move = StarlightSurveyorsMove
    typealias Action = StarlightSurveyorsAction
    typealias Axis = StarlightSurveyorsAxis
    typealias Step = StarlightSurveyorsStep
    typealias Pose = StarlightSurveyorsPose
    typealias Star = StarlightSurveyorsStar
    typealias Lens = StarlightSurveyorsLens
    typealias Pair = StarlightSurveyorsPair
    typealias Level = StarlightSurveyorsLevel
    typealias Sky = StarlightSurveyorsSky
    typealias Play = StarlightSurveyorsPlay

    /// A constructed level with its known move sequence (turns and zooms to each checkpoint pose, then a lock).
    struct Built: Sendable {
        /// The level.
        let level: Level
        /// The moves from the start that lock every checkpoint at a winning pose.
        let winning: [Move]
        /// The locked poses the winning moves reach, in lock order.
        let poses: [Pose]
    }

    /// The fixture seed of the feature.
    static let seed: UInt64 = 2_541
    /// The seven zoom settings in quarters.
    static let quarters: [Int] = [4, 5, 6, 8, 10, 12, 16]
    /// The R15 order written out by hand.
    static let order: [Move] = [.turn(.x, .down), .turn(.x, .up), .turn(.y, .down), .turn(.y, .up),
                                .turn(.z, .down), .turn(.z, .up), .zoom(.down), .zoom(.up), .lock]

    /// The constructed levels of the feature seed.
    static let fixtures: [Built] = all(count: 40, seed: seed, nine: false)
    /// Levels whose start allows all nine moves: every axis turnable, y at 0, zoom 8 inside [4, 8, 16].
    static let nineFixtures: [Built] = all(count: 4, seed: seed + 7, nine: true)

    /// `count` levels from `seed` (fewer only if the bounded number of draws runs out).
    static func all(count: Int, seed: UInt64, nine: Bool) -> [Built] {
        var random = SeededRandom(seed: seed)
        var built: [Built] = []
        var draws: Int = 0
        while built.count < count && draws < count * 40 {
            draws += 1
            if let level = build(&random, index: built.count, nine: nine) { built.append(level) }
        }
        return built
    }

    /// The turns and zooms a pose allows by data-model.md (budget aside), in the order of research R15.
    static func steps(_ pose: Pose, turnable: [Axis], zooms: [Int]) -> [Move] {
        var moves: [Move] = []
        let axes: [Axis] = [.x, .y, .z]
        for axis in axes where turnable.contains(axis) {
            if axis == .y {
                if pose.y - 1 >= -17 { moves.append(.turn(.y, .down)) }
                if pose.y + 1 <= 17 { moves.append(.turn(.y, .up)) }
            } else {
                moves.append(.turn(axis, .down))
                moves.append(.turn(axis, .up))
            }
        }
        if let index = zooms.firstIndex(of: pose.zoom) {
            if index > 0 { moves.append(.zoom(.down)) }
            if index < zooms.count - 1 { moves.append(.zoom(.up)) }
        }
        return moves
    }

    /// The pose after an allowed turn or zoom, by hand: x and z wrap modulo 72; a lock keeps the pose.
    static func posed(_ move: Move, from pose: Pose, zooms: [Int]) -> Pose {
        switch move {
        case .turn(let axis, let step):
            let delta: Int = step == .up ? 1 : -1
            switch axis {
            case .x: return Pose(x: ((pose.x + delta) % 72 + 72) % 72, y: pose.y, z: pose.z, zoom: pose.zoom)
            case .y: return Pose(x: pose.x, y: pose.y + delta, z: pose.z, zoom: pose.zoom)
            case .z: return Pose(x: pose.x, y: pose.y, z: ((pose.z + delta) % 72 + 72) % 72, zoom: pose.zoom)
            }
        case .zoom(let step):
            let index: Int = zooms.firstIndex(of: pose.zoom) ?? 0
            return Pose(x: pose.x, y: pose.y, z: pose.z, zoom: zooms[index + (step == .up ? 1 : -1)])
        case .lock:
            return pose
        }
    }

    /// An independent enumeration of the legal moves from data-model.md's action rules: turns and zooms with an
    /// action left, then a lock with a checkpoint left.
    static func handMoves(_ state: Position, level: Level) -> [Move] {
        var moves: [Move] = []
        if state.actionsSpent >= 0 && state.actionsSpent < level.budget {
            moves = steps(state.pose, turnable: level.turnable, zooms: level.zooms)
        }
        if state.locks.count < level.checkpoints.count { moves.append(.lock) }
        return moves
    }

    /// Whether `moves` follow the order of research R15 strictly.
    static func inOrder(_ moves: [Move]) -> Bool {
        var last: Int = -1
        for move in moves {
            guard let rank = order.firstIndex(of: move), rank > last else { return false }
            last = rank
        }
        return true
    }

    /// A star whose camera point at the basis is near `target` (both orientations of the basis are tried and the one
    /// giving the deeper camera point kept, so the construction leans on `camera` alone), or nil.
    static func star(toward target: [Int], basis: [[Int]], kind: Star.Kind) -> Star? {
        var best: Star? = nil
        var bestDepth: Int = Int.min
        for transposed in [false, true] {
            var w: [Int] = [0, 0, 0]
            for i in 0..<3 {
                var sum: Int = 0
                for j in 0..<3 { sum += (transposed ? basis[j][i] : basis[i][j]) * target[j] }
                w[i] = Sky.rounded(sum, by: Sky.scale)
            }
            if w[0] == 0 && w[1] == 0 && w[2] == 0 { continue }
            if abs(w[0]) > 1_024 || abs(w[1]) > 1_024 || abs(w[2]) > 1_024 { continue }
            let candidate = Star(x: w[0], y: w[1], z: w[2], kind: kind)
            let depth: Int = Sky.camera(candidate, basis: basis).z
            if depth > bestDepth {
                bestDepth = depth
                best = candidate
            }
        }
        return best
    }

    /// One constructed level, or nil when a draw fails (the caller retries a bounded number of times).
    static func build(_ random: inout SeededRandom, index: Int, nine: Bool) -> Built? {
        let axes: [Axis] = [.x, .y, .z]
        var turnable: [Axis] = []
        var zooms: [Int] = []
        if nine {
            turnable = axes
            zooms = [4, 8, 16]
        } else {
            for axis in axes where random.int(0...2) > 0 { turnable.append(axis) }
            if turnable.isEmpty { turnable.append(axes[random.int(0...2)]) }
            for quarter in quarters where random.int(0...1) == 0 { zooms.append(quarter) }
            if zooms.isEmpty { zooms.append(quarters[random.int(0...6)]) }
        }
        let zoom: Int = nine ? 8 : zooms[random.int(0...(zooms.count - 1))]
        let startX: Int = random.int(0...71)
        let startY: Int = nine ? 0 : random.int(-17...17)
        let startZ: Int = random.int(0...71)
        let start = Pose(x: startX, y: startY, z: startZ, zoom: zoom)
        let count: Int = random.int(1...3)
        var pose: Pose = start
        var poses: [Pose] = []
        var winning: [Move] = []
        var spent: Int = 0
        for _ in 0..<count {
            let walk: Int = random.int(1...3)
            for _ in 0..<walk {
                let options: [Move] = steps(pose, turnable: turnable, zooms: zooms)
                if options.isEmpty { break }
                let move: Move = options[random.int(0...(options.count - 1))]
                pose = posed(move, from: pose, zooms: zooms)
                winning.append(move)
                spent += 1
            }
            poses.append(pose)
            winning.append(.lock)
        }
        let budget: Int = min(24, max(1, spent + random.int(0...4)))
        let near: Int = random.int(1...256)
        var stars: [Star] = []
        var lenses: [Lens] = []
        var checkpoints: [[Pair]] = []
        for (k, locked) in poses.enumerated() {
            let basis: [[Int]] = Sky.basis(locked)
            let depth: Int = random.int(500...800)
            let reach: Int = depth / 10
            let target: [Int] = [random.int(-reach...reach), random.int(-reach...reach), depth]
            guard let designated = star(toward: target, basis: basis, kind: .designated) else { return nil }
            let camera: StarlightSurveyorsCamera = Sky.camera(designated, basis: basis)
            let d: Int = camera.z
            let q: Int = locked.zoom
            guard d > near && q * abs(camera.x) <= 4 * d && q * abs(camera.y) <= 4 * d else { return nil }
            let lensX: Int = 64 * q * camera.x / d
            let lensY: Int = 64 * q * camera.y / d
            let radius: Int = random.int(8...40)
            guard abs(lensX) + radius <= 256 && abs(lensY) + radius <= 256 else { return nil }
            stars.append(designated)
            lenses.append(Lens(x: lensX, y: lensY, radius: radius))
            checkpoints.append([Pair(star: k, lens: k)])
        }
        var plain: [Int] = [random.int(-1_024...1_024), random.int(-1_024...1_024), random.int(-1_024...1_024)]
        if plain[0] == 0 && plain[1] == 0 && plain[2] == 0 { plain[2] = 1 }
        stars.append(Star(x: plain[0], y: plain[1], z: plain[2], kind: .plain))
        let made: Level? = try? Level(id: "starlight-surveyors-puzzle-\(index)", seed: seed + UInt64(index),
                                      difficulty: random.int(1...5), stars: stars, lenses: lenses, near: near,
                                      zooms: zooms, zoom: zoom, start: (x: startX, y: startY, z: startZ),
                                      turnable: turnable, checkpoints: checkpoints, budget: budget,
                                      tutorial: random.int(0...1) == 0)
        guard let level = made, let last = poses.last else { return nil }
        guard Sky.report(level, pose: last, locks: poses).wins else { return nil }
        return Built(level: level, winning: winning, poses: poses)
    }

    /// A play of `level` in stage `playing`.
    static func playing(_ level: Level) throws -> Play {
        var play = Play(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// `play` after the action `move` stands for, or nil when the play refuses it (a refusal must leave it unchanged).
    static func played(_ move: Move, on play: Play) -> Play? {
        var trial: Play = play
        if (try? trial.apply(Puzzle.action(move), expecting: trial.fingerprint)) == nil {
            #expect(trial == play, "refused \(move) changed the play")
            return nil
        }
        return trial
    }

    @Test func rulesIDStartAndGoal() throws {
        #expect(Self.fixtures.count >= 20)
        #expect(Self.nineFixtures.count >= 1)
        for built in Self.fixtures {
            let rules = Puzzle(level: built.level)
            #expect(rules.rulesID == "r02-g25-starlight-surveyors")
            #expect(rules.initialState == Position(pose: built.level.start, locks: [], actionsSpent: 0))
            #expect(!rules.isSolved(rules.initialState))
            // Every checkpoint locked at the winning poses is solved; one lock short is not.
            #expect(rules.isSolved(Position(pose: built.poses[built.poses.count - 1], locks: built.poses,
                                            actionsSpent: 0)))
            let short: [Pose] = Array(built.poses.dropLast())
            #expect(!rules.isSolved(Position(pose: built.poses[built.poses.count - 1], locks: short,
                                             actionsSpent: 0)))
        }
    }

    @Test func winningSequenceIsSolvedInOrder() throws {
        for built in Self.fixtures {
            let level: Level = built.level
            let rules = Puzzle(level: level)
            var state: Position = rules.initialState
            for move in built.winning {
                let legal: [Move] = rules.moves(in: state)
                #expect(legal == Self.handMoves(state, level: level))
                #expect(Self.inOrder(legal) && legal.count <= 9)
                #expect(legal.contains(move), "\(move)")
                #expect(!rules.isSolved(state))
                guard let next = rules.apply(move, to: state) else {
                    Issue.record("winning move refused: \(move)")
                    break
                }
                let expected: Pose = Self.posed(move, from: state.pose, zooms: level.zooms)
                #expect(next.pose == expected)
                if move == .lock {
                    #expect(next.actionsSpent == state.actionsSpent && next.locks == state.locks + [state.pose])
                } else {
                    #expect(next.actionsSpent == state.actionsSpent + 1 && next.locks == state.locks)
                }
                state = next
            }
            #expect(state.locks == built.poses)
            #expect(rules.isSolved(state))
            // With every checkpoint locked the lock is gone and refused; the list still matches.
            let legal: [Move] = rules.moves(in: state)
            #expect(!legal.contains(.lock) && rules.apply(.lock, to: state) == nil)
            #expect(legal == Self.handMoves(state, level: level) && Self.inOrder(legal))
        }
    }

    @Test func allNineMovesInOrder() throws {
        for built in Self.nineFixtures {
            let rules = Puzzle(level: built.level)
            #expect(rules.moves(in: rules.initialState) == Self.order)
            #expect(Puzzle.candidates == Self.order)
        }
    }

    @Test func refusalsAndSpentBudget() throws {
        for built in Self.fixtures {
            let level: Level = built.level
            let rules = Puzzle(level: level)
            let start: Pose = level.start
            // A spent budget refuses every turn and zoom but still lists the lock; a negative count refuses them too.
            let spent = Position(pose: start, locks: [], actionsSpent: level.budget)
            #expect(rules.moves(in: spent) == [.lock])
            for move in Self.order where move != .lock { #expect(rules.apply(move, to: spent) == nil) }
            let locked: Position? = rules.apply(.lock, to: spent)
            #expect(locked == Position(pose: start, locks: [start], actionsSpent: level.budget))
            #expect(rules.moves(in: Position(pose: start, locks: [], actionsSpent: -1)) == [.lock])
            // Every checkpoint locked and the budget spent: nothing is legal.
            let full = Position(pose: start, locks: built.poses, actionsSpent: level.budget)
            #expect(rules.moves(in: full).isEmpty && rules.apply(.lock, to: full) == nil)
            // An axis not turnable is refused both ways.
            let open = Position(pose: start, locks: [], actionsSpent: 0)
            let axes: [Axis] = [.x, .y, .z]
            for axis in axes where !level.turnable.contains(axis) {
                #expect(rules.apply(.turn(axis, .down), to: open) == nil)
                #expect(rules.apply(.turn(axis, .up), to: open) == nil)
            }
            // y stops at ±17 and never wraps.
            if level.turnable.contains(.y) {
                let top = Position(pose: Pose(x: start.x, y: 17, z: start.z, zoom: start.zoom), locks: [],
                                   actionsSpent: 0)
                let bottom = Position(pose: Pose(x: start.x, y: -17, z: start.z, zoom: start.zoom), locks: [],
                                      actionsSpent: 0)
                #expect(rules.apply(.turn(.y, .up), to: top) == nil)
                #expect(rules.apply(.turn(.y, .down), to: top)?.pose.y == 16)
                #expect(rules.apply(.turn(.y, .down), to: bottom) == nil)
                #expect(rules.apply(.turn(.y, .up), to: bottom)?.pose.y == -16)
            }
            // x and z wrap at 71 → 0 and 0 → 71.
            let axesWrapping: [Axis] = [.x, .z]
            for axis in axesWrapping where level.turnable.contains(axis) {
                let high = Position(pose: Pose(x: 71, y: start.y, z: 71, zoom: start.zoom), locks: [],
                                    actionsSpent: 0)
                let low = Position(pose: Pose(x: 0, y: start.y, z: 0, zoom: start.zoom), locks: [], actionsSpent: 0)
                let up: Pose? = rules.apply(.turn(axis, .up), to: high)?.pose
                let down: Pose? = rules.apply(.turn(axis, .down), to: low)?.pose
                #expect((axis == .x ? up?.x : up?.z) == 0)
                #expect((axis == .x ? down?.x : down?.z) == 71)
            }
            // The ends of the zoom list are refused; a setting outside the list zooms nowhere.
            let first: Int = level.zooms[0]
            let last: Int = level.zooms[level.zooms.count - 1]
            let lowest = Position(pose: Pose(x: start.x, y: start.y, z: start.z, zoom: first), locks: [],
                                  actionsSpent: 0)
            let highest = Position(pose: Pose(x: start.x, y: start.y, z: start.z, zoom: last), locks: [],
                                   actionsSpent: 0)
            #expect(rules.apply(.zoom(.down), to: lowest) == nil)
            #expect(rules.apply(.zoom(.up), to: highest) == nil)
            if level.zooms.count > 1 {
                #expect(rules.apply(.zoom(.up), to: lowest)?.pose.zoom == level.zooms[1])
                #expect(rules.apply(.zoom(.down), to: highest)?.pose.zoom == level.zooms[level.zooms.count - 2])
            }
            for quarter in Self.quarters where !level.zooms.contains(quarter) {
                let outside = Position(pose: Pose(x: start.x, y: start.y, z: start.z, zoom: quarter), locks: [],
                                       actionsSpent: 0)
                #expect(rules.apply(.zoom(.down), to: outside) == nil)
                #expect(rules.apply(.zoom(.up), to: outside) == nil)
            }
        }
    }

    @Test func orderingIsDeterministicAndCodable() throws {
        for built in Self.fixtures.prefix(10) {
            let first = Puzzle(level: built.level)
            let second = Puzzle(level: built.level)
            let state: Position = first.initialState
            let a: [Move] = first.moves(in: state)
            let b: [Move] = first.moves(in: state)
            let c: [Move] = second.moves(in: state)
            #expect(a == b && a == c && Self.inOrder(a))
            let encodedState: Data = try JSONEncoder().encode(state)
            #expect(try JSONDecoder().decode(Position.self, from: encodedState) == state)
            let encodedMoves: Data = try JSONEncoder().encode(Self.order)
            #expect(try JSONDecoder().decode([Move].self, from: encodedMoves) == Self.order)
            let solved = Position(pose: built.poses[built.poses.count - 1], locks: built.poses, actionsSpent: 3)
            let encodedSolved: Data = try JSONEncoder().encode(solved)
            #expect(try JSONDecoder().decode(Position.self, from: encodedSolved) == solved)
        }
    }

    @Test(arguments: [0, 1, 2, 3])
    func agreesWithThePlayOnSeededWalks(quarter: Int) throws {
        var random = SeededRandom(seed: Self.seed + UInt64(quarter))
        var compared: Int = 0
        var acceptedCount: Int = 0
        var solvedCount: Int = 0
        for walk in 0..<50 {
            let built: Built = Self.fixtures[(walk + quarter * 50) % Self.fixtures.count]
            let level: Level = built.level
            let rules = Puzzle(level: level)
            var play: Play = try Self.playing(level)
            var state: Position = rules.initialState
            let following: Bool = walk % 4 == 0
            let length: Int = following ? built.winning.count : level.budget + level.checkpoints.count + 3
            for step in 0..<length {
                let legal: [Move] = rules.moves(in: state)
                let move: Move
                if following {
                    move = built.winning[step]
                } else if !legal.isEmpty && random.int(0...2) > 0 {
                    move = legal[random.int(0...(legal.count - 1))]
                } else {
                    move = Self.order[random.int(0...(Self.order.count - 1))]
                }
                let next: Position? = rules.apply(move, to: state)
                let trial: Play? = Self.played(move, on: play)
                #expect((trial != nil) == (next != nil), "\(move)")
                #expect(legal.contains(move) == (next != nil), "\(move)")
                if let next, let trial {
                    #expect(next.pose == trial.pose && next.locks == trial.locks)
                    #expect(next.actionsSpent == trial.actionsSpent)
                    let won: Bool = trial.locks.count == level.checkpoints.count && trial.report.wins
                    #expect(rules.isSolved(next) == won)
                    state = next
                    play = trial
                    acceptedCount += 1
                }
                compared += 1
            }
            #expect(state.pose == play.pose && state.locks == play.locks && state.actionsSpent == play.actionsSpent)
            if play.actionsLeft == 0 {
                #expect(rules.moves(in: state) == (state.locks.count < level.checkpoints.count ? [.lock] : []))
            }
            // The goal test equals the play's commit outcome.
            if rules.isSolved(state) { solvedCount += 1 }
            var committed: Play = play
            try committed.apply(.commit, expecting: committed.fingerprint)
            #expect((committed.stage == .won) == rules.isSolved(state))
        }
        #expect(compared > 200 && acceptedCount > 100)
        #expect(solvedCount >= 12)
    }
}
