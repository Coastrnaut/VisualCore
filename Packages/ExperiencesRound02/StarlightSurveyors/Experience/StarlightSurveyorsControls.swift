// StarlightSurveyorsControls — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-005, 010; clarification
// Q4). The minimal control panel: Turn X − and +, Turn Y − and +, Turn Z − and + (`gimbal.turn [axis, step]`, shown
// for the level's turnable gimbals only), Zoom − and + (`zoom.step [step]`), each one action; Lock
// (`checkpoint.lock`) and Unlock (`checkpoint.unlock`), which spend nothing; Commit (`alignment.commit`), Undo, Redo
// and Next level (kernel actions through the action port), each a labelled button (no segmented picker: UI tests
// cannot tap one) with an accessibility label, value and identifier. A change the kernel refuses (gimbal y at ±17, no
// wider or narrower zoom, every checkpoint locked, none locked, no action left) is still sent: the kernel refuses it
// and the panel says why. The header shows the actions left of the budget, the status (stage, or the failure in
// words), the progress description (the gimbals' angles, the zoom, the checkpoints locked and the actions left), the
// pose in words, the text line with the kernel's words for the next checkpoint's pairs (or every checkpoint's after a
// commit), the level in words, the tutorial on levels that have one, the failure in words and a refused action in
// words, so no information is carried by colour alone. Touching the instrument, hints and full accessibility come in
// later features of R02-G25. Modelled on `CrystalQuarryControls` (feature 533, as recorded at R02-G24-03).
// Feature 544 (R02-G25-04) T-R02G2504-006 (agent C; FR-R02G2504-005, 008, 011, 013): every kernel control sends through
// the presenter (so refusals are shown and logged with their bare reason code and the level number) and every row and
// identifier is kept. The panel gains an Inspect row — "Inspect: next star" (`inspect-next-star`), "Inspect: next
// lens" (`inspect-next-lens`), "Inspect: gimbal x", "y" and "z" (`inspect-gimbal-x`, `-y`, `-z`), "Inspect:
// checkpoint" (`inspect-checkpoint`) and "Inspect: none" (`inspect-none`) — with the inspected target's words
// (`inspect-detail`), and "Reset view" (`reset-view`, the authored camera; its value "authored" or "orbited"), all
// presentation only, each a plain button with an accessibility label, value and identifier (never a segmented picker,
// which interface tests cannot tap), and the preview in words (`preview`: the pose, checkpoints and actions left after
// the accepted steps, the next checkpoint's pairs, or the refusal), so no preview or inspection is carried by colour
// alone. Modelled on `CrystalQuarryControls` (feature 534, T-R02G2404-006).
// Feature 545 (R02-G25-05) T-R02G2505-005 (FR-R02G2505-001 … 006, 008, 009, 010; clarifications Q1 … Q5; research
// R14): a teaching block under the header — the tutorial instruction (`tutorial`) with "Dismiss tutorial"
// (`dismiss-tutorial`, `tutorial.dismiss`), "Hint" (`hint`, value "none shown" or "level n of 3"; each press shows the
// next of three levels through the presenter's `showHint()`; hints send nothing) with the hint text (`hint-text`), the
// failure explanation in the `failure` row (in place of the short failure line, which stays the status), and the
// level's band (`band`), goal (`goal`) and best stars (`stars`) — and a progress block after the view row: the mode
// (`mode`), "Campaign" (`campaign`, `mode.campaign`), "Daily" (`daily`, `mode.daily [year, month, day]` with today's
// local date taken by the presenter) and "Practice" (`practice`, `mode.practice`), and "Level -" (`level-minus`) and
// "Level +" (`level-plus`) over the open levels (1 … the frontier, with their bands and stars in `level-picked`'s
// label) with "Play level" (`play-level`, `level.select [n]`). Buttons only, with accessibility labels, values and
// identifiers, never a segmented picker or a stepper (UI tests tap buttons); all text wraps in the panel, never over
// the instrument; refusals read in words (the presenter's message) and their codes are logged. The existing rows and
// identifiers are unchanged. Modelled on `CrystalQuarryControls` (feature 535, T-R02G2405-005).
// Feature 546 (R02-G25-06) T-R02G2506-005 (FR-R02G2506-001, 005, 006; clarification Q2): the summary element
// ("Observatory", identifier `summary`, the words of `StarlightSurveyorsFeedbackPlan.summaryText(core:)`); one
// adjustable element per turnable gimbal (`accessibilityAdjustableAction`; labels "Gimbal x", "Gimbal y", "Gimbal z",
// identifiers `gimbal-x`, `gimbal-y`, `gimbal-z`, value the angle in degrees with a true minus sign, "−15°"):
// incrementing or decrementing it sends `gimbal.turn [axis, ±1]` through the presenter (`adjustGimbal(_:step:port:)`),
// planned and announced like any other send (a refusal at gimbal y's ±85° or with no action left is announced); and one
// for the zoom ("Zoom", identifier `zoom`, value "2.5×, setting 3 of 4"): increment sends `zoom.step [1]` (zoom in),
// decrement `zoom.step [−1]` (`adjustZoom(step:port:)`; an end of the zoom list is refused and announced). A label and
// a value in words on every control: the Turn buttons the gimbal's angle, the Zoom buttons the zoom value, Lock "c of K
// checkpoints locked, checkpoint k would pass" (or "would not pass", or "every checkpoint locked"), Unlock "c of K
// checkpoints locked", Commit "would win" or "would fail: <failure>", Undo and Redo "available" or "not available",
// Next level the next open level, the Inspect buttons and Inspect: none the inspected target, Reset view, the hint,
// Dismiss tutorial, the level and mode controls, and Sound "on" or "off". Refusals in the feedback plan's sentences
// (the presenter's message). The Sound choice is a Button (never a segmented picker or a Toggle switch the interface
// tests would have to drive differently; off by default, identifier `sound`; presentation only, saving it is
// R02-G25-07). System text styles and colours; button rows that become columns at accessibility text sizes; wrapping
// text and a 520-point readable width (iPad); the sound plays only while the panel is on screen and the scene is
// active. The existing identifiers and actions are unchanged. Modelled on `CrystalQuarryControls` (feature 536,
// T-R02G2406-005).
// Feature 547 (R02-G25-07) T-R02G2507-006 (FR-R02G2507-004, 007, 008, 009; clarifications Q1, Q4): "Replay best
// solution" (identifier `replay`, value "level n") for a level with a verified stored result, outside replay; during
// replay its position ("Step p of n", identifier `replay-position`) with "Step" (identifier `replay-step`, value "step
// p of n") and "Stop replay" (identifier `replay-stop`, value the trace's actions, "n steps"), each a Button with a
// label, laid out as the rest of the panel (a button row that becomes a column at accessibility text sizes, wrapping
// text, the 520-point readable width); the replay controls send through the presenter (`startReplay(port:)`,
// `stepReplay(port:)`, `stopReplay(port:)`: `replay.start [level]`, `replay.step`, `replay.stop`), so a refusal reads
// in words and its bare code is logged; the Sound button saves the choice through `settings.sound [1/0]`
// (`saveSound(on:port:)`) and reads the mirror's choice, which comes from the state. Buttons only, never a segmented
// picker or a Toggle; every identifier is used once. The existing identifiers and actions are unchanged. Modelled on
// `CrystalQuarryControls` (feature 537, T-R02G2407-006).
#if os(iOS)
import StarlightSurveyorsCore
import SwiftUI
import VisualCoreExperienceHost

/// The control panel of Starlight Surveyors.
struct StarlightSurveyorsControls: View {
    /// Where actions are sent.
    let port: ExperienceActionPort
    /// What the panel shows.
    @Bindable var mirror: StarlightSurveyorsMirror
    /// The presenter (feature 545): hints, the tutorial, the modes and the daily date; nil sends through `sendAction`.
    var presenter: StarlightSurveyorsPresenter? = nil
    /// Sends a kernel control with its values through the presenter (feature 544: refusals shown and logged).
    let sendAction: (String, [Double]) -> Void
    /// Inspects a target, or clears the inspection with nil, through the presenter (feature 544; presentation only).
    let inspect: (StarlightSurveyorsInspection?) -> Void
    /// Returns the camera to the authored view through the presenter (feature 544; presentation only).
    let resetView: () -> Void

    /// The accessibility identifier names of the panel's elements (each prefixed by the experience's prefix), as
    /// built: the interface tests find the controls by these names (the Turn rows only for turnable gimbals; the four
    /// replay names since feature 547; `target`, the level description, since feature 549, T-R02G2509-003: 57 names).
    static let identifierNames: [String] = [
        "actions", "status", "tutorial", "failure", "progress", "pose", "text-line", "target", "message",
        "preview", "turn-x-minus", "turn-x-plus", "turn-y-minus", "turn-y-plus", "turn-z-minus", "turn-z-plus",
        "zoom-minus", "zoom-plus", "lock", "unlock", "commit", "undo", "redo", "next-level", "inspect-next-star",
        "inspect-next-lens", "inspect-gimbal-x", "inspect-gimbal-y", "inspect-gimbal-z", "inspect-checkpoint",
        "inspect-none", "inspect-detail", "reset-view", "dismiss-tutorial", "hint", "hint-text", "band", "goal",
        "stars", "mode", "campaign", "daily", "practice", "level-minus", "level-picked", "level-plus", "play-level",
        "gimbal-x", "gimbal-y", "gimbal-z", "zoom", "summary", "sound", "replay", "replay-step", "replay-stop",
        "replay-position",
    ]

    /// The text size: rows become columns at accessibility sizes (feature 546).
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Whether the app's scene is active: the sound plays only while it is (feature 546).
    @Environment(\.scenePhase) private var scenePhase

    /// The widest the panel's content grows, padding included (clarification Q2 of feature 546).
    static let readableWidth: CGFloat = 520

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                teaching
                turnRows
                zoomRow
                lockRow
                playRow
                inspectRows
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

    /// A row of controls that becomes a column at accessibility text sizes (feature 546).
    @ViewBuilder private func row(@ViewBuilder _ content: () -> some View) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { content() }
        } else {
            HStack(spacing: 12) { content() }
        }
    }

    /// The Sound choice (feature 546): a Button that turns the sound on or off, off by default, reading "on" or "off"
    /// (never a segmented picker); since feature 547 it saves the choice through `settings.sound`.
    @ViewBuilder private var soundButton: some View {
        Button(mirror.soundOn ? "Sound: on" : "Sound: off") { saveSound(on: !mirror.soundOn) }
            .disabled(presenter == nil)
            .accessibilityLabel("Sound of the observatory")
            .accessibilityValue(mirror.soundOn ? "on" : "off")
            .accessibilityIdentifier(port.identifier("sound"))
    }

    /// Saves the sound choice through the presenter (`settings.sound [1/0]`, feature 547), or sends it directly
    /// without one.
    private func saveSound(on: Bool) {
        if let presenter { presenter.saveSound(on: on, port: port) } else { send("settings.sound", [on ? 1 : 0]) }
    }

    /// Replay of the verified stored result (feature 547): Replay outside replay for a level with a verified result,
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
    /// (feature 547).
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

    /// The step of an adjustable element's action (feature 546): +1 for increment, −1 for decrement, nil otherwise.
    private static func step(_ direction: AccessibilityAdjustmentDirection) -> Int? {
        switch direction {
        case .increment: return 1
        case .decrement: return -1
        @unknown default: return nil
        }
    }

    /// The adjustable element of gimbal `axis` (0 x, 1 y, 2 z) was incremented or decremented (feature 546): one
    /// `gimbal.turn [axis, ±1]` through the presenter (planned, refusals shown, logged and announced), or through
    /// `sendAction` without one.
    private func adjustGimbal(_ direction: AccessibilityAdjustmentDirection, axis: Int) {
        guard let step = Self.step(direction), let gimbal = StarlightSurveyorsAxis(rawValue: axis) else { return }
        if let presenter {
            presenter.adjustGimbal(gimbal, step: step, port: port)
        } else {
            send("gimbal.turn", [Double(axis), Double(step)])
        }
    }

    /// The zoom's adjustable element was incremented (`zoom.step [1]`, zoom in) or decremented (`zoom.step [−1]`)
    /// (feature 546): one send through the presenter, or through `sendAction` without one.
    private func adjustZoom(_ direction: AccessibilityAdjustmentDirection) {
        guard let step = Self.step(direction) else { return }
        if let presenter {
            presenter.adjustZoom(step: step, port: port)
        } else {
            send("zoom.step", [Double(step)])
        }
    }

    /// The level, actions, status, failure (while no explanation replaces it; feature 545), progress, pose, text
    /// line, level, refusal and preview lines. The tutorial moved to ``teaching`` (feature 545).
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
        Text("Pose: " + mirror.poseLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("pose"))
        Text(mirror.textLine).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("Alignment")
            .accessibilityValue(mirror.textLine)
            .accessibilityIdentifier(port.identifier("text-line"))
        Text(mirror.summary).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Observatory")
            .accessibilityValue(mirror.summary)
            .accessibilityIdentifier(port.identifier("summary"))
        // Feature 549 (R02-G25-09) T-R02G2509-003: the level description carries an identifier too (clarification Q1).
        Text(mirror.targetLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("target"))
        if let message = mirror.message {
            Text(message).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("message"))
        }
        if let preview = mirror.previewLabel {
            Text(preview).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Preview")
                .accessibilityValue(preview)
                .accessibilityIdentifier(port.identifier("preview"))
        }
    }

    /// The tutorial instruction with Dismiss tutorial, Hint with the hint text, the failure explanation, and the band,
    /// goal and best stars (feature 545); wrapping text.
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
            Text(mirror.starsLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(port.identifier("stars"))
        }
        Text(mirror.goalLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(port.identifier("goal"))
    }

    /// The mode buttons, and "Level -" and "Level +" over the open levels with their bands and stars, with Play level
    /// (feature 545; Buttons, never a segmented picker or a stepper).
    @ViewBuilder private var progressRows: some View {
        Text(mirror.modeLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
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
        StarlightSurveyorsMirror.modeName(mirror.mode) == name ? "selected" : "not selected"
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
            send("mode.daily", StarlightSurveyorsPresenter.dateValues(StarlightSurveyorsPresenter.today()))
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

    /// One row of Turn − and + per turnable gimbal.
    @ViewBuilder private var turnRows: some View {
        ForEach(mirror.turnableAxes, id: \.self) { (axis: Int) in
            turnRow(axis)
        }
    }

    /// Turn gimbal `axis` one 5° step down or up (the buttons stay for interface tests and switch users), and the
    /// gimbal's adjustable element (feature 546: label "Gimbal x", value the angle, "−15°"; increment and decrement
    /// send `gimbal.turn [axis, ±1]`).
    private func turnRow(_ axis: Int) -> some View {
        let name: String = StarlightSurveyorsMirror.axisName(axis)
        let lower: String = name.lowercased()
        let value: String = mirror.gimbalValue(axis)
        return VStack(alignment: .leading, spacing: 8) {
            row {
                Button("Turn \(name) -") { send("gimbal.turn", [Double(axis), -1]) }
                    .accessibilityLabel("Turn gimbal \(lower) one step down")
                    .accessibilityValue(value)
                    .accessibilityIdentifier(port.identifier("turn-\(lower)-minus"))
                Button("Turn \(name) +") { send("gimbal.turn", [Double(axis), 1]) }
                    .accessibilityLabel("Turn gimbal \(lower) one step up")
                    .accessibilityValue(value)
                    .accessibilityIdentifier(port.identifier("turn-\(lower)-plus"))
            }
            Text("Gimbal \(lower): " + value).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Gimbal \(lower)")
                .accessibilityValue(value)
                .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                    adjustGimbal(direction, axis: axis)
                }
                .accessibilityIdentifier(port.identifier("gimbal-\(lower)"))
        }
    }

    /// Zoom to the narrower or the wider neighbouring setting.
    /// Since feature 546 the Zoom buttons read the zoom value and the zoom's adjustable element ("Zoom", value "2.5×,
    /// setting 3 of 4"; increment `zoom.step [1]`, decrement `zoom.step [−1]`) follows them.
    @ViewBuilder private var zoomRow: some View {
        row {
            Button("Zoom -") { send("zoom.step", [-1]) }
                .accessibilityLabel("Zoom out to the previous listed setting")
                .accessibilityValue(mirror.zoomValue)
                .accessibilityIdentifier(port.identifier("zoom-minus"))
            Button("Zoom +") { send("zoom.step", [1]) }
                .accessibilityLabel("Zoom in to the next listed setting")
                .accessibilityValue(mirror.zoomValue)
                .accessibilityIdentifier(port.identifier("zoom-plus"))
        }
        Text("Zoom: " + mirror.zoomValue).font(.footnote).fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Zoom")
            .accessibilityValue(mirror.zoomValue)
            .accessibilityAdjustableAction { (direction: AccessibilityAdjustmentDirection) in
                adjustZoom(direction)
            }
            .accessibilityIdentifier(port.identifier("zoom"))
    }

    /// Lock the pose for the next checkpoint, or unlock the last lock.
    @ViewBuilder private var lockRow: some View {
        row {
            Button("Lock") { send("checkpoint.lock") }
                .accessibilityLabel("Lock the current pose for the next checkpoint")
                .accessibilityValue(mirror.lockValue)
                .accessibilityIdentifier(port.identifier("lock"))
            Button("Unlock") { send("checkpoint.unlock") }
                .accessibilityLabel("Remove the last checkpoint lock")
                .accessibilityValue(mirror.unlockValue)
                .accessibilityIdentifier(port.identifier("unlock"))
        }
    }

    /// Commit, undo, redo and next level.
    @ViewBuilder private var playRow: some View {
        row {
            Button("Commit") { send("alignment.commit") }
                .accessibilityLabel("Commit the locked checkpoints and end the level")
                .accessibilityValue(mirror.commitValue)
                .accessibilityIdentifier(port.identifier("commit"))
            Button("Undo") { send("play.undo") }
                .accessibilityLabel("Undo the last turn, zoom, lock, unlock or commit")
                .accessibilityValue(mirror.undoValue)
                .accessibilityIdentifier(port.identifier("undo"))
            Button("Redo") { send("play.redo") }
                .accessibilityLabel("Redo the turn, zoom, lock, unlock or commit")
                .accessibilityValue(mirror.redoValue)
                .accessibilityIdentifier(port.identifier("redo"))
            Button("Next level") { send("level.next") }
                .accessibilityLabel("Go to the next level")
                .accessibilityValue(mirror.nextLevelValue)
                .accessibilityIdentifier(port.identifier("next-level"))
        }
    }

    /// The inspected target's words, or "none" (the value of the Inspect buttons).
    private var inspectedValue: String { mirror.inspectedLabel ?? "none" }

    /// Inspect the next star, the next lens, a gimbal or a checkpoint, or clear the inspection (feature 544;
    /// presentation only), with the inspected target in words.
    @ViewBuilder private var inspectRows: some View {
        row {
            Button("Inspect: next star") { inspect(nextStar) }
                .accessibilityLabel("Inspect the next star")
                .accessibilityValue(inspectedValue)
                .accessibilityIdentifier(port.identifier("inspect-next-star"))
            Button("Inspect: next lens") { inspect(nextLens) }
                .accessibilityLabel("Inspect the next lens")
                .accessibilityValue(inspectedValue)
                .accessibilityIdentifier(port.identifier("inspect-next-lens"))
            Button("Inspect: checkpoint") { inspect(nextCheckpoint) }
                .accessibilityLabel("Inspect the next checkpoint")
                .accessibilityValue(inspectedValue)
                .accessibilityIdentifier(port.identifier("inspect-checkpoint"))
        }
        row {
            gimbalButton(.x)
            gimbalButton(.y)
            gimbalButton(.z)
            Button("Inspect: none") { inspect(nil) }
                .accessibilityLabel("Clear the inspection")
                .accessibilityValue(inspectedValue)
                .accessibilityIdentifier(port.identifier("inspect-none"))
        }
        if let words = mirror.inspectedLabel {
            Text("Inspected " + words).font(.footnote).fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Inspected")
                .accessibilityValue(words)
                .accessibilityIdentifier(port.identifier("inspect-detail"))
        }
    }

    /// "Inspect: gimbal x", "y" or "z": inspects the gimbal of `axis` (presentation only).
    private func gimbalButton(_ axis: StarlightSurveyorsAxis) -> some View {
        let name: String = StarlightSurveyorsMirror.axisName(axis.rawValue).lowercased()
        return Button("Inspect: gimbal \(name)") { inspect(StarlightSurveyorsInspection.gimbal(axis)) }
            .accessibilityLabel("Inspect gimbal \(name)")
            .accessibilityValue(inspectedValue)
            .accessibilityIdentifier(port.identifier("inspect-gimbal-\(name)"))
    }

    /// The target of "Inspect: next star" for the followed play's level.
    private var nextStar: StarlightSurveyorsInspection? {
        StarlightSurveyorsPresenter.nextStar(after: mirror.inspected, count: mirror.play?.level.stars.count ?? 0)
    }

    /// The target of "Inspect: next lens" for the followed play's level.
    private var nextLens: StarlightSurveyorsInspection? {
        StarlightSurveyorsPresenter.nextLens(after: mirror.inspected, count: mirror.play?.level.lenses.count ?? 0)
    }

    /// The target of "Inspect: checkpoint" for the followed play.
    private var nextCheckpoint: StarlightSurveyorsInspection? {
        StarlightSurveyorsPresenter.nextCheckpoint(after: mirror.inspected,
                                                   count: mirror.play?.level.checkpoints.count ?? 0,
                                                   locked: mirror.play?.locks.count ?? 0)
    }

    /// Return the camera to the authored view (feature 544; presentation only).
    @ViewBuilder private var viewRow: some View {
        Button("Reset view") { resetView() }
            .accessibilityLabel("Return the camera to the authored view")
            .accessibilityValue(mirror.orbited ? "orbited" : "authored")
            .accessibilityIdentifier(port.identifier("reset-view"))
    }

    /// Sends `control` through the presenter, which shows and logs a refusal in words (feature 544).
    private func send(_ control: String, _ values: [Double] = []) {
        sendAction(control, values)
    }
}
#endif
