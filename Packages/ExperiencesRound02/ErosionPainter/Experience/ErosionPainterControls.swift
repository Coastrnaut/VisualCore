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
        "level-plus", "play-level",
    ]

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
            }
            .padding()
        }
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
        Text(mirror.measureLabel).font(.footnote)
            .accessibilityIdentifier(port.identifier("progress"))
        Text(mirror.ledgerLabel).font(.footnote)
            .accessibilityIdentifier(port.identifier("ledger"))
        Text(mirror.targetLabel).font(.footnote)
        if let message = mirror.message {
            Text(message).font(.footnote)
                .accessibilityIdentifier(port.identifier("message"))
        }
        if let preview = mirror.previewLabel {
            Text(preview).font(.footnote)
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
        HStack(spacing: 12) {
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
        HStack(spacing: 12) {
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
        HStack(spacing: 12) {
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
        HStack(spacing: 12) {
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
            Text("Inspected " + words).font(.footnote)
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
        HStack(spacing: 12) {
            Button("Column -") { mirror.moveColumn(-1) }
                .accessibilityLabel("Move the cursor one column left")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("column-minus"))
            Button("Column +") { mirror.moveColumn(1) }
                .accessibilityLabel("Move the cursor one column right")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("column-plus"))
            Button("Row -") { mirror.moveRow(-1) }
                .accessibilityLabel("Move the cursor one row up")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("row-minus"))
            Button("Row +") { mirror.moveRow(1) }
                .accessibilityLabel("Move the cursor one row down")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("row-plus"))
        }
        Text("Cell " + mirror.cellLabel).font(.footnote)
            .accessibilityLabel("Cursor cell")
            .accessibilityValue(mirror.cellLabel)
            .accessibilityIdentifier(port.identifier("cell"))
    }

    /// Raise, lower or dig a spillway on the cursor's cell.
    @ViewBuilder private var terrainRow: some View {
        HStack(spacing: 16) {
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
        HStack(spacing: 16) {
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
        HStack(spacing: 16) {
            Button("Epoch -") { send("erosion.show", [Double(mirror.epoch(moved: -1))]) }
                .accessibilityLabel("Show the erosion one epoch earlier")
                .accessibilityValue(mirror.epochLabel)
                .accessibilityIdentifier(port.identifier("epoch-minus"))
            Text(mirror.epochLabel)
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
        HStack(spacing: 16) {
            Button("Undo") { send("play.undo") }
                .accessibilityLabel("Undo the last raise, lower, spillway, cloud or run")
                .accessibilityIdentifier(port.identifier("undo"))
            Button("Redo") { send("play.redo") }
                .accessibilityLabel("Redo the raise, lower, spillway, cloud or run")
                .accessibilityIdentifier(port.identifier("redo"))
            Button("Next level") { send("level.next") }
                .accessibilityLabel("Go to the next level")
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
