// SnapshotHistory — feature R03-G06-01 T-R03G0601-027 (convergence round 3; plan: maximal reuse). The undo and redo
// bookkeeping of the puzzle plays, which keep value snapshots in two unbounded lists: recording an accepted action
// pushes the snapshot before it and clears redo; undo and redo exchange the current snapshot between the lists, so an
// undone restart returns and undo from an ended level works. Gradient Locksmith's play forwards here.

/// An unbounded undo and redo history of value snapshots.
///
/// Deterministic; every operation is O(1) amortized except ``record(_:)``, which is O(redo count) for clearing redo.
public struct SnapshotHistory<Snapshot: Sendable & Equatable>: Sendable, Equatable {
    /// Snapshots before the recorded actions and the redos, most recent last.
    public private(set) var undoList: [Snapshot] = []
    /// Snapshots the undos left, most recent last.
    public private(set) var redoList: [Snapshot] = []

    /// An empty history.
    public init() {}

    /// Whether ``undo(from:)`` has a snapshot to return.
    public var canUndo: Bool { !undoList.isEmpty }

    /// Whether ``redo(from:)`` has a snapshot to return.
    public var canRedo: Bool { !redoList.isEmpty }

    /// Records an accepted action: pushes `current` (the snapshot before it) to undo and clears redo.
    public mutating func record(_ current: Snapshot) {
        undoList.append(current)
        redoList.removeAll()
    }

    /// The most recent undo snapshot, with `current` pushed to redo; nil (and no change) when undo is empty.
    public mutating func undo(from current: Snapshot) -> Snapshot? {
        guard let previous = undoList.popLast() else { return nil }
        redoList.append(current)
        return previous
    }

    /// The most recent redo snapshot, with `current` pushed to undo; nil (and no change) when redo is empty.
    public mutating func redo(from current: Snapshot) -> Snapshot? {
        guard let next = redoList.popLast() else { return nil }
        undoList.append(current)
        return next
    }
}
