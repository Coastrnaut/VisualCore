// ColorAlchemySpiresExperienceCore — feature R03-G05-08 T-R03G0508-015 (agent F) (clarifications 1 … 7; research
// D1, D6, D7; data-model.md §ColorAlchemySpiresExperienceCore; contract
// specs/r03-g05-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The adapter of the Color Alchemy
// Spires kernel to the shared experience contract. All of its game state and rules are the shared
// `PuzzleSession<ColorAlchemySpiresGame>`, and every contract member (preparation, actions, reset, outcome, digest,
// snapshot, restore, migrations and the read-only views) is a default of the shared `PuzzleExperienceCore`
// (VisualCore, research D1 L1); this core adds only its constants, its two spire controls, their play actions, the
// two catalog failure texts and the quality tier. It never draws and reads no clock; the game is turn-based.
//
// Preparation: the bundled catalog (once per process, `SpireCatalogCache`), level cas-001 at its start stacks, a
// fresh `SpireProgress`, a new hint ladder, not aided, the standard settings, no kept solutions. Every seed prepares
// the same state; reset returns to it and keeps the quality tier.
//
// Actions (13 controls, the list of research D6; the engine refuses an undeclared control, a wrong value count, a
// non-finite or out-of-range value before the core sees it):
//   spire.place [0…35, 0…5]   place a disc of tray kind k on cell c (the level format's maxima: a 6 × 6 board, 6
//                             kinds; the play refuses cells and kinds its level lacks);
//   spire.lift [0…35]         lift the top disc of cell c back to the tray;
//   then the shared tail `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`: play.undo, play.redo,
//   play.restart, play.commit, level.open [1…100], hint.next, watch.start [1…100], watch.step, watch.stop,
//   settings.tutorial [0…1], settings.clues [0…2].
// The play's refusals are `r03-g05.<SpireRejectReason raw value>` (for example `r03-g05.fixedSpire`,
// `r03-g05.trayEmpty`); the session's are `r03-g05.locked`, `r03-g05.not-whole`, `r03-g05.watching`,
// `r03-g05.no-solution` and `r03-g05.watch-end`. A refused action changes nothing.
//
// Digest "r03-g05.color-alchemy-spires.v2" (research D7): the level id, the play fingerprint, the aided flag, the
// progress digest and the kept solutions; never the settings, the ladder level, watching, the trace, the dropped count
// or the quality tier. Snapshot: `ColorAlchemySpiresSave` (payload schema 2). Integers only.
import ColorAlchemySpiresCore
import Foundation
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// Color Alchemy Spires' experience core: play, hints, progress, kept solutions, watching and settings over the
/// bundled catalog, all through the shared `PuzzleExperienceCore` defaults (see the file header for the actions, the
/// digest and the snapshot).
///
/// Cost: O(cells · heights + kinds) per action except a commit (one judgement), a solving commit (plus one replay of
/// at most 64 actions) and a level lookup (O(levels)). Deterministic.
public struct ColorAlchemySpiresExperienceCore: PuzzleExperienceCore {
    /// The shared puzzle game the session plays.
    public typealias Game = ColorAlchemySpiresGame

    /// The digest domain: "r03-g05.color-alchemy-spires.v2".
    public static let digestDomain: String = "r03-g05.color-alchemy-spires.v2"
    /// The payload schema of the snapshot: ``ColorAlchemySpiresSave``'s schema (2).
    public static let schemaVersion: Int = ColorAlchemySpiresSave.schema
    /// The catalog numbers a level control accepts: 1 … 100.
    public static let levelNumbers: ClosedRange<Int> = 1...100
    /// The cells a spire control accepts: 0 … 35 (the level format's largest board is 6 × 6).
    public static let cellRange: ClosedRange<Int> = 0...35
    /// The tray kinds `spire.place` accepts: 0 … 5 (the level format's most disc kinds is 6).
    public static let kindRange: ClosedRange<Int> = 0...5
    /// The control ids, in declaration order (research D6).
    public static let actionIDs: [String] = ["spire.place", "spire.lift", "play.undo", "play.redo", "play.restart",
                                             "play.commit", "level.open", "hint.next", "watch.start", "watch.step",
                                             "watch.stop", "settings.tutorial", "settings.clues"]
    /// The game's name in the catalog failure texts: "Color Alchemy Spires".
    public static let displayName: String = "Color Alchemy Spires"
    /// The level every preparation and reset opens: "cas-001".
    public static let firstLevelID: String = "cas-001"

    /// The game state and its rules: the shared session over ``ColorAlchemySpiresGame``.
    public var session: PuzzleSession<ColorAlchemySpiresGame>
    /// The quality tier, 0 … 3 (0 is the richest look); set by the shell through `setQualityTier(_:)`. Presentation
    /// only: not digested, not saved, kept by `reset()`.
    public private(set) var qualityTier: Int = 0

    /// A core over `session` at quality tier 0. Cost: O(1).
    public init(session: PuzzleSession<ColorAlchemySpiresGame>) {
        self.session = session
    }

    /// `range` as the declared value range of a control. Cost: O(1).
    private static func declared(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }

    /// The two spire controls, before the shared tail (research D6): `spire.place [cell 0…35, kind 0…5]` and
    /// `spire.lift [cell 0…35]`. Cost: O(1).
    public static var gameControls: [ExperienceControl] {
        [ExperienceControl(id: "spire.place", ranges: [declared(cellRange), declared(kindRange)]),
         ExperienceControl(id: "spire.lift", ranges: [declared(cellRange)])]
    }

    /// The play action of a spire or play control at `tick`, or nil for another control: `spire.place [c, k]` →
    /// `place(cell: c, kind: k)`, `spire.lift [c]` → `lift(cell: c)`, and the play's undo, redo, restart and commit.
    /// `values` has the control's declared count (the session checks it first). Cost: O(1).
    public static func playAction(_ control: String, _ values: [Int], tick: Int) -> ColorAlchemySpiresAction? {
        switch control {
        case "spire.place": .place(cell: values[0], kind: values[1], tick: tick)
        case "spire.lift": .lift(cell: values[0], tick: tick)
        case "play.undo": .undo(tick: tick)
        case "play.redo": .redo(tick: tick)
        case "play.restart": .restart(tick: tick)
        case "play.commit": .commit(tick: tick)
        default: nil
        }
    }

    /// The quality tiers of the game: 4, one per look of the R03-G05-05 look table.
    public static var qualityTiers: Int { 4 }

    /// Takes a quality tier, clamped to 0 … `qualityTiers` − 1. Changes no game state and no digest. Cost: O(1).
    public mutating func setQualityTier(_ tier: Int) {
        qualityTier = min(max(tier, 0), Self.qualityTiers - 1)
    }
}
