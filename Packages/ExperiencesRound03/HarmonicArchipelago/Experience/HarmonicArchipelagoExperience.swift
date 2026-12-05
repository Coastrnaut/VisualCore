// HarmonicArchipelagoExperience — feature R03-G04-10 (T-R03G0410-012, FR-R03G0410-002, 004, research R7; contract
// specs/r03-g04-10-implementation-lock-and-device-read/contracts/api.md). The public face of the framework
// `HarmonicArchipelagoExperience`: the experience's id and the factory the one app's registry calls (the same
// parameter list as Prism Symphony's). Under Reduce Motion the solve celebration is the reduced ramp and the beat (so
// the membrane tick) holds at 0; Reduce Flashing caps the celebration glow and selects the glow graph with the shared
// flash limiter. iOS only: the Core and the Scene build on the host, this target needs the GL host. Modelled on
// `PrismSymphonyExperience` (R03-G03-10).
#if os(iOS)
import HarmonicArchipelagoScene
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Harmonic Archipelago as an experience of the one app.
public enum HarmonicArchipelagoExperience {
    /// The catalog id text, `r03-g04.harmonic-archipelago` (also the engine's digest domain prefix).
    static let rawID: String = "r03-g04.harmonic-archipelago"

    /// The catalog id `r03-g04.harmonic-archipelago`; nil only if the id text were malformed.
    public static let id = ExperienceID(rawValue: rawID)

    /// The experience registered as `id`; `reduceMotion` gives the reduced celebration ramp and holds the beat;
    /// `reduceFlashing` caps the celebration glow and limits flashes; `storage` is not used (the engine's snapshot
    /// carries the progress and the kept solutions, R03-G04-08).
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<HarmonicArchipelagoPresenter> {
        ExperienceShell(id: id, presenter: HarmonicArchipelagoPresenter(reduceMotion: reduceMotion,
                                                                        reduceFlashing: reduceFlashing))
    }
}
#endif
