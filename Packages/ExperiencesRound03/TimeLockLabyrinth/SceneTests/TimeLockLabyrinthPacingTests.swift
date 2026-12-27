// TimeLockLabyrinthPacingTests — feature R03-G20-06 T-R03G2006-035 (FR-R03G2006-006; SC-R03G2006-006, host part;
// spec US5 scenarios 3 and 4, counterexample 3, edge cases "The next level", "An edit during a step", "Reduce Motion
// switched during a step" and "The frame index goes backwards"; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md). Host tests of the pace of Time-Lock
// Labyrinth's picture: `LabyrinthStepLength`, `LabyrinthPictureContent` and `LabyrinthPicturePacer`.
//
// `Screen` plays the caller's and the drawing's part. It keeps the picture the answers add up to, the frame of every
// change and every breach of the rules of the spec: two cuts, and a step's end and a cut, at least 16 frames apart; an
// opposite step or a step after a cut at least 16 frames after the last change; a step drawn frame by frame between
// neighbouring ticks at the length of its level. The rests are written here as numbers, never read from the settings.
// Time is the frame index alone; there is no clock.
import Testing
import TimeLockLabyrinthCore
import VisualCoreParameters
@testable import TimeLockLabyrinthScene

@Suite("TimeLockLabyrinthPacing")
struct TimeLockLabyrinthPacingTests {
    typealias Content = LabyrinthPictureContent
    typealias Wanted = TickState<LabyrinthPictureContent>
    typealias Picture = TickPicture<LabyrinthPictureContent>

    enum LevelError: Error { case missing(String) }

    /// The rest before an opposite step, and between two cuts (research D3).
    static let rest: Int = 16
    static let entries: Result<[LabyrinthCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[LabyrinthCurriculumEntry], any Error> {
        do { return .success(try TimeLockLabyrinthCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> LabyrinthCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw LevelError.missing(id)
    }

    /// The step length a caller gives a level: the standard look with the level's variety.
    static func length(_ entry: LabyrinthCurriculumEntry) throws -> LabyrinthStepLength {
        try LabyrinthStepLength(look: LabyrinthLookTable.standard.looks[0], variety: LabyrinthVariety(entry: entry))
    }

    /// The content of `id` at its start; `slot` toggles that slot of gate 0, `chosen` selects it.
    static func content(_ id: String, toggled slot: Int? = nil, chosen: Int? = nil,
                        gain: Double = 0.16) throws -> Content {
        let entry: LabyrinthCurriculumEntry = try entry(id)
        var patterns: LabyrinthPatterns = entry.level.startPatterns
        if let slot {
            let toggle: LabyrinthToggle = LabyrinthToggle(gate: 0, slot: slot)
            patterns = try #require(TimeLockLabyrinthRun.applied(entry.level, patterns, toggle))
        }
        var selection: LabyrinthSelection?
        if let chosen { selection = LabyrinthSelection(gate: 0, slot: chosen) }
        return Content(levelID: id, patterns: patterns, selection: selection, gain: gain,
                       stepLength: try length(entry))
    }

    /// The picture and its changes over rising frame numbers.
    struct Screen {
        var pacer: LabyrinthPicturePacer = LabyrinthPicturePacer()
        /// The state at rest, or the start of the running step; nil before the first frame.
        var rest: Wanted?
        var running: (from: Int, to: Int, start: Int, length: Int)?
        var lastChange: Int = 0
        /// The direction of the last step; 0 after a cut.
        var direction: Int = 0
        var cuts: [Int] = []
        var steps: [Int] = []
        var problems: [String] = []

        @discardableResult
        mutating func show(_ wanted: Wanted, at frame: Int, reduceMotion: Bool = false) -> Picture {
            let answer: Picture = pacer.picture(at: frame, wanted: wanted, reduceMotion: reduceMotion)
            switch answer {
            case .hold:
                if running != nil { problems.append("frame \(frame): a step was left") }
            case .cut(let state):
                if running != nil { problems.append("frame \(frame): a cut inside a step") }
                if state != wanted { problems.append("frame \(frame): a cut to an old state") }
                if rest != nil {
                    if frame - lastChange < TimeLockLabyrinthPacingTests.rest {
                        problems.append("a cut at \(frame), after \(lastChange)")
                    }
                    cuts.append(frame)
                }
                rest = state
                direction = 0
                lastChange = frame
            case .step(let from, let to, let index, let total):
                if index == 0 {
                    if reduceMotion { problems.append("frame \(frame): a step under Reduce Motion") }
                    begin(from, to, total, at: frame, wanted: wanted)
                }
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
            if length != wanted.content.stepLength.frames { problems.append("frame \(frame): \(length) frames") }
            if to - from != direction, frame - lastChange < TimeLockLabyrinthPacingTests.rest {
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
            running == nil && rest == wanted && pacer.shown == wanted
        }
    }

    /// A list of wishes asked for in turn.
    struct Series {
        let name: String
        let states: [Wanted]
        /// Whether a wish can lie one tick from the last one with nothing else changed.
        let hasSteps: Bool
    }

    static func series() throws -> [Series] {
        let plain: Content = try content("tl-041")
        let edited: Content = try content("tl-041", toggled: 0)
        let first: Content = try content("tl-041", chosen: 0)
        let second: Content = try content("tl-041", chosen: 1)
        let strong: Content = try content("tl-041", chosen: 0, gain: 0.8)
        let next: Content = try content("tl-071")
        var out: [Series] = []
        out.append(Series(name: "ticks", states: [Wanted(content: plain, tick: 2), Wanted(content: plain, tick: 3)],
                          hasSteps: true))
        out.append(Series(name: "edits", states: [Wanted(content: plain, tick: 2), Wanted(content: edited, tick: 2)],
                          hasSteps: false))
        out.append(Series(name: "selections",
                          states: [Wanted(content: first, tick: 2), Wanted(content: second, tick: 2),
                                   Wanted(content: plain, tick: 2)], hasSteps: false))
        out.append(Series(name: "gains", states: [Wanted(content: first, tick: 2), Wanted(content: strong, tick: 2)],
                          hasSteps: false))
        out.append(Series(name: "levels", states: [Wanted(content: plain, tick: 2), Wanted(content: next, tick: 3)],
                          hasSteps: false))
        var mixed: [Wanted] = []
        let order: [Content] = [plain, edited, plain, first, plain, plain, strong, next, next, plain, second]
        for (index, item) in order.enumerated() {
            mixed.append(Wanted(content: item, tick: 2 + index % 3))
        }
        out.append(Series(name: "mixed", states: mixed, hasSteps: true))
        return out
    }

    // MARK: Step lengths

    @Test func sixteenFramesAreRefused() throws {
        let entry: LabyrinthCurriculumEntry = try Self.entry("tl-071")
        let variety: LabyrinthVariety = LabyrinthVariety(entry: entry)
        #expect(throws: LabyrinthInputError.setting(name: "stepLength", value: 16)) {
            try LabyrinthStepLength(frames: 16, variety: variety)
        }
        #expect(try LabyrinthStepLength(frames: 0, variety: variety).frames == 0)
        #expect(try LabyrinthStepLength(frames: 20, variety: variety).frames == 20)
        #expect(try Self.length(entry).frames == 20)
        for frames in [-1, 1, 19] {
            #expect(throws: LabyrinthInputError.setting(name: "stepLength", value: Double(frames))) {
                try LabyrinthStepLength(frames: frames, variety: variety)
            }
        }
    }

    @Test func stepLengthOfEveryLevel() throws {
        var counts: [Int: Int] = [:]
        let entries: [LabyrinthCurriculumEntry] = try Self.entries.get()
        for entry in entries {
            let variety: LabyrinthVariety = LabyrinthVariety(entry: entry)
            let floor: Int = LabyrinthLookTable.standard.looks[0].transitionLength(variety: variety)
            counts[floor, default: 0] += 1
            #expect((16...20).contains(floor), "\(entry.level.id): \(floor)")
            #expect(try Self.length(entry).frames == floor, "\(entry.level.id)")
            #expect(try LabyrinthStepLength(frames: floor, variety: variety).frames == floor, "\(entry.level.id)")
            #expect(throws: LabyrinthInputError.setting(name: "stepLength", value: Double(floor - 1)),
                    "\(entry.level.id)") {
                try LabyrinthStepLength(frames: floor - 1, variety: variety)
            }
        }
        #expect(counts == [16: 2, 17: 28, 18: 28, 19: 27, 20: 15])
    }

    // MARK: The fastest input

    @Test func fastestInputKeepsTheRules() throws {
        for item in try Self.series() {
            for reduceMotion in [false, true] {
                // Each wish for one frame, then for as long as a trembling finger might hold it.
                for hold in [1, 3, 7] {
                    let tag: String = "\(item.name), Reduce Motion \(reduceMotion), held \(hold)"
                    var screen: Screen = Screen()
                    var wanted: Wanted = item.states[0]
                    var asked: Int = 0
                    for frame in 0..<180 {
                        let wish: Wanted = item.states[(frame / hold) % item.states.count]
                        if wish != wanted { asked = frame }
                        wanted = wish
                        screen.show(wanted, at: frame, reduceMotion: reduceMotion)
                    }
                    #expect(screen.cuts.count + screen.steps.count >= 4, "\(tag): \(screen.cuts) \(screen.steps)")
                    if reduceMotion || !item.hasSteps { #expect(screen.steps.isEmpty, "\(tag)") }
                    if item.name == "ticks" && !reduceMotion {
                        #expect(screen.cuts.isEmpty && screen.steps.count >= 4, "\(tag)")
                    }
                    for frame in 180...(asked + 56) { screen.show(wanted, at: frame, reduceMotion: reduceMotion) }
                    #expect(screen.isAtRest(on: wanted), "\(tag): \(String(describing: screen.rest))")
                    #expect(screen.problems.isEmpty, "\(tag): \(screen.problems.prefix(3))")
                    for start in screen.cuts {
                        var within: Int = 0
                        for cut in screen.cuts where cut >= start && cut < start + 60 { within += 1 }
                        #expect(within <= 4, "\(tag): \(within) cuts in 60 frames")
                    }
                }
            }
        }
    }

    @Test func lastWishRestsWithin56Frames() throws {
        let content: Content = try Self.content("tl-071")
        let edited: Content = try Self.content("tl-071", toggled: 0)
        let resting: Wanted = Wanted(content: content, tick: 10)
        let on: Wanted = Wanted(content: content, tick: 11)
        let last: [Wanted] = [resting, Wanted(content: content, tick: 9), Wanted(content: content, tick: 12),
                              Wanted(content: content, tick: 3), Wanted(content: edited, tick: 11)]
        var largest: Int = 0
        // One step on from frame 40; the last wish comes at any frame round it.
        for wish in last {
            for asked in 30...100 {
                var screen: Screen = Screen()
                for frame in 0..<asked { screen.show(frame < 40 ? resting : on, at: frame) }
                var settled: Int?
                for frame in asked...(asked + 60) {
                    screen.show(wish, at: frame)
                    if settled == nil, screen.isAtRest(on: wish) { settled = frame }
                }
                let taken: Int = try #require(settled, "tick \(wish.tick) from frame \(asked)") - asked
                #expect(taken <= 56, "tick \(wish.tick) from frame \(asked): \(taken)")
                #expect(screen.problems.isEmpty, "\(screen.problems)")
                largest = max(largest, taken)
            }
        }
        print("PROBE tl-pacing largest wait \(largest) frames")
        // A turn asked for on the second frame of a step waits for its end, the rest and a step: 19 + 16 + 20.
        #expect(largest == 55)
    }

    @Test func longRunsTurnAfterTheRest() throws {
        let content: Content = try Self.content("tl-071")
        try #require(content.stepLength.frames == 20)
        var screen: Screen = Screen()
        screen.show(Wanted(content: content, tick: 10), at: 0)
        // One on, two back, two on; a wish comes on the frame after the last one is taken.
        var wishes: [Int] = [11, 10, 9, 10, 11]
        for frame in 1...180 {
            let wish: Int = wishes.first ?? 11
            if case .step(_, let to, let index, _) = screen.show(Wanted(content: content, tick: wish), at: frame),
               index == 0, to == wishes.first {
                wishes.removeFirst()
            }
        }
        // 16 after the first picture; each turn 16 after a step's end; a step the same way on the end itself.
        #expect(screen.steps == [16, 52, 72, 108, 128])
        #expect(screen.cuts.isEmpty && wishes.isEmpty && screen.problems.isEmpty, "\(screen.problems)")
        #expect(screen.isAtRest(on: Wanted(content: content, tick: 11)))
    }

    // MARK: Cuts

    @Test func contentChangesAreCuts() throws {
        let base: Content = try Self.content("tl-041", chosen: 0)
        var other: [(name: String, content: Content)] = []
        other.append(("schedule", try Self.content("tl-041", toggled: 0, chosen: 0)))
        other.append(("no selection", try Self.content("tl-041")))
        other.append(("gate", Content(levelID: base.levelID, patterns: base.patterns,
                                      selection: LabyrinthSelection(gate: 1, slot: 0), gain: base.gain,
                                      stepLength: base.stepLength)))
        other.append(("chosen slot", try Self.content("tl-041", chosen: 1)))
        other.append(("gain", try Self.content("tl-041", chosen: 0, gain: 0.8)))
        other.append(("level", Content(levelID: "tl-042", patterns: base.patterns, selection: base.selection,
                                       gain: base.gain, stepLength: base.stepLength)))
        for (name, content) in other {
            #expect(content != base, "\(name)")
            // On the same tick and one tick on: never a step.
            for tick in [4, 5] {
                var screen: Screen = Screen()
                screen.show(Wanted(content: base, tick: 4), at: 0)
                let wanted: Wanted = Wanted(content: content, tick: tick)
                for frame in 1..<16 {
                    #expect(screen.show(wanted, at: frame) == .hold, "\(name): frame \(frame)")
                }
                #expect(screen.show(wanted, at: 16) == .cut(wanted), "\(name) to tick \(tick)")
                #expect(screen.steps.isEmpty && screen.problems.isEmpty, "\(name)")
            }
        }
        // The same content two ticks on is a cut, one tick on a step.
        var screen: Screen = Screen()
        screen.show(Wanted(content: base, tick: 4), at: 0)
        let far: Wanted = Wanted(content: base, tick: 6)
        #expect(screen.show(far, at: 30) == .cut(far))
        let length: Int = base.stepLength.frames
        #expect(screen.show(Wanted(content: base, tick: 7), at: 60) == .step(from: 6, to: 7, frame: 0, length: length))
    }

    @Test func gainWithoutSelectionIsNoChange() throws {
        let weak: Content = try Self.content("tl-041", gain: 0.16)
        let strong: Content = try Self.content("tl-041", gain: 0.8)
        #expect(weak == strong && weak.gain == 0 && strong.gain == 0)
        #expect(try Self.content("tl-041", chosen: 0, gain: 0.8).gain == 0.8)
        var screen: Screen = Screen()
        screen.show(Wanted(content: weak, tick: 4), at: 0)
        for frame in 1...60 {
            #expect(screen.show(Wanted(content: frame % 2 == 0 ? weak : strong, tick: 4), at: frame) == .hold)
        }
        // With a gate selected the same switch is a cut.
        let first: Wanted = Wanted(content: try Self.content("tl-041", chosen: 0), tick: 4)
        let second: Wanted = Wanted(content: try Self.content("tl-041", chosen: 0, gain: 0.8), tick: 4)
        #expect(screen.show(first, at: 61) == .cut(first) && screen.show(second, at: 77) == .cut(second))
    }

    @Test func editDuringAStepIsNeverBlended() throws {
        let old: Content = try Self.content("tl-071")
        let edited: Wanted = Wanted(content: try Self.content("tl-071", toggled: 0), tick: 5)
        for at in [1, 8, 19, 20] {
            var screen: Screen = Screen()
            screen.show(Wanted(content: old, tick: 4), at: 0)
            #expect(screen.show(Wanted(content: old, tick: 5), at: 20) == .step(from: 4, to: 5, frame: 0, length: 20))
            for frame in 21...56 {
                let wanted: Wanted = frame - 20 < at ? Wanted(content: old, tick: 5) : edited
                let answer: Picture = screen.show(wanted, at: frame)
                if frame <= 40 {
                    #expect(answer == .step(from: 4, to: 5, frame: frame - 20, length: 20), "edit at \(at): \(frame)")
                    #expect(screen.pacer.shown?.content == old, "edit at \(at): the old schedule to the end")
                } else if frame < 56 {
                    #expect(answer == .hold, "edit at \(at): frame \(frame)")
                } else {
                    #expect(answer == .cut(edited), "edit at \(at)")
                }
            }
            #expect(screen.problems.isEmpty && screen.isAtRest(on: edited), "edit at \(at): \(screen.problems)")
        }
    }

    @Test func firstStateIsDrawnAtOnce() throws {
        for start in [0, 7, -5, 1_000_000] {
            for reduceMotion in [false, true] {
                var screen: Screen = Screen()
                #expect(screen.pacer.shown == nil)
                let wanted: Wanted = Wanted(content: try Self.content("tl-001", chosen: 2), tick: 4)
                #expect(screen.show(wanted, at: start, reduceMotion: reduceMotion) == .cut(wanted), "frame \(start)")
                #expect(screen.isAtRest(on: wanted), "frame \(start)")
                // It starts the count: the next cut waits 16 frames.
                let next: Wanted = Wanted(content: try Self.content("tl-001", toggled: 0), tick: 4)
                #expect(screen.show(next, at: start + 15, reduceMotion: reduceMotion) == .hold, "frame \(start)")
                #expect(screen.show(next, at: start + 16, reduceMotion: reduceMotion) == .cut(next), "frame \(start)")
            }
        }
    }

    @Test func newLevelIsACutOfTheSamePacer() throws {
        let level: TimeLockLabyrinthLevel = try Self.entry("tl-071").level
        let focus: Int = TimeLockLabyrinthSceneCompiler.focusTick(level, level.startPatterns)
        let old: Content = try Self.content("tl-041", chosen: 1)
        let next: Wanted = Wanted(content: try Self.content("tl-071"), tick: focus)
        let length: Int = old.stepLength.frames
        // The level changes in the middle of a step, and again 3 frames after a cut.
        var screen: Screen = Screen()
        screen.show(Wanted(content: old, tick: 8), at: 0)
        for frame in 16..<21 { screen.show(Wanted(content: old, tick: 9), at: frame) }
        try #require(screen.steps == [16] && screen.running != nil)
        let cut: Int = 16 + length + 16
        for frame in 21..<cut {
            #expect(screen.show(next, at: frame) != .cut(next), "frame \(frame)")
            #expect(screen.pacer.shown?.content.levelID == "tl-041", "frame \(frame): the old level is answered")
        }
        #expect(screen.show(next, at: cut) == .cut(next), "16 frames after the step's last frame")
        let third: Wanted = Wanted(content: try Self.content("tl-001"), tick: 0)
        for frame in (cut + 3)..<(cut + 16) {
            #expect(screen.show(third, at: frame) == .hold && screen.pacer.shown == next, "frame \(frame)")
        }
        #expect(screen.show(third, at: cut + 16) == .cut(third))
        #expect(screen.problems.isEmpty && screen.cuts == [cut, cut + 16], "\(screen.problems)")
        // The new level goes on with steps of its own length.
        let own: Int = third.content.stepLength.frames
        #expect(screen.show(Wanted(content: third.content, tick: 1), at: cut + 32)
                == .step(from: 0, to: 1, frame: 0, length: own))
        #expect(own == 16 && length == 19)
    }

    // MARK: Frame numbers and Reduce Motion

    @Test func fallingFrameNumbersKeepTheRests() throws {
        let plain: Content = try Self.content("tl-071")
        let edited: Wanted = Wanted(content: try Self.content("tl-071", toggled: 0), tick: 4)
        let resting: Wanted = Wanted(content: plain, tick: 4)
        let later: Wanted = Wanted(content: plain, tick: 5)
        // Once, at rest: nothing at once; cut and step both wait 16 frames from the lower number.
        for (wanted, reduceMotion) in [(edited, false), (later, false), (later, true)] {
            var pacer: LabyrinthPicturePacer = LabyrinthPicturePacer()
            _ = pacer.picture(at: 100, wanted: resting, reduceMotion: reduceMotion)
            for frame in 5..<21 {
                let answer: Picture = pacer.picture(at: frame, wanted: wanted, reduceMotion: reduceMotion)
                #expect(answer == .hold && pacer.shown == resting, "frame \(frame)")
            }
            let answer: Picture = pacer.picture(at: 21, wanted: wanted, reduceMotion: reduceMotion)
            let isStep: Bool = wanted == later && !reduceMotion
            #expect(answer == (isStep ? .step(from: 4, to: 5, frame: 0, length: 20) : .cut(wanted)))
        }
        // Once, inside a step: its end tick is shown, then 16 frames of rest, also in the same direction.
        for wanted in [resting, Wanted(content: plain, tick: 6), Wanted(content: edited.content, tick: 5)] {
            var pacer: LabyrinthPicturePacer = LabyrinthPicturePacer()
            _ = pacer.picture(at: 100, wanted: resting, reduceMotion: false)
            for frame in 116...119 { _ = pacer.picture(at: frame, wanted: later, reduceMotion: false) }
            let fallen: Picture = pacer.picture(at: 0, wanted: wanted, reduceMotion: false)
            #expect(fallen == .step(from: 4, to: 5, frame: 20, length: 20) && pacer.shown == later)
            for frame in 1..<16 {
                #expect(pacer.picture(at: frame, wanted: wanted, reduceMotion: false) == .hold, "frame \(frame)")
            }
            #expect(pacer.picture(at: 16, wanted: wanted, reduceMotion: false) != .hold)
        }
        // Again and again: a caller that starts afresh every `period` frames. A change of the picture is a cut or the
        // jump to a step's end; with 16 frames or fewer there is none, and else any two lie 16 drawn frames apart.
        for period in [1, 5, 15, 16, 17, 18, 23] {
            for (index, states) in [[resting, later], [resting, edited], [resting, later, edited]].enumerated() {
                for reduceMotion in [false, true] {
                    let tag: String = "every \(period) frames, series \(index), Reduce Motion \(reduceMotion)"
                    let jumps: (jumps: [Int], starts: Int) = Self.restarted(every: period, states: states,
                                                                            reduceMotion: reduceMotion)
                    for (i, jump) in jumps.jumps.enumerated() where i > 0 {
                        #expect(jump - jumps.jumps[i - 1] >= 16, "\(tag): \(jumps)")
                    }
                    if period <= 16 { #expect(jumps.jumps.isEmpty && jumps.starts == 0, "\(tag): \(jumps)") } else {
                        #expect(!jumps.jumps.isEmpty, "\(tag)")
                    }
                }
            }
        }
    }

    /// The drawn frames, 0 … 179, on which the picture jumps, and the number of steps begun, when the frame number
    /// runs 0 … `period` − 1 again and again and always something else than the shown state is wanted.
    static func restarted(every period: Int, states: [Wanted], reduceMotion: Bool) -> (jumps: [Int], starts: Int) {
        var pacer: LabyrinthPicturePacer = LabyrinthPicturePacer()
        _ = pacer.picture(at: 1_000, wanted: states[0], reduceMotion: reduceMotion)
        var jumps: [Int] = []
        var starts: Int = 0
        for drawn in 0..<180 {
            var wanted: Wanted = states[drawn % states.count]
            if wanted == pacer.shown { wanted = states[(drawn + 1) % states.count] }
            switch pacer.picture(at: drawn % period, wanted: wanted, reduceMotion: reduceMotion) {
            case .hold: break
            case .cut: jumps.append(drawn)
            case .step(_, _, let frame, let total):
                if frame == 0 { starts += 1 }
                if frame == total { jumps.append(drawn) }
            }
        }
        return (jumps, starts)
    }

    @Test func reduceMotionSwitchedMidStep() throws {
        let content: Content = try Self.content("tl-071")
        let first: Wanted = Wanted(content: content, tick: 10)
        let second: Wanted = Wanted(content: content, tick: 11)
        // On at frame 10 of the step 16 … 36: the pacer counts from the planned end, so the way back is a cut at 52.
        var screen: Screen = Screen()
        screen.show(first, at: 0)
        for frame in 16..<26 { screen.show(second, at: frame) }
        for frame in 26..<52 {
            let answer: Picture = screen.show(first, at: frame, reduceMotion: true)
            if frame <= 36 {
                #expect(answer == .step(from: 10, to: 11, frame: frame - 16, length: 20), "frame \(frame)")
            } else {
                #expect(answer == .hold, "frame \(frame)")
            }
        }
        #expect(screen.show(first, at: 52, reduceMotion: true) == .cut(first))
        #expect(screen.problems.isEmpty && screen.steps == [16] && screen.cuts == [52], "\(screen.problems)")
        // Off again: the next change by one tick is a step, after the rest.
        for frame in 53..<68 { #expect(screen.show(second, at: frame) == .hold, "frame \(frame)") }
        #expect(screen.show(second, at: 68) == .step(from: 10, to: 11, frame: 0, length: 20))

        // On and off inside one step: the step goes on, and the way back is a step.
        screen = Screen()
        screen.show(first, at: 0)
        for frame in 16...36 { screen.show(second, at: frame, reduceMotion: (26..<30).contains(frame)) }
        for frame in 37..<52 { #expect(screen.show(first, at: frame) == .hold, "frame \(frame)") }
        #expect(screen.show(first, at: 52) == .step(from: 11, to: 10, frame: 0, length: 20))
        #expect(screen.problems.isEmpty && screen.cuts.isEmpty, "\(screen.problems)")
    }

    @Test func lengthZeroGivesOnlyCuts() throws {
        let entry: LabyrinthCurriculumEntry = try Self.entry("tl-041")
        let zero: LabyrinthStepLength = try LabyrinthStepLength(frames: 0, variety: LabyrinthVariety(entry: entry))
        let patterns: LabyrinthPatterns = entry.level.startPatterns
        let still: Content = Content(levelID: "tl-041", patterns: patterns, selection: nil, gain: 0, stepLength: zero)
        let moving: Content = try Self.content("tl-041")
        // Length 0 in the content, or a length with Reduce Motion as in the flat drawing: the same frames.
        for (content, reduceMotion) in [(still, false), (still, true), (moving, true)] {
            var screen: Screen = Screen()
            for frame in 0..<100 {
                screen.show(Wanted(content: content, tick: 4 + frame % 2), at: frame, reduceMotion: reduceMotion)
            }
            // The wish is tick 4 on even frames, so a cut to tick 5 falls on an odd one.
            #expect(screen.cuts == [17, 34, 51, 68, 85] && screen.steps.isEmpty, "\(screen.cuts)")
            #expect(screen.problems.isEmpty, "\(screen.problems)")
        }
    }
}
