// ArchivedScenarioChecks+Open — feature R03-G09-10 T-R03G0910-008 (agent C) (research R2 lifts D2 and D3; contract
// specs/r03-g09-10-implementation-lock-and-device-read/contracts/api.md, D2 and D3). Two scenario checks lifted from
// Phase Prism so Polar Waveglass does not write a second copy: the open-ended Failure rows
// (PhasePrismScenarioTests lines 213–262, without the pp-001 end move, which stays game data) and the injections of
// the injecting fault kinds (PhasePrismScenarioTests lines 265–328, the shapes and codes passed in as a judge). The
// issue texts are Phase Prism's, byte for byte, so an adopting test reports exactly what it reported before.
// Test-only (rule R5): no `XCTest`, no `Testing`; each check returns its problem texts and the game's test records
// them. Compiles only under DEBUG or VISUALCORE_AUTOMATION, as the manifest types do. No clock, no random source, no
// file access.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreExperience

extension ArchivedScenarioChecks {
    /// The scenarios of the acceptance rows whose archived condition is `condition` (default "Failure"), for a game
    /// whose Failure analog ends open: each must be present, declare no outcome, carry no result containing
    /// `PuzzleCoreParts.failedCode`, carry at least one `play.commit` before its last action, every such commit
    /// accepted, and end on a control of `moveControls` refused with exactly `exhaustedCode`, right after a
    /// `play.commit`. Entries without an action are not read; an action entry without a result reads "accepted".
    ///
    /// Issue texts, in row order and within a row in this order: "<name> missing" (the row's other checks are then
    /// skipped), "<name> outcome <outcome>, expected none"; per action entry in order "<name> expects level-failed"
    /// and, before the last action, "<name> commit refused: <result>"; then "<name> has no commit", "<name> has no
    /// action" (the remaining checks are then skipped), "<name> ends on <control>, not a dial move", "<name> last move
    /// <result>, expected <exhaustedCode>" and "<name> refused move follows <control>, not play.commit". Phase Prism
    /// passes `["prism.phase", "prism.harmonic"]` and "action.rule.r03-g08.budgetExhausted"; Polar Waveglass
    /// `["polar.petals", "polar.amplitude", "polar.twist"]` and "action.rule.r03-g09.budgetExhausted". A game-specific
    /// end move (Phase Prism's pp-001 check) stays in the game's test.
    ///
    /// Fail-closed: a missing scenario is a problem, never a pass. Returns the number of rows with that condition
    /// (7 for "Failure": rows 3, 15, 27, 39, 51, 63 and 75) and the problems. Cost: O(rows · scenarios + entries).
    /// Deterministic.
    public static func openFailureRows(_ manifest: ScenarioManifest, condition: String = "Failure",
                                       moveControls: Set<String>,
                                       exhaustedCode: String) -> (rows: Int, problems: [String]) {
        var problems: [String] = []
        var rows: Int = 0
        for row in 1...ArchivedScenarioPlan.acceptanceRows {
            if ArchivedScenarioPlan.condition(row) != condition { continue }
            rows += 1
            let name: String = ArchivedScenarioPlan.acceptanceName(row)
            guard let spec = manifest.scenarios.first(where: { $0.name == name }) else {
                problems.append("\(name) missing")
                continue
            }
            if let outcome = spec.expect.outcome { problems.append("\(name) outcome \(outcome), expected none") }
            let entries: [ScenarioStep] = actionEntries(spec)
            var commits: Int = 0
            for (index, entry) in entries.enumerated() {
                guard let action = entry.action else { continue }
                let result: String = entry.result ?? "accepted"
                if result.contains(PuzzleCoreParts.failedCode) { problems.append("\(name) expects level-failed") }
                if index == entries.count - 1 { continue }
                if action.control == "play.commit" {
                    commits += 1
                    if result != "accepted" { problems.append("\(name) commit refused: \(result)") }
                }
            }
            if commits < 1 { problems.append("\(name) has no commit") }
            guard let last = entries.last, let action = last.action else {
                problems.append("\(name) has no action")
                continue
            }
            if !moveControls.contains(action.control) {
                problems.append("\(name) ends on \(action.control), not a dial move")
            }
            let lastResult: String = last.result ?? "accepted"
            if lastResult != exhaustedCode {
                problems.append("\(name) last move \(lastResult), expected \(exhaustedCode)")
            }
            if entries.count >= 2, let before = entries[entries.count - 2].action, before.control != "play.commit" {
                problems.append("\(name) refused move follows \(before.control), not play.commit")
            }
        }
        return (rows, problems)
    }

    /// The injecting fault cases: every case of 1 … 50 whose `ArchivedScenarioPlan.faultKind` is a key of `counts`
    /// is counted; its scenario must be present and carry at least `counts[kind]` action entries; the last
    /// `counts[kind]` of them (the injections, index 0 first) are each judged by `judge(kind, index, action)`, whose
    /// `shape` says the action is the injection the game plants and whose `expected` is the result it must record
    /// (an entry without a result reads "accepted"); the scenario must declare no outcome. A negative count reads 0.
    ///
    /// Issue texts, in case order and within a case in this order: "<name> missing" and "<name> has <n> actions,
    /// expected at least <k>" (the case's other checks are then skipped); per injection "<name> injection <i>:
    /// <control> <values>" when the shape fails and "<name> injection <i> <result>, expected <code>" when the result
    /// differs; then "<name> declares an outcome after its injections". Keys are the fault-kind texts of
    /// `ArchivedScenarioPlan.faultKinds`: Phase Prism passes ["invalid zero tick": 1, "NaN input payload": 1,
    /// "negative parameter": 1, "excess object count": 3]; Polar Waveglass the same with "excess object count": 2.
    ///
    /// Fail-closed: a missing scenario is a problem, never a pass. Returns the number of cases whose kind is a key
    /// (8 for the four kinds: cases 3 … 6 and 28 … 31) and the problems. Cost: O(cases · scenarios + entries) plus
    /// one `judge` call per injection. Deterministic when `judge` is.
    public static func injectionResults(_ manifest: ScenarioManifest, counts: [String: Int],
                                        judge: (_ kind: String, _ index: Int, _ action: ScriptedAction)
                                            -> (shape: Bool, expected: String)) -> (cases: Int, problems: [String]) {
        var problems: [String] = []
        var cases: Int = 0
        for number in 1...ArchivedScenarioPlan.faultCases {
            let kind: String = ArchivedScenarioPlan.faultKind(number)
            guard let declared = counts[kind] else { continue }
            let count: Int = max(declared, 0)
            cases += 1
            let name: String = ArchivedScenarioPlan.faultName(number)
            guard let spec = manifest.scenarios.first(where: { $0.name == name }) else {
                problems.append("\(name) missing")
                continue
            }
            let entries: [ScenarioStep] = actionEntries(spec)
            if entries.count < count {
                problems.append("\(name) has \(entries.count) actions, expected at least \(count)")
                continue
            }
            let injected: [ScenarioStep] = Array(entries.suffix(count))
            for (index, entry) in injected.enumerated() {
                guard let action = entry.action else { continue }
                let result: String = entry.result ?? "accepted"
                let values: [Double] = action.values
                let judged: (shape: Bool, expected: String) = judge(kind, index, action)
                if !judged.shape { problems.append("\(name) injection \(index): \(action.control) \(values)") }
                if result != judged.expected {
                    problems.append("\(name) injection \(index) \(result), expected \(judged.expected)")
                }
            }
            if spec.expect.outcome != nil { problems.append("\(name) declares an outcome after its injections") }
        }
        return (cases, problems)
    }

    /// The action entries of `spec`, in order (entries without an action left out). Cost: O(entries).
    /// Deterministic.
    private static func actionEntries(_ spec: ScenarioSpec) -> [ScenarioStep] {
        var entries: [ScenarioStep] = []
        for entry in spec.entries where entry.action != nil { entries.append(entry) }
        return entries
    }
}
#endif
