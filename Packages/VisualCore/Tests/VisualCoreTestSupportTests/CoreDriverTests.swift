// CoreDriverTests — feature R03-G04-09 T-R03G0409-004 (agent B) (research D9 L1): the shared core driver on the
// test-only `SampleExperienceCore` (ticks, the refusal text byte-equal to the games' `refused` texts, the digest over
// `DigestBuilder`, the watch-to-end loop on the core and over a stepper closure). No clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

@Suite struct CoreDriverTests {
    typealias Sample = SampleExperienceCore<NoFault>

    @Test func actRaisesTheTickFirst() async throws {
        var driver: CoreDriver<Sample> = CoreDriver(core: try await Sample.prepare(seed: 7))
        #expect(driver.tick == 0)
        let result: ActionResult = driver.act("ping")
        #expect(result == .accepted)
        #expect(driver.tick == 1)
        #expect(driver.act("tone", [0.5]) == .accepted)
        #expect(driver.tick == 2)
        #expect(driver.core.tone == 0.5)
        #expect(driver.core.applyCalls == 2)
        var later: CoreDriver<Sample> = CoreDriver(core: driver.core, tick: 40)
        _ = later.act("ping")
        #expect(later.tick == 41)
    }

    @Test func mustThrowsTheGamesRefusalText() async throws {
        var driver: CoreDriver<Sample> = CoreDriver(core: try await Sample.prepare(seed: 7))
        try driver.must("ping")
        var thrown: CoreDriverError? = nil
        do {
            try driver.must("move", [0, 0])
        } catch {
            thrown = error
        }
        #expect(thrown == .refused("move [0.0, 0.0]: action.rule.sample.no-move"))
        #expect(thrown?.description == "move [0.0, 0.0]: action.rule.sample.no-move")
        #expect(driver.tick == 2, "the refused action keeps its tick")
    }

    @Test func digestIsTheBuilderDigestOfTheDomain() async throws {
        let core: Sample = try await Sample.prepare(seed: 3)
        var builder: DigestBuilder = DigestBuilder(domain: "a99.contract-sample")
        try core.writeDigest(into: &builder)
        let expected: String = builder.finish().hex
        let driver: CoreDriver<Sample> = CoreDriver(core: core)
        #expect(try driver.digest(domain: "a99.contract-sample") == expected)
        #expect(try CoreDriver<Sample>.digest(core, domain: "a99.contract-sample") == expected)
        #expect(try driver.digest(domain: "other") != expected)
        #expect(expected.count == 64)
    }

    @Test func watchToEndStopsAtTheFirstRefusal() async throws {
        var driver: CoreDriver<Sample> = CoreDriver(core: try await Sample.prepare(seed: 11))
        let startX: Int = driver.core.x
        let run: WatchRun = try driver.watchToEnd(limit: 40, control: "move", values: [1, 0],
                                                  domain: "a99.contract-sample")
        #expect(run.ended)
        #expect(run.steps == Sample.boardSize - 1 - startX)
        #expect(run.end?.code == "action.rule.sample.wall")
        #expect(!run.refusalChangedDigest)
        #expect(driver.tick == run.steps + 1)
    }

    @Test func watchToEndNamesAMutatingRefusal() async throws {
        var driver: CoreDriver<SampleExperienceCore<MutatingRejection>> =
            CoreDriver(core: try await SampleExperienceCore<MutatingRejection>.prepare(seed: 11))
        let run: WatchRun = try driver.watchToEnd(limit: 40, control: "move", values: [1, 0],
                                                  domain: "a99.contract-sample")
        #expect(run.ended)
        #expect(run.refusalChangedDigest)
        var unread: CoreDriver<SampleExperienceCore<MutatingRejection>> =
            CoreDriver(core: try await SampleExperienceCore<MutatingRejection>.prepare(seed: 11))
        let unreadRun: WatchRun = try unread.watchToEnd(limit: 40, control: "move", values: [1, 0])
        #expect(!unreadRun.refusalChangedDigest)
    }

    @Test func watchToEndReachesTheLimit() async throws {
        var driver: CoreDriver<Sample> = CoreDriver(core: try await Sample.prepare(seed: 11))
        let run: WatchRun = try driver.watchToEnd(limit: 5, control: "ping")
        #expect(!run.ended)
        #expect(run.end == nil)
        #expect(run.steps == 5)
        #expect(driver.tick == 5)
    }

    @Test func watchToEndOverAStepper() throws {
        var calls: Int = 0
        var state: Int = 0
        let run: WatchRun = WatchRun.watchToEnd(limit: 80, step: {
            calls += 1
            guard calls <= 3 else { return .rejected(.rule(code: "r03-g04.watch-end")) }
            state += 1
            return .accepted
        }, digest: { String(state) })
        #expect(run == WatchRun(steps: 3, end: .rejected(.rule(code: "r03-g04.watch-end")),
                                refusalChangedDigest: false))
        #expect(run.end?.code == "action.rule.r03-g04.watch-end")
        #expect(calls == 4)
        let plain: WatchRun = WatchRun.watchToEnd(limit: 2, step: { .accepted })
        #expect(plain == WatchRun(steps: 2, end: nil, refusalChangedDigest: false))
        struct Broken: Error {}
        #expect(throws: Broken.self) {
            _ = try WatchRun.watchToEnd(limit: 2, step: { throw Broken() })
        }
    }
}
