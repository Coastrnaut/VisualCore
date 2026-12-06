// FootprintCyclesRecordMessagesTests — feature R03-G06-09 T-R03G0609-003 (agent G) (research D9, lift N1):
// `FootprintCycles.recordMessages` returns exactly `recordRun(…).messages` with the isolated key
// `FootprintCycles.isolatedKey(game: name)`, for both early-stop choices, on a fixed footprint sequence and a given
// environment, and logs the same lines. No clock, no random source.
import Foundation
import Testing
import VisualCoreTestSupport

/// A fixed footprint sequence read one value per call; `nil` past its end (an unreadable footprint).
private final class FootprintSequence {
    /// The readings handed out in order.
    let readings: [Int?]
    /// The next reading's index.
    var index: Int = 0

    /// A sequence over `readings`.
    init(_ readings: [Int?]) {
        self.readings = readings
    }

    /// The next reading, `nil` once the readings are used up.
    func next() -> Int? {
        defer { index += 1 }
        return index < readings.count ? readings[index] : nil
    }
}

/// The body every case uses: one message per cycle.
private func cycleBody(_ cycle: Int) async -> [String] {
    ["cycle \(cycle) body"]
}

/// The messages and logged lines of `recordMessages` for `name` over `readings`.
private func viaRecordMessages(name: String, cycles: Int, bound: Int, earlyStop: FootprintCycles.EarlyStop,
                               environment: [String: String], readings: [Int?]) async -> ([String], [String]) {
    var lines: [String] = []
    let sequence: FootprintSequence = FootprintSequence(readings)
    let messages: [String] = await FootprintCycles.recordMessages(
        name: name, cycles: cycles, bound: bound, earlyStop: earlyStop, environment: environment,
        log: { lines.append($0) }, footprint: { sequence.next() }, body: cycleBody)
    return (messages, lines)
}

/// The messages and logged lines of `recordRun` with the key `isolatedKey(game: name)` for `name` over `readings`.
private func viaRecordRun(name: String, cycles: Int, bound: Int, earlyStop: FootprintCycles.EarlyStop,
                          environment: [String: String], readings: [Int?]) async -> ([String], [String]) {
    var lines: [String] = []
    let sequence: FootprintSequence = FootprintSequence(readings)
    let run: (messages: [String], readings: [Int]) = await FootprintCycles.recordRun(
        cycles: cycles, bound: bound, isolatedKey: FootprintCycles.isolatedKey(game: name), name: name,
        earlyStop: earlyStop, environment: environment, log: { lines.append($0) }, footprint: { sequence.next() },
        body: cycleBody)
    return (run.messages, lines)
}

@Suite struct FootprintCyclesRecordMessagesTests {
    /// One megabyte.
    static let megabyte: Int = 1_048_576
    /// A full, drifting run: three readings, the second far above the bound.
    static let drifting: [Int?] = [megabyte, 100 * megabyte, megabyte]
    /// An early stop: the second reading is unreadable.
    static let stopping: [Int?] = [megabyte, nil, megabyte]

    @Test func equalsRecordRunForBothEarlyStops() async {
        let name: String = "gradient-locksmith"
        let key: String = FootprintCycles.isolatedKey(game: name)
        let environments: [[String: String]] = [[:], [key: "1"]]
        let sequences: [[Int?]] = [Self.drifting, Self.stopping]
        let stops: [FootprintCycles.EarlyStop] = [.recordAndReturn, .summarize]
        for environment in environments {
            for readings in sequences {
                for earlyStop in stops {
                    let lifted: ([String], [String]) = await viaRecordMessages(
                        name: name, cycles: 3, bound: Self.megabyte, earlyStop: earlyStop,
                        environment: environment, readings: readings)
                    let frame: ([String], [String]) = await viaRecordRun(
                        name: name, cycles: 3, bound: Self.megabyte, earlyStop: earlyStop,
                        environment: environment, readings: readings)
                    #expect(lifted.0 == frame.0)
                    #expect(lifted.1 == frame.1)
                }
            }
        }
    }

    @Test func defaultEarlyStopIsRecordAndReturn() async {
        var lines: [String] = []
        let sequence: FootprintSequence = FootprintSequence(Self.stopping)
        let messages: [String] = await FootprintCycles.recordMessages(
            name: "harmonic-helix", cycles: 3, bound: Self.megabyte, environment: [:],
            log: { lines.append($0) }, footprint: { sequence.next() }, body: cycleBody)
        #expect(messages == ["cycle 1 body", "cycle 2 body",
                             FootprintCycles.unreadable(cycle: 2, readings: [Self.megabyte])])
        #expect(lines.isEmpty)
    }

    @Test func isolatedKeyIsDerivedFromTheName() async {
        let name: String = "gradient-locksmith"
        #expect(FootprintCycles.isolatedKey(game: name) == "GRADIENT_LOCKSMITH_MEMORY_ISOLATED")

        // The derived key isolates: the drift notes come back and no not-isolated line is logged.
        let isolated: ([String], [String]) = await viaRecordMessages(
            name: name, cycles: 3, bound: Self.megabyte, earlyStop: .recordAndReturn,
            environment: ["GRADIENT_LOCKSMITH_MEMORY_ISOLATED": "1"], readings: Self.drifting)
        let drifts: [String] = FootprintCycles.drifts([Self.megabyte, 100 * Self.megabyte, Self.megabyte],
                                                      bound: Self.megabyte)
        #expect(drifts.count == 1)
        #expect(isolated.0 == ["cycle 1 body", "cycle 2 body", "cycle 3 body"] + drifts)
        #expect(isolated.1 == ["gradient-locksmith memory: cycle 1: 1.00 MB, cycle 2: 100.00 MB, cycle 3: 1.00 MB"])

        // Any other key does not: nothing is returned and the not-isolated line names the game's script.
        let other: ([String], [String]) = await viaRecordMessages(
            name: name, cycles: 3, bound: Self.megabyte, earlyStop: .recordAndReturn,
            environment: ["GRADIENT_LOCKSMITH_ISOLATED": "1", "COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED": "1"],
            readings: Self.drifting)
        #expect(other.0.isEmpty)
        #expect(other.1.last == "gradient-locksmith memory: footprint bound not applied (not isolated; run "
                    + "scripts/gradient_locksmith_regression.py --only memory)")
    }
}
