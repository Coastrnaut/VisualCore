// SceneHistoryCommandTests — feature R03-G06-06 T-R03G0606-037 (agent P2) (FR-R03G0606-012, FR-R03G0606-007;
// contract specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The shared history commands: the
// four action names and their order, `named(_:)` exact and case-sensitive with "Reset view" giving nil, the five key
// rows in table order, and a game map: commands, named actions, the reverse lookup and the bindings carried onto a
// game enum with inputs, modifiers and order unchanged. Fixed inputs only, plain loops and explicit types (CI
// type-check rule).
import Testing
@testable import VisualCoreScenes

@Suite struct SceneHistoryCommandTests {
    /// A stand-in game command enum with extra cases around the five history ones.
    private enum GameCommand: Sendable, Equatable {
        case next
        case place(Int)
        case undo
        case redo
        case restart
        case check
        case resetView
    }

    private static let map: SceneHistoryCommandMap<GameCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    // MARK: - Names

    @Test func actionNamesAreFixedAndOrdered() {
        #expect(SceneHistoryCommand.actionNames == ["Undo", "Redo", "Restart", "Check"])
        #expect(SceneHistoryCommand.undo.actionName == "Undo")
        #expect(SceneHistoryCommand.redo.actionName == "Redo")
        #expect(SceneHistoryCommand.restart.actionName == "Restart")
        #expect(SceneHistoryCommand.check.actionName == "Check")
        #expect(SceneHistoryCommand.resetView.actionName == nil)
    }

    @Test func namedRoundTripsEveryActionName() {
        for history in SceneHistoryCommand.allCases {
            guard let name = history.actionName else { continue }
            #expect(SceneHistoryCommand.named(name) == history, "\(name)")
        }
    }

    @Test func namedRefusesOtherNames() {
        let others: [String] = ["Reset view", "undo", "UNDO", "", "Check ", "Faster", "Lift top disc"]
        for name in others {
            #expect(SceneHistoryCommand.named(name) == nil, "\(name)")
        }
    }

    @Test func rawValuesAreCaseNames() {
        let expected: [String] = ["undo", "redo", "restart", "check", "resetView"]
        #expect(SceneHistoryCommand.allCases.map(\.rawValue) == expected)
    }

    // MARK: - Keys

    @Test func bindingsAreTheFiveRowsInOrder() {
        let rows: [SceneKeyBinding<SceneHistoryCommand>] = SceneHistoryCommand.bindings
        #expect(rows.count == 5)
        let inputs: [String] = ["z", "z", "r", " ", "0"]
        let modifiers: [SceneKeyModifiers] = [[.command], [.shift, .command], [.command], [], []]
        let commands: [SceneHistoryCommand] = [.undo, .redo, .restart, .check, .resetView]
        for index in 0..<min(rows.count, 5) {
            #expect(rows[index].input == inputs[index], "row \(index)")
            #expect(rows[index].modifiers == modifiers[index], "row \(index)")
            #expect(rows[index].command == commands[index], "row \(index)")
        }
    }

    @Test func keyPressesMatchExactly() {
        let rows: [SceneKeyBinding<SceneHistoryCommand>] = SceneHistoryCommand.bindings
        #expect(SceneKeyBinding.command(in: rows, input: "z", modifiers: [.command]) == .undo)
        #expect(SceneKeyBinding.command(in: rows, input: "z", modifiers: [.shift, .command]) == .redo)
        #expect(SceneKeyBinding.command(in: rows, input: "r", modifiers: [.command]) == .restart)
        #expect(SceneKeyBinding.command(in: rows, input: " ", modifiers: []) == .check)
        #expect(SceneKeyBinding.command(in: rows, input: "0", modifiers: []) == .resetView)
        #expect(SceneKeyBinding.command(in: rows, input: "z", modifiers: []) == nil)
        #expect(SceneKeyBinding.command(in: rows, input: "r", modifiers: []) == nil)
        #expect(SceneKeyBinding.command(in: rows, input: "0", modifiers: [.command]) == nil)
    }

    // MARK: - Game map

    @Test func mapGivesTheGameCommands() {
        #expect(Self.map.command(.undo) == .undo)
        #expect(Self.map.command(.redo) == .redo)
        #expect(Self.map.command(.restart) == .restart)
        #expect(Self.map.command(.check) == .check)
        #expect(Self.map.command(.resetView) == .resetView)
        #expect(Self.map.command(action: "Undo") == .undo)
        #expect(Self.map.command(action: "Check") == .check)
        #expect(Self.map.command(action: "Reset view") == nil)
        #expect(Self.map.command(action: "Faster") == nil)
    }

    @Test func mapReverseLookup() {
        for history in SceneHistoryCommand.allCases {
            #expect(Self.map.history(of: Self.map.command(history)) == history, "\(history.rawValue)")
        }
        #expect(Self.map.history(of: .next) == nil)
        #expect(Self.map.history(of: .place(3)) == nil)
    }

    @Test func mapBindingsCarryInputsModifiersAndOrder() {
        let shared: [SceneKeyBinding<SceneHistoryCommand>] = SceneHistoryCommand.bindings
        let game: [SceneKeyBinding<GameCommand>] = Self.map.bindings
        #expect(game.count == shared.count)
        for index in 0..<min(game.count, shared.count) {
            #expect(game[index].input == shared[index].input, "row \(index)")
            #expect(game[index].modifiers == shared[index].modifiers, "row \(index)")
            #expect(game[index].command == Self.map.command(shared[index].command), "row \(index)")
        }
    }
}
