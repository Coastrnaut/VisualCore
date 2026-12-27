// PhaseGardenLookProbeTests — feature R03-G21-05 T-R03G2105-005 (lead) (SC-R03G2105-003, SC-R03G2105-004;
// contracts/motion.md §Expected probe lines). A non-failing probe: it asserts nothing and prints six lines; a thrown
// error is printed as `PROBE error <text>`. The runs and walks are those of `BloomLookModel` (PhaseGardenLookTests),
// so probe and tests cannot disagree. Lines:
//   PROBE codes <scenes> <coded vertices on row 0> <mismatches on rows 0 … 3>
//   PROBE bead-band <ticks> <trails> <mismatches>                (`r03-g21-wide`)
//   PROBE births <raised petals over every tick of both sets> <mismatches>
//   PROBE petal-order <pairs> <mismatches>                       (3 … 12 petals, 720 eyes about the head)
//   PROBE reversible <frame pairs at the stored paces> <unequal>
//   PROBE blooms <blooms of the target runs> <corollas open too early>
//
// Explicit types, plain loops, no random source, no clock, no rendering.
import Foundation
import PhaseGardenCore
import Testing
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
@testable import PhaseGardenScene

/// The probe of the Phase Garden look (non-failing; see the file header).
@Suite("PhaseGardenLookProbeTests") struct PhaseGardenLookProbeTests {
    typealias Look = BloomLookModel
    typealias Tally = BloomLookTally
    typealias States = BloomStateUniforms

    /// Prints the six lines. Takes some seconds in a debug build: it compiles the shared scenes.
    @Test func probe() {
        do {
            let look: BloomLook = try BloomLookTable.standard.look(tier: 0)
            let codes: Tally = Look.walked.codes
            print("PROBE codes \(codes["scenes"] / 4) \(codes["row 0"]) \(codes.wrong)")
            try Self.printBeads()
            Self.printBirths(look)
            Self.printOrder()
            Self.printSteps(look)
        } catch {
            print("PROBE error \(error)")
        }
    }

    /// The bead line of the widest fixture on row 0.
    private static func printBeads() throws {
        let level: PhaseGardenLevel = try BloomSceneFixtures.wide()
        let truth: BloomSceneTruth = BloomSceneModel.truth(level, level.startGusts)
        let scene: BloomSceneSnapshot = try PhaseGardenSceneCompiler.compile(level, gusts: level.startGusts, tick: 0,
                                                                             tier: 0)
        var tally: Tally = Tally()
        Look.walkBeads(scene, level, truth, level.id, &tally)
        print("PROBE bead-band \(truth.ticks.count) \(tally["trails"]) \(tally.wrong)")
    }

    /// The births line: a raised petal is wrong when its birth is not the tick that raised it.
    private static func printBirths(_ look: BloomLook) {
        let runs: [BloomLookRun] = Look.runs
        let tally: Tally = Look.tally(runs.count) { (index: Int, tally: inout Tally) in
            let run: BloomLookRun = runs[index]
            for tick in run.records.indices {
                let states: States = Look.states(run, BloomPresent(tick: tick), look)
                for k in 0..<run.level.flowerCount {
                    for petal in 0..<run.truth.ticks[tick].phases[k] {
                        // Walk down from the shown tick: the petal stood raised since its birth, with no bloom between.
                        var birth: Int = tick
                        while birth > 0, !run.truth.ticks[birth].bloomed.contains(k),
                              run.truth.ticks[birth - 1].phases[k] > petal { birth -= 1 }
                        tally.add("raised")
                        tally.need(states.births[k][petal] == birth, run.label)
                    }
                }
            }
        }
        print("PROBE births \(tally["raised"]) \(tally.wrong)")
    }

    /// The order line: every pair of petals, the one drawn first is not nearer to the eye.
    private static func printOrder() {
        let tally: Tally = Look.tally(10) { (index: Int, tally: inout Tally) in
            let period: Int = index + 3
            let count: Int = 2 + index % 3
            let head: Vec3 = BloomSceneModel.spoke(index % count, of: count, radius: 1.60, y: 0.86)
            for q in 0..<720 {
                let turn: Double = Double.pi * Double(q) / 360
                let eye: Vec3 = Vec3(head.x + 6 * sin(turn), 0.86, head.z - 6 * cos(turn))
                let order: [Int] = BloomPartCodes.petalOrder(flower: index % count, of: count, period: period, eye: eye)
                var away: [Double] = []
                for petal in order {
                    let place: Vec3 = BloomSceneModel.spoke(petal, of: period, radius: 0.26, y: 0)
                    let x: Double = head.x + place.x - eye.x
                    let z: Double = head.z + place.z - eye.z
                    away.append((x * x + z * z).squareRoot())
                }
                for i in away.indices {
                    for j in away.indices where j > i {
                        tally.add("pairs")
                        tally.need(away[i] >= away[j] - 1e-9, "\(period)")
                    }
                }
            }
        }
        print("PROBE petal-order \(tally["pairs"]) \(tally.wrong)")
    }

    /// The step lines over the target runs at their stored paces.
    private static func printSteps(_ look: BloomLook) {
        let runs: [BloomLookRun] = Look.targets
        let tally: Tally = Look.tally(runs.count) { (index: Int, tally: inout Tally) in
            let run: BloomLookRun = runs[index]
            let length: Int = look.stepLength(variety: BloomVariety(entry: run.entry))
            for a in run.records.indices.dropLast() {
                let blooming: [Int] = run.truth.ticks[a + 1].bloomed
                let standing: [Int] = run.truth.ticks[a].bloomed
                tally.add("blooms", blooming.count)
                var early: Set<Int> = []
                for frame in 0...length {
                    guard let up = TickBlend(from: a, to: a + 1, frame: frame, length: length),
                          let down = TickBlend(from: a + 1, to: a, frame: length - frame, length: length) else {
                        tally.add("unequal")
                        continue
                    }
                    let present: BloomPresent = BloomPresent(blend: up)
                    let states: States = Look.states(run, present, look)
                    tally.add("pairs")
                    if states != Look.states(run, BloomPresent(blend: down), look) { tally.add("unequal") }
                    guard present.tick == a, present.share <= look.bloomHold else { continue }
                    for k in blooming where !standing.contains(k) && states.corollas[k] > 0 { early.insert(k) }
                }
                tally.add("early", early.count)
            }
        }
        print("PROBE reversible \(tally["pairs"]) \(tally["unequal"])")
        print("PROBE blooms \(tally["blooms"]) \(tally["early"])")
    }
}
