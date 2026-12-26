// ShuttleStep+Starts — feature R03-G20-03 T-R03G2003-006 (FR-R03G2003-012; lift L2; spec clarify Q7, Q12; contract
// specs/r03-g20-03-procedural-level-compiler-and-autho/contracts/lifts.md §L2). Every start of a ``ShuttleStep`` that
// stands on a given offset after a given number of ``ShuttleStep/stepped()`` ticks: the inverse question a level
// compiler asks when it times a mover to a cell. Game-free; exact integers on the phase ring of period 4 × amplitude;
// standard library only.

extension ShuttleStep {
    /// Every valid start (``init(amplitude:offset:direction:)`` accepts it) of a shuttle of `amplitude` that stands on
    /// `offset` after `ticks` calls of ``stepped()``, offset ascending and +1 before −1 for equal offsets.
    ///
    /// Range: [] unless 1 ≤ `amplitude` ≤ `Int.max` / 4, −amplitude ≤ `offset` ≤ +amplitude and `ticks` ≥ 0. Two
    /// starts for an inner offset (it is passed in both directions), one for an end offset (±amplitude is passed in
    /// one direction only); the result repeats with period 4 × amplitude in `ticks`. Determinism: exact arithmetic on
    /// the phase p of a state (direction +1: p = offset + amplitude; direction −1: p = 3 × amplitude − offset), each
    /// step adding 1 modulo 4 × amplitude; no state. Cost: O(1).
    public static func starts(amplitude: Int, standingAt offset: Int, afterTicks ticks: Int) -> [ShuttleStep] {
        guard amplitude >= 1, amplitude <= Int.max / 4, offset >= -amplitude, offset <= amplitude,
              ticks >= 0 else { return [] }
        let period: Int = 4 * amplitude
        let back: Int = ticks % period
        var found: [ShuttleStep] = []
        for direction in [1, -1] {
            if direction == 1 && offset == amplitude { continue }
            if direction == -1 && offset == -amplitude { continue }
            let phase: Int = direction == 1 ? offset + amplitude : 3 * amplitude - offset
            let difference: Int = phase - back
            let start: Int = difference < 0 ? difference + period : difference
            let startOffset: Int = start < 2 * amplitude ? start - amplitude : 3 * amplitude - start
            let startDirection: Int = start < 2 * amplitude ? 1 : -1
            if let shuttle = ShuttleStep(amplitude: amplitude, offset: startOffset, direction: startDirection) {
                found.append(shuttle)
            }
        }
        found.sort { (left: ShuttleStep, right: ShuttleStep) -> Bool in
            left.offset != right.offset ? left.offset < right.offset : left.direction > right.direction
        }
        return found
    }
}
