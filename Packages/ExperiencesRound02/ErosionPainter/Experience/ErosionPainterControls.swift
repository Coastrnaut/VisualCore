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

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                cursorRow
                terrainRow
                rainRow
                epochRow
                playRow
            }
            .padding()
        }
    }

    /// The level, actions, status, tutorial, failure, progress, ledger and refusal lines.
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
        Text(mirror.ledgerLabel).font(.footnote)
            .accessibilityIdentifier(port.identifier("ledger"))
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

    /// Sends `control` and shows a refusal in words.
    private func send(_ control: String, _ values: [Double] = []) {
        let result = port.send(control, values)
        mirror.message = result.isAccepted
            ? nil : "That change was refused: \(ErosionPainterMirror.refusalText(code: result.code))."
    }
}
#endif
