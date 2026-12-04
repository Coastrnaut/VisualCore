// RegressionExpectTests — feature R03-G04-09 T-R03G0409-004 (agent B) (research D9 L3, L5): the shared regression
// helpers against the texts Prism Symphony, Ripple Clockwork and Harmonic Helix print and expect today (written out
// by hand, byte for byte), and the tier checks on a clamping test core and on the sample's tier faults. Synthetic
// 64-hex digests only. No clock, no random source, no file access.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreTestSupport

/// A four-tier core that clamps its tier and keeps it out of its digest and save, as the round-three games do.
private struct TierCore: ExperienceCore, Codable, Equatable {
    var value: Int
    var tier: Int

    static var migrations: MigrationChain { MigrationChain(currentVersion: 1) }
    static var controls: [ExperienceControl] { [] }
    static var qualityTiers: Int { 4 }

    static func prepare(seed: UInt64) async throws -> TierCore { TierCore(value: Int(seed % 7), tier: 0) }
    mutating func update(step: Int) { value += 1 }
    mutating func apply(_ action: ExperienceAction) -> ActionResult { .rejected(.unknownControl(action.control)) }
    mutating func reset() { value = 0 }
    mutating func setQualityTier(_ tier: Int) { self.tier = min(max(tier, 0), Self.qualityTiers - 1) }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) { builder.add(value) }

    /// The save: the value alone (the tier is presentation).
    func save() -> Data { Data(String(value).utf8) }
}

@Suite struct RegressionExpectTests {
    // MARK: L3

    @Test func expectedIsSortedByPart() {
        let failures: [RegressionFailure] = RegressionExpect.expected(level: "ps-041",
                                                                      parts: ["unique", "fewest", "turns", "target"])
        #expect(failures == [RegressionFailure(level: "ps-041", part: "fewest"),
                             RegressionFailure(level: "ps-041", part: "target"),
                             RegressionFailure(level: "ps-041", part: "turns"),
                             RegressionFailure(level: "ps-041", part: "unique")])
        #expect(RegressionExpect.expectedTexts(level: "rc-001", parts: ["witness", "fewest"])
                == ["level rc-001 fewest", "level rc-001 witness"])
        #expect(RegressionExpect.texts([RegressionFailure(level: "catalog", part: "digest")])
                == ["level catalog digest"])
        #expect(RegressionExpect.texts([]).isEmpty)
    }

    @Test func wellFormedNamesEachProblem() {
        let parts: [String] = ["witness", "budget", "fewest", "target", "digest"]
        let good: [RegressionFailure] = RegressionExpect.expected(level: "hh-037", parts: ["witness", "budget"])
        #expect(RegressionExpect.wellFormed(good, parts: parts).isEmpty)
        let unsorted: [RegressionFailure] = [RegressionFailure(level: "hh-037", part: "witness"),
                                             RegressionFailure(level: "hh-037", part: "budget")]
        #expect(RegressionExpect.wellFormed(unsorted, parts: parts) == ["failures are sorted by level, then part"])
        let unknown: [RegressionFailure] = [RegressionFailure(level: "hh-001", part: "colour")]
        #expect(RegressionExpect.wellFormed(unknown, parts: parts) == ["unknown part colour"])
    }

    @Test func flippedDigestChangesTheLastHexDigit() {
        let zeros: String = String(repeating: "0", count: 64)
        let flipped: String = RegressionExpect.flippedDigest(zeros)
        #expect(flipped == String(repeating: "0", count: 63) + "1")
        let other: String = String(repeating: "a", count: 63) + "f"
        #expect(RegressionExpect.flippedDigest(other) == String(repeating: "a", count: 63) + "0")
        #expect(RegressionExpect.flippedDigest(flipped) == zeros)
        #expect(RegressionExpect.flippedDigest("") == "0")
    }

    @Test func probeLineIsTheGamesLine() {
        #expect(RegressionExpect.probeLine(band: 3, levels: 20, failures: 0)
                == "PROBE regression band=3 levels=20 failures=0")
    }

    @Test func bandChecksOnlyItsEntries() {
        let indices: [Int] = Array(0..<45)
        var checked: [Int] = []
        let run: RegressionBand = RegressionExpect.band(entries: indices, band: 1, index: { $0 },
                                                        printsProbe: false) { (index: Int) -> [RegressionFailure] in
            checked.append(index)
            return index == 33 ? [RegressionFailure(level: "xx-034", part: "budget")] : []
        }
        #expect(checked == Array(20..<40))
        #expect(run.levels == 20)
        #expect(run.failures == [RegressionFailure(level: "xx-034", part: "budget")])
        #expect(run.probe == "PROBE regression band=1 levels=20 failures=1")
        let last: RegressionBand = RegressionExpect.band(entries: indices, band: 2, size: 20, index: { $0 },
                                                         printsProbe: false) { _ in [] }
        #expect(last == RegressionBand(levels: 5, failures: [], probe: "PROBE regression band=2 levels=5 failures=0"))
    }

    // MARK: L5

    @Test func clampingCorePassesEveryTierCheck() async throws {
        let fresh: TierCore = try await TierCore.prepare(seed: 0)
        var advanced: TierCore = try await TierCore.prepare(seed: 5)
        advanced.update(step: 0)
        let problems: [String] = try TierChecks.problems(start: fresh, cores: [("fresh", fresh), ("mid", advanced)],
                                                         tier: { $0.tier },
                                                         digest: { try CoreDriver<TierCore>.digest($0, domain: "t") },
                                                         save: { $0.save() })
        #expect(problems.isEmpty, "\(problems)")
    }

    @Test func unclampedTierIsNamed() async throws {
        let sample: SampleExperienceCore<NoFault> = try await SampleExperienceCore<NoFault>.prepare(seed: 0)
        #expect(TierChecks.clampProblems(sample, tier: { $0.tier })
                == ["tier -1 set -1, not 0", "tier 9 set 9, not 2"])
    }

    @Test func tierInTheStateIsNamed() async throws {
        typealias Faulty = SampleExperienceCore<TierChangesState>
        let core: Faulty = try await Faulty.prepare(seed: 0)
        let problems: [String] = try TierChecks.equalityProblems(
            cores: [("fresh", core)], tier: { $0.tier },
            digest: { try CoreDriver<Faulty>.digest($0, domain: "a99.contract-sample") },
            save: { try $0.snapshotPayload() })
        #expect(problems == ["fresh tier 1: digest", "fresh tier 1: save", "fresh tier 2: digest",
                             "fresh tier 2: save"])
    }
}
