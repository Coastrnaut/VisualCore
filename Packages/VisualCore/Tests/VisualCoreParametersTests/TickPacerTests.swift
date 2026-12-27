// TickPacerTests — feature R03-G19-06 T-R03G1906-007 (contract
// specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md §1: state table, P1 … P7; FR-R03G1906-006,
// SC-R03G1906-006). Every test counts in frame numbers; no clock is read. The series tests read the promises off the
// answers alone, and a reference pacer that keeps a plain list of changes is compared over seeded series.
import Testing
import VisualCoreParameters

@Suite struct TickPacerTests {
    typealias Pacer = TickPacer<Int>
    typealias State = TickState<Int>
    typealias Picture = TickPicture<Int>

    /// One call: the frame, what is wanted and how long a step would take.
    struct Ask {
        var frame: Int
        var wanted: State
        var length: Int = 20
    }

    /// One change as the answers show it: a cut (`first` = `last`) or a step from its first to its last frame.
    struct Change {
        var isCut: Bool
        var from: Int
        var to: Int
        var first: Int
        var last: Int
        var direction: Int { isCut ? 0 : to - from }
    }

    static func at(_ tick: Int, _ content: Int = 0) -> State { State(content: content, tick: tick) }

    // MARK: Series with frame numbers that never fall

    /// The named 180-call series of the contract.
    static func risingSeries() -> [(name: String, asks: [Ask])] {
        var all: [(name: String, asks: [Ask])] = []
        func add(_ name: String, _ ask: (Int) -> Ask) {
            var asks: [Ask] = []
            for index in 0..<180 { asks.append(ask(index)) }
            all.append((name: name, asks: asks))
        }
        for period in [1, 2, 7, 11, 27] {
            add("ticks, period \(period)") { Ask(frame: $0, wanted: at(1 + ($0 / period) % 2)) }
            add("contents, period \(period)") { Ask(frame: $0, wanted: at(1, ($0 / period) % 2)) }
            add("both, period \(period)") { Ask(frame: $0, wanted: at(($0 / period) % 3, ($0 / 40) % 2)) }
            add("cuts only, period \(period)") { Ask(frame: $0, wanted: at(($0 / period) % 2), length: 0) }
        }
        add("a way there and back") { Ask(frame: $0, wanted: at($0 < 90 ? $0 / 20 : 8 - $0 / 20)) }
        add("another level") { Ask(frame: $0, wanted: $0 < 65 ? at($0 / 20) : at(0, 7)) }
        add("length switched") { Ask(frame: $0, wanted: at(($0 / 9) % 2), length: ($0 / 25) % 2 == 0 ? 20 : 0) }
        add("skipped frames") { Ask(frame: 3 * $0, wanted: at(($0 / 5) % 3)) }
        add("repeated frames") { Ask(frame: $0 / 2, wanted: at(($0 / 30) % 3)) }
        return all
    }

    /// Runs `asks` and lists the changes, checking on the way that the answers fit together (P3, P4).
    static func changes(_ asks: [Ask], _ name: String) throws -> [Change] {
        var pacer: Pacer = try #require(Pacer())
        var changes: [Change] = []
        var rest: State?
        var running: Int?
        for ask in asks {
            let label: String = "\(name), frame \(ask.frame)"
            switch pacer.picture(at: ask.frame, wanted: ask.wanted, stepLength: ask.length) {
            case .hold:
                #expect(running == nil, "\(label): a step has a hole")
            case .cut(let state):
                #expect(running == nil && state == ask.wanted, "\(label): a cut inside a step or to an old wish")
                changes.append(Change(isCut: true, from: state.tick, to: state.tick, first: ask.frame, last: ask.frame))
                rest = state
            case .step(let from, let to, let frame, let length):
                if frame == 0, running == nil || changes.last?.first != ask.frame {
                    // A step may begin on the frame the one before it ended.
                    if let open = running, let index = changes.indices.last {
                        #expect(ask.frame - changes[index].first >= open, "\(label): the step before was cut short")
                        changes[index].last = ask.frame
                    }
                    #expect(rest?.tick == from && abs(to - from) == 1, "\(label): \(from) to \(to)")
                    #expect(ask.wanted == at(to, rest?.content ?? -1), "\(label): not the newest wish")
                    #expect(length == ask.length && length >= 16, "\(label): length \(length)")
                    changes.append(Change(isCut: false, from: from, to: to, first: ask.frame, last: ask.frame))
                    rest = at(to, ask.wanted.content)
                    running = length
                    continue
                }
                let index: Int = changes.count - 1
                #expect(running == length, "\(label): the length changed")
                #expect(changes[index].from == from && changes[index].to == to, "\(label): another step")
                #expect(frame == min(ask.frame - changes[index].first, length), "\(label): frame \(frame)")
                changes[index].last = ask.frame
                if frame == length { running = nil }
            }
            #expect(pacer.shown == rest, "\(label)")
            #expect(pacer.isStepping == (running != nil), "\(label)")
        }
        return changes
    }

    // MARK: The table and the falling frame number

    @Test func everyTableRow() throws {
        var pacer: Pacer = try #require(Pacer())
        #expect(pacer.shown == nil && !pacer.isStepping)
        // Nothing drawn: a cut at once.
        #expect(pacer.picture(at: 0, wanted: Self.at(2), stepLength: 20) == .cut(Self.at(2)))
        // At rest: the shown state, a step that must wait, a cut that must wait.
        #expect(pacer.picture(at: 1, wanted: Self.at(2), stepLength: 20) == .hold)
        #expect(pacer.picture(at: 5, wanted: Self.at(3), stepLength: 20) == .hold)
        #expect(pacer.picture(at: 5, wanted: Self.at(2, 1), stepLength: 20) == .hold)
        // A step begins, runs whatever is wanted, and ends.
        #expect(pacer.picture(at: 6, wanted: Self.at(3), stepLength: 20) == .step(from: 2, to: 3, frame: 0, length: 20))
        #expect(pacer.isStepping && pacer.shown == Self.at(3))
        #expect(
            pacer.picture(at: 25, wanted: Self.at(9, 4), stepLength: 0) == .step(from: 2, to: 3, frame: 19, length: 20))
        #expect(
            pacer.picture(at: 26, wanted: Self.at(3), stepLength: 20) == .step(from: 2, to: 3, frame: 20, length: 20))
        #expect(!pacer.isStepping && pacer.shown == Self.at(3))
        // Any other wish: held for the tenth frame, then cut.
        #expect(pacer.picture(at: 35, wanted: Self.at(3, 1), stepLength: 20) == .hold)
        #expect(pacer.picture(at: 36, wanted: Self.at(3, 1), stepLength: 20) == .cut(Self.at(3, 1)))
        // A falling frame number at rest: hold, and the count begins again.
        #expect(pacer.picture(at: 30, wanted: Self.at(3), stepLength: 20) == .hold)
        #expect(pacer.picture(at: 39, wanted: Self.at(3), stepLength: 20) == .hold)
        #expect(pacer.picture(at: 40, wanted: Self.at(3), stepLength: 20) == .cut(Self.at(3)))
        // A falling frame number inside a step: the end tick at once.
        #expect(
            pacer.picture(at: 46, wanted: Self.at(4), stepLength: 20) == .step(from: 3, to: 4, frame: 0, length: 20))
        #expect(
            pacer.picture(at: 45, wanted: Self.at(9), stepLength: 20) == .step(from: 3, to: 4, frame: 20, length: 20))
        #expect(!pacer.isStepping && pacer.shown == Self.at(4))
    }

    @Test func fallingFrameNeverDrawsAtOnce() throws {
        // At rest, long after the last change: the picture stays and the next change waits ten frames, cut or step.
        for wanted in [Self.at(2), Self.at(5), Self.at(1, 3)] {
            var pacer: Pacer = try #require(Pacer())
            pacer.picture(at: 1000, wanted: Self.at(1), stepLength: 20)
            #expect(pacer.picture(at: 1500, wanted: Self.at(1), stepLength: 20) == .hold)
            for frame in 3...12 {
                #expect(pacer.picture(at: frame, wanted: wanted, stepLength: 20) == .hold, "\(wanted), \(frame)")
            }
            #expect(pacer.picture(at: 13, wanted: wanted, stepLength: 20) != .hold, "\(wanted)")
            #expect(pacer.shown == wanted)
        }
        // Inside a step: its end is shown, and even a step in the same direction waits ten frames, not six, not none.
        var pacer: Pacer = try #require(Pacer())
        pacer.picture(at: 100, wanted: Self.at(1), stepLength: 20)
        #expect(
            pacer.picture(at: 106, wanted: Self.at(2), stepLength: 20) == .step(from: 1, to: 2, frame: 0, length: 20))
        #expect(
            pacer.picture(at: 4, wanted: Self.at(3), stepLength: 20) == .step(from: 1, to: 2, frame: 20, length: 20))
        for frame in 5...13 {
            #expect(pacer.picture(at: frame, wanted: Self.at(3), stepLength: 20) == .hold, "\(frame)")
        }
        #expect(
            pacer.picture(at: 14, wanted: Self.at(3), stepLength: 20) == .step(from: 2, to: 3, frame: 0, length: 20))
        // That step ended the fresh count: the opposite step after it waits the usual six frames.
        #expect(
            pacer.picture(at: 34, wanted: Self.at(2), stepLength: 20) == .step(from: 2, to: 3, frame: 20, length: 20))
        #expect(pacer.picture(at: 39, wanted: Self.at(2), stepLength: 20) == .hold)
        #expect(
            pacer.picture(at: 40, wanted: Self.at(2), stepLength: 20) == .step(from: 3, to: 2, frame: 0, length: 20))
        // Falling again and again only makes it wait longer.
        var falling: Pacer = try #require(Pacer())
        falling.picture(at: 500, wanted: Self.at(1), stepLength: 20)
        for frame in stride(from: 499, through: 0, by: -1) {
            #expect(falling.picture(at: frame, wanted: Self.at(4), stepLength: 20) == .hold, "\(frame)")
        }
        #expect(falling.picture(at: 9, wanted: Self.at(4), stepLength: 20) == .hold)
        #expect(falling.picture(at: 10, wanted: Self.at(4), stepLength: 20) == .cut(Self.at(4)))
        // A count that restarts one frame after every step began: the jumps lie at least eleven drawn frames apart.
        var restarted: Pacer = try #require(Pacer())
        var frame: Int = 0
        var jumps: [Int] = []
        for call in 0..<600 {
            let tick: Int = call == 0 ? 0 : (jumps.count + 1) % 2
            let picture: Picture = restarted.picture(at: frame, wanted: Self.at(tick), stepLength: 20)
            if case .step(_, _, 20, 20) = picture { jumps.append(call) }
            if case .step(_, _, 1, 20) = picture { frame = 0 } else { frame += 1 }
        }
        #expect(jumps.count >= 40, "\(jumps.count) jumps")
        for index in jumps.indices.dropFirst() { #expect(jumps[index] - jumps[index - 1] >= 11, "jump \(index)") }
    }

    // MARK: The promises over series

    @Test func cutsLieTenFramesApart() throws {
        var cuts: Int = 0
        for series in Self.risingSeries() {
            let changes: [Change] = try Self.changes(series.asks, series.name)
            #expect(changes.count >= 3, "\(series.name): \(changes.count) changes")
            for index in changes.indices.dropFirst() where changes[index].isCut {
                cuts += 1
                let gap: Int = changes[index].first - changes[index - 1].last
                #expect(gap >= 10, "\(series.name): a cut \(gap) frames after the last change")
            }
        }
        #expect(cuts >= 100, "\(cuts) cuts")
        // The exact frame: a wish of every frame is cut on 10, 20, 30 …
        var asks: [Ask] = []
        for frame in 0..<180 { asks.append(Ask(frame: frame, wanted: Self.at(0, frame))) }
        let frames: [Int] = try Self.changes(asks, "a content on every frame").map(\.first)
        #expect(frames == Array(stride(from: 0, to: 180, by: 10)))
    }

    @Test func oppositeStepRests() throws {
        var turns: Int = 0
        for series in Self.risingSeries() {
            let changes: [Change] = try Self.changes(series.asks, series.name)
            for index in changes.indices.dropFirst() where !changes[index].isCut {
                guard changes[index].direction != changes[index - 1].direction else { continue }
                turns += 1
                let gap: Int = changes[index].first - changes[index - 1].last
                #expect(gap >= 6, "\(series.name): a turn \(gap) frames after the last change")
            }
        }
        #expect(turns >= 30, "\(turns) turns")
        // The exact frame, after a cut and after a step; a longer rest is kept as well.
        for rest in [6, 9, 60] {
            var pacer: Pacer = try #require(Pacer(turnRest: rest))
            pacer.picture(at: 0, wanted: Self.at(1), stepLength: 20)
            #expect(pacer.picture(at: rest - 1, wanted: Self.at(2), stepLength: 20) == .hold)
            #expect(
                pacer.picture(at: rest, wanted: Self.at(2), stepLength: 20)
                    == .step(from: 1, to: 2, frame: 0, length: 20))
            #expect(
                pacer.picture(at: rest + 20, wanted: Self.at(1), stepLength: 20)
                    == .step(from: 1, to: 2, frame: 20, length: 20))
            #expect(pacer.picture(at: 2 * rest + 19, wanted: Self.at(1), stepLength: 20) == .hold)
            #expect(
                pacer.picture(at: 2 * rest + 20, wanted: Self.at(1), stepLength: 20)
                    == .step(from: 2, to: 1, frame: 0, length: 20))
        }
    }

    @Test func stepIsDrawnToItsEnd() throws {
        // Every frame of one step, while the wish and the length change on every frame.
        for length in [16, 20, 45] {
            var pacer: Pacer = try #require(Pacer())
            pacer.picture(at: 0, wanted: Self.at(4), stepLength: length)
            #expect(
                pacer.picture(at: 8, wanted: Self.at(3), stepLength: length)
                    == .step(from: 4, to: 3, frame: 0, length: length))
            for frame in 1...length {
                let wanted: State = Self.at(frame % 7, frame % 3)
                #expect(
                    pacer.picture(at: 8 + frame, wanted: wanted, stepLength: frame % 40)
                        == .step(from: 4, to: 3, frame: frame, length: length), "frame \(frame) of \(length)")
                #expect(pacer.isStepping == (frame < length))
            }
        }
        // `changes` checks the same for every step of the series; here only that finished steps were there.
        var finished: Int = 0
        for series in Self.risingSeries() {
            for change in try Self.changes(series.asks, series.name) where !change.isCut {
                if change.last - change.first >= 20 { finished += 1 }
            }
        }
        #expect(finished >= 40, "\(finished) finished steps")
    }

    @Test func stepsJoinAdjacentTicksOfOneContent() throws {
        // Three ticks in one direction: a step every 20 frames without a pause, each from where the last one ended.
        for direction in [1, -1] {
            var asks: [Ask] = []
            for frame in 0..<180 {
                let done: Int = min(max(frame - 6, 0) / 20 + 1, 3)
                asks.append(Ask(frame: frame, wanted: Self.at(5 + (frame < 6 ? 0 : direction * done))))
            }
            let changes: [Change] = try Self.changes(asks, "direction \(direction)")
            #expect(changes.map(\.first) == [0, 6, 26, 46])
            #expect(changes.map(\.last) == [0, 26, 46, 66])
            #expect(changes.map(\.to) == [5, 5 + direction, 5 + 2 * direction, 5 + 3 * direction])
        }
        // Two ticks away, or a length below the shortest step: no step.
        var pacer: Pacer = try #require(Pacer())
        pacer.picture(at: 0, wanted: Self.at(1), stepLength: 20)
        #expect(pacer.picture(at: 9, wanted: Self.at(3), stepLength: 20) == .hold)
        #expect(pacer.picture(at: 10, wanted: Self.at(3), stepLength: 20) == .cut(Self.at(3)))
        #expect(Pacer.shortestStep == 16)
        #expect(pacer.picture(at: 19, wanted: Self.at(4), stepLength: 15) == .hold)
        #expect(pacer.picture(at: 20, wanted: Self.at(4), stepLength: 15) == .cut(Self.at(4)))
        #expect(
            pacer.picture(at: 30, wanted: Self.at(5), stepLength: 16) == .step(from: 4, to: 5, frame: 0, length: 16))
    }

    @Test func newestStateIsAtRestWithinTheBound() throws {
        // After every call of every series the wish stands still: 46 frames later it is at rest.
        for series in Self.risingSeries() {
            var pacer: Pacer = try #require(Pacer())
            for ask in series.asks {
                pacer.picture(at: ask.frame, wanted: ask.wanted, stepLength: ask.length)
                var ahead: Pacer = pacer
                for later in 1...46 {
                    ahead.picture(at: ask.frame + later, wanted: ask.wanted, stepLength: ask.length)
                }
                #expect(!ahead.isStepping && ahead.shown == ask.wanted, "\(series.name), frame \(ask.frame)")
            }
        }
        // The bound is met: the way back is wanted on the frame the step begins.
        var pacer: Pacer = try #require(Pacer())
        pacer.picture(at: 0, wanted: Self.at(1), stepLength: 20)
        pacer.picture(at: 10, wanted: Self.at(2), stepLength: 20)
        for frame in 10...55 {
            pacer.picture(at: frame, wanted: Self.at(1), stepLength: 20)
            #expect(pacer.isStepping || pacer.shown == Self.at(2), "frame \(frame)")
        }
        #expect(
            pacer.picture(at: 56, wanted: Self.at(1), stepLength: 20) == .step(from: 2, to: 1, frame: 20, length: 20))
        #expect(!pacer.isStepping && pacer.shown == Self.at(1))
        // Nothing is queued: a wish that passed by during a step is never drawn.
        var passing: Pacer = try #require(Pacer())
        passing.picture(at: 0, wanted: Self.at(1), stepLength: 20)
        for frame in 10..<30 { passing.picture(at: frame, wanted: Self.at(frame == 10 ? 2 : 7), stepLength: 20) }
        for frame in 30...90 {
            passing.picture(at: frame, wanted: Self.at(2), stepLength: 20)
            #expect(passing.shown == Self.at(2), "frame \(frame)")
        }
    }

    @Test func sameCallsSameAnswers() throws {
        for series in Self.risingSeries() {
            var first: Pacer = try #require(Pacer())
            var second: Pacer = try #require(Pacer())
            for ask in series.asks {
                let answer: Picture = first.picture(at: ask.frame, wanted: ask.wanted, stepLength: ask.length)
                #expect(second.picture(at: ask.frame, wanted: ask.wanted, stepLength: ask.length) == answer)
                #expect(first == second)
            }
        }
        // A repeated frame is no time: after a cut, inside a step, on its last frame.
        var pacer: Pacer = try #require(Pacer())
        pacer.picture(at: 5, wanted: Self.at(1), stepLength: 20)
        for _ in 0..<30 { #expect(pacer.picture(at: 5, wanted: Self.at(2), stepLength: 20) == .hold) }
        for _ in 0..<30 {
            #expect(
                pacer.picture(at: 11, wanted: Self.at(2), stepLength: 20)
                    == .step(from: 1, to: 2, frame: 0, length: 20))
        }
        for _ in 0..<30 {
            #expect(
                pacer.picture(at: 18, wanted: Self.at(2), stepLength: 20)
                    == .step(from: 1, to: 2, frame: 7, length: 20))
        }
        #expect(
            pacer.picture(at: 31, wanted: Self.at(1), stepLength: 20) == .step(from: 1, to: 2, frame: 20, length: 20))
        for _ in 0..<30 { #expect(pacer.picture(at: 31, wanted: Self.at(1), stepLength: 20) == .hold) }
        #expect(pacer.shown == Self.at(2) && !pacer.isStepping)
    }

    // MARK: Lengths, contents and frame numbers

    @Test func stepLengthSwitchedMidStep() throws {
        var pacer: Pacer = try #require(Pacer())
        pacer.picture(at: 0, wanted: Self.at(1), stepLength: 20)
        pacer.picture(at: 6, wanted: Self.at(2), stepLength: 20)
        // Reduce Motion on at frame 10: the rest of the step is still answered.
        for frame in 10...26 {
            #expect(
                pacer.picture(at: frame, wanted: Self.at(3), stepLength: 0)
                    == .step(from: 1, to: 2, frame: frame - 6, length: 20), "frame \(frame)")
        }
        // Then every change is a cut, ten frames after the planned end, also to the next tick.
        for frame in 27...35 { #expect(pacer.picture(at: frame, wanted: Self.at(3), stepLength: 0) == .hold) }
        #expect(pacer.picture(at: 36, wanted: Self.at(3), stepLength: 0) == .cut(Self.at(3)))
        // Off again: a step after the turn rest, in the old direction too, because a cut lies between.
        for frame in 37...41 { #expect(pacer.picture(at: frame, wanted: Self.at(4), stepLength: 20) == .hold) }
        #expect(
            pacer.picture(at: 42, wanted: Self.at(4), stepLength: 20) == .step(from: 3, to: 4, frame: 0, length: 20))
    }

    @Test func anotherContentIsACut() throws {
        // The next tick of another content is no step, and neither is the same tick.
        for wanted in [Self.at(2, 1), Self.at(1, 1), Self.at(0, 1)] {
            var pacer: Pacer = try #require(Pacer())
            pacer.picture(at: 0, wanted: Self.at(1), stepLength: 20)
            for frame in 1...9 { #expect(pacer.picture(at: frame, wanted: wanted, stepLength: 20) == .hold) }
            #expect(pacer.picture(at: 10, wanted: wanted, stepLength: 20) == .cut(wanted))
            #expect(pacer.shown == wanted && !pacer.isStepping)
        }
        // Another content that is wanted during a step waits for its end and ten frames more.
        var pacer: Pacer = try #require(Pacer())
        pacer.picture(at: 0, wanted: Self.at(1), stepLength: 20)
        pacer.picture(at: 6, wanted: Self.at(2), stepLength: 20)
        for frame in 7...35 {
            pacer.picture(at: frame, wanted: Self.at(2, 1), stepLength: 20)
            #expect(pacer.shown == Self.at(2), "frame \(frame)")
        }
        #expect(pacer.picture(at: 36, wanted: Self.at(2, 1), stepLength: 20) == .cut(Self.at(2, 1)))
    }

    @Test func skippedFramesEndTheStep() throws {
        var pacer: Pacer = try #require(Pacer())
        pacer.picture(at: 0, wanted: Self.at(1), stepLength: 20)
        pacer.picture(at: 6, wanted: Self.at(2), stepLength: 20)
        #expect(
            pacer.picture(at: 16, wanted: Self.at(2), stepLength: 20) == .step(from: 1, to: 2, frame: 10, length: 20))
        // Frame 26 is never drawn: the end is shown on frame 90, and the count runs from there.
        #expect(
            pacer.picture(at: 90, wanted: Self.at(1), stepLength: 20) == .step(from: 1, to: 2, frame: 20, length: 20))
        #expect(!pacer.isStepping)
        #expect(pacer.picture(at: 95, wanted: Self.at(1), stepLength: 20) == .hold)
        #expect(
            pacer.picture(at: 96, wanted: Self.at(1), stepLength: 20) == .step(from: 2, to: 1, frame: 0, length: 20))
        // In the same direction the next step begins on the late frame itself, never in its middle.
        #expect(
            pacer.picture(at: 300, wanted: Self.at(0), stepLength: 20) == .step(from: 1, to: 0, frame: 0, length: 20))
        #expect(pacer.isStepping && pacer.shown == Self.at(0))
    }

    @Test func extremeFramesDoNotTrap() throws {
        var pacer: Pacer = try #require(Pacer())
        #expect(pacer.picture(at: Int.min, wanted: Self.at(1), stepLength: Int.max) == .cut(Self.at(1)))
        #expect(
            pacer.picture(at: Int.min + 6, wanted: Self.at(2), stepLength: 20)
                == .step(from: 1, to: 2, frame: 0, length: 20))
        #expect(
            pacer.picture(at: Int.max, wanted: Self.at(2), stepLength: 20)
                == .step(from: 1, to: 2, frame: 20, length: 20))
        #expect(pacer.picture(at: Int.max, wanted: Self.at(9), stepLength: Int.min) == .hold)
        #expect(pacer.picture(at: Int.min, wanted: Self.at(9), stepLength: 20) == .hold)
        #expect(pacer.picture(at: Int.max, wanted: Self.at(9), stepLength: 20) == .cut(Self.at(9)))
        // The longest step, over the whole range of frame numbers.
        var long: Pacer = try #require(Pacer())
        long.picture(at: Int.min, wanted: Self.at(1), stepLength: Int.max)
        long.picture(at: -1, wanted: Self.at(2), stepLength: Int.max)
        #expect(
            long.picture(at: Int.max - 2, wanted: Self.at(2), stepLength: Int.max)
                == .step(from: 1, to: 2, frame: Int.max - 1, length: Int.max))
        #expect(
            long.picture(at: Int.max, wanted: Self.at(2), stepLength: Int.max)
                == .step(from: 1, to: 2, frame: Int.max, length: Int.max))
        // The distance of the lowest and the highest tick is no single step.
        var ticks: Pacer = try #require(Pacer())
        ticks.picture(at: 0, wanted: Self.at(Int.min), stepLength: 20)
        #expect(ticks.picture(at: 10, wanted: Self.at(Int.max), stepLength: 20) == .cut(Self.at(Int.max)))
        #expect(ticks.picture(at: 20, wanted: Self.at(Int.min), stepLength: 20) == .cut(Self.at(Int.min)))
        #expect(
            ticks.picture(at: 30, wanted: Self.at(Int.min + 1), stepLength: 20)
                == .step(from: Int.min, to: Int.min + 1, frame: 0, length: 20))
    }

    // MARK: The reference pacer

    /// SplitMix64, written out: the same seeds give the same series on every machine.
    struct SeededNumbers {
        var state: UInt64
        mutating func below(_ bound: Int) -> Int {
            state &+= 0x9E37_79B9_7F4A_7C15
            var mixed: UInt64 = state
            mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
            mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
            mixed ^= mixed >> 31
            return Int(mixed % UInt64(bound))
        }
    }

    /// The pacer as a plain list of everything that happened; each answer is read from the last entry.
    struct ReferencePacer {
        enum Entry {
            case cut(State, frame: Int)
            case step(content: Int, from: Int, to: Int, first: Int, length: Int, end: Int?)
            case fall(State, frame: Int)
        }

        let turnRest: Int
        let cutGap: Int
        var entries: [Entry] = []
        var frames: [Int] = []

        mutating func picture(at frame: Int, wanted: State, stepLength: Int) -> Picture {
            defer { frames.append(frame) }
            guard let entry = entries.last, let before = frames.last else {
                entries.append(.cut(wanted, frame: frame))
                return .cut(wanted)
            }
            var unchanged: Picture = .hold
            let shown: State
            let since: Int
            let restUp: Int
            let restDown: Int
            switch entry {
            case .cut(let state, let last):
                (shown, since, restUp, restDown) = (state, last, turnRest, turnRest)
            case .fall(let state, let last):
                let longer: Int = max(turnRest, cutGap)
                (shown, since, restUp, restDown) = (state, last, longer, longer)
            case .step(let content, let from, let to, let first, let length, let end):
                shown = State(content: content, tick: to)
                (restUp, restDown) = to > from ? (0, turnRest) : (turnRest, 0)
                if let end {
                    since = end
                } else {
                    if frame >= before, frame - first < length {
                        return .step(from: from, to: to, frame: frame - first, length: length)
                    }
                    entries[entries.count - 1] = .step(
                        content: content, from: from, to: to, first: first, length: length, end: frame)
                    since = frame
                    unchanged = .step(from: from, to: to, frame: length, length: length)
                }
            }
            if frame < before {
                entries.append(.fall(shown, frame: frame))
                return unchanged
            }
            if wanted == shown { return unchanged }
            let distance: Int = wanted.tick - shown.tick
            if wanted.content == shown.content, abs(distance) == 1, stepLength >= 16 {
                guard frame - since >= (distance > 0 ? restUp : restDown) else { return unchanged }
                entries.append(
                    .step(
                        content: shown.content, from: shown.tick, to: wanted.tick, first: frame, length: stepLength,
                        end: nil))
                return .step(from: shown.tick, to: wanted.tick, frame: 0, length: stepLength)
            }
            guard frame - since >= cutGap else { return unchanged }
            entries.append(.cut(wanted, frame: frame))
            return .cut(wanted)
        }
    }

    @Test func matchesTheReferencePacer() throws {
        let lengths: [Int] = [20, 20, 16, 24, 15, 0]
        var cuts: Int = 0
        var steps: Int = 0
        var falls: Int = 0
        for seed in 0..<200 {
            var numbers: SeededNumbers = SeededNumbers(state: 1906 + UInt64(seed))
            let turnRest: Int = [6, 6, 9, 17][numbers.below(4)]
            let cutGap: Int = [10, 10, 12, 24][numbers.below(4)]
            var pacer: Pacer = try #require(Pacer(turnRest: turnRest, cutGap: cutGap))
            var reference: ReferencePacer = ReferencePacer(turnRest: turnRest, cutGap: cutGap)
            var frame: Int = numbers.below(1000)
            var tick: Int = 3
            var content: Int = 0
            var length: Int = 20
            for call in 0..<180 {
                let wanted: State = Self.at(tick, content)
                let answer: Picture = pacer.picture(at: frame, wanted: wanted, stepLength: length)
                let expected: Picture = reference.picture(at: frame, wanted: wanted, stepLength: length)
                try #require(answer == expected, "series \(seed), call \(call), frame \(frame)")
                let time: Int = numbers.below(100)
                if time < 85 {
                    frame += 1
                } else if time < 93 {
                    frame += numbers.below(30)
                } else if time < 96 {
                    frame -= 1 + numbers.below(40)
                }
                let wish: Int = numbers.below(100)
                if wish < 12 {
                    tick += 1
                } else if wish < 24 {
                    tick -= 1
                } else if wish < 26 {
                    tick = numbers.below(8)
                } else if wish < 28 {
                    content = numbers.below(3)
                } else if wish < 30 {
                    length = lengths[numbers.below(6)]
                }
            }
            for entry in reference.entries {
                switch entry {
                case .cut: cuts += 1
                case .step: steps += 1
                case .fall: falls += 1
                }
            }
        }
        #expect(cuts >= 400 && steps >= 400 && falls >= 400, "\(cuts) cuts, \(steps) steps, \(falls) falls")
    }

    @Test func initRefusesOutOfRange() throws {
        for turnRest in [5, 61, 0, -6, Int.min, Int.max] { #expect(Pacer(turnRest: turnRest) == nil, "\(turnRest)") }
        for cutGap in [9, 61, 0, -10, Int.min, Int.max] { #expect(Pacer(cutGap: cutGap) == nil, "\(cutGap)") }
        #expect(Pacer(turnRest: 5, cutGap: 9) == nil)
        let standard: Pacer = try #require(Pacer())
        #expect(standard.turnRest == 6 && standard.cutGap == 10)
        #expect(Pacer.shortestTurnRest == 6 && Pacer.shortestCutGap == 10)
        let longest: Pacer = try #require(Pacer(turnRest: 60, cutGap: 60))
        #expect(longest.turnRest == 60 && longest.cutGap == 60)
    }
}
