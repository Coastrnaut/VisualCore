// PhotonOrchardField — feature R03-G17-01 T-R03G1701-011 (FR-R03G1701-004 … 007, 010, 011; SC-R03G1701-004, 008;
// spec decisions 1 … 7; research S3, S4, S6; contract
// specs/r03-g17-01-domain-rules-normalized-action-cont/contracts/photon-orchard-core.md). The exact orchard of a level
// at a setting: every beam traced cell by cell with the shared `GridPoint.stepped(along:)` and
// `GridPoint.isInside(size:)` along the shared `LatticeAxis`, every hue transfer by the shared `HueStep.adding`, the
// readout, the judgement (dark and bruised fruits, lost beams), its prefix-sound constraint form for `ProductSearch`
// and `RefutationChecker`, the search variables, the prism turns as the shared `DialTurn` (direction steps through
// `LatticeAxis.turned(by:)`), the prism ids, the readout hash, the judgement digest (`ReachableDigest`) and short text
// descriptions. CPU integer truth only; the renderer portrays it.
//
// Beams (decisions 1 … 4; FR-R03G1701-005): a beam starts at its emitter's cell with its direction and hue and
// repeats: step one cell along its direction (a nil step or a cell outside the lattice ends it `out`); an empty cell
// is passed; a leaf ends it `leaf`, an emitter (its own included) `emitter`, a fruit `fruit(i)` (it arrives with its
// hue); a prism sets hue = hue.adding(shift) and direction = the prism's direction at the setting, records that hue,
// and ends the beam `loop` when the key (prism, direction, hue) was seen before on this beam. The path lists every cell
// entered, ending with the cell where the beam ends (empty when it leaves the lattice at once). A setting shorter than
// the prisms reads the level's start direction for every missing entry; extra entries are ignored; every direction is
// taken modulo 6 (`RingTurns.wrapped`), so no setting traps.
//
// Fruits and judgement: a fruit is dark when no beam arrives, ripe when beams arrive and all carry its target hue,
// bruised otherwise. `judge` reports `impossible` on a `certifiedImpossible` level, before the field; otherwise (and
// always in `physicalJudge`) solved when every fruit is ripe and no beam is lost, else unripe(dark:, bruised:, lost:),
// each list ascending.
//
// Constraint form (FR-R03G1701-007; research S4): the variables are the turnable prisms in order, each domain the 6
// directions. `prefix` gives the variables' values in order; a value outside 0 … 5 leaves its variable undecided and
// entries past the variable count are ignored. A beam is decided when its trace ends without entering an undecided
// prism (pinned and decided prisms are followed); a decided trace never changes when more variables are fixed. Only
// decided beams are judged: constraint 0 a decided lost beam, 1 a decided beam arriving at a fruit with another hue
// than its target, 2 a dark fruit once every beam is decided. `firstViolation` reports the smallest and is nil when
// nothing decided fails, so on a full prefix it is nil exactly when the setting solves. `certifiedImpossible` is not a
// constraint.
//
// Turns (FR-R03G1701-010): control k is prism k. `turns` lists (k, +1), (k, −1) for each turnable prism k in order.
// `turned` refuses (nil) exactly what play refuses on the setting: a prism outside the level, a pinned prism, a
// direction other than ±1, a setting that does not hold one direction per prism.
//
// Prism ids: "p<k>" for every prism k in 0 … n − 1 (pinned included), k a canonical decimal (no sign, no leading zero;
// `CurriculumText.canonicalInteger`).
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "orchard <sx>,<sy>,<sz>" + LF + "beams " + every beam
// "<e>:<number of cells entered>><end text>h<final hue>" joined by ";" + LF + "fruits " + every fruit
// "<i>:h<target><r|d|b>[<arriving hues joined by ,>]" joined by ";" + LF + "prisms " + every prism
// "<i>:d<direction>s<shift>" (+ "#" when pinned) joined by ";" + LF + "judgement " + the physical judgement's
// canonical text + LF. End texts: "f<i>", "out", "leaf", "emitter", "loop". Example (the fixture's start):
// "orchard 4,3,2\nbeams 0:4>emitterh3;1:2>f0h7\nfruits 0:h8b[7];1:h8d[]\nprisms 0:d3s3;1:d0s5;2:d0s2;3:d3s1#\n
// judgement unripe:1:0:0\n" (the last line break of this comment is not part of the text).
//
// Digest: `ReachableDigest` from the start setting, successors the ``PhotonOrchardField/turns(_:_:)`` of each setting
// applied in order, one line per setting "<line> <judge canonicalText>" + LF; nil above 4,096 settings (never for a
// checked level, which has at most 1,296; every setting is reachable, so the reachable and the possible settings
// agree).

import VisualCoreMath
import VisualCoreSimulation

/// A setting of the orchard: the direction of every prism, one raw `LatticeAxis` value 0 … 5 per prism in prism order
/// (pinned prisms keep the level's values).
///
/// Range (for settings of a level): one direction 0 … 5 per prism. The field never traps on other values. Encodes as
/// {"directions": […]}. Cost: O(prisms). Deterministic.
public struct PhotonSetting: Sendable, Hashable, Codable {
    /// One raw direction per prism, in prism order.
    public var directions: [Int]

    /// The setting of `directions`, unchecked. Cost: O(prisms).
    public init(directions: [Int]) {
        self.directions = directions
    }

    /// The canonical text line for digests: the directions joined by "," (for example "3,0,0,3"); "" for no prism.
    /// Cost: O(prisms). Deterministic.
    public var line: String {
        CurriculumText.joined(directions)
    }
}

/// How a beam ends: arriving at a fruit, or lost (out of the lattice, at a leaf, at an emitter or in a loop).
///
/// Cost: O(1) per member. Deterministic.
public enum BeamEnd: Sendable, Hashable {
    /// The beam arrives at fruit `index` with its final hue.
    case fruit(Int)
    /// The beam leaves the lattice (lost).
    case out
    /// The beam reaches a leaf (lost).
    case leaf
    /// The beam reaches an emitter, its own included (lost).
    case emitter
    /// The beam would leave a prism along the same direction with the same hue a second time (lost).
    case loop

    /// Whether the beam is lost: every end but a fruit. Cost: O(1).
    public var isLost: Bool {
        if case .fruit = self { return false }
        return true
    }

    /// The stable text: "f<i>" for a fruit, else "out", "leaf", "emitter" or "loop". Cost: O(1). Deterministic.
    public var text: String {
        switch self {
        case let .fruit(index): return "f\(index)"
        case .out: return "out"
        case .leaf: return "leaf"
        case .emitter: return "emitter"
        case .loop: return "loop"
        }
    }
}

/// The trace of one beam at a setting.
///
/// Range: at most 576 prism entries and 2,885 cells on a checked level. Cost: O(1) per member. Deterministic.
public struct BeamReadout: Sendable, Hashable {
    /// The emitter the beam comes from.
    public let emitter: Int
    /// Every cell the beam enters, in order, ending with the cell where it ends; empty when it leaves the lattice at
    /// once.
    public let path: [GridPoint]
    /// The beam's hue after each prism it enters, in order (one entry per prism entry, the looping entry included).
    public let hues: [HueStep]
    /// The beam's hue when it ends (its emitter's hue when it enters no prism).
    public let finalHue: HueStep
    /// How the beam ends.
    public let end: BeamEnd

    /// The readout of a beam, unchecked. Cost: O(1).
    public init(emitter: Int, path: [GridPoint], hues: [HueStep], finalHue: HueStep, end: BeamEnd) {
        self.emitter = emitter
        self.path = path
        self.hues = hues
        self.finalHue = finalHue
        self.end = end
    }
}

/// The state of a fruit: ripe (beams arrive, all of its hue), dark (none arrives) or bruised (another hue arrives).
///
/// Cost: O(1) per member. Deterministic.
public enum FruitState: Sendable, Hashable {
    /// At least one beam arrives and every arriving beam carries the target hue.
    case ripe
    /// No beam arrives.
    case dark
    /// A beam of another hue than the target arrives (even beside one of the target hue).
    case bruised
}

/// What one fruit shows at a setting.
///
/// Cost: O(1) per member. Deterministic.
public struct FruitReadout: Sendable, Hashable {
    /// The fruit's target hue.
    public let target: HueStep
    /// The colour-free glyph of ``target``.
    public let glyph: HueGlyph
    /// The hues of the beams arriving, in emitter order.
    public let arrivals: [HueStep]
    /// The fruit's state.
    public let state: FruitState

    /// The readout of a fruit, unchecked. Cost: O(1).
    public init(target: HueStep, glyph: HueGlyph, arrivals: [HueStep], state: FruitState) {
        self.target = target
        self.glyph = glyph
        self.arrivals = arrivals
        self.state = state
    }
}

/// What one prism shows at a setting.
///
/// Cost: O(1) per member. Deterministic.
public struct PrismReadout: Sendable, Hashable {
    /// The prism's direction at the setting.
    public let direction: LatticeAxis
    /// The prism's hue shift, 0 … 11.
    public let shift: Int
    /// Whether the prism is pinned (never turns).
    public let isPinned: Bool

    /// The readout of a prism, unchecked. Cost: O(1).
    public init(direction: LatticeAxis, shift: Int, isPinned: Bool) {
        self.direction = direction
        self.shift = shift
        self.isPinned = isPinned
    }
}

/// What the orchard shows at a setting: every beam, every fruit and every prism.
///
/// Cost: O(1) per member. Deterministic.
public struct PhotonReadout: Sendable, Equatable {
    /// Every beam in emitter order.
    public let beams: [BeamReadout]
    /// Every fruit in fruit order.
    public let fruits: [FruitReadout]
    /// Every prism in prism order.
    public let prisms: [PrismReadout]

    /// The readout of `beams`, `fruits` and `prisms`, unchecked. Cost: O(1).
    public init(beams: [BeamReadout], fruits: [FruitReadout], prisms: [PrismReadout]) {
        self.beams = beams
        self.fruits = fruits
        self.prisms = prisms
    }
}

/// The verdict on a setting: solved, the wrong fruits and lost beams, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum PhotonJudgement: Sendable, Hashable {
    /// Every fruit is ripe and no beam is lost.
    case solved
    /// `dark`: the fruits no beam reaches; `bruised`: the fruits a beam of another hue reaches; `lost`: the emitters
    /// whose beam is lost. Each ascending, not all empty.
    case unripe(dark: [Int], bruised: [Int], lost: [Int])
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "impossible" or "unripe:" + the dark fruits joined by "," + ":" + the bruised
    /// fruits + ":" + the lost beams (an empty list is empty text, for example "unripe:1:0:0" or "unripe:::0").
    /// Cost: O(fruits + beams). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .unripe(dark, bruised, lost):
            let first: String = "unripe:" + CurriculumText.joined(dark)
            let second: String = ":" + CurriculumText.joined(bruised)
            return first + second + ":" + CurriculumText.joined(lost)
        case .impossible:
            return "impossible"
        }
    }
}

/// The exact orchard and judgement of a Photon Orchard level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum PhotonOrchardField {
    /// The number of constraints of the constraint form: 0 a lost beam, 1 a wrong hue at a fruit, 2 a dark fruit.
    static let constraints: Int = 3

    /// The size of every variable's domain: 6, the prism's direction (`LatticeAxis` raw values 0 … 5).
    public static let domainSize: Int = 6

    /// The trace of emitter `emitter`'s beam at `setting` (see the file header). For an index outside the emitters,
    /// an empty `out` beam of hue 0.
    ///
    /// Cost: O(cells walked), at most 2,885 steps on a checked level, plus O(objects) for the cell map.
    /// Deterministic; never traps.
    public static func trace(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, emitter: Int) -> BeamReadout {
        let axes: [LatticeAxis] = normalized(level, setting)
        return walk(level, axes, emitter: emitter, objects: level.objectMap(), decided: nil).beam
    }

    /// The readout: every beam (path, hues, final hue, end), every fruit (target, glyph, arrivals, state) and every
    /// prism (direction, shift, pin).
    ///
    /// Cost: O(beams · cells walked + fruits + prisms), at most 11,540 steps. Deterministic.
    public static func readout(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> PhotonReadout {
        let axes: [LatticeAxis] = normalized(level, setting)
        let objects: [GridPoint: PhotonObject] = level.objectMap()
        var beams: [BeamReadout] = []
        var arrivals: [[HueStep]] = Array(repeating: [], count: level.fruitCells.count)
        for emitter in 0..<level.emitterCells.count {
            let beam: BeamReadout = walk(level, axes, emitter: emitter, objects: objects, decided: nil).beam
            beams.append(beam)
            if case let .fruit(index) = beam.end { arrivals[index].append(beam.finalHue) }
        }
        var fruits: [FruitReadout] = []
        for index in 0..<level.fruitCells.count {
            let target: HueStep = HueStep(wrapping: level.fruitHues[index])
            let state: FruitState = fruitState(target: target, arrivals: arrivals[index])
            fruits.append(FruitReadout(target: target, glyph: target.glyph, arrivals: arrivals[index], state: state))
        }
        var prisms: [PrismReadout] = []
        for index in 0..<level.prismCells.count {
            prisms.append(PrismReadout(direction: axes[index], shift: level.prismShifts[index],
                                       isPinned: level.pinned.contains(index)))
        }
        return PhotonReadout(beams: beams, fruits: fruits, prisms: prisms)
    }

    /// The verdict on `setting`: ``PhotonJudgement/impossible`` on a `certifiedImpossible` level (before the field),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic.
    public static func judge(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> PhotonJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the field alone, ignoring `certifiedImpossible`: solved, or unripe with the dark and bruised
    /// fruits and the lost beams (see the file header). Never ``PhotonJudgement/impossible``.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic.
    public static func physicalJudge(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> PhotonJudgement {
        let shown: PhotonReadout = readout(level, setting)
        var dark: [Int] = []
        var bruised: [Int] = []
        var lost: [Int] = []
        for index in 0..<shown.fruits.count {
            switch shown.fruits[index].state {
            case .ripe: break
            case .dark: dark.append(index)
            case .bruised: bruised.append(index)
            }
        }
        for beam in shown.beams where beam.end.isLost { lost.append(beam.emitter) }
        if dark.isEmpty && bruised.isEmpty && lost.isEmpty { return .solved }
        return .unripe(dark: dark, bruised: bruised, lost: lost)
    }

    /// The turns the level allows at `setting`: for each turnable prism k in order, (k, +1) then (k, −1) (the moves
    /// of the puzzle contract; 2 per turnable prism, never more than 8).
    ///
    /// Cost: O(prisms · pinned). Deterministic.
    public static func turns(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> [DialTurn] {
        var result: [DialTurn] = []
        for prism in level.turnablePrisms {
            for direction in [1, -1] {
                if let turn = DialTurn(control: prism, direction: direction) { result.append(turn) }
            }
        }
        return result
    }

    /// `setting` with prism `turn.control` stepped by `turn.direction` through the fixed order of the six axes
    /// (`LatticeAxis.turned(by:)`: −z + 1 → +x, +x − 1 → −z). Nil for a control outside the prisms, a pinned prism, a
    /// direction other than ±1, or a setting that does not hold one direction per prism.
    ///
    /// Cost: O(prisms + pinned). Deterministic; never traps.
    public static func turned(_ level: PhotonOrchardLevel, _ setting: PhotonSetting,
                              _ turn: DialTurn) -> PhotonSetting? {
        let count: Int = level.prismCells.count
        guard turn.direction == 1 || turn.direction == -1, turn.control >= 0, turn.control < count,
              setting.directions.count == count, !level.pinned.contains(turn.control) else { return nil }
        let axis: LatticeAxis = axisOf(setting.directions[turn.control])
        var result: PhotonSetting = setting
        result.directions[turn.control] = axis.turned(by: turn.direction).rawValue
        return result
    }

    /// The number of constraints of the constraint form: 3 (0 a lost beam, 1 a wrong hue at a fruit, 2 a dark fruit).
    /// Cost: O(1).
    public static func constraintCount(_ level: PhotonOrchardLevel) -> Int {
        constraints
    }

    /// The search variables: the turnable prisms in order (``PhotonOrchardLevel/turnablePrisms``).
    /// Cost: O(prisms · pinned). Deterministic.
    public static func variables(_ level: PhotonOrchardLevel) -> [Int] {
        level.turnablePrisms
    }

    /// The full setting whose i-th variable (turnable prism) takes direction `values[i]`, pinned prisms at their
    /// level values; nil unless `values` has one entry per variable, each 0 … 5.
    ///
    /// Cost: O(prisms · pinned). Deterministic.
    public static func setting(_ level: PhotonOrchardLevel, values: [Int]) -> PhotonSetting? {
        let prisms: [Int] = variables(level)
        guard values.count == prisms.count else { return nil }
        var result: PhotonSetting = level.startSetting
        for position in 0..<prisms.count {
            let value: Int = values[position]
            guard value >= 0, value < domainSize else { return nil }
            result.directions[prisms[position]] = value
        }
        return result
    }

    /// The smallest constraint the decided beams violate at search prefix `prefix` (see the file header): 0 a decided
    /// lost beam, otherwise 1 a decided beam arriving with another hue than its fruit's target, otherwise 2 a dark
    /// fruit once every beam is decided, otherwise nil. On a full prefix nil exactly when the setting solves
    /// (`certifiedImpossible` ignored).
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic; never traps.
    public static func firstViolation(_ level: PhotonOrchardLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether the decided beams at search prefix `prefix` violate constraint `constraint` (0 a lost beam, 1 a wrong
    /// hue at a fruit, 2 a dark fruit once every beam is decided; see the file header). False for a constraint outside
    /// 0 ..< 3. True for every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic; never traps.
    public static func violates(_ level: PhotonOrchardLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of prism `control`: "p<k>" for every prism k in 0 … n − 1, pinned included; nil outside the prisms.
    /// Cost: O(1). Deterministic.
    public static func prismID(_ level: PhotonOrchardLevel, control: Int) -> String? {
        guard control >= 0, control < level.prismCells.count else { return nil }
        return "p" + String(control)
    }

    /// The prism of id `id`: "p" followed by a canonical prism index (no sign, no leading zero, no other character)
    /// in 0 … n − 1; nil for any other text. Exactly the inverse of ``prismID(_:control:)``.
    /// Cost: O(length of `id`). Deterministic.
    public static func control(_ level: PhotonOrchardLevel, id: String) -> Int? {
        guard id.first == "p" else { return nil }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let prism = CurriculumText.canonicalInteger(digits), prism >= 0, prism < level.prismCells.count else {
            return nil
        }
        return prism
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// orchard line, every beam, every fruit, every prism and the ``physicalJudge(_:_:)`` canonical text, each on its
    /// own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform.
    public static func readoutHash(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> String {
        let shown: PhotonReadout = readout(level, setting)
        var beams: [String] = []
        for beam in shown.beams {
            let head: String = "\(beam.emitter):\(beam.path.count)>"
            beams.append(head + beam.end.text + "h\(beam.finalHue.rawValue)")
        }
        var fruits: [String] = []
        for index in 0..<shown.fruits.count {
            let fruit: FruitReadout = shown.fruits[index]
            var hues: [Int] = []
            for hue in fruit.arrivals { hues.append(hue.rawValue) }
            let head: String = "\(index):h\(fruit.target.rawValue)" + stateMark(fruit.state)
            fruits.append(head + "[" + CurriculumText.joined(hues) + "]")
        }
        var prisms: [String] = []
        for index in 0..<shown.prisms.count {
            let prism: PrismReadout = shown.prisms[index]
            let body: String = "\(index):d\(prism.direction.rawValue)s\(prism.shift)"
            prisms.append(body + (prism.isPinned ? "#" : ""))
        }
        let size: GridPoint = level.latticeSize
        var text: String = "orchard \(size.x),\(size.y),\(size.z)\n"
        text += "beams " + beams.joined(separator: ";") + "\n"
        text += "fruits " + fruits.joined(separator: ";") + "\n"
        text += "prisms " + prisms.joined(separator: ";") + "\n"
        text += "judgement " + physicalJudge(level, setting).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per setting reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``turns(_:_:)`` of each setting applied in order): "<line> <judge canonicalText>" + LF. Nil when
    /// the level has more than 4,096 settings (never for a checked level, which has at most 1,296).
    ///
    /// Cost: O(settings · (turns + judgement)), at most 1,296 settings on a checked level. Deterministic and identical
    /// on every platform.
    public static func judgementDigest(_ level: PhotonOrchardLevel) -> String? {
        guard level.settingCount <= PhotonOrchardLevel.digestLimit else { return nil }
        return ReachableDigest.sha256(from: level.startSetting, limit: PhotonOrchardLevel.digestLimit,
                                      line: { setting in
            setting.line + " " + judge(level, setting).canonicalText + "\n"
        }, successors: { setting in
            var next: [PhotonSetting] = []
            for turn in turns(level, setting) {
                if let moved = turned(level, setting, turn) { next.append(moved) }
            }
            return next
        })
    }

    /// A short text of fruit `fruit` at `setting`, readable without colour: "fruit <i> at (x, y, z): target " + the
    /// target's `HueStep.name` + ", ripe", ", dark" or ", bruised" + ", no light arrives" or ", arriving " + the
    /// arriving hues' names joined by " and ". "" for an index outside the fruits.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic.
    public static func describe(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, fruit: Int) -> String {
        guard fruit >= 0, fruit < level.fruitCells.count else { return "" }
        let shown: FruitReadout = readout(level, setting).fruits[fruit]
        let head: String = "fruit \(fruit) at " + place(level.fruitCells[fruit]) + ": target " + shown.target.name
        var state: String = ", ripe"
        if shown.state == .dark { state = ", dark" }
        if shown.state == .bruised { state = ", bruised" }
        var names: [String] = []
        for hue in shown.arrivals { names.append(hue.name) }
        var tail: String = ", no light arrives"
        if !names.isEmpty { tail = ", arriving " + names.joined(separator: " and ") }
        return head + state + tail
    }

    /// A short text of prism `prism` at `setting`: "prism <k> at (x, y, z): pointing " + the direction's
    /// `LatticeAxis.name` + ", shift <s>" + ", pinned" or ", turnable". "" for an index outside the prisms.
    ///
    /// Cost: O(prisms + pinned). Deterministic.
    public static func describe(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, prism: Int) -> String {
        guard prism >= 0, prism < level.prismCells.count else { return "" }
        let axes: [LatticeAxis] = normalized(level, setting)
        let head: String = "prism \(prism) at " + place(level.prismCells[prism]) + ": pointing " + axes[prism].name
        let shift: String = ", shift \(level.prismShifts[prism])"
        return head + shift + (level.pinned.contains(prism) ? ", pinned" : ", turnable")
    }

    /// A short text of beam `beam` at `setting`: "beam <e> from emitter <e> at (x, y, z): " + "arrives at fruit <i>",
    /// "lost out of the orchard", "lost at a leaf", "lost at an emitter" or "lost in a loop" + " after <n> cells,
    /// final " + the final hue's `HueStep.name` (which begins "hue <h>"). "" for an index outside the emitters.
    ///
    /// Cost: as ``trace(_:_:emitter:)``. Deterministic.
    public static func describe(_ level: PhotonOrchardLevel, _ setting: PhotonSetting, beam: Int) -> String {
        guard beam >= 0, beam < level.emitterCells.count else { return "" }
        let shown: BeamReadout = trace(level, setting, emitter: beam)
        let head: String = "beam \(beam) from emitter \(beam) at " + place(level.emitterCells[beam]) + ": "
        var end: String = ""
        switch shown.end {
        case let .fruit(index): end = "arrives at fruit \(index)"
        case .out: end = "lost out of the orchard"
        case .leaf: end = "lost at a leaf"
        case .emitter: end = "lost at an emitter"
        case .loop: end = "lost in a loop"
        }
        let tail: String = " after \(shown.path.count) cells, final " + shown.finalHue.name
        return head + end + tail
    }

    // MARK: Helpers

    /// The key of the loop rule: a prism and the direction and hue a beam leaves it with.
    private struct LoopKey: Hashable {
        let prism: Int
        let direction: Int
        let hue: Int
    }

    /// The axis of a raw direction taken modulo 6 (`RingTurns.wrapped`), so any integer names an axis.
    static func axisOf(_ raw: Int) -> LatticeAxis {
        let wrapped: Int = RingTurns.wrapped(raw, count: domainSize)
        return LatticeAxis(rawValue: wrapped) ?? .plusX
    }

    /// One axis per prism: the setting's entry, or the level's start direction where the setting is too short; extra
    /// entries are dropped.
    static func normalized(_ level: PhotonOrchardLevel, _ setting: PhotonSetting) -> [LatticeAxis] {
        var result: [LatticeAxis] = []
        for prism in 0..<level.prismDirections.count {
            let raw: Int = prism < setting.directions.count ? setting.directions[prism] : level.prismDirections[prism]
            result.append(axisOf(raw))
        }
        return result
    }

    /// The trace of one beam with the prisms pointing along `axes`. With `decided`, a beam about to enter a prism
    /// whose entry is false stops there and is reported undecided (`decided` false in the result).
    static func walk(_ level: PhotonOrchardLevel, _ axes: [LatticeAxis], emitter: Int,
                     objects: [GridPoint: PhotonObject], decided: [Bool]?) -> (beam: BeamReadout, decided: Bool) {
        guard emitter >= 0, emitter < level.emitterCells.count else {
            let empty: BeamReadout = BeamReadout(emitter: emitter, path: [], hues: [], finalHue: HueStep(wrapping: 0),
                                                 end: .out)
            return (empty, true)
        }
        let size: GridPoint = level.latticeSize
        var cell: GridPoint = PhotonOrchardLevel.point(level.emitterCells[emitter])
        var axis: LatticeAxis = axisOf(level.emitterDirections[emitter])
        var hue: HueStep = HueStep(wrapping: level.emitterHues[emitter])
        var path: [GridPoint] = []
        var hues: [HueStep] = []
        var seen: Set<LoopKey> = []
        while true {
            guard let next = cell.stepped(along: axis), next.isInside(size: size) else {
                return (BeamReadout(emitter: emitter, path: path, hues: hues, finalHue: hue, end: .out), true)
            }
            cell = next
            path.append(cell)
            guard let object = objects[cell] else { continue }
            var end: BeamEnd? = nil
            switch object {
            case .leaf:
                end = .leaf
            case .emitter:
                end = .emitter
            case let .fruit(index):
                end = .fruit(index)
            case let .prism(index):
                if let mask = decided, index < mask.count, !mask[index] {
                    return (BeamReadout(emitter: emitter, path: path, hues: hues, finalHue: hue, end: .out), false)
                }
                hue = hue.adding(level.prismShifts[index])
                axis = axes[index]
                hues.append(hue)
                let key: LoopKey = LoopKey(prism: index, direction: axis.rawValue, hue: hue.rawValue)
                if seen.contains(key) {
                    end = .loop
                } else {
                    seen.insert(key)
                }
            }
            if let finished = end {
                return (BeamReadout(emitter: emitter, path: path, hues: hues, finalHue: hue, end: finished), true)
            }
        }
    }

    /// The state of a fruit of `target` reached by `arrivals`: dark when none, ripe when all carry the target, else
    /// bruised.
    static func fruitState(target: HueStep, arrivals: [HueStep]) -> FruitState {
        if arrivals.isEmpty { return .dark }
        for hue in arrivals where hue != target { return .bruised }
        return .ripe
    }

    /// The readout-hash mark of a fruit state: "r" ripe, "d" dark, "b" bruised.
    static func stateMark(_ state: FruitState) -> String {
        switch state {
        case .ripe: return "r"
        case .dark: return "d"
        case .bruised: return "b"
        }
    }

    /// A stored cell as "(x, y, z)".
    static func place(_ cell: [Int]) -> String {
        var parts: [String] = []
        for value in cell { parts.append(String(value)) }
        return "(" + parts.joined(separator: ", ") + ")"
    }

    /// The three constraint flags (lost, wrong hue, dark) of the beams that `prefix` decides (see the file header).
    private static func violations(_ level: PhotonOrchardLevel, prefix: [Int]) -> [Bool] {
        let prisms: [Int] = variables(level)
        let count: Int = level.prismCells.count
        var directions: [Int] = level.prismDirections
        var known: [Bool] = Array(repeating: false, count: count)
        for prism in level.pinned where prism >= 0 && prism < count { known[prism] = true }
        for position in 0..<min(prefix.count, prisms.count) {
            let value: Int = prefix[position]
            guard value >= 0, value < domainSize else { continue }
            directions[prisms[position]] = value
            known[prisms[position]] = true
        }
        let axes: [LatticeAxis] = normalized(level, PhotonSetting(directions: directions))
        let objects: [GridPoint: PhotonObject] = level.objectMap()
        var flags: [Bool] = [false, false, false]
        var reached: [Bool] = Array(repeating: false, count: level.fruitCells.count)
        var everyBeamDecided: Bool = true
        for emitter in 0..<level.emitterCells.count {
            let traced: (beam: BeamReadout, decided: Bool) = walk(level, axes, emitter: emitter, objects: objects,
                                                                  decided: known)
            guard traced.decided else {
                everyBeamDecided = false
                continue
            }
            if case let .fruit(index) = traced.beam.end {
                reached[index] = true
                if traced.beam.finalHue.rawValue != level.fruitHues[index] { flags[1] = true }
            } else {
                flags[0] = true
            }
        }
        if everyBeamDecided && reached.contains(false) { flags[2] = true }
        return flags
    }
}
