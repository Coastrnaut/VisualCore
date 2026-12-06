// ExperienceShellKitWinTests — feature R03-G06-10 T-R03G0610-004 (agent C) (FR-R03G0610-012; research R2, lift S5).
// Proves `ExperienceShellKit.curriculumEntry(_:_:)` and `ExperienceShellKit.win(_:_:solvedCode:witness:)` on the kit
// presenter of `ExperienceShellKitTests` (the sample core, seed 0: the marker starts at (13, 12), the target is
// (4, 0)). The sample has no levels, so `level.open` is refused with `action.unknown-control` and recorded with the
// games' "win n" label; the witness walks the marker onto the target (nine diagonal steps, then three down). An
// entry outside the curriculum and a witness that misses are recorded or thrown with the games' texts; the witness
// is asked for after `level.open` was sent. Seed 0; no frames; no sleep, no clock.
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreTestSupport

@Suite(.serialized) @MainActor struct ExperienceShellKitWinTests {
    typealias Kit = ExperienceShellKit<KitPresenter>
    typealias Shell = ExperienceShell<KitPresenter>

    /// The sample's solved outcome.
    static let solvedCode: String = "target-reached"
    /// The refusal of `level.open` by the sample, as the kit records it for level 1.
    static let openRefused: String = "win 1: level.open [1.0] gave action.unknown-control"

    /// A kit over `KitPresenter` whose issues go to `log`.
    func makeKit(_ log: KitIssueLog) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", levelID: { _ in "sample-1" }, record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> Shell in
                ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    /// The sample's witness from its start: nine steps (-1, -1), then three steps (0, -1).
    static func witness(_ number: Int) -> [Kit.Control] {
        var out: [Kit.Control] = []
        for _ in 0..<9 { out.append((control: "move", values: [-1, -1])) }
        for _ in 0..<3 { out.append((control: "move", values: [0, -1])) }
        return out
    }

    @Test func theCurriculumEntryIsOneBased() throws {
        let entries: [String] = ["first", "second", "third"]
        #expect(try Kit.curriculumEntry(entries, 1) == "first")
        #expect(try Kit.curriculumEntry(entries, 3) == "third")
    }

    @Test func anEntryOutsideTheCurriculumThrowsTheGamesText() {
        let entries: [Int] = [10, 20]
        for number in [0, 3, -1] {
            #expect(throws: ExperienceShellKitFailure("no curriculum entry \(number)")) {
                _ = try Kit.curriculumEntry(entries, number)
            }
        }
        #expect(throws: ExperienceShellKitFailure("no curriculum entry 1")) {
            _ = try Kit.curriculumEntry([Int](), 1)
        }
    }

    @Test func theWinOpensTheLevelThenPlaysTheWitness() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        var asked: [Int] = []
        try kit.win(shell, 1, solvedCode: Self.solvedCode, witness: { (number: Int) -> [Kit.Control] in
            asked.append(number)
            return Self.witness(number)
        })
        #expect(asked == [1])
        #expect(log.texts == [Self.openRefused], "only the sample's refusal of level.open")
        #expect(shell.engine.outcome?.code == Self.solvedCode)
        let bare: String = try await kit.bareDigest(Self.witness(1))
        #expect(try kit.digest(shell) == bare, "the witness went through the shell")
    }

    @Test func aWitnessThatMissesRecordsTheOutcome() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        try kit.win(shell, 1, solvedCode: Self.solvedCode, witness: { _ in [(control: "move", values: [-1, 0])] })
        #expect(log.texts == [Self.openRefused, "win 1: outcome none"])

        let refused: KitIssueLog = KitIssueLog()
        let other: Kit = makeKit(refused)
        let second: Shell = try await other.open()
        try other.win(second, 2, solvedCode: Self.solvedCode, witness: { _ in [(control: "move", values: [0, 0])] })
        #expect(refused.texts == ["win 2: level.open [2.0] gave action.unknown-control",
                                  "win 2: move [0.0, 0.0] gave action.rule.sample.no-move",
                                  "win 2: outcome none"])
    }

    @Test func theWitnessIsAskedForAfterTheLevelOpenWasSent() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        #expect(throws: ExperienceShellKitFailure("no curriculum entry 101")) {
            try kit.win(shell, 101, solvedCode: Self.solvedCode, witness: { (number: Int) -> [Kit.Control] in
                _ = try Kit.curriculumEntry([Int](repeating: 0, count: 100), number)
                return []
            })
        }
        #expect(log.texts == ["win 101: level.open [101.0] gave action.unknown-control"])
    }
}
