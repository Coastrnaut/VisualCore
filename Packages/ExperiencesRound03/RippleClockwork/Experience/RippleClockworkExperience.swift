// RippleClockworkExperience — feature R03-G02-10 T-R03G0210-011 (agent G) (FR-R03G0210-002; research R7; contract
// specs/r03-g02-10-implementation-lock-and-device-read/contracts/api.md). The public face of the framework
// `RippleClockworkExperience`: the experience's id and the factory the one app's registry calls (the same parameter
// list as Harmonic Helix's). Under Reduce Motion the solve celebration is the reduced ramp and the scene stands still
// at the golden tick; Reduce Flashing caps the celebration glow and selects the glow graph with the shared flash
// limiter. iOS only: the Core and the Scene build on the host, this target needs the GL host. Modelled on
// `HarmonicHelixExperience` (R03-G01-10).
#if os(iOS)
import RippleClockworkScene
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Ripple Clockwork as an experience of the one app.
public enum RippleClockworkExperience {
    /// The catalog id text, `r03-g02.ripple-clockwork` (also the engine's digest domain).
    static let rawID: String = "r03-g02.ripple-clockwork"

    /// The catalog id `r03-g02.ripple-clockwork`; nil only if the id text were malformed.
    public static let id = ExperienceID(rawValue: rawID)

    /// The experience registered as `id`; `reduceMotion` gives the reduced celebration ramp; `reduceFlashing` caps
    /// the celebration glow and limits flashes; `storage` is not used (the engine's snapshot carries the progress and
    /// the kept solutions, R03-G02-08).
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<RippleClockworkPresenter> {
        ExperienceShell(id: id, presenter: RippleClockworkPresenter(reduceMotion: reduceMotion,
                                                                    reduceFlashing: reduceFlashing))
    }
}
#endif
