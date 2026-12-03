// SceneInputBridge.swift — feature R03-G02-06 T-R03G0206-005 (agent B) (research D1; data-model.md, section "Shared
// (VisualCoreUI, iOS)"; contracts/interaction.md, section "VisualCoreUI (iOS)"). The UIKit helpers every dial game's
// input view shares, lifted from Harmonic Helix's input view so no game copies them (owner ruling 2026-12-03):
//
// - `ScenePointerIDs`: each live touch gets the smallest pointer id ≥ 1 not held by another live touch, stable for
//   the touch's life and freed on end or cancel.
// - `SceneKeyCommands`: one `UIKeyCommand` per row of a `SceneKeyBinding` table; the row's index is the command's
//   property list, so `index(of:)` maps a pressed key back to its row. Arrows are never mirrored for right-to-left
//   layouts; unmodified keys and Tab take priority over system behaviour, as in Helix.
// - `SceneAccessibility.grownFrame(_:minimum:)`: an accessibility frame grown about its centre to the HUD touch
//   target; `grownFrame(_:minimum:within:)` also shifts it inside the view, as Helix's `enlarged` did.
#if os(iOS)
import CoreGraphics
import Foundation
import UIKit
import VisualCoreExperience
import VisualCoreScenes

/// The pointer ids of the live touches of one view.
///
/// Range: ids are ≥ 1; with n live touches every id is ≤ n.
/// Cost: O(n) per new touch for n live touches; O(1) amortised otherwise.
/// Deterministic: the same sequence of `id(for:)` and `release(_:)` calls gives the same ids.
@MainActor
public struct ScenePointerIDs {
    /// Live touches and their pointer ids.
    private var ids: [ObjectIdentifier: Int] = [:]

    /// No live touches.
    ///
    /// Cost: O(1). Deterministic.
    public init() {}

    /// True when no touch holds an id.
    ///
    /// Range: true or false. Cost: O(1). Deterministic.
    public var isEmpty: Bool { ids.isEmpty }

    /// The number of live touches.
    ///
    /// Range: ≥ 0. Cost: O(1). Deterministic.
    public var count: Int { ids.count }

    /// The id of `touch`: the one it already holds, else the smallest id ≥ 1 not held by another live touch, kept
    /// until `release(_:)`.
    ///
    /// Range: ≥ 1. Cost: O(n) for a new touch, O(1) for a known one. Deterministic.
    public mutating func id(for touch: ObjectIdentifier) -> Int {
        if let known = ids[touch] { return known }
        let id: Int = Self.smallestFreeID(Set(ids.values))
        ids[touch] = id
        return id
    }

    /// The id `touch` holds, nil when it holds none (a touch never seen begin, or one already released).
    ///
    /// Range: nil or ≥ 1. Cost: O(1). Deterministic.
    public func existingID(for touch: ObjectIdentifier) -> Int? {
        ids[touch]
    }

    /// Frees the id of `touch` (on end or cancel); nothing happens for a touch that holds none.
    ///
    /// Cost: O(1). Deterministic.
    public mutating func release(_ touch: ObjectIdentifier) {
        ids[touch] = nil
    }

    /// Frees every id (the whole gesture was cancelled).
    ///
    /// Cost: O(n). Deterministic.
    public mutating func removeAll() {
        ids.removeAll()
    }

    /// The smallest id ≥ 1 not in `used`.
    ///
    /// Range: 1 … |used| + 1. Cost: O(|used|). Deterministic.
    public static func smallestFreeID(_ used: Set<Int>) -> Int {
        var id: Int = 1
        while used.contains(id) { id += 1 }
        return id
    }
}

/// Builds UIKit key commands from a `SceneKeyBinding` table and maps a pressed key back to its row.
///
/// Cost: O(r) for r rows. Deterministic: the same table gives commands with the same inputs, modifier flags, titles
/// and property lists, in table order.
@MainActor
public enum SceneKeyCommands {
    /// One key command per row of `table`, in table order.
    ///
    /// - The input and modifier flags are the row's (`modifierFlags(_:)`); the title is `title(row.command)`.
    /// - The property list is the row's index (an `NSNumber`), read back by `index(of:)`.
    /// - `allowsAutomaticMirroring` is false, so arrows keep their direction in right-to-left layouts.
    /// - `wantsPriorityOverSystemBehavior` is true for a row without modifiers and for Tab (with or without Shift),
    ///   so arrows, Return, Escape, Space and Tab reach the game; ⌘ shortcuts keep the system's behaviour.
    ///
    /// Range: `table.count` commands. Cost: O(r). Must run on the main actor.
    public static func make<C>(table: [SceneKeyBinding<C>], action: Selector,
                               title: (C) -> String) -> [UIKeyCommand] {
        var result: [UIKeyCommand] = []
        result.reserveCapacity(table.count)
        for (row, binding) in table.enumerated() {
            let key: UIKeyCommand = UIKeyCommand(title: title(binding.command), action: action,
                                                 input: binding.input,
                                                 modifierFlags: modifierFlags(binding.modifiers),
                                                 propertyList: NSNumber(value: row))
            key.wantsPriorityOverSystemBehavior = binding.modifiers.isEmpty || binding.input == "\t"
            key.allowsAutomaticMirroring = false
            result.append(key)
        }
        return result
    }

    /// The table row of a key command made by `make(table:action:title:)`, nil for a command whose property list
    /// is not a non-negative integer.
    ///
    /// Range: nil or ≥ 0 (the caller checks it against its table). Cost: O(1). Deterministic.
    public static func index(of key: UIKeyCommand) -> Int? {
        guard let number = key.propertyList as? NSNumber else { return nil }
        let row: Int = number.intValue
        guard row >= 0, NSNumber(value: row) == number else { return nil }
        return row
    }

    /// The command of the row of `key` in `table`, nil when `index(of:)` is nil or outside the table.
    ///
    /// Range: nil or one of the table's commands. Cost: O(1). Deterministic.
    public static func command<C>(of key: UIKeyCommand, in table: [SceneKeyBinding<C>]) -> C? {
        guard let row = index(of: key), row < table.count else { return nil }
        return table[row].command
    }

    /// The UIKit modifier flags of `modifiers`: shift → `.shift`, command → `.command`.
    ///
    /// Range: a subset of [.shift, .command]. Cost: O(1). Deterministic.
    public static func modifierFlags(_ modifiers: SceneKeyModifiers) -> UIKeyModifierFlags {
        var flags: UIKeyModifierFlags = []
        if modifiers.contains(.shift) { flags.insert(.shift) }
        if modifiers.contains(.command) { flags.insert(.command) }
        return flags
    }
}

extension SceneAccessibility {
    /// `frame` grown about its centre to at least `minimum` × `minimum` points; a side already at least `minimum`
    /// keeps its length.
    ///
    /// - A frame with both sides ≥ `minimum` is returned unchanged.
    /// - A frame or minimum that is not finite (including `CGRect.null` and `.infinite`), or a minimum ≤ 0, returns
    ///   `frame` unchanged.
    /// - A frame with a negative width or height is standardised first.
    ///
    /// Range: width and height ≥ `minimum` for finite input. Cost: O(1). Deterministic.
    public static func grownFrame(_ frame: CGRect, minimum: CGFloat) -> CGRect {
        guard let grown = grownSize(frame, minimum: minimum) else { return frame }
        let rect: CGRect = frame.standardized
        return CGRect(x: rect.midX - grown.width / 2, y: rect.midY - grown.height / 2,
                      width: grown.width, height: grown.height)
    }

    /// `grownFrame(_:minimum:)`, then shifted on each axis to lie inside `bounds` (origin 0, 0) where it fits; an
    /// axis on which the grown frame is longer than `bounds` keeps the centred position. A frame that needs no
    /// growth, or non-finite input, is returned unchanged. This is Harmonic Helix's placement of grown dial frames.
    ///
    /// Range: inside `bounds` on every axis where it fits. Cost: O(1). Deterministic.
    public static func grownFrame(_ frame: CGRect, minimum: CGFloat, within bounds: CGSize) -> CGRect {
        guard let grown = grownSize(frame, minimum: minimum) else { return frame }
        let rect: CGRect = frame.standardized
        func place(_ centre: CGFloat, _ length: CGFloat, _ limit: CGFloat) -> CGFloat {
            let start: CGFloat = centre - length / 2
            guard limit.isFinite, limit >= length else { return start }
            return min(max(start, 0), limit - length)
        }
        return CGRect(x: place(rect.midX, grown.width, bounds.width),
                      y: place(rect.midY, grown.height, bounds.height),
                      width: grown.width, height: grown.height)
    }

    /// The grown size of `frame`, nil when nothing is to change (already large enough, or non-finite input).
    private static func grownSize(_ frame: CGRect, minimum: CGFloat) -> CGSize? {
        guard minimum.isFinite, minimum > 0, frame.origin.x.isFinite, frame.origin.y.isFinite,
              frame.size.width.isFinite, frame.size.height.isFinite else { return nil }
        let rect: CGRect = frame.standardized
        guard rect.width < minimum || rect.height < minimum else { return nil }
        return CGSize(width: max(rect.width, minimum), height: max(rect.height, minimum))
    }
}

/// The text size of a scene's controls (R03-G02-06 research D1, lifted from Harmonic Helix's input view so every game
/// sizes its accessibility frames and HUD buttons from one table).
public enum SceneTextSize {
    /// The `HUDScale` text-size step of `category`: −3 (extra small) … 0 (large, the default) … 8 (largest
    /// accessibility size); 0 for an unspecified or unknown category.
    ///
    /// Range: any category. Cost: O(1). Deterministic.
    public static func step(_ category: UIContentSizeCategory) -> Int {
        switch category {
        case .extraSmall: return -3
        case .small: return -2
        case .medium: return -1
        case .large: return 0
        case .extraLarge: return 1
        case .extraExtraLarge: return 2
        case .extraExtraExtraLarge: return 3
        case .accessibilityMedium: return 4
        case .accessibilityLarge: return 5
        case .accessibilityExtraLarge: return 6
        case .accessibilityExtraExtraLarge: return 7
        case .accessibilityExtraExtraExtraLarge: return 8
        default: return 0
        }
    }

    /// The minimum touch target in points for `category`: `HUDScale.touchTarget(step:)` of its step, or
    /// `HUDScale.minimumTarget` when the step is refused.
    ///
    /// Range: any category. Cost: O(1). Deterministic.
    public static func minimumTarget(for category: UIContentSizeCategory) -> Double {
        (try? HUDScale.touchTarget(step: step(category))) ?? HUDScale.minimumTarget
    }
}
#endif
