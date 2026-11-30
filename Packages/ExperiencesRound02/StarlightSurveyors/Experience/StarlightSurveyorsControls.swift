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
    /// built: the interface tests find the controls by these names (the Turn rows only for turnable gimbals).
    static let identifierNames: [String] = [
        "actions", "status", "tutorial", "failure", "progress", "pose", "text-line", "message", "preview",
        "turn-x-minus", "turn-x-plus", "turn-y-minus", "turn-y-plus", "turn-z-minus", "turn-z-plus", "zoom-minus",
        "zoom-plus", "lock", "unlock", "commit", "undo", "redo", "next-level", "inspect-next-star",
        "inspect-next-lens", "inspect-gimbal-x", "inspect-gimbal-y", "inspect-gimbal-z", "inspect-checkpoint",
        "inspect-none", "inspect-detail", "reset-view", "dismiss-tutorial", "hint", "hint-text", "band", "goal",
        "stars", "mode", "campaign", "daily", "practice", "level-minus", "level-picked", "level-plus", "play-level",
    ]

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
            }
            .padding()
        }
    }

    /// The level, actions, status, failure (while no explanation replaces it; feature 545), progress, pose, text
    /// line, level, refusal and preview lines. The tutorial moved to ``teaching`` (feature 545).
    @ViewBuilder private var header: some View {
        Text("Level \(mirror.levelNumber): \(mirror.actionsLeft) of \(mirror.budget) actions left")
            .font(.headline)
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
        Text(mirror.targetLabel).font(.footnote).fixedSize(horizontal: false, vertical: true)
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
        HStack(spacing: 12) {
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

    /// Turn gimbal `axis` one 5° step down or up.
    private func turnRow(_ axis: Int) -> some View {
        let name: String = StarlightSurveyorsMirror.axisName(axis)
        let lower: String = name.lowercased()
        let value: String = "\(5 * mirror.angle(axis)) degrees"
        return HStack(spacing: 16) {
            Button("Turn \(name) -") { send("gimbal.turn", [Double(axis), -1]) }
                .accessibilityLabel("Turn gimbal \(lower) one step down")
                .accessibilityValue(value)
                .accessibilityIdentifier(port.identifier("turn-\(lower)-minus"))
            Button("Turn \(name) +") { send("gimbal.turn", [Double(axis), 1]) }
                .accessibilityLabel("Turn gimbal \(lower) one step up")
                .accessibilityValue(value)
                .accessibilityIdentifier(port.identifier("turn-\(lower)-plus"))
        }
    }

    /// Zoom to the narrower or the wider neighbouring setting.
    @ViewBuilder private var zoomRow: some View {
        HStack(spacing: 16) {
            Button("Zoom -") { send("zoom.step", [-1]) }
                .accessibilityLabel("Zoom out to the previous listed setting")
                .accessibilityValue(mirror.poseLabel)
                .accessibilityIdentifier(port.identifier("zoom-minus"))
            Button("Zoom +") { send("zoom.step", [1]) }
                .accessibilityLabel("Zoom in to the next listed setting")
                .accessibilityValue(mirror.poseLabel)
                .accessibilityIdentifier(port.identifier("zoom-plus"))
        }
    }

    /// Lock the pose for the next checkpoint, or unlock the last lock.
    @ViewBuilder private var lockRow: some View {
        HStack(spacing: 16) {
            Button("Lock") { send("checkpoint.lock") }
                .accessibilityLabel("Lock the current pose for the next checkpoint")
                .accessibilityValue(mirror.lockLabel)
                .accessibilityIdentifier(port.identifier("lock"))
            Button("Unlock") { send("checkpoint.unlock") }
                .accessibilityLabel("Remove the last checkpoint lock")
                .accessibilityValue(mirror.lockLabel)
                .accessibilityIdentifier(port.identifier("unlock"))
        }
    }

    /// Commit, undo, redo and next level.
    @ViewBuilder private var playRow: some View {
        HStack(spacing: 16) {
            Button("Commit") { send("alignment.commit") }
                .accessibilityLabel("Commit the locked checkpoints and end the level")
                .accessibilityValue(mirror.measureLabel)
                .accessibilityIdentifier(port.identifier("commit"))
            Button("Undo") { send("play.undo") }
                .accessibilityLabel("Undo the last turn, zoom, lock, unlock or commit")
                .accessibilityIdentifier(port.identifier("undo"))
            Button("Redo") { send("play.redo") }
                .accessibilityLabel("Redo the turn, zoom, lock, unlock or commit")
                .accessibilityIdentifier(port.identifier("redo"))
            Button("Next level") { send("level.next") }
                .accessibilityLabel("Go to the next level")
                .accessibilityIdentifier(port.identifier("next-level"))
        }
    }

    /// The inspected target's words, or "none" (the value of the Inspect buttons).
    private var inspectedValue: String { mirror.inspectedLabel ?? "none" }

    /// Inspect the next star, the next lens, a gimbal or a checkpoint, or clear the inspection (feature 544;
    /// presentation only), with the inspected target in words.
    @ViewBuilder private var inspectRows: some View {
        HStack(spacing: 16) {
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
        HStack(spacing: 16) {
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
