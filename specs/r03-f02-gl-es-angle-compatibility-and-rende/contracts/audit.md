# Contract: R03-F02 audit (test-internal and tool)

## Requirement table decoder (in `Round3RendererAuditTests.swift`)

`RequirementTable.load(from url: URL, catalog: URL) throws -> RequirementTable`; throws `TableError` (`schema(Int)`,
`unknownFamily(String)`, `unknownFeature(String)`, `negativeMinimum(String)`, `duplicate(String)`,
`foreignGame(String)`) before any report is read.

## Check

`func check(_ entry: Entry, _ caps: RenderCapabilities, probes: ProbeResults) -> Result` with
`Result` = `.passed` | `.failed(minimum: Int, reported: Int)` | `.unanswered`. `textureSize` reads `maxTextureSize`,
`drawBuffers` reads `maxDrawBuffers`, `fragmentHighp` reads `fragmentHighp?.precisionBits`; `depthTarget`,
`additiveBlend` and `halfFloatTarget` are 1 when their probe passed, 0 when it failed, unanswered when unavailable.

## Probes

`depth`, `additive`, `halfFloat`, `twoDrawBuffers`; each returns `.passed(bytes)`, `.failed(String)` or
`.unavailable(String)`. A passed probe adds an `XCTAttachment` and prints
`PROBE <family> <runtime> 64x64 <probe> sha256=<64 hex>`.

## Pin check CLI

`python3 scripts/check_renderer_pins.py --pins <record>` → exit 0 and `PASS: renderer pins, 0 differences`; exit 1 and
  one `DIFF <item>: recorded <a>, found <b>` line per difference; exit 2 for an unreadable or malformed record. With
  `--audit <md>` it also checks that the audit document names the same pins as the record and holds the expected `PROBE`
  lines (14 per runtime, one per family and probe part), and fails naming the first difference.