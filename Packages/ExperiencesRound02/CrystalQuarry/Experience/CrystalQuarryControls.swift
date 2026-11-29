// CrystalQuarryControls — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-005, 010; clarification Q4). The
// minimal control panel: a cell cursor (column − and +, row − and +, clamped to the lattice; the cell is named in words
// by the kernel's cell description); the cleavage plane (Plane − and +, `plane.select [index]` of the plane before or
// after the selected one in the level's planes, clamped to them; Rotate, `plane.rotate`, the first plane of the next
// direction); Split (`cell.split [column, row]`) and Lift (`cell.lift [column, row]`) on the cursor's cell, one action
// each; Unsplit (`plan.unsplit`) and Unlift (`cell.unlift [column, row]`), which take back without spending; Commit
// (`quarry.commit`), Undo, Redo and Next level (kernel actions through the action port), each a labelled button (no
// segmented picker: UI tests cannot tap one) with an accessibility label, value and identifier. A change the kernel
// refuses (off the lattice, bedrock, a lifted piece, a repeated split, an empty side, the selected plane again, no
// action left) is still sent: the kernel refuses it and the panel says why. The header shows the actions left of the
// budget, the status (stage, or the failure in words), the progress description, the selected plane in words, the
// plan in words (the text line), the level in words, the tutorial on levels that have one, the failure in words and a
// refused action in words, so no information is carried by colour alone. Touching the slab, hints and full
// accessibility come in later features of R02-G24. Modelled on `ErosionPainterControls` (feature 523, as recorded at
// R02-G23-03).
// Feature 534 (R02-G24-04) T-R02G2404-006 (FR-R02G2404-005, 008, 011, 013; clarifications Q3–Q5): every kernel control
// sends through the presenter (so refusals are shown and logged with their reason code and the level number) and every
// row is kept. The panel gains "Inspect at cursor" (the cursor's cell ringed and described in words; presentation
// only), "Inspect: none" (clears the inspection) with the inspected cell's words, and "Reset view" (the authored
// camera, presentation only; its value "authored" or "orbited"), each a plain button (never a segmented picker, which
// interface tests cannot tap), and the preview in words (the split's record, the changed plan's progress and verdict,
// or the refusal), so no preview or inspection is carried by colour alone. Modelled on `ErosionPainterControls`
// (feature 524, T-R02G2304-006).
// Feature 535 (R02-G24-05) T-R02G2405-005 (FR-R02G2405-001 … 006, 008, 009, 010; clarifications Q1 … Q5): a teaching
// block under the header — the tutorial instruction with "Dismiss tutorial" (`tutorial.dismiss`), "Hint" (each press
// shows the next of three levels through the presenter's `showHint()`; hints send nothing) with the hint text, the
// failure explanation (in place of the short failure line, which stays the status), and the level's band, goal and
// best stars — and a progress block after the view row: "Campaign" (`mode.campaign`), "Daily" (`mode.daily [year,
// month, day]` with today's local date taken by the presenter) and "Practice" (`mode.practice`), and "Level -" and
// "Level +" over the open levels (1 … the frontier, with their bands and stars) with "Play level" (`level.select
// [n]`). Buttons only, with accessibility labels, values and identifiers, never a segmented picker or a stepper (UI
// tests tap buttons); all text wraps in the panel, never over the scene; refusals read in words (the presenter's
// message) and their codes are logged. The existing rows, identifiers and the feature 534 controls are unchanged.
// Modelled on `ErosionPainterControls` (feature 525, T-R02G2305-005).
#if os(iOS)
import CrystalQuarryCore
import SwiftUI
import VisualCoreExperienceHost

/// The control panel of Crystal Quarry.
struct CrystalQuarryControls: View {
    /// Where actions are sent.
    let port: ExperienceActionPort
    /// What the panel shows (and the panel's selection).
    @Bindable var mirror: CrystalQuarryMirror
    /// The presenter (feature 535): hints, the tutorial, the modes and the daily date; nil sends through `sendAction`.
    var presenter: CrystalQuarryPresenter? = nil
    /// Sends a kernel control with its values through the presenter (feature 534: refusals shown and logged).
    let sendAction: (String, [Double]) -> Void
    /// Inspects the cursor's cell through the presenter (feature 534; presentation only).
    let inspectAtCursor: () -> Void
    /// Inspects a cell, or clears the inspection with nil, through the presenter (feature 534; presentation only).
    let inspect: (CrystalQuarryCell?) -> Void
    /// Returns the camera to the authored view through the presenter (feature 534; presentation only).
    let resetView: () -> Void

    /// The accessibility identifier names of the panel's elements (each prefixed by the experience's prefix), as
    /// built: the interface tests find the controls by these names.
    static let identifierNames: [String] = [
        "actions", "status", "tutorial", "failure", "progress", "plan", "message", "preview", "column-minus",
        "column-plus", "row-minus", "row-plus", "cell", "inspect-cursor", "inspect-none", "inspect-detail",
        "plane-minus", "plane-plus", "rotate", "plane", "split", "unsplit", "lift", "unlift", "commit", "undo", "redo",
        "next-level", "reset-view", "dismiss-tutorial", "hint", "hint-text", "band", "stars", "goal", "mode",
        "campaign", "daily", "practice", "level-minus", "level-picked", "level-plus", "play-level",
    ]

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                teaching
                cursorRow
                inspectRow
                planeRow
                planRow
                playRow
                viewRow
                progressRows
            }
            .padding()
        }
    }

    /// The level, actions, status, failure (while no explanation replaces it; feature 535), progress, plan, level,
    /// refusal and preview lines. The tutorial moved to ``teaching`` (feature 535).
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
        Text("Plan: " + mirror.planLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("plan"))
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

    /// The tutorial instruction with Dismiss tutorial, Hint with the hint text, the failure explanation, and the band,
    /// goal and best stars (feature 535); wrapping text.
    @ViewBuilder private var teaching: some View {
        if let tutorial = mirror.tutorialText {
            Text(tutorial).font(.callout).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("tutorial"))
            Button("Dismiss tutorial") { dismissTutorial() }
                .accessibilityLabel("Dismiss the tutorial")
                .accessibilityValue(tutorial)
                .accessibilityIdentifier(port.identifier("dismiss-tutorial"))
        }
        Button("Hint") { presenter?.showHint() }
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
    /// (feature 535; Buttons, never a segmented picker or a stepper).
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
        CrystalQuarryMirror.modeName(mirror.mode) == name ? "selected" : "not selected"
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
            send("mode.daily", CrystalQuarryPresenter.dateValues(CrystalQuarryPresenter.today()))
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

    /// Inspect the cursor's cell or clear the inspection (feature 534; presentation only), with the inspected cell in
    /// words.
    @ViewBuilder private var inspectRow: some View {
        HStack(spacing: 16) {
            Button("Inspect at cursor") { inspectAtCursor() }
                .accessibilityLabel("Inspect the cursor's cell")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("inspect-cursor"))
            Button("Inspect: none") { inspect(nil) }
                .accessibilityLabel("Clear the inspection")
                .accessibilityValue(mirror.inspectedLabel ?? "none")
                .accessibilityIdentifier(port.identifier("inspect-none"))
        }
        if let words = mirror.inspectedLabel {
            Text("Inspected " + words).font(.footnote)
                .accessibilityLabel("Inspected cell")
                .accessibilityValue(words)
                .accessibilityIdentifier(port.identifier("inspect-detail"))
        }
    }

    /// Return the camera to the authored view (feature 534; presentation only).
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

    /// Select the plane before or after the selected one, or rotate to the next direction.
    @ViewBuilder private var planeRow: some View {
        HStack(spacing: 16) {
            Button("Plane -") { send("plane.select", [Double(mirror.plane(moved: -1))]) }
                .accessibilityLabel("Select the previous cleavage plane")
                .accessibilityValue(mirror.planeLabel)
                .accessibilityIdentifier(port.identifier("plane-minus"))
            Button("Plane +") { send("plane.select", [Double(mirror.plane(moved: 1))]) }
                .accessibilityLabel("Select the next cleavage plane")
                .accessibilityValue(mirror.planeLabel)
                .accessibilityIdentifier(port.identifier("plane-plus"))
            Button("Rotate") { send("plane.rotate") }
                .accessibilityLabel("Select the first plane of the next cleavage direction")
                .accessibilityValue(mirror.planeLabel)
                .accessibilityIdentifier(port.identifier("rotate"))
        }
        Text(mirror.planeLabel).font(.footnote)
            .accessibilityLabel("Selected plane")
            .accessibilityValue(mirror.planeLabel)
            .accessibilityIdentifier(port.identifier("plane"))
    }

    /// Split or lift the cursor's piece, or take a split or a lift back.
    @ViewBuilder private var planRow: some View {
        HStack(spacing: 16) {
            Button("Split") { send("cell.split", cellValues) }
                .accessibilityLabel("Split the cursor's piece along the selected plane")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("split"))
            Button("Unsplit") { send("plan.unsplit") }
                .accessibilityLabel("Take back the last split")
                .accessibilityValue(mirror.planLabel)
                .accessibilityIdentifier(port.identifier("unsplit"))
            Button("Lift") { send("cell.lift", cellValues) }
                .accessibilityLabel("Mark the cursor's piece for lifting")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("lift"))
            Button("Unlift") { send("cell.unlift", cellValues) }
                .accessibilityLabel("Take back the lift of the cursor's piece")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("unlift"))
        }
    }

    /// Commit, undo, redo and next level.
    @ViewBuilder private var playRow: some View {
        HStack(spacing: 16) {
            Button("Commit") { send("quarry.commit") }
                .accessibilityLabel("Commit the plan and end the level")
                .accessibilityValue(mirror.measureLabel)
                .accessibilityIdentifier(port.identifier("commit"))
            Button("Undo") { send("play.undo") }
                .accessibilityLabel("Undo the last selection, split, lift, take-back or commit")
                .accessibilityIdentifier(port.identifier("undo"))
            Button("Redo") { send("play.redo") }
                .accessibilityLabel("Redo the selection, split, lift, take-back or commit")
                .accessibilityIdentifier(port.identifier("redo"))
            Button("Next level") { send("level.next") }
                .accessibilityLabel("Go to the next level")
                .accessibilityIdentifier(port.identifier("next-level"))
        }
    }

    /// The cursor's column and row as action values.
    private var cellValues: [Double] { [Double(mirror.cursorColumn), Double(mirror.cursorRow)] }

    /// Sends `control` through the presenter, which shows a refusal in words and logs its code with the level number
    /// (feature 534).
    private func send(_ control: String, _ values: [Double] = []) {
        sendAction(control, values)
    }
}
#endif
