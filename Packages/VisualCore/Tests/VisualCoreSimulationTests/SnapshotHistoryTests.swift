// Tests for SnapshotHistory — feature R03-G06-01 T-R03G0601-027.
import XCTest
import VisualCoreSimulation

final class SnapshotHistoryTests: XCTestCase {
    /// An empty history refuses undo and redo without change.
    func testEmptyHistoryRefuses() {
        var history: SnapshotHistory<Int> = SnapshotHistory()
        XCTAssertFalse(history.canUndo)
        XCTAssertFalse(history.canRedo)
        XCTAssertNil(history.undo(from: 5))
        XCTAssertNil(history.redo(from: 5))
        XCTAssertEqual(history, SnapshotHistory<Int>())
    }

    /// Record, undo and redo exchange snapshots in order.
    func testRecordUndoRedoExchange() {
        var history: SnapshotHistory<Int> = SnapshotHistory()
        history.record(0)  // 0 → 1
        history.record(1)  // 1 → 2
        XCTAssertEqual(history.undoList, [0, 1])
        XCTAssertEqual(history.undo(from: 2), 1)
        XCTAssertEqual(history.undo(from: 1), 0)
        XCTAssertEqual(history.redoList, [2, 1])
        XCTAssertFalse(history.canUndo)
        XCTAssertEqual(history.redo(from: 0), 1)
        XCTAssertEqual(history.redo(from: 1), 2)
        XCTAssertEqual(history.undoList, [0, 1])
        XCTAssertFalse(history.canRedo)
    }

    /// Recording after an undo clears redo.
    func testRecordClearsRedo() {
        var history: SnapshotHistory<Int> = SnapshotHistory()
        history.record(0)
        history.record(1)
        _ = history.undo(from: 2)
        XCTAssertTrue(history.canRedo)
        history.record(1)
        XCTAssertFalse(history.canRedo)
        XCTAssertEqual(history.undoList, [0, 1])
    }
}
