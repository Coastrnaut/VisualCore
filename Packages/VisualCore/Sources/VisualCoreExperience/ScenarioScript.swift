// ScenarioScript — feature R03-G02-10 T-R03G0210-003 (FR-R03G0210-012; contract
// specs/r03-g02-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience"). A scenario
// being built by play through a core, exactly as the engine plays it: fixed steps, then an action checked against the
// declared controls and applied on a copy that is kept only when accepted. Lifted unchanged from Harmonic Helix's
// script (R03-G01-10) so every round-three game builds its scenario manifest the same way and Helix's manifest stays
// byte-identical. Game-specific helpers (open, win, reach, …) live in extensions in the game's own module and need
// only the public members below. Compiles only under DEBUG or VISUALCORE_AUTOMATION, as the manifest types do.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation

/// A scenario being built by play through a core, exactly as the engine plays it: the core, the engine's step index,
/// the entries with their derived results (and digests while ``recordsDigests``) and whether an expectation broke.
///
/// A broken script yields no scenario (``spec(_:seed:initial:probes:)`` returns nil), so a manifest is never built
/// from a play that contradicted its analog. Game extensions mark a script broken with `require(false)`.
///
/// Cost: O(1) per entry plus the core's `update(step:)` per step, `apply` per action and one digest per recorded or
/// compared digest. Deterministic: two scripts given the same core and the same calls are equal.
public struct ScenarioScript<Core: ExperienceCore>: Sendable {
    /// What a script expects of an action.
    ///
    /// Cost: O(1).
    public enum Expectation: Sendable, Equatable {
        /// The action must be accepted.
        case accepted
        /// The action must be refused (any code).
        case refused
    }

    /// The result code of an accepted action, `accepted` (as `ActionResult.accepted.code`).
    ///
    /// Cost: O(1).
    public static var acceptedCode: String { "accepted" }

    /// The experience id, the digest domain.
    public let id: ExperienceID
    /// The core after the entries so far.
    public private(set) var core: Core
    /// The engine's step index after the entries so far.
    public private(set) var step: Int = 0
    /// The entries so far, with their derived results.
    public private(set) var entries: [ScenarioStep] = []
    /// Whether an entry with an action carries the digest after it. Default false.
    public var recordsDigests: Bool = false
    /// Whether an expectation failed (the scenario is then not built).
    public private(set) var broken: Bool = false

    /// A script on `core` at step 0 with no entries, not recording digests and not broken.
    ///
    /// Cost: O(1).
    public init(id: ExperienceID, core: Core) {
        self.id = id
        self.core = core
    }

    /// The digest of the core as the engine computes it (domain `id.rawValue`, lowercase hex), or nil when it cannot
    /// be written.
    ///
    /// Cost: O(size of the core's digest fields).
    public func digest() -> String? {
        var builder: DigestBuilder = DigestBuilder(domain: id.rawValue)
        do {
            try core.writeDigest(into: &builder)
        } catch {
            return nil
        }
        return builder.finish().hex
    }

    /// Marks the script broken unless `condition` holds; a broken script stays broken.
    ///
    /// Cost: O(1).
    public mutating func require(_ condition: Bool) {
        if !condition { broken = true }
    }

    /// Runs `count` fixed steps as the engine does: the core's `update(step:)` with the index, then the index
    /// advances. A count of 0 or below runs nothing.
    ///
    /// Cost: O(`count`) updates.
    private mutating func run(_ count: Int) {
        for _ in 0..<max(count, 0) {
            core.update(step: step)
            step += 1
        }
    }

    /// Plays one entry: `steps` steps, then `control` with `values` stamped with the step index, checked against
    /// `Core.controls` first (a malformed action gets the validator's code); a refused action changes nothing.
    /// Records the entry with its result code (and the digest when ``recordsDigests``, which must then be written)
    /// and marks the script broken when the result contradicts `expect`. Returns the result code.
    ///
    /// Cost: O(`steps`) updates, one validation, one copy of the core and one `apply`, plus a digest when recorded.
    @discardableResult
    public mutating func send(_ control: String, _ values: [Double] = [], steps: Int = 1,
                              expect: Expectation) -> String {
        run(steps)
        let result: String
        if let rejection = ExperienceInput.validate(control: control, values: values, controls: Core.controls) {
            result = rejection.code
        } else {
            var next: Core = core
            let answer: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: step))
            if answer.isAccepted { core = next }
            result = answer.code
        }
        switch expect {
        case .accepted: require(result == Self.acceptedCode)
        case .refused: require(result != Self.acceptedCode)
        }
        let digest: String? = recordsDigests ? self.digest() : nil
        if recordsDigests { require(digest != nil) }
        entries.append(ScenarioStep(steps: steps, action: ScriptedAction(control, values), result: result,
                                    digest: digest))
        return result
    }

    /// An idle entry of `count` steps and no action; the digest must not move.
    ///
    /// Cost: O(`count`) updates and two digests.
    public mutating func idleUnchanged(_ count: Int) {
        let before: String? = digest()
        run(count)
        entries.append(ScenarioStep(steps: count))
        require(digest() == before)
    }

    /// A refused injection: `control` with `values` after `steps` steps must be refused and leave the digest as it
    /// was.
    ///
    /// Cost: as ``send(_:_:steps:expect:)`` plus two digests.
    public mutating func refusedInjection(_ control: String, _ values: [Double], steps: Int) {
        let before: String? = digest()
        send(control, values, steps: steps, expect: .refused)
        require(digest() == before)
    }

    /// The expectations of the played script: `initial`, the final digest, the core's outcome code and `probes`;
    /// nil when the final digest cannot be written.
    ///
    /// Cost: one digest.
    public func expectations(initial: String, probes: [String: String]? = nil) -> ScenarioExpectations? {
        guard let final = digest() else { return nil }
        return ScenarioExpectations(initialDigest: initial, finalDigest: final, outcome: core.outcome?.code,
                                    probes: probes)
    }

    /// The finished script as a scenario named `name` with `seed`, or nil when it is broken or its final digest
    /// cannot be written.
    ///
    /// Cost: one digest and a copy of the entries.
    public func spec(_ name: String, seed: UInt64, initial: String,
                     probes: [String: String]? = nil) -> ScenarioSpec? {
        guard !broken, let expect = expectations(initial: initial, probes: probes) else { return nil }
        return ScenarioSpec(name: name, seed: seed, entries: entries, expect: expect)
    }
}
#endif
