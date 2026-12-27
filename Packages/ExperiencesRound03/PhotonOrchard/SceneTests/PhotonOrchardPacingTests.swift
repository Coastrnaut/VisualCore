// PhotonOrchardPacingTests — feature R03-G17-06 T-R03G1706-049 (agent D) (FR-R03G1706-011; SC-R03G1706-008, host part;
// spec US5-5, edge cases "Next level" and "A frame index that does not rise"; contract
// specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md §What the caller does, points 2, 5 and 6;
// pacer: contract L1 of R03-G18-06). Host tests of the spacing of Photon Orchard's drawn state.
//
// The tests play the caller's part: once per frame they give one `DrawnStatePacer<OrchardDrawnState>` of 10 frames the
// state the controller wants now, and note the frames on which the answer changed. Time is the frame index alone; there
// is no clock. Expected frames are counted by hand from the rule "at least 10 frames since the last change, the newest
// wanted state wins"; the settings come from the level's start and the rules' turns.
import PhotonOrchardCore
import Testing
import VisualCoreParameters
import VisualCoreScenes
@testable import PhotonOrchardScene

@Suite("PhotonOrchardPacing")
struct PhotonOrchardPacingTests {
    enum LevelError: Error { case missing(String) }

    /// The drawn states of consecutive frames and the frames on which they changed (the first drawing is no change).
    struct Screen {
        var pacer: DrawnStatePacer<OrchardDrawnState> = DrawnStatePacer<OrchardDrawnState>(spacing: 10)
        var drawn: OrchardDrawnState? = nil
        var changes: [Int] = []

        mutating func show(_ wanted: OrchardDrawnState, at frame: Int) {
            let state: OrchardDrawnState = pacer.state(at: frame, wanted: wanted)
            if let drawn, drawn != state { changes.append(frame) }
            drawn = state
        }
    }

    /// The caller: a play, its controller and the tick.
    struct Caller {
        var play: PhotonOrchardPlay
        var interaction: PhotonOrchardInteraction
        var tick: Int = 1

        init(_ id: String) throws {
            let level: PhotonOrchardLevel = try PhotonOrchardPacingTests.level(id)
            let snapshot: PhotonSceneSnapshot = try PhotonOrchardSceneCompiler.compile(
                level, setting: level.startSetting, tier: 3)
            play = PhotonOrchardPlay(level: level)
            interaction = PhotonOrchardInteraction(level: level, snapshot: snapshot)
        }

        var wanted: OrchardDrawnState { interaction.drawnState(play) }

        /// Runs a command; the rules must accept what it sends.
        mutating func key(_ command: OrchardKeyCommand) {
            for action in interaction.command(command, play: play, tick: tick).actions {
                guard case .success = play.apply(action) else {
                    Issue.record("\(command) was refused at tick \(tick)")
                    continue
                }
                tick += 1
                _ = interaction.accepted(action, play: play)
            }
        }
    }

    static func level(_ id: String) throws -> PhotonOrchardLevel {
        for entry in try PhotonOrchardCurriculum.load().entries where entry.level.id == id { return entry.level }
        throw LevelError.missing(id)
    }

    /// Every two changes are at least 10 frames apart and no 60 frames in a row hold more than 6.
    static func checkSpacing(_ changes: [Int], _ tag: String) {
        for (index, frame) in changes.enumerated() {
            if index > 0 { #expect(frame - changes[index - 1] >= 10, "\(tag): \(changes)") }
            var within: Int = 0
            for other in changes where other >= frame && other < frame + 60 { within += 1 }
            #expect(within <= 6, "\(tag): \(within) changes in the 60 frames from \(frame)")
        }
    }

    @Test func alternatingPreviewIsSpaced() throws {
        let level: PhotonOrchardLevel = try Self.level("po-001")
        let dark: OrchardDrawnState = OrchardDrawnState(levelFingerprint: level.fingerprint,
                                                        setting: PhotonSetting(directions: [2]), selection: .prism(0))
        let solved: OrchardDrawnState = OrchardDrawnState(levelFingerprint: level.fingerprint,
                                                          setting: PhotonSetting(directions: [3]), selection: .prism(0))
        #expect(level.startSetting == dark.setting)
        #expect(PhotonOrchardField.judge(level, solved.setting) == .solved)
        // After a pause the wanted state changes every `hold` frames of 100 … 219, from solved. Held for one frame, the
        // tenth frame wants the drawn state again, so a change comes every 11 frames: 11 of them. Held for ten, every
        // request is drawn: 12, six in any 60, the limit itself.
        for (hold, count) in [(1, 11), (10, 12)] {
            var screen: Screen = Screen()
            for frame in 0..<100 { screen.show(dark, at: frame) }
            #expect(screen.changes.isEmpty && screen.drawn == dark, "\(hold): the pause")
            var last: OrchardDrawnState = dark
            for frame in 100..<220 {
                last = ((frame - 100) / hold) % 2 == 0 ? solved : dark
                screen.show(last, at: frame)
                if frame == 100 { #expect(screen.changes == [100], "\(hold): the first change comes at once") }
            }
            #expect(screen.changes.count == count, "\(hold): \(screen.changes)")
            for frame in 220..<229 { screen.show(last, at: frame) }
            // The last request was made on frame 219.
            #expect(screen.drawn == last, "\(hold): the last wanted state within 10 frames")
            Self.checkSpacing(screen.changes, "held \(hold)")
        }
    }

    @Test func newLevelWaitsItsTurn() throws {
        let five: Caller = try Caller("po-005")
        let six: Caller = try Caller("po-006")
        let a: OrchardDrawnState = five.wanted
        let b: OrchardDrawnState = six.wanted
        #expect(a.setting == b.setting && a.selection == nil && b.selection == nil && a != b, "only the level differs")
        var screen: Screen = Screen()
        screen.show(a, at: 0)
        for frame in 1..<10 {
            screen.show(b, at: frame)
            #expect(screen.drawn == a && !screen.pacer.isReady(at: frame), "frame \(frame): the new level waits")
        }
        screen.show(b, at: 10)
        #expect(screen.drawn == b && screen.changes == [10], "drawn on the tenth frame")
        // Back in the wait: the newest wanted level wins and nothing is drawn twice.
        for frame in 11..<40 { screen.show(frame < 15 ? a : b, at: frame) }
        #expect(screen.changes == [10])
        // After a rest a level change is drawn at once.
        screen.show(a, at: 40)
        #expect(screen.drawn == a && screen.changes == [10, 40])
    }

    /// One cause of a drawn change on `caller`; every one changes the drawn state of a po-081 play with prism 1
    /// selected, one accepted turn of it (the restart, undo) or one undone turn (the redo).
    static func give(_ cause: String, to caller: inout Caller) throws {
        switch cause {
        case "preview": caller.interaction.pending = OrchardPendingTurn(prism: 1, count: 1)
        case "turn": caller.key(.turn(direction: 1))
        case "undo": caller.key(.undo)
        case "redo": caller.key(.redo)
        case "restart": caller.key(.restart)
        case "selection": caller.key(.nextFruit)
        default: throw LevelError.missing(cause)
        }
    }

    @Test func everyCauseIsSpaced() throws {
        var base: Caller = try Caller("po-081")
        base.key(.nextPrism)
        base.key(.nextPrism)
        #expect(base.interaction.selection == .prism(1))
        let causes: [String] = ["preview", "turn", "undo", "redo", "restart", "selection"]
        for cause in causes {
            var caller: Caller = base
            if cause == "undo" || cause == "redo" || cause == "restart" { caller.key(.turn(direction: 1)) }
            if cause == "redo" { caller.key(.undo) }
            var screen: Screen = Screen()
            let before: OrchardDrawnState = caller.wanted
            screen.show(before, at: 0)
            try Self.give(cause, to: &caller)
            #expect(caller.wanted != before, "\(cause) changes the drawn state")
            for frame in 1...20 { screen.show(caller.wanted, at: frame) }
            #expect(screen.changes == [10] && screen.drawn == caller.wanted, "\(cause): \(screen.changes)")
        }
        // All of them in one run, three frames apart, and then two held keys: a selection on every frame and a turn on
        // every third.
        var caller: Caller = base
        var screen: Screen = Screen()
        screen.show(caller.wanted, at: 0)
        var frame: Int = 0
        for cause in ["preview", "turn", "undo", "redo", "restart", "turn", "undo", "redo", "selection"] {
            try Self.give(cause, to: &caller)
            for _ in 0..<3 {
                frame += 1
                screen.show(caller.wanted, at: frame)
            }
        }
        for _ in 0..<40 {
            caller.key(.nextPrism)
            frame += 1
            screen.show(caller.wanted, at: frame)
        }
        caller.key(.restart)
        while caller.interaction.selection != .prism(1) { caller.key(.nextPrism) }
        for _ in 0..<9 {
            caller.key(.turn(direction: 1))
            for _ in 0..<3 {
                frame += 1
                screen.show(caller.wanted, at: frame)
            }
        }
        for _ in 0..<7 {
            frame += 1
            screen.show(caller.wanted, at: frame)
        }
        #expect(caller.play.moves == 9 && screen.drawn == caller.wanted, "the last wanted state within 10 frames")
        #expect(screen.changes.count >= 6, "the run changes the picture: \(screen.changes)")
        Self.checkSpacing(screen.changes, "all causes")
        try Self.checkReplay(base)
    }

    /// A replay of 9 turns that gives its next step only when the pacer is ready: every step is drawn.
    static func checkReplay(_ base: Caller) throws {
        var caller: Caller = base
        var screen: Screen = Screen()
        screen.show(caller.wanted, at: 0)
        var given: Int = 0
        for frame in 1...120 {
            if given < 9 && screen.pacer.isReady(at: frame) {
                caller.key(.turn(direction: 1))
                given += 1
            }
            screen.show(caller.wanted, at: frame)
            #expect(screen.drawn == caller.wanted, "frame \(frame): a step is drawn on its own frame")
        }
        #expect(given == 9 && caller.play.moves == 9 && screen.changes.count == 9, "\(screen.changes)")
        let first: Int = try #require(screen.changes.first)
        let last: Int = try #require(screen.changes.last)
        #expect(last - first >= 80, "\(screen.changes)")
        checkSpacing(screen.changes, "replay")
    }

    @Test func equalAndLowerFrameIndices() throws {
        var caller: Caller = try Caller("po-001")
        let first: OrchardDrawnState = caller.wanted
        caller.key(.nextPrism)
        let second: OrchardDrawnState = caller.wanted
        #expect(first != second)
        // The same index again and again: no time passes.
        var screen: Screen = Screen()
        for _ in 0..<30 { screen.show(first, at: 100) }
        for _ in 0..<30 { screen.show(second, at: 100) }
        #expect(screen.drawn == first && screen.changes.isEmpty)
        for _ in 0..<30 { screen.show(second, at: 109) }
        #expect(screen.drawn == first && screen.changes.isEmpty, "nine frames")
        screen.show(second, at: 110)
        #expect(screen.drawn == second && screen.changes == [110], "ten frames")
        // A lower index keeps the drawn state and counts its ten frames afresh from there.
        for frame in 5..<15 {
            screen.show(first, at: frame)
            #expect(screen.drawn == second, "frame \(frame) of the new count")
        }
        screen.show(first, at: 15)
        #expect(screen.drawn == first && screen.changes == [110, 15])
    }
}
