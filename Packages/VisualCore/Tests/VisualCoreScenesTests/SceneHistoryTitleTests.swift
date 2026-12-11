// SceneHistoryTitleTests — feature R03-G08-06 T-R03G0806-003 (agent A) (research D8, lifts M3 and M4; contract
// specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The key titles "Undo",
// "Redo", "Restart level", "Check" and "Reset view" of the history commands and of a game map (nil for a game command
// outside the map), and `command(for:)`: `.resetView` and the four named actions map to the game's commands; increment,
// decrement, activate and an unknown name (the container's "Reset view" as a name included) give nil. Fixed inputs
// only, plain loops and explicit types (CI type-check rule).
import Testing
@testable import VisualCoreScenes

@Suite struct SceneHistoryTitleTests {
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

    @Test func historyTitlesAreFixed() {
        #expect(SceneHistoryCommand.undo.title == "Undo")
        #expect(SceneHistoryCommand.redo.title == "Redo")
        #expect(SceneHistoryCommand.restart.title == "Restart level")
        #expect(SceneHistoryCommand.check.title == "Check")
        #expect(SceneHistoryCommand.resetView.title == "Reset view")
        #expect(SceneHistoryCommand.resetViewTitle == "Reset view")
    }

    @Test func mapTitlesFollowTheHistoryCommands() {
        let commands: [GameCommand] = [.undo, .redo, .restart, .check, .resetView]
        let titles: [String] = ["Undo", "Redo", "Restart level", "Check", "Reset view"]
        for index in 0..<commands.count {
            #expect(Self.map.title(of: commands[index]) == titles[index], "\(titles[index])")
        }
        #expect(Self.map.title(of: .next) == nil)
        #expect(Self.map.title(of: .place(3)) == nil)
    }

    @Test func commandForMapsResetViewAndTheFourNamedActions() {
        #expect(Self.map.command(for: .resetView) == .resetView)
        #expect(Self.map.command(for: .named("Undo")) == .undo)
        #expect(Self.map.command(for: .named("Redo")) == .redo)
        #expect(Self.map.command(for: .named("Restart")) == .restart)
        #expect(Self.map.command(for: .named("Check")) == .check)
    }

    @Test func commandForGivesNilForEverythingElse() {
        let others: [ControlAction] = [.increment, .decrement, .activate, .named("Rotate"), .named("undo"),
                                       .named("Reset view"), .named("Restart level"), .named("")]
        for action in others {
            #expect(Self.map.command(for: action) == nil, "\(action)")
        }
    }
}
