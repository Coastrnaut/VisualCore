// PresenterChecksMoveTests — feature R03-G07-10 T-R03G0710-031 (FR-R03G0710-012; converge round 1, the move-and-back
// lift). Proves `PresenterChecks.moveAndBack` on `KitPresenter` (ExperienceShellKitTests) over the sample core, seed 0:
// the marker starts at (13, 12); a `move` is accepted and adds one energy (part of the digest), so a step left and a
// step right return the marker but not the digest (a move is spent); `ping` is accepted and changes nothing; `tone 2`
// is out of range. The passing paths record nothing and close cleanly; a move back that changes nothing is recorded
// only when `spent` is asked; a refused move back is recorded with the games' text; a throwing `moves` ends the check
// before a host exists. Seed 0; small off-screen frames (the sample core does not tick on them); no sleep, no clock.
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreTestSupport

@Suite(.serialized) @MainActor struct PresenterChecksMoveTests {
    typealias Kit = ExperienceShellKit<KitPresenter>
    typealias Shell = ExperienceShell<KitPresenter>

    /// One cell left.
    static let left: Kit.Control = (control: "move", values: [-1, 0])
    /// One cell right.
    static let right: Kit.Control = (control: "move", values: [1, 0])
    /// An accepted control that changes nothing.
    static let ping: Kit.Control = (control: "ping", values: [])
    /// A tone out of its range 0 … 1: refused.
    static let loudTone: Kit.Control = (control: "tone", values: [2])

    /// A kit over `KitPresenter` whose issues go to `log`.
    func makeKit(_ log: KitIssueLog) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", levelID: { _ in "sample-1" }, record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> Shell in
                ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    /// The move toward the board's left edge and back, read from the open shell's core (the closure form's games).
    static func pair(_ shell: Shell) throws -> (move: Kit.Control, back: Kit.Control) {
        guard let core: SampleExperienceCore<NoFault> = shell.engine.core else {
            throw ExperienceShellKitFailure("the shell has no core")
        }
        return core.x > 0 ? (move: left, back: right) : (move: right, back: left)
    }

    /// A `moves` that finds no part to move.
    static func noPart(_ shell: Shell) throws -> (move: Kit.Control, back: Kit.Control) {
        throw ExperienceShellKitFailure("no adjustable part")
    }

    @Test func aStepAndAStepBackPassOnAnOpenShell() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let shell: Shell = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        let revision: Int = shell.port.revision
        try await PresenterChecks.moveAndBack(kit, shell: shell, host: host, move: Self.left, back: Self.right,
                                              spent: true, noun: "turn")
        #expect(log.texts == [])
        #expect(shell.port.revision == revision + 2, "one revision per accepted action")
        let core: SampleExperienceCore<NoFault> = try kit.core(shell)
        #expect(core.x == 13, "the marker is back")
        #expect(core.energy == 2, "both moves were spent")
        #expect(shell.state == .active, "the open form leaves the shell open")
        try kit.close(shell, host, label: "open form")
        #expect(log.texts == [])
    }

    @Test func theClosureFormOpensMovesAndClosesCleanly() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        try await PresenterChecks.moveAndBack(kit, spent: true, noun: "tune", label: "tune", moves: Self.pair)
        #expect(log.texts == [])
    }

    @Test func aMoveBackThatChangesNothingIsRecordedOnlyWhenSpentIsAsked() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let pinged: (move: Kit.Control, back: Kit.Control) = (move: Self.left, back: Self.ping)
        try await PresenterChecks.moveAndBack(kit, spent: false, noun: "turn", label: "unspent",
                                              moves: { _ in pinged })
        #expect(log.texts == [], "the spent check is skipped")
        try await PresenterChecks.moveAndBack(kit, spent: true, noun: "tune", label: "spent",
                                              moves: { _ in pinged })
        #expect(log.texts == ["the tune back changes the digest (a move is spent)"])
    }

    @Test func aRefusedMoveBackIsRecordedWithTheGamesText() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        let refused: (move: Kit.Control, back: Kit.Control) = (move: Self.left, back: Self.loudTone)
        try await PresenterChecks.moveAndBack(kit, spent: false, noun: "turn", label: "refused",
                                              moves: { _ in refused })
        #expect(log.texts.count == 2, "\(log.texts)")
        #expect(log.texts.first?.hasPrefix("the port's turn: ") == true, "\(log.texts)")
        #expect(log.texts.last?.hasPrefix("bare tone [2.0]: ") == true, "\(log.texts)")
    }

    @Test func aThrowingMovesEndsTheCheckBeforeAHost() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        await #expect(throws: ExperienceShellKitFailure("no adjustable part")) {
            try await PresenterChecks.moveAndBack(kit, spent: true, noun: "turn", label: "thrown", moves: Self.noPart)
        }
        #expect(log.texts == [])
    }
}
