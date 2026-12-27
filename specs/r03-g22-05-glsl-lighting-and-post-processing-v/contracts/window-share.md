# Contract: `TickBlend.windowShare` for four gates (written by R03-G22-05)

**In HEAD since bf8f61303** (2026-12-27, installed by R03-G20-05); this look calls it (branch A). Ruling R9 of
[plan.md](../plan.md) is accepted: R03-G20-05
installed it inside its lift window for `GhostTrail` (its tasks T-009 … T-013, note A21), and the three other gates call
it. This gate installs it only in the plan's branch B, if that order changes.

## One rule for four callers

share(p; from, to) = clamp((p − from) ÷ (to − from), 0, 1).

| Gate | Its own words | The call | Bits |
|---|---|---|---|
| R03-G20-05 door | clamp((p − doorHold) ÷ (1 − doorHold)), hold 0.75 | `windowShare(p, from: doorHold, to: 1)` | equal |
| R03-G21-05 growth | clamp(p ÷ bloomHold), hold 0.6 | `windowShare(p, from: 0, to: bloomHold)` | equal |
| R03-G21-05 opening | clamp((p − bloomHold) ÷ (1 − bloomHold)) | `windowShare(p, from: bloomHold, to: 1)` | equal |
| R03-G23-05 older, travel, newer | clamp((p − from) ÷ (to − from)) for 0 … 0.25, 0.25 … 0.75, 0.75 … 1 | the same three windows | equal |
| R03-G22-05 out, in | 1 − share(0, starOut); share(starIn, 1) | `windowShare(q, from: 0, to: starOut)`, `windowShare(q, from: starIn, to: 1)` | equal |

The model compared the eight windows over 29,768 values of p, among them every eased frame of N = 18 … 60: 0 values
differ in a bit (M). The reason: p − 0 = p, hold − 0 = hold, and all four forms divide the same two numbers.

A one-argument "held share" serves only the first and the third line. That is why this contract replaces the draft names
`held-share.md` and `opening(hold:)` of R03-G21-05.

## Swift (VisualCoreParameters, `TickBlend.swift`)

```swift
extension TickBlend {
    /// The part of a step's share that falls into the window `from` … `to`: clamp((share − from) ÷ (to − from), 0, 1).
    /// 0 up to `from`, 1 from `to` on, linear between; so one step can play several movements one after another.
    ///
    /// Range: any numbers. A non-finite input gives 0. An empty or reversed window (`to` ≤ `from`) is a cut: 1 when
    /// `share` ≥ `to`, else 0. Non-decreasing in `share` for a fixed window. Cost: O(1). Deterministic: the same
    /// inputs give the same bits.
    public static func windowShare(_ share: Double, from: Double, to: Double) -> Double {
        guard share.isFinite, from.isFinite, to.isFinite else { return 0 }
        guard to > from else { return share >= to ? 1 : 0 }
        return min(max((share - from) / (to - from), 0), 1)
    }
}
```

It is a static function of a number, not a property of a blend, because three of the callers pass a share that they keep
beside the blend. It has no GLSL twin: every caller computes its shares on the CPU.

## API baseline (exactly one line, module `VisualCoreParameters`, none removed)

| Kind | Text |
|---|---|
| func | `public static func windowShare(_ share: Double, from: Double, to: Double) -> Double` |

With N the count before, the count afterwards is N + 1. In R03-G20-05's window it is N + 6 with the five `GhostTrail`
lines. `check_public_api.py --update` shows the exact text; the line above is a prediction.

## Tests (`TickBlendTests.swift`, 4 more than its 6)

1. `windowShareEqualsTheFourInlineForms`: the table above, bit-equal over 2,001 shares and the eased frames of N = 18 …
   60. The inline forms are written out in the test.
2. `windowShareIsClampedAndMonotonic`: exactly 0 at `from` and below, exactly 1 at `to` and above.
3. `anEmptyWindowIsACut`: `from` = `to` = 0.6 gives 0 at 0.5 and 1 at 0.6; a reversed window follows the same rule.
4. `wildSharesAreZero`: NaN and infinity in each of the three places.

## Who installs, and what the others do

| State when a gate of the four reaches its install | That gate |
|---|---|
| `windowShare` is in HEAD | calls it; adds no declaration |
| it is not, and another of the four has committed its own form | installs this contract in a lift window and forwards the other form bit for bit |
| it is not, and no other form is committed | keeps one local function with these words and hands the lift on |

**Ruled (R9)**: R03-G20-05 installs it with `GhostTrail`. That gate opens a VisualCore window anyway, so one line of the
baseline and four tests come at no extra reference regression; its `doorShare` is then written as a call from the start.
The three sibling gates carry a dated note of this ruling: R03-G20-05 (A21, count N + 6), R03-G21-05 (T-027 … T-032 fall
away) and R03-G23-05 (its row 5 asks for `windowShare`).

## If this gate installs it (branch B)

Rows of [plan.md](../plan.md) §Window share branches, one commit, before manifest step 1. The caller that is already
committed becomes one call and keeps its declaration, so its game's documented count stays; its look digest must not
change. `Packages/VisualCore/README.md` gets one sentence after the `TickBlend` paragraph (line 1076 today).
