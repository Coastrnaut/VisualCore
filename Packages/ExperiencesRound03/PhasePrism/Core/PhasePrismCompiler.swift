// PhasePrismCompiler — feature R03-G08-03 T-R03G0803-010 (agent B) (FR-R03G0803-001 … 009, 011, 012;
// SC-R03G0803-001 … 003; clarifications 2 … 5 and the second clarify session; research D2, D3, D4, D8; contract
// specs/r03-g08-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Phase Prism
// curriculum: the exact level of a recipe, the constructive seeded generator of a band shape with its twin exclusion,
// the uniqueness repair, the acceptance checks through the shared `CurriculumAcceptance.verdict`, the geometry key
// (lane mirror included), the ideas a level uses and the deterministic compilation of a manifest (or one band of it)
// through the shared `CurriculumBandAssembly`. Modelled on Bessel Fountain's compiler (R03-G07-03).
//
// Generation (research D2), every draw from the given `SeededRandom` in this fixed order, at most 64 crystal draws;
// a draw that breaks a rule below is redrawn. (1) Lanes, layers, the adjustable count and the fixed count from the
// shape; the (layer, lane) places of layers 1 … layers and lanes 0 … lanes − 2 (layer-major) fully shuffled
// (`SeededRandom.partialShuffle`) and taken in that order while they overlap no taken place of their layer, until the
// adjustable plus fixed count is met (too few: redraw); the taken places shuffled again, the first `adjustable` of
// them adjustable; per chamber in that order an arm in 0 … maxArm and a phase in 0 … 3 (the start of a fixed chamber,
// the hidden target of an adjustable one); the chambers then sorted by (layer, lane). Rule "stacked": two adjustable
// chambers on one lane pair in consecutive layers. (2) The packet count (above the lanes: redraw), distinct sources (a
// partial shuffle of the lanes), the dial count min(draw, packets) (outside the shape: redraw); the first `dials`
// packets draw a list size and a sorted allowed list (a partial shuffle of 1 … 4) and a target harmonic from it, the
// others harmonic 1 (maxArm 0) or one of 1 … 4, alone in their list. Rule "dark": an adjustable chamber that receives
// no light at the target; rule "harmonic": a harmonic dial without a fixed chamber of odd arm that receives its light.
// A chamber in layer k on lanes l, l + 1 receives a packet's light when the packet's `PhasePrismCrystal.readout` at the
// target has a nonzero numerator on lane l or l + 1 in layer k − 1 (layer 0: the source lane). (3) Beads, per packet:
// the layers from the first layer of a chamber in its reach (lane l with l + 1 ≥ source − (k − 1) and
// l ≤ source + (k − 1)) to the last that hold a full facet at the target (none: redraw); a count min(draw, those
// layers), below the shape's minimum: redraw; the deepest layer and a partial shuffle of the others, one bead per
// chosen layer on its full lane, sorted by layer. (4) Traps: the facets in (layer, lane) order dark for every packet at
// the target and on no bead; a count min(draw, those facets), below the shape's minimum: redraw; a partial shuffle of
// them, sorted by (layer, lane). Rule "unjudged": an adjustable chamber below the deepest bead or trap. (5) The start,
// at most 64 draws: per variable of `PhasePrismCrystal.variables` an offset on its domain index, −2 … 2 for a chamber
// and −⌊|allowed| / 2⌋ … ⌊|allowed| / 2⌋ for a harmonic (cyclic); a draw equal to the target or that already solves is
// skipped; the first whose `PhasePrismCrystal.dialSteps` to the target lies in the shape's moves is the start. None:
// nil. Slack is the shape's; idea and note nil.
//
// Repair (research D3): while the solver reports more than one solving setting (at most 16 rounds), the first solution
// of the certificate (odometer order) other than the target's domain-index vector is the competitor;
// `repair(_:competitor:)` scans the facets in (packet, layer, lane) order for the first whose numerator differs between
// target and competitor where either the target is full and the packet has no bead in that layer (and fewer than 8
// beads: a bead is added), or every packet leaves it dark at the target and it is on no bead (and fewer than 12 traps:
// a trap is added). No such facet, or 16 rounds without uniqueness: "ambiguous"; no certificate: "uncertified".
//
// Acceptance (contract): the target is a board of the level that the judgement solves ("targetFails"); then
// `PhasePrismSolver.solve` with the 4,000,000 work budget (a thrown `PrismSolverError` is "invalidLevel"); then
// `CurriculumAcceptance.verdict` with every check ("trivial", "unsolvable", "undecided", "uncertified", "ambiguous",
// "targetFails", "outOfBand", "overBudget" above 60, "noContrast", "unverified"), its replay
// `PhasePrismReplay.verify` on the level rebuilt with budget min(60, moves + slack). The candidate step adds
// "noCandidate" (a generate nil), "invalidLevel" (a refused level), "ambiguous" and "uncertified" from the repair, then
// "untaught" (an idea introduced after the band) and "duplicate" (the fingerprint or the geometry key already in the
// filler's seen set).
//
// Geometry key (research D4): `CanonicalJSON.fingerprint` of {lanes, layers, chambers sorted by (layer, lane),
// packets sorted by their canonical encoding, traps sorted by (layer, lane)}, the smaller (as strings) of the level's
// key and its lane mirror's (lane l → lanes − 1 − l, a chamber on l → lanes − 2 − l). Start phases and harmonics are
// part of it; id, budget, version and `certifiedImpossible` are not.
//
// Ideas (spec "Ideas"): `beads` always; `turnBack` a witness move of direction −1; `trap` at least one trap;
// `fixedChamber` a fixed chamber; `harmonicDial` an adjustable packet; `arm` a chamber with arm other than 0;
// `twoPackets` 2 or more packets; `sharedChamber` a chamber that receives light from 2 packets at the witness target;
// `wideCrystal` 6 lanes, 7 or more layers or 3 packets; never `practice`. Introduced (band indices 0 … 4 = spec bands
// 1 … 5): band 0 `beads`, `turnBack`; band 1 `trap`, `fixedChamber`; band 2 `harmonicDial`, `arm`; band 3
// `twoPackets`, `sharedChamber`; band 4 `wideCrystal`, `practice`.
//
// Compilation (clarifications 3, 4; research D4, D8): per band `CurriculumBandAssembly.assemble` with the 2 authored
// recipes first in written order (checked at budget 60 with moves 1 … 60 and their own slack, then the idea and
// duplicate checks; refused with `recipe(index:reason:)`), then the 18 generated levels of the shared filler (sorted by
// (moves, fingerprint of the "pp-key" level at budget 60)); ids pp-001 … pp-100 from the global index
// (`CurriculumText.levelID`); final budget min(60, moves + slack); variety from `LevelVarietyPlanner.planCurriculum`
// over all levels of the manifest, so `compileBand` depends only on the manifest and the band index and `compile`
// equals the concatenation of its bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Phase Prism level compiler (see the file header for the rules). Pure and deterministic.
public enum PhasePrismCompiler {
    /// The solver work budget per solve: 4,000,000 visited search nodes (`PhasePrismSolver.defaultBudget`; every
    /// level of the band table holds at most 16,384 settings).
    public static let workBudget: Int = 4_000_000

    /// The most repair rounds per candidate: 16.
    static let maxRepairs: Int = 16
    /// The id of the solve and key levels.
    static let keyID: String = "pp-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "pp"
    /// The budget levels are solved with before their final budget is known (also the largest budget).
    static let solveBudget: Int = 60
    /// The crystal draws per candidate.
    static let drawTries: Int = 64
    /// The draws for a start whose dial steps lie in the shape's moves.
    static let startTries: Int = 64
    /// The largest offset of a phase dial in a start draw: 2 quarter turns.
    static let phaseOffset: Int = 2

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its lanes, layers, chambers (with their start phases),
    /// packets (with their start harmonics and beads) and traps as given. The target is not read
    /// (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation,
    /// O(chambers² + packets · (|allowed| + |beads|) + traps · (traps + beads)).
    /// - Throws: the first ``PhasePrismError`` of the level initializer.
    public static func level(from recipe: PrismRecipe, id: String,
                             budget: Int) throws(PhasePrismError) -> PhasePrismLevel {
        try PhasePrismLevel(id: id, lanes: recipe.lanes, layers: recipe.layers, chambers: recipe.chambers,
                            packets: recipe.packets, traps: recipe.traps, budget: budget)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2; see the file header), drawing only from `random` in a fixed order;
    /// nil when no candidate fits: a shape outside the level ranges (before any draw), 64 crystal draws that each
    /// break a rule, or no start within the shape's moves after 64 start draws.
    ///
    /// Every adjustable chamber receives light at the target, no two adjustable chambers stack on one lane pair in
    /// consecutive layers, no adjustable chamber lies below the deepest bead or trap, every harmonic dial reaches a
    /// fixed chamber of odd arm; beads are full and traps dark at the target, so the judgement solves the target, a
    /// board of the level. Deterministic: the same shape and generator state give the same recipe and leave the same
    /// state. Cost: at most 64 crystal draws, each O(layers · lanes + chambers²) integer steps, two level validations
    /// and one readout per packet, then at most 64 start draws, each one judgement.
    public static func generate(_ shape: PrismBandShape, random: inout SeededRandom) -> PrismRecipe? {
        guard fits(shape) else { return nil }
        for _ in 0..<drawTries {
            guard let draft = drawCrystal(shape, random: &random) else { continue }
            guard let start = drawStart(draft.level, target: draft.target, moves: shape.moves,
                                        random: &random) else { return nil }
            var chambers: [PrismChamber] = []
            for index in 0..<draft.level.chambers.count {
                let chamber: PrismChamber = draft.level.chambers[index]
                chambers.append(PrismChamber(lane: chamber.lane, layer: chamber.layer, arm: chamber.arm,
                                             phase: start.phases[index], adjustable: chamber.adjustable))
            }
            var packets: [PrismPacket] = []
            for index in 0..<draft.level.packets.count {
                let packet: PrismPacket = draft.level.packets[index]
                packets.append(PrismPacket(source: packet.source, harmonic: start.harmonics[index],
                                           allowed: packet.allowed, beads: packet.beads))
            }
            return PrismRecipe(lanes: draft.level.lanes, layers: draft.level.layers, chambers: chambers,
                               packets: packets, traps: draft.level.traps, target: draft.target, slack: shape.slack,
                               idea: nil, note: nil)
        }
        return nil
    }

    /// A crystal and its hidden target, before the start is drawn.
    struct Draft {
        /// The level with every chamber and packet at its target value.
        let level: PhasePrismLevel
        /// The hidden target setting.
        let target: PrismSetting
    }

    /// One crystal draw (steps 1 … 4 of the file header): the draft, or nil when it breaks a rule (redraw).
    static func drawCrystal(_ shape: PrismBandShape, random: inout SeededRandom) -> Draft? {
        // (1) Crystal and chambers.
        let lanes: Int = random.int(shape.lanes)
        let layers: Int = random.int(shape.layers)
        let adjustableCount: Int = random.int(shape.adjustable)
        let fixedCount: Int = random.int(shape.fixed)
        let wanted: Int = adjustableCount + fixedCount
        var places: [PrismFacet] = []
        for layer in 1...layers {
            for lane in 0...(lanes - 2) { places.append(PrismFacet(layer: layer, lane: lane)) }
        }
        let shuffled: [PrismFacet] = random.partialShuffle(places, count: places.count)
        var taken: [PrismFacet] = []
        for place in shuffled {
            if taken.count == wanted { break }
            var free: Bool = true
            for other in taken where other.layer == place.layer && abs(other.lane - place.lane) <= 1 { free = false }
            if free { taken.append(place) }
        }
        guard taken.count == wanted else { return nil }
        let ordered: [PrismFacet] = random.partialShuffle(taken, count: taken.count)
        var chambers: [PrismChamber] = []
        for index in 0..<ordered.count {
            let arm: Int = random.int(0...shape.maxArm)
            let phase: Int = random.int(0...3)
            chambers.append(PrismChamber(lane: ordered[index].lane, layer: ordered[index].layer, arm: arm,
                                         phase: phase, adjustable: index < adjustableCount))
        }
        chambers.sort(by: chamberOrder)
        guard !hasStackedDials(chambers) else { return nil }
        // (2) Packets and the hidden target.
        let packetCount: Int = random.int(shape.packets)
        guard packetCount <= lanes else { return nil }
        let sources: [Int] = random.partialShuffle(Array(0..<lanes), count: packetCount)
        let dials: Int = min(random.int(shape.dials), packetCount)
        guard shape.dials.contains(dials) else { return nil }
        var harmonics: [Int] = []
        var lists: [[Int]] = []
        for index in 0..<packetCount {
            if index < dials {
                let size: Int = random.int(shape.dialSize)
                let allowed: [Int] = random.partialShuffle([1, 2, 3, 4], count: size).sorted()
                lists.append(allowed)
                harmonics.append(allowed[random.int(0...(allowed.count - 1))])
            } else {
                let harmonic: Int = shape.maxArm == 0 ? 1 : random.int(1...4)
                lists.append([harmonic])
                harmonics.append(harmonic)
            }
        }
        var phases: [Int] = []
        for chamber in chambers { phases.append(chamber.phase) }
        let target: PrismSetting = PrismSetting(phases: phases, harmonics: harmonics)
        var provisional: [PrismPacket] = []
        for index in 0..<packetCount {
            provisional.append(PrismPacket(source: sources[index], harmonic: harmonics[index], allowed: lists[index],
                                           beads: [PrismFacet(layer: 1, lane: 0)]))
        }
        guard let bare = try? PhasePrismLevel(id: keyID, lanes: lanes, layers: layers, chambers: chambers,
                                              packets: provisional, traps: [], budget: solveBudget) else { return nil }
        guard !hasDarkDial(bare, target: target), !hasDeafHarmonic(bare, target: target) else { return nil }
        var readouts: [OpticsReadout] = []
        for packet in 0..<packetCount { readouts.append(PhasePrismCrystal.readout(bare, target, packet: packet)) }
        // (3) Beads.
        var packets: [PrismPacket] = []
        var beadSet: Set<PrismFacet> = []
        for index in 0..<packetCount {
            guard let first = firstReachedLayer(bare, packet: index) else { return nil }
            var fullLayers: [PrismFacet] = []
            if first <= layers {
                for layer in first...layers {
                    for lane in 0..<lanes where readouts[index].isFull(layer: layer, lane: lane) {
                        fullLayers.append(PrismFacet(layer: layer, lane: lane))
                    }
                }
            }
            guard let deepest = fullLayers.last else { return nil }
            let count: Int = min(random.int(shape.beads), fullLayers.count)
            guard count >= shape.beads.lowerBound, count >= 1 else { return nil }
            var beads: [PrismFacet] = [deepest]
            beads.append(contentsOf: random.partialShuffle(Array(fullLayers.dropLast()), count: count - 1))
            beads.sort(by: facetOrder)
            for bead in beads { beadSet.insert(bead) }
            packets.append(PrismPacket(source: sources[index], harmonic: harmonics[index], allowed: lists[index],
                                       beads: beads))
        }
        // (4) Traps.
        var dark: [PrismFacet] = []
        for layer in 1...layers {
            for lane in 0..<lanes {
                let facet: PrismFacet = PrismFacet(layer: layer, lane: lane)
                guard !beadSet.contains(facet) else { continue }
                var unlit: Bool = true
                for readout in readouts where !readout.isDark(layer: layer, lane: lane) { unlit = false }
                if unlit { dark.append(facet) }
            }
        }
        let trapCount: Int = min(random.int(shape.traps), dark.count)
        guard trapCount >= shape.traps.lowerBound else { return nil }
        let traps: [PrismFacet] = random.partialShuffle(dark, count: trapCount).sorted(by: facetOrder)
        guard let level = try? PhasePrismLevel(id: keyID, lanes: lanes, layers: layers, chambers: chambers,
                                               packets: packets, traps: traps, budget: solveBudget) else { return nil }
        guard !hasUnjudgedDial(level) else { return nil }
        return Draft(level: level, target: target)
    }

    /// Up to 64 start draws (step 5 of the file header): the first draw moved from `target` that differs from it,
    /// does not already solve and whose dial steps to the target lie in `moves`; nil otherwise. Forwards to the shared
    /// ``CurriculumDraw/start(target:sizes:halfWidths:moves:tries:random:distance:solves:)`` (R03-G09-03) over the
    /// domain-index vectors of ``PhasePrismCrystal/variables(_:)``: half width ``phaseOffset`` per chamber and
    /// `count / 2` per harmonic, the same random draws in the same order as before the lift.
    static func drawStart(_ level: PhasePrismLevel, target: PrismSetting, moves: ClosedRange<Int>,
                          random: inout SeededRandom) -> PrismSetting? {
        let variables: [PrismVariable] = PhasePrismCrystal.variables(level)
        guard let goal = domainVector(level, target) else { return nil }
        var sizes: [Int] = []
        var halfWidths: [Int] = []
        for variable in variables {
            let count: Int = PhasePrismCrystal.domain(level, variable).count
            sizes.append(count)
            switch variable {
            case .chamber: halfWidths.append(phaseOffset)
            case .harmonic: halfWidths.append(count / 2)
            }
        }
        let drawn: [Int]? = CurriculumDraw.start(
            target: goal, sizes: sizes, halfWidths: halfWidths, moves: moves, tries: startTries, random: &random,
            distance: { vector in
                guard let start = PhasePrismCrystal.setting(level, values: vector) else { return nil }
                return PhasePrismCrystal.dialSteps(level, from: start, to: target)
            },
            solves: { vector in
                guard let start = PhasePrismCrystal.setting(level, values: vector) else { return true }
                return PhasePrismCrystal.judge(level, start) == .solved
            })
        guard let vector = drawn else { return nil }
        return PhasePrismCrystal.setting(level, values: vector)
    }

    // MARK: Twin exclusion

    /// The first twin-exclusion rule (research D2) that `level` breaks at `target`, in the order "stacked", "dark",
    /// "harmonic", "unjudged"; nil when it breaks none. `target` must hold one phase per chamber and one harmonic per
    /// packet. Deterministic. Cost: O(chambers² + packets · readout).
    static func twinRule(_ level: PhasePrismLevel, target: PrismSetting) -> String? {
        if hasStackedDials(level.chambers) { return "stacked" }
        if hasDarkDial(level, target: target) { return "dark" }
        if hasDeafHarmonic(level, target: target) { return "harmonic" }
        if hasUnjudgedDial(level) { return "unjudged" }
        return nil
    }

    /// Whether two adjustable chambers stand on one lane pair in consecutive layers.
    static func hasStackedDials(_ chambers: [PrismChamber]) -> Bool {
        for first in chambers where first.adjustable {
            for second in chambers where second.adjustable {
                if first.lane == second.lane && second.layer == first.layer + 1 { return true }
            }
        }
        return false
    }

    /// Whether an adjustable chamber receives no light from any packet at `target`.
    static func hasDarkDial(_ level: PhasePrismLevel, target: PrismSetting) -> Bool {
        var readouts: [OpticsReadout] = []
        for packet in 0..<level.packets.count {
            readouts.append(PhasePrismCrystal.readout(level, target, packet: packet))
        }
        for chamber in level.chambers where chamber.adjustable {
            var lit: Bool = false
            for packet in 0..<level.packets.count
            where receives(chamber, source: level.packets[packet].source, readout: readouts[packet]) {
                lit = true
            }
            if !lit { return true }
        }
        return false
    }

    /// Whether an adjustable packet's light reaches no fixed chamber of odd arm at `target`.
    static func hasDeafHarmonic(_ level: PhasePrismLevel, target: PrismSetting) -> Bool {
        for packet in 0..<level.packets.count where level.packets[packet].isAdjustable {
            let readout: OpticsReadout = PhasePrismCrystal.readout(level, target, packet: packet)
            var heard: Bool = false
            for chamber in level.chambers where !chamber.adjustable && chamber.arm % 2 == 1 {
                if receives(chamber, source: level.packets[packet].source, readout: readout) { heard = true }
            }
            if !heard { return true }
        }
        return false
    }

    /// Whether an adjustable chamber lies below the deepest bead or trap of the level.
    static func hasUnjudgedDial(_ level: PhasePrismLevel) -> Bool {
        var deepest: Int = 0
        for packet in level.packets { for bead in packet.beads { deepest = max(deepest, bead.layer) } }
        for trap in level.traps { deepest = max(deepest, trap.layer) }
        for chamber in level.chambers where chamber.adjustable && chamber.layer > deepest { return true }
        return false
    }

    /// Whether `chamber` receives light from the packet of `source` whose readout is `readout`: in layer 1 when the
    /// source is one of its lanes, deeper when a numerator of the layer above is nonzero on one of its lanes.
    static func receives(_ chamber: PrismChamber, source: Int, readout: OpticsReadout) -> Bool {
        if chamber.layer == 1 { return source == chamber.lane || source == chamber.lane + 1 }
        return readout.numerator(layer: chamber.layer - 1, lane: chamber.lane) != 0
            || readout.numerator(layer: chamber.layer - 1, lane: chamber.lane + 1) != 0
    }

    /// The first layer of a chamber within the reach of packet `packet` (lane l in layer k with
    /// l + 1 ≥ source − (k − 1) and l ≤ source + (k − 1)), or nil when no chamber is in its reach.
    static func firstReachedLayer(_ level: PhasePrismLevel, packet: Int) -> Int? {
        let source: Int = level.packets[packet].source
        var first: Int? = nil
        for chamber in level.chambers {
            let reach: Int = chamber.layer - 1
            guard chamber.lane + 1 >= source - reach, chamber.lane <= source + reach else { continue }
            first = min(first ?? chamber.layer, chamber.layer)
        }
        return first
    }

    // MARK: Repair

    /// `recipe` with one added bead or trap that its target and `competitor` light differently (research D3; see the
    /// file header): the first facet in (packet, layer, lane) order whose numerator differs where the target is full
    /// and the packet has no bead in that layer and fewer than 8 beads (a bead, kept sorted by layer), or where every
    /// packet is dark at the target, no bead lies and fewer than 12 traps stand (a trap, kept sorted by (layer,
    /// lane)). Nil when the recipe's level is refused, `competitor` or the target is not a board of it, `competitor`
    /// equals the target, or no facet separates them.
    ///
    /// Deterministic (no random source). Cost: one level validation and 2 · packets readouts, O(packets · layers ·
    /// (lanes + chambers)).
    public static func repair(_ recipe: PrismRecipe, competitor: PrismSetting) -> PrismRecipe? {
        guard let level = try? Self.level(from: recipe, id: keyID, budget: solveBudget) else { return nil }
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: level)
        guard competitor != recipe.target, puzzle.isBoard(competitor), puzzle.isBoard(recipe.target) else {
            return nil
        }
        var wanted: [OpticsReadout] = []
        var rival: [OpticsReadout] = []
        for packet in 0..<level.packets.count {
            wanted.append(PhasePrismCrystal.readout(level, recipe.target, packet: packet))
            rival.append(PhasePrismCrystal.readout(level, competitor, packet: packet))
        }
        var beadSet: Set<PrismFacet> = []
        for packet in level.packets { for bead in packet.beads { beadSet.insert(bead) } }
        for packet in 0..<level.packets.count {
            for layer in 1...level.layers {
                for lane in 0..<level.lanes {
                    let goal: Int = wanted[packet].numerator(layer: layer, lane: lane)
                    guard goal != rival[packet].numerator(layer: layer, lane: lane) else { continue }
                    let facet: PrismFacet = PrismFacet(layer: layer, lane: lane)
                    let owner: PrismPacket = level.packets[packet]
                    var layerFree: Bool = true
                    for bead in owner.beads where bead.layer == layer { layerFree = false }
                    if wanted[packet].isFull(layer: layer, lane: lane) && layerFree
                        && owner.beads.count < PhasePrismLevel.beadRange.upperBound {
                        var beads: [PrismFacet] = owner.beads
                        beads.append(facet)
                        beads.sort(by: facetOrder)
                        var packets: [PrismPacket] = recipe.packets
                        packets[packet] = PrismPacket(source: owner.source, harmonic: owner.harmonic,
                                                      allowed: owner.allowed, beads: beads)
                        return replacing(recipe, packets: packets, traps: recipe.traps)
                    }
                    var unlit: Bool = true
                    for readout in wanted where !readout.isDark(layer: layer, lane: lane) { unlit = false }
                    if unlit && !beadSet.contains(facet) && recipe.traps.count < PhasePrismLevel.maxTraps {
                        var traps: [PrismFacet] = recipe.traps
                        traps.append(facet)
                        traps.sort(by: facetOrder)
                        return replacing(recipe, packets: recipe.packets, traps: traps)
                    }
                }
            }
        }
        return nil
    }

    /// `recipe` after the repair rounds of the candidate step (research D3): each round builds the "pp-key" level at
    /// budget 60 and solves it; while it is solved with more than one solving setting, the certificate's first
    /// solution other than the target's domain-index vector is the competitor and ``repair(_:competitor:)`` adds one
    /// bead or trap. The recipe as it stands when the level is unique, not solved (acceptance reports why) or its
    /// target is not a board; "invalidLevel" for a refused level or solve; "uncertified" for a solve with more than
    /// one solving setting and no certificate; "ambiguous" when no competitor, no repair or no round is left.
    ///
    /// Deterministic. Cost: at most ``maxRepairs`` + 1 level validations and solves within ``workBudget``.
    static func repaired(_ recipe: PrismRecipe) -> Result<PrismRecipe, CurriculumRejection> {
        var current: PrismRecipe = recipe
        var rounds: Int = 0
        while true {
            let level: PhasePrismLevel
            do {
                level = try Self.level(from: current, id: keyID, budget: solveBudget)
            } catch {
                return .failure(CurriculumRejection(reason: "invalidLevel"))
            }
            let result: PrismSolverResult
            do {
                result = try PhasePrismSolver.solve(level, start: nil, budget: workBudget)
            } catch {
                return .failure(CurriculumRejection(reason: "invalidLevel"))
            }
            guard case .solved(let witness) = result, witness.solutionCount > 1 else { return .success(current) }
            guard let certificate = witness.certificate else {
                return .failure(CurriculumRejection(reason: "uncertified"))
            }
            guard let goal = domainVector(level, current.target) else { return .success(current) }
            guard rounds < maxRepairs,
                  let rival = competitor(level, goal: goal, solutions: certificate.solutions),
                  let next = repair(current, competitor: rival) else {
                return .failure(CurriculumRejection(reason: "ambiguous"))
            }
            current = next
            rounds += 1
        }
    }

    /// The domain-index vector of `setting` over ``PhasePrismCrystal/variables(_:)``; nil when a value is not in its
    /// variable's domain or `setting` has another length than the level's.
    static func domainVector(_ level: PhasePrismLevel, _ setting: PrismSetting) -> [Int]? {
        guard setting.phases.count == level.chambers.count, setting.harmonics.count == level.packets.count else {
            return nil
        }
        var vector: [Int] = []
        for variable in PhasePrismCrystal.variables(level) {
            let options: [Int] = PhasePrismCrystal.domain(level, variable)
            guard let index = options.firstIndex(of: PhasePrismSolver.value(of: variable, in: setting)) else {
                return nil
            }
            vector.append(index)
        }
        return vector
    }

    /// The first of `solutions` (odometer order) other than `goal` (the shared
    /// ``CurriculumDraw/competitor(goal:solutions:)``, R03-G09-03), as a setting
    /// (``PhasePrismCrystal/setting(_:values:)``); nil when every solution is `goal` or the first other one is not a
    /// vector of the level.
    static func competitor(_ level: PhasePrismLevel, goal: [Int], solutions: [[Int]]) -> PrismSetting? {
        guard let solution = CurriculumDraw.competitor(goal: goal, solutions: solutions) else { return nil }
        return PhasePrismCrystal.setting(level, values: solution)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified",
    /// "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The idea and duplicate checks need the
    /// band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any setting (not a board of the level, or not solved, is "targetFails");
    /// `moves` any range; `slack` any integer. Deterministic. Cost: one judgement, one solve within ``workBudget``
    /// (with its contrast judgements), at most one level validation and one replay.
    public static func accept(_ level: PhasePrismLevel, target: PrismSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<PrismWitness, CurriculumRejection> {
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: level)
        guard puzzle.isBoard(target), PhasePrismCrystal.judge(level, target) == .solved else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: PrismSolverResult
        do {
            result = try PhasePrismSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let witness):
            let summary: CurriculumSolveSummary = CurriculumSolveSummary(
                kind: .solved, certified: witness.certificate != nil, unique: witness.isUnique,
                targetMatches: witness.target == target, moveCount: witness.moveCount,
                hasContrast: witness.contrast != nil)
            let rejection: CurriculumRejection? = CurriculumAcceptance.verdict(
                summary, moves: moves, slack: slack, largestBudget: solveBudget,
                replays: { () -> Bool in
                    let budget: Int = min(solveBudget, witness.moveCount + slack)
                    guard let finalLevel = rebudgeted(level, budget: budget) else { return false }
                    return PhasePrismReplay.verify(finalLevel, witness: witness)
                })
            if let rejection { return .failure(rejection) }
            return .success(witness)
        case .trivial: kind = .trivial
        case .unsolvable: kind = .unsolvable
        case .undecided: kind = .undecided
        }
        let summary: CurriculumSolveSummary = CurriculumSolveSummary(
            kind: kind, certified: nil, unique: false, targetMatches: nil, moveCount: 0, hasContrast: false)
        let rejection: CurriculumRejection? = CurriculumAcceptance.verdict(
            summary, moves: moves, slack: slack, largestBudget: solveBudget, replays: { () -> Bool in false })
        return .failure(rejection ?? CurriculumRejection(reason: kind.rawValue))
    }

    // MARK: Geometry key

    /// The geometry key of `level` (research D4; see the file header): the smaller (as strings) of the
    /// `CanonicalJSON.fingerprint`s of its crystal and of its lane mirror, each with chambers sorted by (layer, lane),
    /// packets by their canonical encoding and traps by (layer, lane). Levels that differ only in id, budget, version
    /// or flag, that list the same chambers, packets or traps in another order, or that are lane mirrors of each
    /// other share it; a moved bead changes it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: O(items log items) plus two encodings and hashes of at most
    /// 24 chambers, 3 packets and 12 traps.
    public static func geometryKey(_ level: PhasePrismLevel) -> String {
        let plain: String = keyText(lanes: level.lanes, layers: level.layers, chambers: level.chambers,
                                    packets: level.packets, traps: level.traps)
        let lanes: Int = level.lanes
        var chambers: [PrismChamber] = []
        for chamber in level.chambers {
            chambers.append(PrismChamber(lane: lanes - 2 - chamber.lane, layer: chamber.layer, arm: chamber.arm,
                                         phase: chamber.phase, adjustable: chamber.adjustable))
        }
        var packets: [PrismPacket] = []
        for packet in level.packets {
            var beads: [PrismFacet] = []
            for bead in packet.beads { beads.append(PrismFacet(layer: bead.layer, lane: lanes - 1 - bead.lane)) }
            packets.append(PrismPacket(source: lanes - 1 - packet.source, harmonic: packet.harmonic,
                                       allowed: packet.allowed, beads: beads))
        }
        var traps: [PrismFacet] = []
        for trap in level.traps { traps.append(PrismFacet(layer: trap.layer, lane: lanes - 1 - trap.lane)) }
        let mirror: String = keyText(lanes: lanes, layers: level.layers, chambers: chambers, packets: packets,
                                     traps: traps)
        return min(plain, mirror)
    }

    /// The crystal of the geometry key: lanes, layers and the sorted chambers, packets and traps.
    struct KeyCrystal: Encodable {
        let lanes: Int
        let layers: Int
        let chambers: [PrismChamber]
        let packets: [PrismPacket]
        let traps: [PrismFacet]
    }

    /// The fingerprint of one orientation of a crystal with its items sorted (see ``geometryKey(_:)``).
    static func keyText(lanes: Int, layers: Int, chambers: [PrismChamber], packets: [PrismPacket],
                        traps: [PrismFacet]) -> String {
        var texts: [String] = []
        for packet in packets {
            let data: Data = (try? CanonicalJSON.data(packet)) ?? Data()
            texts.append(String(decoding: data, as: UTF8.self))
        }
        let order: [Int] = Array(0..<packets.count).sorted { (a: Int, b: Int) -> Bool in texts[a] < texts[b] }
        var orderedPackets: [PrismPacket] = []
        for index in order { orderedPackets.append(packets[index]) }
        return CanonicalJSON.fingerprint(KeyCrystal(lanes: lanes, layers: layers,
                                                    chambers: chambers.sorted(by: chamberOrder),
                                                    packets: orderedPackets, traps: traps.sorted(by: facetOrder)))
    }

    // MARK: Ideas

    /// The ideas a level and its witness use (spec "Ideas"; see the file header): `beads` always; `turnBack`, `trap`,
    /// `fixedChamber`, `harmonicDial`, `arm`, `twoPackets`, `sharedChamber` (at the witness target) and `wideCrystal`
    /// by their rules; never `practice`.
    ///
    /// Range: a checked level and a witness whose target holds one phase per chamber and one harmonic per packet (else
    /// `sharedChamber` is read at the level's start). Deterministic. Cost: O(moves + chambers · packets) plus one
    /// readout per packet.
    public static func ideas(_ level: PhasePrismLevel, witness: PrismWitness) -> Set<PrismIdea> {
        var result: Set<PrismIdea> = [.beads]
        for move in witness.moves where move.direction == -1 { result.insert(.turnBack) }
        if !level.traps.isEmpty { result.insert(.trap) }
        for chamber in level.chambers {
            if !chamber.adjustable { result.insert(.fixedChamber) }
            if chamber.arm != 0 { result.insert(.arm) }
        }
        for packet in level.packets where packet.isAdjustable { result.insert(.harmonicDial) }
        if level.packets.count >= 2 { result.insert(.twoPackets) }
        let target: PrismSetting = witness.target.phases.count == level.chambers.count
            && witness.target.harmonics.count == level.packets.count ? witness.target : level.startSetting
        var readouts: [OpticsReadout] = []
        for packet in 0..<level.packets.count {
            readouts.append(PhasePrismCrystal.readout(level, target, packet: packet))
        }
        for chamber in level.chambers {
            var count: Int = 0
            for packet in 0..<level.packets.count
            where receives(chamber, source: level.packets[packet].source, readout: readouts[packet]) {
                count += 1
            }
            if count >= 2 { result.insert(.sharedChamber) }
        }
        if level.lanes == 6 || level.layers >= 7 || level.packets.count == 3 { result.insert(.wideCrystal) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `beads`, `turnBack`; band 1
    /// `trap`, `fixedChamber`; band 2 `harmonicDial`, `arm`; band 3 `twoPackets`, `sharedChamber`; band 4
    /// `wideCrystal`, `practice`. Deterministic. Cost: O(1).
    static func introduction(of idea: PrismIdea) -> Int {
        switch idea {
        case .beads, .turnBack: 0
        case .trap, .fixedChamber: 1
        case .harmonicDial, .arm: 2
        case .twoPackets, .sharedChamber: 3
        case .wideCrystal, .practice: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier.
    static func isTaught(_ ideas: Set<PrismIdea>, band: Int) -> Bool {
        for idea in ideas where introduction(of: idea) > band { return false }
        return true
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: PrismRecipe
        let witness: PrismWitness
    }

    /// Compiles `manifest` into its curriculum: the concatenation of ``compileBand(_:band:)`` for every band, the
    /// summed rejection counts, and a final check that no geometry key repeats across bands.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``PrismCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: PrismCurriculumManifest) throws(PrismCurriculumError) -> PrismCurriculum {
        var entries: [PrismCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<manifest.shapes.count {
            let part: (entries: [PrismCurriculumEntry], rejections: [String: Int]) =
                try compileDetailed(manifest, band: band)
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { totals[reason, default: 0] += count }
        }
        var seen: Set<String> = []
        for entry in entries {
            guard seen.insert(geometryKey(entry.level)).inserted else {
                throw .exhausted(band: entry.band, level: entry.index, rejections: ["duplicate": 1])
            }
        }
        return PrismCurriculum(id: manifest.id, seed: manifest.seed, entries: entries, rejections: totals)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation (at most 64 crystal and 64 start draws), up to
    /// ``maxRepairs`` + 2 level builds and solves and one acceptance, plus the authored checks, the final builds and
    /// one variety plan of the manifest.
    /// - Throws: ``PrismCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``PrismCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``PrismCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses (its
    ///   refused field's reason code), that fails acceptance (the rejection key), that uses an idea introduced after
    ///   its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``PrismCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted attempt,
    ///   with that level's rejection counts.
    public static func compileBand(_ manifest: PrismCurriculumManifest,
                                   band: Int) throws(PrismCurriculumError) -> [PrismCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: PrismCurriculumManifest, band: Int
    ) throws(PrismCurriculumError) -> (entries: [PrismCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: PrismBandShape = manifest.shapes[band]
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: PrismCurriculumManifest.perBand,
            authored: PrismCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: shape.attempts, seed: manifest.seed, as: PrismCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(PrismCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let entries: [PrismCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe at budget 60 with moves 1 … 60 and its own slack, then its ideas against `band`,
    /// and records its key and fingerprint.
    static func checkAuthored(_ recipe: PrismRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(PrismCurriculumError) -> Accepted {
        let level: PhasePrismLevel
        do throws(PhasePrismError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: PrismWitness
        switch accept(level, target: recipe.target, moves: 1...solveBudget, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return Accepted(recipe: recipe, witness: witness)
    }

    /// One generation attempt for band `band`: generate, build, repair, rebuild, accept, the idea check and the
    /// duplicate check; the candidate (order = moves, fingerprint and key of the "pp-key" level at budget 60) or the
    /// rejection key.
    static func candidate(_ shape: PrismBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let fixed: PrismRecipe
        switch repaired(recipe) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: PhasePrismLevel
        do {
            level = try Self.level(from: fixed, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: PrismWitness
        switch accept(level, target: fixed.target, moves: shape.moves, slack: fixed.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            return .failure(CurriculumRejection(reason: "untaught"))
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(CurriculumRejection(reason: "duplicate"))
        }
        return .success(CurriculumCandidate(value: Accepted(recipe: fixed, witness: witness),
                                            order: witness.moveCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids pp-001 …, final budgets, witness fields and variety.
    private static func finalEntries(_ manifest: PrismCurriculumManifest, band: Int,
                                     ordered: [Accepted]) throws(PrismCurriculumError) -> [PrismCurriculumEntry] {
        let perBand: Int = PrismCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [PrismCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: PrismRecipe = ordered[position].recipe
            let witness: PrismWitness = ordered[position].witness
            let budget: Int = min(solveBudget, witness.moveCount + recipe.slack)
            let level: PhasePrismLevel
            do throws(PhasePrismError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: budget)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            entries.append(PrismCurriculumEntry(
                index: index, band: band, level: level, target: witness.target, moves: witness.moves,
                moveCount: witness.moveCount, changedVariables: witness.changedVariables,
                solutionCount: witness.solutionCount, contrast: witness.contrast, idea: recipe.idea, note: recipe.note,
                palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// The variety specification of the curriculum (research D8): scope "r03-g08", palettes quartz, amethyst,
    /// citrine, opal and sapphire, glow 0.6 … 1.0, beadPulse 0.8 … 1.2, facetSheen 0.85 … 1.15.
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g08", palettes: ["quartz", "amethyst", "citrine", "opal", "sapphire"],
                                   ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "beadPulse", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "facetSheen", lower: 0.85, upper: 1.15)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Helpers

    /// Whether `shape` can give a checked level at all: lanes, layers and packets inside the level ranges; dials
    /// within 0 … packets' upper bound; list sizes within 2 … 4; adjustable chambers within 1 … 8; fixed chambers at
    /// least 0; arms within 0 … 3; beads within 1 … 8; traps within 0 … 12; moves at least 1.
    static func fits(_ shape: PrismBandShape) -> Bool {
        CurriculumText.isWithin(shape.lanes, PhasePrismLevel.laneRange)
            && CurriculumText.isWithin(shape.layers, PhasePrismLevel.layerRange)
            && CurriculumText.isWithin(shape.packets, PhasePrismLevel.packetRange)
            && CurriculumText.isWithin(shape.dials, 0...shape.packets.upperBound)
            && CurriculumText.isWithin(shape.dialSize, 2...4)
            && CurriculumText.isWithin(shape.adjustable, 1...PhasePrismLevel.maxAdjustableChambers)
            && shape.fixed.lowerBound >= 0
            && shape.maxArm >= 0 && shape.maxArm <= 3
            && CurriculumText.isWithin(shape.beads, PhasePrismLevel.beadRange)
            && CurriculumText.isWithin(shape.traps, 0...PhasePrismLevel.maxTraps)
            && shape.moves.lowerBound >= 1
    }

    /// `setting` with `variable` set to `value`.
    static func assign(_ variable: PrismVariable, _ value: Int, in setting: inout PrismSetting) {
        switch variable {
        case let .harmonic(packet): setting.harmonics[packet] = value
        case let .chamber(chamber): setting.phases[chamber] = value
        }
    }

    /// The order of chambers: layer, then lane.
    static func chamberOrder(_ a: PrismChamber, _ b: PrismChamber) -> Bool {
        a.layer != b.layer ? a.layer < b.layer : a.lane < b.lane
    }

    /// The order of facets: layer, then lane.
    static func facetOrder(_ a: PrismFacet, _ b: PrismFacet) -> Bool {
        a.layer != b.layer ? a.layer < b.layer : a.lane < b.lane
    }

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: PhasePrismLevel, budget: Int) -> PhasePrismLevel? {
        try? PhasePrismLevel(id: level.id, lanes: level.lanes, layers: level.layers, chambers: level.chambers,
                             packets: level.packets, traps: level.traps, budget: budget,
                             certifiedImpossible: level.certifiedImpossible)
    }

    /// `recipe` with `packets` and `traps` in place of its own.
    private static func replacing(_ recipe: PrismRecipe, packets: [PrismPacket],
                                  traps: [PrismFacet]) -> PrismRecipe {
        PrismRecipe(lanes: recipe.lanes, layers: recipe.layers, chambers: recipe.chambers, packets: packets,
                    traps: traps, target: recipe.target, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }
}
