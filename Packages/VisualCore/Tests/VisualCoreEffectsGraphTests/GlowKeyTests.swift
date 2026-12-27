// GlowKeyTests — feature R04-F05 T-R04F05-021 (agent C) (FR-R04F05-007, 011; SC-R04F05-005; contracts/shaders.md §P5;
// data-model.md §Values that change shape; written before the source). Seven hues glow alike with the peak key; with
// the luminance key prefilter, graph and encoded graph are those of before; the peak graph has one entry more; Reduce
// Flashing acts as before; the schema refuses a key outside 0 … 1. Explicit types, plain loops, literals only.
import Foundation
import Testing
import VisualCoreEffectsGraph

@Suite struct GlowKeyTests {
    /// Red, green, blue, yellow, cyan, magenta and white at full linear light.
    private static let hues: [SIMD3<Double>] = [
        SIMD3<Double>(1, 0, 0), SIMD3<Double>(0, 1, 0), SIMD3<Double>(0, 0, 1), SIMD3<Double>(1, 1, 0),
        SIMD3<Double>(0, 1, 1), SIMD3<Double>(1, 0, 1), SIMD3<Double>(1, 1, 1),
    ]
    /// The largest channel of each hue after the luminance key at threshold 0.55 and knee 0.2 (independent model).
    private static let luminanceLevels: [Double] = [0, 0.230984340045, 0, 0.407199827549, 0.301498602997, 0, 0.45]

    /// A glow whose numbers are exact in binary, so its encoded text is short; soft start 0.375 above the cap 0.25.
    private static func glow() throws -> GlowSetting {
        try GlowSetting(threshold: 0.5, knee: 0.25, intensity: 1, radius: 4, quality: 0, softStartAbove: 0.25)
    }

    @Test func sevenColoursGlowAlike() {
        for hue in Self.hues {
            let glow: SIMD3<Double> = EmissiveReference.prefilter(hue, threshold: 0.55, knee: 0.2, key: .peak)
            for channel in 0..<3 {
                let want: Double = hue[channel] * 0.45
                #expect(abs(glow[channel] - want) <= 1e-4, "\(hue) channel \(channel): \(glow[channel])")
            }
            #expect(EmissiveReference.peak(hue) == 1, "\(hue)")
        }
        #expect(EmissiveReference.peak(SIMD3<Double>(0.1, 0.7, 0.3)) == 0.7)
        // Inside the knee, level 0.5: soft = 0.06² ÷ (0.44 + 1e-5), glow = soft ÷ 0.5 · 0.5.
        let dim: SIMD3<Double> = EmissiveReference.prefilter(SIMD3<Double>(0, 0, 0.5), threshold: 0.55, knee: 0.2,
                                                             key: .peak)
        #expect(abs(dim.z - 0.0081816322) <= 1e-9, "\(dim.z)")
        // Below the soft start 0.44 nothing glows.
        let dark: SIMD3<Double> = EmissiveReference.prefilter(SIMD3<Double>(0.4, 0.1, 0.4), threshold: 0.55, knee: 0.2,
                                                              key: .peak)
        #expect(dark == SIMD3<Double>(0, 0, 0))
    }

    @Test func luminanceKeyKeepsItsZeros() {
        for (index, hue) in Self.hues.enumerated() {
            let glow: SIMD3<Double> = EmissiveReference.prefilter(hue, threshold: 0.55, knee: 0.2, key: .luminance)
            for channel in 0..<3 {
                let want: Double = hue[channel] * Self.luminanceLevels[index]
                #expect(abs(glow[channel] - want) <= 1e-11, "\(hue) channel \(channel): \(glow[channel])")
            }
        }
        let zeros: [Int] = [0, 2, 5]
        for index in zeros {
            let glow: SIMD3<Double> = EmissiveReference.prefilter(Self.hues[index], threshold: 0.55, knee: 0.2,
                                                                  key: .luminance)
            #expect(glow == SIMD3<Double>(0, 0, 0), "\(Self.hues[index])")
        }
        // Bit for bit today's prefilter, over levels, thresholds and knees.
        let thresholds: [Double] = [0, 0.55, 1, 16]
        let knees: [Double] = [0, 0.2, 1]
        for hue in Self.hues {
            for step in 0..<9 {
                let colour: SIMD3<Double> = hue * (Double(step) * 0.25)
                for threshold in thresholds {
                    for knee in knees {
                        let old: SIMD3<Double> = EmissiveReference.prefilter(colour, threshold: threshold, knee: knee)
                        let new: SIMD3<Double> = EmissiveReference.prefilter(colour, threshold: threshold, knee: knee,
                                                                             key: .luminance)
                        for channel in 0..<3 {
                            #expect(new[channel].bitPattern == old[channel].bitPattern, "\(colour) \(threshold)")
                        }
                    }
                }
            }
        }
    }

    @Test func luminanceGraphIsTheOldGraph() throws {
        let setting: GlowSetting = try Self.glow()
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let modes: [Bool] = [false, true]
        for reduce in modes {
            let old: EffectGraphDescription = setting.graph(reduceFlashing: reduce)
            let new: EffectGraphDescription = setting.graph(reduceFlashing: reduce, key: .luminance)
            #expect(new == old, "reduce \(reduce)")
            #expect(try encoder.encode(new) == encoder.encode(old), "reduce \(reduce)")
            #expect(new.passes.first?.params["key"] == nil, "reduce \(reduce)")
        }
        let text: String = #"{"output":"out","passes":[{"id":"glow","inputs":{"input":"scene"},"output":"out","#
            + #""params":{"exposure":[0],"intensity":[1],"knee":[0.25],"quality":[0],"radius":[4],"threshold":[0.5],"#
            + #""tonemap":[0]},"scale":1,"type":"emissive"}],"version":1}"#
        let plain: Data = try encoder.encode(setting.graph(reduceFlashing: false, key: .luminance))
        #expect(plain == Data(text.utf8), "\(String(decoding: plain, as: UTF8.self))")
    }

    @Test func peakAddsOneEntry() throws {
        #expect(GlowKey.allCases == [.luminance, .peak])
        #expect(GlowKey.luminance.rawValue == 0)
        #expect(GlowKey.peak.rawValue == 1)
        let setting: GlowSetting = try Self.glow()
        let modes: [Bool] = [false, true]
        for reduce in modes {
            let old: EffectGraphDescription = setting.graph(reduceFlashing: reduce)
            var new: EffectGraphDescription = setting.graph(reduceFlashing: reduce, key: .peak)
            #expect(old.passes.first?.params.count == 7)
            #expect(new.passes.first?.params.count == 8)
            #expect(new.passes.first?.params["key"] == [1])
            #expect(new != old)
            // Without that one entry it is the old graph, the limiter included.
            new.passes[0].params["key"] = nil
            #expect(new == old, "reduce \(reduce)")
        }
        // The look encoding does not tell the keys apart: it keeps its five fields.
        #expect(GlowSetting.encodingFields(setting).count == 5)
    }

    @Test func reduceFlashingActsAsBefore() throws {
        let setting: GlowSetting = try Self.glow()
        for key in GlowKey.allCases {
            let bright: EffectGraphDescription = setting.graph(reduceFlashing: false, key: key)
            #expect(bright.passes.count == 1)
            #expect(bright.passes.first?.params["intensity"] == [1])
            #expect(bright.output == GlowSetting.output)
            let calm: EffectGraphDescription = setting.graph(reduceFlashing: true, key: key)
            try #require(calm.passes.count == 2)
            #expect(calm.passes[0].params["intensity"] == [0.5], "halved")
            #expect(calm.passes[1].type == "flashLimit")
            #expect(calm.passes[1].inputs == ["input": "out"])
            #expect(calm.passes[1].params == ["limit": [FlashLimiterModel().limitPerSecond], "linear": [1]])
            #expect(calm.output == "limited")
            let checked: ValidatedGraph = try EffectGraphValidator.validate(calm, width: 390, height: 844)
            #expect(checked.warnings.isEmpty, "key \(key): \(checked.warnings)")
            #expect(checked.parameters["glow"]?["key"] == [Double(key.rawValue)])
        }
    }

    @Test func schemaRefusesKeysOutside() throws {
        let plain: EffectGraphDescription = try Self.glow().graph(reduceFlashing: false)
        let outside: [Double] = [-0.1, 1.1]
        for value in outside {
            var graph: EffectGraphDescription = plain
            graph.passes[0].params["key"] = [value]
            #expect(throws: EffectGraphError.parameterOutOfRange(pass: "glow", parameter: "key", value: value)) {
                try EffectGraphValidator.validate(graph, width: 64, height: 64)
            }
        }
        let inside: [Double] = [0, 0.5, 1]
        for value in inside {
            var graph: EffectGraphDescription = plain
            graph.passes[0].params["key"] = [value]
            let checked: ValidatedGraph = try EffectGraphValidator.validate(graph, width: 64, height: 64)
            #expect(checked.parameters["glow"]?["key"] == [value])
            #expect(checked.warnings.isEmpty, "\(value): \(checked.warnings)")
        }
        let checked: ValidatedGraph = try EffectGraphValidator.validate(plain, width: 64, height: 64)
        #expect(checked.parameters["glow"]?["key"] == [0], "a graph without the key is read as 0")
        #expect(checked.parameters["glow"]?.count == 8)
    }
}
