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
        "inspect-none", "inspect-detail", "reset-view",
    ]

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                turnRows
                zoomRow
                lockRow
                playRow
                inspectRows
                viewRow
            }
            .padding()
        }
    }

    /// The level, actions, status, tutorial, failure, progress, pose, text line and refusal lines.
    @ViewBuilder private var header: some View {
        Text("Level \(mirror.levelNumber): \(mirror.actionsLeft) of \(mirror.budget) actions left")
            .font(.headline)
            .accessibilityIdentifier(port.identifier("actions"))
        Text(mirror.status).font(.subheadline)
            .accessibilityIdentifier(port.identifier("status"))
        if let tutorial = mirror.tutorialText {
            Text(tutorial).font(.footnote)
                .accessibilityIdentifier(port.identifier("tutorial"))
        }
        if let failure = mirror.failureText {
            Text(failure).font(.footnote)
                .accessibilityIdentifier(port.identifier("failure"))
        }
        Text(mirror.measureLabel).font(.footnote)
            .accessibilityIdentifier(port.identifier("progress"))
        Text("Pose: " + mirror.poseLabel).font(.footnote)
            .accessibilityIdentifier(port.identifier("pose"))
        Text(mirror.textLine).font(.footnote)
            .accessibilityLabel("Alignment")
            .accessibilityValue(mirror.textLine)
            .accessibilityIdentifier(port.identifier("text-line"))
        Text(mirror.targetLabel).font(.footnote)
        if let message = mirror.message {
            Text(message).font(.footnote)
                .accessibilityIdentifier(port.identifier("message"))
        }
        if let preview = mirror.previewLabel {
            Text(preview).font(.footnote)
                .accessibilityLabel("Preview")
                .accessibilityValue(preview)
                .accessibilityIdentifier(port.identifier("preview"))
        }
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
            Text("Inspected " + words).font(.footnote)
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
