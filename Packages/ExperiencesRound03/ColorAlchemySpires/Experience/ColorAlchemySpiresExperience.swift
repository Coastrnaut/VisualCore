// ColorAlchemySpiresExperience — feature R03-G05-10 (T-R03G0510-012, FR-R03G0510-002, 004, research R7; contract
// specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). The public face of the framework
// `ColorAlchemySpiresExperience`: the experience's id and the factory the one app's registry calls (the same parameter
// list as Harmonic Archipelago's). Under Reduce Motion the solve celebration is the reduced ramp and the beat (so the
// beam pulse) holds at 0; Reduce Flashing caps the celebration glow and selects the glow graph with the shared flash
// limiter. iOS only: the Core and the Scene build on the host, this target needs the GL host. Modelled on
// `HarmonicArchipelagoExperience` (R03-G04-10).
#if os(iOS)
import ColorAlchemySpiresScene
import VisualCoreExperience
import VisualCoreExperienceHost

/// Builds Color Alchemy Spires as an experience of the one app.
///
/// Cost: O(1) per call. Deterministic.
public enum ColorAlchemySpiresExperience {
    /// The catalog id text, `r03-g05.color-alchemy-spires` (also the engine's digest domain prefix).
    static let rawID: String = "r03-g05.color-alchemy-spires"

    /// The catalog id `r03-g05.color-alchemy-spires`; nil only if the id text were malformed.
    ///
    /// Cost: O(1). Deterministic.
    public static let id = ExperienceID(rawValue: rawID)

    /// The experience registered as `id`; `reduceMotion` gives the reduced celebration ramp and holds the beat;
    /// `reduceFlashing` caps the celebration glow and limits flashes; `storage` is not used (the engine's snapshot
    /// carries the progress and the kept solutions, R03-G05-08).
    ///
    /// Cost: O(1); no GPU work before the host's setup. Deterministic.
    @MainActor
    public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                            reduceFlashing: Bool) -> any Experience {
        make(id: id, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing)
    }

    /// The experience's shell with its presenter exposed (tests).
    @MainActor
    static func make(id: ExperienceID, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false) -> ExperienceShell<ColorAlchemySpiresPresenter> {
        ExperienceShell(id: id, presenter: ColorAlchemySpiresPresenter(reduceMotion: reduceMotion,
                                                                       reduceFlashing: reduceFlashing))
    }
}
#endif
