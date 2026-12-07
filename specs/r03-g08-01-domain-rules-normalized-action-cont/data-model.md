# Data model: R03-G08-01 — Phase Prism

## PhasePrismLevel (stored, schema 1)

| Field | Type | Validation (reason code `r3-g08.<code>`) |
|---|---|---|
| version | Int | 1 (`version`) |
| id | String | slug ≤ 32 (`id`) |
| lanes | Int | 2 … 6 (`lanes`) |
| layers | Int | 1 … 8 (`layers`) |
| chambers | [Chamber] | 1 … 24 (`chamberCount`); each valid (`chamberPlace`, `arm`, `phase`); no two in one layer share a lane (`overlap`); ≤ 8 adjustable (`adjustableCount`) |
| packets | [Packet] | 1 … 3 (`packetCount`); each valid (`source`, `harmonic`, `allowed`, `beads`) |
| traps | [Facet] | 0 … 12 (`trapCount`); in range, distinct, not a bead (`trap`) |
| budget | Int | 1 … 60 (`budget`) |
| certifiedImpossible | Bool | needs an adjustable variable (`impossibleFlag`) |
| (derived) settings | Int | product of adjustable domains ≤ 1,000,000 (`settings`) |

- **Chamber:** `lane` (0 … lanes − 2; joins lane and lane + 1), `layer` (1 … layers), `arm` (0 … 3), `phase`
  (0 … 3, the start), `adjustable` (Bool).
- **Packet:** `source` (0 … lanes − 1), `harmonic` (start, in `allowed`), `allowed` (sorted, distinct, ⊆ 1 … 4,
  1 … 4 entries; adjustable when it has more than one), `beads` (1 … 8 facets, strictly increasing layer).
- **Facet:** `layer` (1 … layers), `lane` (0 … lanes − 1).

## PrismSetting

`phases: [Int]` (one per chamber, fixed ones at their start) and `harmonics: [Int]` (one per packet). Hashable; its
canonical line for digests is `p=<phases joined>;h=<harmonics joined>`.

## OpticsReadout (shared)

For one packet: `numerators[layer][lane]` with `denominator(layer) = 4^layer`; the total of each layer equals the
denominator.

## PrismJudgement

`solved` · `beadDim(packet, layer, lane, numerator, denominator)` · `trapLit(trap, packet, numerator, denominator)`
· `impossible`. The first failure in packet order: beads in order, then traps in order.

## Play state

`setting`, `moves`, `tick`, `outcome` (`open`, `failedCommit(PrismJudgement)`, `solved`, `impossible`), and the
`SnapshotHistory` of (setting, moves). Transitions:

- dial step (open or after a failed commit): budget check, then the stepped setting, moves + 1, the outcome back to
  `open`;
- undo / redo: the snapshot, outcome `open`;
- restart: the start setting, moves 0, undoable (accepted even at the start);
- every accepted dial step and every restart clears the redo stack;
- commit: the judgement; solved and impossible end play (`levelEnded` afterwards).
