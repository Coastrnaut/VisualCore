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

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                cursorRow
                planeRow
                planRow
                playRow
            }
            .padding()
        }
    }

    /// The level, actions, status, tutorial, failure, progress, plane, plan and refusal lines.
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
        Text("Plan: " + mirror.planLabel).font(.footnote)
            .accessibilityIdentifier(port.identifier("plan"))
        Text(mirror.targetLabel).font(.footnote)
        if let message = mirror.message {
            Text(message).font(.footnote)
                .accessibilityIdentifier(port.identifier("message"))
        }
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

    /// Sends `control` and shows a refusal in words.
    private func send(_ control: String, _ values: [Double] = []) {
        let result = port.send(control, values)
        mirror.message = result.isAccepted
            ? nil : "That change was refused: \(CrystalQuarryMirror.refusalText(code: result.code))."
    }
}
#endif
