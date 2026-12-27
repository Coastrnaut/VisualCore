// PolarWaveglassInputMap — feature R03-G09-06 T-R03G0906-018 and the text half of T-R03G0906-020 (agent C)
// (FR-R03G0906-004, 007 … 010; SC-R03G0906-004, 005; spec §Replay, invalid actions, UI and limits (refusal table,
// after-accepted texts); research D7, D10; data-model.md §PolarKeyCommand, §Accessibility elements; contract
// specs/r03-g09-06-touch-and-spatial-interaction/contracts/interaction.md §PolarWaveglassScene). The non-touch key
// table and the fixed English text table of the controller:
//   - `PolarKeyCommand`, the closed set of keyboard and accessibility commands (research D7), and its key table as
//     plain data (`SceneKeyBinding` rows; the iOS input view maps them to `UIKeyCommand`s): Tab / ⇧Tab the next or
//     previous dial (lens order; petals, amplitude, twist within a lens), C / ⇧C crest, G / ⇧G gate, S / ⇧S shard,
//     → / ← a step +1 / −1 of the selected dial, Escape clear, ⌘Z undo, ⇧⌘Z redo, ⌘R restart, Space check, 0 reset
//     view (15 kinds, 16 rows); the five history rows come from the shared `SceneHistoryCommandMap`;
//   - `controls(level:play:snapshot:)`: one adjustable control per dial (id 100 + 10 i + d) — fixed dials too, so an
//     adjustment can answer — and one static control per crest (20 + c), gate (200 + g) and shard (300 + s), each
//     with the custom actions Undo, Redo, Restart, Check; the shared "Reset view" is the scene container's;
//   - the readings of FR-R03G0906-004: radii in the rules' integer radius units, angles 15 s degrees, lenses, gates
//     and shards numbered from 1, spokes 0 … 23 as the level numbers them; value groups joined by ", ". Crest words
//     come from the `WaveglassStateUniforms` bead states, gate and shard words from the snapshot's records, so every
//     reading agrees with the drawing and the judgement (research D10);
//   - `refusalText`, `blockedText`, `commitText` and `endedText`: the spec's refusal table and after-accepted texts on
//     the shared `SceneAnnouncements` (`staleTick`: no text), with the game's one extra text "No setting solves this
//     iris" for an impossible level.
// The command and accessibility handling itself is the controller's (`PolarWaveglassInteraction`).
// Pure and deterministic: no clock, no randomness, no UIKit.
import PolarWaveglassCore
import VisualCoreScenes

/// The keyboard and accessibility commands of Polar Waveglass (research D7, data-model.md §PolarKeyCommand).
///
/// Range: fifteen kinds; `step(direction:)` carries +1 or −1 from the table (any other direction sends nothing).
/// Cost: O(1). Deterministic.
public enum PolarKeyCommand: Sendable, Equatable, Hashable {
    /// Select the next dial (Tab): lens order, and petals, amplitude, twist within a lens, wrapping; from no dial
    /// selected, lens 1's petals.
    case nextDial
    /// Select the previous dial (Shift-Tab), wrapping; from no dial selected, the last lens's twist.
    case previousDial
    /// Select the next crest in spoke order (C), wrapping; from no crest selected, the first crest.
    case nextCrest
    /// Select the previous crest (Shift-C), wrapping; from no crest selected, the last crest.
    case previousCrest
    /// Select the next gate in level order (G), wrapping; from no gate selected, gate 1.
    case nextGate
    /// Select the previous gate (Shift-G), wrapping; from no gate selected, the last gate.
    case previousGate
    /// Select the next shard in level order (S), wrapping; from no shard selected, shard 1.
    case nextShard
    /// Select the previous shard (Shift-S), wrapping; from no shard selected, the last shard.
    case previousShard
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

/// The key table, the accessibility controls and the fixed texts of Polar Waveglass (see the file header).
///
/// Pure and deterministic: equal inputs give equal results on every platform.
public enum PolarWaveglassInputMap {
    /// The text of a step with no dial selected (FR-R03G0906-007): "Select a dial first".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let selectDialFirst: String = "Select a dial first"
    /// The ended-level and commit text of an impossible level: "No setting solves this iris".
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let impossibleText: String = "No setting solves this iris"
    /// The degrees of one spoke step: 15 (360 ÷ 24).
    static let degreesPerSpoke: Int = 360 / PolarWaveglassLevel.spokes
    /// The em dash of the commit texts, U+2014.
    static let dash: String = "\u{2014}"
    /// The degree sign, U+00B0.
    static let degree: String = "\u{00B0}"
    /// The dials of a lens in Tab order: petals, amplitude, twist (research D7).
    static let dialOrder: [PolarDial] = [.petals, .amplitude, .twist]

    /// The five history commands of the shared kit: undo, redo, restart, check and reset view; their key rows ⌘Z,
    /// ⇧⌘Z, ⌘R, Space and 0 end ``bindings``; `command(for:)` maps the accessibility actions and `title(of:)` gives
    /// their shared key titles.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let history: SceneHistoryCommandMap<PolarKeyCommand> = SceneHistoryCommandMap(
        undo: .undo, redo: .redo, restart: .restart, check: .check, resetView: .resetView)

    /// The key table (research D7), 16 rows: Tab, ⇧Tab, C, ⇧C, G, ⇧G, S, ⇧S, →, ←, Escape, ⌘Z, ⇧⌘Z, ⌘R, Space, 0.
    /// Inputs are "\t", "c", "g", "s", `SceneKeyInput.rightArrow`, `.leftArrow`, `.escape`, "z", "r", " " and "0".
    ///
    /// Range: 16 rows, every (input, modifiers) pair unique. Cost: O(1). Deterministic.
    public static let bindings: [SceneKeyBinding<PolarKeyCommand>] = {
        let rows: [SceneKeyBinding<PolarKeyCommand>] = [
            SceneKeyBinding(input: "\t", modifiers: [], command: .nextDial),
            SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previousDial),
            SceneKeyBinding(input: "c", modifiers: [], command: .nextCrest),
            SceneKeyBinding(input: "c", modifiers: [.shift], command: .previousCrest),
            SceneKeyBinding(input: "g", modifiers: [], command: .nextGate),
            SceneKeyBinding(input: "g", modifiers: [.shift], command: .previousGate),
            SceneKeyBinding(input: "s", modifiers: [], command: .nextShard),
            SceneKeyBinding(input: "s", modifiers: [.shift], command: .previousShard),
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
    public static func command(input: String, modifiers: SceneKeyModifiers) -> PolarKeyCommand? {
        SceneKeyBinding<PolarKeyCommand>.command(in: bindings, input: input, modifiers: modifiers)
    }

    /// Every dial of `level` in Tab order (FR-R03G0906-007): lens order, and petals, amplitude, twist within a lens;
    /// fixed dials included (a step on one answers with its cue and text). Cycle it with
    /// `SceneSelectionCycle.next(count:current:forward:)` over its indices.
    ///
    /// Range: 3 · lenses entries (at most 12). Cost: O(lenses). Deterministic.
    public static func dials(_ level: PolarWaveglassLevel) -> [PolarVariable] {
        var list: [PolarVariable] = []
        list.reserveCapacity(level.lenses.count * dialOrder.count)
        for lens in level.lenses.indices {
            for dial in dialOrder { list.append(PolarVariable(lens: lens, dial: dial)) }
        }
        return list
    }

    // MARK: - Accessibility controls

    /// The accessibility controls (FR-R03G0906-008, data-model.md §Accessibility elements), in this order:
    ///   - per lens i, in ``dials(_:)`` order: id `PolarWaveglassPicking.id(.dial(v))` (100 + 10 i + d, d 0 twist,
    ///     1 petals, 2 amplitude), label ``dialLabel(_:)``, value ``dialValue(_:level:setting:)``, `.adjustable`
    ///     (a fixed dial too: an adjustment answers with its cue and text);
    ///   - per crest c of the snapshot's rim: id 20 + c, label ``crestLabel(_:snapshot:)``, value
    ///     ``crestValue(_:snapshot:level:)``, `.staticElement`;
    ///   - per gate g: id 200 + g, label ``gateLabel(_:)``, value ``gateValue(_:snapshot:)``, `.staticElement`;
    ///   - per shard s: id 300 + s, label ``shardLabel(_:)``, value ``shardValue(_:snapshot:)``, `.staticElement`.
    /// Every control has the actions "Undo", "Redo", "Restart", "Check". The dial values read the snapshot's setting
    /// when the snapshot is of `level`; otherwise the play's setting when the play is of `level` (else the level's
    /// start setting), and no crest, gate or shard element is listed (a snapshot of another level has none of this
    /// level's). The shared "Reset view" is the scene container's own element, not listed here.
    ///
    /// Range: at most 12 + 12 + 12 + 24 controls. Cost: O(lenses + crests · gates + gates + shards) plus one level
    /// fingerprint. Deterministic.
    public static func controls(level: PolarWaveglassLevel, play: PolarWaveglassPlay,
                                snapshot: PolarSceneSnapshot) -> [ObjectControl] {
        let shared: [String] = SceneHistoryCommand.actionNames
        let ofLevel: Bool = snapshot.levelFingerprint == level.fingerprint
        let shown: PolarSetting
        if ofLevel {
            shown = snapshot.setting
        } else {
            shown = play.level == level ? play.setting : level.startSetting
        }
        var list: [ObjectControl] = []
        for variable in dials(level) {
            if let control = try? ObjectControl(id: PolarWaveglassPicking.id(.dial(variable)),
                                                label: dialLabel(variable),
                                                value: dialValue(variable, level: level, setting: shown),
                                                kind: .adjustable, actions: shared) {
                list.append(control)
            }
        }
        guard ofLevel else { return list }
        let beads: [Float] = WaveglassStateUniforms(snapshot: snapshot, level: level).beads
        for crest in snapshot.rim.crests.indices where crest < WaveglassStateUniforms.maxBeads {
            if let control = try? ObjectControl(id: PolarWaveglassPicking.id(.crest(crest)),
                                                label: crestLabel(crest, snapshot: snapshot),
                                                value: crestValue(crest, snapshot: snapshot, beads: beads),
                                                kind: .staticElement, actions: shared) {
                list.append(control)
            }
        }
        for gate in snapshot.gates.indices {
            if let control = try? ObjectControl(id: PolarWaveglassPicking.id(.gate(gate)), label: gateLabel(gate),
                                                value: gateValue(gate, snapshot: snapshot),
                                                kind: .staticElement, actions: shared,
                                                hint: gateHint(gate, snapshot: snapshot)) {
                list.append(control)
            }
        }
        for shard in snapshot.shards.indices {
            if let control = try? ObjectControl(id: PolarWaveglassPicking.id(.shard(shard)), label: shardLabel(shard),
                                                value: shardValue(shard, snapshot: snapshot),
                                                kind: .staticElement, actions: shared) {
                list.append(control)
            }
        }
        return list
    }

    // MARK: - Dials

    /// The label of a dial (FR-R03G0906-008): "Lens <i + 1> twist", "Lens <i + 1> petals" or "Lens <i + 1>
    /// amplitude".
    ///
    /// Range: any variable. Cost: O(1). Deterministic.
    public static func dialLabel(_ variable: PolarVariable) -> String {
        "Lens \(variable.lens + 1) " + variable.dial.rawValue
    }

    /// The value of a dial at `setting` (FR-R03G0906-004), groups joined by ", ":
    ///   - twist: "<t>, <15 t>°", then "adjustable" or "fixed";
    ///   - petals: "<p>", then "<k> of <n>" (k the value's 1-based place in the n allowed petal counts) when
    ///     adjustable, else "fixed";
    ///   - amplitude: "<a>", then "<k> of <n>" or "fixed".
    /// A lens outside the level or a setting without one entry per lens gives "".
    ///
    /// Examples: "3, 45°, adjustable"; "4, 2 of 3"; "2, fixed".
    ///
    /// Range: any variable and setting. Cost: O(|allowed|). Deterministic.
    public static func dialValue(_ variable: PolarVariable, level: PolarWaveglassLevel,
                                 setting: PolarSetting) -> String {
        let index: Int = variable.lens
        guard index >= 0, index < level.lenses.count, hasShape(level, setting) else { return "" }
        let lens: PolarWaveglassLevel.Lens = level.lenses[index]
        switch variable.dial {
        case .twist:
            let twist: Int = setting.twists[index]
            return "\(twist), " + degrees(twist) + ", " + (lens.twistAdjustable ? "adjustable" : "fixed")
        case .petals:
            return listValue(setting.petals[index], allowed: lens.allowedPetals)
        case .amplitude:
            return listValue(setting.amplitudes[index], allowed: lens.allowedAmplitudes)
        }
    }

    /// The announced reading of a dial (FR-R03G0906-004): ``dialLabel(_:)``, " ", then
    /// ``dialValue(_:level:setting:)``; "" when the value is "".
    ///
    /// Example: "Lens 1 twist 3, 45°, adjustable".
    ///
    /// Range: any variable and setting. Cost: O(|allowed|). Deterministic.
    public static func dialReading(_ variable: PolarVariable, level: PolarWaveglassLevel,
                                   setting: PolarSetting) -> String {
        let value: String = dialValue(variable, level: level, setting: setting)
        return value.isEmpty ? "" : dialLabel(variable) + " " + value
    }

    /// The text of a blocked drag or adjustment of a fixed dial, equal to the rules' `fixedDial` refusal text
    /// (User Story 2): "Lens <i + 1>'s twist is fixed", "Lens <i + 1>'s petals are fixed" or "Lens <i + 1>'s
    /// amplitude is fixed".
    ///
    /// Range: any variable. Cost: O(1). Deterministic.
    public static func blockedText(_ variable: PolarVariable) -> String {
        let head: String = "Lens \(variable.lens + 1)'s "
        switch variable.dial {
        case .twist: return head + "twist is fixed"
        case .petals: return head + "petals are fixed"
        case .amplitude: return head + "amplitude is fixed"
        }
    }

    // MARK: - Crests, gates, shards and the rim

    /// The label of crest `crest` (FR-R03G0906-008): "Crest at spoke <s>", s its spoke in the snapshot's rim;
    /// "Crest" for an index outside the rim's crests.
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func crestLabel(_ crest: Int, snapshot: PolarSceneSnapshot) -> String {
        guard crest >= 0, crest < snapshot.rim.crests.count else { return "Crest" }
        return "Crest at spoke \(snapshot.rim.crests[crest])"
    }

    /// The value of crest `crest` (FR-R03G0906-004, research D10): "<15 s>°: radius <r>, " then the state of its
    /// bead in `WaveglassStateUniforms(snapshot:level:)` — the drawn state:
    ///   - held (0): "held by gate <g + 1> (<lo> to <hi>)";
    ///   - misplaced (1): "misplaced, gate <g + 1> wants <lo> to <hi>";
    ///   - stray (2): "stray, no gate here";
    /// g the first gate record on the crest's spoke. An index outside the rim's crests or the 12 bead slots gives "".
    ///
    /// Example: "90°: radius 84, held by gate 1 (80 to 88)".
    ///
    /// Range: any index. Cost: O(24 + crests · gates + gates + shards + lenses) for the uniforms. Deterministic.
    public static func crestValue(_ crest: Int, snapshot: PolarSceneSnapshot, level: PolarWaveglassLevel) -> String {
        crestValue(crest, snapshot: snapshot, beads: WaveglassStateUniforms(snapshot: snapshot, level: level).beads)
    }

    /// The announced reading of crest `crest`: ``crestLabel(_:snapshot:)``, ", ", then
    /// ``crestValue(_:snapshot:level:)``; "" when the value is "".
    ///
    /// Example: "Crest at spoke 6, 90°: radius 84, held by gate 1 (80 to 88)".
    ///
    /// Range: any index. Cost: as ``crestValue(_:snapshot:level:)``. Deterministic.
    public static func crestReading(_ crest: Int, snapshot: PolarSceneSnapshot,
                                    level: PolarWaveglassLevel) -> String {
        let value: String = crestValue(crest, snapshot: snapshot, level: level)
        return value.isEmpty ? "" : crestLabel(crest, snapshot: snapshot) + ", " + value
    }

    /// The label of gate `gate` (FR-R03G0906-008): "Gate <g + 1>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func gateLabel(_ gate: Int) -> String {
        "Gate \(gate + 1)"
    }

    /// The value of gate `gate` from its snapshot record (FR-R03G0906-004, research D10): "at spoke <s>, <15 s>°,
    /// window <lo> to <hi>, " then "holds, crest radius <r>" (`holds`), "no crest here, radius <r>" (no `crest`) or
    /// "crest radius <r> is outside" (a crest outside the window), r the rim radius on the gate's spoke. An index
    /// outside the snapshot's gates gives "".
    ///
    /// Example: "at spoke 6, 90°, window 80 to 88, holds, crest radius 84".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func gateValue(_ gate: Int, snapshot: PolarSceneSnapshot) -> String {
        guard gate >= 0, gate < snapshot.gates.count else { return "" }
        let record: PolarGateRecord = snapshot.gates[gate]
        let state: String
        if record.holds {
            state = "holds, crest radius \(record.radius)"
        } else if !record.crest {
            state = "no crest here, radius \(record.radius)"
        } else {
            state = "crest radius \(record.radius) is outside"
        }
        return "at spoke \(record.spoke), " + degrees(record.spoke) + ", window \(record.lo) to \(record.hi), "
            + state
    }

    /// The announced reading of gate `gate`: ``gateLabel(_:)``, " ", then ``gateValue(_:snapshot:)``; "" when the
    /// value is "".
    ///
    /// Example: "Gate 1 at spoke 6, 90°, window 80 to 88, holds, crest radius 84".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func gateReading(_ gate: Int, snapshot: PolarSceneSnapshot) -> String {
        let value: String = gateValue(gate, snapshot: snapshot)
        return value.isEmpty ? "" : gateLabel(gate) + " " + value
    }

    /// The spoken hint of gate `gate` (FR-R03G0907-009, research D11), carried as the gate element's
    /// `ObjectControl.hint` so its value and ``gateReading(_:snapshot:)`` stay as R03-G09-06 announced them: nil for a
    /// gate that holds or an index outside the snapshot's gates; "Needs a crest on this spoke." with no crest on the
    /// gate's spoke; "Raise the crest by <lo − r>." for a crest at radius r below the window; "Lower the crest by
    /// <r − hi>." for one above it.
    ///
    /// Example: a window 80 to 88 and a crest at radius 92 give "Lower the crest by 4.".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func gateHint(_ gate: Int, snapshot: PolarSceneSnapshot) -> String? {
        guard gate >= 0, gate < snapshot.gates.count else { return nil }
        let record: PolarGateRecord = snapshot.gates[gate]
        if record.holds { return nil }
        if !record.crest { return "Needs a crest on this spoke." }
        if record.radius < record.lo { return "Raise the crest by \(record.lo - record.radius)." }
        if record.radius > record.hi { return "Lower the crest by \(record.radius - record.hi)." }
        return nil
    }

    /// The label of shard `shard` (FR-R03G0906-008): "Shard <s + 1>".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func shardLabel(_ shard: Int) -> String {
        "Shard \(shard + 1)"
    }

    /// The value of shard `shard` from its snapshot record (FR-R03G0906-004, research D10): "spokes <a> to <b>,
    /// band <lo> to <hi>, " then "clear" or "crossed, the rim sweeps <low> to <high>" (`crossed`, `low`, `high`),
    /// a the shard's sector and b = (a + 1) mod 24. An index outside the snapshot's shards gives "".
    ///
    /// Example: "spokes 3 to 4, band 90 to 100, crossed, the rim sweeps 70 to 95".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func shardValue(_ shard: Int, snapshot: PolarSceneSnapshot) -> String {
        guard shard >= 0, shard < snapshot.shards.count else { return "" }
        let record: PolarShardRecord = snapshot.shards[shard]
        let next: Int = (record.sector + 1) % PolarWaveglassLevel.spokes
        let state: String = record.crossed ? "crossed, the rim sweeps \(record.low) to \(record.high)" : "clear"
        return "spokes \(record.sector) to \(next), band \(record.lo) to \(record.hi), " + state
    }

    /// The announced reading of shard `shard`: ``shardLabel(_:)``, ", ", then ``shardValue(_:snapshot:)``; "" when
    /// the value is "".
    ///
    /// Example: "Shard 1, spokes 3 to 4, band 90 to 100, clear".
    ///
    /// Range: any index. Cost: O(1). Deterministic.
    public static func shardReading(_ shard: Int, snapshot: PolarSceneSnapshot) -> String {
        let value: String = shardValue(shard, snapshot: snapshot)
        return value.isEmpty ? "" : shardLabel(shard) + ", " + value
    }

    /// The reading of the rim tube at spoke `spoke` (FR-R03G0906-004; read, never selected): "Rim at spoke <s>,
    /// <15 s>°: radius <r>", r the snapshot's rim radius; "" for a spoke outside the snapshot's radii.
    ///
    /// Example: "Rim at spoke 7, 105°: radius 61".
    ///
    /// Range: any spoke. Cost: O(1). Deterministic.
    public static func spokeText(_ spoke: Int, snapshot: PolarSceneSnapshot) -> String {
        guard spoke >= 0, spoke < snapshot.rim.radii.count else { return "" }
        return "Rim at spoke \(spoke), " + degrees(spoke) + ": radius \(snapshot.rim.radii[spoke])"
    }

    // MARK: - Refusal, commit and ended texts

    /// The announcement of a refusal (the spec's fixed table), or nil for `staleTick` (a caller timing fault):
    ///   - levelEnded: ``endedText(_:)`` of the play's outcome;
    ///   - unknownControl, badDirection: `SceneAnnouncements.notPossible`;
    ///   - fixedDial: ``blockedText(_:)`` of the action's dial (without a dial of the play's level, the shared "not
    ///     possible" text);
    ///   - budgetExhausted: `SceneAnnouncements.noMovesLeft`; nothingToUndo, nothingToRedo: the shared texts.
    ///
    /// Range: every reason. Cost: O(|control|). Deterministic.
    public static func refusalText(_ reason: ActionRejected.Reason, action: PolarWaveglassAction?,
                                   play: PolarWaveglassPlay) -> String? {
        switch reason {
        case .levelEnded:
            return endedText(play.outcome)
        case .staleTick:
            return nil
        case .unknownControl, .badDirection:
            return SceneAnnouncements.notPossible
        case .fixedDial:
            guard case .step(let control, _, _)? = action, let variable = PolarVariable(controlID: control),
                  variable.lens >= 0, variable.lens < play.level.lenses.count else {
                return SceneAnnouncements.notPossible
            }
            return blockedText(variable)
        case .budgetExhausted:
            return SceneAnnouncements.noMovesLeft
        case .nothingToUndo:
            return SceneAnnouncements.nothingToUndo
        case .nothingToRedo:
            return SceneAnnouncements.nothingToRedo
        }
    }

    /// The announcement after an accepted commit (spec §After an accepted action): solved → the shared solved text;
    /// impossible → "No setting solves this iris"; a failed commit by its judgement:
    ///   - gateMissed: "Not solved yet — no crest at gate <g + 1>";
    ///   - crestOutsideWindow: "Not solved yet — the crest at gate <g + 1> has radius <r>, outside <lo> to <hi>"
    ///     (the window from `level`; a gate outside the level reads "…, outside its window");
    ///   - strayCrest: "Not solved yet — a stray crest at spoke <s>, radius <r>";
    ///   - shardCrossed: "Not solved yet — the rim crosses shard <s + 1> from <low> to <high>";
    /// open → nil. A failed commit judged solved or impossible (which the rules never give) reads as solved or
    /// impossible.
    ///
    /// Range: every outcome. Cost: O(1). Deterministic.
    public static func commitText(_ outcome: PolarWaveglassPlay.Outcome, level: PolarWaveglassLevel) -> String? {
        let head: String = "Not solved yet " + dash + " "
        switch outcome {
        case .open:
            return nil
        case .solved, .failedCommit(.solved):
            return SceneAnnouncements.solved
        case .impossible, .failedCommit(.impossible):
            return impossibleText
        case .failedCommit(.gateMissed(let gate)):
            return head + "no crest at gate \(gate + 1)"
        case .failedCommit(.crestOutsideWindow(let gate, let radius)):
            let start: String = head + "the crest at gate \(gate + 1) has radius \(radius), outside "
            guard gate >= 0, gate < level.gates.count else { return start + "its window" }
            return start + "\(level.gates[gate].lo) to \(level.gates[gate].hi)"
        case .failedCommit(.strayCrest(let spoke, let radius)):
            return head + "a stray crest at spoke \(spoke), radius \(radius)"
        case .failedCommit(.shardCrossed(let shard, let low, let high)):
            return head + "the rim crosses shard \(shard + 1) from \(low) to \(high)"
        }
    }

    /// The ended-level text: "No setting solves this iris" for an impossible play; otherwise the shared
    /// `SceneAnnouncements.levelEnded(failed: false)` (Polar Waveglass has no failed ending: a spent budget leaves
    /// play open).
    ///
    /// Range: every outcome. Cost: O(1). Deterministic.
    public static func endedText(_ outcome: PolarWaveglassPlay.Outcome) -> String {
        switch outcome {
        case .impossible: return impossibleText
        case .open, .failedCommit, .solved: return SceneAnnouncements.levelEnded(failed: false)
        }
    }

    // MARK: - Helpers

    /// "<15 s>°" for spoke or twist `steps`: forwards to `PolarGuideFeedback.degrees(_:)`, the one owner of the degree
    /// words (R03-G09-07, research D11). Cost: O(digits).
    static func degrees(_ steps: Int) -> String {
        PolarGuideFeedback.degrees(steps)
    }

    /// "<value>, <k> of <n>" (k the 1-based place of `value` in `allowed`) for a list of more than one entry, else
    /// "<value>, fixed". A value outside the list reads place 1 (never shown: settings of a level hold listed values).
    /// Cost: O(|allowed|).
    static func listValue(_ value: Int, allowed: [Int]) -> String {
        guard allowed.count > 1 else { return "\(value), fixed" }
        let place: Int = (allowed.firstIndex(of: value) ?? 0) + 1
        return "\(value), \(place) of \(allowed.count)"
    }

    /// Whether `setting` holds one entry per lens in each list. Cost: O(1).
    static func hasShape(_ level: PolarWaveglassLevel, _ setting: PolarSetting) -> Bool {
        let count: Int = level.lenses.count
        return setting.petals.count == count && setting.amplitudes.count == count && setting.twists.count == count
    }

    /// ``crestValue(_:snapshot:level:)`` from precomputed bead states (the controls build the uniforms once).
    /// Cost: O(gates).
    static func crestValue(_ crest: Int, snapshot: PolarSceneSnapshot, beads: [Float]) -> String {
        guard crest >= 0, crest < snapshot.rim.crests.count, crest < beads.count else { return "" }
        let spoke: Int = snapshot.rim.crests[crest]
        guard spoke >= 0, spoke < snapshot.rim.radii.count else { return "" }
        let head: String = degrees(spoke) + ": radius \(snapshot.rim.radii[spoke]), "
        guard beads[crest] != WaveglassStateUniforms.stray,
              let record = snapshot.gates.first(where: { $0.spoke == spoke }) else {
            return head + "stray, no gate here"
        }
        if beads[crest] == WaveglassStateUniforms.held {
            return head + "held by gate \(record.gate + 1) (\(record.lo) to \(record.hi))"
        }
        return head + "misplaced, gate \(record.gate + 1) wants \(record.lo) to \(record.hi)"
    }
}

extension PolarWaveglassInteraction {
    // MARK: - Commands

    /// Applies one keyboard or accessibility command with the play, the scene snapshot of its setting and the
    /// caller's tick for any action (FR-R03G0906-007; see ``PolarKeyCommand`` for each kind).
    ///
    /// A selection command selects (discarding a pending step on another dial) and announces the part's reading:
    /// dials cycle over ``PolarWaveglassInputMap/dials(_:)``, crests over the snapshot's crests (none with a snapshot
    /// of another level), gates and shards over the level's, all through `SceneSelectionCycle` (from nothing of the
    /// kind selected, the first or the last). `.step(direction: k)` steps the selected dial: with no dial selected it
    /// announces "Select a dial first"; on a fixed dial it gives the `lockDial` cue and
    /// ``PolarWaveglassInputMap/blockedText(_:)`` and sends nothing; with a play of another level it does nothing;
    /// while the level is solved or impossible it announces the ended-level text; otherwise it sends the one action of
    /// ``commitAction(_:count:level:setting:tick:)`` (nothing for a direction other than ±1). Undo, redo, restart and
    /// check discard the pending step and send their action. Reset view returns the orbit to the authored view of the
    /// framed aspect (camera changed when it had moved).
    ///
    /// Every command first ends a sweep or press in progress (`TwistControlSession.endForCommand()`): its pending
    /// count is discarded and the finger's release sends nothing; a camera drag or pinch goes on.
    ///
    /// Range: any command; `tick` ≥ 0 is expected. Cost: O(lenses · |allowed|) for the board checks plus one reading.
    /// Deterministic.
    public mutating func command(_ command: PolarKeyCommand, play: PolarWaveglassPlay, snapshot: PolarSceneSnapshot,
                                 tick: Int) -> PolarInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: a command ends the sweep; its release sends nothing
        lastState = play
        lastTick = tick
        let shown: PolarSetting = shownSetting(play)
        switch command {
        case .nextDial, .previousDial:
            let order: [PolarVariable] = PolarWaveglassInputMap.dials(level)
            var current: Int? = nil
            if case .dial(let variable) = selection { current = order.firstIndex(of: variable) }
            guard let next = SceneSelectionCycle.next(count: order.count, current: current,
                                                      forward: command == .nextDial) else { return output() }
            return read(.dial(order[next]), setting: shown, snapshot: snapshot)
        case .nextCrest, .previousCrest:
            var current: Int? = nil
            if case .crest(let crest) = selection { current = crest }
            let count: Int = belongs(snapshot) ? snapshot.rim.crests.count : 0
            guard let next = SceneSelectionCycle.next(count: count, current: current,
                                                      forward: command == .nextCrest) else { return output() }
            return read(.crest(next), setting: shown, snapshot: snapshot)
        case .nextGate, .previousGate:
            var current: Int? = nil
            if case .gate(let gate) = selection { current = gate }
            guard let next = SceneSelectionCycle.next(count: level.gates.count, current: current,
                                                      forward: command == .nextGate) else { return output() }
            return read(.gate(next), setting: shown, snapshot: snapshot)
        case .nextShard, .previousShard:
            var current: Int? = nil
            if case .shard(let shard) = selection { current = shard }
            guard let next = SceneSelectionCycle.next(count: level.shards.count, current: current,
                                                      forward: command == .nextShard) else { return output() }
            return read(.shard(next), setting: shown, snapshot: snapshot)
        case .step(let direction):
            guard case .dial(let variable) = selection, PolarWaveglassPicking.isDial(variable, level: level) else {
                return output(feedback: [.announce(PolarWaveglassInputMap.selectDialFirst)])
            }
            if PolarWaveglassPicking.isFixed(variable, level: level) {
                return output(feedback: blockedFeedback(variable))
            }
            guard consistent(play) else { return output() }
            if play.outcome.hasEnded {
                return output(feedback: [.announce(PolarWaveglassInputMap.endedText(play.outcome))])
            }
            pending = nil
            guard let action = Self.commitAction(variable, count: direction, level: level, setting: play.setting,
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

    /// Performs an accessibility action on element `id` (dial 100 + 10 i + d, crest 20 + c, gate 200 + g, shard
    /// 300 + s; data-model.md §Accessibility elements): a named action ("Undo", "Redo", "Restart", "Check") and the
    /// container's reset view go through ``command(_:play:snapshot:tick:)`` by the shared
    /// `SceneHistoryCommandMap.command(for:)`; activate on a dial, crest, gate or shard selects it and announces its
    /// reading; increment and decrement on a dial element select that dial and go through
    /// ``command(_:play:snapshot:tick:)`` as `.step(direction: +1)` and `−1`, so a fixed dial answers with its cue and
    /// text. Any other action or id (the tube included) changes nothing.
    ///
    /// The action first ends a sweep or press in progress, as every command does.
    ///
    /// Range: any action and id. Cost: as ``command(_:play:snapshot:tick:)``, plus O(lenses) to name a dial.
    /// Deterministic.
    public mutating func accessibility(_ action: ControlAction, control id: Int, play: PolarWaveglassPlay,
                                       snapshot: PolarSceneSnapshot, tick: Int) -> PolarInteractionOutput {
        session.endForCommand() // R03-G17-06 lift L5: before anything is selected; again in `command`: no effect
        lastState = play
        lastTick = tick
        if let next = PolarWaveglassInputMap.history.command(for: action) {
            return command(next, play: play, snapshot: snapshot, tick: tick)
        }
        switch action {
        case .activate:
            let shown: PolarSetting = shownSetting(play)
            if let variable = elementDial(id) { return read(.dial(variable), setting: shown, snapshot: snapshot) }
            let crest: Int = id - PolarWaveglassPicking.crestBase
            if crest >= 0, crest < PolarWaveglassPicking.lensBase - PolarWaveglassPicking.crestBase,
               belongs(snapshot), crest < snapshot.rim.crests.count {
                return read(.crest(crest), setting: shown, snapshot: snapshot)
            }
            let gate: Int = id - PolarWaveglassPicking.gateBase
            if gate >= 0, gate < level.gates.count { return read(.gate(gate), setting: shown, snapshot: snapshot) }
            let shard: Int = id - PolarWaveglassPicking.shardBase
            if shard >= 0, shard < level.shards.count {
                return read(.shard(shard), setting: shown, snapshot: snapshot)
            }
            return output()
        case .increment, .decrement:
            guard let variable = elementDial(id) else { return output() }
            if selection != .dial(variable) { choose(.dial(variable)) }
            return command(.step(direction: action == .increment ? 1 : -1), play: play, snapshot: snapshot,
                           tick: tick)
        case .named, .resetView:
            return output()
        }
    }

    /// The dial of accessibility element `id`: the dial of the level whose `PolarWaveglassPicking.id(.dial(v))` is
    /// `id`, nil otherwise. Cost: O(lenses). Deterministic.
    func elementDial(_ id: Int) -> PolarVariable? {
        PolarWaveglassInputMap.dials(level).first { PolarWaveglassPicking.id(.dial($0)) == id }
    }
}
