// PendulumTimeglassPacingFlashTests — feature R03-G19-06 T-R03G1906-044 (agent I) (US5; FR-R03G1906-006;
// SC-R03G1906-006 on iOS 27.x; research D3; contracts/shared.md §State table; contracts/interaction.md §iOS).
//
// Five cases, each 180 frames of the glowing final scene (tier 0, authored view, nothing selected, the beat running
// with the frame) at 128 × 128 pixels. Even frames want the first state, odd frames the second, so every frame brings
// a new wish; one `TickPacer` with the standard settings answers and `PendulumTimeglassLitDrawing.show` draws:
//   1. pt-033 target, ticks 2 and 3;  2. pt-013 start, ticks 1 and 2;  3. pt-032 target, ticks 1 and 2;
//   4. pt-053 target at tick 1, slot 0 of pendulum 1 toggled;
//   5. pt-013 target at tick 2, slot 0 of pendulum 0 toggled.
//   - testFiveCasesStayCalm: steps of the look's length. The five cases together change a region by at least 0.1, so
//     the counter had something to count.
//   - testFiveCasesStayCalmUnderReduceMotion: step length 0 and the drawing's own Reduce Motion: cuts only.
// No 8 × 8 region shows more than 3 flashes in any 60-frame window by the shared `FlashCounter`. Each case prints its
// largest count and its largest region change (`PROBE pacing-flash <case> <mode> <flashes> change <change> …`).
//
// The drawn changes by hand: the first frame cuts to the first state. A change needs the other state wanted and its
// rest over: 6 frames before a step, 10 before a cut. So the first step starts on frame 7 and the next one on the first
// frame of the other parity at least N + 6 later; cuts fall on 11, 22, …, 176. The tests compare the lists, so a pacer
// that never answers cannot pass as calm.
//
// Three more cases replay the worst orders of wishes that the planning model found after an edit; it holds no renderer,
// so the counts are measured here. Each wish comes on the frame after the one before it was taken, 180 frames again:
//   6. pt-032 target, gain of Increase Contrast, slot 0 of pendulum 1 selected at tick 0; the slot toggled and nothing
//      selected at tick 5; back; tick 3 with the selection; then steps to 4 and 5 (the model's worst);
//   7. pt-032 target with slot 1 of pendulum 1 toggled: from tick 0 five steps on and one back;
//   8. pt-058 target at tick 4: slot 2 of pendulum 1 toggled six times.
//   - testEditedCasesStayCalm and testEditedCasesStayCalmUnderReduceMotion: the same bound of 3 flashes. Each case also
//     prints its counted swings (two are one flash). The changes are compared with frames reckoned by hand: a wish is
//     taken after its rest, a step in the same direction joins at once.
//
// Every host is destroyed with no leaked GPU object. No clock, no random source, no wall-clock assert.
#if os(iOS)
import Foundation
import PendulumTimeglassCore
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import XCTest
@testable import PendulumTimeglassExperience
@testable import PendulumTimeglassScene

/// The flash counts of paced pictures (see the file header).
@MainActor
final class PendulumTimeglassPacingFlashTests: XCTestCase {
    /// The fixture of the lit suites and their safety suite, whose regions and flash reading these tests reuse.
    typealias Lit = TimeglassLitFixture
    typealias Safety = PendulumTimeglassLitSafetyTests

    /// The frames of a case.
    static let frames: Int = 180
    /// The rest before an opposite step and between two cuts, by hand from the contract.
    static let turnRest: Int = 6
    static let cutGap: Int = 10
    /// The least largest region change over the five cases with steps.
    static let leastChange: Double = 0.1

    /// Two states that are wanted in turn.
    struct FlashCase {
        /// The printed name.
        let name: String
        /// The level at rest in the first state.
        let shot: TimeglassLitShot
        /// The second state.
        let schedule: TimeglassSchedule
        let tick: Int
        /// Whether the two states are joined by a step (equal schedules).
        var isStep: Bool { schedule == shot.schedule }
    }

    /// Wishes that follow each other, each as soon as the one before is taken; the first is the level at rest.
    struct WishCase {
        /// The printed name.
        let name: String
        /// The level at rest in the first state.
        let shot: TimeglassLitShot
        /// The wanted states in order.
        let wishes: [TickState<TimeglassPictureContent>]
    }

    /// What one series of frames showed: the region means and the frames on which a step or a cut began.
    struct Series {
        var regions: [[Double]] = []
        var steps: [Int] = []
        var cuts: [Int] = []
    }

    /// The schedule of `shot` with `slot` of `pendulum` toggled by the rules.
    static func toggled(_ shot: TimeglassLitShot, pendulum: Int, slot: Int = 0) throws -> TimeglassSchedule {
        let rules: PendulumTimeglassPuzzle = PendulumTimeglassPuzzle(level: shot.entry.level)
        let schedule: TimeglassSchedule = try XCTUnwrap(
            rules.apply(TimeglassToggle(pendulum: pendulum, slot: slot), to: shot.schedule),
            "\(shot.entry.level.id): slot \(slot) of pendulum \(pendulum) toggles")
        XCTAssertNotEqual(schedule, shot.schedule, "\(shot.entry.level.id): another schedule")
        return schedule
    }

    /// The five cases of the file header.
    static func cases() throws -> [FlashCase] {
        let first: TimeglassLitShot = try TimeglassLitShot.target("pt-033", tick: 2)
        let turning: TimeglassCurriculumEntry = try TimeglassLitShot.entry("pt-013")
        let second: TimeglassLitShot = TimeglassLitShot(entry: turning, schedule: turning.level.startSchedule, tick: 1,
                                                        step: nil)
        let third: TimeglassLitShot = try TimeglassLitShot.target("pt-032", tick: 1)
        let fourth: TimeglassLitShot = try TimeglassLitShot.target("pt-053", tick: 1)
        let fifth: TimeglassLitShot = try TimeglassLitShot.target("pt-013", tick: 2)
        return [
            FlashCase(name: "pt-033-target-2-3", shot: first, schedule: first.schedule, tick: 3),
            FlashCase(name: "pt-013-start-1-2", shot: second, schedule: second.schedule, tick: 2),
            FlashCase(name: "pt-032-target-1-2", shot: third, schedule: third.schedule, tick: 2),
            FlashCase(name: "pt-053-edit-tick-1", shot: fourth, schedule: try toggled(fourth, pendulum: 1), tick: 1),
            FlashCase(name: "pt-013-edit-tick-2", shot: fifth, schedule: try toggled(fifth, pendulum: 0), tick: 2),
        ]
    }

    /// The three edited cases of the file header.
    static func wishCases() throws -> [WishCase] {
        let settings: TimeglassInputSettings = TimeglassInputSettings.standard
        func state(_ shot: TimeglassLitShot, _ schedule: TimeglassSchedule, _ tick: Int,
                   selected: TimeglassSelection? = nil, contrast: Bool = false) -> TickState<TimeglassPictureContent> {
            TickState(content: TimeglassPictureContent(levelID: shot.entry.level.id, schedule: schedule,
                                                       selection: selected,
                                                       gain: settings.gain(increaseContrast: contrast)), tick: tick)
        }
        let stored: TimeglassLitShot = try TimeglassLitShot.target("pt-032", tick: 0)
        let edited: TimeglassSchedule = try toggled(stored, pendulum: 1)
        let slot: TimeglassSelection = TimeglassSelection(pendulum: 1, slot: 0)
        var merged: [TickState<TimeglassPictureContent>] = []
        for tick in [0, 5, 0, 3, 4, 5] {
            let away: Bool = merged.count == 1
            merged.append(state(stored, away ? edited : stored.schedule, tick, selected: away ? nil : slot,
                                contrast: true))
        }
        let walked: TimeglassLitShot = TimeglassLitShot(entry: stored.entry,
                                                        schedule: try toggled(stored, pendulum: 1, slot: 1), tick: 0,
                                                        step: nil)
        let turned: TimeglassLitShot = try TimeglassLitShot.target("pt-058", tick: 4)
        let other: TimeglassSchedule = try toggled(turned, pendulum: 1, slot: 2)
        return [
            WishCase(name: "pt-032-selected-merged", shot: stored, wishes: merged),
            WishCase(name: "pt-032-edited-walk", shot: walked,
                     wishes: [0, 1, 2, 3, 4, 5, 4].map { state(walked, walked.schedule, $0) }),
            WishCase(name: "pt-058-edit-tick-4", shot: turned,
                     wishes: (0...6).map { state(turned, $0 % 2 == 0 ? turned.schedule : other, 4) }),
        ]
    }

    /// The frames on which the steps and the cuts of `wishes` begin, reckoned from the contract: the first is a cut on
    /// frame 0; a cut waits `cutGap` after the last change ended, a step that joins the last one nothing, any other
    /// step `turnRest`; no wish is taken on the frame of the one before.
    static func wishFrames(_ wishes: [TickState<TimeglassPictureContent>], length: Int) -> (steps: [Int], cuts: [Int]) {
        var steps: [Int] = []
        var cuts: [Int] = [0]
        var begun: Int = 0, ended: Int = 0, direction: Int = 0
        for index in wishes.indices.dropFirst() {
            let way: Int = wishes[index].tick - wishes[index - 1].tick
            if length > 0, abs(way) == 1, wishes[index].content == wishes[index - 1].content {
                begun = max(ended + (way == direction ? 0 : turnRest), begun + 1)
                ended = begun + length
                direction = way
                steps.append(begun)
            } else {
                begun = max(ended + cutGap, begun + 1)
                ended = begun
                direction = 0
                cuts.append(begun)
            }
        }
        return (steps, cuts)
    }

    /// The most counted swings of any region in one window, read from the shared counter, which gives half of them
    /// rounded down: one more value far below or far above adds one swing, whichever turns the series back.
    static func mostSwings(_ frames: [[Double]]) -> Int {
        var most: Int = 0
        for region in 0..<(frames.first?.count ?? 0) {
            let series: [Double] = frames.map { $0[region] }
            guard (series.max() ?? 0) - (series.min() ?? 0) >= Safety.flashSwing else { continue }
            for start in 0...max(series.count - Safety.flashWindow, 0) {
                let window: [Double] = Array(series[start..<min(start + Safety.flashWindow, series.count)])
                func flashes(_ values: [Double]) -> Int {
                    FlashCounter.flashes(values, swing: Safety.flashSwing, darker: Safety.flashDarker)
                }
                most = max(most, flashes(window) + max(flashes(window + [-1]), flashes(window + [2])))
            }
        }
        return most
    }

    /// The frames on which a change starts when every even frame wants the first state and every odd one the second:
    /// `wait` frames of rest after a change of `length` frames (0 for a cut).
    static func changeFrames(length: Int, wait: Int) -> [Int] {
        var out: [Int] = []
        var next: Int = wait
        while next < frames {
            // The second state is wanted on odd frames, and it is the target of the first, third, … change.
            let parity: Int = out.count % 2 == 0 ? 1 : 0
            if next % 2 != parity { next += 1 }
            guard next < frames else { break }
            out.append(next)
            next += length + wait
        }
        return out
    }

    /// The length of a step of `shot`: 0 under Reduce Motion.
    static func stepLength(_ shot: TimeglassLitShot, look: TimeglassLook, reduceMotion: Bool) -> Int {
        reduceMotion ? 0 : look.transitionLength(variety: shot.variety)
    }

    /// Draws `frames` frames of `shot`: one pacer with the standard settings is asked for `wish` on every frame.
    /// `wish` gets the frame number and what the pacer shows.
    static func series(_ shot: TimeglassLitShot, look: TimeglassLook, length: Int, reduceMotion: Bool, label: String,
                       wish: (Int, TickState<TimeglassPictureContent>?) -> TickState<TimeglassPictureContent>) throws
        -> Series {
        let settings: TimeglassInputSettings = TimeglassInputSettings.standard
        XCTAssertEqual(settings.turnRest, turnRest, "the standard rest")
        XCTAssertEqual(settings.cutGap, cutGap, "the standard gap")
        var pacer: TickPacer<TimeglassPictureContent> = try XCTUnwrap(
            TickPacer<TimeglassPictureContent>(turnRest: settings.turnRest, cutGap: settings.cutGap), "a pacer")
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try Lit.finalScene(shot, look: look)
        made.drawing.setReduceMotion(reduceMotion)
        let host: RenderHost = try RenderHost(scene: made.scene)
        var out: Series = Series()
        for frame in 0..<frames {
            let wanted: TickState<TimeglassPictureContent> = wish(frame, pacer.shown)
            let picture: TickPicture<TimeglassPictureContent> = pacer.picture(at: frame, wanted: wanted,
                                                                              stepLength: length)
            switch picture {
            case .hold: break
            case .cut: out.cuts.append(frame)
            case .step(_, _, let part, _): if part == 0 { out.steps.append(frame) }
            }
            made.drawing.show(picture)
            made.drawing.setBeat(frame)
            let image: StillImage = try Lit.frame(host, size: Safety.size, time: Double(frame) / 60)
            out.regions.append(Safety.regions(image))
            if let shown = pacer.shown, !pacer.isStepping {
                XCTAssertEqual(made.drawing.drawnPresent, TimeglassPresent(tick: shown.tick),
                               "\(label) frame \(frame): the drawn tick")
                XCTAssertEqual(made.drawing.drawnSnapshot.schedule, shown.content.schedule,
                               "\(label) frame \(frame): the drawn schedule")
                XCTAssertEqual(made.drawing.highlighted, shown.content.selection,
                               "\(label) frame \(frame): the drawn selection")
            }
        }
        Lit.expectLit(made.drawing, label)
        XCTAssertNil(made.scene.lastError, "\(label): \(String(describing: made.scene.lastError))")
        Lit.finish(host, label)
        let perSide: Int = Safety.size / Safety.regionSize
        XCTAssertEqual(out.regions.count, frames, "\(label): the frames")
        for frame in 0..<out.regions.count {
            XCTAssertEqual(out.regions[frame].count, perSide * perSide, "\(label) frame \(frame): the regions")
        }
        return out
    }

    /// Prints and checks the flashes of one series; `more` ends the printed line. Returns the largest region change.
    static func read(_ drawn: Series, name: String, mode: String, more: String) -> Double {
        let reading: Safety.FlashReading = Safety.flashes(drawn.regions)
        let change: String = String(format: "%.4f", reading.change)
        print("PROBE pacing-flash \(name) \(mode) \(reading.most) change \(change) \(more)")
        XCTAssertGreaterThan(reading.change, 0, "\(name) \(mode): the states draw different pictures")
        XCTAssertLessThanOrEqual(reading.most, Safety.flashLimit, "\(name) \(mode): flashes in one 60-frame window")
        return reading.change
    }

    /// Draws one case and checks its changes and its flashes; returns the largest region change.
    static func run(_ item: FlashCase, reduceMotion: Bool) throws -> Double {
        let mode: String = reduceMotion ? "reduce-motion" : "motion"
        let label: String = "\(item.name) \(mode)"
        let look: TimeglassLook = try Lit.look()
        let length: Int = stepLength(item.shot, look: look, reduceMotion: reduceMotion)
        let id: String = item.shot.entry.level.id
        let gain: Double = TimeglassInputSettings.standard.gain(increaseContrast: false)
        let wishes: [TickState<TimeglassPictureContent>] = [
            TickState(content: TimeglassPictureContent(levelID: id, schedule: item.shot.schedule, selection: nil,
                                                       gain: gain), tick: item.shot.tick),
            TickState(content: TimeglassPictureContent(levelID: id, schedule: item.schedule, selection: nil,
                                                       gain: gain), tick: item.tick),
        ]
        let drawn: Series = try series(item.shot, look: look, length: length, reduceMotion: reduceMotion,
                                       label: label) { frame, _ in wishes[frame % 2] }
        if item.isStep && !reduceMotion {
            XCTAssertGreaterThanOrEqual(length, 16, "\(label): a step is played")
            XCTAssertEqual(drawn.cuts, [0], "\(label): only the first picture is a cut")
            XCTAssertEqual(drawn.steps, changeFrames(length: length, wait: turnRest), "\(label): the steps")
        } else {
            XCTAssertEqual(drawn.steps, [], "\(label): no step")
            XCTAssertEqual(drawn.cuts, [0] + changeFrames(length: 0, wait: cutGap), "\(label): the cuts")
        }
        return read(drawn, name: item.name, mode: mode,
                    more: "length=\(length) steps=\(drawn.steps.count) cuts=\(drawn.cuts.count)")
    }

    /// Draws one edited case, each wish on the frame after the one before was taken; returns the largest region change.
    static func run(_ item: WishCase, reduceMotion: Bool) throws -> Double {
        let mode: String = reduceMotion ? "reduce-motion" : "motion"
        let label: String = "\(item.name) \(mode)"
        let look: TimeglassLook = try Lit.look()
        let length: Int = stepLength(item.shot, look: look, reduceMotion: reduceMotion)
        var asked: Int = 0
        let drawn: Series = try series(item.shot, look: look, length: length, reduceMotion: reduceMotion,
                                       label: label) { _, shown in
            // `shown` is the end of a running step, so a step counts as taken when it begins.
            if shown == item.wishes[asked], asked + 1 < item.wishes.count { asked += 1 }
            return item.wishes[asked]
        }
        let expected: (steps: [Int], cuts: [Int]) = wishFrames(item.wishes, length: length)
        XCTAssertEqual(asked, item.wishes.count - 1, "\(label): every wish was asked for")
        XCTAssertEqual(drawn.steps, expected.steps, "\(label): the steps")
        XCTAssertEqual(drawn.cuts, expected.cuts, "\(label): the cuts")
        XCTAssertLessThan(max(drawn.steps.last ?? 0, drawn.cuts.last ?? 0) + length, frames,
                          "\(label): it ends in time")
        return read(drawn, name: item.name, mode: mode,
                    more: "length=\(length) steps=\(drawn.steps.count) cuts=\(drawn.cuts.count) "
                        + "swings=\(mostSwings(drawn.regions))")
    }

    /// Runs the five cases; returns the largest region change of them all.
    static func runAll(reduceMotion: Bool) throws -> Double {
        let list: [FlashCase] = try cases()
        XCTAssertEqual(list.map { $0.isStep }, [true, true, true, false, false], "three scrubs and two edits")
        var largest: Double = 0
        for item in list { largest = max(largest, try run(item, reduceMotion: reduceMotion)) }
        print("PROBE pacing-flash-largest \(reduceMotion ? "reduce-motion" : "motion") "
              + String(format: "%.4f", largest))
        return largest
    }

    /// Runs the three edited cases; returns the largest region change of them all.
    static func runEdited(reduceMotion: Bool) throws -> Double {
        var largest: Double = 0
        for item in try wishCases() { largest = max(largest, try run(item, reduceMotion: reduceMotion)) }
        print("PROBE pacing-flash-edited-largest \(reduceMotion ? "reduce-motion" : "motion") "
              + String(format: "%.4f", largest))
        return largest
    }

    // MARK: - T-R03G1906-044

    func testFiveCasesStayCalm() throws {
        let largest: Double = try Self.runAll(reduceMotion: false)
        XCTAssertGreaterThanOrEqual(largest, Self.leastChange, "the largest region change of the five cases")
    }

    func testFiveCasesStayCalmUnderReduceMotion() throws {
        let largest: Double = try Self.runAll(reduceMotion: true)
        XCTAssertGreaterThan(largest, 0, "the cuts change the picture")
    }

    // MARK: - The worst orders after an edit

    func testEditedCasesStayCalm() throws {
        let largest: Double = try Self.runEdited(reduceMotion: false)
        XCTAssertGreaterThanOrEqual(largest, Self.leastChange, "the largest region change of the edited cases")
    }

    func testEditedCasesStayCalmUnderReduceMotion() throws {
        let largest: Double = try Self.runEdited(reduceMotion: true)
        XCTAssertGreaterThan(largest, 0, "the cuts change the picture")
    }
}
#endif
