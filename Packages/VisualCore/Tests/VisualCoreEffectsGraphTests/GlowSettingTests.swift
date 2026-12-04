// GlowSettingTests — feature R03-G03-05 T-R03G0305-002 (agent A) (FR-R03G0305-007, 012; data-model.md
// §GlowSetting; research D1). The refusals of a glow setting in check order, its graph with and without Reduce
// Flashing as literals equal to the documented R03-G02-05 glow graph, and the validity of both graphs at phone and
// tablet sizes under the default quota.
import Testing
import VisualCoreEffectsGraph

/// One refusal case: the inputs and the expected field and value (NaN compared by `isNaN`).
private struct Refusal: Sendable {
    let name: String
    let threshold: Double
    let knee: Double
    let intensity: Double
    let radius: Int
    let quality: Int
    let softStartAbove: Double
    let field: String
    let value: Double
}

/// The field and value a setting is refused with, or nil when it is accepted.
private func refusal(threshold: Double, knee: Double, intensity: Double, radius: Int, quality: Int,
                     softStartAbove: Double) -> (field: String, value: Double)? {
    do throws(GlowSettingError) {
        _ = try GlowSetting(threshold: threshold, knee: knee, intensity: intensity, radius: radius,
                            quality: quality, softStartAbove: softStartAbove)
        return nil
    } catch {
        switch error {
        case let .range(field, value):
            return (field, value)
        }
    }
}

/// Tier 0 of the documented R03-G02-05 glow: (0.55, 0.5, 1.0, 8, 0) above the part cap 0.25.
private func tierZero() throws -> GlowSetting {
    try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 1.0, radius: 8, quality: 0, softStartAbove: 0.25)
}

@Test func glowSettingRefusesInCheckOrder() {
    let nan: Double = .nan
    var cases: [Refusal] = []
    cases.append(Refusal(name: "NaN threshold", threshold: nan, knee: 0.5, intensity: 1, radius: 8, quality: 0,
                         softStartAbove: 0.25, field: "threshold", value: nan))
    cases.append(Refusal(name: "NaN knee", threshold: 0.55, knee: nan, intensity: 1, radius: 8, quality: 0,
                         softStartAbove: 0.25, field: "knee", value: nan))
    cases.append(Refusal(name: "infinite intensity before threshold range", threshold: 20, knee: 0.5,
                         intensity: .infinity, radius: 8, quality: 0, softStartAbove: 0.25, field: "intensity",
                         value: .infinity))
    cases.append(Refusal(name: "NaN softStartAbove before threshold range", threshold: 20, knee: 0.5, intensity: 1,
                         radius: 8, quality: 0, softStartAbove: nan, field: "softStartAbove", value: nan))
    cases.append(Refusal(name: "threshold 16.1", threshold: 16.1, knee: 0.5, intensity: 1, radius: 8, quality: 0,
                         softStartAbove: 0.25, field: "threshold", value: 16.1))
    cases.append(Refusal(name: "threshold -0.1", threshold: -0.1, knee: 0.5, intensity: 1, radius: 8, quality: 0,
                         softStartAbove: 0.25, field: "threshold", value: -0.1))
    cases.append(Refusal(name: "knee -0.1", threshold: 0.55, knee: -0.1, intensity: 1, radius: 8, quality: 0,
                         softStartAbove: 0.25, field: "knee", value: -0.1))
    cases.append(Refusal(name: "knee 1.1", threshold: 0.55, knee: 1.1, intensity: 1, radius: 8, quality: 0,
                         softStartAbove: 0.25, field: "knee", value: 1.1))
    cases.append(Refusal(name: "intensity 1.6", threshold: 0.55, knee: 0.5, intensity: 1.6, radius: 8, quality: 0,
                         softStartAbove: 0.25, field: "intensity", value: 1.6))
    cases.append(Refusal(name: "intensity -0.1", threshold: 0.55, knee: 0.5, intensity: -0.1, radius: 8,
                         quality: 0, softStartAbove: 0.25, field: "intensity", value: -0.1))
    cases.append(Refusal(name: "radius 0", threshold: 0.55, knee: 0.5, intensity: 1, radius: 0, quality: 0,
                         softStartAbove: 0.25, field: "radius", value: 0))
    cases.append(Refusal(name: "radius 17", threshold: 0.55, knee: 0.5, intensity: 1, radius: 17, quality: 0,
                         softStartAbove: 0.25, field: "radius", value: 17))
    cases.append(Refusal(name: "quality 2", threshold: 0.55, knee: 0.5, intensity: 1, radius: 8, quality: 2,
                         softStartAbove: 0.25, field: "quality", value: 2))
    cases.append(Refusal(name: "quality -1", threshold: 0.55, knee: 0.5, intensity: 1, radius: 8, quality: -1,
                         softStartAbove: 0.25, field: "quality", value: -1))
    cases.append(Refusal(name: "softStartAbove -0.1", threshold: 0.55, knee: 0.5, intensity: 1, radius: 8,
                         quality: 0, softStartAbove: -0.1, field: "softStartAbove", value: -0.1))
    cases.append(Refusal(name: "soft start equal to its floor", threshold: 0.5, knee: 0.5, intensity: 1, radius: 8,
                         quality: 0, softStartAbove: 0.25, field: "softStart", value: 0.25))
    cases.append(Refusal(name: "soft start below its floor", threshold: 0.4, knee: 0.5, intensity: 1, radius: 8,
                         quality: 0, softStartAbove: 0.25, field: "softStart", value: 0.2))
    for item in cases {
        let found = refusal(threshold: item.threshold, knee: item.knee, intensity: item.intensity,
                            radius: item.radius, quality: item.quality, softStartAbove: item.softStartAbove)
        #expect(found?.field == item.field, "\(item.name)")
        if item.value.isNaN {
            #expect(found?.value.isNaN == true, "\(item.name)")
        } else {
            #expect(found?.value == item.value, "\(item.name)")
        }
    }
}

@Test func glowSettingEqualErrorsCompareEqual() {
    #expect(GlowSettingError.range(field: "softStart", value: 0.25)
        == GlowSettingError.range(field: "softStart", value: 0.25))
    #expect(throws: GlowSettingError.range(field: "softStart", value: 0.25)) {
        try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1, radius: 8, quality: 0, softStartAbove: 0.25)
    }
}

@Test func glowSettingAcceptsItsBounds() throws {
    let atCap = try GlowSetting(threshold: 0.55, knee: 0.5, intensity: GlowSetting.intensityCap, radius: 16,
                                quality: 1, softStartAbove: 0.25)
    #expect(atCap.intensity == 1.5)
    #expect(GlowSetting.intensityCap == 1.5)
    let lowest = try GlowSetting(threshold: 16, knee: 0, intensity: 0, radius: 1, quality: 0, softStartAbove: 0)
    #expect(lowest.softStart == 16)
    let nearKnee = try GlowSetting(threshold: 0.1, knee: 0.99, intensity: 0, radius: 1, quality: 0,
                                   softStartAbove: 0)
    #expect(nearKnee.softStart > 0)
    // Knee 1 leaves a soft start of 0, which is never above a floor of 0.
    #expect(refusal(threshold: 0.1, knee: 1, intensity: 0, radius: 1, quality: 0, softStartAbove: 0)?.field
        == "softStart")
}

@Test func glowSettingKeepsItsFieldsAndSoftStart() throws {
    let glow = try tierZero()
    #expect(glow.threshold == 0.55)
    #expect(glow.knee == 0.5)
    #expect(glow.intensity == 1.0)
    #expect(glow.radius == 8)
    #expect(glow.quality == 0)
    #expect(glow.softStart == 0.55 * 0.5)
    #expect(GlowSetting.passID == "glow")
    #expect(GlowSetting.output == "out")
    #expect(GlowSetting.flashLimitPassID == "flashLimit")
    #expect(GlowSetting.flashLimitOutput == "limited")
}

@Test func glowGraphWithoutReduceFlashingIsTheDocumentedEmissivePass() throws {
    let graph = try tierZero().graph(reduceFlashing: false)
    let expected = EffectGraphDescription(
        passes: [
            EffectPassDescription(
                id: "glow", type: "emissive", inputs: ["input": "scene"], output: "out", scale: 1,
                params: [
                    "threshold": [0.55], "knee": [0.5], "intensity": [1.0], "radius": [8], "quality": [0],
                    "exposure": [0], "tonemap": [0],
                ]),
        ],
        output: "out")
    #expect(graph == expected)
    #expect(graph.version == 1)
    #expect(graph.passes.map(\.id) == ["glow"])
    #expect(graph.passes.first?.type == "emissive")
    #expect(graph.passes.first?.inputs == ["input": effectSceneSource])
    #expect(graph.passes.first?.params.count == 7)
}

@Test func glowGraphWithReduceFlashingHalvesAndLimits() throws {
    let graph = try tierZero().graph(reduceFlashing: true)
    let expected = EffectGraphDescription(
        passes: [
            EffectPassDescription(
                id: "glow", type: "emissive", inputs: ["input": "scene"], output: "out", scale: 1,
                params: [
                    "threshold": [0.55], "knee": [0.5], "intensity": [0.5], "radius": [8], "quality": [0],
                    "exposure": [0], "tonemap": [0],
                ]),
            EffectPassDescription(
                id: "flashLimit", type: "flashLimit", inputs: ["input": "out"], output: "limited", scale: 1,
                params: ["limit": [0.3], "linear": [1]]),
        ],
        output: "limited")
    #expect(graph == expected)
    #expect(graph.passes.map(\.id) == ["glow", "flashLimit"])
    #expect(graph.passes.last?.params["limit"] == [FlashLimiterModel().limitPerSecond])
    #expect(graph.output == "limited")
}

@Test func glowGraphsOfEveryDocumentedTierValidate() throws {
    // The three glows of the documented tables: (0.55, 0.5, 1.0 / 0.9 / 0.8, radius 8 / 6 / 4, quality 0 / 0 / 1).
    let intensities: [Double] = [1.0, 0.9, 0.8]
    let radii: [Int] = [8, 6, 4]
    let qualities: [Int] = [0, 0, 1]
    let sizes: [(width: Int, height: Int)] = [(1_290, 2_796), (2_048, 2_732)]
    for index in 0..<3 {
        let glow = try GlowSetting(threshold: 0.55, knee: 0.5, intensity: intensities[index], radius: radii[index],
                                   quality: qualities[index], softStartAbove: 0.25)
        for reduceFlashing in [false, true] {
            let graph = glow.graph(reduceFlashing: reduceFlashing)
            let expectedIntensity: Double = reduceFlashing ? intensities[index] * 0.5 : intensities[index]
            #expect(graph.passes.first?.params["intensity"] == [expectedIntensity])
            #expect(graph.passes.first?.params["radius"] == [Double(radii[index])])
            #expect(graph.passes.first?.params["quality"] == [Double(qualities[index])])
            for size in sizes {
                let validated = try EffectGraphValidator.validate(graph, width: size.width, height: size.height)
                #expect(validated.order == (reduceFlashing ? ["glow", "flashLimit"] : ["glow"]))
                #expect(validated.estimatedBytes <= EffectGraphValidator.defaultQuota)
            }
        }
    }
}

@Test func glowGraphIsDeterministic() throws {
    let first = try tierZero()
    let second = try tierZero()
    #expect(first == second)
    #expect(first.graph(reduceFlashing: false) == second.graph(reduceFlashing: false))
    #expect(first.graph(reduceFlashing: true) == second.graph(reduceFlashing: true))
}
