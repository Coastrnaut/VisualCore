// ErosionPainterPanelWinTests — feature 524 (R02-G23-04) T-R02G2304-005 (FR-R02G2304-011; SC-R02G2304-005; User
// Story 6). Every move without gestures: all 100 certified levels are won through panel actions only. The panel of
// features 523 and 524 is modelled by a small pure helper (`ErosionPainterPanelModel`) that mirrors its controls: the
// cell cursor opens on column 0, row 0 and moves one column or one row per press (Column −/+, Row −/+), clamped to the
// board (presentation only: no action, no action spent, the digest unchanged); Raise, Lower, Spillway, Rain and Clear
// rain send exactly one `cell.raise`, `cell.lower`, `cell.spillway`, `cell.rain` or `cell.clear [column, row]` on the
// cursor's cell; the tool buttons (Raise tool, Lower tool, Spillway tool, Rain tool; presentation only, raise at an
// opening) choose what "Apply at cursor" sends; "Inspect: none" and "Reset view" send nothing; "Run" sends
// `erosion.run`; Undo and Redo send `play.undo` and `play.redo`. The cursor persists from one witness action to the
// next, as the panel's selection does. The real adapter `ErosionPainterExperienceCore` is prepared from seed n − 1 for
// level n and driven through `apply`; the plan is the stored witness of docs/games/erosion-painter/levels/
// NNN.witness.json: each witness action as cursor presses to its cell and its one button (odd-numbered levels use the
// named buttons, even-numbered levels choose the tool and press "Apply at cursor", so both paths are covered), then
// Run.
// After every action the witness's state digest and play fingerprint are reproduced; each level ends won with no more
// actions spent than its budget (exactly the witness's arrangement actions). The 100 levels run in 20 parameterized
// groups of 5. Panel Undo then Redo restore the adapter digests of every arrangement action exactly. Explicit types,
// plain loops. Modelled on MyceliumArchitectPanelWinTests (feature 514).
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreSimulation
@testable import ErosionPainterCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, ErosionPainter, the package,
/// Packages).
private let panelWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/erosion-painter/levels", isDirectory: true)

/// The stored witness of level `number`, read with the witness decoder.
private func panelWitness(_ number: Int) throws -> ErosionPainterWitness {
    let name: String = String(format: "%03d.witness.json", number)
    let data: Data = try Data(contentsOf: panelWitnessDirectory.appendingPathComponent(name))
    return try ErosionPainterWitness.decode(data)
}

/// The terrain or rain tool of the panel model (presentation only), named as the adapter's controls.
enum ErosionPainterPanelTool: String, CaseIterable {
    /// Raise: `cell.raise`.
    case raise = "cell.raise"
    /// Lower: `cell.lower`.
    case lower = "cell.lower"
    /// Spillway: `cell.spillway`.
    case spillway = "cell.spillway"
    /// Rain: `cell.rain`.
    case rain = "cell.rain"
}

/// A pure model of the Erosion Painter control panel: the selection its cell cursor moves and the buttons that turn it
/// into adapter actions. It mirrors the panel's controls (`ErosionPainterControls`); it is not the panel itself.
struct ErosionPainterPanelModel {
    /// The cursor's column (0 … width − 1).
    private(set) var column: Int = 0
    /// The cursor's row (0 … height − 1).
    private(set) var row: Int = 0
    /// The board's width.
    let width: Int
    /// The board's height.
    let height: Int
    /// The control presses that sent no action (cursor moves, tool choices, presentation buttons).
    private(set) var selectionPresses: Int = 0
    /// The tool "Apply at cursor" uses (raise at an opening; presentation only).
    private(set) var tool: ErosionPainterPanelTool = .raise

    /// The panel showing `core`: the cursor on column 0, row 0, the raise tool.
    init(_ core: ErosionPainterExperienceCore) {
        width = max(core.play.level.width, 1)
        height = max(core.play.level.height, 1)
    }

    /// An adapter action of `control` with `values`.
    static func action(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// "Column −" or "Column +": the cursor `step` columns over, clamped to the board; no action is sent.
    mutating func moveColumn(_ step: Int) {
        column = min(max(column + step, 0), width - 1)
        selectionPresses += 1
    }

    /// "Row −" or "Row +": the cursor `step` rows over, clamped to the board; no action is sent.
    mutating func moveRow(_ step: Int) {
        row = min(max(row + step, 0), height - 1)
        selectionPresses += 1
    }

    /// A tool button: chooses `tool`; no action is sent.
    mutating func chooseTool(_ tool: ErosionPainterPanelTool) {
        self.tool = tool
        selectionPresses += 1
    }

    /// "Inspect: none" or "Reset view": presentation only; no action is sent.
    mutating func presentationPress() {
        selectionPresses += 1
    }

    /// The cursor's column and row as action values.
    var cellValues: [Double] { [Double(column), Double(row)] }

    /// A named cell button (Raise, Lower, Spillway, Rain): one action of `tool` on the cursor's cell.
    func press(_ tool: ErosionPainterPanelTool) -> ExperienceAction { Self.action(tool.rawValue, cellValues) }

    /// "Apply at cursor": one action of the chosen tool on the cursor's cell.
    func applyAtCursor() -> ExperienceAction { Self.action(tool.rawValue, cellValues) }

    /// "Clear rain": one `cell.clear [column, row]` on the cursor's cell.
    func clearRain() -> ExperienceAction { Self.action("cell.clear", cellValues) }

    /// "Run": `erosion.run`.
    func run() -> ExperienceAction { Self.action("erosion.run") }

    /// "Undo": `play.undo`.
    func undo() -> ExperienceAction { Self.action("play.undo") }

    /// "Redo": `play.redo`.
    func redo() -> ExperienceAction { Self.action("play.redo") }
}

@Suite struct ErosionPainterPanelWinTests {
    typealias Core = ErosionPainterExperienceCore
    typealias Panel = ErosionPainterPanelModel

    /// What `arrangedThroughPanel` returns: the core, the panel, the witness and the adapter digests (the opening,
    /// then after each arrangement action).
    struct Arranged {
        /// The adapter after the witness's arrangement actions.
        var core: Core
        /// The panel model after them.
        var panel: Panel
        /// The stored witness.
        let witness: ErosionPainterWitness
        /// The adapter digests: the opening, then after each arrangement action.
        let digests: [StateDigest]
    }

    /// The digest of `core` as the engine computes it.
    static func digest(_ core: Core) throws -> StateDigest {
        var builder = DigestBuilder(domain: Core.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish()
    }

    /// Moves the cursor to `cell` one press at a time; no press changes the digest.
    static func moveCursor(to cell: ErosionPainterCell, core: Core, panel: inout Panel, number: Int) throws {
        #expect(cell.column >= 0 && cell.column < panel.width && cell.row >= 0 && cell.row < panel.height,
                "level \(number): a witness cell off the board the cursor can reach")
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

    /// The tool and cell of witness action `action`, or nil for the run and the clear.
    static func toolAndCell(_ action: ErosionPainterAction)
        -> (tool: ErosionPainterPanelTool, cell: ErosionPainterCell)? {
        switch action {
        case let .raise(cell): return (.raise, cell)
        case let .lower(cell): return (.lower, cell)
        case let .spillway(cell): return (.spillway, cell)
        case let .rain(cell): return (.rain, cell)
        case .clearRain, .run: return nil
        }
    }

    /// The one panel action of witness action `action` (after moving the cursor), or nil for the run. With
    /// `byTool` a tool action is sent by choosing the tool and pressing "Apply at cursor".
    static func panelAction(for action: ErosionPainterAction, core: Core, panel: inout Panel, number: Int,
                            byTool: Bool) throws -> ExperienceAction? {
        if case let .clearRain(cell) = action {
            try moveCursor(to: cell, core: core, panel: &panel, number: number)
            let sent: ExperienceAction = panel.clearRain()
            #expect(sent.control == "cell.clear" && sent.values == [Double(cell.column), Double(cell.row)])
            return sent
        }
        guard let pair = toolAndCell(action) else { return nil }
        try moveCursor(to: pair.cell, core: core, panel: &panel, number: number)
        let sent: ExperienceAction
        if byTool {
            let before: StateDigest = try digest(core)
            panel.chooseTool(pair.tool)
            #expect(try digest(core) == before, "a tool choice changed the digest")
            sent = panel.applyAtCursor()
        } else {
            sent = panel.press(pair.tool)
        }
        #expect(sent.control == pair.tool.rawValue
                && sent.values == [Double(pair.cell.column), Double(pair.cell.row)])
        return sent
    }

    /// Prepares level `number` from seed `number − 1`, checks it is the stored witness's level and applies every
    /// witness arrangement action through the panel (one panel action each), checking the witness digest and
    /// fingerprint after each.
    static func arrangedThroughPanel(_ number: Int) async throws -> Arranged {
        let witness: ErosionPainterWitness = try panelWitness(number)
        var core: Core = try await Core.prepare(seed: UInt64(number - 1))
        #expect(core.levelNumber == number)
        #expect(core.play.level.fingerprint == witness.level.fingerprint, "level \(number) differs from its witness")
        #expect(core.play.stage == .playing)
        var panel: Panel = Panel(core)
        #expect(witness.actions.last == .run, "level \(number): the witness does not end with the run")
        let offset: Int = witness.fingerprints.count - witness.actions.count
        #expect(offset >= 1)
        #expect(core.play.fingerprint == witness.fingerprints[offset - 1], "level \(number): opening fingerprint")
        var digests: [StateDigest] = [try digest(core)]
        let byTool: Bool = number % 2 == 0
        for index in 0..<(witness.actions.count - 1) {
            let witnessAction: ErosionPainterAction = witness.actions[index]
            let sent: ExperienceAction? = try panelAction(for: witnessAction, core: core, panel: &panel,
                                                          number: number, byTool: byTool)
            let action: ExperienceAction = try #require(sent, "level \(number) action \(index): no panel action")
            #expect(core.apply(action) == .accepted, "level \(number) action \(index) refused")
            #expect(core.play.actionsSpent == index + 1, "level \(number) action \(index): more than one action")
            #expect(ErosionPainterWitness.digest(arrangement: core.play.arrangement, spent: core.play.actionsSpent)
                    == witness.digests[index], "level \(number) action \(index): witness digest")
            #expect(core.play.fingerprint == witness.fingerprints[offset + index],
                    "level \(number) action \(index): witness fingerprint")
            digests.append(try digest(core))
        }
        let before: StateDigest = try digest(core)
        panel.presentationPress()
        #expect(try digest(core) == before, "a presentation press changed the digest")
        return Arranged(core: core, panel: panel, witness: witness, digests: digests)
    }

    /// Wins level `number` through panel actions only, within its budget.
    static func winThroughPanel(_ number: Int) async throws {
        var arranged: Arranged = try await arrangedThroughPanel(number)
        let arrangementCount: Int = arranged.witness.actions.count - 1
        #expect(arranged.core.apply(arranged.panel.run()) == .accepted)
        #expect(arranged.core.play.stage == .won, "level \(number) not won through the panel")
        #expect(arranged.core.outcome?.code == Core.wonCode)
        #expect(arranged.core.play.fingerprint == arranged.witness.fingerprints.last)
        #expect(arranged.core.play.actionsSpent == arrangementCount)
        #expect(arranged.core.play.actionsSpent <= arranged.core.play.level.budget, "level \(number) over budget")
    }

    /// Levels 5 g + 1 … 5 g + 5 of group `group` (0 … 19).
    @Test(arguments: Array(0..<20))
    func panelWinsGroup(_ group: Int) async throws {
        for number in (group * 5 + 1)...(group * 5 + 5) {
            try await Self.winThroughPanel(number)
        }
    }

    /// Panel Undo walks back every arrangement action to the earlier digests exactly, and Redo forward to the later
    /// ones; nothing is left to undo at the opening or to redo at the end; the redone arrangement still wins on Run.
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
        #expect(arranged.core.apply(arranged.panel.run()) == .accepted)
        #expect(arranged.core.outcome?.code == Core.wonCode)
    }
}
