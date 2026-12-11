// PhasePrismExperience — feature R03-G08-10 (T-R03G0810-021, FR-R03G0810-002, 004, research R7; contract
// specs/r03-g08-10-implementation-lock-and-device-read/contracts/api.md). The public face of the framework
// `PhasePrismExperience`: the experience's id and the factory the one app's registry calls (the same parameter list as
// Bessel Fountain's and Gradient Locksmith's). Under Reduce Motion the solve celebration is the reduced ramp and the
// beat (so the shimmer and the rhythm) holds at 0; Reduce Flashing caps the celebration glow and selects the glow
// graph with the shared flash limiter. iOS only: the Core and the Scene build on the host, this target needs the GL
// host. Modelled on `BesselFountainExperience` (R03-G07-10).
#if os(iOS)
import PhasePrismScene
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Phase Prism as an experience of the one app.
///
/// Cost: O(1) per call. Deterministic.
public enum PhasePrismExperience {
    /// The catalog id text, `r03-g08.phase-prism` (also the engine's digest domain prefix).
    static let rawID: String = "r03-g08.phase-prism"

    /// The catalog id `r03-g08.phase-prism`; nil only if the id text were malformed.
    ///
    /// Cost: O(1). Deterministic.
    public static let id = ExperienceID(rawValue: rawID)

    /// The experience registered as `id`; `reduceMotion` gives the reduced celebration ramp and holds the beat;
    /// `reduceFlashing` caps the celebration glow and limits flashes; `storage` is not used (the engine's snapshot
    /// carries the progress and the kept solutions, R03-G08-08).
    ///
    /// Cost: O(1); no GPU work before the host's setup. Deterministic.
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    ///
    /// Cost: O(1). Deterministic.
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<PhasePrismPresenter> {
        ExperienceShell(id: id, presenter: PhasePrismPresenter(reduceMotion: reduceMotion,
                                                               reduceFlashing: reduceFlashing))
    }
}
#endif
