// CyclicProfileTests — feature R03-G09-01 T-R03G0901-003 (contract
// specs/r03-g09-01-domain-rules-normalized-action-cont/contracts/polar-waveglass-core.md; research W1; analyze A2, A3).
// The shared cyclic profile against exact values and plain reference loops: the 24-step scale-16 table pinned entry by
// entry; other tables bounded against a Double cosine (Foundation cos) and matched to its round-half-even away from
// ties; crests against a plain loop over every length-6 profile of values 0 … 2 and 500 length-24 profiles from a fixed
// linear congruential sequence (seed 1); sweeps including the wrap segment; meets against a plain set test on every
// pair of ranges within 0 … 6. Explicit types and plain loops (CI type-check rule); short and fast.
import Foundation
import Testing
@testable import VisualCoreMath

@Suite struct CyclicProfileTests {
    /// The phase round-half-up(m · 65,536 / steps), as the table takes it.
    private static func phase(_ m: Int, steps: Int) -> Int {
        (2 * m * 65_536 + steps) / (2 * steps)
    }

    /// Reference crests: indices whose value exceeds both neighbours, taken with a modulo.
    private static func referenceCrests(_ values: [Int]) -> [Int] {
        let n: Int = values.count
        if n < 3 { return [] }
        var result: [Int] = []
        for i in 0..<n {
            let left: Int = values[(i + n - 1) % n]
            let right: Int = values[(i + 1) % n]
            if values[i] > left && values[i] > right { result.append(i) }
        }
        return result
    }

    @Test func spokeTableIsPinned() {
        let expected: [Int] = [
            16, 15, 14, 11, 8, 4, 0, -4, -8, -11, -14, -15, -16, -15, -14, -11, -8, -4, 0, 4, 8, 11, 14, 15,
        ]
        #expect(CyclicProfile.cosineTable(steps: 24, scale: 16) == expected)
    }

    @Test func tablesStayWithinTheBoundOfTheTrueCosine() throws {
        let stepsList: [Int] = [4, 8, 12, 36, 72]
        let scales: [Int] = [1, 16, 1_000]
        for steps in stepsList {
            for scale in scales {
                let table: [Int] = try #require(CyclicProfile.cosineTable(steps: steps, scale: scale))
                #expect(table.count == steps)
                #expect(table[0] == scale)
                let bound: Double = 0.5 + Double(scale) * pow(2.0, -26.0) + 1e-9
                for m in 0..<steps {
                    let angle: Double = 2.0 * Double.pi * Double(Self.phase(m, steps: steps)) / 65_536.0
                    let exact: Double = Double(scale) * cos(angle)
                    let entry: Int = table[m]
                    #expect(abs(Double(entry) - exact) <= bound, "steps \(steps) scale \(scale) m \(m)")
                    #expect(abs(entry) <= scale)
                    let fraction: Double = exact - exact.rounded(.down)
                    if abs(fraction - 0.5) >= 1e-3 {
                        let rounded: Int = Int(exact.rounded(.toNearestOrEven))
                        #expect(entry == rounded, "steps \(steps) scale \(scale) m \(m)")
                    }
                }
            }
        }
    }

    @Test func tableEdgesAndRefusals() {
        #expect(CyclicProfile.cosineTable(steps: 1, scale: 5) == [5])
        #expect(CyclicProfile.cosineTable(steps: 2, scale: 3) == [3, -3])
        let widest: [Int]? = CyclicProfile.cosineTable(steps: 65_536, scale: 1 << 20)
        #expect(widest?.count == 65_536)
        #expect(widest?[0] == 1 << 20)
        #expect(widest?[32_768] == -(1 << 20))
        #expect(CyclicProfile.cosineTable(steps: 0, scale: 16) == nil)
        #expect(CyclicProfile.cosineTable(steps: 65_537, scale: 16) == nil)
        #expect(CyclicProfile.cosineTable(steps: 24, scale: 0) == nil)
        #expect(CyclicProfile.cosineTable(steps: 24, scale: (1 << 20) + 1) == nil)
    }

    @Test func crestsMatchAPlainLoopOnEverySmallProfile() {
        var values: [Int] = Array(repeating: 0, count: 6)
        for code in 0..<729 {
            var rest: Int = code
            for i in 0..<6 {
                values[i] = rest % 3
                rest /= 3
            }
            #expect(CyclicProfile.crests(values) == Self.referenceCrests(values), "\(values)")
        }
    }

    @Test func crestsMatchAPlainLoopOnSeededProfiles() {
        var state: UInt64 = 1
        var values: [Int] = Array(repeating: 0, count: 24)
        for _ in 0..<500 {
            for i in 0..<24 {
                state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                values[i] = Int((state >> 33) % 5)
            }
            #expect(CyclicProfile.crests(values) == Self.referenceCrests(values), "\(values)")
        }
    }

    @Test func crestsExactCases() {
        #expect(CyclicProfile.crests([1, 2, 2, 1]) == [])
        #expect(CyclicProfile.crests([3, 3, 3]) == [])
        #expect(CyclicProfile.crests([3, 1, 2]) == [0])
        #expect(CyclicProfile.crests([1, 2, 5]) == [2])
        #expect(CyclicProfile.crests([0, 1, 0, 1]) == [1, 3])
        #expect(CyclicProfile.crests([]) == [])
        #expect(CyclicProfile.crests([5]) == [])
        #expect(CyclicProfile.crests([1, 2]) == [])
    }

    @Test func sweepSpansBothEndsIncludingTheWrap() {
        let values: [Int] = [3, 7, 1, 4]
        #expect(CyclicProfile.sweep(values, segment: 0) == 3...7)
        #expect(CyclicProfile.sweep(values, segment: 1) == 1...7)
        #expect(CyclicProfile.sweep(values, segment: 2) == 1...4)
        #expect(CyclicProfile.sweep(values, segment: 3) == 3...4)
        #expect(CyclicProfile.sweep([5], segment: 0) == 5...5)
        #expect(CyclicProfile.sweep([], segment: 0) == nil)
        #expect(CyclicProfile.sweep(values, segment: -1) == nil)
        #expect(CyclicProfile.sweep(values, segment: 4) == nil)
    }

    @Test func meetsMatchesAPlainSetTest() {
        var ranges: [ClosedRange<Int>] = []
        for low in 0...6 {
            for high in low...6 { ranges.append(low...high) }
        }
        for a in ranges {
            for b in ranges {
                let shared: Bool = !Set(a).isDisjoint(with: Set(b))
                #expect(CyclicProfile.meets(a, b) == shared, "\(a) \(b)")
            }
        }
    }
}
