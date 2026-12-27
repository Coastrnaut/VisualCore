// TravellingWave+Breath — feature R04-F05 T-R04F05-008 (agent C) (FR-R04F05-009; contracts/shaders.md §P6). The
// breathing gain of an emitter: one call of the travelling-wave gain with the wave switched off, so the games of
// round four do not copy the arguments.

extension TravellingWave {
    /// The breathing gain of an emitter, 1 + rhythm · sin(2π · beat ÷ period): `gain` with core 1, wave 0, length 1
    /// and position 0, bit for bit.
    ///
    /// Range: 1 ± |rhythm|; 1 for a period below 1 or a rhythm that is not finite. Cost: as `gain`. Deterministic.
    public static func breath(rhythm: Double, beat: Int, period: Int) -> Double {
        gain(core: 1, wave: 0, length: 1, rhythm: rhythm, position: 0, beat: beat, period: period)
    }
}
