// PhasePrismInputMap — feature R03-G08-06 T-R03G0806-018, T-R03G0806-020, T-R03G0806-022 (agent D)
// (FR-R03G0806-004, 007 … 010; SC-R03G0806-004, 005; spec §Replay, invalid actions, UI and limits (refusal table,
// after-accepted texts); research D7, D8 (lifts M2, M3), D10; data-model.md §PrismKeyCommand, §Accessibility
// elements; contract specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §PhasePrismScene). The
// non-touch paths of the controller and its fixed English text table:
//   - `PrismKeyCommand`, the closed set of keyboard and accessibility commands (research D7), and its key table as
//     plain data (`SceneKeyBinding` rows; the iOS input view maps them to `UIKeyCommand`s): Tab / ⇧Tab the next or
//     previous chamber, P / ⇧P the next or previous source, B / ⇧B the next or previous ring, T / ⇧T the next or
//     previous cage (all wrapping, `SceneSelectionCycle`; from nothing of the kind selected the first or the last),
//     → / ← a step +1 / −1 of the selected dial, Escape clear, ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset
//     view (15 kinds, 16 rows);
//   - the command handling: a step goes through the same ``PhasePrismInteraction/commitAction(_:count:level:setting:
//     tick:)`` mapping as a sweep, so a keyboard or VoiceOver intent costs the moves of the same touch intent; a step
//     of a locked dial gives the cue and text of a blocked drag and sends nothing; with no dial selected it announces
//     "Select a chamber or a source first"; while the level is solved or impossible it announces the ended-level
//     text; undo, redo, restart and check always pass (the rules judge them); reset view uses the shared
//     `TwistControlGesture.resetView()` result (lift M2); the accessibility path maps the shared actions through
//     `SceneHistoryCommandMap.command(for:)` (lift M3);
//   - `controls(level:state:)`: one adjustable control per chamber (id i) and per source (100 + p) — locked dials too,
//     so an adjustment can answer — one static control per ring (1000 + r) and per cage (2000 + t), every one with the
//     custom actions Undo, Redo, Restart, Check; the shared "Reset view" is the scene container's (id −1);
//   - the readings of research D10 and FR-R03G0806-004: chambers, packets and traps from 1, layers by their own
//     index 1 … L, lanes 0 … lanes − 1 as the level numbers them; intensities as exact fractions "n of 4^k" with 4^k
//     written as an integer ("9 of 16"), full light "full"; packet colour words cyan, magenta, amber for packets 0, 1,
//     2 (never the only carrier: the packet number comes first); value groups joined by "; ";
//   - `accepted(_:state:)`, `rejected(_:action:state:)`, `refusalText`, `commitText` and `endedText`: the spec's
//     refusal table and after-accepted texts on the shared `SceneAnnouncements` (`staleTick`: no text), with the
//     game's one extra text "No setting solves this crystal" for an impossible level.
// Pure and deterministic: no clock, no randomness, no UIKit.
import PhasePrismCore
import VisualCoreMath
import VisualCoreScenes

/// The keyboard and accessibility commands of Phase Prism (research D7, data-model.md §PrismKeyCommand).
///
/// Range: fifteen kinds; `step(direction:)` carries +1 or −1 from the table (any other direction sends nothing).
/// Cost: O(1). Deterministic.
public enum PrismKeyCommand: Sendable, Equatable, Hashable {
    /// Select the next chamber in index order (Tab), wrapping; from no chamber selected, chamber 1.
    case nextChamber
    /// Select the previous chamber (Shift-Tab), wrapping; from no chamber selected, the last chamber.
    case previousChamber
    /// Select the next source in packet order (P), wrapping; from no source selected, packet 1's.
    case nextSource
    /// Select the previous source (Shift-P), wrapping; from no source selected, the last packet's.
    case previousSource
    /// Select the next target ring (B), packet then bead order, wrapping; from no ring selected, the first ring.
    case nextRing
    /// Select the previous target ring (Shift-B), wrapping; from no ring selected, the last ring.
    case previousRing
    /// Select the next trap cage in level order (T), wrapping; from no cage selected, the first cage.
    case nextCage
    /// Select the previous trap cage (Shift-T), wrapping; from no cage selected, the last cage.
    case previousCage
    /// Step the selected dial by `direction` (→ +1, ← −1; the accessibility increment and decrement of a dial).
    case step(direction: Int)
    /// Clear the selection and any pending step (Escape).
    case clearSelection
    /// Send `.undo` (⌘Z, the "Undo" action).
    case undo
    /// Send `.redo` (⇧⌘Z, the "Redo" action).
    case redo
    /// Send `.restart` (⌘R, the "Restart" action).
    case restart
    /// Send `.commit` (Space, the "Check" action).
    case check
    /// Reset the camera to the authored view (0, the shared "Reset view" action).
    case resetView
}

/// The key table, the accessibility controls and the fixed texts of Phase Prism (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform.
public enum PhasePrismInputMap {
    /// The text of a step with no dial selected (FR-R03G0806-007): "Select a chamber or a source first".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let selectDialFirst: String = "Select a chamber or a source first"
    /// The ended-level and commit text of an impossible level: "No setting solves this crystal".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let impossibleText: String = "No setting solves this crystal"
    /// The colour words of packets 0, 1 and 2: cyan, magenta, amber (the R03-G08-05 table).
    ///
    /// Range: fixed, three entries. Cost: O(1). Deterministic.
    public static let packetColours: [String] = ["cyan", "magenta", "amber"]
    /// The words of pointer directions 0 … 3: up, right, down, left (`PhasePrismSceneCompiler.pointerDirection`); the
    /// Core list `PrismGuideFeedback.pointerWords` the hints use too (R03-G08-07).
    static let pointerWords: [String] = PrismGuideFeedback.pointerWords
    /// The quarter turns of a phase dial: 4.
    static let phasePlaces: Int = 4
    /// The em dash of the commit texts, U+2014.
    static let dash: String = "\u{2014}"

    /// The five history commands of the shared kit: undo, redo, restart, check and reset view; their key rows ⌘Z,
    /// ⇧⌘Z, ⌘R, Space and 0 end ``bindings``; `command(for:)` maps the accessibility actions (lift M3) and
    /// `title(of:)` gives their key titles (lift M4).
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let history: SceneHistoryCommandMap<PrismKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The key table (research D7), 16 rows: Tab, ⇧Tab, P, ⇧P, B, ⇧B, T, ⇧T, →, ←, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0.
    /// Inputs are "\t", "p", "b", "t", `SceneKeyInput.rightArrow`, `.leftArrow`, `.escape`, "z", "r", " " and "0".
    ///
    /// Range: 16 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<PrismKeyCommand>] = {
        let rows: [SceneKeyBinding<PrismKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextChamber),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousChamber),
            SceneKeyBinding(input: "p", modifiers: [], command: .nextSource),
            SceneKeyBinding(input: "p", modifiers: [.shift], command: .previousSource),
            SceneKeyBinding(input: "b", modifiers: [], command: .nextRing),
            SceneKeyBinding(input: "b", modifiers: [.shift], command: .previousRing),
            SceneKeyBinding(input: "t", modifiers: [], command: .nextCage),
            SceneKeyBinding(input: "t", modifiers: [.shift], command: .previousCage),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .step(direction: 1)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .step(direction: -1)),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)`).
    ///
    /// Range: any input. Cost: O(table rows) = O(16). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> PrismKeyCommand? {
        SceneKeyBinding<PrismKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    // MARK: - Accessibility controls

    /// The accessibility controls (FR-R03G0806-008), in this order:
    ///   - per chamber i: id i, label ``chamberLabel(_:)``, value ``chamberValue(_:level:setting:)``, kind
    ///     `.adjustable` (a fixed chamber too: an adjustment answers with its cue and text);
    ///   - per packet p: id 100 + p, label ``sourceLabel(_:)``, value ``sourceValue(_:level:setting:)``,
    ///     `.adjustable` (a one-harmonic packet too);
    ///   - per target ring r (packet, then bead order): id 1000 + r, label ``ringLabel(_:level:)``, value
    ///     ``ringValue(_:level:setting:)``, `.staticElement`, hint ``ringHint(_:level:setting:)`` (R03-G08-07);
    ///   - per trap t: id 2000 + t, label ``cageLabel(_:level:)``, value ``cageValue(_:level:setting:)``,
    ///     `.staticElement`.
    /// Every control has the actions "Undo", "Redo", "Restart", "Check". The values are those of the state's setting;
    /// a state of another level gives the level's start setting. The shared "Reset view" is the scene container's own
    /// element (id −1), not listed here.
    ///
    /// Range: at most 24 + 3 + 24 + 12 controls. Cost: one readout per packet plus O(chambers + rings + traps).
    /// Deterministic.
    public static func controls(level: PhasePrismLevel, state: PrismPlayState) -> [ObjectControl] {
        let shown: PrismSetting = setting(level: level, state: state)
        let lights: [OpticsReadout] = readouts(level, setting: shown)
        let shared: [String] = SceneHistoryCommand.actionNames
        var list: [ObjectControl] = []
        for chamber in level.chambers.indices {
            if let control = try? ObjectControl(id: chamber, label: chamberLabel(chamber),
                                                value: chamberValue(chamber, level: level, setting: shown),
                                                kind: .adjustable, actions: shared) {
                list.append(control)
            }
        }
        for packet in level.packets.indices {
            if let control = try? ObjectControl(id: PhasePrismPicking.sourceBase + packet, label: sourceLabel(packet),
                                                value: sourceValue(packet, level: level, setting: shown),
                                                kind: .adjustable, actions: shared) {
                list.append(control)
            }
        }
        for ring in 0..<PhasePrismPicking.ringCount(level) {
            if let control = try? ObjectControl(id: PhasePrismPicking.ringElementBase + ring,
                                                label: ringLabel(ring, level: level),
                                                value: ringValue(ring, level: level, readouts: lights),
                                                kind: .staticElement, actions: shared,
                                                hint: ringHint(ring, level: level, readouts: lights)) {
                list.append(control)
            }
        }
        for trap in level.traps.indices {
            if let control = try? ObjectControl(id: PhasePrismPicking.cageElementBase + trap,
                                                label: cageLabel(trap, level: level),
                                                value: cageValue(trap, level: level, readouts: lights),
                                                kind: .staticElement, actions: shared) {
                list.append(control)
            }
        }
        return list
    }

    // MARK: - Chambers

    /// The label of chamber `chamber`: "Chamber <chamber + 1>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func chamberLabel(_ chamber: Int) -> String {
        "Chamber \(chamber + 1)"
    }

    /// The value of chamber `chamber` at `setting` (research D10, FR-R03G0806-004), groups joined by "; ":
    ///   - its place: "layer <k>, lanes <a> and <a + 1>" (k 1 … L, a the lower lane 0 … lanes − 2);
    ///   - its kind: "fixed" or "adjustable";
    ///   - its arm: "arm <m>" (0 … 3);
    ///   - its dial: "pointer <up|right|down|left>, <d> of 4" (d the dial 0 … 3, quarter turns clockwise from up).
    /// A chamber outside the level or the setting gives "".
    ///
    /// Example: "layer 2, lanes 0 and 1; adjustable; arm 1; pointer right, 1 of 4".
    ///
    /// Range: any index and setting. Cost: O(1). Deterministic.
    public static func chamberValue(_ chamber: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        guard chamber >= 0, chamber < level.chambers.count, chamber < setting.phases.count else { return "" }
        let place: PrismChamber = level.chambers[chamber]
        let dial: Int = SteppedCommit.wrap(setting.phases[chamber], places: phasePlaces)
        return [
            "layer \(place.layer), lanes \(place.lane) and \(place.lane + 1)",
            place.adjustable ? "adjustable" : "fixed",
            "arm \(place.arm)",
            "pointer \(pointerWords[dial]), \(dial) of \(phasePlaces)",
        ].joined(separator: "; ")
    }

    /// The announced reading of chamber `chamber` (FR-R03G0806-004): ``chamberLabel(_:)``, ", ", then
    /// ``chamberValue(_:level:setting:)``; "" for an index outside the level.
    ///
    /// Example: "Chamber 3, layer 2, lanes 0 and 1; adjustable; arm 1; pointer right, 1 of 4".
    ///
    /// Range: any index and setting. Cost: O(1). Deterministic.
    public static func chamberReading(_ chamber: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        let value: String = chamberValue(chamber, level: level, setting: setting)
        return value.isEmpty ? "" : chamberLabel(chamber) + ", " + value
    }

    // MARK: - Sources

    /// The label of packet `packet`'s source: "Packet <packet + 1>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func sourceLabel(_ packet: Int) -> String {
        "Packet \(packet + 1)"
    }

    /// The value of packet `packet`'s source at `setting` (research D10, FR-R03G0806-004), groups joined by "; ":
    ///   - its colour and lane: "<cyan|magenta|amber>, lane <l>" (l the source lane 0 … lanes − 1);
    ///   - its harmonic: "harmonic <h>" (1 … 4);
    ///   - "<k> of <n>" (k the harmonic's 1-based place in the n allowed harmonics) when adjustable, else "fixed".
    /// A packet outside the level or the setting gives "".
    ///
    /// Example: "magenta, lane 2; harmonic 3; 2 of 3".
    ///
    /// Range: any index and setting. Cost: O(|allowed|). Deterministic.
    public static func sourceValue(_ packet: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        guard packet >= 0, packet < level.packets.count, packet < setting.harmonics.count else { return "" }
        let source: PrismPacket = level.packets[packet]
        let harmonic: Int = setting.harmonics[packet]
        let colour: String = colourWord(packet)
        let lane: String = colour.isEmpty ? "lane \(source.source)" : colour + ", lane \(source.source)"
        let place: String
        if source.isAdjustable {
            let index: Int = (source.allowed.firstIndex(of: harmonic) ?? 0) + 1
            place = "\(index) of \(source.allowed.count)"
        } else {
            place = "fixed"
        }
        return [lane, "harmonic \(harmonic)", place].joined(separator: "; ")
    }

    /// The announced reading of packet `packet`'s source (FR-R03G0806-004): ``sourceLabel(_:)``, " ", then
    /// ``sourceValue(_:level:setting:)``; "" for an index outside the level.
    ///
    /// Example: "Packet 2 magenta, lane 2; harmonic 3; 2 of 3".
    ///
    /// Range: any index and setting. Cost: O(|allowed|). Deterministic.
    public static func sourceReading(_ packet: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        let value: String = sourceValue(packet, level: level, setting: setting)
        return value.isEmpty ? "" : sourceLabel(packet) + " " + value
    }

    // MARK: - Rings, cages and beads

    /// The label of target ring `ring` (packet, then bead order): "Bead for packet <p + 1> at layer <k>, lane <l>";
    /// "Bead" for an index outside the level.
    ///
    /// Range: any index. Cost: O(packets). Deterministic.
    public static func ringLabel(_ ring: Int, level: PhasePrismLevel) -> String {
        guard let found = PhasePrismPicking.ringBead(ring, level: level) else { return "Bead" }
        return "Bead for packet \(found.packet + 1) at layer \(found.bead.layer), lane \(found.bead.lane)"
    }

    /// The value of target ring `ring` at `setting` (FR-R03G0806-004): "needs full, has <n of 4^k | full>, lit" (or
    /// "dim"), n the packet's readout numerator on the bead's facet; the state word is "lit" exactly when n = 4^k (the
    /// ring record's `full`). An index outside the level gives "".
    ///
    /// Example: "needs full, has 9 of 16, dim".
    ///
    /// Range: any index and setting. Cost: one readout. Deterministic.
    public static func ringValue(_ ring: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        guard let found = PhasePrismPicking.ringBead(ring, level: level), isBoardShape(level, setting) else {
            return ""
        }
        let readout: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: found.packet)
        return ringValue(found.bead, readout: readout)
    }

    /// The announced reading of target ring `ring`: ``ringLabel(_:level:)``, ": ", then
    /// ``ringValue(_:level:setting:)``; "" for an index outside the level.
    ///
    /// Example: "Bead for packet 1 at layer 2, lane 1: needs full, has full, lit".
    ///
    /// Range: any index and setting. Cost: one readout. Deterministic.
    public static func ringReading(_ ring: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        let value: String = ringValue(ring, level: level, setting: setting)
        return value.isEmpty ? "" : ringLabel(ring, level: level) + ": " + value
    }

    /// The shortfall of target ring `ring` at `setting` (FR-R03G0807-009, clarification 2): "short by m of 4^k" for a
    /// ring that is not full, m = 4^k − n with n the packet's readout numerator on the bead's facet and k its layer;
    /// "" for a full ring, an index outside the level or a setting of another shape.
    ///
    /// Example: "short by 8 of 16".
    ///
    /// Range: any index and setting. Cost: one readout. Deterministic.
    public static func ringShortfall(_ ring: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        guard let found = PhasePrismPicking.ringBead(ring, level: level), isBoardShape(level, setting) else {
            return ""
        }
        return ringShortfall(found.bead, readout: PhasePrismCrystal.readout(level, setting, packet: found.packet))
    }

    /// The VoiceOver hint of target ring `ring` at `setting` (FR-R03G0807-009, analyze amendment A1): "Short by m of
    /// 4^k." for a ring that is not full, nil otherwise. The ring element carries it as its `hint`; its value stays
    /// ``ringValue(_:level:setting:)`` and the tap reading ``ringReading(_:level:setting:)`` is unchanged.
    ///
    /// Example: "Short by 8 of 16.".
    ///
    /// Range: any index and setting. Cost: one readout. Deterministic.
    public static func ringHint(_ ring: Int, level: PhasePrismLevel, setting: PrismSetting) -> String? {
        hintSentence(ringShortfall(ring, level: level, setting: setting))
    }

    /// The label of trap `trap`: "Trap at layer <k>, lane <l>"; "Trap" for an index outside the level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func cageLabel(_ trap: Int, level: PhasePrismLevel) -> String {
        guard trap >= 0, trap < level.traps.count else { return "Trap" }
        return "Trap at layer \(level.traps[trap].layer), lane \(level.traps[trap].lane)"
    }

    /// The value of trap `trap` at `setting` (FR-R03G0806-004): "dark", or "lit by packet <p + 1>, <n of 4^k |
    /// full>" for the first packet in order whose readout numerator n on the trap's facet is above 0 (the cage
    /// record's `lit` and `packet`). An index outside the level gives "".
    ///
    /// Example: "lit by packet 2, 1 of 4".
    ///
    /// Range: any index and setting. Cost: one readout per packet. Deterministic.
    public static func cageValue(_ trap: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        guard trap >= 0, trap < level.traps.count, isBoardShape(level, setting) else { return "" }
        return cageValue(trap, level: level, readouts: readouts(level, setting: setting))
    }

    /// The announced reading of trap `trap`: ``cageLabel(_:level:)``, ": ", then ``cageValue(_:level:setting:)``;
    /// "" for an index outside the level.
    ///
    /// Example: "Trap at layer 3, lane 0: dark".
    ///
    /// Range: any index and setting. Cost: one readout per packet. Deterministic.
    public static func cageReading(_ trap: Int, level: PhasePrismLevel, setting: PrismSetting) -> String {
        let value: String = cageValue(trap, level: level, setting: setting)
        return value.isEmpty ? "" : cageLabel(trap, level: level) + ": " + value
    }

    /// The reading of a light bead (FR-R03G0806-004; read, never selected): "Packet <p + 1> <colour>, layer <k>,
    /// lane <l>: <n of 4^k | full>", n the packet's readout numerator on facet (k, l) at `setting`. A packet or facet
    /// outside the level gives "".
    ///
    /// Example: "Packet 3 amber, layer 2, lane 1: 9 of 16".
    ///
    /// Range: any input. Cost: one readout. Deterministic.
    public static func beadText(packet: Int, layer: Int, lane: Int, level: PhasePrismLevel,
                                setting: PrismSetting) -> String {
        guard PhasePrismPicking.isFacet(packet: packet, layer: layer, lane: lane, level: level),
              isBoardShape(level, setting) else { return "" }
        let readout: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: packet)
        let colour: String = colourWord(packet)
        let name: String = colour.isEmpty ? sourceLabel(packet) : sourceLabel(packet) + " " + colour
        return name + ", layer \(layer), lane \(lane): "
            + fraction(readout.numerator(layer: layer, lane: lane), over: readout.denominator(layer: layer))
    }

    // MARK: - Refusal, commit and ended texts

    /// The announcement of a refusal (the spec's fixed table), or nil for `staleTick` (a caller timing fault):
    ///   - levelEnded: ``endedText(_:)`` of `state`'s outcome;
    ///   - unknownControl, badDirection: the shared "not possible" text;
    ///   - fixedChamber: "Chamber <i + 1> is fixed"; harmonicLocked: "Packet <p + 1> has one harmonic" (i and p from
    ///     `action`; without a chamber or packet of the level, the shared "not possible" text);
    ///   - budgetExhausted: the shared no-moves text; nothingToUndo, nothingToRedo: the shared texts.
    ///
    /// Range: every reason. Cost: O(1). Deterministic.
    public static func refusalText(_ reason: PrismRejectReason, action: PhasePrismAction?, level: PhasePrismLevel,
                                   state: PrismPlayState) -> String? {
        switch reason {
        case .levelEnded:
            return endedText(state.outcome)
        case .staleTick:
            return nil
        case .unknownControl, .badDirection:
            return SceneAnnouncements.notPossible
        case .fixedChamber:
            guard case .phase(let chamber, _, _)? = action, chamber >= 0, chamber < level.chambers.count else {
                return SceneAnnouncements.notPossible
            }
            return chamberLabel(chamber) + " is fixed"
        case .harmonicLocked:
            guard case .harmonic(let packet, _, _)? = action, packet >= 0, packet < level.packets.count else {
                return SceneAnnouncements.notPossible
            }
            return sourceLabel(packet) + " has one harmonic"
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The announcement after an accepted commit (spec §After an accepted action): solved → the shared solved text;
    /// a failed commit with `beadDim` → "Not solved yet — packet <p + 1>'s bead at layer <k>, lane <l> has <n of
    /// 4^k>"; with `trapLit` → "Not solved yet — packet <p + 1> lights the trap at layer <k>, lane <l>" (the trap's
    /// facet from `level`); impossible (or a failed commit judged impossible) → "No setting solves this crystal";
    /// open → nil. A failed commit judged solved (which the rules never give) reads as solved; a trap outside the
    /// level reads "Not solved yet — packet <p + 1> lights a trap".
    ///
    /// Range: every outcome. Cost: O(1). Deterministic.
    public static func commitText(_ outcome: PrismOutcome, level: PhasePrismLevel) -> String? {
        switch outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.solved):
            return SceneAnnouncements.solved
        case .impossible, .failedCommit(.impossible):
            return impossibleText
        case .failedCommit(.beadDim(let packet, let layer, let lane, let numerator, let denominator)):
            return "Not solved yet " + dash + " packet \(packet + 1)'s bead at layer \(layer), lane \(lane) has "
                + fraction(numerator, over: denominator)
        case .failedCommit(.trapLit(let trap, let packet, _, _)):
            guard trap >= 0, trap < level.traps.count else {
                return "Not solved yet " + dash + " packet \(packet + 1) lights a trap"
            }
            return "Not solved yet " + dash + " packet \(packet + 1) lights the trap at layer "
                + "\(level.traps[trap].layer), lane \(level.traps[trap].lane)"
        }
    }

    /// The ended-level text: "No setting solves this crystal" for an impossible level; otherwise the shared
    /// `SceneAnnouncements.levelEnded(failed: false)` (Phase Prism has no failed ending: a spent budget leaves play
    /// open).
    ///
    /// Range: every outcome. Cost: O(1). Deterministic.
    public static func endedText(_ outcome: PrismOutcome) -> String {
        switch outcome {
        case .impossible: return impossibleText
        case .open, .failedCommit, .solved: return SceneAnnouncements.levelEnded(failed: false)
        }
    }

    // MARK: - Helpers

    /// An exact intensity: "full" when `numerator` equals `denominator`, else "<numerator> of <denominator>"
    /// (integers, no rounding). Cost: O(digits). Deterministic.
    static func fraction(_ numerator: Int, over denominator: Int) -> String {
        numerator == denominator ? "full" : "\(numerator) of \(denominator)"
    }

    /// The colour word of packet `packet` (``packetColours``), or "" outside 0 … 2. Cost: O(1).
    static func colourWord(_ packet: Int) -> String {
        packet >= 0 && packet < packetColours.count ? packetColours[packet] : ""
    }

    /// True when `setting` has one phase per chamber and one harmonic per packet, so a readout of it cannot trap.
    /// Cost: O(1).
    static func isBoardShape(_ level: PhasePrismLevel, _ setting: PrismSetting) -> Bool {
        setting.phases.count == level.chambers.count && setting.harmonics.count == level.packets.count
    }

    /// One readout per packet at `setting`, packet order (empty for a setting of another shape). Cost: one readout
    /// per packet.
    static func readouts(_ level: PhasePrismLevel, setting: PrismSetting) -> [OpticsReadout] {
        guard isBoardShape(level, setting) else { return [] }
        var out: [OpticsReadout] = []
        out.reserveCapacity(level.packets.count)
        for packet in level.packets.indices { out.append(PhasePrismCrystal.readout(level, setting, packet: packet)) }
        return out
    }

    /// ``ringValue(_:level:setting:)`` of `bead` from its packet's `readout`. Cost: O(1).
    static func ringValue(_ bead: PrismFacet, readout: OpticsReadout) -> String {
        let numerator: Int = readout.numerator(layer: bead.layer, lane: bead.lane)
        let denominator: Int = readout.denominator(layer: bead.layer)
        return "needs full, has " + fraction(numerator, over: denominator) + ", "
            + (numerator == denominator ? "lit" : "dim")
    }

    /// ``ringValue(_:level:setting:)`` from precomputed per-packet `readouts` (the controls read once). An index
    /// outside the level or the readouts gives "". Cost: O(packets).
    static func ringValue(_ ring: Int, level: PhasePrismLevel, readouts: [OpticsReadout]) -> String {
        guard let found = PhasePrismPicking.ringBead(ring, level: level), found.packet < readouts.count else {
            return ""
        }
        return ringValue(found.bead, readout: readouts[found.packet])
    }

    /// ``ringShortfall(_:level:setting:)`` of `bead` from its packet's `readout`: "short by m of 4^k" or "" when
    /// full. Cost: O(1).
    static func ringShortfall(_ bead: PrismFacet, readout: OpticsReadout) -> String {
        let numerator: Int = readout.numerator(layer: bead.layer, lane: bead.lane)
        let denominator: Int = readout.denominator(layer: bead.layer)
        return numerator >= denominator ? "" : "short by \(denominator - numerator) of \(denominator)"
    }

    /// The hint sentence of a `shortfall`: "Short by …." (capitalised, with a full stop), or nil for "". Cost: O(n).
    static func hintSentence(_ shortfall: String) -> String? {
        shortfall.isEmpty ? nil : "S" + shortfall.dropFirst() + "."
    }

    /// ``ringHint(_:level:setting:)`` from precomputed per-packet `readouts`; nil for an index outside the level or
    /// the readouts. Cost: O(1).
    static func ringHint(_ ring: Int, level: PhasePrismLevel, readouts: [OpticsReadout]) -> String? {
        guard let found = PhasePrismPicking.ringBead(ring, level: level), found.packet < readouts.count else {
            return nil
        }
        return hintSentence(ringShortfall(found.bead, readout: readouts[found.packet]))
    }

    /// ``cageValue(_:level:setting:)`` from precomputed per-packet `readouts`. An index outside the level gives "";
    /// readouts that do not cover every packet read as "dark" for the missing ones. Cost: O(packets).
    static func cageValue(_ trap: Int, level: PhasePrismLevel, readouts: [OpticsReadout]) -> String {
        guard trap >= 0, trap < level.traps.count else { return "" }
        let facet: PrismFacet = level.traps[trap]
        for (packet, readout) in readouts.enumerated() {
            let numerator: Int = readout.numerator(layer: facet.layer, lane: facet.lane)
            guard numerator > 0 else { continue }
            return "lit by packet \(packet + 1), " + fraction(numerator, over: readout.denominator(layer: facet.layer))
        }
        return "dark"
    }

    /// The state's setting when it belongs to `level` (fingerprint and `PhasePrismPuzzle.isBoard`), else the level's
    /// start setting. Cost: O(chambers + packets · |allowed|).
    static func setting(level: PhasePrismLevel, state: PrismPlayState) -> PrismSetting {
        guard state.levelFingerprint == level.fingerprint, PhasePrismPuzzle(level: level).isBoard(state.setting) else {
            return level.startSetting
        }
        return state.setting
    }
}

extension PhasePrismInteraction {
    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play state and the caller's tick for any action
    /// (FR-R03G0806-007; see ``PrismKeyCommand`` for each kind).
    ///
    /// A selection command selects (discarding a pending step on another dial) and announces the part's reading at
    /// the state's setting. `.step(direction: k)` steps the selected dial: with no dial selected it announces "Select
    /// a chamber or a source first"; on a locked dial it gives the cue and text of a blocked drag; with a state of
    /// another level it does nothing; while the level is solved or impossible it announces the ended-level text;
    /// otherwise it sends the one action of ``commitAction(_:count:level:setting:tick:)`` (nothing for a direction
    /// other than ±1). Undo, redo, restart and check clear the pending step and send their action. Reset view returns
    /// the orbit to the authored view of the framed aspect (camera changed when it had moved, lift M2).
    ///
    /// Every command first ends a sweep or press in progress (`TwistControlSession.endForCommand()`): its pending
    /// count is discarded and the finger's release sends nothing; a camera drag or pinch goes on.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(|allowed| + chambers + packets) plus a reading (one readout
    /// per packet involved). Deterministic.
    public mutating func command(_ command: PrismKeyCommand, state: PrismPlayState,
                                 tick: Int) -> PrismInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: a command ends the sweep; its release sends nothing
        lastState = state
        lastTick = tick
        let shown: PrismSetting = shownSetting(state)
        switch command {
        case .nextChamber, .previousChamber:
            var current: Int? = nil
            if case .dial(.chamber(let chamber)) = selection { current = chamber }
            guard let next = SceneSelectionCycle.next(count: level.chambers.count, current: current,
                                                      forward: command == .nextChamber) else { return output() }
            return read(.dial(.chamber(next)), setting: shown)
        case .nextSource, .previousSource:
            var current: Int? = nil
            if case .dial(.harmonic(let packet)) = selection { current = packet }
            guard let next = SceneSelectionCycle.next(count: level.packets.count, current: current,
                                                      forward: command == .nextSource) else { return output() }
            return read(.dial(.harmonic(packet: next)), setting: shown)
        case .nextRing, .previousRing:
            var current: Int? = nil
            if case .ring(let ring) = selection { current = ring }
            guard let next = SceneSelectionCycle.next(count: ringCount, current: current,
                                                      forward: command == .nextRing) else { return output() }
            return read(.ring(next), setting: shown)
        case .nextCage, .previousCage:
            var current: Int? = nil
            if case .cage(let trap) = selection { current = trap }
            guard let next = SceneSelectionCycle.next(count: level.traps.count, current: current,
                                                      forward: command == .nextCage) else { return output() }
            return read(.cage(next), setting: shown)
        case .step(let direction):
            guard case .dial(let variable) = selection, PhasePrismPicking.isDial(variable, level: level) else {
                return output(feedback: [.announce(PhasePrismInputMap.selectDialFirst)])
            }
            if PhasePrismPicking.isLocked(variable, level: level) {
                return output(feedback: blockedFeedback(variable))
            }
            guard consistent(state) else { return output() }
            if state.outcome.hasEnded {
                return output(feedback: [.announce(PhasePrismInputMap.endedText(state.outcome))])
            }
            pending = nil
            guard let action = Self.commitAction(variable, count: direction, level: level, setting: state.setting,
                                                 tick: tick) else { return output() }
            return output(actions: [action])
        case .clearSelection:
            choose(nil)
            pending = nil
            return output()
        case .undo:
            pending = nil
            return output(actions: [.undo(tick: tick)])
        case .redo:
            pending = nil
            return output(actions: [.redo(tick: tick)])
        case .restart:
            pending = nil
            return output(actions: [.restart(tick: tick)])
        case .check:
            pending = nil
            return output(actions: [.commit(tick: tick)])
        case .resetView:
            let moved: Bool = session.gesture.resetView()
            return output(cameraChanged: moved)
        }
    }

    // MARK: - Accessibility

    /// Performs an accessibility action on element `id` (chamber i, source 100 + p, ring 1000 + r, cage 2000 + t;
    /// data-model.md §Accessibility elements): a named action ("Undo", "Redo", "Restart", "Check") and the
    /// container's reset view go through ``command(_:state:tick:)`` by the shared
    /// `SceneHistoryCommandMap.command(for:)` (lift M3); activate on a dial, ring or cage selects it and announces its
    /// reading; increment and decrement on a dial element select that dial and go through ``command(_:state:tick:)``
    /// as `.step(direction: +1)` and `−1`, so a locked dial answers with its cue and text. Any other action or id
    /// changes nothing.
    ///
    /// The action first ends a sweep or press in progress, as every command does.
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: PrismPlayState,
                                       tick: Int) -> PrismInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: before anything is selected; again in `command`: no effect
        lastState = state
        lastTick = tick
        if let next = PhasePrismInputMap.history.command(for: action) {
            return command(next, state: state, tick: tick)
        }
        switch action {
        case .activate:
            if let variable = elementDial(id) { return read(.dial(variable), setting: shownSetting(state)) }
            let ring: Int = id - PhasePrismPicking.ringElementBase
            if ring >= 0, ring < ringCount { return read(.ring(ring), setting: shownSetting(state)) }
            let trap: Int = id - PhasePrismPicking.cageElementBase
            if trap >= 0, trap < level.traps.count { return read(.cage(trap), setting: shownSetting(state)) }
            return output()
        case .increment, .decrement:
            guard let variable = elementDial(id) else { return output() }
            if selection != .dial(variable) { choose(.dial(variable)) }
            return command(.step(direction: action == .increment ? 1 : -1), state: state, tick: tick)
        case .named, .resetView:
            return output()
        }
    }

    // MARK: - Accepted and refused actions

    /// The feedback after the rules accepted `action` (spec §After an accepted action), with `state` the play's new
    /// state: after a step, the stepped dial's reading (``PhasePrismInputMap/chamberReading(_:level:setting:)`` or
    /// ``PhasePrismInputMap/sourceReading(_:level:setting:)``); after undo, redo or restart, the selection's reading,
    /// or nothing with no selection; after a commit, ``PhasePrismInputMap/commitText(_:level:)`` of the new outcome.
    /// Readings use the state's setting (the level's start setting for a state of another level). Nothing changes.
    ///
    /// Range: any action and state. Cost: one reading (one readout per packet involved). Deterministic.
    public func accepted(_ action: PhasePrismAction, state: PrismPlayState) -> [PrismFeedback] {
        let shown: PrismSetting = shownSetting(state)
        switch action {
        case .phase(let chamber, _, _):
            guard let text = reading(.dial(.chamber(chamber)), setting: shown) else { return [] }
            return [.announce(text)]
        case .harmonic(let packet, _, _):
            guard let text = reading(.dial(.harmonic(packet: packet)), setting: shown) else { return [] }
            return [.announce(text)]
        case .undo, .redo, .restart:
            guard let selection, let text = reading(selection, setting: shown) else { return [] }
            return [.announce(text)]
        case .commit:
            guard let text = PhasePrismInputMap.commitText(state.outcome, level: level) else { return [] }
            return [.announce(text)]
        }
    }

    /// The feedback for an action the rules refused (FR-R03G0806-009): the refusal's own cue (as `PhasePrismPlay`
    /// gives it; `none` for staleTick, levelEnded and nothing to undo or redo), then the announcement when the reason
    /// has one (``PhasePrismInputMap/refusalText(_:action:level:state:)``; none for staleTick). Nothing is retried and
    /// nothing changes: the selection and the pending step stay.
    ///
    /// Range: any refusal, action and state. Cost: O(1). Deterministic.
    public func rejected(_ rejection: PrismRejection, action: PhasePrismAction,
                         state: PrismPlayState) -> [PrismFeedback] {
        var feedback: [PrismFeedback] = [.cue(rejection.cue)]
        if let text = PhasePrismInputMap.refusalText(rejection.reason, action: action, level: level, state: state) {
            feedback.append(.announce(text))
        }
        return feedback
    }

    // MARK: - Helpers

    /// Selects `part` (discarding a pending step on another dial) and announces its reading at `setting`.
    /// Cost: one reading. Deterministic.
    mutating func read(_ part: PrismSelection, setting: PrismSetting) -> PrismInteractionOutput {
        choose(part)
        guard let text = reading(part, setting: setting) else { return output() }
        return output(feedback: [.announce(text)])
    }

    /// The dial of accessibility element `id`: `.chamber(i)` for a chamber i of the level, `.harmonic(packet: p)` for
    /// 100 + p with p a packet of the level; nil otherwise. Cost: O(1). Deterministic.
    func elementDial(_ id: Int) -> PrismVariable? {
        if id >= 0, id < level.chambers.count { return .chamber(id) }
        let packet: Int = id - PhasePrismPicking.sourceBase
        if packet >= 0, packet < level.packets.count { return .harmonic(packet: packet) }
        return nil
    }
}
