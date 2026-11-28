// MyceliumArchitectControls — feature 513 (R02-G22-03) T-R02G2203-005 (FR-R02G2203-005, 010; clarification Q5). The
// minimal control panel: a cell cursor (column − and +, row − and +, clamped to the board; the cell is named in words
// by the kernel's cell description); nutrient (`cell.nutrient [column, row]`), blocker (`cell.blocker [column, row]`)
// and clear (`cell.clear [column, row]`) on the cursor's cell, one action each; a direction picker (direction − and +,
// cyclic over north … north-west, as buttons, since UI tests cannot tap a segmented picker) with seed
// (`root.seed [direction]`) and unseed (`root.unseed [direction]`), one action each; the shown pulse (pulse − and +,
// `growth.show [pulse]`, clamped to 0 … the pulses run: presentation only); running the growth (`growth.run`), undo,
// redo and next level (kernel actions through the action port), each with an accessibility label, value and
// identifier. A change the kernel refuses (a cell off the sites or not empty, a limit reached, a starting seed, no
// action left) is still sent: the kernel refuses it and the panel says why. The header shows the actions left of the
// budget, the status (stage, or the failure in words), the progress description, the level in words, the tutorial on
// levels that have one, the failure in words and a refused action in words; every terminal is named in words, so no
// information is carried by colour alone. Touching the board, scrubbing the growth and full accessibility come in later
// features of R02-G22. Modelled on `BinaryGardensControls` (feature 503).
// Feature 514 (R02-G22-04) T-R02G2204-006 (FR-R02G2204-011, 013; clarification Q2): every kernel control sends through
// the presenter (so refusals are shown and logged with their reason code) and every row is kept. The panel gains the
// placement tool as two buttons, "Nutrient tool" and "Blocker tool" (never a segmented picker, which interface tests
// cannot tap; the chosen one carries the selected trait and the value "selected"), which choose what a tap on an empty
// site places; "Place at cursor" (one `cell.nutrient` or `cell.blocker [column, row]` by the tool on the cursor's cell);
// "Inspect cursor" and "Inspect: none" (presentation only) with the inspected cell's words; "Reset view" (the authored
// camera, presentation only; its value "authored" or "orbited"); and the preview in words (the predicted verdict or
// the refusal), so no preview or inspection is carried by colour alone. Modelled on `BinaryGardensControls`
// (feature 504).
// Feature 515 (R02-G22-05) T-R02G2205-005 (FR-R02G2205-001 … 005, 008, 010; clarifications Q1 … Q5): a teaching block
// under the header — the tutorial instruction with "Dismiss tutorial" (`tutorial.dismiss`), "Hint" (each press shows
// the next of three levels through the presenter's `showHint()`; hints send nothing) with the hint text, the failure
// explanation (in place of the short failure words), and the level's band, goal and best stars — and a progress block
// after the view row: "Campaign" (`mode.campaign`), "Daily" (`mode.daily [year, month, day]` with today's local date
// from the presenter) and "Practice" (`mode.practice`), and a stepper over the open levels (1 … the frontier, with
// their bands and stars) with "Play level" (`level.select [n]`). Buttons and a stepper with accessibility labels,
// values and identifiers, never a segmented picker; all wrapping text in the panel, never over the scene; refusals
// read in words. The existing rows, identifiers and the feature 514 controls are unchanged. Modelled on
// `BinaryGardensControls` (feature 505).
// Feature 516 (R02-G22-06) T-R02G2206-005 (FR-R02G2206-001, 005, 006; clarification Q4): the summary element
// ("Network", identifier `summary`, the words of `MyceliumArchitectFeedbackPlan.summaryText(core:cursor:)`); the
// cursor's column and row, the direction and the shown pulse as adjustable elements (`accessibilityAdjustableAction`,
// identifiers `column`, `row`, `direction` and `pulse`) with their values in words ("column c of W, <the cell in
// words>", "row r of H, <the cell in words>", "direction <compass name>, d of 8", "pulse p of P"): incrementing or
// decrementing them changes only the presentation (the cursor through the presenter, which plays its audition when the
// sound is on; the direction cyclically like its − and + buttons; the pulse through `growth.show`, clamped to 0 … the
// pulses run); a label and a value in words on every control (Run the progress, Undo and Redo the actions made, Next
// level the next open level, Dismiss tutorial the instruction, Sound "on" or "off"); refusals in the feedback plan's
// sentences; the Sound toggle (a `Toggle`, never a segmented picker; off by default, identifier `sound`; presentation
// only, saving it is R02-G22-07); button rows that become columns at accessibility text sizes; wrapping text and a
// 520-point readable width (iPad). The existing identifiers and actions are unchanged. Modelled on
// `BinaryGardensControls` (feature 506).
// Feature 517 (R02-G22-07) T-R02G2207-006 (FR-R02G2207-004, 007, 008, 009; clarifications Q4, Q5): "Replay best
// solution" (identifier `replay`, value "level n") for a level with a verified stored result, outside replay; during
// replay its position ("Replay: step k of n", identifier `replay-position`) with Step (identifier `replay-step`, value
// "step k of n") and Stop (identifier `replay-stop`, value the trace's actions, "n steps"), each with a label; the
// replay controls send through the presenter (`replay.start [level]`, `replay.step`, `replay.stop`), so a refusal reads
// in words and its bare code is logged; the Sound toggle saves the choice through `settings.sound [1/0]` and reads the
// mirror's choice, which comes from the state. The existing identifiers and actions are unchanged. Modelled on
// `BinaryGardensControls` (feature 507).
#if os(iOS)
import MyceliumArchitectCore
import SwiftUI
import VisualCoreExperienceHost

/// The control panel of Mycelium Architect.
struct MyceliumArchitectControls: View {
    /// Where actions are sent.
    let port: ExperienceActionPort
    /// What the panel shows (and the panel's selection).
    @Bindable var mirror: MyceliumArchitectMirror
    /// The presenter (feature 515): hints, the tutorial, the modes and the daily date; nil sends through `sendAction`.
    var presenter: MyceliumArchitectPresenter? = nil
    /// Sends a kernel control with its values through the presenter (feature 514: refusals shown and logged).
    let sendAction: (String, [Double]) -> Void
    /// Chooses the placement tool through the presenter (feature 514; presentation only).
    let chooseTool: (MyceliumArchitectTool) -> Void
    /// Sends the tool's placement on the cursor's cell through the presenter (feature 514).
    let placeAtCursor: () -> Void
    /// Inspects a cell, or clears the inspection with nil, through the presenter (feature 514; presentation only).
    let inspect: (MyceliumArchitectCell?) -> Void
    /// Returns the camera to the authored view through the presenter (feature 514; presentation only).
    let resetView: () -> Void

    /// The accessibility identifier names of the panel's elements (each prefixed by the experience's prefix), as
    /// built: the interface tests find the controls by these names.
    static let identifierNames: [String] = [
        "actions", "status", "tutorial", "failure", "progress", "message", "column-minus", "column-plus", "row-minus",
        "row-plus", "cell", "nutrient", "blocker", "clear", "direction-minus", "direction", "direction-plus", "seed",
        "unseed", "pulse-minus", "pulse", "pulse-plus", "run", "terminals", "undo", "redo", "next-level",
        "tool-nutrient", "tool-blocker", "place", "preview", "inspect-cursor", "inspect-none", "inspect-detail",
        "reset-view", "dismiss-tutorial", "hint", "hint-text", "band", "stars", "goal", "mode", "campaign", "daily",
        "practice", "level-picker", "play-level", "column", "row", "summary", "sound", "replay", "replay-position",
        "replay-step", "replay-stop", "explanation",
    ]

    /// The text size: rows become columns at accessibility sizes (feature 516).
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Whether the app's scene is active: the sound plays only while it is (feature 516).
    @Environment(\.scenePhase) private var scenePhase

    /// The widest the panel's content grows, padding included (clarification Q4 of feature 516).
    static let readableWidth: CGFloat = 520

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                teaching
                toolRow
                cursorRow
                cellRow
                inspectRow
                directionRow
                pulseRow
                playRow
                viewRow
                progressRows
                replaySection
                soundToggle
            }
            .padding()
            .frame(maxWidth: Self.readableWidth, alignment: .leading)
        }
        .onAppear { presenter?.controlsAppeared() }
        .onDisappear { presenter?.controlsDisappeared() }
        .onChange(of: scenePhase) { _, phase in presenter?.sceneActive(phase == .active) }
    }

    /// A row of controls that becomes a column at accessibility text sizes (feature 516).
    @ViewBuilder private func row(@ViewBuilder _ content: () -> some View) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { content() }
        } else {
            HStack(spacing: 12) { content() }
        }
    }

    /// The Sound toggle (feature 516; a Toggle, off by default; since feature 517 saved through `settings.sound`).
    @ViewBuilder private var soundToggle: some View {
        Toggle("Sound", isOn: Binding(get: { mirror.soundOn }, set: { (on: Bool) in saveSound(on: on) }))
            .disabled(presenter == nil)
            .accessibilityLabel("Sound of the network")
            .accessibilityValue(mirror.soundOn ? "on" : "off")
            .accessibilityIdentifier(port.identifier("sound"))
    }

    /// Saves the sound choice through the presenter (`settings.sound [1/0]`, feature 517), or sends it directly
    /// without one.
    private func saveSound(on: Bool) {
        if let presenter { presenter.saveSound(on: on, port: port) } else { send("settings.sound", [on ? 1 : 0]) }
    }

    /// Replay of the verified stored result (feature 517): Replay outside replay for a level with a verified result,
    /// or during replay its position with Step and Stop.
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
                Button("Stop") { replay("replay.stop") }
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
    /// (feature 517).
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

    /// The step of an adjustable element's action (feature 516): +1 for increment, −1 for decrement, nil otherwise.
    private static func step(_ direction: AccessibilityAdjustmentDirection) -> Int? {
        switch direction {
        case .increment: return 1
        case .decrement: return -1
        @unknown default: return nil
        }
    }

    /// Moves the cursor through the presenter (which plays its audition when the sound is on), or directly without one
    /// (feature 516; presentation only).
    private func moveCursor(columns: Int, rows: Int) {
        if let presenter {
            presenter.moveCursor(columns: columns, rows: rows)
        } else {
            mirror.moveColumn(columns)
            mirror.moveRow(rows)
        }
    }

    /// An adjustable element's action (feature 516): increment and decrement move the cursor's column or row, the
    /// direction (cyclic) or the shown pulse (`growth.show`, clamped), all presentation only.
    private func adjust(_ direction: AccessibilityAdjustmentDirection, column: Bool = false, row: Bool = false,
                        compass: Bool = false, pulse: Bool = false) {
        guard let step = Self.step(direction) else { return }
        if column { moveCursor(columns: step, rows: 0) }
        if row { moveCursor(columns: 0, rows: step) }
        if compass { mirror.direction = mirror.direction(moved: step) }
        if pulse { send("growth.show", [Double(mirror.pulse(moved: step))]) }
    }

    /// The level, actions, status, failure (while no explanation replaces it; feature 515), progress, refusal and
    /// preview lines. The tutorial moved to ``teaching`` (feature 515).
    @ViewBuilder private var header: some View {
        Text("Level \(mirror.levelNumber) · \(mirror.actionsLeft) of \(mirror.budget) actions left")
            .font(.headline)
            .accessibilityIdentifier(port.identifier("actions"))
        Text(mirror.status).font(.subheadline)
            .accessibilityIdentifier(port.identifier("status"))
        if let failure = mirror.failureText, mirror.explanation == nil {
            Text(failure).font(.footnote)
                .accessibilityIdentifier(port.identifier("failure"))
        }
        Text(mirror.measureLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("progress"))
        Text(mirror.summary).font(.footnote)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Network")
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

    /// The placement tool as two buttons (feature 514; never a segmented picker) and "Place at cursor".
    @ViewBuilder private var toolRow: some View {
        row {
            toolButton(.nutrient, title: "Nutrient tool", name: "tool-nutrient")
            toolButton(.blocker, title: "Blocker tool", name: "tool-blocker")
            Button("Place at cursor") { placeAtCursor() }
                .accessibilityLabel("Place the chosen tool's item on the cursor's cell")
                .accessibilityValue(mirror.toolLabel + " at " + mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("place"))
        }
    }

    /// One tool button: chooses `tool` (presentation only); the chosen one is marked selected in words and by trait.
    private func toolButton(_ tool: MyceliumArchitectTool, title: String, name: String) -> some View {
        let chosen: Bool = mirror.tool == tool
        let traits: AccessibilityTraits = chosen ? .isSelected : []
        let shown: String = chosen ? title + " ✓" : title
        return Button(shown) { chooseTool(tool) }
            .accessibilityLabel(title)
            .accessibilityValue(chosen ? "selected" : "not selected")
            .accessibilityAddTraits(traits)
            .accessibilityIdentifier(port.identifier(name))
    }

    /// Inspect the cursor's cell or nothing (feature 514; presentation only), with the inspected cell in words.
    @ViewBuilder private var inspectRow: some View {
        row {
            Button("Inspect cursor") { inspect(mirror.cursor) }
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

    /// The tutorial instruction with Dismiss tutorial, Hint with the hint text, the failure explanation, and the band,
    /// goal and best stars (feature 515); wrapping text.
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
                // Its own identifier since feature 519 (R02-G22-09; it shared `failure` with the failure line).
                .accessibilityIdentifier(port.identifier("explanation"))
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

    /// The mode buttons and the stepper over the open levels with their bands and stars, with Play level
    /// (feature 515; never a segmented picker).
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
            Stepper(mirror.levelLabel(mirror.pickedLevel),
                    onIncrement: { mirror.pickedLevel = min(mirror.pickedLevel + 1, mirror.frontier) },
                    onDecrement: { mirror.pickedLevel = max(mirror.pickedLevel - 1, 1) })
                .accessibilityLabel("Level to play")
                .accessibilityValue(mirror.levelLabel(mirror.pickedLevel))
                .accessibilityIdentifier(port.identifier("level-picker"))
            Button("Play level") { selectLevel(mirror.pickedLevel) }
                .accessibilityLabel("Play the picked level")
                .accessibilityValue(mirror.levelLabel(mirror.pickedLevel))
                .accessibilityIdentifier(port.identifier("play-level"))
        }
    }

    /// "selected" when `name` is the current mode's name, else "not selected".
    private func modeValue(_ name: String) -> String {
        MyceliumArchitectMirror.modeName(mirror.mode) == name ? "selected" : "not selected"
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
            send("mode.daily", MyceliumArchitectPresenter.dateValues(MyceliumArchitectPresenter.today()))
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

    /// Return the camera to the authored view (feature 514; presentation only).
    @ViewBuilder private var viewRow: some View {
        Button("Reset view") { resetView() }
            .accessibilityLabel("Return the camera to the authored view")
            .accessibilityValue(mirror.orbited ? "orbited" : "authored")
            .accessibilityIdentifier(port.identifier("reset-view"))
    }

    /// Move the cell cursor by a column or a row.
    @ViewBuilder private var cursorRow: some View {
        row {
            Button("Column −") { moveCursor(columns: -1, rows: 0) }
                .accessibilityLabel("Move the cursor one column left")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("column-minus"))
            Button("Column +") { moveCursor(columns: 1, rows: 0) }
                .accessibilityLabel("Move the cursor one column right")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("column-plus"))
            Button("Row −") { moveCursor(columns: 0, rows: -1) }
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

    /// Place a nutrient or a blocker on the cursor's cell, or clear it.
    @ViewBuilder private var cellRow: some View {
        row {
            Button("Nutrient") { send("cell.nutrient", cellValues) }
                .accessibilityLabel("Place a nutrient on the cursor's cell")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("nutrient"))
            Button("Blocker") { send("cell.blocker", cellValues) }
                .accessibilityLabel("Place a blocker on the cursor's cell")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("blocker"))
            Button("Clear") { send("cell.clear", cellValues) }
                .accessibilityLabel("Clear the nutrient or blocker on the cursor's cell")
                .accessibilityValue(mirror.cellLabel)
                .accessibilityIdentifier(port.identifier("clear"))
        }
    }

    /// Choose a direction and seed or unseed it at the root.
    @ViewBuilder private var directionRow: some View {
        row {
            Button("Direction −") { mirror.direction = mirror.direction(moved: -1) }
                .accessibilityLabel("Choose the previous direction")
                .accessibilityValue(mirror.directionLabel)
                .accessibilityIdentifier(port.identifier("direction-minus"))
            Text(mirror.directionLabel)
                .accessibilityLabel("Direction")
                .accessibilityValue(mirror.directionValue)
                .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                    adjust(direction, compass: true)
                }
                .accessibilityIdentifier(port.identifier("direction"))
            Button("Direction +") { mirror.direction = mirror.direction(moved: 1) }
                .accessibilityLabel("Choose the next direction")
                .accessibilityValue(mirror.directionLabel)
                .accessibilityIdentifier(port.identifier("direction-plus"))
        }
        row {
            Button("Seed") { send("root.seed", [Double(mirror.selectedDirection.rawValue)]) }
                .accessibilityLabel("Seed a filament from the root in the chosen direction")
                .accessibilityValue(mirror.directionLabel)
                .accessibilityIdentifier(port.identifier("seed"))
            Button("Unseed") { send("root.unseed", [Double(mirror.selectedDirection.rawValue)]) }
                .accessibilityLabel("Remove the seed in the chosen direction")
                .accessibilityValue(mirror.directionLabel)
                .accessibilityIdentifier(port.identifier("unseed"))
        }
    }

    /// Show an earlier or later pulse of the growth, and run it.
    @ViewBuilder private var pulseRow: some View {
        row {
            Button("Pulse −") { send("growth.show", [Double(mirror.pulse(moved: -1))]) }
                .accessibilityLabel("Show the growth one pulse earlier")
                .accessibilityValue(mirror.pulseLabel)
                .accessibilityIdentifier(port.identifier("pulse-minus"))
            Text(mirror.pulseLabel)
                .accessibilityLabel("Shown pulse")
                .accessibilityValue(mirror.pulseValue)
                .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                    adjust(direction, pulse: true)
                }
                .accessibilityIdentifier(port.identifier("pulse"))
            Button("Pulse +") { send("growth.show", [Double(mirror.pulse(moved: 1))]) }
                .accessibilityLabel("Show the growth one pulse later")
                .accessibilityValue(mirror.pulseLabel)
                .accessibilityIdentifier(port.identifier("pulse-plus"))
            Button("Run") { send("growth.run") }
                .accessibilityLabel("Run the growth and end the level")
                .accessibilityValue(mirror.measureLabel)
                .accessibilityIdentifier(port.identifier("run"))
        }
        Text(mirror.terminalsLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("terminals"))
    }

    /// Undo, redo and next level.
    @ViewBuilder private var playRow: some View {
        row {
            Button("Undo") { send("play.undo") }
                .accessibilityLabel("Undo the last placement, clear, seed or run")
                .accessibilityValue(mirror.actionsMadeLabel)
                .accessibilityIdentifier(port.identifier("undo"))
            Button("Redo") { send("play.redo") }
                .accessibilityLabel("Redo the placement, clear, seed or run")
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

    /// Sends `control` through the presenter, which shows a refusal in words and logs its code (feature 514).
    private func send(_ control: String, _ values: [Double] = []) {
        sendAction(control, values)
    }
}
#endif
