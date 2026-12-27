// TimeLockLabyrinthPacingFlashTests — feature R03-G20-06 T-R03G2006-039 (US5; FR-R03G2006-006; SC-R03G2006-006;
// research D2, D3; contract specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md
// §TimeLockLabyrinthLitDrawing).
//
// Eight cases, each 180 frames of the glowing final scene (tier 0, authored view, the beat running with the frame) at
// 128 × 128 pixels. A case is a level at rest and one round of wishes that ends where it began; the round is repeated
// to the end of the series, and a new wish is asked for on the frame after the last one was taken: when the shown
// state, or the end of the running step, equals it. `LabyrinthPicturePacer` answers and
// `TimeLockLabyrinthLitDrawing.show` draws:
//   1. tl-015 target, tick 3: one on, one back;           2. tl-071 start, tick 10: one on, two back, one on;
//   3. tl-027 start, tick 5: two on, two back;            4. tl-078 target, tick 8: two on, two back;
//   5. tl-019 target, tick 1: one on, one back;           6. tl-015 target, tick 5: slot 1 of gate 0 to and fro;
//   7. tl-043 start, tick 5: slot 0 of gate 1 toggled, one on, two back, one on, toggled again;
//   8. tl-027 start, tick 5, gain 0.8: two on, one back, slot 1 of gate 0 selected, cleared, one back.
//   - eightCasesStayCalm: steps of the level's own length;
//   - eightCasesStayCalmUnderReduceMotion: the pacer and the drawing are told Reduce Motion: cuts only.
// No 8 × 8 region shows more than 3 flashes in any 60-frame window by the shared `FlashCounter`. Each case prints its
// largest count and its largest region change (`PROBE pacing-flash <case> <mode> <flashes> change <change> …`).
//
// What the pacer answers is compared with `expectedFrames`, reckoned here from the rests alone: the first picture is a
// cut on frame 0; a cut waits 16 frames after the last change ended, a step that goes on in the direction of the one
// before nothing, every other step 16; no wish is taken on the frame of the one before. So a pacer that never answers
// cannot pass as calm. What the drawing holds is compared on every frame with what was answered: its snapshots, its
// present, its selection and its strength. Pixels cannot tell that: the beat moves the picture on every frame.
//
// Every host is destroyed with no leaked GPU object. No clock, no random source, no wall-clock assert.
#if os(iOS)
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import TimeLockLabyrinthExperience
@testable import TimeLockLabyrinthScene

/// The flash counts of paced pictures (see the file header).
@Suite("TimeLockLabyrinthPacingFlashTests", .serialized) @MainActor struct TimeLockLabyrinthPacingFlashTests {
    typealias Lit = LabyrinthLitFixture
    typealias Safety = TimeLockLabyrinthLitSafetyTests
    typealias Shot = LabyrinthLitShot
    typealias Content = LabyrinthPictureContent
    typealias State = TickState<LabyrinthPictureContent>

    /// The frames of a case.
    static let frames: Int = 180
    /// The rest before a step that does not go on and the gap before a cut, by hand from the contract.
    static let turnRest: Int = 16
    static let cutGap: Int = 16
    /// The step lengths of the levels, by hand from research D2.
    static let stepLengths: ClosedRange<Int> = 16...20
    /// The least largest region change over the eight cases.
    static let leastChange: Double = 0.1
    /// The gain of the highlighted case.
    static let contrastGain: Double = 0.8

    /// One case: a level at rest and a round of wishes. The last wish is `start` again.
    struct FlashCase {
        /// The printed name.
        let name: String
        /// The level at rest where a round begins.
        let shot: Shot
        /// The state of `shot`.
        let start: State
        /// The wishes of one round, in order.
        let round: [State]
    }

    /// What the drawing has to hold after an answer.
    struct Answered: Equatable {
        /// The drawn snapshots: the lower tick, whether the next one is drawn too, and the patterns of both.
        let tick: Int
        let isBetween: Bool
        let patterns: LabyrinthPatterns
        /// The drawn present.
        let present: LabyrinthPresent
        /// The highlight.
        let selection: LabyrinthSelection?
        let strength: Double
    }

    // MARK: - Cases

    /// A case from the state changes of one round: `edit` toggles a slot, `select` selects one or clears with nil and
    /// `by` moves the tick.
    enum Change {
        case by(Int)
        case toggle(gate: Int, slot: Int)
        case select(LabyrinthSelection?)
    }

    /// The case `name` of `changes` from `shot`, highlights with `gain`.
    static func flashCase(_ name: String, _ shot: Shot, gain: Double = 0.16, _ changes: [Change]) throws -> FlashCase {
        let level: TimeLockLabyrinthLevel = shot.entry.level
        let rules: TimeLockLabyrinthPuzzle = TimeLockLabyrinthPuzzle(level: level)
        let length: LabyrinthStepLength = try LabyrinthStepLength(look: try Lit.look(), variety: shot.variety)
        var patterns: LabyrinthPatterns = shot.patterns
        var selection: LabyrinthSelection?
        var tick: Int = shot.tick
        func state() -> State {
            State(content: Content(levelID: level.id, patterns: patterns, selection: selection, gain: gain,
                                   stepLength: length), tick: tick)
        }
        let start: State = state()
        var round: [State] = []
        for change in changes {
            switch change {
            case .by(let ticks):
                tick += ticks
                try #require(tick >= 0 && tick <= level.horizon, "\(name): tick \(tick)")
            case .toggle(let gate, let slot):
                patterns = try #require(rules.apply(LabyrinthToggle(gate: gate, slot: slot), to: patterns),
                                        "\(name): gate \(gate) is free and has slot \(slot)")
            case .select(let wanted):
                selection = wanted
            }
            round.append(state())
        }
        return FlashCase(name: name, shot: shot, start: start, round: round)
    }

    /// The eight cases of the file header.
    static func cases() throws -> [FlashCase] {
        let slot: LabyrinthSelection = LabyrinthSelection(gate: 0, slot: 1)
        return [
            try flashCase("tl-015-target-3", try Shot.target("tl-015", tick: 3), [.by(1), .by(-1)]),
            try flashCase("tl-071-start-10", try Shot.start("tl-071", tick: 10), [.by(1), .by(-1), .by(-1), .by(1)]),
            try flashCase("tl-027-start-5", try Shot.start("tl-027", tick: 5), [.by(1), .by(1), .by(-1), .by(-1)]),
            try flashCase("tl-078-target-8", try Shot.target("tl-078", tick: 8), [.by(1), .by(1), .by(-1), .by(-1)]),
            try flashCase("tl-019-target-1", try Shot.target("tl-019", tick: 1), [.by(1), .by(-1)]),
            try flashCase("tl-015-edit-5", try Shot.target("tl-015", tick: 5),
                          [.toggle(gate: 0, slot: 1), .toggle(gate: 0, slot: 1)]),
            try flashCase("tl-043-edited-walk", try Shot.start("tl-043", tick: 5),
                          [.toggle(gate: 1, slot: 0), .by(1), .by(-1), .by(-1), .by(1), .toggle(gate: 1, slot: 0)]),
            try flashCase("tl-027-selected", try Shot.start("tl-027", tick: 5), gain: contrastGain,
                          [.by(1), .by(1), .by(-1), .select(slot), .select(nil), .by(-1)]),
        ]
    }

    /// The frames below `frames` on which the steps and the cuts of the repeated round of `item` begin, reckoned from
    /// the rests (see the file header); `length` 0 makes every change a cut.
    static func expectedFrames(_ item: FlashCase, length: Int) -> (steps: [Int], cuts: [Int]) {
        var steps: [Int] = []
        var cuts: [Int] = [0]
        var before: State = item.start
        var begun: Int = 0
        var ended: Int = 0
        var direction: Int = 0
        var number: Int = 0
        while begun < frames {
            let wanted: State = item.round[number % item.round.count]
            let way: Int = wanted.tick - before.tick
            if length > 0, abs(way) == 1, wanted.content == before.content {
                begun = max(ended + (way == direction ? 0 : turnRest), begun + 1)
                ended = begun + length
                direction = way
                if begun < frames { steps.append(begun) }
            } else {
                begun = max(ended + cutGap, begun + 1)
                ended = begun
                direction = 0
                if begun < frames { cuts.append(begun) }
            }
            before = wanted
            number += 1
        }
        return (steps, cuts)
    }

    /// What the drawing holds after `picture`: the running step between its ends, else the state `shown` at rest.
    static func answered(_ picture: TickPicture<Content>, shown: State) throws -> Answered {
        let selection: LabyrinthSelection? = shown.content.selection
        let strength: Double = selection == nil ? 0 : shown.content.gain
        if case .step(let from, let to, let frame, let length) = picture, frame < length {
            let present: LabyrinthPresent = frame == 0 ? LabyrinthPresent(tick: from) : LabyrinthPresent(
                blend: try #require(TickBlend(from: from, to: to, frame: frame, length: length), "a step"))
            return Answered(tick: frame == 0 ? from : min(from, to), isBetween: frame > 0,
                            patterns: shown.content.patterns, present: present, selection: selection,
                            strength: strength)
        }
        return Answered(tick: shown.tick, isBetween: false, patterns: shown.content.patterns,
                        present: LabyrinthPresent(tick: shown.tick), selection: selection, strength: strength)
    }

    /// What `drawing` holds; a second snapshot that is not the next tick of the first one, or has other patterns,
    /// fails.
    static func held(_ drawing: TimeLockLabyrinthLitDrawing, _ label: String) -> Answered {
        let scene: LabyrinthDrawnScene = drawing.drawnScene
        if let upper = scene.upper {
            #expect(upper.tick == scene.lower.tick + 1, "\(label): the next tick")
            #expect(upper.patterns == scene.lower.patterns, "\(label): one schedule")
        }
        return Answered(tick: scene.lower.tick, isBetween: scene.upper != nil, patterns: scene.lower.patterns,
                        present: drawing.drawnPresent, selection: drawing.highlighted,
                        strength: drawing.highlightStrength)
    }

    // MARK: - Series

    /// Draws one case and checks its answers, its drawn states and its flashes; returns the largest region change.
    static func run(_ item: FlashCase, reduceMotion: Bool) throws -> Double {
        let mode: String = reduceMotion ? "reduce-motion" : "motion"
        let label: String = "\(item.name) \(mode)"
        let look: LabyrinthLook = try Lit.look()
        let own: Int = item.start.content.stepLength.frames
        try #require(stepLengths.contains(own), "\(label): a step of \(own) frames is played")
        try #require(!item.round.isEmpty && item.round.last == item.start, "\(label): a round ends where it began")

        var pacer: LabyrinthPicturePacer = LabyrinthPicturePacer()
        let made: Safety.Made = try Lit.finalScene(item.shot, look: look)
        made.drawing.setReduceMotion(reduceMotion)
        let host: RenderHost = try RenderHost(scene: made.scene)
        var regions: [[Double]] = []
        var steps: [Int] = []
        var cuts: [Int] = []
        var wanted: State = item.start
        var asked: Int = 0
        for frame in 0..<frames {
            if pacer.shown == wanted {
                wanted = item.round[asked % item.round.count]
                asked += 1
            }
            let picture: TickPicture<Content> = pacer.picture(at: frame, wanted: wanted, reduceMotion: reduceMotion)
            switch picture {
            case .hold: break
            case .cut: cuts.append(frame)
            case .step(_, _, let part, let length):
                if part == 0 { steps.append(frame) }
                #expect(length == own, "\(label) frame \(frame): the level's own step length")
            }
            made.drawing.show(picture)
            made.drawing.setBeat(frame)
            let image: StillImage = try Lit.frame(host, size: Safety.size, time: Double(frame) / 60)
            regions.append(Safety.regions(image))
            let shown: State = try #require(pacer.shown, "\(label) frame \(frame): a state")
            let expected: Answered = try answered(picture, shown: shown)
            let drawn: Answered = held(made.drawing, "\(label) frame \(frame)")
            #expect(drawn == expected, "\(label) frame \(frame): the drawing holds what was answered")
        }
        Safety.close(made, host, label)

        let list: (steps: [Int], cuts: [Int]) = expectedFrames(item, length: reduceMotion ? 0 : own)
        #expect(steps == list.steps, "\(label): the steps \(steps), not \(list.steps)")
        #expect(cuts == list.cuts, "\(label): the cuts \(cuts), not \(list.cuts)")
        #expect(asked > item.round.count, "\(label): \(asked) wishes, at least one whole round")
        let perSide: Int = Safety.size / Safety.regionSize
        #expect(regions.count == frames && regions.allSatisfy { $0.count == perSide * perSide }, "\(label): regions")
        let reading: Safety.FlashReading = Safety.flashes(regions)
        let change: String = String(format: "%.4f", reading.change)
        print("PROBE pacing-flash \(item.name) \(mode) \(reading.most) change \(change) "
              + "length=\(own) steps=\(steps.count) cuts=\(cuts.count)")
        #expect(reading.change > 0, "\(label): the states draw different pictures")
        #expect(reading.most <= Safety.flashLimit, "\(label): \(reading.most) flashes in one 60-frame window")
        return reading.change
    }

    /// Runs the eight cases; returns the largest region change of them all.
    static func runAll(reduceMotion: Bool) throws -> Double {
        let settings: LabyrinthInputSettings = LabyrinthInputSettings.standard
        #expect(settings.turnRest == turnRest && settings.cutGap == cutGap, "the standard rests")
        #expect(settings.gain(increaseContrast: true) == contrastGain, "the contrast gain")
        let list: [FlashCase] = try cases()
        #expect(list.count == 8, "eight cases")
        var largest: Double = 0
        for item in list { largest = max(largest, try run(item, reduceMotion: reduceMotion)) }
        print("PROBE pacing-flash-largest \(reduceMotion ? "reduce-motion" : "motion") "
              + String(format: "%.4f", largest))
        return largest
    }

    // MARK: - T-R03G2006-039

    @Test func eightCasesStayCalm() throws {
        let largest: Double = try Self.runAll(reduceMotion: false)
        #expect(largest >= Self.leastChange, "the largest region change of the eight cases: \(largest)")
    }

    @Test func eightCasesStayCalmUnderReduceMotion() throws {
        let largest: Double = try Self.runAll(reduceMotion: true)
        #expect(largest >= Self.leastChange, "the largest region change of the eight cases: \(largest)")
    }
}
#endif
