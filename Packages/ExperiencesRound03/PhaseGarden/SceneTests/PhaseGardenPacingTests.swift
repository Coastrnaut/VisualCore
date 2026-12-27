// PhaseGardenPacingTests — feature R03-G21-06 T-R03G2106-034 (agent E) (FR-R03G2106-006; SC-R03G2106-006, host part;
// spec US5-3, US5-4, edge cases "An edit during a step", "Reduce Motion switched during a step", "A new level" and
// "The frame index goes backwards"; data-model.md §Life of one frame; contract
// specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md). Host tests of the pace of Phase Garden's
// picture: `TickPacer` over the game's content, made from the standard settings.
//
// `Screen` plays the caller's and the drawing's part. It keeps the picture the answers add up to, the frame of every
// change, and every breach of the rules of the spec: two cuts, and a step's end and a cut, at least 10 frames apart; an
// opposite step, or a step after a cut, at least 6 frames after the last change; a step drawn frame by frame between
// neighbouring ticks. Time is the frame index alone; there is no clock.
import PhaseGardenCore
import Testing
import VisualCoreParameters
@testable import PhaseGardenScene

@Suite("PhaseGardenPacing")
struct PhaseGardenPacingTests {
    typealias Content = BloomPictureContent
    typealias Wanted = TickState<BloomPictureContent>
    typealias Picture = TickPicture<BloomPictureContent>

    enum LevelError: Error { case missing(String) }

    static func level(_ id: String) throws -> PhaseGardenLevel {
        for entry in try PhaseGardenCurriculum.load().entries where entry.level.id == id { return entry.level }
        throw LevelError.missing(id)
    }

    /// The content of `id` at its start; `wind` is set on slot 0 first.
    static func content(_ id: String, wind: Int? = nil, part: BloomHighlightPart? = nil,
                        increaseContrast: Bool = false) throws -> Content {
        let level: PhaseGardenLevel = try level(id)
        var gusts: GustLoop = level.startGusts
        if let wind {
            gusts = try #require(PhaseGardenRun.applied(level, gusts, GustEdit(slot: 0, value: wind)), "\(id): edit")
        }
        return Content(levelID: level.id, gusts: gusts, part: part,
                       gain: BloomInputSettings.standard.gain(increaseContrast: increaseContrast))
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
            let settings: BloomInputSettings = BloomInputSettings.standard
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

    struct Series {
        let name: String
        let states: [Wanted]
        let hasSteps: Bool
    }

    /// The states asked for in turn: ticks, edits, selections, gains, levels, and all of them mixed.
    static func series() throws -> [Series] {
        let plain: Content = try content("pg-041")
        let edited: Content = try content("pg-041", wind: 3)
        let slot: Content = try content("pg-041", part: .slot(0))
        let flower: Content = try content("pg-041", part: .flower(1))
        let strong: Content = try content("pg-041", part: .slot(0), increaseContrast: true)
        let other: Content = try content("pg-042")
        func state(_ content: Content, _ tick: Int) -> Wanted { Wanted(content: content, tick: tick) }
        return [
            Series(name: "ticks", states: [state(plain, 2), state(plain, 3)], hasSteps: true),
            Series(name: "edits", states: [state(plain, 2), state(edited, 2)], hasSteps: false),
            Series(name: "selections", states: [state(slot, 2), state(flower, 2)], hasSteps: false),
            Series(name: "gains", states: [state(slot, 2), state(strong, 2)], hasSteps: false),
            Series(name: "levels", states: [state(plain, 2), state(other, 2)], hasSteps: false),
            Series(name: "mixed", states: [state(plain, 2), state(plain, 3), state(edited, 3), state(slot, 2),
                                           state(strong, 3), state(other, 1), state(plain, 1), state(flower, 2)],
                   hasSteps: true),
        ]
    }

    // MARK: Tests

    @Test func fastestInputKeepsTheRules() throws {
        for series in try Self.series() {
            for length in [16, 18, 20, 0] {
                // Each state for one frame, then for as long as a trembling finger might hold it.
                for hold in [1, 3, 7] {
                    let tag: String = "\(series.name), \(length) frames a step, held \(hold)"
                    var screen: Screen = try Screen()
                    var wanted: Wanted = series.states[0]
                    for frame in 0..<180 {
                        wanted = series.states[(frame / hold) % series.states.count]
                        screen.show(wanted, at: frame, length: length)
                    }
                    #expect(screen.cuts.count + screen.steps.count >= 4, "\(tag): \(screen.cuts) \(screen.steps)")
                    if length == 0 || !series.hasSteps { #expect(screen.steps.isEmpty, "\(tag)") }
                    if series.name == "ticks" && length > 0 { #expect(screen.cuts.isEmpty, "\(tag)") }
                    // The last wanted state came at frame 179 at the latest: at rest 46 frames after it.
                    for frame in 180...(179 + 46) { screen.show(wanted, at: frame, length: length) }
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
        let base: Content = try Self.content("pg-041", part: .slot(0))
        var other: [(name: String, content: Content)] = []
        other.append(("loop", try Self.content("pg-041", wind: 3, part: .slot(0))))
        other.append(("nothing selected", try Self.content("pg-041")))
        other.append(("slot", try Self.content("pg-041", part: .slot(1))))
        other.append(("flower", try Self.content("pg-041", part: .flower(0))))
        other.append(("gain", try Self.content("pg-041", part: .slot(0), increaseContrast: true)))
        other.append(("level", Content(levelID: "pg-042", gusts: base.gusts, part: base.part, gain: base.gain)))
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

    @Test func candidateIsNotContent() throws {
        let level: PhaseGardenLevel = try Self.level("pg-041")
        let gain: Double = BloomInputSettings.standard.gain(increaseContrast: false)
        func wanted(_ selection: BloomSelection) -> Wanted {
            Wanted(content: Content(levelID: level.id, gusts: level.startGusts, part: selection.part, gain: gain),
                   tick: 4)
        }
        var screen: Screen = try Screen()
        let first: Wanted = wanted(.slot(0, candidate: 1))
        #expect(screen.show(first, at: 0, length: 20) == .cut(first))
        for frame in 1..<60 {
            let moved: Wanted = wanted(.slot(0, candidate: frame % 4))
            #expect(moved == first && screen.show(moved, at: frame, length: 20) == .hold, "frame \(frame)")
        }
        // Another slot with the same candidate is another picture.
        let second: Wanted = wanted(.slot(1, candidate: 1))
        #expect(screen.show(second, at: 60, length: 20) == .cut(second))
        #expect(screen.cuts == [60] && screen.problems.isEmpty)
        #expect(BloomSelection.slot(2, candidate: 3).part == .slot(2))
        #expect(BloomSelection.flower(2).part == .flower(2))
    }

    @Test func firstStateIsDrawnAtOnce() throws {
        var firsts: [Wanted] = []
        for series in try Self.series() { firsts += series.states }
        let next: Wanted = Wanted(content: try Self.content("pg-001", wind: 2), tick: 3)
        #expect(!firsts.contains(next))
        for (index, start) in [0, 7, -5, 1_000_000].enumerated() {
            for length in [0, 20] {
                // Every state once at each length; the starts share them out.
                for (at, wanted) in firsts.enumerated() where at % 4 == index {
                    var screen: Screen = try Screen()
                    #expect(screen.pacer.shown == nil && !screen.pacer.isStepping)
                    #expect(screen.show(wanted, at: start, length: length) == .cut(wanted), "frame \(start)")
                    #expect(screen.isAtRest(on: wanted), "frame \(start)")
                    // It starts the count: the next cut waits 10 frames.
                    #expect(screen.show(next, at: start + 9, length: length) == .hold, "frame \(start)")
                    #expect(screen.show(next, at: start + 10, length: length) == .cut(next), "frame \(start)")
                }
            }
        }
    }

    @Test func editDuringAStepIsNeverBlended() throws {
        let old: Content = try Self.content("pg-041")
        let edited: Wanted = Wanted(content: try Self.content("pg-041", wind: 3), tick: 5)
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
                    #expect(screen.pacer.shown?.content == old, "edit at \(at): the old loop to the end")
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
        let level: PhaseGardenLevel = try Self.level("pg-042")
        let first: Int = PhaseGardenSceneCompiler.focusTick(level, gusts: level.startGusts)
        let old: Content = try Self.content("pg-041", part: .slot(1))
        let next: Wanted = Wanted(content: try Self.content("pg-042"), tick: first)
        // The level changes in the middle of a step, and again 3 frames after a cut.
        var screen: Screen = try Screen()
        screen.show(Wanted(content: old, tick: 4), at: 0, length: 18)
        for frame in 10..<15 { screen.show(Wanted(content: old, tick: 5), at: frame, length: 18) }
        try #require(screen.pacer.isStepping)
        var answered: Int?
        for frame in 15..<60 where answered == nil {
            let answer: Picture = screen.show(next, at: frame, length: 18)
            if answer == .cut(next) { answered = frame } else {
                #expect(screen.pacer.shown?.content.levelID == "pg-041", "frame \(frame): the old level is answered")
            }
        }
        #expect(answered == 38, "10 frames after the step's last frame 28")
        let third: Wanted = Wanted(content: try Self.content("pg-043"), tick: 0)
        for frame in 41..<48 {
            #expect(screen.show(third, at: frame, length: 18) == .hold, "frame \(frame)")
            #expect(screen.pacer.shown == next, "frame \(frame)")
        }
        #expect(screen.show(third, at: 48, length: 18) == .cut(third))
        #expect(screen.problems.isEmpty && screen.cuts == [38, 48], "\(screen.problems)")
        // The new level goes on with steps of its own.
        #expect(screen.show(Wanted(content: third.content, tick: 1), at: 54, length: 18)
                == .step(from: 0, to: 1, frame: 0, length: 18))
    }

    @Test func fallingFrameNumbersKeepTheRests() throws {
        let plain: Content = try Self.content("pg-041")
        let edited: Wanted = Wanted(content: try Self.content("pg-041", wind: 3), tick: 4)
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
        // the jump to a step's end; any two are at least 10 drawn frames apart, and with at most 10 there is none.
        for period in [1, 5, 10, 11, 12, 17] {
            for (index, states) in [[rest, later], [rest, edited], [rest, later, edited]].enumerated() {
                for length in [20, 0] {
                    let tag: String = "every \(period) frames, series \(index), length \(length)"
                    var pacer: TickPacer<Content> = try Screen().pacer
                    _ = pacer.picture(at: 1_000, wanted: rest, stepLength: length)
                    var jumps: [Int] = []
                    var starts: Int = 0
                    for drawn in 0..<180 {
                        // Always something else than what is shown.
                        var wanted: Wanted = states[drawn % states.count]
                        if wanted == pacer.shown { wanted = states[(drawn + 1) % states.count] }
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

    @Test func reduceMotionSwitchedMidStep() throws {
        let plain: Content = try Self.content("pg-041")
        func state(_ tick: Int) -> Wanted { Wanted(content: plain, tick: tick) }
        for at in [1, 9, 17] {
            // Switched on during a step from frame 20: the pacer plays the step it began to its planned end, frame 38,
            // and counts the next cut from there. (The drawing shows the end tick at once; that is not the pacer's.)
            var screen: Screen = try Screen()
            screen.show(state(4), at: 0, length: 18)
            for frame in 20...38 {
                let isReduced: Bool = frame - 20 >= at
                let answer: Picture = screen.show(state(isReduced ? 4 : 5), at: frame, length: isReduced ? 0 : 18)
                #expect(answer == .step(from: 4, to: 5, frame: frame - 20, length: 18), "on at \(at): \(frame)")
            }
            for frame in 39..<48 {
                #expect(screen.show(state(4), at: frame, length: 0) == .hold, "on at \(at): frame \(frame)")
            }
            #expect(screen.show(state(4), at: 48, length: 0) == .cut(state(4)), "on at \(at)")
            // Switched off: the next change by one tick is a step again, after the turn rest.
            for frame in 49..<54 {
                #expect(screen.show(state(5), at: frame, length: 18) == .hold, "off at \(at): frame \(frame)")
            }
            #expect(screen.show(state(5), at: 54, length: 18) == .step(from: 4, to: 5, frame: 0, length: 18))
            #expect(screen.problems.isEmpty && screen.cuts == [48], "at \(at): \(screen.problems)")
        }
        // On and off again inside one step: the step is one whole step.
        var screen: Screen = try Screen()
        screen.show(state(4), at: 0, length: 18)
        for frame in 20...38 { screen.show(state(5), at: frame, length: (24...30).contains(frame) ? 0 : 18) }
        #expect(screen.isAtRest(on: state(5)) && screen.steps == [20] && screen.cuts.isEmpty)
        #expect(screen.problems.isEmpty, "\(screen.problems)")
    }

    @Test func lengthZeroGivesOnlyCuts() throws {
        let plain: Content = try Self.content("pg-041", part: .flower(0))
        func state(_ tick: Int) -> Wanted { Wanted(content: plain, tick: tick) }
        var screen: Screen = try Screen()
        screen.show(state(0), at: 0, length: 0)
        // One tick later at every tenth frame, then back: ten cuts, no step.
        var expected: [Int] = []
        for index in 1...10 {
            let wanted: Wanted = state(index <= 5 ? index : 10 - index)
            for frame in (10 * index - 9)..<(10 * index) {
                #expect(screen.show(wanted, at: frame, length: 0) == .hold, "frame \(frame)")
            }
            #expect(screen.show(wanted, at: 10 * index, length: 0) == .cut(wanted), "cut \(index)")
            expected.append(10 * index)
        }
        #expect(screen.cuts == expected && screen.steps.isEmpty && screen.problems.isEmpty, "\(screen.problems)")
        // The same wishes with a length are steps.
        var moving: Screen = try Screen()
        moving.show(state(0), at: 0, length: 16)
        #expect(moving.show(state(1), at: 10, length: 16) == .step(from: 0, to: 1, frame: 0, length: 16))
    }
}
