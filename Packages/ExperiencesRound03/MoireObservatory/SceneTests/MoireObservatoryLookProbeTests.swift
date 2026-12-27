// MoireObservatoryLookProbeTests — feature R03-G22-05 T-R03G2205-028 (lead; drafted by agent B) (FR-R03G2205-009;
// SC-R03G2205-001 … 005; contracts/look.md §Expected probe lines). A non-failing probe: it asserts nothing and prints
// the eight lines below from the public twin and `MoireFootprint`, on tier 0. A reader compares them with the model's.
// The numbers are those of `MoireLookMeasure` (MoireObservatoryLookTests.swift), so probe and tests cannot disagree:
//   PROBE mo-look-digest <hex>
//   PROBE visibility normal|high <settings> <wrong group counts> star <least pixels> <least contrast>
//     stray <the same> fault <the same>
//   PROBE rods <stars beside a rod> <least contrast> <strays beside a rod> <least contrast>      (normal contrast)
//   PROBE bars <bars> <widened> <at the limit>, the last two at 256 × 256, 390 × 844 and 1,170 × 2,532
//   PROBE fringe <points of weight 1> <points wrong> <largest elsewhere> <largest at a crossing>
//   PROBE change <mirrored frames> <unequal> <stars that come> <go> <stay>
//   PROBE tooth <places> <least length in points> <least length ratio>
// Deterministic; no seed and no clock.
import Foundation
import Testing
@testable import MoireObservatoryScene

/// The probe of the Moire Observatory look (non-failing; see the file header).
@Suite("MoireObservatoryLookProbeTests") struct MoireObservatoryLookProbeTests {
    /// `value` with `digits` digits after the point, independent of the locale.
    static func fixed(_ value: Double, _ digits: Int) -> String {
        String(format: "%.\(digits)f", locale: Locale(identifier: "en_US_POSIX"), value)
    }

    /// Prints the eight lines. May take some seconds in a debug build when it runs alone: it makes the shared sweeps.
    @Test func printsTheEightLines() {
        print("PROBE mo-look-digest \(MoireLookTable.standard.digest)")
        for high in [false, true] {
            let rows: [MoireSceneSight] = MoireLookMeasure.sights.filter { $0.tier == 0 && $0.high == high }
            let wrong: Int = rows.filter { $0.groups != $0.glowing }.count
            var text: String = "PROBE visibility \(high ? "high" : "normal") \(rows.count) \(wrong)"
            for surface in [MoireSurface.star, .stray, .fault] {
                let least = MoireLookMeasure.least(rows, surface)
                text += " \(surface) \(least.pixels) \(Self.fixed(least.contrast, 3))"
            }
            print(text)
        }
        let plain: [MoireSceneSight] = MoireLookMeasure.sights.filter { $0.tier == 0 && !$0.high }
        let star = MoireLookMeasure.least(plain, .star)
        let stray = MoireLookMeasure.least(plain, .stray)
        print("PROBE rods \(star.rods) \(Self.fixed(star.rod, 3)) \(stray.rods) \(Self.fixed(stray.rod, 3))")
        var bars: [String] = []
        for (width, height) in [(256, 256), (390, 844), (1_170, 2_532)] {
            let found: MoireLookMeasure.Bars = MoireLookMeasure.bars(width: width, height: height)
            if bars.isEmpty { bars.append("\(found.count)") }
            bars.append("\(found.widened) \(found.limited)")
        }
        print("PROBE bars " + bars.joined(separator: " "))
        let fringe: MoireLookMeasure.Fringe = MoireLookMeasure.fringe
        print("PROBE fringe \(fringe.ones) \(fringe.wrong) \(Self.fixed(fringe.other, 4)) "
            + Self.fixed(fringe.crossing, 4))
        let change: MoireLookMeasure.Changes = MoireLookMeasure.changes
        print("PROBE change \(change.frames) \(change.unequal) \(change.come) \(change.go) \(change.stay)")
        let tooth: MoireLookMeasure.Tooth = MoireLookMeasure.tooth
        print("PROBE tooth \(tooth.places) \(Self.fixed(tooth.points, 2)) \(Self.fixed(tooth.ratio, 3))")
    }
}
