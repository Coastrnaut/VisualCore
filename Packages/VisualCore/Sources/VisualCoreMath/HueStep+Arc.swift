// HueStep+Arc — feature R03-G16-01 T-R03G1601-005 (contract
// specs/r03-g16-01-domain-rules-normalized-action-cont/contracts/color-vaults-core.md; research S1). Whether a hue
// step lies on an arc of the hue ring given by its start and width: the filter test Color Vaults needs for every
// chamber, shared and game-free (owner reuse ruling 2026-12-03) so a band, filter or wedge in a later colour game is
// not written again. Exact integer arithmetic only; standard library only (no Foundation).

extension HueStep {
    /// Whether self lies on the arc of `width` steps that starts at `start` and runs up the ring:
    /// (rawValue − start.rawValue) mod 12 < width. False for every width ≤ 0, true for every width ≥ 12.
    ///
    /// Range: any `Int` width (`Int.min` and `Int.max` included) without overflow; the arc of width w covers the
    /// steps start, start + 1, …, start + w − 1 (mod 12), so width 0 is a clear filter and width 12 the whole ring.
    /// Cost: O(1), no allocation. Deterministic.
    public func isOnArc(from start: HueStep, width: Int) -> Bool {
        guard width > 0 else { return false }
        guard width < HueStep.count else { return true }
        let offset: Int = HueStep.reduce(rawValue - start.rawValue)
        return offset < width
    }
}
