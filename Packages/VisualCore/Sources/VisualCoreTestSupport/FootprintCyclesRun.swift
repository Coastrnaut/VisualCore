// FootprintCyclesRun.swift — feature R03-G03-09 T-R03G0309-004 (agent B) (FR-R03G0309-012; research D9): the cycle
// loop of the games' memory tests (body per cycle, footprint read, `PROBE memory` line, readings, isolated guard and
// drifts), lifted from Ripple Clockwork's and Harmonic Helix's memory tests. An addition to `FootprintCycles`; its
// existing members are unchanged. Test-only (rule R5). Messages are byte-equal to the games'. The footprint is read
// through the caller's closure (`ProcessMemory.footprint()` lives in VisualCoreRendering); no clock, no sleep.
import Foundation

extension FootprintCycles {
    /// The note when the footprint cannot be read after cycle `cycle`: "cycle <n>: ProcessMemory.footprint() gave no
    /// reading (task_info refused); readings so far: <describe(readings)>". Cost: O(n) in the reading count.
    public static func unreadable(cycle: Int, readings: [Int]) -> String {
        "cycle \(cycle): ProcessMemory.footprint() gave no reading (task_info refused); "
            + "readings so far: \(describe(readings))"
    }

    /// Runs cycles 1 … `cycles`: `body(cycle)` (its messages are kept in order), then `footprint()`, printing
    /// `PROBE memory cycle=<n> footprint=<bytes>`. A nil reading appends `unreadable(cycle:readings:)` and stops
    /// (no drift check, as the games return there). After every cycle, and only when `isolated`, the
    /// `drifts(readings, bound:)` notes follow. Returns the messages to record and the readings (for the caller's
    /// summary line). Runs on the caller's actor (`isolation`), so a `@MainActor` body needs no hop. Rethrows the
    /// body's error. Cost: `cycles` bodies plus O(cycles²) text.
    public static func run(cycles: Int, bound: Int, isolated: Bool,
                           isolation: isolated (any Actor)? = #isolation,
                           footprint: () -> Int?,
                           body: (Int) async throws -> [String]) async rethrows
        -> (messages: [String], readings: [Int]) {
        var messages: [String] = []
        var readings: [Int] = []
        guard cycles >= 1 else { return (messages, readings) }
        for cycle in 1...cycles {
            messages.append(contentsOf: try await body(cycle))
            guard let reading: Int = footprint() else {
                messages.append(unreadable(cycle: cycle, readings: readings))
                return (messages, readings)
            }
            print("PROBE memory cycle=\(cycle) footprint=\(reading)")
            readings.append(reading)
        }
        if isolated {
            messages.append(contentsOf: drifts(readings, bound: bound))
        }
        return (messages, readings)
    }
}
