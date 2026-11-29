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
// Feature 536 (R02-G24-06) T-R02G2406-005 (FR-R02G2406-001, 005, 006; clarification Q2): the summary element ("Quarry",
// identifier `summary`, the words of `CrystalQuarryFeedbackPlan.summaryText(core:cursor:)`); the cursor's column and
// row as adjustable elements (`accessibilityAdjustableAction`, identifiers `column` and `row`) with their values in
// words ("column c of W, <the cell in words>", "row r of H, <the cell in words>"): incrementing or decrementing them
// moves the cursor by one, clamped, through the presenter (presentation only, never announced; the presenter plays the
// cell's audition when the sound is on); the selected plane (identifier `plane`) adjustable with the value "plane i of
// P, <plane words>": incrementing or decrementing it sends `plane.select [i ± 1]`, clamped to the level's planes (at an
// end nothing is sent), so its new value is spoken and nothing else is posted. A label and a value in words on every
// control: Rotate and Plane ± the selected plane, Split "along <plane words> at <cell>", Unsplit the last split's words
// or "nothing to take back", Lift and Unlift the piece at the cursor and "lifted" or "not lifted", Commit "would win"
// or "would fail: <failure>", Undo and Redo "available" or "not available", Next level the next open level, Inspect:
// none, Reset view, the hint, tutorial, level and mode controls and Sound "on" or "off". Refusals in the feedback
// plan's sentences (the presenter's message). The Sound toggle is a Button (never a segmented picker or a Toggle
// switch the interface tests would have to drive differently; off by default, identifier `sound`; presentation only,
// saving it is R02-G24-07). System text styles; button rows that become columns at accessibility text sizes; wrapping
// text and a 520-point readable width (iPad); the sound plays only while the panel is on screen and the scene is
// active. The existing identifiers and actions are unchanged. Modelled on `ErosionPainterControls` (feature 526,
// T-R02G2306-005).
// Feature 537 (R02-G24-07) T-R02G2407-006 (FR-R02G2407-004, 007, 008, 009; clarifications Q1, Q4): "Replay best
// solution" (identifier `replay`, value "level n") for a level with a verified stored result, outside replay; during
// replay its position ("Step p of n", identifier `replay-position`) with "Step" (identifier `replay-step`, value "step
// p of n") and "Stop replay" (identifier `replay-stop`, value the trace's actions, "n steps"), each a Button with a
// label; the replay controls send through the presenter (`startReplay(port:)`, `stepReplay(port:)`,
// `stopReplay(port:)`: `replay.start [level]`, `replay.step`, `replay.stop`), so a refusal reads in words and its bare
// code is logged; the Sound button saves the choice through `settings.sound [1/0]` (`saveSound(on:port:)`) and reads
// the mirror's choice, which comes from the state. Buttons only, never a segmented picker or a Toggle; every
// identifier is used once. The existing identifiers and actions are unchanged. Modelled on `ErosionPainterControls`
// (feature 527, T-R02G2307-006).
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
    /// built: the interface tests find the controls by these names (the four replay names since feature 537).
    static let identifierNames: [String] = [
        "actions", "status", "tutorial", "failure", "progress", "plan", "message", "preview", "column-minus",
        "column-plus", "row-minus", "row-plus", "cell", "inspect-cursor", "inspect-none", "inspect-detail",
        "plane-minus", "plane-plus", "rotate", "plane", "split", "unsplit", "lift", "unlift", "commit", "undo", "redo",
        "next-level", "reset-view", "dismiss-tutorial", "hint", "hint-text", "band", "stars", "goal", "mode",
        "campaign", "daily", "practice", "level-minus", "level-picked", "level-plus", "play-level", "column", "row",
        "summary", "sound", "replay", "replay-step", "replay-stop", "replay-position",
    ]

    /// The text size: rows become columns at accessibility sizes (feature 536).
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Whether the app's scene is active: the sound plays only while it is (feature 536).
    @Environment(\.scenePhase) private var scenePhase

    /// The widest the panel's content grows, padding included (clarification Q2 of feature 536).
    static let readableWidth: CGFloat = 520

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

    /// A row of controls that becomes a column at accessibility text sizes (feature 536).
    @ViewBuilder private func row(@ViewBuilder _ content: () -> some View) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { content() }
        } else {
            HStack(spacing: 12) { content() }
        }
    }

    /// The Sound toggle (feature 536): a Button that turns the sound on or off, off by default, reading "on" or "off"
    /// (never a segmented picker); since feature 537 it saves the choice through `settings.sound`.
    @ViewBuilder private var soundButton: some View {
        Button(mirror.soundOn ? "Sound: on" : "Sound: off") { saveSound(on: !mirror.soundOn) }
            .disabled(presenter == nil)
            .accessibilityLabel("Sound of the quarry")
            .accessibilityValue(mirror.soundOn ? "on" : "off")
            .accessibilityIdentifier(port.identifier("sound"))
    }

    /// Saves the sound choice through the presenter (`settings.sound [1/0]`, feature 537), or sends it directly
    /// without one.
    private func saveSound(on: Bool) {
        if let presenter { presenter.saveSound(on: on, port: port) } else { send("settings.sound", [on ? 1 : 0]) }
    }

    /// Replay of the verified stored result (feature 537): Replay outside replay for a level with a verified result,
    /// or during replay its position with Step and Stop replay (Buttons only).
    @ViewBuilder private var replaySection: some View {
        if mirror.replaying {
            Text(mirror.replayPositionLabel).font(.callout).fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Replay position")
                .accessibilityValue(mirror.replayPositionLabel)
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
    /// (feature 537).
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

    /// The step of an adjustable element's action (feature 536): +1 for increment, −1 for decrement, nil otherwise.
    private static func step(_ direction: AccessibilityAdjustmentDirection) -> Int? {
        switch direction {
        case .increment: return 1
        case .decrement: return -1
        @unknown default: return nil
        }
    }

    /// Moves the cursor through the presenter (which plays its audition when the sound is on), or directly without one
    /// (feature 536; presentation only).
    private func moveCursor(columns: Int, rows: Int) {
        if let presenter {
            presenter.moveCursor(columns: columns, rows: rows)
        } else {
            mirror.moveColumn(columns)
            mirror.moveRow(rows)
        }
    }

    /// An adjustable element's action (feature 536): increment and decrement move the cursor's column or row
    /// (presentation only), or select the next or previous plane (`plane.select [i ± 1]`, clamped; nothing is sent at
    /// an end, where the plane would not change).
    private func adjust(_ direction: AccessibilityAdjustmentDirection, column: Bool = false, row: Bool = false,
                        plane: Bool = false) {
        guard let step = Self.step(direction) else { return }
        if column { moveCursor(columns: step, rows: 0) }
        if row { moveCursor(columns: 0, rows: step) }
        if plane {
            let next: Int = mirror.plane(moved: step)
            if next != mirror.planeIndex { send("plane.select", [Double(next)]) }
        }
    }

    /// The level, actions, status, failure (while no explanation replaces it; feature 535), progress, plan, level,
    /// refusal and preview lines. The tutorial moved to ``teaching`` (feature 535).
    @ViewBuilder private var header: some View {
        Text("Level \(mirror.levelNumber): \(mirror.actionsLeft) of \(mirror.budget) actions left")
            .font(.headline).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("actions"))
        Text(mirror.status).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("status"))
        if let failure = mirror.failureText, mirror.explanation == nil {
            Text(failure).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("failure"))
        }
        Text(mirror.measureLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("progress"))
        Text("Plan: " + mirror.planLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("plan"))
        Text(mirror.summary).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Quarry")
            .accessibilityValue(mirror.summary)
            .accessibilityIdentifier(port.identifier("summary"))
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
    /// (feature 535; Buttons, never a segmented picker or a stepper).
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
        row {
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
            Text("Inspected " + words).font(.footnote).fixedSize(horizontal: false, vertical: true)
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
            Text("column \(mirror.cursorColumn + 1) of \(mirror.latticeWidth)").font(.footnote)
                .accessibilityLabel("Cursor column")
                .accessibilityValue(mirror.columnValue)
                .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                    adjust(direction, column: true)
                }
                .accessibilityIdentifier(port.identifier("column"))
            Text("row \(mirror.cursorRow + 1) of \(mirror.latticeHeight)").font(.footnote)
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

    /// Select the plane before or after the selected one, or rotate to the next direction.
    @ViewBuilder private var planeRow: some View {
        row {
            Button("Plane -") { send("plane.select", [Double(mirror.plane(moved: -1))]) }
                .accessibilityLabel("Select the previous cleavage plane")
                .accessibilityValue(mirror.planeValue)
                .accessibilityIdentifier(port.identifier("plane-minus"))
            Button("Plane +") { send("plane.select", [Double(mirror.plane(moved: 1))]) }
                .accessibilityLabel("Select the next cleavage plane")
                .accessibilityValue(mirror.planeValue)
                .accessibilityIdentifier(port.identifier("plane-plus"))
            Button("Rotate") { send("plane.rotate") }
                .accessibilityLabel("Select the first plane of the next cleavage direction")
                .accessibilityValue(mirror.planeValue)
                .accessibilityIdentifier(port.identifier("rotate"))
        }
        Text(mirror.planeLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("Selected plane")
            .accessibilityValue(mirror.planeValue)
            .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                adjust(direction, plane: true)
            }
            .accessibilityIdentifier(port.identifier("plane"))
    }

    /// Split or lift the cursor's piece, or take a split or a lift back.
    @ViewBuilder private var planRow: some View {
        row {
            Button("Split") { send("cell.split", cellValues) }
                .accessibilityLabel("Split the cursor's piece along the selected plane")
                .accessibilityValue(mirror.splitValue)
                .accessibilityIdentifier(port.identifier("split"))
            Button("Unsplit") { send("plan.unsplit") }
                .accessibilityLabel("Take back the last split")
                .accessibilityValue(mirror.unsplitValue)
                .accessibilityIdentifier(port.identifier("unsplit"))
            Button("Lift") { send("cell.lift", cellValues) }
                .accessibilityLabel("Mark the cursor's piece for lifting")
                .accessibilityValue(mirror.liftValue)
                .accessibilityIdentifier(port.identifier("lift"))
            Button("Unlift") { send("cell.unlift", cellValues) }
                .accessibilityLabel("Take back the lift of the cursor's piece")
                .accessibilityValue(mirror.liftValue)
                .accessibilityIdentifier(port.identifier("unlift"))
        }
    }

    /// Commit, undo, redo and next level.
    @ViewBuilder private var playRow: some View {
        row {
            Button("Commit") { send("quarry.commit") }
                .accessibilityLabel("Commit the plan and end the level")
                .accessibilityValue(mirror.commitValue)
                .accessibilityIdentifier(port.identifier("commit"))
            Button("Undo") { send("play.undo") }
                .accessibilityLabel("Undo the last selection, split, lift, take-back or commit")
                .accessibilityValue(mirror.undoValue)
                .accessibilityIdentifier(port.identifier("undo"))
            Button("Redo") { send("play.redo") }
                .accessibilityLabel("Redo the selection, split, lift, take-back or commit")
                .accessibilityValue(mirror.redoValue)
                .accessibilityIdentifier(port.identifier("redo"))
            Button("Next level") { send("level.next") }
                .accessibilityLabel("Go to the next level")
                .accessibilityValue(mirror.nextLevelValue)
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
