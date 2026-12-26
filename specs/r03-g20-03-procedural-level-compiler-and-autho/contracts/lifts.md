# Contract: lifts L1 and L2 into VisualCoreMath (R03-G20-03)

Compiled and tested at plan in a scratch copy (research D1): "public declarations: 6521; undocumented: 0" after
`check_public_api.py --update`, exactly these two added lines (no removal). At implement the base is 6,520
(R03-G19-04's `glyphShape`, 64756e575), so the count is 6522 (analyze A2). Installed and committed in b7ab43820
(2026-12-26): `check_public_api.py --update` added exactly these two lines (the file 6,521 → 6,523 lines) and
`api-lift` printed "public declarations: 6522; undocumented: 0":

| Module | Kind | Declaration |
|---|---|---|
| VisualCoreMath | func | public func stepImage(axis: Int, sign: Int, under symmetry: GridSymmetry) -> (axis: Int, sign: Int)? |
| VisualCoreMath | func | public static func starts(amplitude: Int, standingAt offset: Int, afterTicks ticks: Int) -> [ShuttleStep] |

(Baseline file form: `<module> | <kind> | <declaration>`, one line each.)

## §L1 `Packages/VisualCore/Sources/VisualCoreMath/GridSymmetry+Step.swift`

```swift
// GridSymmetry+Step — feature R03-G20-03 T-R03G2003-005 (FR-R03G2003-012; lift L1; spec clarify Q7, Q12; contract
// specs/r03-g20-03-procedural-level-compiler-and-autho/contracts/lifts.md §L1). The image of an axis-aligned unit step
// under a ``GridSymmetry``: the axis (0 along a row, the column changes; 1 along a column, the row changes) and the
// sign the step takes after the symmetry, for all eight symmetries, so a level compiler can key the movers of a layout
// (corridors, shuttles, sliders, rails) under ``CellGrid/image(of:under:)`` and
// ``CellGrid/transposedImage(of:under:)``. Game-free; exact integers; standard library only.

extension CellGrid {
    /// The image of a unit step along `axis` with sign `sign` under `symmetry`: the axis and sign the step has after
    /// the symmetry maps both of its cells. Axis 0 is a step along a row (the column changes by `sign`), axis 1 a step
    /// along a column (the row changes by `sign`). `identity` and `mirrorRows` keep an axis-0 step, `halfTurn` and
    /// `mirrorColumns` reverse it; the four row-column swaps turn it into an axis-1 step (`quarterTurn` and
    /// `transpose` with the same sign, `threeQuarterTurn` and `antiTranspose` reversed). Axis 1: `identity` and
    /// `mirrorColumns` keep it, `halfTurn` and `mirrorRows` reverse it, `threeQuarterTurn` and `transpose` turn it into
    /// axis 0 with the same sign, `quarterTurn` and `antiTranspose` reversed.
    ///
    /// Range: nil unless `axis` is 0 or 1 and `sign` is +1 or −1; every symmetry is accepted on every grid, the
    /// row-column swaps included (they agree with ``image(of:under:)`` on a square and with
    /// ``transposedImage(of:under:)`` on a rectangle: stepping a cell then mapping it equals mapping it then stepping
    /// along the image). The result does not depend on the grid's size. Determinism: exact, no state. Cost: O(1).
    public func stepImage(axis: Int, sign: Int, under symmetry: GridSymmetry) -> (axis: Int, sign: Int)? {
        guard axis == 0 || axis == 1, sign == 1 || sign == -1 else { return nil }
        let alongRow: Bool = axis == 0
        switch symmetry {
        case .identity:
            return (axis: axis, sign: sign)
        case .halfTurn:
            return (axis: axis, sign: -sign)
        case .mirrorRows:
            return (axis: axis, sign: alongRow ? sign : -sign)
        case .mirrorColumns:
            return (axis: axis, sign: alongRow ? -sign : sign)
        case .quarterTurn:
            return alongRow ? (axis: 1, sign: sign) : (axis: 0, sign: -sign)
        case .threeQuarterTurn:
            return alongRow ? (axis: 1, sign: -sign) : (axis: 0, sign: sign)
        case .transpose:
            return alongRow ? (axis: 1, sign: sign) : (axis: 0, sign: sign)
        case .antiTranspose:
            return alongRow ? (axis: 1, sign: -sign) : (axis: 0, sign: -sign)
        }
    }
}
```

## §L2 `Packages/VisualCore/Sources/VisualCoreMath/ShuttleStep+Starts.swift`

```swift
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
```

## Tests (`Packages/VisualCore/Tests/VisualCoreMathTests/`)

- `GridSymmetryStepTests.swift`: `stepCommutesWithEveryCellMap` (grids 2…5 × 2…5, every symmetry, cell, axis, sign:
  stepping then mapping equals mapping then stepping along the image; `image(of:under:)` on squares,
  `transposedImage(of:under:)` for row-column swaps on rectangles); `refusesOtherAxesAndSigns`; `tableIsExact` (the
  eight rows of data-model.md written out).
- `ShuttleStepStartsTests.swift`: `equalsBruteForce` (amplitude 1 … 5, every offset, ticks 0 … 12A, against
  stepping every valid start); `refusals` (amplitude 0, offset out of range, negative ticks, amplitude `Int.max`);
  `extremeAmplitudeDoesNotTrap` (amplitude `Int.max / 4`, ticks `Int.max`: two starts).
- Explicit types, plain loops, no closure-heavy literals; header comment with feature and FR ids.
- Installed (b7ab43820): `host-vc` "Test run with 6 tests in 2 suites passed" (4,480 commuting checks, 1,535
  brute-force checks); `documented-api-vc` PASS; `type-check-scan-vc` no warning naming the four files;
  `host-vc-math` 512 tests in 67 suites passed. The two source files above are the installed text.

## README sentence (`Packages/VisualCore/README.md`, after the "Two more (R03-G13-03)" paragraph, :662-666)

Installed at :668-672 with one more sentence, "Suites `GridSymmetryStepTests` and `ShuttleStepStartsTests`.";
"## Spatial controls" moved to :674.

"Two more (R03-G20-03): `CellGrid.stepImage(axis:sign:under:)` (`GridSymmetry+Step.swift`) gives the axis and sign
of a unit step after any of the eight grid symmetries, and `ShuttleStep.starts(amplitude:standingAt:afterTicks:)`
(`ShuttleStep+Starts.swift`) lists every shuttle start that stands on an offset after a number of steps; Time-Lock
Labyrinth's compiler keys its sentinels and times its catcher sentinels with them."
