// ExperienceShellKit+Win — feature R03-G06-10 T-R03G0610-004 (agent C) (FR-R03G0610-012; research R2, lift S5;
// contracts/api.md). The two witness helpers every round-three PresenterTests file repeated word for word (Harmonic
// Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires): `entry`, the bundled
// curriculum's entry of level n (1 … count) or the failure "no curriculum entry n", and `win`, which opens level n
// with `level.open [n]`, plays its certified witness through the shell (label "win n") and records
// "win n: outcome <code>" unless the outcome is the game's solved code. The witness is still built by the game (the
// curriculum type and the move-to-control rule stay per game) and is asked for after `level.open` was sent, as the
// games did. Test support shipped in the host module: no test framework is imported; issues go to the kit's `record`.
// No clock, no random source.
import Foundation
import VisualCoreExperience
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

extension ExperienceShellKit {
    /// The entry of level `number` of a curriculum whose `entries` hold levels 1 … `entries.count` in order (the
    /// games' `entry(_:)`); throws "no curriculum entry <number>" for a number outside that range (the games'
    /// `#require`).
    ///
    /// Range: `number` any integer. Cost: O(1). Deterministic. Callable off the main actor.
    nonisolated public static func curriculumEntry<Entry>(_ entries: [Entry], _ number: Int) throws -> Entry {
        let index: Int = number - 1
        guard index >= 0 && index < entries.count else {
            throw ExperienceShellKitFailure("no curriculum entry \(number)")
        }
        return entries[index]
    }

    /// Opens level `number` of `shell` with `level.open [number]`, then plays `witness(number)` through the shell
    /// (both sent with label "win <number>", so a refused control records "win <number>: <control> <values> gave
    /// <code>"), and records "win <number>: outcome <code or none>" unless the engine's outcome is `solvedCode`
    /// (the games' `win(_:_:)`). The witness is asked for after `level.open` was sent; what it throws is rethrown.
    ///
    /// Cost: the witness's actions and one outcome read. Deterministic for a given shell state and witness.
    public func win(_ shell: Shell, _ number: Int, solvedCode: String,
                    witness: (Int) throws -> [Control]) throws {
        let label: String = "win \(number)"
        send(shell, [(control: "level.open", values: [Double(number)])], label: label)
        send(shell, try witness(number), label: label)
        expect(shell.engine.outcome?.code == solvedCode, "\(label): outcome \(shell.engine.outcome?.code ?? "none")")
    }
}
#endif
