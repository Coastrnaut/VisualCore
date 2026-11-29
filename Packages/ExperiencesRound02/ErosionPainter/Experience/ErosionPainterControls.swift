// ErosionPainterControls - feature 523 (R02-G23-03) T-R02G2303-005 (FR-R02G2303-005, 010; clarification Q4). The
// minimal control panel: a cell cursor (column - and +, row - and +, clamped to the board; the cell is named in words
// by the kernel's cell description); Raise (`cell.raise [column, row]`), Lower (`cell.lower [column, row]`), Spillway
// (`cell.spillway [column, row]`), Rain (`cell.rain [column, row]`) and Clear rain (`cell.clear [column, row]`) on the
// cursor's cell, one action each; the shown epoch (epoch - and +, `erosion.show [epoch]`, clamped to 0 ... the epochs
// run: presentation only); running the erosion (`erosion.run`), undo, redo and next level (kernel actions through the
// action port), each a labelled button (no segmented picker: UI tests cannot tap one) with an accessibility label,
// value and identifier. A change the kernel refuses (a cell not editable, the ceiling, the floor, the reserve, an
// outlet, the rain sites, the cloud limit, no action left) is still sent: the kernel refuses it and the panel says why.
// The header shows the actions left of the budget, the status (stage, or the failure in words), the progress
// description, the ledger of the shown epoch, the level in words, the tutorial on levels that have one, the failure in
// words and a refused action in words, so no information is carried by colour alone. Touching the terrain, scrubbing
// the erosion and full accessibility come in later features of R02-G23. Modelled on `MyceliumArchitectControls`
// (feature 513).
// Feature 524 (R02-G23-04) T-R02G2304-006 (FR-R02G2304-005, 011, 013; clarifications Q2, Q5): every kernel control
// sends through the presenter (so refusals are shown and logged with their reason code) and every row is kept. The
// panel gains the tool as four buttons, "Raise tool", "Lower tool", "Spillway tool" and "Rain tool" (never a segmented
// picker, which interface tests cannot tap; the chosen one carries the selected trait and the value "selected"), which
// choose what a tap on a cell changes; "Apply at cursor" (one `cell.raise`, `cell.lower`, `cell.spillway` or
// `cell.rain [column, row]` by the tool on the cursor's cell); "Inspect: none" (presentation only) with the inspected
// cell's words; "Reset view" (the authored camera, presentation only; its value "authored" or "orbited"); and the
// preview in words (the predicted verdict or the refusal), so no preview or inspection is carried by colour alone.
// Modelled on `MyceliumArchitectControls` (feature 514).
// Feature 525 (R02-G23-05) T-R02G2305-005 (FR-R02G2305-001 … 005, 008, 009; clarifications Q1 … Q4): a teaching block
// under the header — the tutorial instruction with "Dismiss tutorial" (`tutorial.dismiss`), "Show a hint" (each press
// shows the next of three levels through the presenter's `showHint()`; hints send nothing) with the hint text, the
// failure explanation (in place of the short failure line, which stays the status), and the level's band, goal and
// best stars — and a progress block after the view row: "Campaign" (`mode.campaign`), "Daily" (`mode.daily [year,
// month, day]` with today's local date taken by the presenter) and "Practice" (`mode.practice`), and "Level -" and
// "Level +" over the open levels (1 … the frontier, with their bands and stars) with "Play level" (`level.select
// [n]`). Buttons only, with accessibility labels, values and identifiers, never a segmented picker or a stepper (UI
// tests tap buttons); all text wraps in the panel, never over the scene; refusals read in words (the presenter's
// message) and their codes are logged. The existing rows, identifiers and the feature 524 controls are unchanged.
// Modelled on `MyceliumArchitectControls` (feature 515).
// Feature 526 (R02-G23-06) T-R02G2306-005 (FR-R02G2306-001, 005, 006; clarification Q4): the summary element
// ("Terrain", identifier `summary`, the words of `ErosionPainterFeedbackPlan.summaryText(core:cursor:)`); the cursor's
// column and row and the shown epoch as adjustable elements (`accessibilityAdjustableAction`, identifiers `column`,
// `row` and `epoch`) with their values in words ("column c of W, <the cell in words>", "row r of H, <the cell in
// words>", "epoch e of E"): incrementing or decrementing them changes only the presentation (the cursor through the
// presenter, which plays its audition when the sound is on; the epoch through `erosion.show`, clamped to 0 … the epochs
// run); a label and a value in words on every control (Run the progress, Undo and Redo the actions made, Next level the
// next open level, Dismiss tutorial the instruction, Sound "on" or "off"); refusals in the feedback plan's sentences;
// the Sound toggle as a Button (never a segmented picker or a Toggle switch the interface tests would have to drive
// differently; off by default, identifier `sound`; presentation only, saving it is R02-G23-07); button rows that become
// columns at accessibility text sizes; wrapping text and a 520-point readable width (iPad); the sound plays only while
// the panel is on screen and the scene is active. The existing identifiers and actions are unchanged. Modelled on
// `MyceliumArchitectControls` (feature 516).
// Feature 527 (R02-G23-07) T-R02G2307-006 (FR-R02G2307-004, 007, 008, 009; clarifications Q4, Q5): "Replay best
// solution" (identifier `replay`, value "level n") for a level with a verified stored result, outside replay; during
// replay its position ("Replay: action k of n", identifier `replay-position`) with "Step" (identifier `replay-step`,
// value "action k of n") and "Stop replay" (identifier `replay-stop`, value the trace's actions, "n actions"), each a
// Button with a label; the replay controls send through the presenter (`replay.start [level]`, `replay.step`,
// `replay.stop`), so a refusal reads in words and its bare code is logged; the Sound button saves the choice through
// `settings.sound [1/0]` and reads the mirror's choice, which comes from the state. Buttons only, never a segmented
// picker or a Toggle. The existing identifiers and actions are unchanged. Modelled on `MyceliumArchitectControls`
// (feature 517).
#if os(iOS)
import ErosionPainterCore
import SwiftUI
import VisualCoreExperienceHost

/// The control panel of Erosion Painter.
struct ErosionPainterControls: View {
    /// Where actions are sent.
    let port: ExperienceActionPort
    /// What the panel shows (and the panel's selection).
    @Bindable var mirror: ErosionPainterMirror
    /// The presenter (feature 525): hints, the tutorial, the modes and the daily date; nil sends through `sendAction`.
    var presenter: ErosionPainterPresenter? = nil
    /// Sends a kernel control with its values through the presenter (feature 524: refusals shown and logged).
    let sendAction: (String, [Double]) -> Void
    /// Chooses the tool through the presenter (feature 524; presentation only).
    let chooseTool: (ErosionPainterTool) -> Void
    /// Sends the tool's change on the cursor's cell through the presenter (feature 524).
    let applyAtCursor: () -> Void
    /// Inspects a cell, or clears the inspection with nil, through the presenter (feature 524; presentation only).
    let inspect: (ErosionPainterCell?) -> Void
    /// Returns the camera to the authored view through the presenter (feature 524; presentation only).
    let resetView: () -> Void

    /// The accessibility identifier names of the panel's elements (each prefixed by the experience's prefix), as
    /// built: the interface tests find the controls by these names.
    static let identifierNames: [String] = [
        "actions", "status", "tutorial", "failure", "progress", "ledger", "message", "preview", "column-minus",
        "column-plus", "row-minus", "row-plus", "cell", "tool-raise", "tool-lower", "tool-spillway", "tool-rain",
        "apply", "inspect-none", "inspect-detail", "raise", "lower", "spillway", "rain", "clear", "epoch-minus",
        "epoch", "epoch-plus", "run", "undo", "redo", "next-level", "reset-view", "dismiss-tutorial", "hint",
        "hint-text", "band", "stars", "goal", "mode", "campaign", "daily", "practice", "level-minus", "level-picked",
        "level-plus", "play-level", "column", "row", "summary", "sound", "replay", "replay-position", "replay-step",
        "replay-stop",
    ]

    /// The text size: rows become columns at accessibility sizes (feature 526).
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Whether the app's scene is active: the sound plays only while it is (feature 526).
    @Environment(\.scenePhase) private var scenePhase

    /// The widest the panel's content grows, padding included (clarification Q4 of feature 526).
    static let readableWidth: CGFloat = 520

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                teaching
                toolRow
                cursorRow
                inspectRow
                terrainRow
                rainRow
                epochRow
                playRow
                viewRow
                progressRows
                replaySection
                soundButton
            }
            .padding()
            .frame(maxWidth: Self.readableWidth, alignment: .leading)
        }
        .onAppear { presenter?.controlsAppeared() }
        .onDisappear { presenter?.controlsDisappeared() }
        .onChange(of: scenePhase) { _, phase in presenter?.sceneActive(phase == .active) }
    }

    /// A row of controls that becomes a column at accessibility text sizes (feature 526).
    @ViewBuilder private func row(@ViewBuilder _ content: () -> some View) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { content() }
        } else {
            HStack(spacing: 12) { content() }
        }
    }

    /// The Sound toggle (feature 526): a Button that turns the sound on or off, off by default, reading "on" or
    /// "off" (never a segmented picker); since feature 527 it saves the choice through `settings.sound`.
    @ViewBuilder private var soundButton: some View {
        Button(mirror.soundOn ? "Sound: on" : "Sound: off") { saveSound(on: !mirror.soundOn) }
            .disabled(presenter == nil)
            .accessibilityLabel("Sound of the terrain")
            .accessibilityValue(mirror.soundOn ? "on" : "off")
            .accessibilityIdentifier(port.identifier("sound"))
    }

    /// Saves the sound choice through the presenter (`settings.sound [1/0]`, feature 527), or sends it directly
    /// without one.
    private func saveSound(on: Bool) {
        if let presenter { presenter.saveSound(on: on, port: port) } else { send("settings.sound", [on ? 1 : 0]) }
    }

    /// Replay of the verified stored result (feature 527): Replay outside replay for a level with a verified result,
    /// or during replay its position with Step and Stop replay (Buttons only).
    @ViewBuilder private var replaySection: some View {
        if mirror.replaying {
            Text(mirror.replayPositionLabel).font(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("replay-position"))
            row {
                Button("Step") { replay("replay.step") }
                    .accessibilityLabel("Apply the next action of the replay")
                    .accessibilityValue(mirror.replayStepValue)
                    .accessibilityIdentifier(port.identifier("replay-step"))
                Button("Stop replay") { replay("replay.stop") }
                    .accessibilityLabel("Stop the replay")
                    .accessibilityValue(mirror.replayStopValue)
                    .accessibilityIdentifier(port.identifier("replay-stop"))
            }
        } else if mirror.replayAvailable {
            Button("Replay best solution") { replay("replay.start") }
                .accessibilityLabel("Replay your best solution of this level")
                .accessibilityValue(mirror.replayValue)
                .accessibilityIdentifier(port.identifier("replay"))
        }
    }

    /// Sends a replay control through the presenter (refusals in words and logged), or directly without one
    /// (feature 527).
    private func replay(_ control: String) {
        guard let presenter else {
            send(control, control == "replay.start" ? [Double(mirror.levelNumber)] : [])
            return
        }
        switch control {
        case "replay.start": presenter.startReplay(port: port)
        case "replay.step": presenter.stepReplay(port: port)
        default: presenter.stopReplay(port: port)
        }
    }

    /// The step of an adjustable element's action (feature 526): +1 for increment, −1 for decrement, nil otherwise.
    private static func step(_ direction: AccessibilityAdjustmentDirection) -> Int? {
        switch direction {
        case .increment: return 1
        case .decrement: return -1
        @unknown default: return nil
        }
    }

    /// Moves the cursor through the presenter (which plays its audition when the sound is on), or directly without one
    /// (feature 526; presentation only).
    private func moveCursor(columns: Int, rows: Int) {
        if let presenter {
            presenter.moveCursor(columns: columns, rows: rows)
        } else {
            mirror.moveColumn(columns)
            mirror.moveRow(rows)
        }
    }

    /// An adjustable element's action (feature 526): increment and decrement move the cursor's column or row, or the
    /// shown epoch (`erosion.show`, clamped), all presentation only.
    private func adjust(_ direction: AccessibilityAdjustmentDirection, column: Bool = false, row: Bool = false,
                        epoch: Bool = false) {
        guard let step = Self.step(direction) else { return }
        if column { moveCursor(columns: step, rows: 0) }
        if row { moveCursor(columns: 0, rows: step) }
        if epoch { send("erosion.show", [Double(mirror.epoch(moved: step))]) }
    }

    /// The level, actions, status, failure (while no explanation replaces it; feature 525), progress, ledger, level,
    /// refusal and preview lines. The tutorial moved to ``teaching`` (feature 525).
    @ViewBuilder private var header: some View {
        Text("Level \(mirror.levelNumber): \(mirror.actionsLeft) of \(mirror.budget) actions left")
            .font(.headline)
            .accessibilityIdentifier(port.identifier("actions"))
        Text(mirror.status).font(.subheadline)
            .accessibilityIdentifier(port.identifier("status"))
        if let failure = mirror.failureText, mirror.explanation == nil {
            Text(failure).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("failure"))
        }
        Text(mirror.measureLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("progress"))
        Text(mirror.summary).font(.footnote)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Terrain")
            .accessibilityValue(mirror.summary)
            .accessibilityIdentifier(port.identifier("summary"))
        Text(mirror.ledgerLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("ledger"))
        Text(mirror.targetLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
        if let message = mirror.message {
            Text(message).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("message"))
        }
        if let preview = mirror.previewLabel {
            Text(preview).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("preview"))
        }
    }

    /// The tutorial instruction with Dismiss tutorial, Show a hint with the hint text, the failure explanation, and the
    /// band, goal and best stars (feature 525); wrapping text.
    @ViewBuilder private var teaching: some View {
        if let tutorial = mirror.tutorialText {
            Text(tutorial).font(.callout).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("tutorial"))
            Button("Dismiss tutorial") { dismissTutorial() }
                .accessibilityLabel("Dismiss the tutorial")
                .accessibilityValue(tutorial)
                .accessibilityIdentifier(port.identifier("dismiss-tutorial"))
        }
        Button("Show a hint") { presenter?.showHint() }
            .disabled(presenter == nil)
            .accessibilityLabel("Show a hint")
            .accessibilityValue(mirror.hintLevel == 0 ? "none shown" : "level \(mirror.hintLevel) of 3")
            .accessibilityIdentifier(port.identifier("hint"))
        if let hint = mirror.hintText {
            Text(hint).font(.callout).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("hint-text"))
        }
        if let explanation = mirror.explanation {
            Text(explanation).font(.callout).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("failure"))
        }
        row {
            Text(mirror.bandLabel).font(.footnote)
                .accessibilityIdentifier(port.identifier("band"))
            Text(mirror.starsLabel).font(.footnote)
                .accessibilityIdentifier(port.identifier("stars"))
        }
        Text(mirror.goalLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("goal"))
    }

    /// The mode buttons, and "Level -" and "Level +" over the open levels with their bands and stars, with Play level
    /// (feature 525; Buttons, never a segmented picker or a stepper).
    @ViewBuilder private var progressRows: some View {
        Text(mirror.modeLabel).font(.footnote)
            .accessibilityIdentifier(port.identifier("mode"))
        row {
            Button("Campaign") { campaign() }
                .accessibilityLabel("Play the campaign")
                .accessibilityValue(modeValue("campaign"))
                .accessibilityIdentifier(port.identifier("campaign"))
            Button("Daily") { daily() }
                .accessibilityLabel("Play today's daily level")
                .accessibilityValue(modeValue("daily"))
                .accessibilityIdentifier(port.identifier("daily"))
            Button("Practice") { practice() }
                .accessibilityLabel("Practise this level with more actions")
                .accessibilityValue(modeValue("practice"))
                .accessibilityIdentifier(port.identifier("practice"))
        }
        row {
            Button("Level -") { mirror.movePicked(-1) }
                .accessibilityLabel("Pick the previous open level")
                .accessibilityValue(mirror.levelLabel(mirror.pickedLevel))
                .accessibilityIdentifier(port.identifier("level-minus"))
            Button("Level +") { mirror.movePicked(1) }
                .accessibilityLabel("Pick the next open level")
                .accessibilityValue(mirror.levelLabel(mirror.pickedLevel))
                .accessibilityIdentifier(port.identifier("level-plus"))
            Button("Play level") { selectLevel(mirror.pickedLevel) }
                .accessibilityLabel("Play the picked level")
                .accessibilityValue(mirror.levelLabel(mirror.pickedLevel))
                .accessibilityIdentifier(port.identifier("play-level"))
        }
        Text(mirror.levelLabel(mirror.pickedLevel)).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("Picked level")
            .accessibilityValue(mirror.levelLabel(mirror.pickedLevel))
            .accessibilityIdentifier(port.identifier("level-picked"))
    }

    /// "selected" when `name` is the current mode's name, else "not selected".
    private func modeValue(_ name: String) -> String {
        ErosionPainterMirror.modeName(mirror.mode) == name ? "selected" : "not selected"
    }

    /// Ends the tutorial of the level (`tutorial.dismiss`).
    private func dismissTutorial() {
        if let presenter { presenter.dismissTutorial(port: port) } else { send("tutorial.dismiss") }
    }

    /// Returns to the campaign (`mode.campaign`).
    private func campaign() {
        if let presenter { presenter.playCampaign(port: port) } else { send("mode.campaign") }
    }

    /// Plays today's daily level (`mode.daily` with the presenter's local calendar date).
    private func daily() {
        if let presenter {
            presenter.playDaily(port: port)
        } else {
            send("mode.daily", ErosionPainterPresenter.dateValues(ErosionPainterPresenter.today()))
        }
    }

    /// Replays the level with the practice budget (`mode.practice`).
    private func practice() {
        if let presenter { presenter.playPractice(port: port) } else { send("mode.practice") }
    }

    /// Plays open level `level` (`level.select [level]`).
    private func selectLevel(_ level: Int) {
        if let presenter { presenter.selectLevel(level, port: port) } else { send("level.select", [Double(level)]) }
    }

    /// The tool as four buttons (feature 524; never a segmented picker) and "Apply at cursor".
    @ViewBuilder private var toolRow: some View {
        row {
            toolButton(.raise, title: "Raise tool", name: "tool-raise")
            toolButton(.lower, title: "Lower tool", name: "tool-lower")
            toolButton(.spillway, title: "Spillway tool", name: "tool-spillway")
            toolButton(.rain, title: "Rain tool", name: "tool-rain")
        }
        Button("Apply at cursor") { applyAtCursor() }
            .accessibilityLabel("Apply the chosen tool to the cursor's cell")
            .accessibilityValue(mirror.toolLabel + " at " + mirror.cellLabel)
            .accessibilityIdentifier(port.identifier("apply"))
    }

    /// One tool button: chooses `tool` (presentation only); the chosen one is marked selected in words and by trait.
    private func toolButton(_ tool: ErosionPainterTool, title: String, name: String) -> some View {
        let chosen: Bool = mirror.tool == tool
        let traits: AccessibilityTraits = chosen ? .isSelected : []
        let shown: String = chosen ? title + " ✓" : title
        return Button(shown) { chooseTool(tool) }
            .accessibilityLabel(title)
            .accessibilityValue(chosen ? "selected" : "not selected")
            .accessibilityAddTraits(traits)
            .accessibilityIdentifier(port.identifier(name))
    }

    /// Clear the inspection (feature 524; presentation only), with the inspected cell in words.
    @ViewBuilder private var inspectRow: some View {
        Button("Inspect: none") { inspect(nil) }
            .accessibilityLabel("Clear the inspection")
            .accessibilityValue(mirror.inspectedLabel ?? "none")
            .accessibilityIdentifier(port.identifier("inspect-none"))
        if let words = mirror.inspectedLabel {
            Text("Inspected " + words).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Inspected cell")
                .accessibilityValue(words)
                .accessibilityIdentifier(port.identifier("inspect-detail"))
        }
    }

    /// Return the camera to the authored view (feature 524; presentation only).
    @ViewBuilder private var viewRow: some View {
        Button("Reset view") { resetView() }
            .accessibilityLabel("Return the camera to the authored view")
            .accessibilityValue(mirror.orbited ? "orbited" : "authored")
            .accessibilityIdentifier(port.identifier("reset-view"))
    }

    /// Move the cell cursor by a column or a row.
    @ViewBuilder private var cursorRow: some View {
        row {
            Button("Column -") { moveCursor(columns: -1, rows: 0) }
                .accessibilityLabel("Move the cursor one column left")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("column-minus"))
            Button("Column +") { moveCursor(columns: 1, rows: 0) }
                .accessibilityLabel("Move the cursor one column right")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("column-plus"))
            Button("Row -") { moveCursor(columns: 0, rows: -1) }
                .accessibilityLabel("Move the cursor one row up")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("row-minus"))
            Button("Row +") { moveCursor(columns: 0, rows: 1) }
                .accessibilityLabel("Move the cursor one row down")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("row-plus"))
        }
        row {
            Text("column \(mirror.cursorColumn + 1) of \(mirror.boardWidth)").font(.footnote)
                .accessibilityLabel("Cursor column")
                .accessibilityValue(mirror.columnValue)
                .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                    adjust(direction, column: true)
                }
                .accessibilityIdentifier(port.identifier("column"))
            Text("row \(mirror.cursorRow + 1) of \(mirror.boardHeight)").font(.footnote)
                .accessibilityLabel("Cursor row")
                .accessibilityValue(mirror.rowValue)
                .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                    adjust(direction, row: true)
                }
                .accessibilityIdentifier(port.identifier("row"))
        }
        Text("Cell " + mirror.cellLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("Cursor cell")
            .accessibilityValue(mirror.cellLabel)
            .accessibilityIdentifier(port.identifier("cell"))
    }

    /// Raise, lower or dig a spillway on the cursor's cell.
    @ViewBuilder private var terrainRow: some View {
        row {
            Button("Raise") { send("cell.raise", cellValues) }
                .accessibilityLabel("Raise the cursor's cell by one from the reserve")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("raise"))
            Button("Lower") { send("cell.lower", cellValues) }
                .accessibilityLabel("Lower the cursor's cell by one into the reserve")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("lower"))
            Button("Spillway") { send("cell.spillway", cellValues) }
                .accessibilityLabel("Dig a spillway two deep on the cursor's cell")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("spillway"))
        }
    }

    /// Place or clear a rain cloud on the cursor's cell.
    @ViewBuilder private var rainRow: some View {
        row {
            Button("Rain") { send("cell.rain", cellValues) }
                .accessibilityLabel("Place a rain cloud over the cursor's cell")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("rain"))
            Button("Clear rain") { send("cell.clear", cellValues) }
                .accessibilityLabel("Clear the rain cloud placed over the cursor's cell")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("clear"))
        }
    }

    /// Show an earlier or later epoch of the erosion, and run it.
    @ViewBuilder private var epochRow: some View {
        row {
            Button("Epoch -") { send("erosion.show", [Double(mirror.epoch(moved: -1))]) }
                .accessibilityLabel("Show the erosion one epoch earlier")
                .accessibilityValue(mirror.epochLabel)
                .accessibilityIdentifier(port.identifier("epoch-minus"))
            Text(mirror.epochLabel)
                .accessibilityLabel("Shown epoch")
                .accessibilityValue(mirror.epochValue)
                .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                    adjust(direction, epoch: true)
                }
                .accessibilityIdentifier(port.identifier("epoch"))
            Button("Epoch +") { send("erosion.show", [Double(mirror.epoch(moved: 1))]) }
                .accessibilityLabel("Show the erosion one epoch later")
                .accessibilityValue(mirror.epochLabel)
                .accessibilityIdentifier(port.identifier("epoch-plus"))
            Button("Run") { send("erosion.run") }
                .accessibilityLabel("Run the erosion and end the level")
                .accessibilityValue(mirror.measureLabel)
                .accessibilityIdentifier(port.identifier("run"))
        }
    }

    /// Undo, redo and next level.
    @ViewBuilder private var playRow: some View {
        row {
            Button("Undo") { send("play.undo") }
                .accessibilityLabel("Undo the last raise, lower, spillway, cloud or run")
                .accessibilityValue(mirror.actionsMadeLabel)
                .accessibilityIdentifier(port.identifier("undo"))
            Button("Redo") { send("play.redo") }
                .accessibilityLabel("Redo the raise, lower, spillway, cloud or run")
                .accessibilityValue(mirror.actionsMadeLabel)
                .accessibilityIdentifier(port.identifier("redo"))
            Button("Next level") { send("level.next") }
                .accessibilityLabel("Go to the next level")
                .accessibilityValue(mirror.nextLevelLabel)
                .accessibilityIdentifier(port.identifier("next-level"))
        }
    }

    /// The cursor's column and row as action values.
    private var cellValues: [Double] { [Double(mirror.cursorColumn), Double(mirror.cursorRow)] }

    /// Sends `control` through the presenter, which shows a refusal in words and logs its code (feature 524).
    private func send(_ control: String, _ values: [Double] = []) {
        sendAction(control, values)
    }
}
#endif
