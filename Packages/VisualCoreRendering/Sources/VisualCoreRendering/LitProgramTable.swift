// LitProgramTable — feature R03-G10-05 T-R03G1005-028 (convergence round 1; FR-R03G1005-012, CLAUDE.md rule 13). The
// cached table of a lit game's program sources that eight round-three games each built privately: one source per part
// class from a shared vertex stage and a fragment per class, plus an optional backdrop program with its own stages,
// every fragment expanded once (`LitProgramSource.expanded`); and the lookup that answers an unknown class with a
// `#error` fragment naming the game, so the compiler refuses it by name and the caller's fallback runs. Pure and
// deterministic; the games that hold a private copy keep it (their sealed digests stay as they are).

/// The stages of a lit game's backdrop program (a screen quad drawn before the parts).
public struct LitBackdropProgram: Sendable, Equatable {
    /// The program class of the backdrop.
    public let program: Int
    /// The backdrop vertex stage (usually `RadialBackdropFrame.vertexSource`).
    public let vertex: String
    /// The backdrop vertex stage's name in error messages.
    public let vertexName: String
    /// The backdrop fragment stage (unexpanded; `#include` allowed).
    public let fragment: String
    /// The backdrop fragment stage's name in error messages.
    public let fragmentName: String

    /// A backdrop program `program` of the given stages and names. Cost: O(1).
    public init(program: Int, vertex: String, vertexName: String, fragment: String, fragmentName: String) {
        self.program = program
        self.vertex = vertex
        self.vertexName = vertexName
        self.fragment = fragment
        self.fragmentName = fragmentName
    }
}

extension LitProgramSource {
    /// The expanded sources of `programs` (each `vertex` named `vertexName` with `fragment(class)` named
    /// `fragmentName(class)`) and of `backdrop` when given, keyed by program class. A backdrop class equal to a part
    /// class replaces it. Cost: one include expansion per program. Deterministic.
    public static func table(programs: [Int], vertex: String, vertexName: String, fragment: (Int) -> String,
                             fragmentName: (Int) -> String,
                             backdrop: LitBackdropProgram? = nil) -> [Int: LitProgramSource] {
        var table: [Int: LitProgramSource] = [:]
        table.reserveCapacity(programs.count + 1)
        for program in programs {
            table[program] = LitProgramSource.expanded(vertex: vertex, fragment: fragment(program),
                                                       vertexName: vertexName, fragmentName: fragmentName(program))
        }
        if let backdrop {
            table[backdrop.program] = LitProgramSource.expanded(vertex: backdrop.vertex, fragment: backdrop.fragment,
                                                                vertexName: backdrop.vertexName,
                                                                fragmentName: backdrop.fragmentName)
        }
        return table
    }

    /// The source of `classIndex` in `table`, or a program whose fragment is
    /// `#error unknown <game> program class <classIndex>` and a newline (stages named `vertexName` and
    /// `fragmentName`), which the compiler refuses. Cost: O(1). Deterministic.
    public static func lookup(_ table: [Int: LitProgramSource], classIndex: Int, game: String, vertex: String,
                              vertexName: String, fragmentName: String) -> LitProgramSource {
        if let source = table[classIndex] { return source }
        return LitProgramSource(vertex: vertex, fragment: "#error unknown \(game) program class \(classIndex)\n",
                                vertexName: vertexName, fragmentName: fragmentName)
    }
}
