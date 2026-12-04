// PuzzlePanelScaffold.swift — feature R03-G04-10 (T-R03G0410-005, research R2 L9/L10). The control panel every
// round-three puzzle builds around its own object rows: the header (level, moves, status, watching position,
// message), the game's rows, then Undo/Redo/Restart/Check, [Hint]/Previous/Next level, Watch solution/step/stop,
// Tutorial/Clues, and the guide, input and level-list views. Lifted from the controls views of Harmonic Helix, Ripple
// Clockwork and Prism Symphony (owner ruling of 2026-12-03: maximal reuse). Every label, identifier and button order
// stays each game's own: the identifier function, the Hint button and the tagging of the hosted views are options.
import SwiftUI
import UIKit
import VisualCoreExperience

/// One shared panel button: its accessibility label (also its visible text), its identifier name (before the
/// game's identifier function) and what it does.
public struct PuzzlePanelCommand: Equatable, Sendable {
    /// What a shared panel button does.
    public enum Effect: Equatable, Sendable {
        /// Sends the control `control` with `values` through the presenter, for example ("play.undo", []).
        case send(String, [Double])
        /// Asks the presenter for the next hint.
        case hint
    }

    /// The accessibility label and visible text, for example "Previous level".
    public let label: String
    /// The identifier name, for example "previous-level"; the panel shows `identifier(name)`.
    public let name: String
    /// What the button does.
    public let effect: Effect

    /// A command labelled `label`, named `name`, doing `effect`.
    public init(_ label: String, _ name: String, _ effect: Effect) {
        self.label = label
        self.name = name
        self.effect = effect
    }

    /// The four shared button rows, in order: Undo, Redo, Restart, Check; Hint (only when `hasHint`), Previous level,
    /// Next level; Watch solution, Watch step, Stop watching; the tutorial and clue toggles.
    ///
    /// Previous level opens max(levelNumber − 1, 1), Next level min(levelNumber + 1, levelCount); Watch solution
    /// watches `levelNumber`; the tutorial button sends the opposite setting and the clue button the next of
    /// system, on, off. Cost: O(1). Deterministic.
    public static func sharedRows(levelNumber: Int, tutorialOn: Bool, clues: Int, hasHint: Bool,
                                  levelCount: Int) -> [[PuzzlePanelCommand]] {
        let play: [PuzzlePanelCommand] = [
            PuzzlePanelCommand("Undo", "undo", .send("play.undo", [])),
            PuzzlePanelCommand("Redo", "redo", .send("play.redo", [])),
            PuzzlePanelCommand("Restart", "restart", .send("play.restart", [])),
            PuzzlePanelCommand("Check", "commit", .send("play.commit", []))
        ]
        var levels: [PuzzlePanelCommand] = hasHint ? [PuzzlePanelCommand("Hint", "hint", .hint)] : []
        levels.append(PuzzlePanelCommand("Previous level", "previous-level",
                                         .send("level.open", [Double(max(levelNumber - 1, 1))])))
        levels.append(PuzzlePanelCommand("Next level", "next-level",
                                         .send("level.open", [Double(min(levelNumber + 1, levelCount))])))
        let watch: [PuzzlePanelCommand] = [
            PuzzlePanelCommand("Watch solution", "watch", .send("watch.start", [Double(levelNumber)])),
            PuzzlePanelCommand("Watch step", "watch-step", .send("watch.step", [])),
            PuzzlePanelCommand("Stop watching", "watch-stop", .send("watch.stop", []))
        ]
        let settings: [PuzzlePanelCommand] = [
            PuzzlePanelCommand(tutorialOn ? "Tutorial: on" : "Tutorial: off", "tutorial",
                               .send("settings.tutorial", [tutorialOn ? 0 : 1])),
            PuzzlePanelCommand(GuideSettings.cluesTitle(clues), "clues",
                               .send("settings.clues", [Double((clues + 1) % 3)]))
        ]
        return [play, levels, watch, settings]
    }
}

/// A round-three puzzle's control panel around the game's own object rows `Rows`.
///
/// Top to bottom inside a vertical scroll view (spacing 8, padding 12, at most ``readableWidth`` wide): the header
/// (level in headline type, moves, status, then the watching position and the message when present), `rows`, the
/// four rows of ``PuzzlePanelCommand/sharedRows(levelNumber:tutorialOn:clues:hasHint:levelCount:)`` as
/// ``PuzzlePanelRow``s of ``PuzzlePanelButton``s, and the guide (at least 120 high), input (120) and level-list (260)
/// views. Every identifier is `identifier(name)`; the hosted views carry `identifier("guide")`, `identifier("input")`
/// and `identifier("levels")` only when `tagsHostedViews` (otherwise their UIKit views carry their own).
public struct PuzzlePanelScaffold<Rows: View>: View {
    /// The widest the panel grows.
    public static var readableWidth: CGFloat { 520 }
    /// The header's identifier names, in order: "level", "moves", "status", "watch-position", "message".
    public static var headerNames: [String] { ["level", "moves", "status", "watch-position", "message"] }
    /// The hosted views' identifier names, in order: "guide", "input", "levels".
    public static var hostedNames: [String] { ["guide", "input", "levels"] }

    /// What the panel shows.
    public let mirror: PuzzleStatusMirror
    /// Makes an accessibility identifier from a name, for example "undo" → "rc.undo".
    public let identifier: (String) -> String
    /// Whether the level row starts with a Hint button.
    public let hasHint: Bool
    /// Whether the panel sets the hosted views' identifiers itself.
    public let tagsHostedViews: Bool
    /// The last level number Next level opens.
    public let levelCount: Int
    private let send: (String, [Double]) -> Void
    private let hint: () -> Void
    private let guide: HostedUIView
    private let input: HostedUIView
    private let levels: HostedUIView
    private let rows: Rows

    /// A panel showing `mirror`, naming controls with `identifier`, sending controls through `send` and hints
    /// through `hint`, hosting `guide`, `input` and `levels`, with the game's object `rows` under the header.
    public init(mirror: PuzzleStatusMirror, identifier: @escaping (String) -> String, hasHint: Bool,
                tagsHostedViews: Bool, levelCount: Int, send: @escaping (String, [Double]) -> Void,
                hint: @escaping () -> Void, guide: HostedUIView, input: HostedUIView, levels: HostedUIView,
                @ViewBuilder rows: () -> Rows) {
        self.mirror = mirror
        self.identifier = identifier
        self.hasHint = hasHint
        self.tagsHostedViews = tagsHostedViews
        self.levelCount = levelCount
        self.send = send
        self.hint = hint
        self.guide = guide
        self.input = input
        self.levels = levels
        self.rows = rows()
    }

    /// The identifiers the panel sets on the hosted views: `identifier` of ``hostedNames`` when `tagsHostedViews`,
    /// else none. Cost: O(1).
    public var hostedViewIdentifiers: [String] {
        tagsHostedViews ? Self.hostedNames.map(identifier) : []
    }

    /// The shared button rows for the mirror's current state. Cost: O(1).
    public var commandRows: [[PuzzlePanelCommand]] {
        PuzzlePanelCommand.sharedRows(levelNumber: mirror.levelNumber, tutorialOn: mirror.tutorialOn,
                                      clues: mirror.clues, hasHint: hasHint, levelCount: levelCount)
    }

    /// Runs `effect`: `send` for a control, `hint` for the Hint button. Cost: that of the closure.
    public func perform(_ effect: PuzzlePanelCommand.Effect) {
        switch effect {
        case let .send(control, values): send(control, values)
        case .hint: hint()
        }
    }

    /// The panel.
    public var body: some View {
        let shared: [[PuzzlePanelCommand]] = commandRows
        return ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                rows
                ForEach(shared.indices, id: \.self) { (index: Int) in
                    PuzzlePanelRow {
                        ForEach(shared[index], id: \.name) { (command: PuzzlePanelCommand) in
                            PuzzlePanelButton(command.label, identifier: identifier(command.name)) {
                                perform(command.effect)
                            }
                        }
                    }
                }
                tagged(guide.frame(minHeight: 120), "guide")
                tagged(input.frame(height: 120), "input")
                tagged(levels.frame(height: 260), "levels")
            }
            .padding(12)
            .frame(maxWidth: Self.readableWidth, alignment: .leading)
        }
    }

    /// The level, moves, status, watching and message lines.
    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(mirror.levelText).font(.headline)
                .accessibilityIdentifier(identifier("level"))
            Text(mirror.movesText)
                .accessibilityIdentifier(identifier("moves"))
            Text(mirror.statusText)
                .accessibilityIdentifier(identifier("status"))
            if let watch = mirror.watchText {
                Text(watch).accessibilityIdentifier(identifier("watch-position"))
            }
            if let message = mirror.message {
                Text(message).accessibilityIdentifier(identifier("message"))
            }
        }
    }

    /// `view` with the identifier `identifier(name)` when `tagsHostedViews`, else unchanged.
    @ViewBuilder
    private func tagged<V: View>(_ view: V, _ name: String) -> some View {
        if tagsHostedViews {
            view.accessibilityIdentifier(identifier(name))
        } else {
            view
        }
    }
}
