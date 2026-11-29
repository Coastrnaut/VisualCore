// ErosionPainterLightsTests — feature 526 (R02-G23-06) T-R02G2306-004 (FR-R02G2306-004, 007; SC-R02G2306-003;
// clarification Q2; research R2, R3). The eased lights over real adapter cores (`ErosionPainterExperienceCore.opening`,
// `apply`, `snapshot(time: 0)`) of the certified level the feature seed 2_526 chooses (`levelNumber(forSeed:)`, level
// 27), the level before it (26, `level.select`) and the level after it (28, `level.next` after a win): the targets
// (glow 0.7 playing / 1 won / 0.35 failed, the result after a win staying won and after a failure staying failed, the
// predicted failure while playing never dimming the glow; won 1 once won, else 0; a shell 1 when its element glows at
// the shown epoch — every outlet, the first four wet pools in drawing order, every canyon outline once won — else
// absent, decided here independently); settle jumps and the first step settles; normally a fade takes 0.15 s (9 frames
// at 60 Hz) and turns at once; under Reduce Flashing it takes 0.45 s and a started fade finishes before it turns back;
// bad elapsed times do nothing; the presentation time never changes the lights, only the elapsed frame time does; a new
// shell starts at 0 and a vanished one fades out and is dropped. A scripted win (the certified plan, its first action
// undone and redone, the run and the next level) and adversarial flicker — a change undone and redone every frame, a
// failed run undone and redone every frame, the shown epoch stepped back and forth every frame, level changes every
// frame, a failure and a level change, a win and its retry, a win and the next level — each with retries every 17, 45
// or 300 frames, sampled every 1/60 s for 5 s under Reduce Flashing with every element over its own range 0 … 1 (a
// shell absent from the lights sampled as 0): no element crosses half its range more than 3 times per second and every
// complete one-way fade of more than half the range takes at least 0.4 s. The measure itself catches a nine-frame
// flicker without Reduce Flashing. No randomness, no clocks; explicit types, plain loops, short runs. Modelled on
// MyceliumArchitectLightsTests (feature 516).
import Foundation
import Testing
import VisualCoreExperience
@testable import ErosionPainterCore

@Suite struct ErosionPainterLightsTests {
    typealias Lights = ErosionPainterLights
    typealias Core = ErosionPainterExperienceCore
    typealias Snapshot = ErosionPainterSceneSnapshot
    typealias Key = ErosionPainterShellKey
    typealias Cell = ErosionPainterCell
    /// The sampling rate, in frames per second.
    static let frameRate: Double = 60
    /// One frame, in seconds.
    static let frame: Double = 1 / 60
    /// The feature's fixture seed.
    static let seed: UInt64 = 2_526
    /// The primary level: the one the feature seed opens (27).
    static let primaryNumber: Int = Core.levelNumber(forSeed: seed)

    /// An adapter action of `control` with `values`.
    static func act(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// The adapter action of a kernel action.
    static func act(_ action: ErosionPainterAction) -> ExperienceAction {
        switch action {
        case .raise(let cell): return act("cell.raise", [Double(cell.column), Double(cell.row)])
        case .lower(let cell): return act("cell.lower", [Double(cell.column), Double(cell.row)])
        case .spillway(let cell): return act("cell.spillway", [Double(cell.column), Double(cell.row)])
        case .rain(let cell): return act("cell.rain", [Double(cell.column), Double(cell.row)])
        case .clearRain(let cell): return act("cell.clear", [Double(cell.column), Double(cell.row)])
        case .run: return act("erosion.run")
        }
    }

    /// One frame of a script: an adapter action, a retry (back to the script's start core), or nothing.
    enum Step {
        /// An adapter action.
        case action(ExperienceAction)
        /// Back to the start core of the script.
        case retry
        /// Nothing.
        case idle
    }

    /// An undo.
    static let undo: Step = .action(act("play.undo"))
    /// A redo.
    static let redo: Step = .action(act("play.redo"))
    /// The run (from the opening it fails: a certified level's start never wins).
    static let run: Step = .action(act("erosion.run"))
    /// A change to the next level: accepted after a win (the win opens it), refused before one.
    static let next: Step = .action(act("level.next"))
    /// A change to the level before the primary one (always accepted: an opening opens levels 1 … its own).
    static let previous: Step = .action(act("level.select", [Double(primaryNumber - 1)]))

    /// The opening core of the primary level (stage `playing`, the epochs run shown).
    static func start() throws -> Core { try Core.opening(number: primaryNumber) }

    /// The certified arrangement actions of the primary level (the run not included).
    static func planActions() throws -> [ErosionPainterAction] { try start().certifiedPlan }

    /// The certified arrangement actions followed by the run, as adapter steps.
    static func winning() throws -> [Step] {
        var steps: [Step] = []
        for action in try planActions() { steps.append(.action(act(action))) }
        steps.append(run)
        return steps
    }

    /// The snapshot of `core` at presentation time 0.
    static func snap(_ core: Core) -> Snapshot { core.snapshot(time: 0) }

    /// The shell targets of `snapshot`, decided here independently: every outlet by index; the first four cells in
    /// drawing order whose shown drain is a pit with shown flow above 0; every canyon cell once won.
    static func shellTargets(_ snapshot: Snapshot) -> [Key: Double] {
        var result: [Key: Double] = [:]
        for index in snapshot.level.outlets.indices { result[.outlet(index)] = 1 }
        var pools: Int = 0
        for cell in ErosionPainterSceneGeometry.cellOrder(width: snapshot.level.width,
                                                          height: snapshot.level.height) where pools < 4 {
            if snapshot.shownDrains[cell.row][cell.column] == .pit && snapshot.shownFlow[cell.row][cell.column] > 0 {
                result[.pool(cell)] = 1
                pools += 1
            }
        }
        let won: Bool = snapshot.stage == .won || (snapshot.stage == .result && snapshot.failure == nil)
        if won {
            for target in snapshot.level.canyon { result[.canyon(target.cell)] = 1 }
        }
        return result
    }

    /// One frame's levels: the glow, the won look and every shell.
    struct Frame {
        /// The glow.
        var glow: Double
        /// The won look.
        var won: Double
        /// The shell levels.
        var shells: [Key: Double]
    }

    /// The frame of `lights`.
    static func frameOf(_ lights: Lights) -> Frame { Frame(glow: lights.glow, won: lights.won, shells: lights.shells) }

    /// The samples of `frames`, each over its own range 0 … 1: the glow, the won look and every shell any frame holds
    /// (in first-seen order; a shell a frame lacks sampled as 0), so every sample has the same width.
    static func samples(_ frames: [Frame]) -> [[Double]] {
        var order: [Key] = []
        var seen: Set<Key> = []
        for frame in frames {
            for key in frame.shells.keys where !seen.contains(key) {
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

    /// The opening, won and failed snapshots of the primary level.
    static func stages() throws -> (start: Snapshot, won: Snapshot, failed: Snapshot) {
        let opening: Core = try start()
        var winner: Core = opening
        for step in try winning() {
            guard case .action(let action) = step else { continue }
            #expect(winner.apply(action) == .accepted)
        }
        var loser: Core = opening
        #expect(loser.apply(act(.run)) == .accepted)
        let result: (Snapshot, Snapshot, Snapshot) = (snap(opening), snap(winner), snap(loser))
        #expect(result.0.stage == .playing && result.1.stage == .won && result.2.stage == .failed)
        // The opening already carries the predicted failure, yet it glows as playing.
        #expect(result.0.failure != nil && result.2.failure != nil)
        return result
    }

    @Test func settleJumpsToTheTargetsOfEveryStage() throws {
        #expect(Self.primaryNumber == 27)
        let (start, won, failed): (Snapshot, Snapshot, Snapshot) = try Self.stages()
        var lights: Lights = Lights(reducedFlash: true)
        #expect(lights.glow == 0 && lights.won == 0 && lights.shells.isEmpty)
        #expect(Lights.normalDuration == 0.15 && Lights.reducedFlashDuration == 0.45)
        #expect(Lights.glowPlaying == 0.7 && Lights.glowWon == 1 && Lights.glowFailed == 0.35)
        lights.settle(to: won)
        Self.expectAtTargets(lights, won)
        #expect(lights.glow == 1 && lights.won == 1)
        // A won level glows at every canyon outline and every outlet.
        for target in won.level.canyon { #expect(lights.shells[.canyon(target.cell)] == 1) }
        for index in won.level.outlets.indices { #expect(lights.shells[.outlet(index)] == 1) }
        lights.settle(to: failed)
        Self.expectAtTargets(lights, failed)
        #expect(lights.glow == 0.35 && lights.won == 0)
        lights.settle(to: start)
        Self.expectAtTargets(lights, start)
        #expect(lights.glow == 0.7 && lights.won == 0)
        // The first step also settles.
        var first: Lights = Lights(reducedFlash: false)
        first.step(toward: won, elapsed: Self.frame)
        Self.expectAtTargets(first, won)
        // The result after a win stays won; after a failure it stays failed.
        let level: ErosionPainterLevel = try Core.level(number: Self.primaryNumber)
        var losing: ErosionPainterPlay = try Core.freshPlay(of: level)
        try losing.apply(.run, expecting: losing.fingerprint)
        try losing.handle(.showResult)
        let failedResult: Snapshot = Snapshot(play: losing, shownEpoch: 4_096, levelNumber: Self.primaryNumber,
                                              time: 0)
        #expect(failedResult.stage == .result && Lights.isFailed(failedResult) && !Lights.isWon(failedResult))
        lights.settle(to: failedResult)
        #expect(lights.glow == 0.35 && lights.won == 0)
        var winning: ErosionPainterPlay = try Core.freshPlay(of: level)
        for action in try Self.planActions() { try winning.apply(action, expecting: winning.fingerprint) }
        try winning.apply(.run, expecting: winning.fingerprint)
        try winning.handle(.showResult)
        let wonResult: Snapshot = Snapshot(play: winning, shownEpoch: 4_096, levelNumber: Self.primaryNumber, time: 0)
        #expect(wonResult.stage == .result && Lights.isWon(wonResult) && !Lights.isFailed(wonResult))
        lights.settle(to: wonResult)
        #expect(lights.glow == 1 && lights.won == 1)
        // Every action of the plan keeps the playing glow, whatever the predicted report says.
        var changing: ErosionPainterPlay = try Core.freshPlay(of: level)
        for action in try Self.planActions() {
            try changing.apply(action, expecting: changing.fingerprint)
            let snapshot: Snapshot = Snapshot(play: changing, shownEpoch: 4_096, levelNumber: Self.primaryNumber,
                                              time: 0)
            lights.settle(to: snapshot)
            #expect(changing.stage == .playing && lights.glow == 0.7 && lights.won == 0)
            #expect(lights.shells == Self.shellTargets(snapshot))
        }
    }

    @Test func shellsFollowTheShownEpochAndAreTodaysGlowingElements() throws {
        let opening: Core = try Self.start()
        var candidates: [Core] = [opening]
        var planned: Core = opening
        for action in try Self.planActions() { #expect(planned.apply(Self.act(action)) == .accepted) }
        candidates.append(planned)
        var differs: Bool = false
        for base in candidates {
            let epochs: Int = base.play.report.epochs.count
            #expect(epochs > 0)
            let reference: [Key: Double] = Self.shellTargets(Self.snap(base))
            var shown: Core = base
            for epoch in 0...epochs {
                #expect(shown.apply(Self.act("erosion.show", [Double(epoch)])) == .accepted)
                let snapshot: Snapshot = Self.snap(shown)
                var lights: Lights = Lights(reducedFlash: false)
                lights.settle(to: snapshot)
                #expect(lights.shells == Self.shellTargets(snapshot), "epoch \(epoch)")
                // The shells are exactly the glow groups the geometry lists today.
                var listed: Int = 0
                for element in ErosionPainterSceneGeometry.paintOrder(snapshot) where element.kind == .glow {
                    listed += 1
                }
                #expect(lights.shells.count == listed, "epoch \(epoch)")
                if lights.shells != reference { differs = true }
                // The glow and the won look never follow the shown epoch.
                #expect(lights.glow == 0.7 && lights.won == 0)
            }
            // At epoch 0 no water has flowed: only the outlets glow.
            var zero: Lights = Lights(reducedFlash: true)
            _ = shown.apply(Self.act("erosion.show", [0]))
            zero.settle(to: Self.snap(shown))
            var outlets: [Key: Double] = [:]
            for index in base.play.level.outlets.indices { outlets[.outlet(index)] = 1 }
            #expect(zero.shells == outlets)
        }
        #expect(differs, "some shown epoch changes a shell")
    }

    @Test func onlyTheElapsedFrameTimeMovesTheLightsNotThePresentationTime() throws {
        let (start, won, _): (Snapshot, Snapshot, Snapshot) = try Self.stages()
        let opening: Core = try Self.start()
        var winner: Core = opening
        for step in try Self.winning() {
            guard case .action(let action) = step else { continue }
            #expect(winner.apply(action) == .accepted)
        }
        for reduced in [false, true] {
            var still: Lights = Lights(reducedFlash: reduced)
            var moving: Lights = Lights(reducedFlash: reduced)
            still.settle(to: start)
            moving.settle(to: opening.snapshot(time: 3.25))
            #expect(still == moving)
            for index in 0..<40 {
                still.step(toward: won, elapsed: Self.frame)
                moving.step(toward: winner.snapshot(time: 3.25 + Double(index) * 0.7), elapsed: Self.frame)
                #expect(still == moving, "frame \(index), reduced flash \(reduced)")
            }
            Self.expectAtTargets(still, won)
            var frozen: Lights = Lights(reducedFlash: reduced)
            frozen.settle(to: start)
            for index in 0..<10 { frozen.step(toward: winner.snapshot(time: Double(index) * 10), elapsed: 0) }
            #expect(frozen.glow == 0.7 && frozen.won == 0)
            #expect(!frozen.isSettled)
        }
    }

    @Test func badElapsedTimesDoNothing() throws {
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
        let (_, wonSnapshot, _): (Snapshot, Snapshot, Snapshot) = try Self.stages()
        // Fading from the opening's epoch 0 (the outlets only) into the won look adds every canyon outline (and the
        // won run's pools, if any).
        var openingDark: Core = try Self.start()
        #expect(openingDark.apply(Self.act("erosion.show", [0])) == .accepted)
        let full: Snapshot = wonSnapshot
        let outletsOnly: Snapshot = Self.snap(openingDark)
        let base: [Key: Double] = Self.shellTargets(outletsOnly)
        let added: [Key: Double] = Self.shellTargets(full)
        #expect(added.count > base.count, "the won play lights more than the outlets")
        for reduced in [false, true] {
            let frames: Int = reduced ? 27 : 9
            var lights: Lights = Lights(reducedFlash: reduced)
            lights.settle(to: outletsOnly)
            #expect(lights.shells == base)
            // The new shells start at 0 and fade in; the outlets keep their level.
            lights.step(toward: full, elapsed: Self.frame)
            #expect(lights.shells.count == added.count)
            for key in added.keys {
                let expected: Double = base[key] != nil ? 1 : 1 / Double(frames)
                #expect(abs((lights.shells[key] ?? -1) - expected) < 1e-9, "\(key)")
            }
            for _ in 0..<(frames - 1) { lights.step(toward: full, elapsed: Self.frame) }
            Self.expectAtTargets(lights, full)
            // Back to the outlets alone: the vanished shells fade out, then are dropped.
            lights.step(toward: outletsOnly, elapsed: Self.frame)
            #expect(lights.shells.count == added.count && !lights.isSettled)
            for key in added.keys where base[key] == nil {
                #expect(abs((lights.shells[key] ?? -1) - (1 - 1 / Double(frames))) < 1e-9, "\(key)")
            }
            for _ in 0..<(frames - 1) { lights.step(toward: outletsOnly, elapsed: Self.frame) }
            Self.expectAtTargets(lights, outletsOnly)
            #expect(lights.shells == base)
        }
        // Under Reduce Flashing a shell fading in finishes before it fades out.
        var firm: Lights = Lights(reducedFlash: true)
        firm.settle(to: outletsOnly)
        for _ in 0..<3 { firm.step(toward: full, elapsed: Self.frame) }
        firm.step(toward: outletsOnly, elapsed: Self.frame)
        for key in added.keys where base[key] == nil {
            #expect(abs((firm.shells[key] ?? -1) - 4.0 / 27) < 1e-9, "\(key)")
        }
        for _ in 0..<23 { firm.step(toward: outletsOnly, elapsed: Self.frame) }
        for key in added.keys where base[key] == nil { #expect(firm.shells[key] == 1, "\(key)") }
        for _ in 0..<27 { firm.step(toward: outletsOnly, elapsed: Self.frame) }
        #expect(firm.shells == base && firm.isSettled)
    }

    /// Applies `step` to `core` (a retry restores `start`); true when accepted.
    static func perform(_ step: Step, _ core: inout Core, start: Core) -> Bool {
        switch step {
        case .action(let action):
            return core.apply(action) == .accepted
        case .retry:
            core = start
            return true
        case .idle:
            return false
        }
    }

    /// Runs `frames` frames of `steps` (one per frame, refusals allowed) from `start` under `reducedFlash`, retrying
    /// every `retryEvery` frames; returns the frames and the number of accepted steps. `cache` keeps each distinct
    /// state's snapshot (equal states give equal snapshots; a speed-up only).
    static func flicker(_ steps: [Step], start: Core, frames: Int, retryEvery: Int, reducedFlash: Bool = true,
                        cache: inout [String: Snapshot]) -> ([Frame], Int) {
        var core: Core = start
        var lights: Lights = Lights(reducedFlash: reducedFlash)
        lights.settle(to: snap(core))
        var result: [Frame] = [frameOf(lights)]
        var accepted: Int = 0
        for index in 0..<frames {
            let step: Step = index > 0 && index % retryEvery == 0 ? .retry : steps[index % steps.count]
            if perform(step, &core, start: start) { accepted += 1 }
            let key: String = "\(core.levelNumber) \(core.shownEpoch) \(core.play.fingerprint)"
            let snapshot: Snapshot = cache[key] ?? snap(core)
            cache[key] = snapshot
            lights.step(toward: snapshot, elapsed: frame)
            result.append(frameOf(lights))
        }
        return (result, accepted)
    }

    /// The legal move of the opening that flips the most shell targets: the move as a step and the flips (the first
    /// legal move with 0 flips when none flips one).
    static func change(_ opening: Core) -> (step: Step, flips: Int) {
        let play: ErosionPainterPlay = opening.play
        let puzzle: ErosionPainterPuzzle = ErosionPainterPuzzle(level: play.level)
        let position: ErosionPainterPuzzle.Position = ErosionPainterPuzzle.Position(
            arrangement: play.arrangement, actionsSpent: play.actionsSpent)
        let before: [Key: Double] = shellTargets(snap(opening))
        var best: (step: Step, flips: Int) = (.idle, 0)
        var first: Bool = true
        for move in puzzle.moves(in: position) {
            var changed: Core = opening
            guard changed.apply(act(move)) == .accepted else { continue }
            let after: [Key: Double] = shellTargets(snap(changed))
            var flips: Int = 0
            for key in before.keys where after[key] == nil { flips += 1 }
            for key in after.keys where before[key] == nil { flips += 1 }
            if first || flips > best.flips { best = (.action(act(move)), flips) }
            first = false
        }
        return best
    }

    /// A playing core of the primary level (the certified arrangement, else the opening) with a shown epoch e at which
    /// some shell target differs from epoch e + 1, and the steps showing e and e + 1; nil when no epoch changes one.
    static func epochFlip(_ opening: Core) throws -> (start: Core, a: Step, b: Step)? {
        var planned: Core = opening
        for action in try planActions() { _ = planned.apply(act(action)) }
        for base in [planned, opening] {
            let epochs: Int = base.play.report.epochs.count
            guard epochs > 0 else { continue }
            for epoch in 0..<epochs {
                var a: Core = base
                var b: Core = base
                _ = a.apply(act("erosion.show", [Double(epoch)]))
                _ = b.apply(act("erosion.show", [Double(epoch + 1)]))
                if shellTargets(snap(a)) != shellTargets(snap(b)) {
                    return (base, .action(act("erosion.show", [Double(epoch)])),
                            .action(act("erosion.show", [Double(epoch + 1)])))
                }
            }
        }
        return nil
    }

    @Test func aScriptedWinStaysWithinTheLimits() throws {
        var core: Core = try Self.start()
        var lights: Lights = Lights(reducedFlash: true)
        lights.settle(to: Self.snap(core))
        var frames: [Frame] = [Self.frameOf(lights)]
        let wins: [Step] = try Self.winning()
        var script: [Step] = [wins[0], Self.undo, Self.redo]
        for index in 1..<wins.count { script.append(wins[index]) }
        let opening: Core = core
        for step in script {
            #expect(Self.perform(step, &core, start: opening))
            lights.step(toward: Self.snap(core), elapsed: Self.frame)
            frames.append(Self.frameOf(lights))
        }
        #expect(core.play.stage == .won)
        let wonSnapshot: Snapshot = Self.snap(core)
        for _ in 0..<60 {
            lights.step(toward: wonSnapshot, elapsed: Self.frame)
            frames.append(Self.frameOf(lights))
        }
        Self.expectAtTargets(lights, wonSnapshot)
        #expect(lights.glow == 1 && lights.won == 1)
        #expect(core.apply(Self.act("level.next")) == .accepted)
        #expect(core.levelNumber == Self.primaryNumber + 1 && core.play.stage == .playing)
        let nextSnapshot: Snapshot = Self.snap(core)
        for _ in 0..<60 {
            lights.step(toward: nextSnapshot, elapsed: Self.frame)
            frames.append(Self.frameOf(lights))
        }
        Self.expectAtTargets(lights, nextSnapshot)
        #expect(lights.glow == 0.7 && lights.won == 0)
        Self.expectWithinLimits(frames, "scripted win")
    }

    /// The flicker patterns, each with its start, its steps and the fewest accepted steps it must make in 300 frames
    /// (the bounds leave room below what the patterns reach, so they only show that the patterns keep changing state).
    static func patterns(_ opening: Core) throws -> [(name: String, start: Core, steps: [Step], least: Int)] {
        let (changed, _): (Step, Int) = change(opening)
        let wins: [Step] = try winning()
        var changeRedone: [Step] = [changed]
        for _ in 0..<5 { changeRedone += [undo, redo] }
        changeRedone.append(undo)
        var runRedone: [Step] = [run]
        for _ in 0..<5 { runRedone += [undo, redo] }
        runRedone.append(undo)
        var result: [(name: String, start: Core, steps: [Step], least: Int)] = [
            ("change undone and redone", opening, changeRedone, 150),
            ("failed run undone and redone", opening, runRedone, 150),
            ("change level every frame", opening, [previous, Step.retry], 200),
            ("failure and change level", opening, [run, previous, Step.retry], 200),
            ("win and retry", opening, wins + [Step.retry], 150),
            ("win and next level", opening, wins + [next, Step.retry], 150),
        ]
        if let flip = try epochFlip(opening) {
            result.append(("shown epoch back and forth", flip.start, [flip.a, flip.b], 250))
        } else {
            Issue.record("no shown epoch flips a shell on level \(primaryNumber)")
        }
        return result
    }

    @Test func adversarialFlickerWithRetriesStaysWithinTheLimits() throws {
        let opening: Core = try Self.start()
        var cache: [String: Snapshot] = [:]
        let patterns: [(name: String, start: Core, steps: [Step], least: Int)] = try Self.patterns(opening)
        #expect(patterns.count == 7)
        for retry in [17, 45, 300] {
            for pattern in patterns {
                let (frames, accepted): ([Frame], Int) = Self.flicker(pattern.steps, start: pattern.start,
                                                                      frames: 300, retryEvery: retry, cache: &cache)
                let name: String = "\(pattern.name), retry \(retry)"
                #expect(accepted >= pattern.least, "\(name): \(accepted) accepted")
                #expect(frames.count == 301)
                Self.expectWithinLimits(frames, name)
            }
        }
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
        // Without Reduce Flashing a failed run undone every 9 frames would blink; the slower fade holds the limit.
        var steps: [Step] = [Self.run]
        for _ in 0..<8 { steps.append(.idle) }
        steps.append(Self.undo)
        for _ in 0..<8 { steps.append(.idle) }
        let opening: Core = try Self.start()
        var cache: [String: Snapshot] = [:]
        let (fast, _): ([Frame], Int) = Self.flicker(steps, start: opening, frames: 243, retryEvery: 1_000,
                                                     reducedFlash: false, cache: &cache)
        let (slow, _): ([Frame], Int) = Self.flicker(steps, start: opening, frames: 240, retryEvery: 1_000,
                                                     cache: &cache)
        #expect(Lights.maxHalfRangeCrossingsPerSecond(Self.samples(fast), frameRate: 60) > 3)
        Self.expectWithinLimits(slow, "nine-frame failure flicker")
        let last: Frame = fast[fast.count - 1]
        #expect(last.glow == 0.35 && last.won == 0)
        // The same for the shown epoch stepped every 9 frames: the shells blink normally, not under Reduce Flashing.
        if let flip = try Self.epochFlip(opening) {
            var epochs: [Step] = [flip.a]
            for _ in 0..<8 { epochs.append(.idle) }
            epochs.append(flip.b)
            for _ in 0..<8 { epochs.append(.idle) }
            let (blink, _): ([Frame], Int) = Self.flicker(epochs, start: flip.start, frames: 240, retryEvery: 1_000,
                                                          reducedFlash: false, cache: &cache)
            let (calm, _): ([Frame], Int) = Self.flicker(epochs, start: flip.start, frames: 240, retryEvery: 1_000,
                                                         cache: &cache)
            #expect(Lights.maxHalfRangeCrossingsPerSecond(Self.samples(blink), frameRate: 60) > 3)
            Self.expectWithinLimits(calm, "nine-frame epoch flicker")
        }
    }
}
