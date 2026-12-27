// ContourShadingTests — R04-F05 T-R04F05-018 (FR-R04F05-005; SC-R04F05-003; amendment A1; contracts/shaders.md §P3):
// the repeated line of `ContourShading.value` at its four named values, its mean over one spacing, the one tone from
// half a spacing on, its symmetry and range, and the refusals in their order. Literals only, no random source.
import Testing
import VisualCoreShaderSource

/// The repeated line against its definition and its documented limits.
@Suite struct ContourShadingTests {
    /// The line of the plain cases: spacing 1, half width 0.1.
    static func line(_ value: Double, _ footprint: Double) throws -> Double {
        try ContourShading.value(value, spacing: 1, halfWidth: 0.1, footprint: footprint)
    }

    /// The error of a refused call, or nil when it gave a value.
    static func refusal(_ value: Double, _ spacing: Double, _ halfWidth: Double,
                        _ footprint: Double) -> ContourError? {
        do {
            _ = try ContourShading.value(value, spacing: spacing, halfWidth: halfWidth, footprint: footprint)
            return nil
        } catch {
            return error
        }
    }

    /// 1 on the line, one half in the middle of its edge, 0 between two lines, 0.7 at a footprint of half a spacing.
    @Test func fourValues() throws {
        let on: Double = try Self.line(0, 0.05)
        let edge: Double = try Self.line(0.125, 0.05)
        let between: Double = try Self.line(0.5, 0.05)
        let tone: Double = try Self.line(0, 0.5)
        #expect(abs(on - 1) <= 1e-9)
        #expect(abs(edge - 0.5) <= 1e-9)
        #expect(abs(between) <= 1e-9)
        #expect(abs(tone - 0.7) <= 1e-9)
    }

    /// The mean over one spacing is 0.25 at footprint 0.05 and 0.40 at 0.2.
    @Test func meanOverOneSpacing() throws {
        let footprints: [Double] = [0.05, 0.2]
        let wanted: [Double] = [0.25, 0.40]
        for index in 0..<2 {
            var sum: Double = 0
            for sample in 0..<4_000 {
                let value: Double = (Double(sample) + 0.5) / 4_000
                sum += try Self.line(value, footprints[index])
            }
            let mean: Double = sum / 4_000
            #expect(abs(mean - wanted[index]) <= 1e-6, "footprint \(footprints[index]): \(mean)")
        }
    }

    /// From half a spacing on every point has the tone 0.7, however large the footprint (amendment A1).
    @Test func oneToneFromHalfASpacing() throws {
        for footprint in [0.5, 0.8, 1, 3, 50] as [Double] {
            for sample in 0..<97 {
                let tone: Double = try Self.line(Double(sample) / 97, footprint)
                #expect(abs(tone - 0.7) <= 1e-9, "footprint \(footprint), sample \(sample): \(tone)")
            }
        }
    }

    /// The line repeats below zero as above it and is the same on both sides of every line.
    @Test func negativeValuesRepeat() throws {
        for footprint in [0.05, 0.2, 0.3] as [Double] {
            for sample in 0...50 {
                let offset: Double = Double(sample) / 100
                let first: Double = try Self.line(offset, footprint)
                for multiple in [-7, -1, 0, 3] as [Double] {
                    let above: Double = try Self.line(multiple + offset, footprint)
                    let below: Double = try Self.line(multiple - offset, footprint)
                    #expect(abs(above - first) <= 1e-9, "\(multiple) + \(offset)")
                    #expect(abs(below - first) <= 1e-9, "\(multiple) − \(offset)")
                }
            }
        }
        let near: Double = try Self.line(-1.02, 0.05)
        let far: Double = try Self.line(-1.4, 0.05)
        #expect(near == 1)
        #expect(far == 0)
    }

    /// Every value is 0 … 1 for all spacings, half widths and footprints, and both ends occur.
    @Test func valuesStayInRange() throws {
        var lowest: Double = 1
        var highest: Double = 0
        var count: Int = 0
        for spacing in [1e-6, 0.2, 1, 1e6] as [Double] {
            for width in [0, 0.05, 0.1, 0.25] as [Double] {
                for footprint in [0, 1e-5, 0.02, 0.2, 0.25, 0.3, 0.375, 0.45, 0.5, 2, 1e9] as [Double] {
                    for sample in -64...64 {
                        let value: Double = spacing * Double(sample) / 37
                        let got: Double = try ContourShading.value(value, spacing: spacing, halfWidth: spacing * width,
                                                                   footprint: spacing * footprint)
                        lowest = min(lowest, got)
                        highest = max(highest, got)
                        count += got.isFinite ? 1 : 0
                    }
                }
            }
        }
        #expect(count == 4 * 4 * 11 * 129)
        #expect(lowest == 0)
        #expect(highest == 1)
    }

    /// Half width 0 leaves a line of the footprint's width; a footprint below 1e-4 spacings counts as 1e-4.
    @Test func halfWidthZeroIsAPixelLine() throws {
        let values: [Double] = [0, 0.025, 0.05, 0.06, 0.5]
        let wanted: [Double] = [1, 0.5, 0, 0, 0]
        for index in 0..<5 {
            let got: Double = try ContourShading.value(values[index], spacing: 1, halfWidth: 0, footprint: 0.05)
            #expect(abs(got - wanted[index]) <= 1e-9, "value \(values[index]): \(got)")
        }
        for footprint in [0, 1e-9, 1e-4] as [Double] {
            let on: Double = try ContourShading.value(0, spacing: 1, halfWidth: 0, footprint: footprint)
            let middle: Double = try ContourShading.value(5e-5, spacing: 1, halfWidth: 0, footprint: footprint)
            let off: Double = try ContourShading.value(1.1e-4, spacing: 1, halfWidth: 0, footprint: footprint)
            #expect(on == 1)
            #expect(abs(middle - 0.5) <= 1e-9, "footprint \(footprint): \(middle)")
            #expect(off == 0)
        }
        let tone: Double = try ContourShading.value(0.3, spacing: 1, halfWidth: 0, footprint: 4)
        #expect(abs(tone - 0.5) <= 1e-9)
    }

    /// The first failing check names the error with its value: value, spacing, half width, footprint.
    @Test func refusalsInOrder() {
        for value in [(1e12).nextUp, -(1e12).nextUp, .infinity, -.infinity] as [Double] {
            #expect(Self.refusal(value, 0, -1, -1) == .value(value))
        }
        for spacing in [0, -1, (1e-6).nextDown, (1e6).nextUp, .infinity] as [Double] {
            #expect(Self.refusal(0, spacing, -1, -1) == .spacing(spacing))
        }
        for width in [-(5e-324), (0.25).nextUp, .infinity] as [Double] {
            #expect(Self.refusal(0, 1, width, -1) == .halfWidth(width))
        }
        for footprint in [-(5e-324), .infinity] as [Double] {
            #expect(Self.refusal(0, 1, 0.1, footprint) == .footprint(footprint))
        }
        var named: [Bool] = [false, false, false, false]
        if case .value(let given)? = Self.refusal(.nan, 0, -1, -1) { named[0] = given.isNaN }
        if case .spacing(let given)? = Self.refusal(0, .nan, -1, -1) { named[1] = given.isNaN }
        if case .halfWidth(let given)? = Self.refusal(0, 1, .nan, -1) { named[2] = given.isNaN }
        if case .footprint(let given)? = Self.refusal(0, 1, 0.1, .nan) { named[3] = given.isNaN }
        #expect(named == [true, true, true, true])
        for value in [-1e12, 1e12] as [Double] {
            #expect(Self.refusal(value, 1e-6, 0, 0) == nil)
            #expect(Self.refusal(value, 1e6, 250_000, 1e300) == nil)
        }
    }
}
