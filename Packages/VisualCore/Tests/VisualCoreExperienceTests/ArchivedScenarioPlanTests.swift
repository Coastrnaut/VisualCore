// ArchivedScenarioPlanTests — feature R03-G02-10 T-R03G0210-002 (agent A) (FR-R03G0210-012; data-model.md §Archived
// scenario plan; contracts/api.md). The archived tables, the derived numbers, the fail-closed `init?` and Helix's
// R03-G01-10 titles reproduced byte for byte. Short and deterministic.
import Testing
@testable import VisualCoreExperience

@Suite struct ArchivedScenarioPlanTests {
    /// Harmonic Helix's 80 archived seeds (R03-G01-S001 … S080), verbatim from `HarmonicHelixScenarios`.
    private static let helixSeeds: [String] = [
        "518e0c5841c4", "0a572e213691", "01a4d24cac66", "ffdb6dea88c0", "96e0cd04a0e3", "aa26c85b94eb",
        "627ca5dcc639", "0a5aefb20a99", "ceea177756f9", "d6b00093d41a", "225a2ab32a97", "e3ebda31ee76",
        "bc7fd3915428", "72b21d4e7a29", "12148318c876", "e8cede9ef708", "1d1cc788b22b", "76df52309f7d",
        "6d7b5cb46cda", "cdb10410c777", "0e5ca831e9c5", "a3e4ebae6730", "78ef184a16cc", "d60275d14aee",
        "842ef6f86482", "0a65170dec7d", "e507f16b0cf2", "71d515be90f6", "fc4a0638703e", "70e6acbcba39",
        "aa6ae21eac8b", "24cd2118f995", "f60d0bea8745", "0b7fbc8fb4e1", "0b64a3df2cbc", "9991649ed735",
        "6771a1b0b98c", "3ecc27017656", "cdedf97853de", "4e5e48180e08", "fa2d9326ed0a", "d8df305dd7ba",
        "b2329abf8524", "f7f7385b2c0c", "85af45fff70b", "0e7f7275fe4a", "e0dd9dc4e3ff", "e5383d61eaf5",
        "3779e6efc981", "b0ca6f053ce6", "2888f4760762", "0c47eba71db9", "01a3b7df612b", "d5ed376763f2",
        "9f5015750c61", "339f23c00725", "5b59f896a765", "7eafdd522b88", "ab010b5a8c1f", "78560beba388",
        "1426d9dbbe68", "774063eea53a", "15d82926259f", "70148bdf52b4", "d6605e393f2a", "28dfbaeb8f03",
        "9791a96cc0de", "6eef38a378b6", "4463d0ad04db", "531d768816c0", "6b85b697344f", "74d6e97e4480",
        "7354ff8cdcba", "41a0a7faefe1", "8661b2cd5b72", "2809fa3de160", "ca711563e167", "dbfdd13bae74",
        "24f86ffbb62f", "7264b456fe4d",
    ]

    private static let zeroSeeds: [String] = Array(repeating: "000000000000", count: 80)

    @Test func tablesAndCountsMatchTheArchive() {
        #expect(ArchivedScenarioPlan.acceptanceRows == 80)
        #expect(ArchivedScenarioPlan.faultCases == 50)
        #expect(ArchivedScenarioPlan.reachableLevels == 5)
        #expect(ArchivedScenarioPlan.conditions.count == 12)
        #expect(ArchivedScenarioPlan.conditions.first == "Load/reset")
        #expect(ArchivedScenarioPlan.conditions.last == "iOS compatibility")
        #expect(ArchivedScenarioPlan.faultKinds.count == 25)
        #expect(ArchivedScenarioPlan.faultKinds.first == "EGL context recreation")
        #expect(ArchivedScenarioPlan.faultKinds.last == "long procedural scene")
    }

    @Test func namesAndNumbersFollowTheArchivedFormulas() {
        #expect(ArchivedScenarioPlan.padded(7, 3) == "007")
        #expect(ArchivedScenarioPlan.padded(1234, 3) == "1234")
        #expect(ArchivedScenarioPlan.acceptanceName(1) == "acceptance-01")
        #expect(ArchivedScenarioPlan.acceptanceName(80) == "acceptance-80")
        #expect(ArchivedScenarioPlan.faultName(50) == "fault-50")
        #expect(ArchivedScenarioPlan.archivedLevel(1) == 14)
        #expect(ArchivedScenarioPlan.faultArchivedLevel(1) == 18)
        #expect(ArchivedScenarioPlan.faultTicks(50) == 450)
        #expect(ArchivedScenarioPlan.faultTicks(-3) == 0)
        #expect(ArchivedScenarioPlan.analogLevel(6) == 1)
        #expect(ArchivedScenarioPlan.analogLevel(5) == 5)
        #expect(ArchivedScenarioPlan.condition(13) == "Load/reset")
        #expect(ArchivedScenarioPlan.faultKind(26) == "EGL context recreation")
    }

    @Test func derivedValuesStayInRange() {
        for number in 1...80 {
            let archived = ArchivedScenarioPlan.archivedLevel(number)
            let fault = ArchivedScenarioPlan.faultArchivedLevel(number)
            let analog = ArchivedScenarioPlan.analogLevel(number)
            #expect((1...100).contains(archived) && (1...100).contains(fault) && (1...5).contains(analog))
        }
    }

    @Test func initRefusesMalformedInput() {
        #expect(ArchivedScenarioPlan(gameCode: "R03-G02", levelPrefix: "rc", seeds: Self.zeroSeeds) != nil)
        let badCodes: [String] = ["R3-G02", "r03-g02", "R03G02", "R03-G0x", "R03-G022", ""]
        for code in badCodes {
            #expect(ArchivedScenarioPlan(gameCode: code, levelPrefix: "rc", seeds: Self.zeroSeeds) == nil)
        }
        let badPrefixes: [String] = ["", "Rc", "r1", "abcdefghi", "r-c"]
        for prefix in badPrefixes {
            #expect(ArchivedScenarioPlan(gameCode: "R03-G02", levelPrefix: prefix, seeds: Self.zeroSeeds) == nil)
        }
        let short: [String] = Array(Self.zeroSeeds.dropLast())
        #expect(ArchivedScenarioPlan(gameCode: "R03-G02", levelPrefix: "rc", seeds: short) == nil)
        var upper: [String] = Self.zeroSeeds
        upper[0] = "518E0C5841C4"
        #expect(ArchivedScenarioPlan(gameCode: "R03-G02", levelPrefix: "rc", seeds: upper) == nil)
        var notHex: [String] = Self.zeroSeeds
        notHex[79] = "00000000000g"
        #expect(ArchivedScenarioPlan(gameCode: "R03-G02", levelPrefix: "rc", seeds: notHex) == nil)
    }

    @Test func helixTitlesAreReproducedByteForByte() throws {
        let plan = try #require(ArchivedScenarioPlan(gameCode: "R03-G01", levelPrefix: "hh", seeds: Self.helixSeeds))
        #expect(plan.levelID(1) == "hh-001")
        #expect(plan.acceptanceTitle(1)
            == "R03-G01-S001 Load/reset: archived level 014, seed 518e0c5841c4, config group 1; runs on hh-001")
        #expect(plan.faultTitle(1)
            == "F001 EGL context recreation: archived level 018 after 9 fixed ticks, quality 1; runs on hh-001")
        #expect(plan.acceptanceTitle(81).contains(", seed ?, "))
    }
}
