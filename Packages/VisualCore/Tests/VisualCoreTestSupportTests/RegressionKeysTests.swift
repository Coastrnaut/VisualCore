// RegressionKeysTests — feature R03-G05-09 T-R03G0509-003 (agent G) (research D9, lifts M4, M5): the shared
// regression-test fixtures (`RegressionExpect.pair`, `parts(_:level:)`, `digestAlterationProblems`) on a test-only
// curriculum of the games' shape, and `FootprintCycles.isolatedKey(game:)` against the literal switch each of Harmonic
// Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix spells today (written out by hand) and the one
// Color Alchemy Spires is planned to use. Synthetic digests only. No clock, no random source, no file access.
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

/// One entry of the test curriculum: its index and level id.
private struct KeysEntry: Equatable {
    let index: Int
    let level: String
}

/// A curriculum of the round-three games' shape; its digest is the level ids joined (enough to change with them).
private struct KeysCurriculum: RegressionCurriculum, Equatable {
    let id: String
    let seed: UInt64
    let entries: [KeysEntry]
    let rejections: [String: Int]

    var digest: String {
        var text: String = id
        for entry in entries { text += "|" + entry.level }
        return text
    }

    init(id: String, seed: UInt64, entries: [KeysEntry], rejections: [String: Int]) {
        self.id = id
        self.seed = seed
        self.entries = entries
        self.rejections = rejections
    }
}

/// The games' check shape: the digest failure when `digest` differs from the catalog's own, then `extra`.
private func keysCheck(_ catalog: KeysCurriculum, digest: String,
                       extra: [RegressionFailure] = []) -> [RegressionFailure] {
    var failures: [RegressionFailure] = extra
    if digest != catalog.digest { failures.append(RegressionExpect.digestFailure) }
    failures.sort()
    return failures
}

/// The parts the test checker may name.
private let keysParts: [String] = ["budget", "digest", "target", "witness"]

@Suite struct RegressionKeysTests {
    // MARK: - M5

    @Test func isolatedKeysEqualTheGamesLiterals() {
        let names: [String] = ["harmonic-archipelago", "prism-symphony", "ripple-clockwork", "harmonic-helix",
                               "color-alchemy-spires"]
        let literals: [String] = ["HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED", "PRISM_SYMPHONY_MEMORY_ISOLATED",
                                  "RIPPLE_CLOCKWORK_MEMORY_ISOLATED", "HARMONIC_HELIX_MEMORY_ISOLATED",
                                  "COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED"]
        for index in 0..<names.count {
            #expect(FootprintCycles.isolatedKey(game: names[index]) == literals[index], "\(names[index])")
        }
        #expect(FootprintCycles.isolatedSuffix == "_MEMORY_ISOLATED")
        #expect(FootprintCycles.isolatedKey(game: "Game 2.b") == "GAME_2_B_MEMORY_ISOLATED")
        #expect(FootprintCycles.isolatedKey(game: "") == "_MEMORY_ISOLATED")
    }

    // MARK: - M4: pair and parts

    @Test func pairKeepsTheShippedIdentity() {
        let shipped: KeysCurriculum = KeysCurriculum(
            id: "keys-catalog", seed: 41, entries: [KeysEntry(index: 0, level: "kk-001"),
                                                    KeysEntry(index: 1, level: "kk-002"),
                                                    KeysEntry(index: 2, level: "kk-003")],
            rejections: ["unsolvable": 3])
        let altered: KeysEntry = KeysEntry(index: 2, level: "kk-003x")
        let copy: KeysCurriculum = RegressionExpect.pair(altered, shipped.entries[1], shipped: shipped)
        #expect(copy.id == "keys-catalog" && copy.seed == 41 && copy.rejections == ["unsolvable": 3])
        #expect(copy.entries == [altered, shipped.entries[1]])
        #expect(copy.digest == "keys-catalog|kk-003x|kk-002")
    }

    @Test func partsListOneLevelInOrder() {
        let failures: [RegressionFailure] = [RegressionFailure(level: "catalog", part: "digest"),
                                             RegressionFailure(level: "ha-001", part: "target"),
                                             RegressionFailure(level: "ha-001", part: "tunes"),
                                             RegressionFailure(level: "ha-002", part: "witness")]
        #expect(RegressionExpect.parts(failures, level: "ha-001") == ["target", "tunes"])
        #expect(RegressionExpect.parts(failures, level: "ha-002") == ["witness"])
        #expect(RegressionExpect.parts(failures, level: "ha-003").isEmpty)
        #expect(RegressionExpect.parts([], level: "ha-001").isEmpty)
    }

    // MARK: - M4: the digest alteration

    @Test func aNamedDigestAlterationHasNoProblem() {
        let copy: KeysCurriculum = KeysCurriculum(id: "keys", seed: 1, entries: [KeysEntry(index: 0, level: "kk-001"),
                                                                                  KeysEntry(index: 1, level: "kk-002")],
                                                  rejections: [:])
        #expect(RegressionExpect.digestFailure.text == "level catalog digest")
        #expect(RegressionExpect.digestFailure == RegressionFailure(level: RegressionCheck.catalogItem,
                                                                    part: RegressionCheck.digestPart))
        var wrongs: [String] = []
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            copy, parts: keysParts, check: { (catalog: KeysCurriculum, wrong: String) -> [RegressionFailure] in
                wrongs.append(wrong)
                return keysCheck(catalog, digest: wrong)
            })
        #expect(problems.isEmpty, "\(problems)")
        #expect(wrongs == [RegressionExpect.flippedDigest(copy.digest)])
        #expect(wrongs.first != copy.digest)
    }

    @Test func anUnnamedOrNoisyAlterationIsReported() {
        let copy: KeysCurriculum = KeysCurriculum(id: "keys", seed: 1, entries: [KeysEntry(index: 0, level: "kk-001")],
                                                  rejections: [:])
        // A checker that also names a level part.
        let noisy: [String] = RegressionExpect.digestAlterationProblems(
            copy, parts: keysParts, check: { (catalog: KeysCurriculum, wrong: String) -> [RegressionFailure] in
                keysCheck(catalog, digest: wrong, extra: [RegressionFailure(level: "kk-001", part: "budget")])
            })
        #expect(noisy == ["failures: [\"level catalog digest\", \"level kk-001 budget\"]"])
        // A checker that misses the digest.
        let silent: [String] = RegressionExpect.digestAlterationProblems(
            digest: copy.digest, parts: keysParts, check: { (_: String) -> [RegressionFailure] in [] })
        #expect(silent == ["failures: []"])
        // A part outside `parts` is a shape problem (the failure itself is the right one).
        let unknown: [String] = RegressionExpect.digestAlterationProblems(
            digest: "abc0", parts: ["witness"], check: { (_: String) -> [RegressionFailure] in
                [RegressionExpect.digestFailure]
            })
        #expect(unknown == ["unknown part digest"])
    }
}
