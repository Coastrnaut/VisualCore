// PhaseGardenPacingFlashTests — feature R03-G21-06 T-R03G2106-037 (agent I) (US5; FR-R03G2106-006; SC-R03G2106-006;
// research D3; contract specs/r03-g21-06-touch-and-spatial-interaction/contracts/interaction.md
// §PhaseGardenExperience).
//
// Five cases, each 180 frames of the glowing final scene (tier 0, authored view, nothing selected, the beat running
// with the frame) at 128 × 128 pixels. Even frames want the first state, odd frames the second, so every frame brings a
// new wish; one `TickPacer` with the standard settings answers and `PhaseGardenLitDrawing.show` draws:
//   1. pg-019 target, ticks 2 and 3;  2. pg-002 target, ticks 3 and 4;  3. pg-002 start, ticks 3 and 4;
//   4. pg-001 start at tick 3, slot 0 between calm and flower 1;
//   5. pg-001 target and pg-002 target at tick 3: two drawings and one pacer. At the cut the caller goes over to the
//      drawing of the level the answer names.
//   - fiveCasesStayCalm: steps of the look's length. The five cases together change a region by at least 0.1, so the
//     counter had something to count.
//   - fiveCasesStayCalmUnderReduceMotion: step length 0 and the drawings' own Reduce Motion: cuts only.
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
import PhaseGardenCore
import Testing
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PhaseGardenExperience
@testable import PhaseGardenScene

/// The flash counts of paced pictures (see the file header).
@Suite("PhaseGardenPacingFlashTests", .serialized) @MainActor struct PhaseGardenPacingFlashTests {
    typealias Lit = PhaseGardenLitFixture
    typealias Safety = PhaseGardenLitSafetyTests
    typealias Shot = PhaseGardenLitShot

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
        /// The two states at rest.
        let first: Shot
        let second: Shot
        /// Whether the two states are joined by a step: one level and one loop.
        var isStep: Bool { first.level.id == second.level.id && first.gusts == second.gusts }
        /// One shot per drawing: the second only when it is another level.
        var drawn: [Shot] { first.level.id == second.level.id ? [first] : [first, second] }
    }

    /// The five cases of the file header.
    static func cases() throws -> [FlashCase] {
        let calm: Shot = try Shot.start("pg-001", tick: 3)
        try #require(calm.gusts.values.first == 0, "slot 0 of pg-001 is calm: \(calm.gusts)")
        let rules: PhaseGardenPuzzle = PhaseGardenPuzzle(level: calm.level)
        let windy: GustLoop = try #require(rules.apply(GustEdit(slot: 0, value: 1), to: calm.gusts), "slot 0 is free")
        try #require(windy != calm.gusts, "another loop")
        let edited: Shot = Shot(entry: calm.entry, gusts: windy, tick: 3, step: nil)
        return [
            FlashCase(name: "pg-019-target-2-3", first: try Shot.target("pg-019", tick: 2),
                      second: try Shot.target("pg-019", tick: 3)),
            FlashCase(name: "pg-002-target-3-4", first: try Shot.target("pg-002", tick: 3),
                      second: try Shot.target("pg-002", tick: 4)),
            FlashCase(name: "pg-002-start-3-4", first: try Shot.start("pg-002", tick: 3),
                      second: try Shot.start("pg-002", tick: 4)),
            FlashCase(name: "pg-001-edit-tick-3", first: calm, second: edited),
            FlashCase(name: "pg-001-pg-002-tick-3", first: try Shot.target("pg-001", tick: 3),
                      second: try Shot.target("pg-002", tick: 3)),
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

    /// The wish of a case's state.
    static func wish(_ shot: Shot, gain: Double) -> TickState<BloomPictureContent> {
        TickState(content: BloomPictureContent(levelID: shot.level.id, gusts: shot.gusts, part: nil, gain: gain),
                  tick: shot.tick)
    }

    /// Draws one case and checks its changes and its flashes; returns the largest region change.
    static func run(_ item: FlashCase, reduceMotion: Bool) throws -> Double {
        let mode: String = reduceMotion ? "reduce-motion" : "motion"
        let label: String = "\(item.name) \(mode)"
        let look: BloomLook = try Lit.look()
        let length: Int = reduceMotion ? 0 : look.stepLength(variety: item.first.variety)
        let settings: BloomInputSettings = BloomInputSettings.standard
        #expect(settings.turnRest == turnRest && settings.cutGap == cutGap, "the standard rests")
        var pacer: TickPacer<BloomPictureContent> = try #require(
            TickPacer<BloomPictureContent>(turnRest: settings.turnRest, cutGap: settings.cutGap), "a pacer")
        let gain: Double = settings.gain(increaseContrast: false)
        let wishes: [TickState<BloomPictureContent>] = [wish(item.first, gain: gain), wish(item.second, gain: gain)]
        var made: [Safety.Made] = []
        var hosts: [RenderHost] = []
        for shot in item.drawn {
            let one: Safety.Made = try Lit.finalScene(shot, look: look)
            one.drawing.setReduceMotion(reduceMotion)
            made.append(one)
            hosts.append(try RenderHost(scene: one.scene))
        }
        var level: Int = 0
        var regions: [[Double]] = []
        var steps: [Int] = []
        var cuts: [Int] = []
        for frame in 0..<frames {
            let picture: TickPicture<BloomPictureContent> = pacer.picture(at: frame, wanted: wishes[frame % 2],
                                                                          stepLength: length)
            switch picture {
            case .hold: break
            case .cut(let state):
                cuts.append(frame)
                level = try #require(item.drawn.firstIndex { $0.level.id == state.content.levelID },
                                     "\(label): a level")
            case .step(_, _, let part, _): if part == 0 { steps.append(frame) }
            }
            made[level].drawing.show(picture)
            made[level].drawing.setBeat(frame)
            let image: StillImage = try Lit.frame(hosts[level], size: Safety.size, time: Double(frame) / 60)
            regions.append(Safety.regions(image))
            if let shown = pacer.shown, !pacer.isStepping {
                #expect(made[level].drawing.drawnPresent == BloomPresent(tick: shown.tick),
                        "\(label) frame \(frame): the drawn tick")
                #expect(made[level].drawing.drawnSnapshot.gusts == shown.content.gusts,
                        "\(label) frame \(frame): the drawn loop")
            }
        }
        for (one, host) in zip(made, hosts) { Safety.close(one, host, label) }

        if item.isStep && !reduceMotion {
            #expect(length >= 16, "\(label): a step is played")
            #expect(cuts == [0], "\(label): only the first picture is a cut")
            #expect(steps == changeFrames(length: length, wait: turnRest), "\(label): the steps \(steps)")
        } else {
            #expect(steps.isEmpty, "\(label): no step")
            #expect(cuts == [0] + changeFrames(length: 0, wait: cutGap), "\(label): the cuts \(cuts)")
        }
        let perSide: Int = Safety.size / Safety.regionSize
        #expect(regions.count == frames && regions.allSatisfy { $0.count == perSide * perSide },
                "\(label): the regions")
        let reading: Safety.FlashReading = Safety.flashes(regions)
        let change: String = String(format: "%.4f", reading.change)
        print("PROBE pacing-flash \(item.name) \(mode) \(reading.most) change \(change) "
              + "length=\(length) steps=\(steps.count) cuts=\(cuts.count)")
        #expect(reading.change > 0, "\(label): the two states draw different pictures")
        #expect(reading.most <= Safety.flashLimit, "\(label): \(reading.most) flashes in one 60-frame window")
        return reading.change
    }

    /// Runs the five cases; returns the largest region change of them all.
    static func runAll(reduceMotion: Bool) throws -> Double {
        let list: [FlashCase] = try cases()
        #expect(list.map { $0.isStep } == [true, true, true, false, false],
                "three scrubs, an edit and a change of level")
        var largest: Double = 0
        for item in list { largest = max(largest, try run(item, reduceMotion: reduceMotion)) }
        print("PROBE pacing-flash-largest \(reduceMotion ? "reduce-motion" : "motion") "
              + String(format: "%.4f", largest))
        return largest
    }

    // MARK: - T-R03G2106-037

    @Test func fiveCasesStayCalm() throws {
        let largest: Double = try Self.runAll(reduceMotion: false)
        #expect(largest >= Self.leastChange, "the largest region change of the five cases: \(largest)")
    }

    @Test func fiveCasesStayCalmUnderReduceMotion() throws {
        let largest: Double = try Self.runAll(reduceMotion: true)
        #expect(largest > 0, "the cuts change the picture")
    }
}
#endif
