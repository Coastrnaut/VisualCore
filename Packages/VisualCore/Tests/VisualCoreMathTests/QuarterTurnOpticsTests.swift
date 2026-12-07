// QuarterTurnOpticsTests — feature R03-G08-01 T-R03G0801-003 (FR-R03G0801-004, FR-R03G0801-006).
// The exact quarter-turn optics against plain integer formulas and an independent evaluation: Gaussian arithmetic
// and quarter-turn rotation on the grid −8 … 8; the doubled coupler (identity · 2 at phase 0, swap · 2 at phase 2,
// unitarity for every phase and pair, composition p then q = 2 · (p + q)); propagation (rows sum to 4^layer, no
// coupler keeps the light in the source, two quarter turns recombine, every refusal) and, on 8 fixed crystals of
// 2 … 6 lanes and 1 … 8 layers, equality with a separate evaluation written here in symmetric/antisymmetric form
// (2a' = (a + b) + q(a − b), 2b' = (a + b) − q(a − b)) over fractions 2^layer. Literal tables computed outside Swift
// pin the recombination, the fixture packets and the crystals. Explicit types, plain loops, no random source.
import Testing
@testable import VisualCoreMath

@Suite struct QuarterTurnOpticsTests {
    // MARK: - Helpers

    /// The non-negative remainder of `value` modulo 4.
    private static func mod4(_ value: Int) -> Int {
        let remainder: Int = value % 4
        return remainder < 0 ? remainder + 4 : remainder
    }

    /// (re, im) rotated by `power` quarter turns with the plain rule (re, im) → (−im, re), applied power mod 4 times.
    private static func rotated(_ re: Int, _ im: Int, power: Int) -> (re: Int, im: Int) {
        var x: Int = re
        var y: Int = im
        var turns: Int = mod4(power)
        while turns > 0 {
            let oldX: Int = x
            x = -y
            y = oldX
            turns -= 1
        }
        return (re: x, im: y)
    }

    /// The couplers of a crystal written as text: layers separated by "|", couplers "lane:phase" separated by spaces;
    /// an empty layer is an empty segment.
    private static func crystal(_ text: String) -> [[Coupling]] {
        var layers: [[Coupling]] = []
        let segments: [Substring] = text.split(separator: "|", omittingEmptySubsequences: false)
        for segment in segments {
            var layer: [Coupling] = []
            for token in segment.split(separator: " ") {
                let parts: [Substring] = token.split(separator: ":")
                let lane: Int = Int(parts[0]) ?? -99
                let phase: Int = Int(parts[1]) ?? 0
                layer.append(Coupling(lane: lane, phase: phase))
            }
            layers.append(layer)
        }
        return layers
    }

    /// A numerator table written as text: rows separated by ";", entries by ",".
    private static func table(_ text: String) -> [[Int]] {
        var rows: [[Int]] = []
        for row in text.split(separator: ";") {
            var entries: [Int] = []
            for entry in row.split(separator: ",") {
                entries.append(Int(entry) ?? -1)
            }
            rows.append(entries)
        }
        return rows
    }

    /// The independent evaluation: amplitude numerators over 2^k kept as two flat arrays (real and imaginary), raw
    /// phases reduced here, each coupled pair advanced by 2a' = s + q·d and 2b' = s − q·d with s = a + b,
    /// d = a − b (the unitary formula with its division by 2 absorbed into the next power of two), every other lane
    /// doubled; returns the squared magnitudes over 4^k for k = 1 … layers. Raw (lane, phase) pairs come in as text.
    private static func referenceNumerators(lanes: Int, source: Int, text: String) -> [[Int]] {
        var re: [Int] = Array(repeating: 0, count: lanes)
        var im: [Int] = Array(repeating: 0, count: lanes)
        re[source] = 1
        var rows: [[Int]] = []
        let segments: [Substring] = text.split(separator: "|", omittingEmptySubsequences: false)
        for segment in segments {
            var nextRe: [Int] = []
            var nextIm: [Int] = []
            for lane in 0..<lanes {
                nextRe.append(2 * re[lane])
                nextIm.append(2 * im[lane])
            }
            for token in segment.split(separator: " ") {
                let parts: [Substring] = token.split(separator: ":")
                let lane: Int = Int(parts[0]) ?? 0
                let phase: Int = Int(parts[1]) ?? 0
                let sRe: Int = re[lane] + re[lane + 1]
                let sIm: Int = im[lane] + im[lane + 1]
                let dRe: Int = re[lane] - re[lane + 1]
                let dIm: Int = im[lane] - im[lane + 1]
                let qd: (re: Int, im: Int) = rotated(dRe, dIm, power: phase)
                nextRe[lane] = sRe + qd.re
                nextIm[lane] = sIm + qd.im
                nextRe[lane + 1] = sRe - qd.re
                nextIm[lane + 1] = sIm - qd.im
            }
            re = nextRe
            im = nextIm
            var row: [Int] = []
            for lane in 0..<lanes {
                row.append(re[lane] * re[lane] + im[lane] * im[lane])
            }
            rows.append(row)
        }
        return rows
    }

    /// One fixed crystal: lane count, source, coupler text and the numerator table pinned outside Swift (in pieces
    /// of whole rows, joined with ";").
    private struct FixedCrystal {
        let lanes: Int
        let source: Int
        let text: String
        let pinned: [String]
    }

    /// The 8 fixed crystals: 2 … 6 lanes and 1 … 8 layers, an empty layer, raw phases −3, −1 and 5. The pinned tables
    /// were computed by a separate Python model with exact fractions over 2^k (not by this file's helper).
    private static let crystals: [FixedCrystal] = [
        FixedCrystal(lanes: 2, source: 0, text: "0:1", pinned: ["2,2"]),
        FixedCrystal(lanes: 2, source: 1, text: "0:3|0:2|0:1", pinned: ["2,2;8,8;64,0"]),
        FixedCrystal(lanes: 3, source: 2, text: "1:1|0:3", pinned: ["0,2,2;4,4,8"]),
        FixedCrystal(lanes: 3, source: 0, text: "0:1|1:3|0:2|1:1", pinned: ["2,2,0;8,4,4;16,32,16;64,32,160"]),
        FixedCrystal(lanes: 4, source: 1, text: "0:1 2:3|1:1|0:2 2:1||1:3",
                     pinned: ["2,2,0,0;8,4,4,0;16,32,8,8;64,128,32,32;256,64,576,128"]),
        FixedCrystal(lanes: 5, source: 2, text: "1:1 3:3|0:1 2:1|1:3 3:2|2:1|0:0 3:1|1:2",
                     pinned: ["0,2,2,0,0;4,4,4,4,0;16,0,32,0,16;64,0,64,64,64;256,0,256,256,256",
                              "1024,1024,0,1024,1024"]),
        FixedCrystal(lanes: 6, source: 3, text: "0:1 2:1 4:1|1:3 3:3|0:2 2:1 4:3|1:1 3:2|0:3 4:1|2:1|1:1 3:3",
                     pinned: ["0,0,2,2,0,0;0,4,4,4,4,0;16,0,32,0,8,8;64,64,64,32,0,32;512,0,256,128,64,64",
                              "2048,0,1280,256,256,256;8192,2560,2560,0,2048,1024"]),
        FixedCrystal(lanes: 6, source: 0,
                     text: "2:1|1:1 3:1|0:-1 2:3 4:5|1:2 3:1|0:3 2:1 4:2|1:1 3:3|0:1 2:2 4:1|1:3 3:-3",
                     pinned: ["4,0,0,0,0,0;16,0,0,0,0,0;32,32,0,0,0,0;128,0,128,0,0,0;256,256,256,256,0,0",
                              "1024,2048,0,512,512,0;10240,2048,2048,0,1024,1024;40960,8192,8192,2048,2048,4096"])
    ]

    // MARK: - GaussianInt

    @Test func arithmeticMatchesIntegerFormulas() {
        var mismatches: Int = 0
        var checked: Int = 0
        for aRe in -8...8 {
            for aIm in -8...8 {
                let a: GaussianInt = GaussianInt(aRe, aIm)
                if a.normSquared != aRe * aRe + aIm * aIm { mismatches += 1 }
                for bRe in -8...8 {
                    for bIm in -8...8 {
                        let b: GaussianInt = GaussianInt(bRe, bIm)
                        checked += 1
                        if a + b != GaussianInt(aRe + bRe, aIm + bIm) { mismatches += 1 }
                        if a - b != GaussianInt(aRe - bRe, aIm - bIm) { mismatches += 1 }
                        if a * b != GaussianInt(aRe * bRe - aIm * bIm, aRe * bIm + aIm * bRe) { mismatches += 1 }
                    }
                }
            }
        }
        #expect(checked == 83_521)
        #expect(mismatches == 0)
    }

    @Test func identitiesAndParts() {
        #expect(GaussianInt.zero == GaussianInt(0, 0))
        #expect(GaussianInt.one == GaussianInt(1, 0))
        let value: GaussianInt = GaussianInt(3, -7)
        #expect(value.re == 3 && value.im == -7)
        #expect(value + GaussianInt.zero == value)
        #expect(value * GaussianInt.one == value)
        #expect(value * GaussianInt.zero == GaussianInt.zero)
        #expect(GaussianInt(3, 4).normSquared == 25)
    }

    @Test func timesIMatchesQuarterTurnRule() {
        let i: GaussianInt = GaussianInt(0, 1)
        var mismatches: Int = 0
        for re in -8...8 {
            for im in -8...8 {
                let value: GaussianInt = GaussianInt(re, im)
                for power in -5...8 {
                    let expected: (re: Int, im: Int) = Self.rotated(re, im, power: power)
                    let actual: GaussianInt = value.timesI(power: power)
                    if actual != GaussianInt(expected.re, expected.im) { mismatches += 1 }
                    var product: GaussianInt = value
                    for _ in 0..<Self.mod4(power) { product = product * i }
                    if actual != product { mismatches += 1 }
                    if actual.normSquared != value.normSquared { mismatches += 1 }
                }
            }
        }
        #expect(mismatches == 0)
        #expect(GaussianInt(2, 5).timesI(power: -1) == GaussianInt(5, -2))
        #expect(GaussianInt(2, 5).timesI(power: 1) == GaussianInt(-5, 2))
        #expect(GaussianInt(2, 5).timesI(power: -6) == GaussianInt(-2, -5))
    }

    // MARK: - Coupling

    @Test func couplingReducesPhaseModFour() {
        for phase in -9...9 {
            let coupling: Coupling = Coupling(lane: 2, phase: phase)
            #expect(coupling.phase == Self.mod4(phase), "phase \(phase)")
            #expect(coupling.phase >= 0 && coupling.phase <= 3)
            #expect(coupling.lane == 2)
        }
        #expect(Coupling(lane: 0, phase: -1) == Coupling(lane: 0, phase: 3))
        #expect(Coupling(lane: 0, phase: 5) == Coupling(lane: 0, phase: 1))
    }

    // MARK: - couple

    @Test func coupleIsTwiceIdentityAtZeroAndTwiceSwapAtTwo() {
        var mismatches: Int = 0
        for aRe in -4...4 {
            for aIm in -4...4 {
                for bRe in -4...4 {
                    for bIm in -4...4 {
                        let a: GaussianInt = GaussianInt(aRe, aIm)
                        let b: GaussianInt = GaussianInt(bRe, bIm)
                        let twiceA: GaussianInt = GaussianInt(2 * aRe, 2 * aIm)
                        let twiceB: GaussianInt = GaussianInt(2 * bRe, 2 * bIm)
                        let zero: (GaussianInt, GaussianInt) = QuarterTurnOptics.couple(a, b, phase: 0)
                        let two: (GaussianInt, GaussianInt) = QuarterTurnOptics.couple(a, b, phase: 2)
                        if zero.0 != twiceA || zero.1 != twiceB { mismatches += 1 }
                        if two.0 != twiceB || two.1 != twiceA { mismatches += 1 }
                    }
                }
            }
        }
        #expect(mismatches == 0)
        let quarter: (GaussianInt, GaussianInt) = QuarterTurnOptics.couple(GaussianInt.one, GaussianInt.zero, phase: 1)
        #expect(quarter.0 == GaussianInt(1, 1))
        #expect(quarter.1 == GaussianInt(1, -1))
    }

    @Test func coupleIsUnitaryOnTheGrid() {
        var mismatches: Int = 0
        for aRe in -8...8 {
            for aIm in -8...8 {
                let a: GaussianInt = GaussianInt(aRe, aIm)
                for bRe in -8...8 {
                    for bIm in -8...8 {
                        let b: GaussianInt = GaussianInt(bRe, bIm)
                        let input: Int = 4 * (a.normSquared + b.normSquared)
                        for phase in 0...3 {
                            let out: (GaussianInt, GaussianInt) = QuarterTurnOptics.couple(a, b, phase: phase)
                            if out.0.normSquared + out.1.normSquared != input { mismatches += 1 }
                        }
                    }
                }
            }
        }
        #expect(mismatches == 0)
    }

    @Test func couplePhaseIsTakenModFour() {
        var mismatches: Int = 0
        let a: GaussianInt = GaussianInt(3, -2)
        let b: GaussianInt = GaussianInt(-1, 5)
        for phase in -9...9 {
            let raw: (GaussianInt, GaussianInt) = QuarterTurnOptics.couple(a, b, phase: phase)
            let reduced: (GaussianInt, GaussianInt) = QuarterTurnOptics.couple(a, b, phase: Self.mod4(phase))
            if raw.0 != reduced.0 || raw.1 != reduced.1 { mismatches += 1 }
        }
        #expect(mismatches == 0)
    }

    @Test func twoCouplingsComposeToOneOfTheSummedPhase() {
        var mismatches: Int = 0
        var pairs: Int = 0
        for p in 0...3 {
            for q in 0...3 {
                pairs += 1
                for aRe in -3...3 {
                    for aIm in -3...3 {
                        for bRe in -3...3 {
                            for bIm in -3...3 {
                                let a: GaussianInt = GaussianInt(aRe, aIm)
                                let b: GaussianInt = GaussianInt(bRe, bIm)
                                let first: (GaussianInt, GaussianInt) = QuarterTurnOptics.couple(a, b, phase: p)
                                let both: (GaussianInt, GaussianInt) =
                                    QuarterTurnOptics.couple(first.0, first.1, phase: q)
                                let once: (GaussianInt, GaussianInt) = QuarterTurnOptics.couple(a, b, phase: p + q)
                                let twice0: GaussianInt = GaussianInt(2 * once.0.re, 2 * once.0.im)
                                let twice1: GaussianInt = GaussianInt(2 * once.1.re, 2 * once.1.im)
                                if both.0 != twice0 || both.1 != twice1 { mismatches += 1 }
                            }
                        }
                    }
                }
            }
        }
        #expect(pairs == 16)
        #expect(mismatches == 0)
    }

    // MARK: - propagate

    @Test func noCouplerKeepsTheLightInTheSource() throws {
        for lanes in 1...6 {
            for source in 0..<lanes {
                for depth in 0...8 {
                    let layers: [[Coupling]] = Array(repeating: [], count: depth)
                    let readout: OpticsReadout = try #require(
                        QuarterTurnOptics.propagate(lanes: lanes, source: source, layers: layers))
                    #expect(readout.lanes == lanes)
                    #expect(readout.layers == depth)
                    #expect(readout.numerators.count == depth)
                    for layer in 1...max(depth, 1) where layer <= depth {
                        for lane in 0..<lanes {
                            let expected: Int = lane == source ? readout.denominator(layer: layer) : 0
                            #expect(readout.numerator(layer: layer, lane: lane) == expected)
                        }
                        #expect(readout.isFull(layer: layer, lane: source))
                    }
                }
            }
        }
    }

    @Test func twoQuarterTurnsRecombine() throws {
        let layers: [[Coupling]] = [[Coupling(lane: 0, phase: 1)], [Coupling(lane: 0, phase: 1)]]
        let readout: OpticsReadout = try #require(QuarterTurnOptics.propagate(lanes: 2, source: 0, layers: layers))
        #expect(readout.numerators == [[2, 2], [0, 16]])
        #expect(readout.denominator(layer: 1) == 4)
        #expect(readout.denominator(layer: 2) == 16)
        #expect(!readout.isDark(layer: 1, lane: 0) && !readout.isFull(layer: 1, lane: 0))
        #expect(readout.isDark(layer: 2, lane: 0))
        #expect(readout.isFull(layer: 2, lane: 1))
    }

    @Test func pinnedFixtureTables() throws {
        // Fixture r03-g08-fx-small, packet A (source 0, harmonic 1): seen phases harmonic · arm + phase mod 4.
        // At start c0 = 1·2 + 3 = 1, c1 = 1·1 + 2 = 3, c2 = 1·3 + 3 = 2; the bead (3, 2) is at 16/64.
        let start: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: 3, source: 0, layers: Self.crystal("0:1|1:3|0:2")))
        #expect(start.numerators == Self.table("2,2,0;8,4,4;16,32,16"))
        #expect(start.numerator(layer: 3, lane: 2) == 16)
        #expect(start.denominator(layer: 3) == 64)
        // After phase(c0, +1): c0 seen = 1·2 + 0 = 2; the bead is at 32/64 (counterexample 2).
        let stepped: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: 3, source: 0, layers: Self.crystal("0:2|1:3|0:2")))
        #expect(stepped.numerators == Self.table("0,4,0;0,8,8;32,0,32"))
        // The solution phases (0, 1, 3) with harmonics (1, 1): every seen phase is 2. A fills (3, 2), B fills (3, 0),
        // both leave the trap (2, 0) dark.
        let solvedA: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: 3, source: 0, layers: Self.crystal("0:2|1:2|0:2")))
        #expect(solvedA.numerators == Self.table("0,4,0;0,0,16;0,0,64"))
        #expect(solvedA.isFull(layer: 3, lane: 2) && solvedA.isDark(layer: 2, lane: 0))
        let solvedB: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: 3, source: 2, layers: Self.crystal("0:2|1:2|0:2")))
        #expect(solvedB.numerators == Self.table("0,0,4;0,16,0;64,0,0"))
        #expect(solvedB.isFull(layer: 3, lane: 0) && solvedB.isDark(layer: 2, lane: 0))
        // Counterexample 3's solution phases (2, 0): swap then identity, whole in lane 1, trap (1, 0) dark.
        let recombineSolved: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: 2, source: 0, layers: Self.crystal("0:2|0:0")))
        #expect(recombineSolved.numerators == Self.table("0,4;0,16"))
        // Two further small crystals.
        let four: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: 4, source: 0, layers: Self.crystal("0:1|1:1|0:3 2:1")))
        #expect(four.numerators == Self.table("2,2,0,0;8,4,4,0;40,8,8,8"))
        let five: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: 5, source: 2, layers: Self.crystal("1:1 3:3|0:1 2:1|1:3 3:2|2:1")))
        #expect(five.numerators == Self.table("0,2,2,0,0;4,4,4,4,0;16,0,32,0,16;64,0,64,64,64"))
    }

    @Test func fixedCrystalsMatchTheIndependentEvaluation() throws {
        var laneCounts: Set<Int> = []
        var layerCounts: Set<Int> = []
        for (index, fixed) in Self.crystals.enumerated() {
            let layers: [[Coupling]] = Self.crystal(fixed.text)
            let readout: OpticsReadout = try #require(
                QuarterTurnOptics.propagate(lanes: fixed.lanes, source: fixed.source, layers: layers))
            let reference: [[Int]] = Self.referenceNumerators(lanes: fixed.lanes, source: fixed.source,
                                                              text: fixed.text)
            #expect(readout.numerators == reference, "crystal \(index)")
            #expect(readout.numerators == Self.table(fixed.pinned.joined(separator: ";")), "crystal \(index) pinned")
            #expect(readout.lanes == fixed.lanes)
            #expect(readout.layers == layers.count)
            for layer in 1...readout.layers {
                var sum: Int = 0
                for lane in 0..<fixed.lanes { sum += readout.numerator(layer: layer, lane: lane) }
                #expect(sum == readout.denominator(layer: layer), "crystal \(index) layer \(layer)")
            }
            let again: OpticsReadout? = QuarterTurnOptics.propagate(lanes: fixed.lanes, source: fixed.source,
                                                                    layers: layers)
            #expect(again == readout, "crystal \(index) deterministic")
            laneCounts.insert(fixed.lanes)
            layerCounts.insert(layers.count)
        }
        #expect(Self.crystals.count == 8)
        #expect(laneCounts == Set(2...6))
        #expect(layerCounts.contains(1) && layerCounts.contains(8))
    }

    @Test func largestCrystalConservesLight() throws {
        var layers: [[Coupling]] = []
        for layer in 0..<QuarterTurnOptics.maxLayers {
            var couplings: [Coupling] = []
            var lane: Int = layer % 2
            while lane + 1 < QuarterTurnOptics.maxLanes {
                couplings.append(Coupling(lane: lane, phase: lane + layer))
                lane += 2
            }
            layers.append(couplings)
        }
        let readout: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: QuarterTurnOptics.maxLanes, source: 31, layers: layers))
        for layer in 1...QuarterTurnOptics.maxLayers {
            var sum: Int = 0
            for value in readout.numerators[layer - 1] { sum += value }
            #expect(sum == readout.denominator(layer: layer), "layer \(layer)")
        }
        #expect(readout.denominator(layer: QuarterTurnOptics.maxLayers) == 1 << 32)
    }

    @Test func refusals() {
        let one: [[Coupling]] = [[Coupling(lane: 0, phase: 1)]]
        #expect(QuarterTurnOptics.propagate(lanes: 0, source: 0, layers: []) == nil)
        #expect(QuarterTurnOptics.propagate(lanes: QuarterTurnOptics.maxLanes + 1, source: 0, layers: []) == nil)
        #expect(QuarterTurnOptics.propagate(lanes: QuarterTurnOptics.maxLanes, source: 0, layers: []) != nil)
        let tooDeep: [[Coupling]] = Array(repeating: [], count: QuarterTurnOptics.maxLayers + 1)
        #expect(QuarterTurnOptics.propagate(lanes: 2, source: 0, layers: tooDeep) == nil)
        let deepest: [[Coupling]] = Array(repeating: [], count: QuarterTurnOptics.maxLayers)
        #expect(QuarterTurnOptics.propagate(lanes: 2, source: 0, layers: deepest) != nil)
        #expect(QuarterTurnOptics.propagate(lanes: 3, source: -1, layers: one) == nil)
        #expect(QuarterTurnOptics.propagate(lanes: 3, source: 3, layers: one) == nil)
        #expect(QuarterTurnOptics.propagate(lanes: 3, source: 2, layers: one) != nil)
        #expect(QuarterTurnOptics.propagate(lanes: 3, source: 0, layers: [[Coupling(lane: 2, phase: 0)]]) == nil)
        #expect(QuarterTurnOptics.propagate(lanes: 3, source: 0, layers: [[Coupling(lane: -1, phase: 0)]]) == nil)
        #expect(QuarterTurnOptics.propagate(lanes: 1, source: 0, layers: [[Coupling(lane: 0, phase: 0)]]) == nil)
        #expect(QuarterTurnOptics.propagate(lanes: 3, source: 0, layers: [[Coupling(lane: 1, phase: 0)]]) != nil)
        let sharing: [[Coupling]] = [[Coupling(lane: 0, phase: 1), Coupling(lane: 1, phase: 1)]]
        #expect(QuarterTurnOptics.propagate(lanes: 3, source: 0, layers: sharing) == nil)
        let repeated: [[Coupling]] = [[Coupling(lane: 1, phase: 1), Coupling(lane: 1, phase: 3)]]
        #expect(QuarterTurnOptics.propagate(lanes: 4, source: 0, layers: repeated) == nil)
        let disjoint: [[Coupling]] = [[Coupling(lane: 0, phase: 1), Coupling(lane: 2, phase: 1)]]
        #expect(QuarterTurnOptics.propagate(lanes: 4, source: 0, layers: disjoint) != nil)
        let laterLayer: [[Coupling]] = [[], [Coupling(lane: 0, phase: 1), Coupling(lane: 1, phase: 2)]]
        #expect(QuarterTurnOptics.propagate(lanes: 3, source: 0, layers: laterLayer) == nil)
    }

    @Test func readoutAccessorsNeverTrap() throws {
        let readout: OpticsReadout = try #require(
            QuarterTurnOptics.propagate(lanes: 2, source: 0, layers: [[Coupling(lane: 0, phase: 1)]]))
        #expect(readout.numerator(layer: 0, lane: 0) == 0)
        #expect(readout.numerator(layer: 2, lane: 0) == 0)
        #expect(readout.numerator(layer: 1, lane: -1) == 0)
        #expect(readout.numerator(layer: 1, lane: 2) == 0)
        #expect(readout.numerator(layer: -3, lane: 0) == 0)
        #expect(readout.denominator(layer: 0) == 1)
        #expect(readout.denominator(layer: -2) == 1)
        #expect(readout.denominator(layer: 3) == 64)
        #expect(readout.denominator(layer: 99) == 1 << 32)
        #expect(!readout.isFull(layer: 5, lane: 0))
        #expect(readout.isDark(layer: 5, lane: 0))
        let empty: OpticsReadout = try #require(QuarterTurnOptics.propagate(lanes: 4, source: 3, layers: []))
        #expect(empty.layers == 0 && empty.numerators.isEmpty)
    }
}
