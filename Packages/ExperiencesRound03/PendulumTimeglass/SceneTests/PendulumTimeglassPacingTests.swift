// PendulumTimeglassPacingTests — feature R03-G19-06 T-R03G1906-042 (agent E) (FR-R03G1906-006; SC-R03G1906-006, host
// part; spec US5-3, US5-4, edge cases "The next level", "An edit during a step" and "The frame index goes backwards";
// contract specs/r03-g19-06-touch-and-spatial-interaction/contracts/shared.md §1, contracts/interaction.md). Host tests
// of the pace of Pendulum Timeglass's picture: `TickPacer` over the game's content, made from the standard settings.
//
// `Screen` plays the caller's and the drawing's part. It keeps the picture the answers add up to, the frame of every
// change, and every breach of the rules of the spec: two cuts and a step's end at least 10 frames apart, an opposite
// step or a step after a cut at least 6 frames after the last change, a step drawn frame by frame between neighbouring
// ticks. Time is the frame index alone; there is no clock.
import PendulumTimeglassCore
import Testing
import VisualCoreParameters
@testable import PendulumTimeglassScene

@Suite("PendulumTimeglassPacing")
struct PendulumTimeglassPacingTests {
    typealias Content = TimeglassPictureContent
    typealias Wanted = TickState<TimeglassPictureContent>
    typealias Picture = TickPicture<TimeglassPictureContent>

    enum LevelError: Error { case missing(String) }

    static func entry(_ id: String) throws -> TimeglassCurriculumEntry {
        for entry in try PendulumTimeglassCurriculum.load().entries where entry.level.id == id { return entry }
        throw LevelError.missing(id)
    }

    /// The content of `id` at its start; `slot` toggles that slot of pendulum 0, `chosen` selects it.
    static func content(_ id: String, toggled slot: Int? = nil, chosen: Int? = nil,
                        increaseContrast: Bool = false) throws -> Content {
        let level: PendulumTimeglassLevel = try entry(id).level
        var schedule: TimeglassSchedule = level.startSchedule
        if let slot {
            let toggle: TimeglassToggle = TimeglassToggle(pendulum: 0, slot: slot)
            schedule = try #require(PendulumTimeglassRun.applied(level, schedule, toggle))
        }
        var selection: TimeglassSelection?
        if let chosen { selection = TimeglassSelection(pendulum: 0, slot: chosen) }
        return Content(levelID: level.id, schedule: schedule, selection: selection,
                       gain: TimeglassInputSettings.standard.gain(increaseContrast: increaseContrast))
    }

    /// The picture and its changes over rising frame numbers.
    struct Screen {
        var pacer: TickPacer<Content>
        /// The state at rest, or the start of the running step.
        var rest: Wanted?
        var running: (from: Int, to: Int, start: Int, length: Int)?
        var lastChange: Int = 0
        /// The direction of the last step; 0 after a cut.
        var direction: Int = 0
        var cuts: [Int] = []
        var steps: [Int] = []
        var problems: [String] = []

        init() throws {
            let settings: TimeglassInputSettings = TimeglassInputSettings.standard
            pacer = try #require(TickPacer<Content>(turnRest: settings.turnRest, cutGap: settings.cutGap))
        }

        @discardableResult
        mutating func show(_ wanted: Wanted, at frame: Int, length: Int) -> Picture {
            let answer: Picture = pacer.picture(at: frame, wanted: wanted, stepLength: length)
            switch answer {
            case .hold:
                if running != nil { problems.append("frame \(frame): a step was left") }
            case .cut(let state):
                if running != nil { problems.append("frame \(frame): a cut inside a step") }
                if state != wanted { problems.append("frame \(frame): a cut to an old state") }
                if rest != nil {
                    if frame - lastChange < 10 { problems.append("a cut at \(frame), after \(lastChange)") }
                    cuts.append(frame)
                }
                rest = state
                direction = 0
                lastChange = frame
            case .step(let from, let to, let index, let total):
                if index == 0 { begin(from, to, total, at: frame, wanted: wanted) }
                guard let run = running else {
                    problems.append("frame \(frame): frame \(index) of no step")
                    return answer
                }
                let isSame: Bool = run.from == from && run.to == to && run.length == total
                if !isSame || frame - run.start != index {
                    problems.append("frame \(frame): \(answer) in a step from \(run)")
                }
                if index == total { end(at: frame) }
            }
            return answer
        }

        private mutating func begin(_ from: Int, _ to: Int, _ length: Int, at frame: Int, wanted: Wanted) {
            // A step that follows at once starts on the last frame of the one before it.
            if let run = running {
                if frame - run.start != run.length { problems.append("frame \(frame): a step was cut short") }
                end(at: frame)
            }
            if abs(to - from) != 1 || rest?.tick != from { problems.append("frame \(frame): \(from) to \(to)") }
            if rest?.content != wanted.content || wanted.tick != to { problems.append("frame \(frame): another aim") }
            if to - from != direction, frame - lastChange < 6 {
                problems.append("a turn at \(frame), after \(lastChange)")
            }
            running = (from, to, frame, length)
            steps.append(frame)
        }

        private mutating func end(at frame: Int) {
            guard let run = running, let shown = rest else { return }
            rest = Wanted(content: shown.content, tick: run.to)
            direction = run.to - run.from
            lastChange = frame
            running = nil
        }

        func isAtRest(on wanted: Wanted) -> Bool {
            running == nil && rest == wanted && pacer.shown == wanted && !pacer.isStepping
        }
    }

    // MARK: Tests

    @Test func fastestInputKeepsTheRules() throws {
        let plain: Content = try Self.content("pt-041")
        let edited: Content = try Self.content("pt-041", toggled: 1)
        let first: Content = try Self.content("pt-041", chosen: 0)
        let second: Content = try Self.content("pt-041", chosen: 1)
        let strong: Content = try Self.content("pt-041", chosen: 0, increaseContrast: true)
        /// The states asked for in turn, one per frame.
        let series: [(name: String, states: [Wanted], hasSteps: Bool)] = [
            ("ticks", [Wanted(content: plain, tick: 2), Wanted(content: plain, tick: 3)], true),
            ("edits", [Wanted(content: plain, tick: 2), Wanted(content: edited, tick: 2)], false),
            ("both", [Wanted(content: plain, tick: 2), Wanted(content: edited, tick: 3),
                      Wanted(content: plain, tick: 3), Wanted(content: edited, tick: 2),
                      Wanted(content: plain, tick: 1)], true),
            ("selections", [Wanted(content: first, tick: 2), Wanted(content: second, tick: 2)], false),
            ("selections and ticks", [Wanted(content: first, tick: 2), Wanted(content: second, tick: 3),
                                      Wanted(content: first, tick: 3), Wanted(content: second, tick: 2),
                                      Wanted(content: plain, tick: 3)], true),
            ("gain", [Wanted(content: first, tick: 2), Wanted(content: strong, tick: 2)], false),
        ]
        for (name, states, hasSteps) in series {
            for length in [16, 20, 0] {
                // Each state for one frame, then for as long as a trembling finger might hold it.
                for hold in [1, 3, 7] {
                    let tag: String = "\(name), \(length) frames a step, held \(hold)"
                    var screen: Screen = try Screen()
                    var wanted: Wanted = states[0]
                    for frame in 0..<180 {
                        wanted = states[(frame / hold) % states.count]
                        screen.show(wanted, at: frame, length: length)
                    }
                    #expect(screen.cuts.count + screen.steps.count >= 4, "\(tag): \(screen.cuts) \(screen.steps)")
                    if length == 0 || !hasSteps { #expect(screen.steps.isEmpty, "\(tag)") }
                    if name == "ticks" && length > 0 { #expect(screen.cuts.isEmpty, "\(tag)") }
                    // The last wanted state is reached within max(N + 10, N + 6 + N) frames.
                    let settled: Int = 180 + max(10, 2 * length + 6)
                    for frame in 180..<settled { screen.show(wanted, at: frame, length: length) }
                    #expect(screen.isAtRest(on: wanted), "\(tag): \(String(describing: screen.rest))")
                    #expect(screen.problems.isEmpty, "\(tag): \(screen.problems.prefix(3))")
                    for start in screen.cuts {
                        let within: Int = screen.cuts.filter { $0 >= start && $0 < start + 60 }.count
                        #expect(within <= 6, "\(tag): \(within) cuts in 60 frames")
                    }
                }
            }
        }
    }

    @Test func contentChangesAreCuts() throws {
        let base: Content = try Self.content("pt-041", chosen: 0)
        var other: [(name: String, content: Content)] = []
        other.append(("schedule", try Self.content("pt-041", toggled: 1, chosen: 0)))
        other.append(("selection", Content(levelID: base.levelID, schedule: base.schedule, selection: nil,
                                           gain: base.gain)))
        other.append(("pendulum", Content(levelID: base.levelID, schedule: base.schedule,
                                          selection: TimeglassSelection(pendulum: 1, slot: 0), gain: base.gain)))
        other.append(("slot", Content(levelID: base.levelID, schedule: base.schedule,
                                      selection: TimeglassSelection(pendulum: 0, slot: 1), gain: base.gain)))
        other.append(("gain", Content(levelID: base.levelID, schedule: base.schedule, selection: base.selection,
                                      gain: TimeglassInputSettings.standard.contrastGain)))
        other.append(("level", Content(levelID: "pt-042", schedule: base.schedule, selection: base.selection,
                                       gain: base.gain)))
        for (name, content) in other {
            #expect(content != base, "\(name)")
            // On the same tick and one tick on: never a step.
            for tick in [4, 5] {
                var screen: Screen = try Screen()
                screen.show(Wanted(content: base, tick: 4), at: 0, length: 20)
                let wanted: Wanted = Wanted(content: content, tick: tick)
                for frame in 1..<10 {
                    #expect(screen.show(wanted, at: frame, length: 20) == .hold, "\(name): frame \(frame)")
                }
                #expect(screen.show(wanted, at: 10, length: 20) == .cut(wanted), "\(name) to tick \(tick)")
                #expect(screen.steps.isEmpty && screen.problems.isEmpty, "\(name)")
            }
        }
        // The same content two ticks on is a cut, one tick on a step.
        var screen: Screen = try Screen()
        screen.show(Wanted(content: base, tick: 4), at: 0, length: 20)
        let far: Wanted = Wanted(content: base, tick: 6)
        #expect(screen.show(far, at: 30, length: 20) == .cut(far))
        #expect(screen.show(Wanted(content: base, tick: 7), at: 60, length: 20)
                == .step(from: 6, to: 7, frame: 0, length: 20))
    }

    @Test func firstStateIsDrawnAtOnce() throws {
        for start in [0, 7, -5, 1_000_000] {
            for length in [0, 20] {
                var screen: Screen = try Screen()
                #expect(screen.pacer.shown == nil && !screen.pacer.isStepping)
                let wanted: Wanted = Wanted(content: try Self.content("pt-001"), tick: 10)
                #expect(screen.show(wanted, at: start, length: length) == .cut(wanted), "frame \(start)")
                #expect(screen.isAtRest(on: wanted), "frame \(start)")
                // It starts the count: the next cut waits 10 frames.
                let next: Wanted = Wanted(content: try Self.content("pt-001", toggled: 0), tick: 10)
                #expect(screen.show(next, at: start + 9, length: length) == .hold, "frame \(start)")
                #expect(screen.show(next, at: start + 10, length: length) == .cut(next), "frame \(start)")
            }
        }
    }

    @Test func editDuringAStepIsNeverBlended() throws {
        let old: Content = try Self.content("pt-041")
        let edited: Wanted = Wanted(content: try Self.content("pt-041", toggled: 1), tick: 5)
        for at in [1, 8, 15, 16] {
            var screen: Screen = try Screen()
            screen.show(Wanted(content: old, tick: 4), at: 0, length: 16)
            #expect(screen.show(Wanted(content: old, tick: 5), at: 20, length: 16)
                    == .step(from: 4, to: 5, frame: 0, length: 16))
            for frame in 21...46 {
                let wanted: Wanted = frame - 20 < at ? Wanted(content: old, tick: 5) : edited
                let answer: Picture = screen.show(wanted, at: frame, length: 16)
                if frame <= 36 {
                    #expect(answer == .step(from: 4, to: 5, frame: frame - 20, length: 16), "edit at \(at): \(frame)")
                    #expect(screen.pacer.shown?.content == old, "edit at \(at): the old schedule to the end")
                } else if frame < 46 {
                    #expect(answer == .hold, "edit at \(at): frame \(frame)")
                } else {
                    #expect(answer == .cut(edited), "edit at \(at)")
                }
            }
            #expect(screen.problems.isEmpty && screen.isAtRest(on: edited), "edit at \(at): \(screen.problems)")
        }
    }

    @Test func newLevelIsACutOfTheSamePacer() throws {
        let last: Int = PendulumTimeglassSceneCompiler.focusTick(try Self.entry("pt-042").level,
                                                                 try Self.entry("pt-042").level.startSchedule)
        let old: Content = try Self.content("pt-041", chosen: 1)
        let next: Wanted = Wanted(content: try Self.content("pt-042"), tick: last)
        // The level changes in the middle of a step, and again 3 frames after a cut.
        var screen: Screen = try Screen()
        screen.show(Wanted(content: old, tick: 9), at: 0, length: 18)
        for frame in 10..<15 { screen.show(Wanted(content: old, tick: 10), at: frame, length: 18) }
        try #require(screen.pacer.isStepping)
        var answered: Int?
        for frame in 15..<60 where answered == nil {
            let answer: Picture = screen.show(next, at: frame, length: 18)
            if answer == .cut(next) { answered = frame } else {
                #expect(screen.pacer.shown?.content.levelID == "pt-041", "frame \(frame): the old level is answered")
            }
        }
        #expect(answered == 38, "10 frames after the step's last frame 28")
        let third: Wanted = Wanted(content: try Self.content("pt-043"), tick: 0)
        for frame in 41..<48 {
            #expect(screen.show(third, at: frame, length: 18) == .hold, "frame \(frame)")
            #expect(screen.pacer.shown == next, "frame \(frame)")
        }
        #expect(screen.show(third, at: 48, length: 18) == .cut(third))
        #expect(screen.problems.isEmpty && screen.cuts == [38, 48], "\(screen.problems)")
        // The new level goes on at once with steps of its own.
        #expect(screen.show(Wanted(content: third.content, tick: 1), at: 54, length: 18)
                == .step(from: 0, to: 1, frame: 0, length: 18))
    }

    @Test func fallingFrameNumbersKeepTheRests() throws {
        let plain: Content = try Self.content("pt-041")
        let edited: Wanted = Wanted(content: try Self.content("pt-041", toggled: 1), tick: 4)
        let rest: Wanted = Wanted(content: plain, tick: 4)
        let later: Wanted = Wanted(content: plain, tick: 5)
        // Once, at rest: nothing at once; cut and step both wait 10 frames from the lower number.
        for (wanted, length) in [(edited, 20), (later, 20), (later, 0)] {
            var pacer: TickPacer<Content> = try Screen().pacer
            _ = pacer.picture(at: 100, wanted: rest, stepLength: length)
            for frame in 5..<15 {
                #expect(pacer.picture(at: frame, wanted: wanted, stepLength: length) == .hold, "frame \(frame)")
                #expect(pacer.shown == rest)
            }
            let answer: Picture = pacer.picture(at: 15, wanted: wanted, stepLength: length)
            let isStep: Bool = wanted == later && length > 0
            #expect(answer == (isStep ? .step(from: 4, to: 5, frame: 0, length: 20) : .cut(wanted)))
        }
        // Once, inside a step: its end tick is shown, then 10 frames of rest, also in the same direction.
        for wanted in [rest, Wanted(content: plain, tick: 6), Wanted(content: edited.content, tick: 5)] {
            var pacer: TickPacer<Content> = try Screen().pacer
            _ = pacer.picture(at: 100, wanted: rest, stepLength: 20)
            for frame in 110...113 { _ = pacer.picture(at: frame, wanted: later, stepLength: 20) }
            try #require(pacer.isStepping)
            let fallen: Picture = pacer.picture(at: 0, wanted: wanted, stepLength: 20)
            #expect(fallen == .step(from: 4, to: 5, frame: 20, length: 20))
            #expect(pacer.shown == later && !pacer.isStepping)
            for frame in 1..<10 {
                #expect(pacer.picture(at: frame, wanted: wanted, stepLength: 20) == .hold, "frame \(frame)")
            }
            #expect(pacer.picture(at: 10, wanted: wanted, stepLength: 20) != .hold)
        }
        // Again and again: a presenter that starts afresh every `period` frames. A change of the picture is a cut or
        // the jump to a step's end; any two are more than 10 drawn frames apart, and with fewer than 11 there is none.
        for period in [1, 5, 10, 11, 12, 17] {
            for (index, states) in [[rest, later], [rest, edited], [rest, later, edited]].enumerated() {
                for length in [20, 0] {
                    let tag: String = "every \(period) frames, series \(index), length \(length)"
                    var pacer: TickPacer<Content> = try Screen().pacer
                    _ = pacer.picture(at: 1_000, wanted: rest, stepLength: length)
                    var jumps: [Int] = []
                    var starts: Int = 0
                    for drawn in 0..<180 {
                        let shown: Wanted? = pacer.shown
                        // Always something else than what is shown.
                        var wanted: Wanted = states[drawn % states.count]
                        if wanted == shown { wanted = states[(drawn + 1) % states.count] }
                        switch pacer.picture(at: drawn % period, wanted: wanted, stepLength: length) {
                        case .hold: break
                        case .cut: jumps.append(drawn)
                        case .step(_, _, let frame, let total):
                            if frame == 0 { starts += 1 }
                            if frame == total { jumps.append(drawn) }
                        }
                    }
                    for (i, jump) in jumps.enumerated() where i > 0 {
                        #expect(jump - jumps[i - 1] >= 10, "\(tag): \(jumps)")
                    }
                    if period <= 10 { #expect(jumps.isEmpty && starts == 0, "\(tag): \(jumps)") } else {
                        #expect(!jumps.isEmpty, "\(tag)")
                    }
                }
            }
        }
    }
}
