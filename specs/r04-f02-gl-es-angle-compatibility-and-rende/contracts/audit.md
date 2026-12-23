# Contract: R04-F02 audit (test-internal and tools)

## Table generator

`python3 scripts/renderer_requirements_round4.py [--write | --check] [--root DIR]`.

| Mode | Behaviour |
|---|---|
| `--write` | Writes the table and prints `WROTE <path>: 48 entries`. |
| `--check` | Exits 0 with `PASS: renderer requirements round 4, 48 entries`, or exits 1 with `DIFF` lines naming the first differing entry. |
| Any mode | Exits 2 when the catalog is unreadable or a clarified id is missing from the catalog. |

Two cases count as a missing clarified id: an id that is not a Round 4 game, and an id whose design lacks the feature's
word.

## Requirement table decoder (in `Round4RendererAuditTests.swift`)

`RequirementTable4.decode(_ data: Data, catalog: [String: String]) throws -> RequirementTable4` throws
`TableError4` before any report is read. The cases are:

- `schema(Int)`;
- `unknownFamily(String)`;
- `unknownFeature(String)`;
- `negativeMinimum(String)`;
- `duplicate(String)`;
- `foreignGame(String)`;
- `fallbackOnPass(String)`.

## Check

`check(_ entry:, _ caps:, probes:) -> Round3RendererAuditTests.CheckResult`:

- The six Round 3 keys are read as in Round 3.
- `stencilBits` is the stencil probe's attachment size: 0 when the probe failed, unanswered when it was unavailable.
- `instancedDraw` and `depthTexture` are 1 or 0 from their probes.

## Probes

Each probe returns `.passed(bytes)`, `.failed(String)` or `.unavailable(String)`. A passed probe adds an
`XCTAttachment` and prints `PROBE <family-key> <runtime> 64x64 <part> sha256=<64 hex>`. The new parts and the
properties they check:

| Part | Properties |
|---|---|
| `stencil` | Inside the mask equals the draw colour; outside equals the clear colour; reported stencil size ≥ 8. |
| `instancing` | 4 quadrant centres equal the draw colour; the target centre equals the clear colour. |
| `depthTexture` | The sampled red byte at the centre is 64 ± 2. |

## Pin check option

`--probes-per-runtime N` (default 14) sets how many `PROBE` lines per runtime the `--audit` check expects. It refuses
N < 1 with exit 2. Without the option the tool's behaviour and messages are unchanged.
