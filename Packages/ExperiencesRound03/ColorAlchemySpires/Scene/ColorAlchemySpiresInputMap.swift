// ColorAlchemySpiresInputMap — feature R03-G05-06 T-R03G0506-020, T-R03G0506-022, T-R03G0506-024 (agent D)
// (FR-R03G0506-004, 007 … 010; SC-R03G0506-004, 005; clarification 2; research D6, D7, D11; data-model.md
// §SpireKeyCommand, §Accessibility elements; contract specs/r03-g05-06-touch-and-spatial-interaction/contracts/
// interaction.md §ColorAlchemySpiresScene). The non-touch paths of the controller and its fixed English text table:
//   - `SpireKeyCommand`, the closed set of keyboard commands, and its key table as plain data (`SceneKeyBinding` rows;
//     the iOS input view maps them to `UIKeyCommand`s): arrows move over the grid, Tab / ⇧Tab next or previous plinth,
//     B / ⇧B next or previous beam, digits 1 … 6 arm kind d − 1, Return place, Delete lift, Escape clear, ⌘Z undo,
//     ⇧⌘Z redo, ⌘R restart, Space check, 0 reset view (14 command kinds, 22 rows);
//   - the command handling: every path ends in the same `.place` / `.lift` as a touch (one move each), so a keyboard
//     or VoiceOver intent costs the moves of the same touch intent; an arrow with no cell selected selects cell 0; a
//     digit above the tray's kind count K does nothing (a digit of a kind with none left arms it, so its place reaches
//     the rules and is refused with `trayEmpty`); Return with nothing armed or no cell selected does nothing; Delete
//     with no plinth selected does nothing; a place or lift while the level is solved or failed announces the
//     level-ended text instead;
//   - `controls(level:state:armed:)`: per cell in row-major order one element (id c; a plinth adjustable, a rock or a
//     fixed spire static), per tray kind one button (id 300 + k), per beam one static element (id 100 + b);
//   - the readings (research D11, clarification 2): colour-free, every row, column, level, beam and kind numbered from
//     1, hues spoken as "hue h + 1"; a beam's word "holds" or "differs" is `ColorAlchemySpiresField.beamHolds`, its
//     arrival the judge's (the last hue of the trace) and its need the beam's target;
//   - `rejected(_:action:state:)` and the refusal table of research D11 on the shared `SceneAnnouncements`
//     (`staleTick`: cue `none`, no text).
// R03-G06-06 T-R03G0606-037 (agent P2): the four action names, their lookup and the five history key rows come from the
// shared `SceneHistoryCommand` through ``ColorAlchemySpiresInputMap/history`` (same names, keys and order); the digits
// arm a kind, not a place, so `SteppedDrag.place` does not apply.
// Pure and deterministic: no clock, no randomness, no UIKit.
// R03-G08-06 T-R03G0806-007 (research D8, lift M2): reset view takes "had the orbit moved" from the shared
// `CarryGesture.resetView()` (same value as reading `orbit.isMoved` first).
import ColorAlchemySpiresCore
import VisualCoreMath
import VisualCoreScenes

/// The keyboard commands of Color Alchemy Spires (research D6, data-model.md §SpireKeyCommand).
///
/// Range: fourteen kinds; `move` carries a unit step (dx, dy) from the table and `arm(d)` a digit 1 … 6 (any value is
/// accepted: a step leaving the grid or a digit naming no kind does nothing). Cost: O(1). Deterministic.
public enum SpireKeyCommand: Sendable, Equatable, Hashable {
    /// Move the selected cell by `dx` columns (east +) and `dy` rows (south +), no wrap (arrows); with no cell
    /// selected, select cell 0. The new cell's reading is announced.
    case move(dx: Int, dy: Int)
    /// Select the next plinth in row-major order (Tab), wrapping; from no cell selected, the first.
    case nextPlinth
    /// Select the previous plinth in row-major order (Shift-Tab), wrapping; from no cell selected, the last.
    case previousPlinth
    /// Select and read the next beam in level order (B), wrapping; from no beam selected, the first.
    case nextBeam
    /// Select and read the previous beam in level order (Shift-B), wrapping; from no beam selected, the last.
    case previousBeam
    /// Arm tray kind d − 1 for the digit d (1 … 6); a digit above the tray's kind count does nothing.
    case arm(Int)
    /// Send `.place` of the armed kind on the selected cell (Return).
    case place
    /// Send `.lift` of the selected plinth (Delete, Backspace).
    case lift
    /// Disarm the armed kind, else clear the selection (Escape).
    case clear
    /// Send `.undo` (⌘Z, the "Undo" action).
    case undo
    /// Send `.redo` (⇧⌘Z, the "Redo" action).
    case redo
    /// Send `.restart` (⌘R, the "Restart" action).
    case restart
    /// Send `.commit` (Space, the "Check" action).
    case check
    /// Reset the camera to the authored view (0, the shared "Reset view" action).
    case resetView
}

/// The key table, the accessibility controls and the fixed texts of Color Alchemy Spires (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform.
public enum ColorAlchemySpiresInputMap {
    /// The named action of a plinth element that lifts its top disc: "Lift top disc".
    public static let liftAction: String = "Lift top disc"
    /// The named action of every element that sends undo: "Undo".
    public static let undoAction: String = SceneHistoryCommand.undoAction
    /// The named action of every element that sends redo: "Redo".
    public static let redoAction: String = SceneHistoryCommand.redoAction
    /// The named action of every element that sends restart: "Restart".
    public static let restartAction: String = SceneHistoryCommand.restartAction
    /// The named action of every element that sends commit: "Check".
    public static let checkAction: String = SceneHistoryCommand.checkAction
    /// The refusal text of a rock: "Rocks hold no discs".
    public static let rockText: String = "Rocks hold no discs"
    /// The refusal text of a fixed spire (and of a drag on one): "Fixed spires cannot change".
    public static let fixedText: String = "Fixed spires cannot change"
    /// The refusal text of a full stack: "That plinth is full".
    public static let fullText: String = "That plinth is full"
    /// The refusal text of a lift from an empty stack: "That plinth is empty".
    public static let emptyText: String = "That plinth is empty"
    /// The highest arming digit: 6 (a tray holds at most 6 kinds).
    static let maxDigit: Int = 6
    /// The key input of Delete (Backspace): U+0008.
    static let deleteInput: String = "\u{8}"

    /// The key table (data-model.md §SpireKeyCommand), 22 rows: →, ←, ↑, ↓, Tab, ⇧Tab, B, ⇧B, 1 … 6, Return, Delete,
    /// Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0. Inputs are the four `SceneKeyInput` arrows, "\t", "b", "1" … "6", "\r",
    /// "\u{8}", `SceneKeyInput.escape`, "z", "r", " " and "0".
    ///
    /// Range: 22 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<SpireKeyCommand>] = {
        var rows: [SceneKeyBinding<SpireKeyCommand>] = [
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .move(dx: 1, dy: 0)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .move(dx: -1, dy: 0)),
            SceneKeyBinding(input: SceneKeyInput.upArrow, modifiers: [], command: .move(dx: 0, dy: -1)),
            SceneKeyBinding(input: SceneKeyInput.downArrow, modifiers: [], command: .move(dx: 0, dy: 1)),
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextPlinth),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousPlinth),
            SceneKeyBinding(input: "b", modifiers: [], command: .nextBeam),
            SceneKeyBinding(input: "b", modifiers: [.shift], command: .previousBeam),
        ]
        for digit in 1...maxDigit {
            rows.append(SceneKeyBinding(input: String(digit), modifiers: [], command: .arm(digit)))
        }
        rows += [
            SceneKeyBinding(input: "\r", modifiers: [], command: .place),
            SceneKeyBinding(input: deleteInput, modifiers: [], command: .lift),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clear),
        ]
        return rows + history.bindings
    }()

    /// The five history commands of the shared kit (R03-G06-06 T-R03G0606-037): undo, redo, restart, check and reset
    /// view; their key rows ⌘Z, ⇧⌘Z, ⌘R, Space and 0 end ``bindings``.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    static let history: SceneHistoryCommandMap<SpireKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)`).
    ///
    /// Range: any input. Cost: O(table rows) = O(22). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> SpireKeyCommand? {
        SceneKeyBinding<SpireKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    /// The command of an element's shared named action ("Undo", "Redo", "Restart", "Check"), or nil for any other
    /// name ("Lift top disc" is handled per element).
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public static func command(action name: String) -> SpireKeyCommand? {
        history.command(action: name) // R03-G06-06 T-R03G0606-037: `SceneHistoryCommand.named`
    }

    // MARK: - Accessibility controls

    /// The accessibility controls (FR-R03G0506-008, research D7), cells in row-major order, then tray kinds, then
    /// beams:
    ///   - plinth c: id c, label ``cellLabel(_:level:)``, value ``cellValue(_:level:state:)`` plus "; to place: kind
    ///     <k + 1>" while kind k is armed, kind `.adjustable`, actions "Lift top disc" (only while it holds discs),
    ///     "Undo", "Redo", "Restart", "Check";
    ///   - rock or fixed spire c: id c, the same label and value, kind `.staticElement`, actions "Undo", "Redo",
    ///     "Restart", "Check";
    ///   - tray kind k: id 300 + k, label ``kindLabel(_:level:)``, value ``kindValue(_:level:state:armed:)``, kind
    ///     `.button`, the four shared actions;
    ///   - beam b: id 100 + b, label ``beamLabel(_:level:)``, value ``beamState(_:level:stacks:)``, kind
    ///     `.staticElement`, the four shared actions.
    /// A state of another level gives the values of the level's start stacks. The frames come from
    /// `SceneControls.elements` over ``ColorAlchemySpiresPicking/elementPickables(_:level:)``.
    ///
    /// Range: at most 36 + 6 + 12 = 54 controls. Cost: O(cells · (heights + pairs)) plus one trace per beam.
    /// Deterministic.
    public static func controls(level: ColorAlchemySpiresLevel, state: ColorAlchemySpiresState,
                                armed: Int?) -> [ObjectControl] {
        let shown: ColorAlchemySpiresState = shownState(level: level, state: state)
        let shared: [String] = SceneHistoryCommand.actionNames // R03-G06-06 T-R03G0606-037
        let conflicts: [SpireConflict] = ColorAlchemySpiresField.conflicts(level, stacks: shown.stacks)
        var list: [ObjectControl] = []
        for cell in 0..<level.cells.count {
            var value: String = cellValue(cell, level: level, stacks: shown.stacks, conflicts: conflicts)
            let control: ObjectControl?
            if level.cells[cell].kind == .plinth {
                if let kind = armed, kind >= 0, kind < level.tray.count { value += "; to place: kind \(kind + 1)" }
                let lift: [String] = shown.stacks.cells[cell].isEmpty ? [] : [liftAction]
                control = try? ObjectControl(id: cell, label: cellLabel(cell, level: level), value: value,
                                             kind: .adjustable, actions: lift + shared)
            } else {
                control = try? ObjectControl(id: cell, label: cellLabel(cell, level: level), value: value,
                                             kind: .staticElement, actions: shared)
            }
            if let control { list.append(control) }
        }
        for kind in 0..<level.tray.count {
            if let control = try? ObjectControl(id: ColorAlchemySpiresPicking.trayElementBase + kind,
                                                label: kindLabel(kind, level: level),
                                                value: kindValue(kind, level: level, state: shown, armed: armed),
                                                kind: .button, actions: shared) {
                list.append(control)
            }
        }
        for beam in 0..<level.beams.count {
            if let control = try? ObjectControl(id: ColorAlchemySpiresPicking.beamBase + beam,
                                                label: beamLabel(beam, level: level),
                                                value: beamState(beam, level: level, stacks: shown.stacks),
                                                kind: .staticElement, actions: shared) {
                list.append(control)
            }
        }
        return list
    }

    // MARK: - Texts

    /// The spoken label of cell `cell` (research D11): "Plinth row r column c", "Rock row r column c" or "Fixed spire
    /// row r column c" with r and c numbered from 1; "Cell <cell + 1>" for an index outside the level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func cellLabel(_ cell: Int, level: ColorAlchemySpiresLevel) -> String {
        // R03-G05-07: the wording has one owner, the Core sentence name (status sentences and hints use it too).
        SpireGuideFeedback.capitalized(SpireGuideFeedback.cellName(cell, level: level))
    }

    /// The spoken value of cell `cell` at the state's stacks (research D11), groups joined by "; ": the stack bottom to
    /// top ("kind a, kind b", kinds numbered from 1) or "empty"; for a plinth then "n free" (heights − discs); then,
    /// for each same-height conflict naming the cell, "clashes with row r column c at level h" (the other cell, h
    /// numbered from 1). A rock is "empty". A state of another level gives the start stacks; an index outside the
    /// level gives "".
    ///
    /// Range: any index. Cost: O(pairs · heights). Deterministic.
    public static func cellValue(_ cell: Int, level: ColorAlchemySpiresLevel,
                                 state: ColorAlchemySpiresState) -> String {
        let stacks: SpireStacks = shownState(level: level, state: state).stacks
        return cellValue(cell, level: level, stacks: stacks,
                         conflicts: ColorAlchemySpiresField.conflicts(level, stacks: stacks))
    }

    /// The beam clause of cell `cell` at `stacks` (R03-G05-07, clarification 4, research D11): "beams: " and, for every
    /// beam whose line contains the cell (row beams of its row, column beams of its column) in beam order, "b enters
    /// hue x, leaves hue y" joined by "; ", with b numbered from 1, x the hue of `ColorAlchemySpiresField.trace` before
    /// the cell (the beam's source for the line's first cell) and y the trace's hue after it, both as raw value + 1. A
    /// rock, or a stack too low for the beam, leaves with the hue it entered with. "" when no beam crosses the cell,
    /// for an index outside the level or for stacks of another board size. ``cellValue(_:level:state:)`` appends it as
    /// its last group.
    ///
    /// Range: any index. Cost: O(beams · line length). Deterministic.
    public static func beamPassages(_ cell: Int, level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> String {
        guard cell >= 0, cell < level.cells.count, stacks.cells.count == level.cells.count,
              level.grid.contains(cell) else { return "" }
        var entries: [String] = []
        for beam in 0..<level.beams.count {
            let light: SpireBeam = level.beams[beam]
            let line: [Int] = light.axis == .row ? level.grid.rowCells(light.index)
                                                 : level.grid.columnCells(light.index)
            guard let position = line.firstIndex(of: cell) else { continue }
            let trace: [HueStep] = ColorAlchemySpiresField.trace(level, stacks: stacks, beam: beam)
            guard position < trace.count else { continue }
            let enters: HueStep = position == 0 ? light.source : trace[position - 1]
            let leaves: HueStep = trace[position]
            entries.append("\(beam + 1) enters hue \(enters.rawValue + 1), leaves hue \(leaves.rawValue + 1)")
        }
        return entries.isEmpty ? "" : "beams: " + entries.joined(separator: "; ")
    }

    /// The announced reading of cell `cell` (FR-R03G0506-004): ``cellLabel(_:level:)``, ": ", then the value of
    /// ``cellValue(_:level:state:)`` at `stacks`, for example "Plinth row 2 column 3: kind 1, kind 4; 1 free".
    ///
    /// Range: any index; stacks of another board size read as the level's start. Cost: O(pairs · heights).
    /// Deterministic.
    public static func cellReading(_ cell: Int, level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> String {
        let used: SpireStacks = stacks.cells.count == level.cells.count ? stacks : level.startStacks
        return cellLabel(cell, level: level) + ": "
            + cellValue(cell, level: level, stacks: used,
                        conflicts: ColorAlchemySpiresField.conflicts(level, stacks: used))
    }

    /// The spoken label of beam `beam` (research D11): "Beam b, row r west to east, level h" or "Beam b, column c north
    /// to south, level h", all numbered from 1; "Beam <beam + 1>" for an index outside the level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func beamLabel(_ beam: Int, level: ColorAlchemySpiresLevel) -> String {
        guard beam >= 0, beam < level.beams.count else { return "Beam \(beam + 1)" }
        let light: SpireBeam = level.beams[beam]
        let line: String = light.axis == .row ? "row \(light.index + 1) west to east"
                                              : "column \(light.index + 1) north to south"
        return "Beam \(beam + 1), " + line + ", level \(light.height + 1)"
    }

    /// The state words of beam `beam` at `stacks` (clarification 2): "arrives hue a, needs hue t, holds" or "…,
    /// differs", with a the judge's arrival (the last hue of `ColorAlchemySpiresField.trace`, or the source for an
    /// empty line) and t the target, both as raw value + 1, and the word from `ColorAlchemySpiresField.beamHolds`
    /// (the value the drawing's beam uniforms use; equal to `judgement.matches[beam]`). Stacks of another board size
    /// read as the level's start; an index outside the level gives "".
    ///
    /// Range: any index. Cost: O(line length). Deterministic.
    public static func beamState(_ beam: Int, level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> String {
        guard beam >= 0, beam < level.beams.count else { return "" }
        let used: SpireStacks = stacks.cells.count == level.cells.count ? stacks : level.startStacks
        let light: SpireBeam = level.beams[beam]
        let arrival: HueStep = ColorAlchemySpiresField.trace(level, stacks: used, beam: beam).last ?? light.source
        let word: String = ColorAlchemySpiresField.beamHolds(level, beam: beam, stacks: used) ? "holds" : "differs"
        return "arrives hue \(arrival.rawValue + 1), needs hue \(light.target.rawValue + 1), " + word
    }

    /// The announced reading of beam `beam` (spec US3 AC3): ``beamLabel(_:level:)``, ": ", then
    /// ``beamState(_:level:stacks:)``, for example "Beam 2, row 1 west to east, level 1: arrives hue 4, needs hue 7,
    /// differs". An index outside the level gives "Beam <beam + 1>".
    ///
    /// Range: any index. Cost: O(line length). Deterministic.
    public static func beamReading(_ beam: Int, level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> String {
        guard beam >= 0, beam < level.beams.count else { return "Beam \(beam + 1)" }
        return beamLabel(beam, level: level) + ": " + beamState(beam, level: level, stacks: stacks)
    }

    /// The spoken label of tray kind `kind` (research D11): "Kind k, s sides, turns hue by t" with k = kind + 1, s the
    /// glyph's side count (`ColorAlchemySpiresSceneCompiler.sides(kind:)`, kind + 3) and t the kind's transfer
    /// (1 … 11); "Kind <kind + 1>" for an index outside the tray.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func kindLabel(_ kind: Int, level: ColorAlchemySpiresLevel) -> String {
        guard kind >= 0, kind < level.tray.count else { return "Kind \(kind + 1)" }
        return "Kind \(kind + 1), \(ColorAlchemySpiresSceneCompiler.sides(kind: kind)) sides, turns hue by "
            + "\(level.tray[kind].transfer)"
    }

    /// The spoken value of tray kind `kind` (research D11): "n left" with n the state's tray count (at least 0),
    /// followed by ", armed" when `armed` is this kind. A state of another level gives the start tray; an index
    /// outside the tray gives "".
    ///
    /// Range: any index. Cost: O(1) (O(cells · heights) for a state of another level). Deterministic.
    public static func kindValue(_ kind: Int, level: ColorAlchemySpiresLevel, state: ColorAlchemySpiresState,
                                 armed: Int?) -> String {
        guard kind >= 0, kind < level.tray.count else { return "" }
        let left: [Int] = shownState(level: level, state: state).trayLeft
        let count: Int = kind < left.count ? max(0, left[kind]) : 0
        return "\(count) left" + (armed == kind ? ", armed" : "")
    }

    /// The announcement of a refusal (research D11), or nil for `staleTick` (a caller timing fault): rock "Rocks hold
    /// no discs"; fixedSpire "Fixed spires cannot change"; stackFull "That plinth is full"; stackEmpty "That plinth is
    /// empty"; trayEmpty "Kind <kind + 1>: none left" (the shared "not possible" text without a kind in the tray);
    /// budgetExhausted the shared no-moves text; levelEnded the shared solved text (``ColorAlchemySpiresInteraction/
    /// rejected(_:action:state:)`` uses ``levelEndedText(_:)`` of the state's status instead); nothingToUndo and
    /// nothingToRedo the shared texts; unknownControl and unknownKind the shared "not possible" text. `cell` is not
    /// needed by any text and is accepted for symmetry with the cue.
    ///
    /// Range: every reason. Cost: O(1). Deterministic.
    public static func refusalText(_ reason: SpireRejectReason, cell: Int?, kind: Int?,
                                   level: ColorAlchemySpiresLevel) -> String? {
        switch reason {
        case .rock: return rockText
        case .fixedSpire: return fixedText
        case .stackFull: return fullText
        case .stackEmpty: return emptyText
        case .trayEmpty:
            guard let kind, kind >= 0, kind < level.tray.count else { return SceneAnnouncements.notPossible }
            return "Kind \(kind + 1): none left"
        case .budgetExhausted: return SceneAnnouncements.noMovesLeft
        case .levelEnded: return SceneAnnouncements.solved
        case .nothingToUndo: return SceneAnnouncements.nothingToUndo
        case .nothingToRedo: return SceneAnnouncements.nothingToRedo
        case .staleTick: return nil
        case .unknownControl, .unknownKind: return SceneAnnouncements.notPossible
        }
    }

    /// The level-ended text: the shared out-of-moves text for any failed status, else the shared solved text
    /// (`SceneAnnouncements.levelEnded(failed:)`, R03-G06-06 lift L4).
    ///
    /// Range: any status. Cost: O(1). Deterministic.
    public static func levelEndedText(_ status: SpireStatus) -> String {
        let failed: Bool
        if case .failed = status { failed = true } else { failed = false }
        return SceneAnnouncements.levelEnded(failed: failed)
    }

    // MARK: - Helpers

    /// "row r column c" of an in-grid cell, numbered from 1. Cost: O(1).
    static func position(_ cell: Int, level: ColorAlchemySpiresLevel) -> String {
        "row \(level.grid.row(of: cell) + 1) column \(level.grid.column(of: cell) + 1)"
    }

    /// The value of ``cellValue(_:level:state:)`` at `stacks` (one stack per cell) with the board's `conflicts`.
    /// Cost: O(conflicts + heights).
    static func cellValue(_ cell: Int, level: ColorAlchemySpiresLevel, stacks: SpireStacks,
                          conflicts: [SpireConflict]) -> String {
        guard cell >= 0, cell < level.cells.count, cell < stacks.cells.count, level.grid.contains(cell) else {
            return ""
        }
        let kind: SpireCellKind = level.cells[cell].kind
        let passages: String = beamPassages(cell, level: level, stacks: stacks)
        if kind == .rock { return passages.isEmpty ? "empty" : "empty; " + passages }
        let stack: [Int] = stacks.cells[cell]
        var groups: [String] = []
        if stack.isEmpty {
            groups.append("empty")
        } else {
            var discs: [String] = []
            for disc in stack { discs.append("kind \(disc + 1)") }
            groups.append(discs.joined(separator: ", "))
        }
        if kind == .plinth { groups.append("\(max(0, level.heights - stack.count)) free") }
        for conflict in conflicts where conflict.pair.first == cell || conflict.pair.second == cell {
            let other: Int = conflict.pair.first == cell ? conflict.pair.second : conflict.pair.first
            guard level.grid.contains(other) else { continue }
            groups.append("clashes with " + position(other, level: level) + " at level \(conflict.height + 1)")
        }
        if !passages.isEmpty { groups.append(passages) }
        return groups.joined(separator: "; ")
    }

    /// `state` when it belongs to `level` (fingerprint, one stack per cell, one count per kind), else the level's start
    /// state. Cost: O(1), or O(cells · heights + kinds) for the start state.
    static func shownState(level: ColorAlchemySpiresLevel,
                           state: ColorAlchemySpiresState) -> ColorAlchemySpiresState {
        if state.levelFingerprint == level.fingerprint, state.stacks.cells.count == level.cells.count,
           state.trayLeft.count == level.tray.count {
            return state
        }
        let stacks: SpireStacks = level.startStacks
        return ColorAlchemySpiresState(levelFingerprint: level.fingerprint, stacks: stacks,
                                       trayLeft: ColorAlchemySpiresField.trayLeft(level, stacks: stacks),
                                       movesSpent: 0, lastTick: 0, status: .playing)
    }
}

extension ColorAlchemySpiresInteraction {
    // MARK: - Commands

    /// Applies one keyboard command with the play state and the caller's tick for any action (research D6; the file
    /// header of ``ColorAlchemySpiresInputMap``).
    ///
    /// Cell, beam, arming, place and lift commands need a state of this level (a state of another level clears the
    /// selection and the armed kind and changes nothing else). Moves, Tab and ⇧Tab select a cell and announce its
    /// reading; B and ⇧B select a beam and announce its reading; a digit arms its kind (nothing above K); Return sends
    /// `.place(cell:kind:)` of the armed kind on the selected cell (nothing without both); Delete sends `.lift(cell:)`
    /// of the selected plinth (nothing for no cell, a rock or a fixed spire); Escape disarms, else clears the
    /// selection; undo, redo, restart and check send their action; 0 resets the view. While the level is solved or
    /// failed, Return and Delete announce the level-ended text instead of sending. Every command first ends a carry or
    /// press in progress, whose release then sends nothing (R03-G18-06 T-R03G1806-012).
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(cells) plus one reading. Deterministic.
    public mutating func command(_ command: SpireKeyCommand, state: ColorAlchemySpiresState,
                                 tick: Int) -> SpireInteractionOutput {
        session.forget()
        lastState = state
        lastTick = tick
        let usable: Bool = consistent(state)
        if usable { observe(state) } else { clearForeign() }
        switch command {
        case .move(let dx, let dy):
            guard usable, !level.cells.isEmpty else { return output() }
            var next: Int = 0
            if case .cell(let current) = selection, level.grid.contains(current) {
                let row: Int = level.grid.row(of: current) + dy
                let column: Int = level.grid.column(of: current) + dx
                next = level.grid.index(row: row, column: column) ?? current
            }
            return selectCell(next, state: state)
        case .nextPlinth, .previousPlinth:
            let order: [Int] = (0..<level.cells.count).filter { (cell: Int) -> Bool in level.isBuildable(cell) }
            guard usable, let first = order.first, let last = order.last else { return output() }
            var next: Int = command == .nextPlinth ? first : last
            if case .cell(let current) = selection {
                if command == .nextPlinth {
                    next = order.first { (cell: Int) -> Bool in cell > current } ?? first
                } else {
                    next = order.last { (cell: Int) -> Bool in cell < current } ?? last
                }
            }
            return selectCell(next, state: state)
        case .nextBeam, .previousBeam:
            var current: Int?
            if case .beam(let beam) = selection { current = beam }
            guard usable, let next = SceneSelectionCycle.next(count: level.beams.count, current: current,
                                                              forward: command == .nextBeam) else { return output() }
            selection = .beam(next)
            return output(feedback: [.announce(ColorAlchemySpiresInputMap.beamReading(next, level: level,
                                                                                      stacks: state.stacks))])
        case .arm(let digit):
            guard usable, digit >= 1, digit <= level.tray.count else { return output() }
            armed = digit - 1
            return output()
        case .place:
            guard usable, let kind = armed, case .cell(let cell) = selection else { return output() }
            return placeOrExplain(cell: cell, kind: kind, state: state, tick: tick)
        case .lift:
            guard usable, case .cell(let cell) = selection, level.isBuildable(cell) else { return output() }
            return liftOrExplain(cell: cell, state: state, tick: tick)
        case .clear:
            if armed != nil { armed = nil } else { selection = nil }
            return output()
        case .undo:
            return output(actions: [.undo(tick: tick)])
        case .redo:
            return output(actions: [.redo(tick: tick)])
        case .restart:
            return output(actions: [.restart(tick: tick)])
        case .check:
            return output(actions: [.commit(tick: tick)])
        case .resetView:
            let moved: Bool = session.gesture.resetView() // R03-G08-06 lift M2: whether the orbit had moved
            return output(cameraChanged: moved)
        }
    }

    // MARK: - Accessibility

    /// Performs an accessibility action on element `id` (research D7; ids: cell c, beam 100 + b, tray kind 300 + k):
    ///   - plinth c: increment / decrement select c and choose the kind to place (the armed kind) among the kinds with
    ///     discs left, in kind order, wrapping: increment from no armed kind among them gives the first, decrement the
    ///     last (no kind left: nothing); activate sends `.place(cell: c, kind: armed)` when a kind is armed (the
    ///     level-ended text when solved or failed), else selects c and announces its reading; "Lift top disc" selects
    ///     c and sends `.lift(cell: c)` (the level-ended text when solved or failed);
    ///   - rock or fixed spire c: activate selects it and announces its reading;
    ///   - beam b: activate selects it and announces its reading;
    ///   - tray kind k: activate disarms k when armed, flashes `flashTray` with "Kind k: none left" when none is left,
    ///     else arms k;
    ///   - "Undo", "Redo", "Restart", "Check" on any element and the container's reset view go through
    ///     ``command(_:state:tick:)``.
    /// Any other action, name or id does nothing. A state of another level clears the selection and the armed kind
    /// and only the four shared actions and reset view still act. Every action first ends a carry or press in progress,
    /// whose release then sends nothing (R03-G18-06 T-R03G1806-012).
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: ColorAlchemySpiresState,
                                       tick: Int) -> SpireInteractionOutput {
        session.forget()
        lastState = state
        lastTick = tick
        switch action {
        case .resetView:
            return command(.resetView, state: state, tick: tick)
        case .named(let name):
            if let shared = ColorAlchemySpiresInputMap.command(action: name) {
                return command(shared, state: state, tick: tick)
            }
            let usable: Bool = consistent(state)
            if usable { observe(state) } else { clearForeign() }
            guard usable, name == ColorAlchemySpiresInputMap.liftAction, level.isBuildable(id) else {
                return output()
            }
            selection = .cell(id)
            return liftOrExplain(cell: id, state: state, tick: tick)
        case .activate, .increment, .decrement:
            let usable: Bool = consistent(state)
            if usable { observe(state) } else { clearForeign() }
            guard usable else { return output() }
            return elementAction(action, id: id, state: state, tick: tick)
        }
    }

    /// The activate, increment and decrement paths of ``accessibility(_:control:state:tick:)`` for a state of this
    /// level. Cost: O(kinds) plus one reading. Deterministic.
    mutating func elementAction(_ action: ControlAction, id: Int, state: ColorAlchemySpiresState,
                                tick: Int) -> SpireInteractionOutput {
        let beamBase: Int = ColorAlchemySpiresPicking.beamBase
        let trayBase: Int = ColorAlchemySpiresPicking.trayElementBase
        if id >= 0, id < level.cells.count {
            let plinth: Bool = level.isBuildable(id)
            switch action {
            case .increment, .decrement:
                guard plinth else { return output() }
                selection = .cell(id)
                cycleArmed(up: action == .increment, state: state)
                return output()
            default:
                if plinth, let kind = armed {
                    selection = .cell(id)
                    return placeOrExplain(cell: id, kind: kind, state: state, tick: tick)
                }
                return selectCell(id, state: state)
            }
        }
        guard action == .activate else { return output() }
        if id >= beamBase, id - beamBase < level.beams.count {
            selection = .beam(id - beamBase)
            return output(feedback: [.announce(ColorAlchemySpiresInputMap.beamReading(id - beamBase, level: level,
                                                                                      stacks: state.stacks))])
        }
        if id >= trayBase, id - trayBase < level.tray.count {
            let kind: Int = id - trayBase
            if armed == kind {
                armed = nil
                return output()
            }
            guard kind < state.trayLeft.count, state.trayLeft[kind] > 0 else {
                return output(feedback: noneLeft(kind))
            }
            armed = kind
            return output()
        }
        return output()
    }

    /// Moves the armed kind to the next (`up`) or previous kind with discs left, wrapping; from no armed kind among
    /// them, the first (up) or the last (`SceneSelectionCycle.next(in:current:forward:)`, R03-G06-06 lift L3). No kind
    /// left: nothing changes. Cost: O(kinds).
    mutating func cycleArmed(up: Bool, state: ColorAlchemySpiresState) {
        let kinds: [Int] = (0..<level.tray.count).filter { (kind: Int) -> Bool in
            kind < state.trayLeft.count && state.trayLeft[kind] > 0
        }
        guard let next = SceneSelectionCycle.next(in: kinds, current: armed, forward: up) else { return }
        armed = next
    }

    // MARK: - Refusals

    /// The feedback for an action the rules refused (research D11): the refusal's cue (as `ColorAlchemySpiresPlay`
    /// gives it; `none` for staleTick, levelEnded, nothingToUndo and nothingToRedo) with the action's cell and kind
    /// (each nil when the action names none or it lies outside the level), then the announcement when the reason has
    /// one (``ColorAlchemySpiresInputMap/refusalText(_:cell:kind:level:)``; levelEnded uses
    /// ``ColorAlchemySpiresInputMap/levelEndedText(_:)`` of `state.status`). Nothing is retried and nothing changes:
    /// the output carries no action and the current selection, armed kind and carry.
    ///
    /// Range: any refusal, action and state. Cost: O(1). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: ColorAlchemySpiresAction,
                         state: ColorAlchemySpiresState) -> SpireInteractionOutput {
        var cell: Int? = nil
        var kind: Int? = nil
        switch action {
        case .place(let index, let disc, _):
            cell = index >= 0 && index < level.cells.count ? index : nil
            kind = disc >= 0 && disc < level.tray.count ? disc : nil
        case .lift(let index, _):
            cell = index >= 0 && index < level.cells.count ? index : nil
        case .undo, .redo, .restart, .commit:
            break
        }
        var feedback: [SpireFeedback] = [.cue(rejection.cue, cell: cell, kind: kind)]
        let text: String?
        if rejection.reason == .levelEnded {
            text = ColorAlchemySpiresInputMap.levelEndedText(state.status)
        } else {
            text = ColorAlchemySpiresInputMap.refusalText(rejection.reason, cell: cell, kind: kind, level: level)
        }
        if let text { feedback.append(.announce(text)) }
        return output(feedback: feedback)
    }

    // MARK: - Helpers

    /// Selects cell `cell` and announces its reading at the state's stacks. Cost: O(pairs · heights).
    mutating func selectCell(_ cell: Int, state: ColorAlchemySpiresState) -> SpireInteractionOutput {
        selection = .cell(cell)
        return output(feedback: [.announce(ColorAlchemySpiresInputMap.cellReading(cell, level: level,
                                                                                  stacks: shownStacks(state)))])
    }

    /// `.place(cell:kind:)` at `tick`, or the level-ended text while the level is solved or failed. Cost: O(1).
    func placeOrExplain(cell: Int, kind: Int, state: ColorAlchemySpiresState,
                        tick: Int) -> SpireInteractionOutput {
        if Self.hasEnded(state.status) {
            return output(feedback: [.announce(ColorAlchemySpiresInputMap.levelEndedText(state.status))])
        }
        return output(actions: [.place(cell: cell, kind: kind, tick: tick)])
    }

    /// `.lift(cell:)` at `tick`, or the level-ended text while the level is solved or failed. Cost: O(1).
    func liftOrExplain(cell: Int, state: ColorAlchemySpiresState, tick: Int) -> SpireInteractionOutput {
        if Self.hasEnded(state.status) {
            return output(feedback: [.announce(ColorAlchemySpiresInputMap.levelEndedText(state.status))])
        }
        return output(actions: [.lift(cell: cell, tick: tick)])
    }
}
