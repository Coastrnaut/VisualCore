// FootprintCycles.swift — feature R03-G02-09 T-R03G0209-004 (agent B): the memory-cycle readings of a game's
// regression tests, lifted from Harmonic Helix's HarmonicHelixMemoryTests (R03-G01-09) so every round-three game
// shares them. Test-only (rule R5). Texts are byte-equal to Helix's. Pure: the readings are passed in (the caller
// reads `ProcessMemory.footprint()`); no clock, no random source.
import Foundation

/// The process footprint after each render cycle, described and checked against a drift bound.
public enum FootprintCycles {
    /// The readings in MB with two decimals: "cycle 1: 12.34 MB, cycle 2: …" (empty for no readings).
    /// Cost: O(n) in the reading count.
    public static func describe(_ readings: [Int]) -> String {
        var parts: [String] = []
        for (index, bytes) in readings.enumerated() {
            parts.append(String(format: "cycle %ld: %.2f MB", index + 1, Double(bytes) / 1_048_576))
        }
        return parts.joined(separator: ", ")
    }

    /// One note per cycle 2 … n whose reading is more than `bound` bytes (either way) from cycle 1: "cycle <n> is
    /// <drift> bytes from cycle 1 (bound <bound>): <describe(readings)>", in cycle order. Empty when every cycle is
    /// within the bound or there are fewer than two readings. Cost: O(n²) text in the worst case, n is small.
    public static func drifts(_ readings: [Int], bound: Int) -> [String] {
        guard let first: Int = readings.first, readings.count > 1 else { return [] }
        var notes: [String] = []
        for index in 1..<readings.count {
            let drift: Int = readings[index] - first
            if abs(drift) > bound {
                let note: String = "cycle \(index + 1) is \(drift) bytes from cycle 1 (bound \(bound)): "
                    + describe(readings)
                notes.append(note)
            }
        }
        return notes
    }
}
