// ArchivedScenarioChecks+Rows — feature R03-G08-10 T-R03G0810-004 (agent A) (research R2 lifts C1 and C2; contract
// specs/r03-g08-10-implementation-lock-and-device-read/contracts/api.md, C1 and C2). Two scenario checks lifted from
// Gradient Locksmith and Bessel Fountain so Phase Prism does not write a third copy: the iOS compatibility rows
// (GradientLocksmithScenarioTests lines 109–135, BesselFountainScenarioTests lines 152–185) and the rejection
// scenario's coverage (BesselFountainScenarioTests lines 130–147). The issue texts are the games' words, byte for
// byte, so an adopting test reports exactly what it reported before. Test-only (rule R5): no `XCTest`, no `Testing`;
// each check returns its problem texts and the game's test records them. Compiles only under DEBUG or
// VISUALCORE_AUTOMATION, as the manifest types do. No clock, no random source, no file access.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreExperience

extension ArchivedScenarioChecks {
    /// The scenarios of the acceptance rows whose archived condition is `condition`: each must be present, end with
    /// outcome `level-solved`, carry at least one action whose control is in `moveControls` and have every such
    /// action accepted; when `commitLast`, the last action must be an accepted `play.commit`.
    ///
    /// Issue texts, in row order and within a row in this order: "<name> missing" (the row's other checks are then
    /// skipped), "<name> outcome <outcome>" ("none" when the scenario declares no outcome), "<name> <noun> refused:
    /// <result>" for each refused move, "<name> has no <noun>", and with `commitLast` "<name> ends on <control>, not
    /// play.commit" ("none" when there is no action) and "<name> commit refused: <result>". Gradient Locksmith
    /// passes `["lock.turn"]`, "turn", false; Bessel Fountain `["fountain.step"]`, "step", true; Phase Prism
    /// `["prism.phase", "prism.harmonic"]`, "move", true.
    ///
    /// Fail-closed: a missing scenario is a problem, never a pass. Returns the number of rows with that condition
    /// (6 for "iOS compatibility": rows 12, 24, 36, 48, 60 and 72) and the problems. Cost: O(rows · scenarios +
    /// entries). Deterministic.
    public static func compatibilityRows(_ manifest: ScenarioManifest, condition: String = "iOS compatibility",
                                         moveControls: Set<String>, noun: String,
                                         commitLast: Bool) -> (rows: Int, problems: [String]) {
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
            let outcome: String = spec.expect.outcome ?? "none"
            if outcome != "level-solved" { problems.append("\(name) outcome \(outcome)") }
            var moves: Int = 0
            var lastControl: String = "none"
            var lastResult: String = "accepted"
            for entry in spec.entries {
                guard let action = entry.action else { continue }
                lastControl = action.control
                lastResult = entry.result ?? "accepted"
                if !moveControls.contains(action.control) { continue }
                moves += 1
                if let result = entry.result, result != "accepted" {
                    problems.append("\(name) \(noun) refused: \(result)")
                }
            }
            if moves < 1 { problems.append("\(name) has no \(noun)") }
            if commitLast {
                if lastControl != "play.commit" { problems.append("\(name) ends on \(lastControl), not play.commit") }
                if lastResult != "accepted" { problems.append("\(name) commit refused: \(lastResult)") }
            }
        }
        return (rows, problems)
    }

    /// The coverage of the scenario named `scenario`, from the result codes of its action entries (entries without
    /// an action are ignored): "<scenario> lacks <code>" for each code of `required` it does not carry, in the given
    /// order; for each code of `leftOut`, in code order, "<code> is carried; drop its left-out reason: <reason>"
    /// when it is carried and "<code> left out without a reason" when its reason is empty; "<scenario> accepts an
    /// action" when any action is accepted. With the default `scenario` "rejection" the texts are Bessel Fountain's.
    ///
    /// Fail-closed: an absent scenario gives the single problem "<scenario> missing", never a pass. Cost:
    /// O(scenarios + entries + codes · log codes). Deterministic.
    public static func rejectionCarries(_ manifest: ScenarioManifest, required: [String],
                                        leftOut: [String: String], scenario: String = "rejection") -> [String] {
        guard let spec = manifest.scenarios.first(where: { $0.name == scenario }) else {
            return ["\(scenario) missing"]
        }
        var results: Set<String> = []
        for entry in spec.entries where entry.action != nil {
            if let result = entry.result { results.insert(result) }
        }
        var problems: [String] = []
        for code in required where !results.contains(code) {
            problems.append("\(scenario) lacks \(code)")
        }
        for (code, reason) in leftOut.sorted(by: { $0.key < $1.key }) {
            if results.contains(code) { problems.append("\(code) is carried; drop its left-out reason: \(reason)") }
            if reason.isEmpty { problems.append("\(code) left out without a reason") }
        }
        if results.contains("accepted") { problems.append("\(scenario) accepts an action") }
        return problems
    }
}
#endif
