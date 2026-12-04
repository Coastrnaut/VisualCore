// ArchivedScenarioGameDefaults — feature R03-G04-10 T-R03G0410-002 (agent A) (research R2 L2; contract
// specs/r03-g04-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience"). The members
// of an `ArchivedScenarioGame` that Harmonic Helix, Ripple Clockwork and Prism Symphony wrote word for word: the
// manifest forwarders to `ArchivedScenarioBuilder`, `open` (`level.open [n]`), `reach` (the certified wins of the
// levels before, with an open between them) and `watch` (the kept solution stepped to its end), plus the rejection
// helper `ScenarioScript.refuse`. Each default sends the same entries, steps and expectations in the same order as the
// games' own members, so every committed `scenario-manifest.json` regenerates byte-identical; a game that declares a
// member itself keeps its own. Compiles only under DEBUG or VISUALCORE_AUTOMATION, as the manifest types do.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation

extension ArchivedScenarioGame {
    /// The scenarios of the default manifest, as ``ArchivedScenarioBuilder/scenarios()`` gives them for this game.
    ///
    /// Cost: as ``ArchivedScenarioBuilder/manifest(for:)``. Deterministic.
    public static func scenarios() -> [ScenarioSpec] {
        ArchivedScenarioBuilder<Self>.scenarios()
    }

    /// The scenario manifest of the experience `id`, as ``ArchivedScenarioBuilder/manifest(for:)`` gives it for this
    /// game; nil for another experience's id or a broken scenario.
    ///
    /// Cost: a few thousand actions and digests. Deterministic.
    public static func manifest(for id: ExperienceID) -> ScenarioManifest? {
        ArchivedScenarioBuilder<Self>.manifest(for: id)
    }

    /// Opens catalog level `number`: `level.open [number]` after one step, which must be accepted.
    ///
    /// Cost: as `ScenarioScript.send`.
    public static func open(_ script: inout ScenarioScript<Core>, _ number: Int) {
        script.send("level.open", [Double(number)], expect: .accepted)
    }

    /// From the opening, wins levels 1 … `number` − 1 by ``win(_:_:firstSteps:gap:)`` (first move after one step,
    /// the others one step apart) with ``open(_:_:)`` before every level after the first, then opens level `number`.
    /// A `number` outside 1 … ``ArchivedScenarioPlan/reachableLevels`` marks the script broken and plays nothing.
    ///
    /// Cost: the wins and opens of up to four levels. Deterministic.
    public static func reach(_ script: inout ScenarioScript<Core>, _ number: Int) {
        guard (1...ArchivedScenarioPlan.reachableLevels).contains(number) else {
            script.require(false)
            return
        }
        for previous in 1..<number {
            if previous > 1 { open(&script, previous) }
            win(&script, previous, firstSteps: 1, gap: 1)
        }
        open(&script, number)
    }

    /// Watches the kept solution of level `number`: `watch.start [number]`, `watch.step` once per action of the kept
    /// solution (``keptActionCount(_:level:)`` of ``levelID(number:)``), one more `watch.step` refused (the end), then
    /// `watch.stop`. No kept solution marks the script broken and plays nothing.
    ///
    /// Cost: O(kept actions) sends. Deterministic.
    public static func watch(_ script: inout ScenarioScript<Core>, _ number: Int) {
        guard let count = keptActionCount(script.core, level: levelID(number: number)) else {
            script.require(false)
            return
        }
        script.send("watch.start", [Double(number)], expect: .accepted)
        for _ in 0..<max(count, 0) { script.send("watch.step", expect: .accepted) }
        script.send("watch.step", expect: .refused)
        script.send("watch.stop", expect: .accepted)
    }

    /// The catalog id of level `number`: the plan's ``ArchivedScenarioPlan/levelID(_:)`` (prefix, "-", three digits,
    /// for example "rc-001"); empty without a plan (the manifest is then nil anyway).
    ///
    /// Cost: O(1).
    public static func levelID(number: Int) -> String {
        plan?.levelID(number) ?? ""
    }

    /// No kept solution: nil. A game that keeps the default ``watch(_:_:)`` implements this member (its core's kept
    /// solution's action count); otherwise every Replay row breaks and the manifest is nil (fail-closed).
    ///
    /// Cost: O(1).
    public static func keptActionCount(_ core: Core, level id: String) -> Int? {
        nil
    }
}

extension ScenarioScript {
    /// One rejection entry: `control` with `values` at 0 steps, which must be refused (the play's, the adapter's and
    /// the validator's refusals of a rejection scenario).
    ///
    /// Cost: as ``send(_:_:steps:expect:)``.
    public mutating func refuse(_ control: String, _ values: [Double] = []) {
        send(control, values, steps: 0, expect: .refused)
    }
}
#endif
