// AuroraGeodeLookProbeTests — feature R03-G23-05 T-R03G2305-035 (agent C) (FR-R03G2305-005, 008; SC-R03G2305-003 …
// 005; quickstart §Expected probe lines). The host's measured lines in one short run. It asserts nothing: the same
// studies are checked by `AuroraGeodeReadabilityTests` and `AuroraGeodeStepTests`, whose helpers it uses, and the look
// digest is printed by `AuroraGeodeLookPinTests`.
//
// No random source, no clock, no rendering.
import AuroraGeodeCore
import Foundation
import Testing
@testable import AuroraGeodeScene

/// The probe lines of the look on the host (see the file header).
@Suite struct AuroraGeodeLookProbeTests {
    typealias Study = AuroraGeodeStepStudy

    /// Prints `contrast-least` per state and tier, `codes` over the 200 scenes on row 0, `curtain-order` over the
    /// 100 crystals, `reversible` over 311 edits of 20 … 27 frames and `red-share`. A scene that fails counts
    /// as a mismatch.
    @Test func probe() {
        for tier in 0...3 {
            for lit in [true, false] {
                let found: (value: Double, count: Int) = AuroraGeodeSight.least(lit: lit) { $0.calm[tier] }
                let ratio: String = String(format: "%.2f", found.value)
                print("PROBE contrast-least \(lit ? "matched" : "dark") \(tier) \(ratio) \(found.count)")
            }
        }
        let entries: [AuroraGeodeCurriculumEntry] = AuroraGeodeSceneFixtures.entries
        Self.report("codes", Study.each(entries.count) { (index: Int) -> [Int] in
            let level: AuroraGeodeLevel = entries[index].level
            var sum: [Int] = [0, 0]
            for setting in [level.startSetting, entries[index].target] {
                guard let scene = try? AuroraGeodeSceneCompiler.compile(level, setting: setting, tier: 0) else {
                    sum[1] += 1
                    continue
                }
                let one: (vertices: Int, wrong: Int, largest: Int) = Study.decode(level, setting, scene)
                sum = [sum[0] + one.vertices, sum[1] + one.wrong]
            }
            return sum
        })
        let walks: [AuroraGeodeStepStudy.Walk] = Study.walks
        Self.report("curtain-order", Study.each(walks.count) { (index: Int) -> [Int] in
            let one: (seen: Int, wrong: Int, lanes: Int) = Study.overlaps(walks[index].level)
            return [one.seen, one.wrong]
        })
        Self.report("reversible", Study.each(walks.count) { (index: Int) -> [Int] in
            let walk: AuroraGeodeStepStudy.Walk = walks[index]
            var sum: [Int] = [0, 0]
            for edit in walk.scenes.indices.dropFirst() {
                let older: AuroraGeodeSceneSnapshot = walk.scenes[edit - 1]
                let newer: AuroraGeodeSceneSnapshot = walk.scenes[edit]
                for length in 20...27 {
                    for frame in 0...length {
                        let forward: AuroraGeodeStateUniforms = Study.states(walk.level, older, newer, frame, length)
                        let back: AuroraGeodeStateUniforms = Study.states(walk.level, older, newer, length - frame,
                                                                          length, undo: true)
                        sum[0] += 1
                        if forward != back { sum[1] += 1 }
                    }
                }
            }
            return sum
        })
        let red: Double = (try? AuroraGeodeSight.largestRedShare()) ?? .nan
        print("PROBE red-share classes \(String(format: "%.2f", red))")
    }

    /// Prints `PROBE <name> <count> <mismatches>`, the sums of the rows' two columns.
    private static func report(_ name: String, _ rows: [[Int]]) {
        var count: Int = 0
        var wrong: Int = 0
        for row in rows {
            count += row[0]
            wrong += row[1]
        }
        print("PROBE \(name) \(count) \(wrong)")
    }
}
