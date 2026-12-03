// PassThroughGraphTests — R03-G02-05 T-R03G0205-030 (owner ruling 2026-12-03: the pass-through graph is shared).
import Testing
@testable import VisualCoreEffectsGraph

@Test func passThroughIsOneCopyFromTheScene() {
    let graph: EffectGraphDescription = EffectGraphDescription.passThrough
    #expect(graph.passes.count == 1)
    #expect(graph.passes.first?.type == "copy")
    #expect(graph.passes.first?.inputs == ["input": effectSceneSource])
    #expect(graph.output == "out")
    #expect(graph.version == EffectGraphDescription.currentVersion)
}

@Test func passThroughValidatesAtPhoneAndTabletSizes() throws {
    let sizes: [(Int, Int)] = [(1, 1), (1_290, 2_796), (2_048, 2_732)]
    for (width, height) in sizes {
        let validated: ValidatedGraph = try EffectGraphValidator.validate(EffectGraphDescription.passThrough,
                                                                           width: width, height: height,
                                                                           quotaBytes: 256 << 20)
        #expect(validated.order == ["copy"], "\(width) × \(height)")
    }
}
