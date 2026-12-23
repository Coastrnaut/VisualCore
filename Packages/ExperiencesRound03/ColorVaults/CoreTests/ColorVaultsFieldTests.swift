// ColorVaultsFieldTests — feature R03-G16-01 T-R03G1601-010 (FR-R03G1601-004 … 007, 010, 011; SC-R03G1601-004,
// 008; spec decisions 1 … 5; research S1 … S4, S6). The gate ids, the hues, light, walls, readouts and judgements
// against the independent evaluation of `VaultFixtures` (its own modulo, arc test and sibling loop), the nested turn
// against the shared `DriveTree.turned`, the named vaults, the solution counts, the prefix-sound constraint form
// (equal to a brute-force check of the decided chambers on every prefix), the variables and domain, the gate turns,
// the readout hash, the judgement digest and the descriptions.
//
// Predictions of the independent model (outside the repository, 2026-12-23), repeated here:
// - r03-g16-fx-small: start hues 9, 6, 2, 5, 1, 4, 6 with chamber 6 dark (unmatched:2,3,4,6:5:); solution hues 9, 6,
//   0, 2, 10, 1, 3 with chamber 5 dark; 6 turns at the start; at gates 2, 3, 4 = 1, 1, 1 the hues 9, 6, 10, 7, 8, 6, 8,
//   all lit, and the sibling clash 4–6.
// - The readout hash of the fixture's solution 6cdd77e4…fa425ce1 and the judgement digest of the fixture f0087d4a…
//   5223ad39f (1,728 reachable settings), both over the texts written in this file.
// - Named vaults: counterexample 1 at shift 0 clashes with the outer vault (unmatched:::0-3); r03-g16-deep at gates 1,
//   3 = 4, 0 leaves chambers 2 and 3 dark with hue 8 (no clash; chamber 3's hue target 8 astray); r03-g16-fan at gates
//   1, 3 = 0, 8 shows the dark chamber 2 and the lit chamber 3 both at hue 9 (no clash) and chamber 1 echoing the
//   outer vault (unmatched:1,3::0-1).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsFieldTests {
    typealias Level = ColorVaultsLevel
    typealias Field = ColorVaultsField
    typealias F = VaultFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g16-fx-small solution. "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; a "RECORD" pin fails.
    static let pinnedSolutionReadout: String =
        "6cdd77e4e4f105fcc5c852dda54b921916e98f92ee4bbc0746aed092fa425ce1"

    /// The pinned judgement digest of r03-g16-fx-small (1,728 reachable settings). "RECORD" likewise.
    static let pinnedSmallDigest: String =
        "f0087d4a01a363d9b6dd0a2ae08eada43709632304a156c0184477a5223ad39f"

    // MARK: Independent helpers

    /// The hue step of `value` (any integer, wrapped).
    static func step(_ value: Int) -> HueStep {
        HueStep(wrapping: value)
    }

    /// Every vector of `length` entries in 0 ..< `size`, in lexicographic order (an odometer).
    static func vectors(length: Int, size: Int) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: length)
        while true {
            result.append(current)
            var position: Int = length - 1
            while position >= 0 && current[position] == size - 1 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] += 1
        }
    }

    /// The setting of the full value vector `values` (one shift per turnable gate), by plain assignment.
    static func plainSetting(_ level: Level, _ values: [Int]) -> VaultSetting {
        var setting: VaultSetting = VaultSetting(shifts: level.shifts)
        let gates: [Int] = F.plainTurnable(level)
        for position in 0..<gates.count { setting.shifts[gates[position]] = values[position] }
        return setting
    }

    /// The raw values of `hues`.
    static func raw(_ hues: [HueStep]) -> [Int] {
        var result: [Int] = []
        for hue in hues { result.append(hue.rawValue) }
        return result
    }

    /// The readout-hash mark of a stored target: "-" none, "x" dark, "h<n>" a hue.
    static func plainTargetMark(_ target: Int) -> String {
        if target == -1 { return "-" }
        return target == 12 ? "x" : "h\(target)"
    }

    /// The readout text by the independent evaluation (the format of `readoutHash`).
    static func plainReadoutText(_ level: Level, _ setting: VaultSetting) -> String {
        let hues: [Int] = F.plainHues(level, setting)
        let lit: [Bool] = F.plainLit(level, setting)
        var chambers: [String] = []
        for chamber in 0..<level.parents.count {
            let parent: String = chamber == 0 ? "-" : String(level.parents[chamber])
            let head: String = "\(chamber):" + parent + "h\(hues[chamber])" + (lit[chamber] ? "l" : "d")
            var holds: String = ""
            if let value = F.plainHolds(level, setting, chamber: chamber) { holds = value ? "+" : "!" }
            chambers.append(head + Self.plainTargetMark(level.targets[chamber]) + holds)
        }
        var gates: [String] = []
        for gate in 1..<level.parents.count {
            let dial: String = "\(gate):s\(setting.shifts[gate])"
            let body: String = dial + "f\(level.filterStarts[gate])w\(level.filterWidths[gate])"
            gates.append(body + (level.pinned.contains(gate) ? "#" : ""))
        }
        var clashes: [String] = []
        for wall in F.plainWalls(level) where lit[wall[0]] && lit[wall[1]] && hues[wall[0]] == hues[wall[1]] {
            clashes.append("\(wall[0])-\(wall[1])")
        }
        var text: String = "vault n\(level.parents.count) s\(level.source)\n"
        text += "chambers " + chambers.joined(separator: ";") + "\n"
        text += "gates " + gates.joined(separator: ";") + "\n"
        text += "clashes " + clashes.joined(separator: ",") + "\n"
        return text + "judgement " + F.plainJudge(level, setting) + "\n"
    }

    /// The independent digest text: one line per reachable setting, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, settings: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for setting in reached { text += F.plainLine(setting) + " " + F.plainVerdict(level, setting) + "\n" }
        return (text, reached.count)
    }

    /// The number of mismatches between the kernel and the independent evaluation at `setting`: hues, light, walls,
    /// readout and both judgements.
    static func mismatches(_ level: Level, _ setting: VaultSetting) -> Int {
        var count: Int = 0
        let hues: [Int] = F.plainHues(level, setting)
        let lit: [Bool] = F.plainLit(level, setting)
        if Self.raw(Field.hues(level, setting)) != hues { count += 1 }
        if Field.lit(level, setting) != lit { count += 1 }
        let walls: [[Int]] = F.plainWalls(level)
        if Field.walls(level) != walls { count += 1 }
        let readout: VaultReadout = Field.readout(level, setting)
        let chamberCount: Int = level.parents.count
        if readout.chambers.count != chamberCount || readout.gates.count != chamberCount - 1 { return count + 1 }
        for chamber in 0..<chamberCount {
            var depth: Int = 0
            var walker: Int = chamber
            while walker != 0 {
                walker = level.parents[walker]
                depth += 1
            }
            let target: VaultTarget = VaultTarget(stored: level.targets[chamber]) ?? VaultTarget.none
            let expected: VaultChamberReadout = VaultChamberReadout(
                parent: chamber == 0 ? nil : level.parents[chamber], depth: depth, hue: Self.step(hues[chamber]),
                glyph: Self.step(hues[chamber]).glyph, isLit: lit[chamber], target: target,
                targetHolds: F.plainHolds(level, setting, chamber: chamber))
            if readout.chambers[chamber] != expected { count += 1 }
        }
        for gate in 1..<chamberCount {
            let expected: VaultGateReadout = VaultGateReadout(chamber: gate, shift: setting.shifts[gate],
                                                              filterStart: level.filterStarts[gate],
                                                              filterWidth: level.filterWidths[gate],
                                                              isPinned: level.pinned.contains(gate))
            if readout.gates[gate - 1] != expected { count += 1 }
        }
        var clashes: [[Int]] = []
        for wall in walls where lit[wall[0]] && lit[wall[1]] && hues[wall[0]] == hues[wall[1]] { clashes.append(wall) }
        if readout.clashes != clashes { count += 1 }
        if Field.physicalJudge(level, setting).canonicalText != F.plainJudge(level, setting) { count += 1 }
        if Field.judge(level, setting).canonicalText != F.plainVerdict(level, setting) { count += 1 }
        return count
    }

    // MARK: Gate ids

    @Test func gateIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.dozen(), try F.duo()]
        for level in levels {
            var ids: Set<String> = []
            for control in 1..<level.chamberCount {
                let expected: String = "g" + String(control)
                #expect(Field.gateID(level, control: control) == expected, "\(level.id) gate \(control)")
                #expect(Field.control(level, id: expected) == control, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.chamberCount - 1, "\(level.id): one id per gate")
            #expect(Field.gateID(level, control: 0) == nil, "\(level.id): the outer vault has no gate")
            #expect(Field.gateID(level, control: -1) == nil, "\(level.id) control −1")
            #expect(Field.gateID(level, control: level.chamberCount) == nil, "\(level.id) past the chambers")
        }
        let small: Level = levels[0]
        for gate in 1...6 { #expect(Field.control(small, id: "g\(gate)") == gate, "g\(gate) on the fixture") }
        #expect(Field.control(small, id: "g1") == 1 && Field.control(small, id: "g5") == 5, "pinned gates have ids")
        let refused: [String] = ["g0", "g7", "g01", "g-1", "g+1", "G2", "g", "h2", "", " g1", "g1 ", "gg1", "g 1",
                                 "g٣", "x"]
        for text in refused { #expect(Field.control(small, id: text) == nil, "\(text) is refused") }
        let dozen: Level = levels[1]
        #expect(Field.control(dozen, id: "g11") == 11 && Field.control(dozen, id: "g12") == nil, "two digits")
    }

    // MARK: Hues, light, walls and readouts

    @Test func fixtureStartAndSolutionHues() throws {
        let small: Level = try F.fxSmall()
        #expect(Self.raw(Field.hues(small, small.startSetting)) == [9, 6, 2, 5, 1, 4, 6], "the spec's start hues")
        #expect(Field.lit(small, small.startSetting) == [true, true, true, true, true, true, false],
                "chamber 6 dark: 6 lies on its arc 4 … 7")
        #expect(Self.raw(Field.hues(small, F.fxSolution)) == [9, 6, 0, 2, 10, 1, 3], "the spec's solution hues")
        #expect(Field.lit(small, F.fxSolution) == [true, true, true, true, true, false, true],
                "chamber 5 dark: 1 lies on its arc 1 … 2")
        let walls: [[Int]] = [[0, 1], [0, 2], [1, 2], [1, 3], [3, 4], [3, 5], [3, 6], [4, 5], [4, 6], [5, 6]]
        #expect(Field.walls(small) == walls, "the spec's ten walls")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Self.raw(Field.hues(level, level.startSetting)) == F.startHues[index], "\(level.id) start hues")
            #expect(Field.lit(level, level.startSetting) == F.startLit[index], "\(level.id) start light")
            #expect(F.plainHues(level, level.startSetting) == F.startHues[index], "\(level.id) plain hues")
            #expect(F.plainLit(level, level.startSetting) == F.startLit[index], "\(level.id) plain light")
            #expect(Field.walls(level) == F.plainWalls(level), "\(level.id) walls")
        }
        let short: VaultSetting = VaultSetting(shifts: [0, 9])
        #expect(Self.raw(Field.hues(small, short)) == [9, 6, 2, 5, 1, 4, 6], "missing entries read the start shifts")
        let long: VaultSetting = VaultSetting(shifts: [5, 9, 5, 11, 8, 11, 1, 4])
        #expect(Self.raw(Field.hues(small, long)) == [9, 6, 2, 5, 1, 4, 6], "shift 0 and extra entries are ignored")
        let odd: VaultSetting = VaultSetting(shifts: [0, 9, -7, 23, Int.max, Int.min, 1])
        #expect(Field.hues(small, odd).count == 7, "unchecked shifts never trap")
    }

    @Test func everySettingOfThreeSmallLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.twin(), try F.fan()]
        let expectedCounts: [Int] = [1_728, 144, 144]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let all: [VaultSetting] = F.allSettings(level)
            #expect(all.count == expectedCounts[position], "\(level.id) settings")
            var count: Int = 0
            for setting in all { count += Self.mismatches(level, setting) }
            #expect(count == 0, "\(level.id): hues, light, walls, readouts and judgements equal the plain evaluation")
        }
    }

    @Test func pseudoRandomSettingsOfEveryLevelMatchTheIndependentEvaluation() throws {
        var generator: F.LCG = F.LCG(seed: 1)
        for level in try F.fixtures() {
            var count: Int = 0
            for _ in 0..<200 {
                var setting: VaultSetting = level.startSetting
                for gate in level.turnableGates { setting.shifts[gate] = generator.next(below: 12) }
                count += Self.mismatches(level, setting)
            }
            #expect(count == 0, "\(level.id): 200 settings from the LCG (seed 1)")
        }
    }

    @Test func readoutListsEveryChamberAndGate() throws {
        let small: Level = try F.fxSmall()
        let start: VaultReadout = Field.readout(small, small.startSetting)
        #expect(start.chambers.count == 7 && start.gates.count == 6 && start.clashes.isEmpty)
        let outer: VaultChamberReadout = VaultChamberReadout(parent: nil, depth: 0, hue: Self.step(9),
                                                             glyph: Self.step(9).glyph, isLit: true,
                                                             target: VaultTarget.none, targetHolds: nil)
        #expect(start.chambers[0] == outer, "the outer vault: source hue 9, lit, no target")
        let shaded: VaultChamberReadout = VaultChamberReadout(parent: 3, depth: 3, hue: Self.step(6),
                                                              glyph: Self.step(6).glyph, isLit: false,
                                                              target: .hue(Self.step(3)), targetHolds: false)
        #expect(start.chambers[6] == shaded, "chamber 6: hue 6 on its arc, dark, target hue 3 astray")
        let leaking: VaultChamberReadout = VaultChamberReadout(parent: 3, depth: 3, hue: Self.step(4),
                                                               glyph: Self.step(4).glyph, isLit: true, target: .dark,
                                                               targetHolds: false)
        #expect(start.chambers[5] == leaking, "chamber 5: a dark target that is lit")
        let pinned: VaultGateReadout = VaultGateReadout(chamber: 1, shift: 9, filterStart: 2, filterWidth: 4,
                                                        isPinned: true)
        #expect(start.gates[0] == pinned)
        let turnable: VaultGateReadout = VaultGateReadout(chamber: 4, shift: 8, filterStart: 5, filterWidth: 2,
                                                          isPinned: false)
        #expect(start.gates[3] == turnable)
        let solved: VaultReadout = Field.readout(small, F.fxSolution)
        var holds: [Bool?] = []
        for chamber in solved.chambers { holds.append(chamber.targetHolds) }
        #expect(holds == [nil, nil, true, true, true, true, true], "every target holds at the solution")
        #expect(solved.chambers[5].isLit == false && solved.chambers[5].target == .dark)
        for chamber in solved.chambers { #expect(chamber.glyph == chamber.hue.glyph, "the glyph is the hue's glyph") }
        let sibling: VaultSetting = VaultSetting(shifts: [0, 9, 1, 1, 1, 11, 1])
        let clash: VaultReadout = Field.readout(small, sibling)
        #expect(Self.raw(Field.hues(small, sibling)) == [9, 6, 10, 7, 8, 6, 8], "gates 2, 3, 4 = 1, 1, 1")
        #expect(Field.lit(small, sibling) == [true, true, true, true, true, true, true], "all lit")
        #expect(clash.clashes == [[4, 6]], "siblings 4 and 6 at hue 8 clash")
    }

    // MARK: The nested turn

    @Test func aTurnMovesTheWholeSubtreeAsTheSharedTreeTurnsIt() throws {
        let small: Level = try F.fxSmall()
        let tree: DriveTree = small.tree
        let moduli: [Int] = Array(repeating: 12, count: small.chamberCount)
        let start: VaultSetting = small.startSetting
        let turns: [DialTurn] = Field.turns(small, start)
        #expect(turns.count == 6)
        var differences: Int = 0
        for turn in turns {
            guard let moved = Field.turned(small, start, turn) else {
                Issue.record("turn \(turn) refused at the start")
                continue
            }
            let before: [Int] = Self.raw(Field.hues(small, start))
            let expected: [Int] = tree.turned(before, node: turn.control, by: turn.direction, moduli: moduli)
            if Self.raw(Field.hues(small, moved)) != expected { differences += 1 }
        }
        #expect(differences == 0, "the 6 turns at the start")
        guard let up = DialTurn(control: 3, direction: 1) else {
            Issue.record("gate 3 +1")
            return
        }
        let turnedUp: VaultSetting? = Field.turned(small, start, up)
        #expect(turnedUp?.shifts == [0, 9, 5, 0, 8, 11, 1], "gate 3 at shift 11 turned +1 gives 0")
        if let after = turnedUp {
            #expect(Self.raw(Field.hues(small, after)) == [9, 6, 2, 6, 2, 5, 7], "chambers 3 … 6 move one step on")
        }
        var generator: F.LCG = F.LCG(seed: 1)
        var walk: VaultSetting = start
        var seeded: Int = 0
        for _ in 0..<200 {
            let options: [DialTurn] = Field.turns(small, walk)
            let turn: DialTurn = options[generator.next(below: options.count)]
            guard let next = Field.turned(small, walk, turn) else {
                seeded += 1
                continue
            }
            let before: [Int] = Self.raw(Field.hues(small, walk))
            let expected: [Int] = tree.turned(before, node: turn.control, by: turn.direction, moduli: moduli)
            if Self.raw(Field.hues(small, next)) != expected { seeded += 1 }
            walk = next
        }
        #expect(seeded == 0, "200 seeded turns (LCG seed 1) move hues exactly as DriveTree.turned")
    }

    // MARK: Judgements

    /// One named vault: a level, a setting and the expected judgements (the field's and the verdict with the flag).
    struct Named {
        let label: String
        let level: Level
        let setting: VaultSetting
        let physical: VaultJudgement
        let verdict: VaultJudgement
    }

    /// The fixed vaults of the task (at least 8), with the independent model's verdicts.
    static func named() throws -> [Named] {
        let small: Level = try F.fxSmall()
        let clash: Level = try F.cxClash()
        let shade: Level = try F.cxShade()
        let nest: Level = try F.cxNest()
        var result: [Named] = []
        func add(_ label: String, _ level: Level, _ setting: VaultSetting, _ physical: VaultJudgement,
                 _ verdict: VaultJudgement) {
            result.append(Named(label: label, level: level, setting: setting, physical: physical, verdict: verdict))
        }
        func unmatched(_ astray: [Int], _ leaks: [Int], _ clashes: [[Int]]) -> VaultJudgement {
            .unmatched(astray: astray, leaks: leaks, clashes: clashes)
        }
        add("the fixture's solution", small, F.fxSolution, .solved, .solved)
        let startText: VaultJudgement = unmatched([2, 3, 4, 6], [5], [])
        add("the fixture's start (astray and a leak)", small, small.startSetting, startText, startText)
        let sibling: VaultSetting = VaultSetting(shifts: [0, 9, 1, 1, 1, 11, 1])
        let siblingText: VaultJudgement = unmatched([2, 3, 4, 6], [5], [[4, 6]])
        add("a sibling clash", small, sibling, siblingText, siblingText)
        add("a pool echoing the outer vault (counterexample 1)", clash, F.cxClashEcho, unmatched([], [], [[0, 3]]),
            .impossible)
        add("counterexample 1's start", clash, clash.startSetting, unmatched([3], [], []), .impossible)
        add("a subtree darkened by an outer filter (counterexample 2)", shade, F.cxShadeSolution, .solved, .solved)
        add("counterexample 2's start", shade, shade.startSetting, unmatched([3], [], []), unmatched([3], [], []))
        add("one turn moves the nest (counterexample 3)", nest, F.cxNestSolution, .solved, .solved)
        add("counterexample 3's start", nest, nest.startSetting, unmatched([2, 3], [], []), unmatched([2, 3], [], []))
        let deep: Level = try F.deep()
        let shadow: VaultSetting = VaultSetting(shifts: [0, 4, 11, 0])
        let shadowText: VaultJudgement = unmatched([2, 3], [], [])
        add("two dark chambers of one hue, a hue target dark", deep, shadow, shadowText, shadowText)
        let fan: Level = try F.fan()
        let mixed: VaultSetting = VaultSetting(shifts: [0, 0, 8, 8])
        let mixedText: VaultJudgement = unmatched([1, 3], [], [[0, 1]])
        add("a dark and a lit chamber of one hue", fan, mixed, mixedText, mixedText)
        let twin: Level = try F.twin()
        add("a sibling clash with a pinned chamber", twin, twin.startSetting, unmatched([2], [], [[3, 4]]),
            unmatched([2], [], [[3, 4]]))
        let quad: Level = try F.quad()
        let quadText: VaultJudgement = unmatched([2, 5], [], [[1, 2], [1, 3], [2, 3]])
        add("a shift of 0 echoes the parent", quad, quad.startSetting, quadText, quadText)
        let duo: Level = try F.duo()
        add("the two-chamber vault solved", duo, VaultSetting(shifts: [0, 2]), .solved, .solved)
        return result
    }

    @Test func namedVaultsMatchTheIndependentEvaluation() throws {
        let vaults: [Named] = try Self.named()
        #expect(vaults.count >= 8)
        for vault in vaults {
            let physical: VaultJudgement = Field.physicalJudge(vault.level, vault.setting)
            #expect(physical == vault.physical, "\(vault.label): \(physical.canonicalText)")
            #expect(physical.canonicalText == F.plainJudge(vault.level, vault.setting), "\(vault.label)")
            let verdict: VaultJudgement = Field.judge(vault.level, vault.setting)
            #expect(verdict == vault.verdict, "\(vault.label) verdict: \(verdict.canonicalText)")
            #expect(verdict.canonicalText == F.plainVerdict(vault.level, vault.setting), "\(vault.label)")
            #expect(Self.mismatches(vault.level, vault.setting) == 0, "\(vault.label) readout")
        }
        let shade: Level = try F.cxShade()
        #expect(Field.lit(shade, F.cxShadeSolution) == [true, true, false, true, false],
                "chamber 4 dark behind chamber 2 although its own filter passes hue 2")
        #expect(Self.raw(Field.hues(shade, F.cxShadeSolution)) == [0, 2, 4, 11, 2])
        let nest: Level = try F.cxNest()
        #expect(Self.raw(Field.hues(nest, F.cxNestSolution)) == [2, 9, 10, 11, 1], "chambers 2 and 3 at 10 and 11")
        let deep: Level = try F.deep()
        let shadow: VaultSetting = VaultSetting(shifts: [0, 4, 11, 0])
        #expect(Self.raw(Field.hues(deep, shadow)) == [5, 9, 8, 8], "chambers 2 and 3 at hue 8")
        #expect(Field.lit(deep, shadow) == [true, true, false, false], "chamber 2 on its arc 8 … 9 darkens 3")
        #expect(Field.readout(deep, shadow).clashes.isEmpty, "dark chambers never clash")
        let fan: Level = try F.fan()
        let mixed: VaultSetting = VaultSetting(shifts: [0, 0, 8, 8])
        #expect(Self.raw(Field.hues(fan, mixed)) == [1, 1, 9, 9], "chambers 2 and 3 at hue 9")
        #expect(Field.lit(fan, mixed) == [true, true, false, true], "chamber 2 dark, chamber 3 lit")
        #expect(VaultJudgement.solved.canonicalText == "solved")
        #expect(VaultJudgement.impossible.canonicalText == "impossible")
        let first: VaultJudgement = .unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [])
        #expect(first.canonicalText == "unmatched:2,3,4,6:5:")
        #expect(VaultJudgement.unmatched(astray: [], leaks: [], clashes: [[0, 3]]).canonicalText == "unmatched:::0-3")
        let both: VaultJudgement = .unmatched(astray: [2], leaks: [], clashes: [[1, 2], [4, 6]])
        #expect(both.canonicalText == "unmatched:2::1-2,4-6")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Field.judge(level, level.startSetting).canonicalText == F.startJudgements[index], "\(level.id)")
        }
    }

    @Test func solutionCountsOverEverySetting() throws {
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            var count: Int = 0
            let level: Level = levels[index]
            for setting in F.allSettings(level) where Field.physicalJudge(level, setting) == .solved {
                count += 1
            }
            #expect(count == F.solutionCounts[index], "\(levels[index].id) solving settings")
        }
        let clash: Level = try F.cxClash()
        for setting in F.allSettings(clash) {
            #expect(Field.judge(clash, setting) == .impossible, "a certified level is impossible everywhere")
        }
        let twin: Level = try F.twin()
        var withoutSiblings: Int = 0
        for setting in F.allSettings(twin) {
            let hues: [Int] = F.plainHues(twin, setting)
            let lit: [Bool] = F.plainLit(twin, setting)
            var fails: Bool = !(lit[2] && hues[2] == 8) || !(lit[4] && hues[4] == 5)
            for wall in F.plainWalls(twin) where twin.parents[wall[1]] == wall[0] {
                if lit[wall[0]] && lit[wall[1]] && hues[wall[0]] == hues[wall[1]] { fails = true }
            }
            if !fails { withoutSiblings += 1 }
        }
        #expect(withoutSiblings == 11, "ignoring the sibling walls would accept 11 settings, not 9")
    }

    // MARK: Constraint form

    @Test func variablesAndDomain() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.constraintCount(small) == 3)
        #expect(Field.variables(small) == [2, 3, 4])
        #expect(Field.domainSize == 12)
        for level in try F.fixtures() {
            #expect(Field.variables(level) == F.plainTurnable(level), "\(level.id) variables")
        }
        #expect(Field.setting(small, values: [3, 8, 8]) == F.fxSolution)
        #expect(Field.setting(small, values: [5, 11, 8]) == small.startSetting, "the start's values")
        #expect(Field.setting(small, values: [3, 8]) == nil, "one entry short")
        #expect(Field.setting(small, values: [3, 8, 8, 0]) == nil, "one entry long")
        #expect(Field.setting(small, values: [3, 8, 12]) == nil, "12 is outside the domain")
        #expect(Field.setting(small, values: [-1, 8, 8]) == nil, "negative")
        let quad: Level = try F.quad()
        let quadSetting: VaultSetting? = Field.setting(quad, values: [11, 10, 9, 8])
        #expect(quadSetting == VaultSetting(shifts: [0, 11, 10, 0, 9, 8]), "the pinned gate keeps its shift")
    }

    @Test func constraintFormEqualsTheDecidedChambersOnEveryPrefix() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxClash(), try F.cxShade(), try F.cxNest()]
        let expectedSolutions: [Int] = [1, 0, 1, 1]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let length: Int = Field.variables(level).count
            var solutions: Int = 0
            var inexact: Int = 0
            var different: Int = 0
            var unreported: Int = 0
            for cut in 0...length {
                for prefix in Self.vectors(length: cut, size: 12) {
                    let first: Int? = Field.firstViolation(level, prefix: prefix)
                    if first != F.plainFirstViolation(level, prefix: prefix) { different += 1 }
                    let flags: [Bool] = F.plainFlags(level, prefix: prefix)
                    for constraint in 0..<3 {
                        let violated: Bool = Field.violates(level, prefix: prefix, constraint: constraint)
                        if violated != flags[constraint] { different += 1 }
                    }
                    if let reported = first, !Field.violates(level, prefix: prefix, constraint: reported) {
                        unreported += 1
                    }
                    guard cut == length else { continue }
                    let solves: Bool = F.plainJudge(level, Self.plainSetting(level, prefix)) == "solved"
                    if solves { solutions += 1 }
                    if (first == nil) != solves { inexact += 1 }
                }
            }
            #expect(solutions == expectedSolutions[position], "\(level.id) solutions")
            #expect(different == 0, "\(level.id): equal to the brute-force check of the decided chambers")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it does not solve")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
        }
    }

    @Test func noPrefixOfASolvingSettingIsRefuted() throws {
        for level in try F.fixtures() where level.settingCount <= 1_728 {
            let length: Int = Field.variables(level).count
            var refuted: Int = 0
            var solving: Int = 0
            for values in Self.vectors(length: length, size: 12) {
                guard F.plainJudge(level, Self.plainSetting(level, values)) == "solved" else { continue }
                solving += 1
                for cut in 0...length where Field.firstViolation(level, prefix: Array(values[0..<cut])) != nil {
                    refuted += 1
                }
            }
            #expect(refuted == 0, "\(level.id): \(solving) solving settings, no prefix refuted")
        }
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.firstViolation(small, prefix: []) == nil, "only chambers 0 and 1 are decided at the root")
        #expect(Field.firstViolation(small, prefix: [5]) == 0, "gate 2 at 5: chamber 2 shows hue 2, not 0")
        #expect(Field.firstViolation(small, prefix: [3]) == nil, "gate 2 at 3: chamber 2 holds; 3 … 6 undecided")
        #expect(Field.firstViolation(small, prefix: [3, 8]) == nil, "chambers 3, 5 and 6 decided and holding")
        #expect(Field.firstViolation(small, prefix: [3, 8, 8]) == nil, "the solution")
        #expect(Field.firstViolation(small, prefix: [3, 8, 8, 99]) == nil, "entries past the variables are ignored")
        #expect(Field.firstViolation(small, prefix: [3, 11]) == 0, "chamber 3 at hue 5 is astray")
        #expect(Field.violates(small, prefix: [3, 11], constraint: 1), "and the dark target 5 leaks at hue 4")
        #expect(!Field.violates(small, prefix: [3, 11], constraint: 2), "no clash among the decided chambers")
        #expect(Field.firstViolation(small, prefix: [12, 8]) == nil, "gate 2 undecided; chambers 3, 5 and 6 hold")
        #expect(Field.firstViolation(small, prefix: [-1, 8, 8]) == nil, "a negative entry is undecided")
        #expect(Field.firstViolation(small, prefix: [3, -1, 8]) == nil, "gate 3 undecided: chamber 4 undecided too")
        #expect(Field.firstViolation(small, prefix: [3, 8, 0]) == 0, "chamber 4 at hue 2 is astray")
        #expect(!Field.violates(small, prefix: [5, 11, 8], constraint: 3), "no constraint 3")
        #expect(!Field.violates(small, prefix: [5, 11, 8], constraint: -1), "no constraint −1")
        let clash: Level = try F.cxClash()
        #expect(Field.firstViolation(clash, prefix: [0]) == 2, "shift 0: only the clash with the outer vault")
        #expect(Field.firstViolation(clash, prefix: [1]) == 0, "the start: chamber 3 astray")
        #expect(Field.firstViolation(clash, prefix: []) == nil, "the certified flag is not a constraint")
        let twin: Level = try F.twin()
        #expect(Field.firstViolation(twin, prefix: [5, 2]) == 2, "gate 3 at 2: siblings 3 and 4 at hue 5")
        #expect(Field.firstViolation(twin, prefix: [5]) == nil, "chamber 3 undecided: its walls are not judged")
        #expect(Field.firstViolation(twin, prefix: [5, 1]) == nil, "a solving setting")
    }

    // MARK: Turns

    @Test func turnsListGatesInOrder() throws {
        let small: Level = try F.fxSmall()
        let expected: [DialTurn] = F.turns([2, 2, 3, 3, 4, 4], [1, -1, 1, -1, 1, -1])
        #expect(expected.count == 6 && Field.turns(small, small.startSetting) == expected, "6 turns at the start")
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let count: Int = Field.turns(levels[index], levels[index].startSetting).count
            #expect(count == F.startTurnCounts[index], "\(levels[index].id) start turns")
        }
        var differences: Int = 0
        for setting in F.allSettings(small) {
            var plain: [DialTurn] = []
            for turn in F.plainTurns(small, setting) {
                if let dial = DialTurn(control: turn.control, direction: turn.direction) { plain.append(dial) }
            }
            let turns: [DialTurn] = Field.turns(small, setting)
            if turns != plain { differences += 1 }
            for turn in turns {
                let moved: VaultSetting? = Field.turned(small, setting, turn)
                let expectedMove: VaultSetting = F.plainTurned(setting, control: turn.control,
                                                               direction: turn.direction)
                if moved != expectedMove { differences += 1 }
            }
        }
        #expect(differences == 0, "turns and turned equal the plain rule on every setting")
    }

    @Test func turnedRefusesPinnedUnknownAndWraps() throws {
        let small: Level = try F.fxSmall()
        let start: VaultSetting = small.startSetting
        let refused: [DialTurn] = F.turns([1, 5, 6, 0, 7, -1], [1, -1, 1, 1, -1, 1])
        #expect(refused.count == 6)
        for turn in refused {
            #expect(Field.turned(small, start, turn) == nil, "control \(turn.control) \(turn.direction) is refused")
        }
        guard let up = DialTurn(control: 2, direction: 1), let down = DialTurn(control: 2, direction: -1) else {
            Issue.record("gate 2 turns")
            return
        }
        let eleven: VaultSetting = VaultSetting(shifts: [0, 9, 11, 11, 8, 11, 1])
        let zero: VaultSetting = VaultSetting(shifts: [0, 9, 0, 11, 8, 11, 1])
        #expect(Field.turned(small, eleven, up) == zero, "shift 11 + 1 wraps to 0")
        #expect(Field.turned(small, zero, down) == eleven, "shift 0 − 1 wraps to 11")
        let short: VaultSetting = VaultSetting(shifts: [0, 9, 5])
        #expect(Field.turned(small, short, up) == nil, "a short setting")
        let odd: VaultSetting = VaultSetting(shifts: [0, 9, Int.max, 11, 8, 11, 1])
        #expect(Field.turned(small, odd, up)?.shifts[2] != nil, "an unchecked shift never traps")
        var walk: VaultSetting = start
        #expect(F.fxWitness.count == 5)
        for turn in F.fxWitness {
            guard let next = Field.turned(small, walk, turn) else {
                Issue.record("witness turn \(turn) refused")
                return
            }
            walk = next
        }
        #expect(walk == F.fxSolution, "the 5-step witness reaches the solution")
        #expect(Field.judge(small, walk) == .solved)
    }

    // MARK: Hashes

    /// The readout text of the fixture's solution, from the independent model.
    static let solutionText: String = "vault n7 s9\n"
        + "chambers 0:-h9l-;1:0h6l-;2:0h0lh0+;3:1h2lh2+;4:3h10lh10+;5:3h1dx+;6:3h3lh3+\n"
        + "gates 1:s9f2w4#;2:s3f5w0;3:s8f5w0;4:s8f5w2;5:s11f1w2#;6:s1f4w4#\n"
        + "clashes \njudgement solved\n"

    /// The readout text of the fixture's start, from the independent model.
    static let startText: String = "vault n7 s9\n"
        + "chambers 0:-h9l-;1:0h6l-;2:0h2lh0!;3:1h5lh2!;4:3h1lh10!;5:3h4lx!;6:3h6dh3!\n"
        + "gates 1:s9f2w4#;2:s5f5w0;3:s11f5w0;4:s8f5w2;5:s11f1w2#;6:s1f4w4#\n"
        + "clashes \njudgement unmatched:2,3,4,6:5:\n"

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let text: String = Self.plainReadoutText(small, F.fxSolution)
        #expect(text == Self.solutionText)
        let hash: String = Field.readoutHash(small, F.fxSolution)
        #expect(hash == StableHash.sha256Hex(Array(text.utf8)), "the hash of the independent text")
        #expect(hash.count == 64)
        #expect(Self.plainReadoutText(small, small.startSetting) == Self.startText)
        #expect(Field.readoutHash(small, small.startSetting) == StableHash.sha256Hex(Array(Self.startText.utf8)))
        for level in try F.fixtures() {
            let plain: String = Self.plainReadoutText(level, level.startSetting)
            #expect(Field.readoutHash(level, level.startSetting) == StableHash.sha256Hex(Array(plain.utf8)),
                    "\(level.id) start readout")
        }
        let clash: Level = try F.cxClash()
        let echoText: String = Self.plainReadoutText(clash, F.cxClashEcho)
        #expect(echoText.hasSuffix("\nclashes 0-3\njudgement unmatched:::0-3\n"), "the readout shows the field")
        #expect(Field.readoutHash(clash, F.cxClashEcho) == StableHash.sha256Hex(Array(echoText.utf8)))
        F.checkPin("readout r03-g16-fx-small solution", hash, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSetting() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, settings: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.settings == 1_728, "1,728 reachable settings")
        let text: String = walk?.text ?? ""
        let firstLines: String = "9,5,11,8,11,1 unmatched:2,3,4,6:5:\n"
            + "9,6,11,8,11,1 unmatched:2,3,4,6:5:\n" + "9,4,11,8,11,1 unmatched:2,3,4,6:5:\n"
        #expect(text.hasPrefix(firstLines), "the first three lines")
        #expect(text.contains("9,3,8,8,11,1 solved\n"), "the solution is reached")
        let digest: String? = Field.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Field.judgementDigest(small) == digest, "repeatable")
        F.checkPin("digest r03-g16-fx-small", digest ?? "nil", Self.pinnedSmallDigest)
        let reachable: [Int?] = [1_728, 12, 12, 12, 12, 144, nil, 144, 144, 144]
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let plain: (text: String, settings: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.settings == reachable[index], "\(level.id) reachable settings")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Field.judgementDigest(level) == expected, "\(level.id) digest")
        }
        let quad: Level = try F.quad()
        #expect(quad.settingCount == 20_736 && Field.judgementDigest(quad) == nil, "nil above 4,096 settings")
        let clash: Level = try F.cxClash()
        let clashText: String = Self.plainDigestText(clash, limit: 4_096)?.text ?? ""
        #expect(clashText.hasPrefix("11,6,1,7 impossible\n"), "the digest carries the certified verdict")
    }

    // MARK: Descriptions

    /// The expected descriptions of the fixture's chambers 2 and 6 at the start and chamber 4 at the solution.
    static let describedSecond: String = "chamber 2: inside chamber 0, hue 2 (circle, three marks), lit, "
        + "target hue 0 (circle, one mark), astray"
    static let describedSixth: String = "chamber 6: inside chamber 3, hue 6 (square, one mark), dark, "
        + "target hue 3 (triangle, one mark), astray"
    static let describedFourth: String = "chamber 4: inside chamber 3, hue 10 (diamond, two marks), lit, "
        + "target hue 10 (diamond, two marks), holds"

    @Test func descriptionsNameEveryChamberAndGate() throws {
        let small: Level = try F.fxSmall()
        let start: VaultSetting = small.startSetting
        #expect(Field.describe(small, start, chamber: 0)
                == "chamber 0: outer vault, hue 9 (diamond, one mark), lit, no target")
        #expect(Field.describe(small, start, chamber: 2) == Self.describedSecond)
        #expect(Field.describe(small, start, chamber: 5)
                == "chamber 5: inside chamber 3, hue 4 (triangle, two marks), lit, target dark, leaks")
        #expect(Field.describe(small, start, chamber: 6) == Self.describedSixth)
        #expect(Field.describe(small, F.fxSolution, chamber: 5)
                == "chamber 5: inside chamber 3, hue 1 (circle, two marks), dark, target dark, holds")
        #expect(Field.describe(small, F.fxSolution, chamber: 4) == Self.describedFourth)
        #expect(Field.describe(small, start, chamber: 7) == "" && Field.describe(small, start, chamber: -1) == "")
        #expect(Field.describe(small, start, gate: 1) == "gate 1: shift 9, filter of 4 hues from hue 2, pinned")
        #expect(Field.describe(small, start, gate: 2) == "gate 2: shift 5, clear glass, turnable")
        #expect(Field.describe(small, start, gate: 4) == "gate 4: shift 8, filter of 2 hues from hue 5, turnable")
        #expect(Field.describe(small, F.fxSolution, gate: 3) == "gate 3: shift 8, clear glass, turnable")
        #expect(Field.describe(small, start, gate: 0) == "" && Field.describe(small, start, gate: 7) == "")
        let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta"]
        for level in try F.fixtures() {
            for chamber in 0..<level.chamberCount {
                let text: String = Field.describe(level, level.startSetting, chamber: chamber)
                #expect(text.hasPrefix("chamber \(chamber): "), "\(level.id) chamber \(chamber)")
                #expect(text.contains(" (") && text.contains("hue "), "\(level.id) chamber \(chamber) names its glyph")
                for colour in colours { #expect(!text.contains(colour), "\(level.id): no colour word") }
            }
            for gate in 1..<level.chamberCount {
                let text: String = Field.describe(level, level.startSetting, gate: gate)
                #expect(text.hasPrefix("gate \(gate): shift "), "\(level.id) gate \(gate)")
            }
        }
    }
}
