// CrystalQuarryLightsTests — feature 536 (R02-G24-06) T-R02G2406-004 (FR-R02G2406-004, 007; SC-R02G2406-003;
// clarification Q3; research R3, R4, R5). The eased lights over real plays of the certified level the feature seed
// 2_546 chooses (`levelNumber(forSeed:)`, level 47), the level before it (46) and the level after it (48): the targets
// (glow 0.7 playing / 1 won / 0.35 failed, the result after a win staying won and after a failure staying failed, the
// report's predicted failure while playing never dimming the glow; won 1 once won, else 0; a shell 1 while
// `glowItems` lists its element — every gem, every exposed seam of the current report, after a commit the first 64
// fractures — else absent, decided here independently and equal to `CrystalQuarrySceneGeometry.glowKeys(_:)` in
// drawing order); settle jumps and the first step settles; normally a fade takes 0.15 s (9 frames at 60 Hz) and turns
// at once; under Reduce Flashing it takes 0.45 s (27 frames) and a started fade finishes before it turns back; bad
// elapsed times move nothing; the presentation time and the lift fraction never change the lights, only the elapsed
// frame time does; a new shell starts at 0 and a vanished one fades out and is dropped. A scripted win (the certified
// plan, its first action undone and redone, the commit and the next level) and adversarial flicker — a lift planned and
// taken back, a split taken back and redone, a failed commit undone and redone, a level change, a win and its retry,
// each every frame for 2 s — sampled every 1/60 s under Reduce Flashing with every element over its own range 0 … 1 (a
// shell absent from the lights sampled as 0): no element crosses half its range more than 3 times per second and every
// complete one-way fade of more than half the range takes at least 0.4 s. The measure itself catches a nine-frame
// flicker without Reduce Flashing. No randomness, no clocks, no wall-clock asserts; explicit types, plain loops, short
// runs. Modelled on ErosionPainterLightsTests (feature 526).
import Foundation
import Testing
import VisualCoreScenes
@testable import CrystalQuarryCore

@Suite struct CrystalQuarryLightsTests {
    typealias Lights = CrystalQuarryLights
    typealias Core = CrystalQuarryExperienceCore
    typealias Snapshot = CrystalQuarrySceneSnapshot
    typealias Key = CrystalQuarryShellKey
    typealias Cell = CrystalQuarryCell
    typealias Play = CrystalQuarryPlay
    /// The sampling rate, in frames per second.
    static let frameRate: Double = 60
    /// One frame, in seconds.
    static let frame: Double = 1 / 60
    /// The frames of one flicker run: 2 s at 60 Hz.
    static let flickerFrames: Int = 120
    /// The feature's fixture seed.
    static let seed: UInt64 = 2_546
    /// The primary level: the one the feature seed opens (47).
    static let primaryNumber: Int = Core.levelNumber(forSeed: seed)

    // MARK: Fixtures

    /// The certified level `number`.
    static func certified(_ number: Int) throws -> CrystalQuarryGeneratedLevel { try Core.generated(number: number) }

    /// The opening play of level `number` (stage `playing`).
    static func opening(_ number: Int) throws -> Play { try Core.freshPlay(of: try certified(number).level) }

    /// The snapshot of `play` of level `number` at presentation time `time`: lift fraction 0 while not committed, 1
    /// once committed.
    static func snap(_ play: Play, number: Int = primaryNumber, time: Double = 0) -> Snapshot {
        let committed: Bool = play.stage == .won || play.stage == .failed || play.stage == .result
        return Snapshot(play: play, liftFraction: committed ? 1 : 0, levelNumber: number, time: time)
    }

    /// The certified planning actions of level `number` (selects, splits and lifts; the commit not included).
    static func planActions(_ number: Int = primaryNumber) throws -> [CrystalQuarryAction] {
        var actions: [CrystalQuarryAction] = []
        for action in try certified(number).solution.actions where action != .commit { actions.append(action) }
        return actions
    }

    /// The plays of the primary level after each certified planning action, the opening first.
    static func planPlays() throws -> [Play] {
        var play: Play = try opening(primaryNumber)
        var result: [Play] = [play]
        for action in try planActions() {
            try play.apply(action, expecting: play.fingerprint)
            result.append(play)
        }
        return result
    }

    /// `play` committed.
    static func committed(_ play: Play) throws -> Play {
        var done: Play = play
        try done.apply(.commit, expecting: done.fingerprint)
        return done
    }

    /// The shell targets of `snapshot` in drawing order, decided here independently: every node's gem by index, every
    /// seam the report exposes by index, and once committed the first 64 fracture edges by index.
    static func orderedTargets(_ snapshot: Snapshot) -> [Key] {
        var result: [Key] = []
        for index in snapshot.level.nodes.indices { result.append(.gem(index)) }
        for index in snapshot.level.seams.indices where snapshot.report.exposedSeams.contains(index) {
            result.append(.seam(index))
        }
        let committed: Bool = snapshot.stage == .won || snapshot.stage == .failed || snapshot.stage == .result
        if committed {
            for index in 0..<min(snapshot.fractureEdges.count, 64) { result.append(.fracture(index)) }
        }
        return result
    }

    /// The shell targets of `snapshot` as levels (each 1).
    static func shellTargets(_ snapshot: Snapshot) -> [Key: Double] {
        var result: [Key: Double] = [:]
        for key in orderedTargets(snapshot) { result[key] = 1 }
        return result
    }

    /// One frame's levels: the glow, the won level and every shell.
    struct Frame {
        /// The glow.
        var glow: Double
        /// The won level.
        var won: Double
        /// The shell levels.
        var shells: [Key: Double]
    }

    /// The frame of `lights`.
    static func frameOf(_ lights: Lights) -> Frame { Frame(glow: lights.glow, won: lights.won, shells: lights.shells) }

    /// The samples of `frames`, each over its own range 0 … 1: the glow, the won level and every shell any frame holds
    /// (in first-seen order of a sorted key list; a shell a frame lacks sampled as 0), so every sample has the same
    /// width.
    static func samples(_ frames: [Frame]) -> [[Double]] {
        var order: [Key] = []
        var seen: Set<Key> = []
        for frame in frames {
            var fresh: [Key] = []
            for key in frame.shells.keys where !seen.contains(key) { fresh.append(key) }
            fresh.sort { a, b in Self.rank(a) < Self.rank(b) }
            for key in fresh {
                seen.insert(key)
                order.append(key)
            }
        }
        var result: [[Double]] = []
        for frame in frames {
            var row: [Double] = [frame.glow, frame.won]
            for key in order { row.append(frame.shells[key] ?? 0) }
            result.append(row)
        }
        return result
    }

    /// A total order of keys for deterministic sampling: gems, then seams, then fractures, each by index.
    static func rank(_ key: Key) -> Int {
        switch key {
        case .gem(let index): return index
        case .seam(let index): return 1_000 + index
        case .fracture(let index): return 2_000 + index
        }
    }

    /// Checks the two flash limits on `frames` under Reduce Flashing.
    static func expectWithinLimits(_ frames: [Frame], _ label: String) {
        let rows: [[Double]] = samples(frames)
        let crossings: Double = Lights.maxHalfRangeCrossingsPerSecond(rows, frameRate: frameRate)
        #expect(crossings <= 3, "\(label): \(crossings) crossings per second")
        let shortest: Double = Lights.shortestHalfRangeChange(rows, frameRate: frameRate)
        #expect(shortest >= 0.4, "\(label): a half-range fade took \(shortest) s")
    }

    /// Checks that `lights` rest exactly at the targets of `snapshot`, decided here independently.
    static func expectAtTargets(_ lights: Lights, _ snapshot: Snapshot) {
        #expect(lights.isSettled)
        let won: Bool = snapshot.stage == .won || (snapshot.stage == .result && snapshot.failure == nil)
        let failed: Bool = snapshot.stage == .failed || (snapshot.stage == .result && snapshot.failure != nil)
        let glow: Double = won ? 1 : (failed ? 0.35 : 0.7)
        #expect(lights.glow == glow)
        #expect(lights.won == (won ? 1 : 0))
        #expect(lights.shells == shellTargets(snapshot))
    }

    /// The opening, won and failed snapshots of the primary level (the failed one: the opening committed, as a
    /// certified level's start never wins).
    static func stages() throws -> (start: Snapshot, won: Snapshot, failed: Snapshot) {
        let plays: [Play] = try planPlays()
        let won: Play = try committed(plays[plays.count - 1])
        let failed: Play = try committed(plays[0])
        let result: (Snapshot, Snapshot, Snapshot) = (snap(plays[0]), snap(won), snap(failed))
        #expect(result.0.stage == .playing && result.1.stage == .won && result.2.stage == .failed)
        // The opening already carries the predicted failure, yet it glows as playing.
        #expect(result.0.failure != nil && result.2.failure != nil)
        return result
    }

    // MARK: Targets

    @Test func settleJumpsToTheTargetsOfEveryStage() throws {
        #expect(Self.primaryNumber == 47)
        let (start, won, failed): (Snapshot, Snapshot, Snapshot) = try Self.stages()
        var lights: Lights = Lights(reducedFlash: true)
        #expect(lights.glow == 0 && lights.won == 0 && lights.shells.isEmpty)
        #expect(Lights.normalDuration == 0.15 && Lights.reducedFlashDuration == 0.45)
        #expect(Lights.glowPlaying == 0.7 && Lights.glowWon == 1 && Lights.glowFailed == 0.35)
        lights.settle(to: won)
        Self.expectAtTargets(lights, won)
        #expect(lights.glow == 1 && lights.won == 1)
        // A won level glows at every gem.
        for index in won.level.nodes.indices { #expect(lights.shells[.gem(index)] == 1) }
        lights.settle(to: failed)
        Self.expectAtTargets(lights, failed)
        #expect(lights.glow == 0.35 && lights.won == 0)
        lights.settle(to: start)
        Self.expectAtTargets(lights, start)
        #expect(lights.glow == 0.7 && lights.won == 0)
        // Before a commit no fracture glows.
        for key in lights.shells.keys {
            if case .fracture = key { Issue.record("a fracture glows before the commit: \(key)") }
        }
        // The first step also settles.
        var first: Lights = Lights(reducedFlash: false)
        first.step(toward: won, elapsed: Self.frame)
        Self.expectAtTargets(first, won)
        // The result after a win stays won; after a failure it stays failed.
        let plays: [Play] = try Self.planPlays()
        var losing: Play = try Self.committed(plays[0])
        try losing.handle(.showResult)
        let failedResult: Snapshot = Self.snap(losing)
        #expect(failedResult.stage == .result && Lights.isFailed(failedResult) && !Lights.isWon(failedResult))
        lights.settle(to: failedResult)
        #expect(lights.glow == 0.35 && lights.won == 0)
        var winning: Play = try Self.committed(plays[plays.count - 1])
        try winning.handle(.showResult)
        let wonResult: Snapshot = Self.snap(winning)
        #expect(wonResult.stage == .result && Lights.isWon(wonResult) && !Lights.isFailed(wonResult))
        lights.settle(to: wonResult)
        #expect(lights.glow == 1 && lights.won == 1)
        // Every action of the plan keeps the playing glow, whatever the predicted report says.
        for (index, play) in plays.enumerated() {
            let snapshot: Snapshot = Self.snap(play)
            lights.settle(to: snapshot)
            #expect(play.stage == .playing && lights.glow == 0.7 && lights.won == 0, "step \(index)")
            #expect(lights.shells == Self.shellTargets(snapshot), "step \(index)")
        }
        // A paused play glows as playing.
        var paused: Play = plays[0]
        try paused.handle(.pause)
        lights.settle(to: Self.snap(paused))
        #expect(lights.glow == 0.7 && lights.won == 0)
    }

    @Test func theShellsAreTheGeometrysGlowKeysInDrawingOrder() throws {
        let plays: [Play] = try Self.planPlays()
        var snapshots: [Snapshot] = []
        for play in plays { snapshots.append(Self.snap(play)) }
        snapshots.append(Self.snap(try Self.committed(plays[plays.count - 1])))
        snapshots.append(Self.snap(try Self.committed(plays[0])))
        // The extreme level of the geometry tests, planned and committed: seams, fractures and the 64-fracture limit.
        let extreme: CrystalQuarryLevel = try CrystalQuarrySceneGeometryTests.extremeLevel(energy: 99)
        let planning: Play = try CrystalQuarrySceneGeometryTests.planned(extreme, splits: 20, lifts: 4)
        snapshots.append(Self.snap(planning))
        snapshots.append(Self.snap(try Self.committed(planning)))
        snapshots.append(Self.snap(try Self.committed(try CrystalQuarrySceneGeometryTests.planned(extreme, splits: 24,
                                                                                                   lifts: 0))))
        var sawFracture: Bool = false
        for (index, snapshot) in snapshots.enumerated() {
            let keys: [Key] = CrystalQuarrySceneGeometry.glowKeys(snapshot)
            #expect(keys == Self.orderedTargets(snapshot), "snapshot \(index)")
            #expect(Set(keys).count == keys.count, "snapshot \(index): keys are distinct")
            var lights: Lights = Lights(reducedFlash: false)
            lights.settle(to: snapshot)
            #expect(lights.shells == Self.shellTargets(snapshot), "snapshot \(index)")
            // The shells are exactly the glow elements the geometry lists today.
            var listed: Int = 0
            for element in CrystalQuarrySceneGeometry.paintOrder(snapshot) where element.kind == .glow { listed += 1 }
            #expect(lights.shells.count == listed, "snapshot \(index)")
            var fractures: Int = 0
            for key in keys {
                switch key {
                case .fracture: fractures += 1
                case .seam, .gem: continue
                }
            }
            #expect(fractures <= CrystalQuarrySceneGeometry.glowFractureLimit, "snapshot \(index)")
            if fractures > 0 { sawFracture = true }
        }
        #expect(sawFracture)
    }

    // MARK: Easing

    @Test func onlyTheElapsedFrameTimeMovesTheLightsNotThePresentationTime() throws {
        let (start, won, _): (Snapshot, Snapshot, Snapshot) = try Self.stages()
        let plays: [Play] = try Self.planPlays()
        let winner: Play = try Self.committed(plays[plays.count - 1])
        for reduced in [false, true] {
            var still: Lights = Lights(reducedFlash: reduced)
            var moving: Lights = Lights(reducedFlash: reduced)
            still.settle(to: start)
            moving.settle(to: Self.snap(plays[0], time: 3.25))
            #expect(still == moving)
            for index in 0..<40 {
                still.step(toward: won, elapsed: Self.frame)
                let later: Snapshot = Snapshot(play: winner, liftFraction: Double(index % 5) / 4, levelNumber: 47,
                                               time: 3.25 + Double(index) * 0.7)
                moving.step(toward: later, elapsed: Self.frame)
                #expect(still == moving, "frame \(index), reduced flash \(reduced)")
            }
            Self.expectAtTargets(still, won)
            var frozen: Lights = Lights(reducedFlash: reduced)
            frozen.settle(to: start)
            for index in 0..<10 { frozen.step(toward: Self.snap(winner, time: Double(index) * 10), elapsed: 0) }
            #expect(frozen.glow == 0.7 && frozen.won == 0)
            #expect(!frozen.isSettled)
        }
    }

    @Test func badElapsedTimesMoveNothing() throws {
        let (start, won, _): (Snapshot, Snapshot, Snapshot) = try Self.stages()
        var lights: Lights = Lights(reducedFlash: true)
        lights.settle(to: start)
        let before: [Key: Double] = lights.shells
        let bad: [Double] = [-1, -.infinity, .infinity, .nan, 0]
        for elapsed in bad {
            lights.step(toward: won, elapsed: elapsed)
            #expect(lights.glow == 0.7 && lights.won == 0, "\(elapsed)")
            for (key, value) in before { #expect(lights.shells[key] == value, "\(elapsed)") }
        }
        #expect(!lights.isSettled)
        lights.step(toward: won, elapsed: Self.frame)
        #expect(lights.glow > 0.7 && lights.won > 0)
    }

    @Test func normalFadesTakeTheNormalDurationAndTurnAtOnce() throws {
        let (start, won, failed): (Snapshot, Snapshot, Snapshot) = try Self.stages()
        let frames: Int = Int((Lights.normalDuration * Self.frameRate).rounded())
        #expect(frames == 9)
        let froms: [Snapshot] = [start, won, start, failed, won, failed]
        let tos: [Snapshot] = [won, start, failed, start, failed, won]
        for index in froms.indices {
            var lights: Lights = Lights(reducedFlash: false)
            lights.settle(to: froms[index])
            for _ in 0..<(frames - 1) { lights.step(toward: tos[index], elapsed: Self.frame) }
            #expect(!lights.isSettled, "pair \(index)")
            lights.step(toward: tos[index], elapsed: Self.frame)
            Self.expectAtTargets(lights, tos[index])
        }
        // Normally a changed target turns a fade at once: partway into failing, the undo heads back.
        var turning: Lights = Lights(reducedFlash: false)
        turning.settle(to: start)
        for _ in 0..<4 { turning.step(toward: failed, elapsed: Self.frame) }
        let mid: Double = turning.glow
        #expect(mid < 0.7 && mid > 0.35)
        turning.step(toward: start, elapsed: Self.frame)
        #expect(turning.glow > mid)
        // Under Reduce Flashing the same change takes 0.45 s (27 frames) and a started fade finishes first.
        #expect(Int((Lights.reducedFlashDuration * Self.frameRate).rounded()) == 27)
        var slow: Lights = Lights(reducedFlash: true)
        slow.settle(to: start)
        for _ in 0..<26 { slow.step(toward: won, elapsed: Self.frame) }
        #expect(!slow.isSettled && slow.won > 0.9 && slow.won < 1)
        slow.step(toward: won, elapsed: Self.frame)
        Self.expectAtTargets(slow, won)
        var firm: Lights = Lights(reducedFlash: true)
        firm.settle(to: start)
        for _ in 0..<4 { firm.step(toward: won, elapsed: Self.frame) }
        let started: Double = firm.won
        firm.step(toward: start, elapsed: Self.frame)
        #expect(firm.won > started)
        for _ in 0..<22 { firm.step(toward: start, elapsed: Self.frame) }
        #expect(firm.won == 1 && firm.glow == 1 && !firm.isSettled)
        for _ in 0..<27 { firm.step(toward: start, elapsed: Self.frame) }
        Self.expectAtTargets(firm, start)
    }

    @Test func newShellsStartAtZeroAndVanishedShellsFadeOut() throws {
        // The extreme level with 4 splits planned, then committed: the commit adds the fracture shells.
        let extreme: CrystalQuarryLevel = try CrystalQuarrySceneGeometryTests.extremeLevel(energy: 99)
        let planning: Play = try CrystalQuarrySceneGeometryTests.planned(extreme, splits: 4, lifts: 0)
        let before: Snapshot = Self.snap(planning, number: 1)
        let after: Snapshot = Self.snap(try Self.committed(planning), number: 1)
        let base: [Key: Double] = Self.shellTargets(before)
        let added: [Key: Double] = Self.shellTargets(after)
        var fresh: Int = 0
        for key in added.keys where base[key] == nil { fresh += 1 }
        #expect(fresh > 0, "the commit lights its fractures")
        for key in base.keys { #expect(added[key] != nil, "\(key) keeps glowing after the commit") }
        for reduced in [false, true] {
            let frames: Int = reduced ? 27 : 9
            var lights: Lights = Lights(reducedFlash: reduced)
            lights.settle(to: before)
            #expect(lights.shells == base)
            // The new shells start at 0 and fade in; the shells already glowing keep their level.
            lights.step(toward: after, elapsed: Self.frame)
            #expect(lights.shells.count == added.count)
            for key in added.keys {
                let expected: Double = base[key] != nil ? 1 : 1 / Double(frames)
                #expect(abs((lights.shells[key] ?? -1) - expected) < 1e-9, "\(key)")
            }
            for _ in 0..<(frames - 1) { lights.step(toward: after, elapsed: Self.frame) }
            Self.expectAtTargets(lights, after)
            // Back before the commit: the vanished shells fade out, then are dropped.
            lights.step(toward: before, elapsed: Self.frame)
            #expect(lights.shells.count == added.count && !lights.isSettled)
            for key in added.keys where base[key] == nil {
                #expect(abs((lights.shells[key] ?? -1) - (1 - 1 / Double(frames))) < 1e-9, "\(key)")
            }
            for _ in 0..<(frames - 1) { lights.step(toward: before, elapsed: Self.frame) }
            Self.expectAtTargets(lights, before)
            #expect(lights.shells == base)
        }
        // Under Reduce Flashing a shell fading in finishes before it fades out.
        var firm: Lights = Lights(reducedFlash: true)
        firm.settle(to: before)
        for _ in 0..<3 { firm.step(toward: after, elapsed: Self.frame) }
        firm.step(toward: before, elapsed: Self.frame)
        for key in added.keys where base[key] == nil {
            #expect(abs((firm.shells[key] ?? -1) - 4.0 / 27) < 1e-9, "\(key)")
        }
        for _ in 0..<23 { firm.step(toward: before, elapsed: Self.frame) }
        for key in added.keys where base[key] == nil { #expect(firm.shells[key] == 1, "\(key)") }
        for _ in 0..<27 { firm.step(toward: before, elapsed: Self.frame) }
        #expect(firm.shells == base && firm.isSettled)
        // Every eased level drives the glow mesh: each fading frame draws the shells it holds.
        var fading: Lights = Lights(reducedFlash: false)
        fading.settle(to: after)
        let tier: CrystalQuarryTier = CrystalQuarryTier.of(0)
        for _ in 0..<9 {
            fading.step(toward: before, elapsed: Self.frame)
            let mesh: Mesh = CrystalQuarrySceneGeometry.glow(before, tier: tier, shells: fading.shells)
            #expect(!mesh.positions.isEmpty)
        }
        #expect(CrystalQuarrySceneGeometry.glow(before, tier: tier, shells: fading.shells)
                    == CrystalQuarrySceneGeometry.glow(before, tier: tier))
    }

    // MARK: The flash measure

    /// Runs `frames` frames under `reducedFlash`, showing `cycle[i % cycle.count]` on frame i (after settling to
    /// `start`); returns the frames.
    static func flicker(_ cycle: [Snapshot], start: Snapshot, frames: Int, reducedFlash: Bool = true) -> [Frame] {
        var lights: Lights = Lights(reducedFlash: reducedFlash)
        lights.settle(to: start)
        var result: [Frame] = [frameOf(lights)]
        for index in 0..<frames {
            lights.step(toward: cycle[index % cycle.count], elapsed: frame)
            result.append(frameOf(lights))
        }
        return result
    }

    /// The number of shell targets that differ between `a` and `b`.
    static func flips(_ a: Snapshot, _ b: Snapshot) -> Int {
        let before: [Key: Double] = shellTargets(a)
        let after: [Key: Double] = shellTargets(b)
        var count: Int = 0
        for key in before.keys where after[key] == nil { count += 1 }
        for key in after.keys where before[key] == nil { count += 1 }
        return count
    }

    /// The planned lift over the certified plan's plays that flips the most shell targets: the play before and after
    /// it (the opening and its first legal lift when none flips one).
    static func liftFlip(_ plays: [Play]) -> (before: Snapshot, after: Snapshot, flips: Int)? {
        var best: (before: Snapshot, after: Snapshot, flips: Int)? = nil
        for play in plays {
            let position: CrystalQuarryPuzzle.Position = CrystalQuarryPuzzle.Position(plan: play.plan,
                                                                                      actionsSpent: play.actionsSpent)
            for move in CrystalQuarryPuzzle(level: play.level).moves(in: position) {
                guard case .lift(let cell) = move else { continue }
                var lifted: Play = play
                guard (try? lifted.apply(.lift(cell), expecting: lifted.fingerprint)) != nil else { continue }
                let a: Snapshot = snap(play)
                let b: Snapshot = snap(lifted)
                let count: Int = flips(a, b)
                if best == nil || count > (best?.flips ?? 0) { best = (a, b, count) }
            }
        }
        return best
    }

    /// The first legal split of the opening: the opening and the play with it (its plane selected first).
    static func splitFlip(_ opening: Play) throws -> (before: Snapshot, after: Snapshot)? {
        let position: CrystalQuarryPuzzle.Position = CrystalQuarryPuzzle.Position(plan: opening.plan,
                                                                                  actionsSpent: opening.actionsSpent)
        for move in CrystalQuarryPuzzle(level: opening.level).moves(in: position) {
            guard case .split(let cell, let plane) = move else { continue }
            var base: Play = opening
            if plane != base.selected { try base.apply(.select(plane), expecting: base.fingerprint) }
            var split: Play = base
            try split.apply(.split(cell), expecting: split.fingerprint)
            return (snap(base), snap(split))
        }
        return nil
    }

    /// The flicker patterns of 2 s each: their name, start snapshot and the cycle of snapshots shown one per frame.
    static func patterns() throws -> [(name: String, start: Snapshot, cycle: [Snapshot])] {
        let plays: [Play] = try planPlays()
        let first: Play = plays[0]
        var result: [(name: String, start: Snapshot, cycle: [Snapshot])] = []
        if let lift = liftFlip(plays) {
            result.append(("lift planned and taken back", lift.before, [lift.after, lift.before]))
        } else {
            Issue.record("no legal lift on level \(primaryNumber)")
        }
        if let split = try splitFlip(first) {
            result.append(("split taken back and redone", split.after, [split.before, split.after]))
        } else {
            Issue.record("no legal split on level \(primaryNumber)")
        }
        // The last certified play before the final planning action: its commit fails (the certified plan is minimal).
        let before: Play = plays[plays.count - 2]
        let failed: Play = try committed(before)
        #expect(failed.stage == .failed)
        result.append(("failed commit undone and redone", snap(before), [snap(failed), snap(before)]))
        let other: Snapshot = snap(try opening(primaryNumber - 1), number: primaryNumber - 1)
        result.append(("level change every frame", snap(first), [other, snap(first)]))
        let won: Play = try committed(plays[plays.count - 1])
        result.append(("win and retry every frame", snap(first), [snap(won), snap(first)]))
        let next: Snapshot = snap(try opening(primaryNumber + 1), number: primaryNumber + 1)
        result.append(("win and next level every frame", snap(won), [next, snap(won)]))
        return result
    }

    @Test func aScriptedWinStaysWithinTheLimits() throws {
        let actions: [CrystalQuarryAction] = try Self.planActions()
        var play: Play = try Self.opening(Self.primaryNumber)
        var lights: Lights = Lights(reducedFlash: true)
        lights.settle(to: Self.snap(play))
        var frames: [Frame] = [Self.frameOf(lights)]
        // The first action, undone and redone, then the rest and the commit, one per frame.
        try play.apply(actions[0], expecting: play.fingerprint)
        lights.step(toward: Self.snap(play), elapsed: Self.frame)
        frames.append(Self.frameOf(lights))
        try play.undo()
        lights.step(toward: Self.snap(play), elapsed: Self.frame)
        frames.append(Self.frameOf(lights))
        try play.redo()
        lights.step(toward: Self.snap(play), elapsed: Self.frame)
        frames.append(Self.frameOf(lights))
        for index in 1..<actions.count {
            try play.apply(actions[index], expecting: play.fingerprint)
            lights.step(toward: Self.snap(play), elapsed: Self.frame)
            frames.append(Self.frameOf(lights))
        }
        try play.apply(.commit, expecting: play.fingerprint)
        #expect(play.stage == .won)
        let wonSnapshot: Snapshot = Self.snap(play)
        for _ in 0..<60 {
            lights.step(toward: wonSnapshot, elapsed: Self.frame)
            frames.append(Self.frameOf(lights))
        }
        Self.expectAtTargets(lights, wonSnapshot)
        #expect(lights.glow == 1 && lights.won == 1)
        let nextSnapshot: Snapshot = Self.snap(try Self.opening(Self.primaryNumber + 1),
                                               number: Self.primaryNumber + 1)
        for _ in 0..<60 {
            lights.step(toward: nextSnapshot, elapsed: Self.frame)
            frames.append(Self.frameOf(lights))
        }
        Self.expectAtTargets(lights, nextSnapshot)
        #expect(lights.glow == 0.7 && lights.won == 0)
        Self.expectWithinLimits(frames, "scripted win")
    }

    @Test func adversarialFlickerEveryFrameStaysWithinTheLimits() throws {
        let patterns: [(name: String, start: Snapshot, cycle: [Snapshot])] = try Self.patterns()
        #expect(patterns.count == 6)
        var changing: Int = 0
        for pattern in patterns {
            let frames: [Frame] = Self.flicker(pattern.cycle, start: pattern.start, frames: Self.flickerFrames)
            #expect(frames.count == Self.flickerFrames + 1)
            Self.expectWithinLimits(frames, pattern.name)
            // The pattern moves some light (the glow, the won level or a shell).
            let rows: [[Double]] = Self.samples(frames)
            var moved: Bool = false
            for row in rows where row != rows[0] { moved = true }
            if moved { changing += 1 }
        }
        // The failed commit, the win and the level changes always move a light.
        #expect(changing >= 4)
    }

    @Test func theMeasureDetectsFastBlinking() throws {
        var rows: [[Double]] = []
        for index in 0..<120 { rows.append([index % 2 == 0 ? 0 : 1, 0.3]) }
        #expect(Lights.maxHalfRangeCrossingsPerSecond(rows, frameRate: 60) == 60)
        #expect(Lights.shortestHalfRangeChange(rows, frameRate: 60) == 1.0 / 60)
        #expect(Lights.maxHalfRangeCrossingsPerSecond([[0.2]], frameRate: 60) == 0)
        var near: [[Double]] = []
        for index in 0..<60 { near.append([index % 2 == 0 ? 0.49 : 0.51]) }
        #expect(Lights.maxHalfRangeCrossingsPerSecond(near, frameRate: 60) == 59)
        #expect(Lights.shortestHalfRangeChange(near, frameRate: 60) == .infinity)
        // Without Reduce Flashing a failed commit undone every 9 frames would blink; the slower fade holds the limit.
        let plays: [Play] = try Self.planPlays()
        let before: Snapshot = Self.snap(plays[0])
        let failed: Snapshot = Self.snap(try Self.committed(plays[0]))
        var cycle: [Snapshot] = []
        for _ in 0..<9 { cycle.append(failed) }
        for _ in 0..<9 { cycle.append(before) }
        let fast: [Frame] = Self.flicker(cycle, start: before, frames: 240, reducedFlash: false)
        let slow: [Frame] = Self.flicker(cycle, start: before, frames: 240)
        #expect(Lights.maxHalfRangeCrossingsPerSecond(Self.samples(fast), frameRate: 60) > 3)
        Self.expectWithinLimits(slow, "nine-frame failure flicker")
    }
}
