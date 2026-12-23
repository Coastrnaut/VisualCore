// AuroraGeodeCrystal — feature R03-G23-01 T-R03G2301-010 (spec decisions and clarifications; research S2 … S4;
// contract specs/r03-g23-01-domain-rules-normalized-action-cont/contracts/aurora-geode-core.md). The exact crystal of
// a level under a setting: its facets (each a shared `HalfSpace` with c = 0), its interior lattice points (the shared
// `HalfSpace.isStrictlyInside`), every band's first exit (the shared `HalfSpace.firstExits`, one facet or two at a
// corner), the aurora of every facet, the judgement (solved, dark, stray, impossible), its prefix-sound constraint
// form for `ProductSearch` and `RefutationChecker`, the source moves, the source ids, the readout hash, the judgement
// digest (`ReachableDigest`) and short text descriptions. CPU integer truth only; the renderer portrays it.
//
// Crystal (data-model.md §Crystal): the compass, index 0 … 7, is (1, 0) (1, 1) (0, 1) (−1, 1) (−1, 0) (−1, −1)
// (0, −1) (1, −1), named E, NE, N, NW, W, SW, S, SE. The present facets, in compass order, are 0 E x ≤ W; 1 NE
// x + y ≤ W + H − cut NE (cut > 0); 2 N y ≤ H; 3 NW −x + y ≤ H − cut NW (cut > 0); 4 W −x ≤ 0; 5 SW −x − y ≤ −cut SW
// (cut > 0); 6 S −y ≤ 0; 7 SE x − y ≤ W − cut SE (cut > 0). The interior: the lattice points 0 … W × 0 … H with every
// slack positive, row-major (by y, then x). Band b (0 … 2) of a source aimed a runs along
// compass[`RingTurns.wrapped(a + b − 1, count: 8)`] and leaves through the facets `HalfSpace.firstExits` names (two
// at a corner: the band spills onto both). A facet's aurora is the mask of the bands it receives (bit b). Bounds: 81
// interior points, 12 bands, 8 facets, |d| ≤ 20.
//
// Judgement (decision 7): facets in compass order, bands 0 … 2: the first target band not received gives
// `dark(facet, band)`; else the first band received outside the facet's target gives `stray(facet, band)`; else
// `solved`. `judge` reports `impossible` on a `certifiedImpossible` level, before the crystal; `physicalJudge` always
// evaluates the crystal.
//
// Malformed settings (contract): a source whose aim is outside 0 … 7 sends no band, a source index missing from the
// setting sends none, extra sources are ignored, and a source outside the crystal still sends its bands through
// `firstExits` (its slack may be negative; beyond the shared ray limits it sends none). `exits`, `readout`, `aurora`,
// `judge`, `physicalJudge`, `readoutHash` and `describe` never trap. `moves` is empty and `applied` nil for a setting
// without exactly one source per level source.
//
// Moves (contract): every free source in order: turns to aims 0 … 7 (the current aim skipped), then steps along
// compass 0 … 7 to an interior point no other source holds (a step keeps the aim). `applied` returns nil exactly for
// an edit not in `moves`.
//
// Constraint form (contract §Constraint form): `prefix` holds raw values in `domainSizes` order: per free source in
// order, its aim 0 … 7 then its position index 0 … interior count − 1 (into `interior`). Locked sources are decided
// from the start with their stored values; a free source is decided once both its values are in the prefix.
// Constraints: 0 no two sources share a point; 1 every target band is received; 2 no band is received outside its
// facet's target. A full prefix violates each constraint whose condition fails on its setting (so `firstViolation` is
// 0 for a collision, else 1 or 2 exactly for `dark` or `stray`, and nil exactly when there is no collision and
// `physicalJudge` is `solved`); a shorter prefix violates constraint 0 when two decided sources share a point and
// constraint 2 when a decided source sends a band to a facet whose target lacks it, never constraint 1. A prefix too
// long or holding a value outside its domain violates nothing.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "crystal <W> <H> cuts <ne>,<nw>,<sw>,<se>" + LF +
// "facets " + per present facet "<k>:<a>,<b>,<d>" joined by ";" + LF + "sources " + per source "<i>:<x>.<y>/<aim>"
// joined by ";" + LF + "bands " + per source and band "<i>.<b>:<exit facets joined by +>" joined by ";" + LF +
// "aurora " + per present facet "<k>:<mask>" joined by ";" + LF + "targets " + per present facet "<k>:<target mask>"
// joined by ";" + LF + "judgement " + the physical judgement's canonical text + LF (sources: those of the level that
// the setting holds). Digest: `ReachableDigest` from the start setting, successors the `moves` of each applied in
// order, one line "<line> <judge canonicalText>" + LF per setting; nil above 8,192 settings.

import VisualCoreMath
import VisualCoreSimulation

/// The verdict on a setting: solved, a target band missing, a band where the target lacks it, or impossible.
///
/// Cost: O(1). Deterministic.
public enum AuroraGeodeJudgement: Sendable, Hashable {
    /// Every facet receives exactly its target bands.
    case solved
    /// The first facet (compass order) missing target band `band` (0 … 2).
    case dark(facet: Int, band: Int)
    /// Every target band is received; the first facet (compass order) receiving band `band` outside its target.
    case stray(facet: Int, band: Int)
    /// The level carries `certifiedImpossible`: no setting solves the crystal.
    case impossible

    /// The stable text: "solved", "dark:<facet>.<band>", "stray:<facet>.<band>" or "impossible" (for example
    /// "dark:4.1"). Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .dark(facet, band):
            return "dark:\(facet).\(band)"
        case let .stray(facet, band):
            return "stray:\(facet).\(band)"
        case .impossible:
            return "impossible"
        }
    }
}

/// What the crystal shows under a setting: the present facets, every band's exits, every facet's aurora and the
/// physical judgement.
///
/// Cost: O(1) per stored member. Deterministic.
public struct AuroraGeodeReadout: Sendable, Equatable {
    /// The present facets, as compass indices in compass order.
    public let facets: [Int]
    /// Per level source, per band 0 … 2: the compass indices of the facets the band leaves through (one, or two at a
    /// corner; none for a source the setting lacks or whose aim is outside 0 … 7).
    public let exits: [[[Int]]]
    /// The aurora mask (bit b = band b received) of every compass index, 8 entries; 0 on absent facets.
    public let aurora: [Int]
    /// The physical judgement (``AuroraGeodeCrystal/physicalJudge(_:_:)``; never `impossible`).
    public let judgement: AuroraGeodeJudgement

    /// The readout of `facets`, `exits`, `aurora` and `judgement`, unchecked. Cost: O(1).
    public init(facets: [Int], exits: [[[Int]]], aurora: [Int], judgement: AuroraGeodeJudgement) {
        self.facets = facets
        self.exits = exits
        self.aurora = aurora
        self.judgement = judgement
    }
}

/// The exact crystal and judgement of an Aurora Geode level under a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum AuroraGeodeCrystal {
    /// The number of constraints of the constraint form: 0 no shared point, 1 no dark band, 2 no stray band.
    static let constraints: Int = 3

    /// The compass, index 0 … 7: (1, 0) (1, 1) (0, 1) (−1, 1) (−1, 0) (−1, −1) (0, −1) (1, −1), that is E, NE, N,
    /// NW, W, SW, S, SE. Index k names both a direction and the facet whose outward normal it is. Tuples: compare
    /// pair by pair.
    public static let compass: [(dx: Int, dy: Int)] = [(dx: 1, dy: 0), (dx: 1, dy: 1), (dx: 0, dy: 1),
                                                       (dx: -1, dy: 1), (dx: -1, dy: 0), (dx: -1, dy: -1),
                                                       (dx: 0, dy: -1), (dx: 1, dy: -1)]

    /// The compass names, index 0 … 7: E, NE, N, NW, W, SW, S, SE.
    static let compassNames: [String] = ["E", "NE", "N", "NW", "W", "SW", "S", "SE"]

    /// The present facets of the level in compass order, each with its plane a·x + b·y ≤ d (c = 0): the four sides
    /// always, a bevel when its cut is positive (see the file header). The fixture gives 0, 2, 4, 5, 6, 7 with
    /// (a, b, d) = (1, 0, 5), (0, 1, 4), (−1, 0, 0), (−1, −1, −2), (0, −1, 0), (1, −1, 3).
    ///
    /// Cost: O(8). Deterministic.
    public static func facets(_ level: AuroraGeodeLevel) -> [(index: Int, plane: HalfSpace)] {
        facetPlanes(width: level.width, height: level.height, cuts: level.cuts)
    }

    /// The interior: every lattice point (x, y, 0), 0 ≤ x ≤ W, 0 ≤ y ≤ H, strictly inside every present facet
    /// (`HalfSpace.isStrictlyInside`), row-major (by y, then x). 10 points for the fixture, at most 81.
    ///
    /// Cost: O((W + 1) · (H + 1) · facets), at most 121 · 8 slack tests. Deterministic.
    public static func interior(_ level: AuroraGeodeLevel) -> [GridPoint] {
        let planes: [HalfSpace] = facets(level).map { $0.plane }
        var result: [GridPoint] = []
        for y in 0...max(level.height, 0) {
            for x in 0...max(level.width, 0) {
                let point: GridPoint = GridPoint(x: x, y: y, z: 0)
                if HalfSpace.isStrictlyInside(point, planes: planes) { result.append(point) }
            }
        }
        return result
    }

    /// Whether (`x`, `y`) is an interior point of the level (strictly inside every present facet). False for every
    /// point outside 0 … W × 0 … H.
    ///
    /// Cost: O(facets). Deterministic; never traps.
    public static func isInterior(_ level: AuroraGeodeLevel, x: Int, y: Int) -> Bool {
        guard x >= 0, x <= level.width, y >= 0, y <= level.height else { return false }
        let planes: [HalfSpace] = facets(level).map { $0.plane }
        return HalfSpace.isStrictlyInside(GridPoint(x: x, y: y, z: 0), planes: planes)
    }

    /// The compass indices (ascending) of the facets a ray from (`x`, `y`) along compass `direction` meets first:
    /// one, or two at a corner (`HalfSpace.firstExits` over the present facets). [] for a direction outside 0 … 7 or a
    /// point beyond the shared ray limit. A point outside the crystal still gets the facets of least t.
    ///
    /// Cost: O(facets). Deterministic; never traps.
    public static func exits(_ level: AuroraGeodeLevel, x: Int, y: Int, direction: Int) -> [Int] {
        exits(facets(level), x: x, y: y, direction: direction)
    }

    /// The readout: the present facets, every band's exits, every facet's aurora and the physical judgement.
    ///
    /// Cost: O(sources · bands · facets), at most 12 · 8. Deterministic; never traps.
    public static func readout(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> AuroraGeodeReadout {
        let present: [(index: Int, plane: HalfSpace)] = facets(level)
        let fans: [[[Int]]] = allBands(level, setting, present)
        let masks: [Int] = auroraMasks(fans)
        var indices: [Int] = []
        for facet in present { indices.append(facet.index) }
        return AuroraGeodeReadout(facets: indices, exits: fans, aurora: masks,
                                  judgement: judgement(level, present, masks))
    }

    /// The aurora: 8 masks by compass index, bit b set when some source's band b leaves through that facet (a corner
    /// spill sets it on both facets); 0 on absent facets.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic; never traps.
    public static func aurora(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> [Int] {
        auroraMasks(allBands(level, setting, facets(level)))
    }

    /// The verdict on `setting`: ``AuroraGeodeJudgement/impossible`` on a `certifiedImpossible` level (before the
    /// crystal), otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic; never traps.
    public static func judge(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> AuroraGeodeJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the crystal alone, ignoring `certifiedImpossible`: the first dark target band, else the first
    /// stray band, else solved (see the file header). Never ``AuroraGeodeJudgement/impossible``.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic; never traps.
    public static func physicalJudge(_ level: AuroraGeodeLevel,
                                     _ setting: AuroraGeodeSetting) -> AuroraGeodeJudgement {
        let present: [(index: Int, plane: HalfSpace)] = facets(level)
        return judgement(level, present, auroraMasks(allBands(level, setting, present)))
    }

    /// The moves the level allows at `setting`: every free source in order, turns to aims 0 … 7 (the current aim
    /// skipped), then steps along compass 0 … 7 to an interior point no other source holds. 23 at the fixture's
    /// start. Empty for a setting without exactly one source per level source.
    ///
    /// Cost: O(sources · 8 · (facets + sources)). Deterministic; never traps.
    public static func moves(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> [AuroraGeodeEdit] {
        guard wellShaped(level, setting) else { return [] }
        let planes: [HalfSpace] = facets(level).map { $0.plane }
        var result: [AuroraGeodeEdit] = []
        for source in level.freeSources {
            let current: AuroraGeodeSource = setting.sources[source]
            for aim in 0..<AuroraGeodeLevel.compassCount where aim != current.aim {
                result.append(AuroraGeodeEdit(source: source, kind: .turn, direction: aim))
            }
            for direction in 0..<AuroraGeodeLevel.compassCount
            where stepTarget(level, setting, planes, source: source, direction: direction) != nil {
                result.append(AuroraGeodeEdit(source: source, kind: .step, direction: direction))
            }
        }
        return result
    }

    /// `setting` with `edit` applied: a turn sets the source's aim (its point stays), a step moves its point one
    /// compass step (its aim stays); every other source stays. Nil exactly for an edit not in ``moves(_:_:)``: a
    /// source outside the level, a locked source, a direction outside 0 … 7, a turn to the current aim, a step to a
    /// point that is not interior or that another source holds, or a setting without one source per level source.
    ///
    /// Cost: O(sources + facets). Deterministic; never traps.
    public static func applied(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting,
                               _ edit: AuroraGeodeEdit) -> AuroraGeodeSetting? {
        guard wellShaped(level, setting), edit.source >= 0, edit.source < level.sourceCount,
              !level.locked.contains(edit.source), edit.direction >= 0,
              edit.direction < AuroraGeodeLevel.compassCount else { return nil }
        var sources: [AuroraGeodeSource] = setting.sources
        let current: AuroraGeodeSource = sources[edit.source]
        switch edit.kind {
        case .turn:
            guard edit.direction != current.aim else { return nil }
            sources[edit.source] = AuroraGeodeSource(x: current.x, y: current.y, aim: edit.direction)
        case .step:
            let planes: [HalfSpace] = facets(level).map { $0.plane }
            guard let target = stepTarget(level, setting, planes, source: edit.source,
                                          direction: edit.direction) else { return nil }
            sources[edit.source] = AuroraGeodeSource(x: target.x, y: target.y, aim: current.aim)
        }
        return AuroraGeodeSetting(sources: sources)
    }

    /// The number of constraints of the constraint form: 3 (0 no two sources share a point, 1 every target band is
    /// received, 2 no band is received outside its facet's target). Cost: O(1).
    public static func constraintCount(_ level: AuroraGeodeLevel) -> Int {
        constraints
    }

    /// The domain size of every search variable: per free source in order, 8 for its aim then the interior count for
    /// its position ([8, 10, 8, 10] for the fixture).
    ///
    /// Cost: as ``interior(_:)``. Deterministic.
    public static func domainSizes(_ level: AuroraGeodeLevel) -> [Int] {
        let count: Int = interior(level).count
        var result: [Int] = []
        for _ in level.freeSources {
            result.append(AuroraGeodeLevel.compassCount)
            result.append(count)
        }
        return result
    }

    /// The full setting of the value vector `values` (one value per variable of ``domainSizes(_:)``, in order): every
    /// locked source keeps its stored point and aim and every free source takes its aim and the interior point of its
    /// position index. Nil unless `values` has one entry per variable, each inside its domain. Two sources may share
    /// a point (constraint 0 refutes such a setting).
    ///
    /// Cost: as ``interior(_:)``. Deterministic.
    public static func setting(_ level: AuroraGeodeLevel, values: [Int]) -> AuroraGeodeSetting? {
        let domains: [Int] = domainSizes(level)
        guard values.count == domains.count else { return nil }
        for index in 0..<values.count where values[index] < 0 || values[index] >= domains[index] { return nil }
        return filled(level, interior(level), prefix: values)
    }

    /// The smallest constraint violated at search prefix `prefix` (see the file header): 0 two decided sources share
    /// a point, otherwise 1 a target band is dark (full prefixes only), otherwise 2 a decided source sends a stray
    /// band, otherwise nil. On a full prefix nil exactly when there is no collision and ``physicalJudge(_:_:)`` is
    /// `solved` (`certifiedImpossible` ignored). A prefix longer than the variables or holding a value outside its
    /// domain violates nothing.
    ///
    /// Cost: one interior scan and one crystal evaluation. Deterministic; never traps.
    public static func firstViolation(_ level: AuroraGeodeLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether search prefix `prefix` violates constraint `constraint` (see the file header). False for a constraint
    /// outside 0 ..< 3. True for every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: as ``firstViolation(_:prefix:)``. Deterministic; never traps.
    public static func violates(_ level: AuroraGeodeLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of source `source`: "s<k>" for every source k in 0 … n − 1, locked ones included; nil outside the
    /// level. Cost: O(1). Deterministic.
    public static func sourceID(_ level: AuroraGeodeLevel, source: Int) -> String? {
        guard source >= 0, source < level.sourceCount else { return nil }
        return "s" + String(source)
    }

    /// The source of id `id`, locked sources included: "s" followed by a canonical source index (ASCII digits only,
    /// no sign, no leading zero, no other character) in 0 … n − 1; nil for any other text (case matters). Exactly the
    /// inverse of ``sourceID(_:source:)``. Cost: O(length of `id`). Deterministic.
    public static func source(_ level: AuroraGeodeLevel, id: String) -> Int? {
        guard id.first == "s" else { return nil }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let source = CurriculumText.canonicalInteger(digits), source >= 0, source < level.sourceCount else {
            return nil
        }
        return source
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// crystal's size and cuts, every present facet's plane, every source, every band's exits, every present facet's
    /// aurora and target and the ``physicalJudge(_:_:)`` canonical text, each on its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform; never traps.
    public static func readoutHash(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String {
        StableHash.sha256Hex(Array(readoutText(level, setting).utf8))
    }

    /// The SHA-256 of one line per setting reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``moves(_:_:)`` of each setting applied in order): "<line> <judge canonicalText>" + LF. Nil when
    /// more than 8,192 settings are reachable.
    ///
    /// Cost: O(settings · moves · (sources + facets)), at most 8,193 settings. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: AuroraGeodeLevel) -> String? {
        ReachableDigest.sha256(from: level.startSetting, limit: AuroraGeodeLevel.digestLimit, line: { setting in
            setting.line + " " + judge(level, setting).canonicalText + "\n"
        }, successors: { setting in
            var next: [AuroraGeodeSetting] = []
            for edit in moves(level, setting) {
                if let successor = applied(level, setting, edit) { next.append(successor) }
            }
            return next
        })
    }

    /// A short text of source `source` at `setting`, readable without colour: "source s<i> at <x>.<y>, aim <a>
    /// (<name>), free" (or "locked") + per band "; band <b> along <name> leaves through facet <k> (<name>)" or "…
    /// through facets <k> (<name>) and <k> (<name>), a corner spill" or "… through no facet". An aim outside 0 … 7
    /// reads "aim <a> (no direction), free; sends no band". "" for a source outside the level or missing from the
    /// setting.
    ///
    /// Cost: O(bands · facets). Deterministic; never traps.
    public static func describe(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, source: Int) -> String {
        guard source >= 0, source < level.sourceCount, source < setting.sources.count else { return "" }
        let current: AuroraGeodeSource = setting.sources[source]
        let state: String = level.locked.contains(source) ? "locked" : "free"
        var text: String = "source s\(source) at \(current.x).\(current.y), aim \(current.aim)"
        guard current.aim >= 0, current.aim < AuroraGeodeLevel.compassCount else {
            return text + " (no direction), " + state + "; sends no band"
        }
        text += " (" + compassNames[current.aim] + "), " + state
        let fan: [[Int]] = bands(facets(level), setting, source: source)
        for band in 0..<fan.count {
            let along: Int = RingTurns.wrapped(current.aim + band - 1, count: AuroraGeodeLevel.compassCount)
            text += "; band \(band) along " + compassNames[along] + " leaves through "
            let names: [String] = fan[band].map { facetName($0) }
            switch names.count {
            case 0:
                text += "no facet"
            case 1:
                text += "facet " + names[0]
            default:
                text += "facets " + names.joined(separator: " and ") + ", a corner spill"
            }
        }
        return text
    }

    /// A short text of facet `facet` (a compass index) at `setting`, readable without colour: "facet <k> (<name>),
    /// plane (<a>, <b>, <d>): target bands <b>, … (or no target band); receives band <b> from s<i>, …" (or "receives
    /// no band"). An absent facet reads "facet <k> (<name>): absent, its corner is not cut; receives no band". "" for
    /// an index outside 0 … 7.
    ///
    /// Cost: O(sources · bands · facets). Deterministic; never traps.
    public static func describe(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, facet: Int) -> String {
        guard facet >= 0, facet < AuroraGeodeLevel.compassCount else { return "" }
        let present: [(index: Int, plane: HalfSpace)] = facets(level)
        guard let plane = present.first(where: { $0.index == facet })?.plane else {
            return "facet " + facetName(facet) + ": absent, its corner is not cut; receives no band"
        }
        var text: String = "facet " + facetName(facet) + ", plane (\(plane.a), \(plane.b), \(plane.d)): "
        let target: Int = facet < level.targets.count ? level.targets[facet] : 0
        var wanted: [String] = []
        for band in 0..<AuroraGeodeLevel.bandCount where (target >> band) & 1 == 1 { wanted.append(String(band)) }
        text += wanted.isEmpty ? "no target band" : "target bands " + wanted.joined(separator: ", ")
        let fans: [[[Int]]] = allBands(level, setting, present)
        var received: [String] = []
        for band in 0..<AuroraGeodeLevel.bandCount {
            var senders: [String] = []
            for source in 0..<fans.count where band < fans[source].count && fans[source][band].contains(facet) {
                senders.append("s\(source)")
            }
            if !senders.isEmpty { received.append("band \(band) from " + senders.joined(separator: ", ")) }
        }
        text += received.isEmpty ? "; receives no band" : "; receives " + received.joined(separator: "; ")
        return text
    }

    // MARK: Kernel

    /// The present facets of a crystal of `width` × `height` with `cuts` (NE, NW, SW, SE; a missing entry reads 0),
    /// in compass order, each a `HalfSpace(a:b:c: 0, d:)` (see the file header). A plane the shared type refuses
    /// (never for a checked level, |d| ≤ 20) is left out. Used by the level's position check before the level exists.
    static func facetPlanes(width: Int, height: Int, cuts: [Int]) -> [(index: Int, plane: HalfSpace)] {
        let northEast: Int = cuts.count > 0 ? cuts[0] : 0
        let northWest: Int = cuts.count > 1 ? cuts[1] : 0
        let southWest: Int = cuts.count > 2 ? cuts[2] : 0
        let southEast: Int = cuts.count > 3 ? cuts[3] : 0
        let rows: [(index: Int, a: Int32, b: Int32, d: Int, present: Bool)] = [
            (index: 0, a: 1, b: 0, d: width, present: true),
            (index: 1, a: 1, b: 1, d: width + height - northEast, present: northEast > 0),
            (index: 2, a: 0, b: 1, d: height, present: true),
            (index: 3, a: -1, b: 1, d: height - northWest, present: northWest > 0),
            (index: 4, a: -1, b: 0, d: 0, present: true),
            (index: 5, a: -1, b: -1, d: -southWest, present: southWest > 0),
            (index: 6, a: 0, b: -1, d: 0, present: true),
            (index: 7, a: 1, b: -1, d: width - southEast, present: southEast > 0)
        ]
        var result: [(index: Int, plane: HalfSpace)] = []
        for row in rows where row.present {
            guard let plane = try? HalfSpace(a: row.a, b: row.b, c: 0, d: Int64(row.d)) else { continue }
            result.append((index: row.index, plane: plane))
        }
        return result
    }

    /// The compass indices of the facets of `present` a ray from (`x`, `y`) along compass `direction` meets first;
    /// [] for a direction outside 0 … 7.
    static func exits(_ present: [(index: Int, plane: HalfSpace)], x: Int, y: Int, direction: Int) -> [Int] {
        guard direction >= 0, direction < compass.count else { return [] }
        var planes: [HalfSpace] = []
        for facet in present { planes.append(facet.plane) }
        let along: GridPoint = GridPoint(x: compass[direction].dx, y: compass[direction].dy, z: 0)
        let hits: [Int] = HalfSpace.firstExits(from: GridPoint(x: x, y: y, z: 0), along: along, planes: planes)
        var result: [Int] = []
        for hit in hits where hit >= 0 && hit < present.count { result.append(present[hit].index) }
        return result
    }

    /// The three bands of source `source` in `setting`: per band 0 … 2 its exits; three empty lists for a source the
    /// setting lacks or whose aim is outside 0 … 7.
    static func bands(_ present: [(index: Int, plane: HalfSpace)], _ setting: AuroraGeodeSetting,
                      source: Int) -> [[Int]] {
        let none: [[Int]] = Array(repeating: [], count: AuroraGeodeLevel.bandCount)
        guard source >= 0, source < setting.sources.count else { return none }
        let current: AuroraGeodeSource = setting.sources[source]
        guard current.aim >= 0, current.aim < AuroraGeodeLevel.compassCount else { return none }
        var result: [[Int]] = []
        for band in 0..<AuroraGeodeLevel.bandCount {
            let direction: Int = RingTurns.wrapped(current.aim + band - 1, count: AuroraGeodeLevel.compassCount)
            result.append(exits(present, x: current.x, y: current.y, direction: direction))
        }
        return result
    }

    /// The bands of every level source (``bands(_:_:source:)``), in source order; extra setting sources are ignored.
    static func allBands(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting,
                         _ present: [(index: Int, plane: HalfSpace)]) -> [[[Int]]] {
        var result: [[[Int]]] = []
        for source in 0..<level.sourceCount { result.append(bands(present, setting, source: source)) }
        return result
    }

    /// The 8 aurora masks of `fans` (per source, per band, the exit facets).
    static func auroraMasks(_ fans: [[[Int]]]) -> [Int] {
        var masks: [Int] = Array(repeating: 0, count: AuroraGeodeLevel.compassCount)
        for fan in fans {
            for band in 0..<fan.count {
                for facet in fan[band] where facet >= 0 && facet < masks.count { masks[facet] |= 1 << band }
            }
        }
        return masks
    }

    /// The physical judgement of the aurora `masks` (decision 7 order over the `present` facets).
    static func judgement(_ level: AuroraGeodeLevel, _ present: [(index: Int, plane: HalfSpace)],
                          _ masks: [Int]) -> AuroraGeodeJudgement {
        for facet in present {
            let target: Int = facet.index < level.targets.count ? level.targets[facet.index] : 0
            let shown: Int = facet.index < masks.count ? masks[facet.index] : 0
            for band in 0..<AuroraGeodeLevel.bandCount where (target >> band) & 1 == 1 && (shown >> band) & 1 == 0 {
                return .dark(facet: facet.index, band: band)
            }
        }
        for facet in present {
            let target: Int = facet.index < level.targets.count ? level.targets[facet.index] : 0
            let shown: Int = facet.index < masks.count ? masks[facet.index] : 0
            for band in 0..<AuroraGeodeLevel.bandCount where (shown >> band) & 1 == 1 && (target >> band) & 1 == 0 {
                return .stray(facet: facet.index, band: band)
            }
        }
        return .solved
    }

    /// Whether `setting` has exactly one source per level source.
    static func wellShaped(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> Bool {
        setting.sources.count == level.sourceCount
    }

    /// The point one compass step `direction` from source `source` when it is interior (strictly inside `planes`)
    /// and no other source holds it; nil otherwise, and for a source not within 0 … W × 0 … H.
    static func stepTarget(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting, _ planes: [HalfSpace],
                           source: Int, direction: Int) -> (x: Int, y: Int)? {
        guard source >= 0, source < setting.sources.count, direction >= 0, direction < compass.count else {
            return nil
        }
        let current: AuroraGeodeSource = setting.sources[source]
        guard current.x >= 0, current.x <= level.width, current.y >= 0, current.y <= level.height else { return nil }
        let x: Int = current.x + compass[direction].dx
        let y: Int = current.y + compass[direction].dy
        guard HalfSpace.isStrictlyInside(GridPoint(x: x, y: y, z: 0), planes: planes) else { return nil }
        for other in 0..<setting.sources.count where other != source {
            if setting.sources[other].x == x && setting.sources[other].y == y { return nil }
        }
        return (x: x, y: y)
    }

    /// The setting of a prefix: the stored sources, with every free source whose two values are both in `prefix` set
    /// to them (aim, then the point of `points` at the position index; an index outside `points` keeps the stored
    /// point).
    static func filled(_ level: AuroraGeodeLevel, _ points: [GridPoint], prefix: [Int]) -> AuroraGeodeSetting {
        var sources: [AuroraGeodeSource] = level.startSetting.sources
        let free: [Int] = level.freeSources
        for position in 0..<free.count where 2 * position + 1 < prefix.count && free[position] < sources.count {
            let index: Int = prefix[2 * position + 1]
            let stored: AuroraGeodeSource = sources[free[position]]
            let point: (x: Int, y: Int) = index >= 0 && index < points.count
                ? (x: points[index].x, y: points[index].y) : (x: stored.x, y: stored.y)
            sources[free[position]] = AuroraGeodeSource(x: point.x, y: point.y, aim: prefix[2 * position])
        }
        return AuroraGeodeSetting(sources: sources)
    }

    /// The violated constraints of `prefix` (three flags; see the file header).
    static func violations(_ level: AuroraGeodeLevel, prefix: [Int]) -> [Bool] {
        var found: [Bool] = Array(repeating: false, count: constraints)
        let points: [GridPoint] = interior(level)
        let free: [Int] = level.freeSources
        var domains: [Int] = []
        for _ in free {
            domains.append(AuroraGeodeLevel.compassCount)
            domains.append(points.count)
        }
        guard prefix.count <= domains.count else { return found }
        for index in 0..<prefix.count where prefix[index] < 0 || prefix[index] >= domains[index] { return found }
        let setting: AuroraGeodeSetting = filled(level, points, prefix: prefix)
        var decided: [Int] = level.locked
        for position in 0..<free.count where 2 * position + 1 < prefix.count { decided.append(free[position]) }
        decided.sort()
        for later in 0..<decided.count {
            for earlier in 0..<later {
                let first: AuroraGeodeSource = setting.sources[decided[earlier]]
                let second: AuroraGeodeSource = setting.sources[decided[later]]
                if first.x == second.x && first.y == second.y { found[0] = true }
            }
        }
        let present: [(index: Int, plane: HalfSpace)] = facets(level)
        for source in decided {
            let fan: [[Int]] = bands(present, setting, source: source)
            for band in 0..<fan.count {
                for facet in fan[band] {
                    let target: Int = facet >= 0 && facet < level.targets.count ? level.targets[facet] : 0
                    if (target >> band) & 1 == 0 { found[2] = true }
                }
            }
        }
        if prefix.count == domains.count {
            let masks: [Int] = auroraMasks(allBands(level, setting, present))
            for facet in present {
                let target: Int = facet.index < level.targets.count ? level.targets[facet.index] : 0
                let shown: Int = facet.index < masks.count ? masks[facet.index] : 0
                if target & ~shown != 0 { found[1] = true }
            }
        }
        return found
    }

    /// The readout text of the file header (the readout hash's input).
    static func readoutText(_ level: AuroraGeodeLevel, _ setting: AuroraGeodeSetting) -> String {
        let shown: AuroraGeodeReadout = readout(level, setting)
        let present: [(index: Int, plane: HalfSpace)] = facets(level)
        var cutTexts: [String] = []
        for cut in level.cuts { cutTexts.append(String(cut)) }
        var facetTexts: [String] = []
        var auroraTexts: [String] = []
        var targetTexts: [String] = []
        for facet in present {
            let k: Int = facet.index
            facetTexts.append("\(k):\(facet.plane.a),\(facet.plane.b),\(facet.plane.d)")
            auroraTexts.append("\(k):\(k < shown.aurora.count ? shown.aurora[k] : 0)")
            targetTexts.append("\(k):\(k < level.targets.count ? level.targets[k] : 0)")
        }
        var sourceTexts: [String] = []
        var bandTexts: [String] = []
        for index in 0..<min(level.sourceCount, setting.sources.count, shown.exits.count) {
            sourceTexts.append("\(index):" + setting.sources[index].text)
            let fan: [[Int]] = shown.exits[index]
            for band in 0..<fan.count {
                var hits: [String] = []
                for facet in fan[band] { hits.append(String(facet)) }
                bandTexts.append("\(index).\(band):" + hits.joined(separator: "+"))
            }
        }
        var text: String = "crystal \(level.width) \(level.height) cuts " + cutTexts.joined(separator: ",") + "\n"
        text += "facets " + facetTexts.joined(separator: ";") + "\n"
        text += "sources " + sourceTexts.joined(separator: ";") + "\n"
        text += "bands " + bandTexts.joined(separator: ";") + "\n"
        text += "aurora " + auroraTexts.joined(separator: ";") + "\n"
        text += "targets " + targetTexts.joined(separator: ";") + "\n"
        text += "judgement " + shown.judgement.canonicalText + "\n"
        return text
    }

    /// "<k> (<compass name>)" for a compass index (for example "4 (W)").
    static func facetName(_ facet: Int) -> String {
        guard facet >= 0, facet < compassNames.count else { return String(facet) }
        return "\(facet) (" + compassNames[facet] + ")"
    }
}
