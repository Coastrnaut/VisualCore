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

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                turnRows
                zoomRow
                lockRow
                playRow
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

    /// Sends `control` and shows a refusal in words.
    private func send(_ control: String, _ values: [Double] = []) {
        let result = port.send(control, values)
        mirror.message = result.isAccepted
            ? nil : "That change was refused: \(StarlightSurveyorsMirror.refusalText(code: result.code))."
    }
}
#endif
