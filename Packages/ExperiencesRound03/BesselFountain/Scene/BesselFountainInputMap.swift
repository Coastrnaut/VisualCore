// BesselFountainInputMap — feature R03-G07-06 T-R03G0706-018, T-R03G0706-020, T-R03G0706-022 (agent D)
// (FR-R03G0706-004, 007 … 010; SC-R03G0706-004, 005; clarifications 5, 9, 10, 13; research D7, D8 (lifts L3, L4),
// D10; data-model.md §FountainKeyCommand, §Accessibility elements; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §BesselFountainScene). The non-touch paths
// of the controller and its fixed English text table:
//   - `FountainKeyCommand`, the closed set of keyboard and accessibility commands (research D7), and its key table as
//     plain data (`SceneKeyBinding` rows; the iOS input view maps them to `UIKeyCommand`s): Tab / ⇧Tab the next or
//     previous slot, C / ⇧C the next or previous crown, L / ⇧L the next or previous slab (all wrapping,
//     `SceneSelectionCycle`), → / ← a mode step +1 / −1 and ↑ / ↓ a level step +1 / −1 of the selected slot, Escape
//     clear, ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset view (13 kinds, 16 rows);
//   - the command handling: a step goes through the same `stepped` check and `SteppedCommit.unitStep` mapping as a
//     sweep, so a keyboard or VoiceOver intent costs the moves of the same touch intent; a step of a locked dial gives
//     the cue and text of a blocked drag, a step `stepped` refuses (`levelLimit`, `pumpOverrun`) its cue and text, and
//     neither sends anything; with no slot selected it announces "Select a slot first"; while the level is solved or
//     failed it announces the ended-level text; undo, redo, restart and check always pass (the rules judge them);
//   - `controls(level:state:)`: per slot one adjustable control per dial (mode 1000 + 2s, level 1001 + 2s; an
//     amplitude slot's mode dial too, so it can answer) or, for a fixed slot, one static control 1000 + 2s; one
//     static control per crown (2000 + c) and per slab (3000 + l); the pump (400); the shared "Reset view" is the
//     scene container's (id −1);
//   - the readings of research D10 and FR-R03G0706-004: slots and lids from 1, rings by their own index, heights in
//     height units ÷ 1,024 with two decimals (`SceneAnnouncements.decimal`, lift L4), levels signed
//     (`SceneAnnouncements.signed`, lift L3; "level 0" at rest), states in words, never colour names;
//   - `accepted(_:state:)`, `rejected(_:action:state:)`, `refusalText`, `commitText` and `endedText`: the table of the
//     spec's clarifications on the shared `SceneAnnouncements` (`staleTick`: no text), with the game's one extra
//     ended-level text "No setting raises this fountain" for a level failed as impossible.
// The four action names, their lookup and the five history key rows come from the shared `SceneHistoryCommand`.
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lifts M2, M3): the reset view's moved flag is the return of the
// shared `TwistControlGesture.resetView()`, and the container's reset view and the named actions of
// `accessibility(_:control:state:tick:)` map to commands through the shared `SceneHistoryCommandMap.command(for:)`.
// Pure and deterministic: no clock, no randomness, no UIKit.
import BesselFountainCore
import VisualCoreMath
import VisualCoreScenes

/// The keyboard and accessibility commands of Bessel Fountain (research D7, data-model.md §FountainKeyCommand).
///
/// Range: thirteen kinds; `step(dial:direction:)` carries +1 or −1 from the table (any other direction is refused by
/// the rules' own check and sends nothing). Cost: O(1). Deterministic.
public enum FountainKeyCommand: Sendable, Equatable, Hashable {
    /// Select the next slot in slot order (Tab), wrapping; from no slot selected, slot 1.
    case nextSlot
    /// Select the previous slot (Shift-Tab), wrapping; from no slot selected, the last slot.
    case previousSlot
    /// Select the next crown in level order (C), wrapping; from no crown selected, the first crown.
    case nextCrown
    /// Select the previous crown (Shift-C), wrapping; from no crown selected, the last crown.
    case previousCrown
    /// Select the next slab in level order (L), wrapping; from no slab selected, the first slab.
    case nextSlab
    /// Select the previous slab (Shift-L), wrapping; from no slab selected, the last slab.
    case previousSlab
    /// Step dial `dial` of the selected slot by `direction` (→ / ← the mode ±1, ↑ / ↓ the level ±1, accessibility
    /// increment and decrement of a dial's element).
    case step(dial: FountainDial, direction: Int)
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

/// The key table, the accessibility controls and the fixed texts of Bessel Fountain (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform.
public enum BesselFountainInputMap {
    /// The named action that sends undo: "Undo". Range: fixed. Cost: O(1). Deterministic.
    public static let undoAction: String = SceneHistoryCommand.undoAction
    /// The named action that sends redo: "Redo". Range: fixed. Cost: O(1). Deterministic.
    public static let redoAction: String = SceneHistoryCommand.redoAction
    /// The named action that sends restart: "Restart". Range: fixed. Cost: O(1). Deterministic.
    public static let restartAction: String = SceneHistoryCommand.restartAction
    /// The named action that sends commit: "Check". Range: fixed. Cost: O(1). Deterministic.
    public static let checkAction: String = SceneHistoryCommand.checkAction
    /// The text of a step with no slot selected (FR-R03G0706-007): "Select a slot first".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let selectSlotFirst: String = "Select a slot first"
    /// The ended-level and commit text of a level failed as impossible: "No setting raises this fountain".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let impossibleText: String = "No setting raises this fountain"
    /// The text of a pump overrun: "The pump is full — lower another slot first".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let pumpFullText: String = "The pump is full \u{2014} lower another slot first"
    /// The plus-minus sign of the level limit, U+00B1.
    static let plusMinus: String = "\u{00B1}"
    /// The decimals of a spoken height: 2.
    static let heightPlaces: Int = 2
    /// Height units per spoken unit: 1,024 (`DrumModes.scale`, one ring pitch of world height).
    static let heightUnit: Double = 1_024

    /// The key table (research D7), 16 rows: Tab, ⇧Tab, C, ⇧C, L, ⇧L, →, ←, ↑, ↓, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0.
    /// Inputs are "\t", "c", "l", `SceneKeyInput.rightArrow`, `.leftArrow`, `.upArrow`, `.downArrow`, `.escape`, "z",
    /// "r", " " and "0".
    ///
    /// Range: 16 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<FountainKeyCommand>] = {
        let rows: [SceneKeyBinding<FountainKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextSlot),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousSlot),
            SceneKeyBinding(input: "c", modifiers: [], command: .nextCrown),
            SceneKeyBinding(input: "c", modifiers: [.shift], command: .previousCrown),
            SceneKeyBinding(input: "l", modifiers: [], command: .nextSlab),
            SceneKeyBinding(input: "l", modifiers: [.shift], command: .previousSlab),
            SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .step(dial: .mode, direction: 1)),
            SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .step(dial: .mode, direction: -1)),
            SceneKeyBinding(input: SceneKeyInput.upArrow, modifiers: [], command: .step(dial: .level, direction: 1)),
            SceneKeyBinding(input: SceneKeyInput.downArrow, modifiers: [],
                            command: .step(dial: .level, direction: -1)),
            SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clearSelection),
        ]
        return rows + history.bindings
    }()

    /// The five history commands of the shared kit: undo, redo, restart, check and reset view; their key rows ⌘Z,
    /// ⇧⌘Z, ⌘R, Space and 0 end ``bindings``.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    static let history: SceneHistoryCommandMap<FountainKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The command of a key press, or nil when the table has no such key. Matching is exact: `input` and every
    /// modifier flag must equal a table row (`SceneKeyBinding.command(in:input:modifiers:)`).
    ///
    /// Range: any input. Cost: O(table rows) = O(16). Deterministic.
    public static func command(input: String, modifiers: SceneKeyModifiers) -> FountainKeyCommand? {
        SceneKeyBinding<FountainKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    /// The command of a control's named action ("Undo", "Redo", "Restart", "Check"), or nil for any other name.
    ///
    /// Range: any name. Cost: O(1). Deterministic.
    public static func command(action name: String) -> FountainKeyCommand? {
        history.command(action: name)
    }

    // MARK: - Accessibility controls

    /// The accessibility controls (FR-R03G0706-008), in this order:
    ///   - per slot s in slot order: a fixed slot one control id 1000 + 2s, label ``dialLabel(_:dial:)`` of its mode
    ///     dial, kind `.staticElement`; any other slot two controls, the mode dial (1000 + 2s) and the level dial
    ///     (1001 + 2s), labels ``dialLabel(_:dial:)``, kind `.adjustable` (an amplitude slot's mode dial too: an
    ///     adjustment answers with its cue and text); every dial control has the value ``slotValue(_:level:setting:)``
    ///     and the actions "Undo", "Redo", "Restart", "Check";
    ///   - per crown c: id 2000 + c, label ``crownLabel(_:level:)``, value
    ///     ``crownAccessibilityValue(_:level:setting:)`` (R03-G07-07), static;
    ///   - per slab l: id 3000 + l, label ``slabLabel(_:level:)``, value ``slabValue(_:level:setting:)``, static;
    ///   - the pump: id 400, label "Pump", value ``pumpValue(level:setting:)``, static.
    /// The values are those of the state's setting; a state of another level gives the level's start setting. The
    /// shared "Reset view" is the scene container's own element (id −1), not listed here.
    ///
    /// Range: at most 8 + 17 + 8 + 1 controls. Cost: O(slots + crowns + lids³) plus one judgement per crown, slab and
    /// the pump reading. Deterministic.
    public static func controls(level: BesselFountainLevel, state: BesselFountainState) -> [ObjectControl] {
        let shown: FountainSetting = setting(level: level, state: state)
        let judged: FountainJudgement = BesselFountainBasin.judge(level, setting: shown)
        let slabs: [FountainLid] = BesselFountainSceneCompiler.lidSlabs(level.lids)
        let shared: [String] = SceneHistoryCommand.actionNames
        var list: [ObjectControl] = []
        for slot in level.slots.indices {
            let value: String = slotValue(slot, level: level, setting: shown)
            let dials: [FountainDial] = level.slots[slot].kind == .fixed ? [.mode] : [.mode, .level]
            let kind: ControlKind = level.slots[slot].kind == .fixed ? .staticElement : .adjustable
            for dial in dials {
                if let control = try? ObjectControl(id: BesselFountainPicking.elementID(slot: slot, dial: dial),
                                                    label: dialLabel(slot, dial: dial), value: value, kind: kind,
                                                    actions: shared) {
                    list.append(control)
                }
            }
        }
        for crown in level.crowns.indices {
            if let control = try? ObjectControl(id: BesselFountainPicking.crownElementBase + crown,
                                                label: crownLabel(crown, level: level),
                                                value: crownAccessibilityValue(crown, level: level,
                                                                               judgement: judged),
                                                kind: .staticElement) {
                list.append(control)
            }
        }
        for slab in slabs.indices {
            if let control = try? ObjectControl(id: BesselFountainPicking.slabElementBase + slab,
                                                label: slabLabel(slab, level: level),
                                                value: slabValue(slab, level: level, slabs: slabs, judgement: judged),
                                                kind: .staticElement) {
                list.append(control)
            }
        }
        if let control = try? ObjectControl(id: BesselFountainPicking.pumpID, label: pumpLabel,
                                            value: pumpValue(level: level, used: judged.pumpUsed),
                                            kind: .staticElement) {
            list.append(control)
        }
        return list
    }

    // MARK: - Readings

    /// The spoken name of slot `slot`: "Slot <slot + 1>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func slotLabel(_ slot: Int) -> String {
        "Slot \(slot + 1)"
    }

    /// The label of dial `dial` of slot `slot`: "Slot <slot + 1> mode" or "Slot <slot + 1> level".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func dialLabel(_ slot: Int, dial: FountainDial) -> String {
        slotLabel(slot) + " " + dial.rawValue
    }

    /// The value of slot `slot` at `setting` (research D10, FR-R03G0706-004), groups joined by "; ":
    ///   - its kind: "fixed", "level only" (amplitude) or "mode and level" (full);
    ///   - its mode: "mode <m>, <k> of <M>" (m the drum mode, k its 1-based place in the slot's list of M modes);
    ///   - its level: "level <ℓ> of ±<L>" with ℓ signed ("+1", "−2") and "0" at rest.
    /// A slot outside the level or the setting gives "".
    ///
    /// Example: "mode and level; mode 3, 2 of 3; level +1 of ±2".
    ///
    /// Range: any index and setting. Cost: O(modes). Deterministic.
    public static func slotValue(_ slot: Int, level: BesselFountainLevel, setting: FountainSetting) -> String {
        guard slot >= 0, slot < level.slots.count, slot < setting.slots.count else { return "" }
        let fountainSlot: FountainSlot = level.slots[slot]
        let term: DrumTerm = setting.slots[slot]
        let kind: String
        switch fountainSlot.kind {
        case .fixed: kind = "fixed"
        case .amplitude: kind = "level only"
        case .full: kind = "mode and level"
        }
        let place: Int = (fountainSlot.modes.firstIndex(of: term.mode) ?? 0) + 1
        let mode: String = "mode \(term.mode), \(place) of \(fountainSlot.modes.count)"
        return [kind, mode, "level " + levelText(term.level) + " of " + plusMinus + "\(level.limit)"]
            .joined(separator: "; ")
    }

    /// The announced reading of slot `slot` (FR-R03G0706-004): ``slotLabel(_:)``, ", ", then
    /// ``slotValue(_:level:setting:)``; the label alone for an index outside the level.
    ///
    /// Range: any index and setting. Cost: as ``slotValue(_:level:setting:)``. Deterministic.
    public static func slotReading(_ slot: Int, level: BesselFountainLevel, setting: FountainSetting) -> String {
        let value: String = slotValue(slot, level: level, setting: setting)
        return value.isEmpty ? slotLabel(slot) : slotLabel(slot) + ", " + value
    }

    /// The label of crown `crown`: "Crown at ring <k>" (k its ring, 0 … R); "Crown" for an index outside the level.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func crownLabel(_ crown: Int, level: BesselFountainLevel) -> String {
        guard crown >= 0, crown < level.crowns.count else { return "Crown" }
        return "Crown at ring \(level.crowns[crown].ring)"
    }

    /// The reading of crown `crown` at `setting` (FR-R03G0706-004), from `BesselFountainBasin.judge(level,
    /// setting:).crowns[crown]`: "Crown at ring <k>: needs <low> to <high>, height <h>, reached" (or "not reached"),
    /// heights in units ÷ 1,024 with two decimals; the state word is the judgement's `passed`. It is the crown
    /// element's value and the announcement of a tap. An index outside the level gives "".
    ///
    /// Example: "Crown at ring 3: needs 0.50 to 1.25, height 0.75, reached".
    ///
    /// Range: any index and setting. Cost: one judgement. Deterministic.
    public static func crownValue(_ crown: Int, level: BesselFountainLevel, setting: FountainSetting) -> String {
        guard crown >= 0, crown < level.crowns.count else { return "" }
        return crownValue(crown, level: level, judgement: BesselFountainBasin.judge(level, setting: setting))
    }

    /// The direction an unmet crown `crown` asks for at `setting` (FR-R03G0707-009, clarification 2), from
    /// `BesselFountainBasin.judge(level, setting:)`: "raise by <d>" when the water stands below the crown's window
    /// (d = low − height), "lower by <d>" when above it (d = height − high), heights in units ÷ 1,024 with two
    /// decimals; "" for a reached crown or an index outside the level.
    ///
    /// Example: "raise by 0.56".
    ///
    /// Range: any index and setting. Cost: one judgement. Deterministic.
    public static func crownDirection(_ crown: Int, level: BesselFountainLevel, setting: FountainSetting) -> String {
        guard crown >= 0, crown < level.crowns.count else { return "" }
        return crownDirection(crown, level: level, judgement: BesselFountainBasin.judge(level, setting: setting))
    }

    /// The VoiceOver value of crown `crown`'s element at `setting` (FR-R03G0707-009, research D11):
    /// ``crownValue(_:level:setting:)`` followed by ", " and ``crownDirection(_:level:setting:)`` when that is not
    /// empty. The tap reading stays ``crownValue(_:level:setting:)``. An index outside the level gives "".
    ///
    /// Example: "Crown at ring 3: needs 0.56 to 1.06, height 0.00, not reached, raise by 0.56".
    ///
    /// Range: any index and setting. Cost: one judgement. Deterministic.
    public static func crownAccessibilityValue(_ crown: Int, level: BesselFountainLevel,
                                               setting: FountainSetting) -> String {
        guard crown >= 0, crown < level.crowns.count else { return "" }
        return crownAccessibilityValue(crown, level: level,
                                       judgement: BesselFountainBasin.judge(level, setting: setting))
    }

    /// The label of slab `slab`: "Lid over rings <a> to <b>" (its first and last ring); "Lid" for an index outside
    /// the level's slabs.
    ///
    /// Range: any index. Cost: O(lids³) for the slabs. Deterministic.
    public static func slabLabel(_ slab: Int, level: BesselFountainLevel) -> String {
        let slabs: [FountainLid] = BesselFountainSceneCompiler.lidSlabs(level.lids)
        guard slab >= 0, slab < slabs.count else { return "Lid" }
        return "Lid over rings \(slabs[slab].first) to \(slabs[slab].last)"
    }

    /// The reading of slab `slab` (of `BesselFountainSceneCompiler.lidSlabs`) at `setting` (FR-R03G0706-004): "Lid
    /// over rings <a> to <b>: ceiling <c>, clear", or "…, touched at ring <k>" when `judge(level, setting:)
    /// .lidContacts` names a lid the slab covers (`FountainPartCodes.slab(of:level:)`; k the lowest such ring), the
    /// ceiling in units ÷ 1,024 with two decimals. It is the slab element's value and the announcement of a tap. An
    /// index outside the slabs gives "".
    ///
    /// Example: "Lid over rings 4 to 6: ceiling 1.50, touched at ring 5".
    ///
    /// Range: any index and setting. Cost: one judgement plus O(lids³). Deterministic.
    public static func slabValue(_ slab: Int, level: BesselFountainLevel, setting: FountainSetting) -> String {
        let slabs: [FountainLid] = BesselFountainSceneCompiler.lidSlabs(level.lids)
        guard slab >= 0, slab < slabs.count else { return "" }
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
        return slabValue(slab, level: level, slabs: slabs, judgement: judgement)
    }

    /// The reading of ring `ring` of the water at `setting` (FR-R03G0706-004): "Ring <k>: height <h>", the height of
    /// `BesselFountainBasin.judge(level, setting:).heights[ring]` in units ÷ 1,024 with two decimals. An index
    /// outside 0 … R gives "".
    ///
    /// Example: "Ring 0: height 1.25".
    ///
    /// Range: any index and setting. Cost: one judgement. Deterministic.
    public static func ringValue(_ ring: Int, level: BesselFountainLevel, setting: FountainSetting) -> String {
        let heights: [Int] = BesselFountainBasin.judge(level, setting: setting).heights
        guard ring >= 0, ring < heights.count else { return "" }
        return "Ring \(ring): height " + height(heights[ring])
    }

    /// The label of the pump's element: "Pump". Range: fixed. Cost: O(1). Deterministic.
    public static let pumpLabel: String = "Pump"

    /// The reading of the pump at `setting` (FR-R03G0706-004): "Pump <n> of <P> in use", n = Σ |level| over every
    /// slot (`judge(level, setting:).pumpUsed`). It is the pump element's value and the announcement of a tap.
    ///
    /// Example: "Pump 3 of 6 in use".
    ///
    /// Range: any setting. Cost: one judgement. Deterministic.
    public static func pumpValue(level: BesselFountainLevel, setting: FountainSetting) -> String {
        pumpValue(level: level, used: BesselFountainBasin.judge(level, setting: setting).pumpUsed)
    }

    // MARK: - Refusal, commit and ended texts

    /// The announcement of a refusal (the spec's fixed table), or nil for `staleTick` (a caller timing fault):
    ///   - levelEnded: ``endedText(_:)`` of `state`'s status;
    ///   - unknownControl, badDirection: the shared "not possible" text;
    ///   - fixedSlot: "Slot <s + 1> is fixed"; modeLocked: "Slot <s + 1> plays one mode — change its level";
    ///   - levelLimit: "Slot <s + 1> is at its limit, level <±L>" (the slot's level at the state's setting, signed,
    ///     when it is at a limit; "±L" otherwise);
    ///   - pumpOverrun: "The pump is full — lower another slot first";
    ///   - budgetExhausted: the shared no-moves text; nothingToUndo, nothingToRedo: the shared texts.
    /// A slot reason without such a slot of the level gives the shared "not possible" text.
    ///
    /// Range: every reason. Cost: O(slots + modes). Deterministic.
    public static func refusalText(_ reason: FountainRejectReason, slot: Int?, level: BesselFountainLevel,
                                   state: BesselFountainState) -> String? {
        switch reason {
        case .levelEnded:
            return endedText(state.status)
        case .staleTick:
            return nil
        case .unknownControl, .badDirection:
            return SceneAnnouncements.notPossible
        case .fixedSlot:
            guard let slot, slot >= 0, slot < level.slots.count else { return SceneAnnouncements.notPossible }
            return slotLabel(slot) + " is fixed"
        case .modeLocked:
            guard let slot, slot >= 0, slot < level.slots.count else { return SceneAnnouncements.notPossible }
            return slotLabel(slot) + " plays one mode \u{2014} change its level"
        case .levelLimit:
            guard let slot, slot >= 0, slot < level.slots.count else { return SceneAnnouncements.notPossible }
            let shown: FountainSetting = setting(level: level, state: state)
            var bound: String = plusMinus + "\(level.limit)"
            if slot < shown.slots.count, abs(shown.slots[slot].level) == level.limit {
                bound = SceneAnnouncements.signed(shown.slots[slot].level)
            }
            return slotLabel(slot) + " is at its limit, level " + bound
        case .pumpOverrun:
            return pumpFullText
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The announcement after an accepted commit (the spec's clarifications): solved → the shared solved text;
    /// blocked by an unmet crown at ring k → "Not risen yet — the crown at ring k is not reached"; blocked by lid l
    /// touched at ring k → "Not risen yet — lid <l + 1> touches the water at ring k"; failed with no moves left → the
    /// shared out-of-moves text; failed as impossible → "No setting raises this fountain"; playing → nil.
    ///
    /// Range: every status. Cost: O(1). Deterministic.
    public static func commitText(_ status: FountainStatus) -> String? {
        switch status {
        case .playing:
            return nil
        case .solved:
            return SceneAnnouncements.solved
        case .blocked(.crownUnmet(let ring)):
            return "Not risen yet \u{2014} the crown at ring \(ring) is not reached"
        case .blocked(.lidContact(let lid, let ring)):
            return "Not risen yet \u{2014} lid \(lid + 1) touches the water at ring \(ring)"
        case .failed(.noMovesLeft):
            return SceneAnnouncements.outOfMoves
        case .failed(.impossible):
            return impossibleText
        }
    }

    /// The ended-level text (clarifications 9, 13): "No setting raises this fountain" for a play failed as
    /// impossible; otherwise the shared `SceneAnnouncements.levelEnded(failed:)` (out of moves for a play failed with
    /// no moves left, solved for any other status).
    ///
    /// Range: every status. Cost: O(1). Deterministic.
    public static func endedText(_ status: FountainStatus) -> String {
        switch status {
        case .failed(.impossible): return impossibleText
        case .failed(.noMovesLeft): return SceneAnnouncements.levelEnded(failed: true)
        case .solved, .playing, .blocked: return SceneAnnouncements.levelEnded(failed: false)
        }
    }

    // MARK: - Helpers

    /// A level spoken signed: "0" at rest, else `SceneAnnouncements.signed` ("+1", "−2"). Cost: O(1).
    static func levelText(_ value: Int) -> String {
        value == 0 ? "0" : SceneAnnouncements.signed(value)
    }

    /// A height of `units` height units spoken in units ÷ 1,024 with two decimals (`SceneAnnouncements.decimal`,
    /// U+2212 for negatives). Exact quotient for |units| ≤ 12,288. Cost: O(1). Deterministic.
    static func height(_ units: Int) -> String {
        SceneAnnouncements.decimal(Double(units) / heightUnit, places: heightPlaces)
    }

    /// ``crownValue(_:level:setting:)`` from an existing judgement of the level (the controls judge once). An index
    /// outside the level or the judgement gives "". Cost: O(1). Deterministic.
    static func crownValue(_ crown: Int, level: BesselFountainLevel, judgement: FountainJudgement) -> String {
        guard crown >= 0, crown < level.crowns.count, crown < judgement.crowns.count else { return "" }
        let fountainCrown: FountainCrown = level.crowns[crown]
        let state: FountainCrownState = judgement.crowns[crown]
        return crownLabel(crown, level: level) + ": needs " + height(fountainCrown.low) + " to "
            + height(fountainCrown.high) + ", height " + height(state.height) + ", "
            + (state.passed ? "reached" : "not reached")
    }

    /// ``crownDirection(_:level:setting:)`` from an existing judgement. An index outside the level or the judgement
    /// gives "". Cost: O(1). Deterministic.
    static func crownDirection(_ crown: Int, level: BesselFountainLevel, judgement: FountainJudgement) -> String {
        guard crown >= 0, crown < level.crowns.count, crown < judgement.crowns.count else { return "" }
        let fountainCrown: FountainCrown = level.crowns[crown]
        let state: FountainCrownState = judgement.crowns[crown]
        guard !state.passed else { return "" }
        if state.height < fountainCrown.low { return "raise by " + height(fountainCrown.low - state.height) }
        if state.height > fountainCrown.high { return "lower by " + height(state.height - fountainCrown.high) }
        return ""
    }

    /// ``crownAccessibilityValue(_:level:setting:)`` from an existing judgement (the controls judge once). An index
    /// outside the level or the judgement gives "". Cost: O(1). Deterministic.
    static func crownAccessibilityValue(_ crown: Int, level: BesselFountainLevel,
                                        judgement: FountainJudgement) -> String {
        let value: String = crownValue(crown, level: level, judgement: judgement)
        let direction: String = crownDirection(crown, level: level, judgement: judgement)
        return value.isEmpty || direction.isEmpty ? value : value + ", " + direction
    }

    /// ``slabValue(_:level:setting:)`` from precomputed `slabs` and an existing judgement. An index outside the slabs
    /// gives "". Cost: O(contacts · slabs). Deterministic.
    static func slabValue(_ slab: Int, level: BesselFountainLevel, slabs: [FountainLid],
                          judgement: FountainJudgement) -> String {
        guard slab >= 0, slab < slabs.count else { return "" }
        var touched: Int? = nil
        for contact in judgement.lidContacts {
            guard case .lidContact(let lid, let ring) = contact,
                  FountainPartCodes.slab(of: lid, lids: level.lids, slabs: slabs) == slab else { continue }
            touched = min(touched ?? ring, ring)
        }
        let state: String = touched.map { (ring: Int) -> String in "touched at ring \(ring)" } ?? "clear"
        return "Lid over rings \(slabs[slab].first) to \(slabs[slab].last): ceiling " + height(slabs[slab].ceiling)
            + ", " + state
    }

    /// ``pumpValue(level:setting:)`` from the pump in use. Cost: O(1). Deterministic.
    static func pumpValue(level: BesselFountainLevel, used: Int) -> String {
        "Pump \(used) of \(level.pump) in use"
    }

    /// The state's setting when it belongs to `level` (fingerprint, one term per slot, each mode in its slot's list
    /// and each level in −L … L), else the level's start setting. Cost: O(slots + modes).
    static func setting(level: BesselFountainLevel, state: BesselFountainState) -> FountainSetting {
        let terms: [DrumTerm] = state.setting.slots
        guard state.levelFingerprint == level.fingerprint, terms.count == level.slots.count else {
            return level.startSetting
        }
        for (index, term) in terms.enumerated()
        where !level.slots[index].modes.contains(term.mode) || abs(term.level) > level.limit {
            return level.startSetting
        }
        return state.setting
    }
}

extension BesselFountainInteraction {
    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play state and the caller's tick for any action
    /// (FR-R03G0706-007; see ``FountainKeyCommand`` for each kind).
    ///
    /// A selection command selects (discarding a pending step on another dial) and announces the part's reading at
    /// the state's setting; Tab and Shift-Tab select the slot's level dial for an amplitude slot and its mode dial
    /// otherwise. `.step(dial: d, direction: k)` steps dial d of the selected slot: with no slot selected it announces
    /// "Select a slot first"; otherwise dial d of that slot becomes the selection (a fixed slot keeps its one
    /// element's selection); on a locked dial it gives the cue and text of a blocked drag; with a state of another
    /// level it does nothing; while the level is solved or failed it announces the ended-level text; a step `stepped` refuses gives the refusal's cue and text; otherwise it
    /// sends the one action of `SteppedCommit.unitStep` (any direction other than ±1 is refused as `badDirection`).
    /// Undo, redo, restart and check clear the pending step and send their action. Reset view returns the orbit to
    /// the authored view of the framed aspect.
    ///
    /// Every command first ends a sweep or press in progress (`TwistControlSession.endForCommand()`): its pending
    /// count is discarded and the finger's release sends nothing; a camera drag or pinch goes on.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(slots + modes) plus a reading (one judgement for a crown
    /// or slab). Deterministic.
    public mutating func command(_ command: FountainKeyCommand, state: BesselFountainState,
                                 tick: Int) -> FountainInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: a command ends the sweep; its release sends nothing
        lastState = state
        lastTick = tick
        let shown: FountainSetting = shownSetting(state)
        switch command {
        case .nextSlot, .previousSlot:
            var current: Int? = nil
            if case .dial(let slot, _) = selection { current = slot }
            guard let next = SceneSelectionCycle.next(count: level.slots.count, current: current,
                                                      forward: command == .nextSlot) else { return output() }
            let dial: FountainDial = level.slots[next].kind == .amplitude ? .level : .mode
            return read(.dial(slot: next, dial: dial), setting: shown)
        case .nextCrown, .previousCrown:
            var current: Int? = nil
            if case .crown(let crown) = selection { current = crown }
            guard let next = SceneSelectionCycle.next(count: level.crowns.count, current: current,
                                                      forward: command == .nextCrown) else { return output() }
            return read(.crown(next), setting: shown)
        case .nextSlab, .previousSlab:
            var current: Int? = nil
            if case .slab(let slab) = selection { current = slab }
            guard let next = SceneSelectionCycle.next(count: slabCount, current: current,
                                                      forward: command == .nextSlab) else { return output() }
            return read(.slab(next), setting: shown)
        case .step(let dial, let direction):
            guard case .dial(let slot, _) = selection, slot >= 0, slot < level.slots.count else {
                return output(feedback: [.announce(BesselFountainInputMap.selectSlotFirst)])
            }
            if level.slots[slot].kind != .fixed, selection != .dial(slot: slot, dial: dial) {
                choose(.dial(slot: slot, dial: dial))
            }
            guard BesselFountainPicking.isSteppable(slot: slot, dial: dial, level: level) else {
                return output(feedback: blockedFeedback(slot: slot, dial: dial))
            }
            guard consistent(state) else { return output() }
            if Self.hasEnded(state.status) {
                return output(feedback: [.announce(BesselFountainInputMap.endedText(state.status))])
            }
            pending = nil
            switch stepAction(slot: slot, dial: dial, count: direction, setting: state.setting, tick: tick) {
            case .success(let action)?:
                return output(actions: [action])
            case .failure(let reason)?:
                var feedback: [FountainFeedback] = [.cue(FountainCue(reason: reason))]
                if let text = BesselFountainInputMap.refusalText(reason, slot: slot, level: level, state: state) {
                    feedback.append(.announce(text))
                }
                return output(feedback: feedback)
            case nil:
                return output()
            }
        case .clearSelection:
            choose(nil)
            pending = nil
            return output()
        case .undo:
            pending = nil
            return output(actions: [.undo(control: "undo", tick: tick)])
        case .redo:
            pending = nil
            return output(actions: [.redo(control: "redo", tick: tick)])
        case .restart:
            pending = nil
            return output(actions: [.restart(control: "restart", tick: tick)])
        case .check:
            pending = nil
            return output(actions: [.commit(control: "commit", tick: tick)])
        case .resetView:
            return output(cameraChanged: gesture.resetView()) // R03-G08-06 lift M2: true when the orbit had moved
        }
    }

    // MARK: - Accessibility

    /// Performs an accessibility action on element `id` (dial ids 1000 + 2s and 1001 + 2s, crown 2000 + c, slab
    /// 3000 + l, pump 400; data-model.md §Accessibility elements): increment and decrement on a dial element select
    /// that dial's slot and go through ``command(_:state:tick:)`` as `.step(dial:, direction: +1)` and `−1`, so a
    /// locked dial answers with its cue and text and the limit and the pump answer as for a key press; activate on a
    /// dial, crown or slab selects it and announces its reading, on the pump announces its reading without selecting;
    /// a named action ("Undo", "Redo", "Restart", "Check") and the container's reset view go through
    /// ``command(_:state:tick:)``. Any other action or id changes nothing.
    ///
    /// The action first ends a sweep or press in progress, as every command does.
    ///
    /// Range: any action and id. Cost: as ``command(_:state:tick:)``. Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, state: BesselFountainState,
                                       tick: Int) -> FountainInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: before anything is selected; again in `command`: no effect
        lastState = state
        lastTick = tick
        switch action {
        case .resetView, .named:
            // R03-G08-06 lift M3: reset view → `.resetView`, a named action → its history command, else nothing.
            guard let next = BesselFountainInputMap.history.command(for: action) else { return output() }
            return command(next, state: state, tick: tick)
        case .activate:
            let shown: FountainSetting = shownSetting(state)
            if let element = elementDial(id) {
                return read(.dial(slot: element.slot, dial: element.dial), setting: shown)
            }
            let crown: Int = id - BesselFountainPicking.crownElementBase
            if crown >= 0, crown < level.crowns.count { return read(.crown(crown), setting: shown) }
            let slab: Int = id - BesselFountainPicking.slabElementBase
            if slab >= 0, slab < slabCount { return read(.slab(slab), setting: shown) }
            if id == BesselFountainPicking.pumpID {
                let text: String = BesselFountainInputMap.pumpValue(level: level, setting: shown)
                return output(feedback: [.announce(text)])
            }
            return output()
        case .increment, .decrement:
            guard let element = elementDial(id) else { return output() }
            let dial: FountainDial = element.dial
            if selection != .dial(slot: element.slot, dial: dial) { choose(.dial(slot: element.slot, dial: dial)) }
            return command(.step(dial: dial, direction: action == .increment ? 1 : -1), state: state, tick: tick)
        }
    }

    // MARK: - Accepted and refused actions

    /// The feedback after the rules accepted `action` (the spec's clarifications), with `state` the play's new state:
    /// after a step, the stepped slot's reading (``BesselFountainInputMap/slotReading(_:level:setting:)``); after
    /// undo, redo or restart, the reading of the selected dial's slot, crown or slab, or nothing with no selection;
    /// after a commit, ``BesselFountainInputMap/commitText(_:)`` of the new status. Readings use the state's setting
    /// (the level's start setting for a state of another level). Nothing changes.
    ///
    /// Range: any action and state. Cost: one reading (one judgement for a crown or slab). Deterministic.
    public func accepted(_ action: BesselFountainAction, state: BesselFountainState) -> [FountainFeedback] {
        let shown: FountainSetting = shownSetting(state)
        switch action {
        case .step(let slot, _, _, _, _):
            guard slot >= 0, slot < level.slots.count else { return [] }
            return [.announce(BesselFountainInputMap.slotReading(slot, level: level, setting: shown))]
        case .undo, .redo, .restart:
            guard let selection, let text = reading(selection, setting: shown) else { return [] }
            return [.announce(text)]
        case .commit:
            guard let text = BesselFountainInputMap.commitText(state.status) else { return [] }
            return [.announce(text)]
        }
    }

    /// The feedback for an action the rules refused (FR-R03G0706-009): the refusal's own cue (as
    /// `BesselFountainPlay` gives it; `none` for staleTick, levelEnded and nothing to undo or redo), then the
    /// announcement when the reason has one (``BesselFountainInputMap/refusalText(_:slot:level:state:)`` with the
    /// stepped slot, nil for undo, redo, restart, commit and a slot outside the level). Nothing is retried and nothing
    /// changes: the selection and the pending step stay.
    ///
    /// Range: any refusal, action and state. Cost: O(slots + modes). Deterministic.
    public func rejected(_ rejection: ActionRejected, action: BesselFountainAction,
                         state: BesselFountainState) -> [FountainFeedback] {
        var slot: Int? = nil
        if case .step(let index, _, _, _, _) = action, index >= 0, index < level.slots.count { slot = index }
        var feedback: [FountainFeedback] = [.cue(rejection.cue)]
        if let text = BesselFountainInputMap.refusalText(rejection.reason, slot: slot, level: level, state: state) {
            feedback.append(.announce(text))
        }
        return feedback
    }

    // MARK: - Helpers

    /// Selects `part` (discarding a pending step on another dial) and announces its reading at `setting`.
    /// Cost: one reading. Deterministic.
    mutating func read(_ part: FountainSelection, setting: FountainSetting) -> FountainInteractionOutput {
        choose(part)
        guard let text = reading(part, setting: setting) else { return output() }
        return output(feedback: [.announce(text)])
    }

    /// The reading of `part` at `setting`: a dial's slot reading, a crown's or a slab's value; nil for a part outside
    /// the level. Cost: one reading. Deterministic.
    func reading(_ part: FountainSelection, setting: FountainSetting) -> String? {
        let text: String
        switch part {
        case .dial(let slot, _):
            guard slot >= 0, slot < level.slots.count else { return nil }
            text = BesselFountainInputMap.slotReading(slot, level: level, setting: setting)
        case .crown(let crown):
            text = BesselFountainInputMap.crownValue(crown, level: level, setting: setting)
        case .slab(let slab):
            text = BesselFountainInputMap.slabValue(slab, level: level, setting: setting)
        }
        return text.isEmpty ? nil : text
    }

    /// The dial of accessibility element `id`: (s, .mode) for 1000 + 2s, (s, .level) for 1001 + 2s of a slot of the
    /// level (a fixed slot has no level element); nil otherwise. Cost: O(1). Deterministic.
    func elementDial(_ id: Int) -> (slot: Int, dial: FountainDial)? {
        let offset: Int = id - BesselFountainPicking.dialElementBase
        guard offset >= 0 else { return nil }
        let slot: Int = offset / 2
        guard slot < level.slots.count else { return nil }
        let dial: FountainDial = offset % 2 == 0 ? .mode : .level
        if dial == .level, level.slots[slot].kind == .fixed { return nil }
        return (slot, dial)
    }
}
