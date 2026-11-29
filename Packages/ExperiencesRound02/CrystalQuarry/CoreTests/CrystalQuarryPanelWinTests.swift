// CrystalQuarryPanelWinTests — feature 534 (R02-G24-04) T-R02G2404-005. Every move without gestures: all 100 certified
// Crystal Quarry levels are won through panel actions only. The panel of features 533 and 534 is modelled by a small
// pure helper (`CrystalQuarryPanelModel`) that mirrors its controls (`CrystalQuarryControls`, `CrystalQuarryMirror`):
// the cell cursor opens on column 0, row 0 and moves one column or one row per press (Column −/+, Row −/+), clamped
// to the lattice (presentation only: no action, nothing spent, the digest unchanged); Plane − and Plane + send
// `plane.select [index]` of the plane before or after the selected one in the level's planes, clamped to them; Rotate
// sends `plane.rotate` (the first plane of the next cleavage direction); Split and Lift send `cell.split` and
// `cell.lift [column, row]` on the cursor's cell; Commit sends `quarry.commit`; Undo and Redo send `play.undo` and
// `play.redo`. The selected plane index is read from the adapter's play after every action, as the mirror reads it
// from the followed play; the cursor persists from one witness action to the next, as the panel's selection does.
// The real adapter `CrystalQuarryExperienceCore` is prepared from seed n − 1 for level n and driven through `apply`;
// the plan is the stored witness of docs/games/crystal-quarry/levels/NNN.witness.json. A witness `select` is reached
// by plane presses (odd-numbered levels step with Plane −/+ only; even-numbered levels press Rotate until the
// direction matches and then step with Plane −/+, so both plane paths are covered), each press one accepted action
// that spends nothing; a witness `split` or `lift` is cursor presses to its cell and its one button; the witness ends
// with Commit. After every witness action the witness's state digest and play fingerprint are reproduced; each level
// ends won with no more actions spent than its budget (exactly the witness's splits and lifts). The 100 levels run in
// 10 parameterized groups of 10. Panel Undo then Redo restore the adapter digests of every panel action exactly on
// levels 1, 50 and 100. Explicit types, plain loops. Modelled on ErosionPainterPanelWinTests (feature 524).
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreSimulation
@testable import CrystalQuarryCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, CrystalQuarry, the package,
/// Packages).
private let panelWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/crystal-quarry/levels", isDirectory: true)

/// The stored witness of level `number`, read with the witness decoder.
private func panelWitness(_ number: Int) throws -> CrystalQuarryWitness {
    let name: String = String(format: "%03d.witness.json", number)
    let data: Data = try Data(contentsOf: panelWitnessDirectory.appendingPathComponent(name))
    return try CrystalQuarryWitness.decode(data)
}

/// A pure model of the Crystal Quarry control panel: the selection its cell cursor moves and the buttons that turn it
/// into adapter actions. It mirrors the panel's controls (`CrystalQuarryControls`); it is not the panel itself.
struct CrystalQuarryPanelModel {
    /// The cursor's column (0 … width − 1).
    private(set) var column: Int = 0
    /// The cursor's row (0 … height − 1).
    private(set) var row: Int = 0
    /// The lattice's width.
    let width: Int
    /// The lattice's height.
    let height: Int
    /// The control presses that sent no action (cursor moves).
    private(set) var selectionPresses: Int = 0

    /// The panel showing `core`: the cursor on column 0, row 0.
    init(_ core: CrystalQuarryExperienceCore) {
        width = max(core.play.level.width, 1)
        height = max(core.play.level.height, 1)
    }

    /// An adapter action of `control` with `values`.
    static func action(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// "Column −" or "Column +": the cursor `step` columns over, clamped to the lattice; no action is sent.
    mutating func moveColumn(_ step: Int) {
        column = min(max(column + step, 0), width - 1)
        selectionPresses += 1
    }

    /// "Row −" or "Row +": the cursor `step` rows over, clamped to the lattice; no action is sent.
    mutating func moveRow(_ step: Int) {
        row = min(max(row + step, 0), height - 1)
        selectionPresses += 1
    }

    /// The index of the selected plane of `core`'s play in its level's planes (0 when not found), as the mirror
    /// reads it.
    static func planeIndex(_ core: CrystalQuarryExperienceCore) -> Int {
        core.play.level.planes.firstIndex(of: core.play.selected) ?? 0
    }

    /// The plane index `step` planes from the selected one of `core`, clamped to 0 ..< the level's plane count.
    static func plane(moved step: Int, core: CrystalQuarryExperienceCore) -> Int {
        let count: Int = max(core.play.level.planes.count, 1)
        return min(max(planeIndex(core) + step, 0), count - 1)
    }

    /// "Plane −" (`step` −1) or "Plane +" (`step` +1): `plane.select [index]` of the neighbouring plane.
    func planePress(_ step: Int, core: CrystalQuarryExperienceCore) -> ExperienceAction {
        Self.action("plane.select", [Double(Self.plane(moved: step, core: core))])
    }

    /// "Rotate": `plane.rotate`.
    func rotate() -> ExperienceAction { Self.action("plane.rotate") }

    /// The cursor's column and row as action values.
    var cellValues: [Double] { [Double(column), Double(row)] }

    /// "Split": one `cell.split [column, row]` on the cursor's cell.
    func split() -> ExperienceAction { Self.action("cell.split", cellValues) }

    /// "Lift": one `cell.lift [column, row]` on the cursor's cell.
    func lift() -> ExperienceAction { Self.action("cell.lift", cellValues) }

    /// "Commit": `quarry.commit`.
    func commit() -> ExperienceAction { Self.action("quarry.commit") }

    /// "Undo": `play.undo`.
    func undo() -> ExperienceAction { Self.action("play.undo") }

    /// "Redo": `play.redo`.
    func redo() -> ExperienceAction { Self.action("play.redo") }
}

@Suite struct CrystalQuarryPanelWinTests {
    typealias Core = CrystalQuarryExperienceCore
    typealias Panel = CrystalQuarryPanelModel

    /// What `arrangedThroughPanel` returns: the core, the panel, the witness and the adapter digests (the opening,
    /// then after each accepted panel action before the commit).
    struct Arranged {
        /// The adapter after the witness's planning actions.
        var core: Core
        /// The panel model after them.
        var panel: Panel
        /// The stored witness.
        let witness: CrystalQuarryWitness
        /// The adapter digests: the opening, then after each accepted panel action.
        let digests: [StateDigest]
    }

    /// The digest of `core` as the engine computes it.
    static func digest(_ core: Core) throws -> StateDigest {
        var builder: DigestBuilder = DigestBuilder(domain: Core.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish()
    }

    /// The witness state digest of `core`'s play.
    static func witnessDigest(_ core: Core) -> String {
        CrystalQuarryWitness.digest(plan: core.play.plan, selected: core.play.selected,
                                    spent: core.play.actionsSpent)
    }

    /// Moves the cursor to `cell` one press at a time; no press changes the digest.
    static func moveCursor(to cell: CrystalQuarryCell, core: Core, panel: inout Panel, number: Int) throws {
        #expect(cell.column >= 0 && cell.column < panel.width && cell.row >= 0 && cell.row < panel.height,
                "level \(number): a witness cell off the lattice the cursor can reach")
        let before: StateDigest = try digest(core)
        var guardPresses: Int = 0
        while panel.column != cell.column && guardPresses < 64 {
            panel.moveColumn(cell.column > panel.column ? 1 : -1)
            guardPresses += 1
        }
        while panel.row != cell.row && guardPresses < 128 {
            panel.moveRow(cell.row > panel.row ? 1 : -1)
            guardPresses += 1
        }
        #expect(panel.column == cell.column && panel.row == cell.row, "level \(number): cursor did not reach the cell")
        #expect(try digest(core) == before, "a cursor press changed the digest")
    }

    /// Applies one plane press `sent` (Plane −/+ or Rotate): accepted, nothing spent; its digest is appended.
    static func applyPlanePress(_ sent: ExperienceAction, core: inout Core, digests: inout [StateDigest],
                                number: Int) throws {
        let spent: Int = core.play.actionsSpent
        #expect(core.apply(sent) == .accepted, "level \(number): plane press \(sent.control) \(sent.values) refused")
        #expect(core.play.actionsSpent == spent, "level \(number): a plane press spent an action")
        digests.append(try digest(core))
    }

    /// Selects `plane` through plane presses: with `byRotate` Rotate until the selected direction is the plane's
    /// (bounded by the four directions), then Plane −/+ one index at a time until the plane is selected (bounded by
    /// the plane count). Each press sends exactly one `plane.select` or `plane.rotate`.
    static func selectThroughPanel(_ plane: CrystalQuarryPlane, core: inout Core, panel: Panel,
                                   digests: inout [StateDigest], number: Int, byRotate: Bool) throws {
        let planes: [CrystalQuarryPlane] = core.play.level.planes
        let target: Int = try #require(planes.firstIndex(of: plane), "level \(number): a witness plane not in the set")
        if byRotate {
            var rotations: Int = 0
            while core.play.selected.direction != plane.direction && rotations < CrystalQuarryCleavage.allCases.count {
                let sent: ExperienceAction = panel.rotate()
                #expect(sent.control == "plane.rotate" && sent.values.isEmpty)
                try applyPlanePress(sent, core: &core, digests: &digests, number: number)
                rotations += 1
            }
            #expect(core.play.selected.direction == plane.direction, "level \(number): Rotate missed the direction")
        }
        var steps: Int = 0
        while Panel.planeIndex(core) != target && steps < planes.count {
            let step: Int = target > Panel.planeIndex(core) ? 1 : -1
            let expected: Int = Panel.planeIndex(core) + step
            let sent: ExperienceAction = panel.planePress(step, core: core)
            #expect(sent.control == "plane.select" && sent.values == [Double(expected)])
            try applyPlanePress(sent, core: &core, digests: &digests, number: number)
            steps += 1
        }
        #expect(core.play.selected == plane, "level \(number): plane presses did not select the witness plane")
    }

    /// Prepares level `number` from seed `number − 1`, checks it is the stored witness's level and applies every
    /// witness planning action through the panel, checking the witness digest and fingerprint after each.
    static func arrangedThroughPanel(_ number: Int) async throws -> Arranged {
        let witness: CrystalQuarryWitness = try panelWitness(number)
        var core: Core = try await Core.prepare(seed: UInt64(number - 1))
        #expect(core.levelNumber == number)
        #expect(core.play.level.fingerprint == witness.level.fingerprint, "level \(number) differs from its witness")
        #expect(core.play.stage == .playing)
        var panel: Panel = Panel(core)
        #expect(witness.actions.last == .commit, "level \(number): the witness does not end with the commit")
        #expect(witness.digests.count == witness.actions.count)
        let offset: Int = witness.fingerprints.count - witness.actions.count
        #expect(offset >= 1)
        #expect(core.play.fingerprint == witness.fingerprints[offset - 1], "level \(number): opening fingerprint")
        var digests: [StateDigest] = [try digest(core)]
        let byRotate: Bool = number % 2 == 0
        var planning: Int = 0
        for index in 0..<(witness.actions.count - 1) {
            let witnessAction: CrystalQuarryAction = witness.actions[index]
            switch witnessAction {
            case let .select(plane):
                try selectThroughPanel(plane, core: &core, panel: panel, digests: &digests, number: number,
                                       byRotate: byRotate)
            case let .split(cell):
                try moveCursor(to: cell, core: core, panel: &panel, number: number)
                let sent: ExperienceAction = panel.split()
                #expect(sent.control == "cell.split" && sent.values == [Double(cell.column), Double(cell.row)])
                #expect(core.apply(sent) == .accepted, "level \(number) action \(index): split refused")
                planning += 1
                digests.append(try digest(core))
            case let .lift(cell):
                try moveCursor(to: cell, core: core, panel: &panel, number: number)
                let sent: ExperienceAction = panel.lift()
                #expect(sent.control == "cell.lift" && sent.values == [Double(cell.column), Double(cell.row)])
                #expect(core.apply(sent) == .accepted, "level \(number) action \(index): lift refused")
                planning += 1
                digests.append(try digest(core))
            case .rotate, .unsplit, .unlift, .commit:
                Issue.record("level \(number) action \(index): a witness action the plan does not hold")
            }
            #expect(core.play.actionsSpent == planning, "level \(number) action \(index): more than one action")
            #expect(witnessDigest(core) == witness.digests[index], "level \(number) action \(index): witness digest")
            #expect(core.play.fingerprint == witness.fingerprints[offset + index],
                    "level \(number) action \(index): witness fingerprint")
        }
        return Arranged(core: core, panel: panel, witness: witness, digests: digests)
    }

    /// The witness's planning actions (splits and lifts).
    static func planningCount(_ witness: CrystalQuarryWitness) -> Int {
        var count: Int = 0
        for action in witness.actions {
            switch action {
            case .split, .lift: count += 1
            case .select, .rotate, .unsplit, .unlift, .commit: break
            }
        }
        return count
    }

    /// Wins level `number` through panel actions only, within its budget.
    static func winThroughPanel(_ number: Int) async throws {
        var arranged: Arranged = try await arrangedThroughPanel(number)
        #expect(arranged.core.apply(arranged.panel.commit()) == .accepted)
        #expect(arranged.core.play.stage == .won, "level \(number) not won through the panel")
        #expect(arranged.core.outcome?.code == Core.wonCode)
        #expect(witnessDigest(arranged.core) == arranged.witness.digests.last)
        #expect(arranged.core.play.fingerprint == arranged.witness.fingerprints.last)
        #expect(arranged.core.play.actionsSpent == planningCount(arranged.witness))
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
}
