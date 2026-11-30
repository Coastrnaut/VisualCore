// StarlightSurveyorsPanelWinTests — feature 544 (R02-G25-04) T-R02G2504-005 (FR-R02G2504-011, 012; SC-R02G2504-005,
// 007, 008; clarification "panel parity"; research R21). Every move without gestures: all 100 certified Starlight
// Surveyors levels are won through panel actions only. The panel of features 543 and 544 is modelled by a small pure
// helper (`StarlightSurveyorsPanelModel`) that mirrors its controls (`StarlightSurveyorsControls`,
// `StarlightSurveyorsMirror`): one row of Turn − and Turn + per turnable gimbal of the level (the mirror's
// `turnableAxes`, ascending), each sending `gimbal.turn [axis, −1 or +1]`; Zoom − and Zoom + sending
// `zoom.step [−1 or +1]`; Lock and Unlock sending `checkpoint.lock` and `checkpoint.unlock`; Commit sending
// `alignment.commit`; Undo and Redo sending `play.undo` and `play.redo`; Next level sending `level.next`. Each button
// sends exactly one action; there is no selection state. The real adapter `StarlightSurveyorsExperienceCore` is
// prepared from seed n − 1 for level n (`levelNumber(forSeed:)` is `seed % 100 + 1`) and driven through `apply`; the
// plan is the stored witness of docs/games/starlight-surveyors/levels/NNN.witness.json, decoded with
// `StarlightSurveyorsWitness.decode`. A witness `turn` is its gimbal's Turn − or Turn + (only for a turnable gimbal,
// the rows the panel shows), a witness `zoom` is Zoom − or Zoom +, a witness `lock` is Lock, and the witness ends with
// Commit. After every witness action the witness's state digest (pose, locks and actions spent) and the play's
// fingerprint are reproduced; each level ends won with no more actions spent than its budget (exactly the witness's
// turns and zooms). The kernel's `lock` and `unlock` refusals (`r02-g25.action`) are reached through the panel: Unlock
// at every opening (none locked) and Lock once every checkpoint is locked before the commit, each changing nothing;
// on levels 1, 50 and 100 Lock and Unlock walk every checkpoint in and out to both refusals. The 100 levels run in 10
// parameterized groups of 10. Panel Undo then Redo restore the adapter digests of every panel action exactly on levels
// 1, 50 and 100. Explicit types, plain loops. Modelled on CrystalQuarryPanelWinTests (feature 534).
import Foundation
@testable import StarlightSurveyorsCore
import Testing
import VisualCoreExperience
import VisualCoreSimulation

/// The repository's witness directory, found from this file (five levels up: CoreTests, StarlightSurveyors, the
/// package, Packages).
private let panelWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/starlight-surveyors/levels", isDirectory: true)

/// The stored witness of level `number`, read with the witness decoder.
private func panelWitness(_ number: Int) throws -> StarlightSurveyorsWitness {
    let name: String = String(format: "%03d.witness.json", number)
    let data: Data = try Data(contentsOf: panelWitnessDirectory.appendingPathComponent(name))
    return try StarlightSurveyorsWitness.decode(data)
}

/// A pure model of the Starlight Surveyors control panel: the buttons it shows for a level and the adapter action each
/// sends. It mirrors the panel's controls (`StarlightSurveyorsControls`); it is not the panel itself.
struct StarlightSurveyorsPanelModel {
    /// The axes of the Turn rows the panel shows (the level's turnable gimbals, ascending).
    let turnableAxes: [Int]

    /// The panel showing `core`: one Turn row per turnable gimbal of its level.
    init(_ core: StarlightSurveyorsExperienceCore) {
        var axes: [Int] = []
        for axis in core.play.level.turnable { axes.append(axis.rawValue) }
        turnableAxes = axes.sorted()
    }

    /// An adapter action of `control` with `values`.
    static func action(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// Whether the panel shows the Turn row of `axis`.
    func showsTurnRow(_ axis: Int) -> Bool { turnableAxes.contains(axis) }

    /// "Turn X/Y/Z −" (`step` −1) or "Turn X/Y/Z +" (`step` +1): `gimbal.turn [axis, step]`.
    func turn(_ axis: Int, _ step: Int) -> ExperienceAction {
        Self.action("gimbal.turn", [Double(axis), Double(step)])
    }

    /// "Zoom −" (`step` −1) or "Zoom +" (`step` +1): `zoom.step [step]`.
    func zoom(_ step: Int) -> ExperienceAction { Self.action("zoom.step", [Double(step)]) }

    /// "Lock": `checkpoint.lock`.
    func lock() -> ExperienceAction { Self.action("checkpoint.lock") }

    /// "Unlock": `checkpoint.unlock`.
    func unlock() -> ExperienceAction { Self.action("checkpoint.unlock") }

    /// "Commit": `alignment.commit`.
    func commit() -> ExperienceAction { Self.action("alignment.commit") }

    /// "Undo": `play.undo`.
    func undo() -> ExperienceAction { Self.action("play.undo") }

    /// "Redo": `play.redo`.
    func redo() -> ExperienceAction { Self.action("play.redo") }

    /// "Next level": `level.next`.
    func nextLevel() -> ExperienceAction { Self.action("level.next") }
}

@Suite struct StarlightSurveyorsPanelWinTests {
    typealias Core = StarlightSurveyorsExperienceCore
    typealias Panel = StarlightSurveyorsPanelModel

    /// The kernel's reason code of a refused lock or unlock.
    static let actionCode: String = "r02-g25.action"

    /// What `arrangedThroughPanel` returns: the core, the panel, the witness and the adapter digests (the opening,
    /// then after each accepted panel action before the commit).
    struct Arranged {
        /// The adapter after the witness's turns, zooms and locks.
        var core: Core
        /// The panel model of the level.
        let panel: Panel
        /// The stored witness.
        let witness: StarlightSurveyorsWitness
        /// The adapter digests: the opening, then after each accepted panel action.
        let digests: [StateDigest]
    }

    /// The digest of `core` as the engine computes it.
    static func digest(_ core: Core) throws -> StateDigest {
        var builder: DigestBuilder = DigestBuilder(domain: Core.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish()
    }

    /// The witness state digest of `core`'s play (pose, locks, actions spent).
    static func witnessDigest(_ core: Core) -> String {
        let position: StarlightSurveyorsPuzzle.Position =
            StarlightSurveyorsPuzzle.Position(pose: core.play.pose, locks: core.play.locks,
                                              actionsSpent: core.play.actionsSpent)
        return StarlightSurveyorsWitness.digest(position)
    }

    /// Presses a panel button the kernel must refuse with `r02-g25.action`: nothing changes (digest, records, locks,
    /// actions spent).
    static func expectActionRefusal(_ sent: ExperienceAction, core: inout Core, number: Int, what: String) throws {
        let before: StateDigest = try digest(core)
        let records: Int = core.play.records.count
        let locks: Int = core.play.locks.count
        let spent: Int = core.play.actionsSpent
        let result: ActionResult = core.apply(sent)
        #expect(!result.isAccepted, "level \(number): \(what) accepted")
        #expect(result == .rejected(.rule(code: actionCode)), "level \(number): \(what) gave \(result.code)")
        #expect(try digest(core) == before, "level \(number): \(what) changed the digest")
        #expect(core.play.records.count == records, "level \(number): \(what) recorded something")
        #expect(core.play.locks.count == locks && core.play.actionsSpent == spent)
    }

    /// The panel action of witness action `action` (a turn on a shown Turn row, a zoom or a lock); nil for an unlock
    /// or a commit, which the witness plan never holds before its end.
    static func panelAction(_ action: StarlightSurveyorsAction, panel: Panel, number: Int) -> ExperienceAction? {
        switch action {
        case let .turn(axis, step):
            #expect(panel.showsTurnRow(axis.rawValue), "level \(number): a witness turn of a gimbal with no row")
            let sent: ExperienceAction = panel.turn(axis.rawValue, step.rawValue)
            #expect(sent.control == "gimbal.turn" && sent.values == [Double(axis.rawValue), Double(step.rawValue)])
            return sent
        case let .zoom(step):
            let sent: ExperienceAction = panel.zoom(step.rawValue)
            #expect(sent.control == "zoom.step" && sent.values == [Double(step.rawValue)])
            return sent
        case .lock:
            let sent: ExperienceAction = panel.lock()
            #expect(sent.control == "checkpoint.lock" && sent.values.isEmpty)
            return sent
        case .unlock, .commit:
            return nil
        }
    }

    /// Prepares level `number` from seed `number − 1`, checks it is the stored witness's level, presses Unlock
    /// (refused, none locked), applies every witness action but the commit through the panel, checking the witness
    /// digest and fingerprint after each, and presses Lock (refused, every checkpoint locked).
    static func arrangedThroughPanel(_ number: Int) async throws -> Arranged {
        let witness: StarlightSurveyorsWitness = try panelWitness(number)
        #expect(Core.levelNumber(forSeed: UInt64(number - 1)) == number)
        var core: Core = try await Core.prepare(seed: UInt64(number - 1))
        #expect(core.levelNumber == number)
        #expect(core.play.level.fingerprint == witness.level.fingerprint, "level \(number) differs from its witness")
        #expect(core.play.stage == .playing)
        let panel: Panel = Panel(core)
        #expect(!panel.turnableAxes.isEmpty)
        #expect(witness.actions.last == .commit, "level \(number): the witness does not end with the commit")
        #expect(witness.digests.count == witness.actions.count)
        let offset: Int = witness.fingerprints.count - witness.actions.count
        #expect(offset >= 1)
        #expect(core.play.fingerprint == witness.fingerprints[offset - 1], "level \(number): opening fingerprint")
        try expectActionRefusal(panel.unlock(), core: &core, number: number, what: "Unlock at the opening")
        var digests: [StateDigest] = [try digest(core)]
        var spending: Int = 0
        for index in 0..<(witness.actions.count - 1) {
            let witnessAction: StarlightSurveyorsAction = witness.actions[index]
            guard let sent = panelAction(witnessAction, panel: panel, number: number) else {
                Issue.record("level \(number) action \(index): a witness action the plan does not hold")
                continue
            }
            let spentBefore: Int = core.play.actionsSpent
            let result: ActionResult = core.apply(sent)
            #expect(result.isAccepted, "level \(number) action \(index): \(sent.control) refused \(result.code)")
            switch witnessAction {
            case .turn, .zoom:
                spending += 1
                #expect(core.play.actionsSpent == spentBefore + 1, "level \(number) action \(index): not one action")
            case .lock, .unlock, .commit:
                #expect(core.play.actionsSpent == spentBefore, "level \(number) action \(index): a lock spent")
            }
            digests.append(try digest(core))
            #expect(core.play.actionsSpent == spending, "level \(number) action \(index): actions spent")
            #expect(witnessDigest(core) == witness.digests[index], "level \(number) action \(index): witness digest")
            #expect(core.play.fingerprint == witness.fingerprints[offset + index],
                    "level \(number) action \(index): witness fingerprint")
        }
        #expect(core.play.locks.count == core.play.level.checkpoints.count, "level \(number): not every lock")
        try expectActionRefusal(panel.lock(), core: &core, number: number, what: "Lock with every checkpoint locked")
        return Arranged(core: core, panel: panel, witness: witness, digests: digests)
    }

    /// The witness's spending actions (turns and zooms).
    static func spendingCount(_ witness: StarlightSurveyorsWitness) -> Int {
        var count: Int = 0
        for action in witness.actions {
            switch action {
            case .turn, .zoom: count += 1
            case .lock, .unlock, .commit: break
            }
        }
        return count
    }

    /// Wins level `number` through panel actions only, within its budget.
    static func winThroughPanel(_ number: Int) async throws {
        var arranged: Arranged = try await arrangedThroughPanel(number)
        let commit: ExperienceAction = arranged.panel.commit()
        #expect(commit.control == "alignment.commit" && commit.values.isEmpty)
        #expect(arranged.core.apply(commit) == .accepted)
        #expect(arranged.core.play.stage == .won, "level \(number) not won through the panel")
        #expect(arranged.core.outcome?.code == Core.wonCode)
        #expect(witnessDigest(arranged.core) == arranged.witness.digests.last)
        #expect(arranged.core.play.fingerprint == arranged.witness.fingerprints.last)
        #expect(arranged.core.play.actionsSpent == spendingCount(arranged.witness))
        #expect(arranged.core.play.actionsSpent <= arranged.core.play.level.budget, "level \(number) over budget")
    }

    /// Levels 10 g + 1 … 10 g + 10 of group `group` (0 … 9).
    @Test(arguments: Array(0..<10))
    func panelWinsGroup(_ group: Int) async throws {
        for number in (group * 10 + 1)...(group * 10 + 10) {
            try await Self.winThroughPanel(number)
        }
    }

    /// Panel Undo walks back every panel action to the earlier digests exactly, and Redo forward to the later ones;
    /// nothing is left to undo at the opening or to redo at the end; the redone plan still wins on Commit.
    @Test(arguments: [1, 50, 100])
    func panelUndoRedoRestoresDigests(_ number: Int) async throws {
        var arranged: Arranged = try await Self.arrangedThroughPanel(number)
        let count: Int = arranged.digests.count - 1
        #expect(count > 0)
        for index in stride(from: count - 1, through: 0, by: -1) {
            #expect(arranged.core.apply(arranged.panel.undo()) == .accepted)
            #expect(try Self.digest(arranged.core) == arranged.digests[index], "undo \(index) of level \(number)")
        }
        #expect(arranged.core.apply(arranged.panel.undo()) != .accepted)
        #expect(try Self.digest(arranged.core) == arranged.digests[0])
        for index in 1...count {
            #expect(arranged.core.apply(arranged.panel.redo()) == .accepted)
            #expect(try Self.digest(arranged.core) == arranged.digests[index], "redo \(index) of level \(number)")
        }
        #expect(arranged.core.apply(arranged.panel.redo()) != .accepted)
        #expect(arranged.core.apply(arranged.panel.commit()) == .accepted)
        #expect(arranged.core.outcome?.code == Core.wonCode)
    }

    /// Lock and Unlock walk every checkpoint in and out at the opening pose: Unlock is refused with none locked, each
    /// Lock is accepted and spends nothing until every checkpoint is locked, then Lock is refused; each Unlock removes
    /// the last lock (refunding nothing) back to the opening digest, then Unlock is refused again.
    @Test(arguments: [1, 50, 100])
    func panelLockUnlockRefusals(_ number: Int) async throws {
        var core: Core = try await Core.prepare(seed: UInt64(number - 1))
        let panel: Panel = Panel(core)
        let checkpoints: Int = core.play.level.checkpoints.count
        #expect(checkpoints >= 1)
        let opening: StateDigest = try Self.digest(core)
        try Self.expectActionRefusal(panel.unlock(), core: &core, number: number, what: "Unlock with none locked")
        var digests: [StateDigest] = [opening]
        for locked in 1...checkpoints {
            #expect(core.apply(panel.lock()) == .accepted, "level \(number): Lock \(locked) refused")
            #expect(core.play.locks.count == locked && core.play.actionsSpent == 0)
            digests.append(try Self.digest(core))
        }
        try Self.expectActionRefusal(panel.lock(), core: &core, number: number,
                                     what: "Lock with every checkpoint locked")
        for locked in stride(from: checkpoints - 1, through: 0, by: -1) {
            #expect(core.apply(panel.unlock()) == .accepted, "level \(number): Unlock to \(locked) refused")
            #expect(core.play.locks.count == locked && core.play.actionsSpent == 0)
            #expect(try Self.digest(core) == digests[locked], "level \(number): Unlock to \(locked) digest")
        }
        #expect(try Self.digest(core) == opening)
        try Self.expectActionRefusal(panel.unlock(), core: &core, number: number, what: "Unlock after every unlock")
    }
}
