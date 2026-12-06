// LookConstant — feature R03-G06-05 T-R03G0605-032 (convergence round 1; CLAUDE.md rule 13). The shading constants of
// a lit game's look as one canonical "constants" line: a colour encodes as `LookEncoding.vector`, a scalar as
// `LookEncoding.number`, after the first field "constants". Color Alchemy Spires and Gradient Locksmith each held the
// enum and the line privately; the text is byte-equal, so their look digests are unchanged.
// Pure and deterministic.

/// One shading constant of a look's canonical constants line: a linear RGB colour or a scalar.
///
/// Range: any values (non-finite ones encode as "nan", "inf", "-inf"). Cost: O(1). Deterministic.
public enum LookConstant: Sendable, Equatable {
    /// A linear RGB colour, encoded as three numbers.
    case color(SIMD3<Double>)
    /// A scalar, encoded as one number.
    case scalar(Double)
}

extension LookEncoding {
    /// The canonical constants line: "constants" followed by every constant in order (a colour as `vector(_:)`, a
    /// scalar as `number(_:)`), one space apart, ending in one LF (`line(_:)`).
    ///
    /// Range: any constants; an empty list gives "constants\n". Cost: linear in the number of constants.
    /// Deterministic.
    public static func constantsLine(_ constants: [LookConstant]) -> String {
        var fields: [String] = ["constants"]
        fields.reserveCapacity(constants.count + 1)
        for constant in constants {
            switch constant {
            case let .color(value): fields.append(vector(value))
            case let .scalar(value): fields.append(number(value))
            }
        }
        return line(fields)
    }
}
