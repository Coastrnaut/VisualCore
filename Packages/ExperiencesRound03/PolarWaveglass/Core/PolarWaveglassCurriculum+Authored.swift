// PolarWaveglassCurriculum+Authored — feature R03-G09-03 T-R03G0903-019 (agent D) (FR-R03G0903-008; US4;
// SC-R03G0903-005; spec "Ideas" and "Band shapes"; research D9; contracts/curriculum.md). The 10 authored teaching
// recipes of Polar Waveglass, the first 2 of each band in band order, which the standard manifest
// (`PolarCurriculumManifest.standard`) reads. Each is a fixed recipe: the base, the lenses with their start values,
// allowed lists and twist flags, the gates, the shards, the hidden target, the band's slack, the idea it introduces
// and a teaching note of at most 80 characters.
//
// Every recipe keeps its band's lens count, dials, twist dials, list sizes, largest amplitude, move range and slack,
// and uses only ideas introduced by its band or an earlier one (contract "Idea use"); two keep a band-2 shape value
// apart on purpose (the spec checks authored levels against moves 1 … 60 only): authored 2 has no shard, so the petal
// dial comes alone, and authored 3's windows are wide so that only a shard parts its two amplitudes.
// While drafting, each was checked on a plain model of the committed rim (`PolarWaveglassRim`): an exhaustive
// enumeration of the setting space found exactly one solving setting, the target; the start is not the target and does
// not solve; a single dial step from the target fails (a contrast). Setting spaces 24, 4 | 72, 48 | 96, 72 | 1,152,
// 1,152 | 3,456, 1,728; moves 2, 2 | 3, 3 | 4, 6 | 6, 8 | 9, 12; budgets (moves + slack) 6, 6 | 6, 6 | 7, 9 | 8, 10 |
// 11, 14. The compiler's authored check (`PolarWaveglassCompiler.checkAuthored`: solver count 1 with a certificate,
// moves 1 … 60, the recipe's own slack, no repair, the idea check against its band) is the proof; a failing recipe
// refuses the whole compilation. No recipe is copied from another game.

extension PolarCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D9): `twistDial`, `amplitudeDial` |
    /// `petalDial`, `shard` | `twoModes`, `fixedLens` | `twinTwists`, `threeModes` | `fourModes`, `practice`.
    ///
    /// Rows: `gates` hold `[spoke, lo, hi]` in increasing spoke order, `shards` `[sector, lo, hi]` sorted by
    /// (sector, lo, hi), and `target` one `[petals, amplitude, twist]` row per lens (a fixed dial keeps its start
    /// value). Each lens is `lens(petals, of: allowed petals, amplitude, of: allowed amplitudes, twist:, turns:)` with
    /// its start values. Built once; deterministic.
    static let standardAuthored: [PolarRecipe] = [
        // Authored 0 (twistDial): one lens, petals 1, amplitude 2; only the twist turns. The one crest sits at spoke t,
        // so only twist 0 meets the gate at spoke 0 (window 78 … 82). Two −1 turns.
        recipe(base: 48,
               lenses: [lens(1, of: [1], 2, of: [2], twist: 2, turns: true)],
               gates: [[0, 78, 82]], shards: [],
               target: [[1, 2, 0]], slack: 4, idea: .twistDial,
               note: "Turn the twist dial until the rim's one crest sits inside the gate."),
        // Authored 1 (amplitudeDial): one lens with a fixed twist 5, so its crest is always at spoke 5; the crest
        // radius 80 + 16 · amplitude meets the window 126 … 130 only at amplitude 3. Two +1 turns.
        recipe(base: 80,
               lenses: [lens(1, of: [1], 1, of: [1, 2, 3, 4], twist: 5, turns: false)],
               gates: [[5, 126, 130]], shards: [],
               target: [[1, 3, 5]], slack: 4, idea: .amplitudeDial,
               note: "The amplitude dial lifts the crest: raise it into the gate's window."),
        // Authored 2 (petalDial): petals 1, 2 or 3 and a twist dial; three gates ask for crests at spokes 0, 8 and 16.
        // The windows 79 … 81 refuse twists 1 and 23 (crests at radius 78). One petal turn, two twist turns.
        recipe(base: 48,
               lenses: [lens(1, of: [1, 2, 3], 2, of: [2], twist: 22, turns: true)],
               gates: [[0, 79, 81], [8, 79, 81], [16, 79, 81]], shards: [],
               target: [[3, 2, 0]], slack: 3, idea: .petalDial,
               note: "The petal dial sets how many crests bloom: one for every gate."),
        // Authored 3 (shard): petals 2 with an amplitude and a twist dial; the wide windows 92 … 114 admit amplitude 2
        // (crest 96) and amplitude 3 (crest 112), but amplitude 3's troughs at 16 cross the shards 20 … 28 in sectors
        // 5 and 17. One amplitude turn, two twist turns.
        recipe(base: 64,
               lenses: [lens(2, of: [2], 3, of: [2, 3], twist: 2, turns: true)],
               gates: [[0, 92, 114], [12, 92, 114]], shards: [[5, 20, 28], [17, 20, 28]],
               target: [[2, 2, 0]], slack: 3, idea: .shard,
               note: "Both amplitudes fit the gates, but the deep one cuts through a shard."),
        // Authored 4 (twoModes): a twisting petals-1 lens and a petals-2-or-3 lens with an amplitude dial; their sum
        // must crest at spokes 0 and 12. Without the shard in sector 1, 3 settings solve. Four turns.
        recipe(base: 88,
               lenses: [lens(1, of: [1], 2, of: [2], twist: 15, turns: true),
                        lens(3, of: [2, 3], 1, of: [1, 2], twist: 0, turns: false)],
               gates: [[0, 88, 92], [12, 148, 152]], shards: [[1, 85, 88]],
               target: [[1, 2, 13], [2, 2, 0]], slack: 3, idea: .twoModes,
               note: "Two lenses add their waves: tune both until the sum crests in the gates."),
        // Authored 5 (fixedLens): the petals-2 lens is fixed; the petals-1 lens turns its amplitude (1, 2, 3) and
        // twist. Without the shard in sector 0, 2 settings solve. One amplitude turn, five twist turns.
        recipe(base: 96,
               lenses: [lens(2, of: [2], 2, of: [2], twist: 0, turns: false),
                        lens(1, of: [1], 3, of: [1, 2, 3], twist: 8, turns: true)],
               gates: [[0, 137, 141], [12, 115, 119]], shards: [[0, 132, 137]],
               target: [[2, 2, 0], [1, 1, 3]], slack: 3, idea: .fixedLens,
               note: "The first lens never turns: shape the second lens around its fixed wave."),
        // Authored 6 (twinTwists): two twisting lenses (petals 1 and 2) and an amplitude dial on the first; one gate at
        // spoke 2. Without the shard in sector 0, 2 settings solve; the one in sector 14 lies 2 above the target's
        // sweep. Six turns.
        recipe(base: 72,
               lenses: [lens(1, of: [1], 1, of: [1, 2], twist: 3, turns: true),
                        lens(2, of: [2], 1, of: [1], twist: 4, turns: true)],
               gates: [[2, 112, 114]], shards: [[0, 102, 103], [14, 68, 72]],
               target: [[1, 2, 0], [2, 1, 6]], slack: 2, idea: .twinTwists,
               note: "Two twist dials: turn one lens, then the other, until both waves agree."),
        // Authored 7 (threeModes): three lenses of petals 1, 2 and 3; twist dials on the first and third, an amplitude
        // dial on the second. Without the shard in sector 1, 3 settings solve; the one in sector 8 lies 2 above the
        // target's sweep. Eight turns.
        recipe(base: 96,
               lenses: [lens(1, of: [1], 2, of: [2], twist: 6, turns: true),
                        lens(2, of: [2], 1, of: [1, 2], twist: 0, turns: false),
                        lens(3, of: [3], 1, of: [1], twist: 12, turns: true)],
               gates: [[12, 109, 112], [23, 144, 148]], shards: [[1, 139, 140], [8, 74, 78]],
               target: [[1, 2, 2], [2, 2, 0], [3, 1, 15]], slack: 2, idea: .threeModes,
               note: "Three lenses: find the slow wave first, then fit the faster ones to it."),
        // Authored 8 (fourModes): four lenses of petals 1, 2, 3 and 4-or-5; two twist dials, an amplitude dial and a
        // petal dial (3,456 settings). Without the shard in sector 0, 3 settings solve; without the one in sector 1, 2.
        // Nine turns.
        recipe(base: 128,
               lenses: [lens(1, of: [1], 2, of: [2], twist: 3, turns: true),
                        lens(2, of: [2], 3, of: [1, 2, 3], twist: 0, turns: false),
                        lens(3, of: [3], 1, of: [1], twist: 22, turns: true),
                        lens(5, of: [4, 5], 1, of: [1], twist: 0, turns: false)],
               gates: [[0, 174, 178], [12, 174, 178]], shards: [[0, 153, 166], [1, 168, 175]],
               target: [[1, 2, 8], [2, 2, 0], [3, 1, 0], [4, 1, 0]], slack: 2, idea: .fourModes,
               note: "Four lenses share one rim: change one dial at a time and read the crests."),
        // Authored 9 (practice): four lenses, the third fixed; twist dials on the first and fourth (six and five turns
        // away) and an amplitude dial; three shards 2 clear of the target's sweeps. Twelve turns, the band's most.
        recipe(base: 128,
               lenses: [lens(1, of: [1], 2, of: [2], twist: 18, turns: true),
                        lens(2, of: [2], 2, of: [1, 2, 3], twist: 0, turns: false),
                        lens(3, of: [3], 1, of: [1], twist: 6, turns: false),
                        lens(5, of: [5], 1, of: [1], twist: 19, turns: true)],
               gates: [[0, 190, 194], [10, 136, 140], [19, 146, 150]],
               shards: [[3, 138, 142], [7, 98, 102], [8, 130, 134]],
               target: [[1, 2, 0], [2, 1, 0], [3, 1, 6], [5, 1, 0]], slack: 2, idea: .practice,
               note: "A far start on four lenses: plan every dial before the first turn."),
    ]

    /// An authored recipe; `gates` rows are `[spoke, lo, hi]`, `shards` rows `[sector, lo, hi]` and `target` rows
    /// `[petals, amplitude, twist]`, one per lens. Cost: O(lenses + gates + shards).
    private static func recipe(base: Int, lenses: [PolarWaveglassLevel.Lens], gates: [[Int]], shards: [[Int]],
                               target: [[Int]], slack: Int, idea: PolarIdea, note: String) -> PolarRecipe {
        var gateList: [PolarWaveglassLevel.Gate] = []
        for row in gates {
            precondition(row.count == 3, "an authored gate row is [spoke, lo, hi]")
            gateList.append(PolarWaveglassLevel.Gate(spoke: row[0], lo: row[1], hi: row[2]))
        }
        var shardList: [PolarWaveglassLevel.Shard] = []
        for row in shards {
            precondition(row.count == 3, "an authored shard row is [sector, lo, hi]")
            shardList.append(PolarWaveglassLevel.Shard(sector: row[0], lo: row[1], hi: row[2]))
        }
        var petals: [Int] = []
        var amplitudes: [Int] = []
        var twists: [Int] = []
        for row in target {
            precondition(row.count == 3, "an authored target row is [petals, amplitude, twist]")
            petals.append(row[0])
            amplitudes.append(row[1])
            twists.append(row[2])
        }
        return PolarRecipe(base: base, lenses: lenses, gates: gateList, shards: shardList,
                           target: PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists),
                           slack: slack, idea: idea, note: note)
    }

    /// An authored lens with start `petals` over `allowedPetals`, start `amplitude` over `allowedAmplitudes`, start
    /// `twist` and whether the twist turns. Cost: O(|allowed|).
    private static func lens(_ petals: Int, of allowedPetals: [Int], _ amplitude: Int, of allowedAmplitudes: [Int],
                             twist: Int, turns: Bool) -> PolarWaveglassLevel.Lens {
        PolarWaveglassLevel.Lens(petals: petals, allowedPetals: allowedPetals, amplitude: amplitude,
                                 allowedAmplitudes: allowedAmplitudes, twist: twist, twistAdjustable: turns)
    }
}
