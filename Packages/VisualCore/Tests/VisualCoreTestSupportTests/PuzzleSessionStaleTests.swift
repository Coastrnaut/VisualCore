// PuzzleSessionStaleTests — feature R03-G16-09 T-R03G1609-003 (agent A) (FR-R03G1609-012; research D8; contract
// specs/r03-g16-09-unit-integration-simulator-and-shad/contracts/regression.md §7). Written before the code it proves.
// `PuzzleSessionScript.staleProblems`, the check right after a stale action of a scripted session:
// - the cue delivered once and the status text unchanged (nil included) give no problem;
// - no cue, two cues, another cue, or the wanted cue before another one give exactly the cue text with the cues;
// - another status text gives exactly the text problem, and both faults give both texts, the cue first.
// The texts are byte-equal to those of Polar Waveglass's session, which called them "stale". Literal inputs only.
import Testing
import VisualCoreTestSupport

@Suite @MainActor struct PuzzleSessionStaleTests {
    /// The step's name in the texts.
    static let name: String = "stale"
    /// The wanted cue's name.
    static let cue: String = "none"
    /// The status text before the stale action.
    static let shown: String = "Turn gate 1."

    /// The problems for `cues` after `before` earlier ones, with `shownText` on a status line that showed ``shown``.
    static func problems(_ cues: [String], before: Int, shownText: String? = shown) -> [String] {
        PuzzleSessionScript.staleProblems(name: name, cues: cues, cuesBefore: before, cue: cue,
                                          shownText: shownText, wantedText: shown)
    }

    @Test func oneCueAndAnUnchangedTextGiveNoProblem() {
        #expect(Self.problems(["none"], before: 0) == [])
        #expect(Self.problems(["warning", "none"], before: 1) == [])
        let empty: [String] = PuzzleSessionScript.staleProblems(name: Self.name, cues: ["none"], cuesBefore: 0,
                                                                cue: Self.cue, shownText: nil, wantedText: nil)
        #expect(empty == [], "an empty status line stays empty")
        let other: [String] = PuzzleSessionScript.staleProblems(name: "late", cues: ["warning"], cuesBefore: 0,
                                                                cue: "warning", shownText: "a", wantedText: "a")
        #expect(other == [], "the cue is the caller's")
    }

    @Test func aMissingARepeatedOrAnotherCueIsNamedWithTheCues() {
        let start: String = "stale: the refusal's cue was not delivered: "
        #expect(Self.problems([], before: 0) == [start + "[]"])
        #expect(Self.problems(["none"], before: 1) == [start + "[\"none\"]"], "an old cue is not a new one")
        #expect(Self.problems(["none", "none"], before: 0) == [start + "[\"none\", \"none\"]"])
        #expect(Self.problems(["warning"], before: 0) == [start + "[\"warning\"]"])
        #expect(Self.problems(["none", "warning"], before: 1) == [start + "[\"none\", \"warning\"]"])
    }

    @Test func anotherTextIsNamedAndBothFaultsComeInOrder() {
        let text: String = "stale: the stale tick shows no text"
        #expect(Self.problems(["none"], before: 0, shownText: "Too late.") == [text])
        #expect(Self.problems(["none"], before: 0, shownText: nil) == [text], "a cleared line is another text")
        let both: [String] = PuzzleSessionScript.staleProblems(name: "step 3", cues: ["warning"], cuesBefore: 0,
                                                               cue: "none", shownText: "Too late.", wantedText: nil)
        let wanted: [String] = ["step 3: the refusal's cue was not delivered: [\"warning\"]",
                                "step 3: the stale tick shows no text"]
        #expect(both == wanted)
    }
}
