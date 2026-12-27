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

    /// The schedule of `shot` with slot 0 of `pendulum` toggled by the rules.
    static func toggled(_ shot: TimeglassLitShot, pendulum: Int) throws -> TimeglassSchedule {
        let rules: PendulumTimeglassPuzzle = PendulumTimeglassPuzzle(level: shot.entry.level)
        let schedule: TimeglassSchedule = try XCTUnwrap(
            rules.apply(TimeglassToggle(pendulum: pendulum, slot: 0), to: shot.schedule),
            "\(shot.entry.level.id): slot 0 of pendulum \(pendulum) toggles")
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

    /// Draws one case and checks its changes and its flashes; returns the largest region change.
    static func run(_ item: FlashCase, reduceMotion: Bool) throws -> Double {
        let mode: String = reduceMotion ? "reduce-motion" : "motion"
        let label: String = "\(item.name) \(mode)"
        let look: TimeglassLook = try Lit.look()
        let length: Int = reduceMotion ? 0 : look.transitionLength(variety: item.shot.variety)
        let settings: TimeglassInputSettings = TimeglassInputSettings.standard
        XCTAssertEqual(settings.turnRest, turnRest, "the standard rest")
        XCTAssertEqual(settings.cutGap, cutGap, "the standard gap")
        var pacer: TickPacer<TimeglassPictureContent> = try XCTUnwrap(
            TickPacer<TimeglassPictureContent>(turnRest: settings.turnRest, cutGap: settings.cutGap), "a pacer")
        let id: String = item.shot.entry.level.id
        let gain: Double = settings.gain(increaseContrast: false)
        let wishes: [TickState<TimeglassPictureContent>] = [
            TickState(content: TimeglassPictureContent(levelID: id, schedule: item.shot.schedule, selection: nil,
                                                       gain: gain), tick: item.shot.tick),
            TickState(content: TimeglassPictureContent(levelID: id, schedule: item.schedule, selection: nil,
                                                       gain: gain), tick: item.tick),
        ]
        let made: (scene: EffectScene, drawing: PendulumTimeglassLitDrawing) = try Lit.finalScene(item.shot, look: look)
        made.drawing.setReduceMotion(reduceMotion)
        let host: RenderHost = try RenderHost(scene: made.scene)
        var regions: [[Double]] = []
        var steps: [Int] = []
        var cuts: [Int] = []
        for frame in 0..<frames {
            let picture: TickPicture<TimeglassPictureContent> = pacer.picture(at: frame, wanted: wishes[frame % 2],
                                                                              stepLength: length)
            switch picture {
            case .hold: break
            case .cut: cuts.append(frame)
            case .step(_, _, let part, _): if part == 0 { steps.append(frame) }
            }
            made.drawing.show(picture)
            made.drawing.setBeat(frame)
            let image: StillImage = try Lit.frame(host, size: Safety.size, time: Double(frame) / 60)
            regions.append(Safety.regions(image))
            if let shown = pacer.shown, !pacer.isStepping {
                XCTAssertEqual(made.drawing.drawnPresent, TimeglassPresent(tick: shown.tick),
                               "\(label) frame \(frame): the drawn tick")
                XCTAssertEqual(made.drawing.drawnSnapshot.schedule, shown.content.schedule,
                               "\(label) frame \(frame): the drawn schedule")
            }
        }
        Lit.expectLit(made.drawing, label)
        XCTAssertNil(made.scene.lastError, "\(label): \(String(describing: made.scene.lastError))")
        Lit.finish(host, label)

        if item.isStep && !reduceMotion {
            XCTAssertGreaterThanOrEqual(length, 16, "\(label): a step is played")
            XCTAssertEqual(cuts, [0], "\(label): only the first picture is a cut")
            XCTAssertEqual(steps, changeFrames(length: length, wait: turnRest), "\(label): the steps")
        } else {
            XCTAssertEqual(steps, [], "\(label): no step")
            XCTAssertEqual(cuts, [0] + changeFrames(length: 0, wait: cutGap), "\(label): the cuts")
        }
        let perSide: Int = Safety.size / Safety.regionSize
        XCTAssertEqual(regions.count, frames, "\(label): the frames")
        for frame in 0..<regions.count {
            XCTAssertEqual(regions[frame].count, perSide * perSide, "\(label) frame \(frame): the regions")
        }
        let reading: Safety.FlashReading = Safety.flashes(regions)
        let change: String = String(format: "%.4f", reading.change)
        print("PROBE pacing-flash \(item.name) \(mode) \(reading.most) change \(change) "
              + "length=\(length) steps=\(steps.count) cuts=\(cuts.count)")
        XCTAssertGreaterThan(reading.change, 0, "\(label): the two states draw different pictures")
        XCTAssertLessThanOrEqual(reading.most, Safety.flashLimit, "\(label): flashes in one 60-frame window")
        return reading.change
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

    // MARK: - T-R03G1906-044

    func testFiveCasesStayCalm() throws {
        let largest: Double = try Self.runAll(reduceMotion: false)
        XCTAssertGreaterThanOrEqual(largest, Self.leastChange, "the largest region change of the five cases")
    }

    func testFiveCasesStayCalmUnderReduceMotion() throws {
        let largest: Double = try Self.runAll(reduceMotion: true)
        XCTAssertGreaterThan(largest, 0, "the cuts change the picture")
    }
}
#endif
