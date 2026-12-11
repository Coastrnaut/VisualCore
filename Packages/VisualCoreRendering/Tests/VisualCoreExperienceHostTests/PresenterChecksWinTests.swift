// PresenterChecksWinTests — feature R03-G08-10 T-R03G0810-005 (agent B) (FR-R03G0810-012; research R2, lift C3;
// analysis A2). Proves `PresenterChecks.witnessWin` on `KitPresenter` (ExperienceShellKitTests) over the sample core,
// seed 0: the marker starts at (13, 12), the target is (4, 0); no test puzzle core. The witness is
// `ExperienceShellKitWinTests.witness(1)` (twelve `move` controls) plus `play.commit`; the sample declares no
// `play.commit`, so the test's `win` sends the moves without the commit through `kit.send`. The probe values give
// `level` "sample-1" and `solved` "true" exactly when the marker stands on the target. The passing call records
// nothing and returns the witness; a witness without the commit, a one-control witness, a win that misses the target
// and a wrong opening id are recorded with the games' texts; a throwing witness is rethrown before any shell (and so
// any host) exists. Seed 0; small off-screen frames (the sample core does not tick on them); no sleep, no clock.
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreTestSupport

@Suite(.serialized) @MainActor struct PresenterChecksWinTests {
    typealias Kit = ExperienceShellKit<KitPresenter>
    typealias Shell = ExperienceShell<KitPresenter>
    typealias Core = SampleExperienceCore<NoFault>

    /// The sample's one "level".
    static let openingID: String = "sample-1"
    /// The game's move phrase in "the witness <moves>: <count>".
    static let moves: String = "moves the marker at least once"
    /// The commit that ends a certified witness.
    static let commit: Kit.Control = (control: "play.commit", values: [])

    /// A kit over `KitPresenter` whose issues go to `log` and whose factory adds "make" to `made` per shell.
    func makeKit(_ log: KitIssueLog, made: KitIssueLog) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", levelID: { _ in "sample-1" },
            record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> Shell in
                made.add("make")
                return ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    /// The certified witness: the sample's twelve moves onto the target, then the commit.
    static func certified(_ number: Int) -> [Kit.Control] {
        ExperienceShellKitWinTests.witness(number) + [commit]
    }

    /// The witness without its commit.
    static func uncommitted(_ number: Int) -> [Kit.Control] {
        ExperienceShellKitWinTests.witness(number)
    }

    /// A witness of the commit alone.
    static func commitOnly(_ number: Int) -> [Kit.Control] {
        [commit]
    }

    /// A witness that cannot be built (the games' missing curriculum entry).
    static func missing(_ number: Int) throws -> [Kit.Control] {
        throw ExperienceShellKitFailure("no curriculum entry \(number)")
    }

    /// The probe values: level "sample-1", solved "true" exactly when the marker stands on the target.
    static func probeValues(_ core: Core) -> [String: String] {
        let onTarget: Bool = core.x == core.targetX && core.y == core.targetY
        return ["level": openingID, "solved": onTarget ? "true" : "false"]
    }

    /// The game's win: the first `count` moves of the witness (all twelve by default) through `kit.send`, without
    /// the commit the sample does not declare.
    func makeWin(_ kit: Kit, count: Int = 12) -> Kit.Win {
        { (shell: Shell, number: Int) throws in
            let moves: [Kit.Control] = Array(ExperienceShellKitWinTests.witness(number).prefix(count))
            kit.send(shell, moves, label: "win \(number)")
        }
    }

    @Test func theCertifiedWitnessWinsAndRecordsNothing() async throws {
        let log: KitIssueLog = KitIssueLog()
        let made: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, made: made)
        let returned: [Kit.Control] = try await PresenterChecks.witnessWin(
            kit, openingID: Self.openingID, moves: Self.moves, witness: Self.certified, win: makeWin(kit),
            probeValues: Self.probeValues)
        #expect(log.texts == [])
        #expect(made.texts == ["make"], "one shell")
        #expect(returned.count == 13, "twelve moves and the commit")
        #expect(returned.last?.control == "play.commit")
        #expect(returned.first?.control == "move" && returned.first?.values == [-1, -1])
    }

    @Test func aWitnessWithoutTheCommitIsRecorded() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, made: KitIssueLog())
        try await PresenterChecks.witnessWin(kit, openingID: Self.openingID, moves: Self.moves,
                                             witness: Self.uncommitted, win: makeWin(kit),
                                             probeValues: Self.probeValues)
        #expect(log.texts == ["the witness ends with the commit"])
    }

    @Test func aOneControlWitnessIsRecordedWithItsCount() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, made: KitIssueLog())
        try await PresenterChecks.witnessWin(kit, openingID: Self.openingID, moves: Self.moves,
                                             witness: Self.commitOnly, win: makeWin(kit),
                                             probeValues: Self.probeValues)
        #expect(log.texts == ["the witness \(Self.moves): 1"])
    }

    @Test func aWinThatMissesTheTargetRecordsSolvedFalse() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, made: KitIssueLog())
        try await PresenterChecks.witnessWin(kit, openingID: Self.openingID, moves: Self.moves,
                                             witness: Self.certified, win: makeWin(kit, count: 3),
                                             probeValues: Self.probeValues)
        #expect(log.texts == ["solved: false"])
    }

    @Test func aWrongOpeningIDRecordsTheLevelRead() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, made: KitIssueLog())
        try await PresenterChecks.witnessWin(kit, openingID: "sample-2", moves: Self.moves,
                                             witness: Self.certified, win: makeWin(kit),
                                             probeValues: Self.probeValues)
        #expect(log.texts == ["level: sample-1"])
    }

    @Test func aThrowingWitnessIsRethrownBeforeAnyShellExists() async throws {
        let log: KitIssueLog = KitIssueLog()
        let made: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log, made: made)
        let win: Kit.Win = makeWin(kit)
        await #expect(throws: ExperienceShellKitFailure("no curriculum entry 1")) {
            try await PresenterChecks.witnessWin(kit, openingID: Self.openingID, moves: Self.moves,
                                                 witness: Self.missing, win: win,
                                                 probeValues: Self.probeValues)
        }
        #expect(made.texts == [], "no shell was made, so no host exists")
        #expect(log.texts == [])
    }
}
