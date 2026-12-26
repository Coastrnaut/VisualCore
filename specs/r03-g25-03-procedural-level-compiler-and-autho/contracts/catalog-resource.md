# Contract: the stored catalog (R03-G25-03)

Resource `GeodeLocksmithCurriculum.json` (proposed), schema 1, in
`Packages/ExperiencesRound03/GeodeLocksmith/Core/Resources/`, written only by the `writeCurriculum` tool run and read
only by `GeodeLocksmithCurriculum.load()`.

## Package line (lead)

`GeodeLocksmithCore` (Package.swift:115-118) has no resources today. It gains, as `PhaseGardenCore` did:

```swift
                path: "GeodeLocksmith/Core",
                resources: [.copy("Resources/GeodeLocksmithCurriculum.json")]),
```

`Bundle.module` exists only for a target with resources, so a `{}` file and this line are in the working tree before
the first build; the line is committed with the curriculum. No XcodeGen change (`project.yml` names no Geode Locksmith
product).

## Document

`CurriculumDocument<StoredEntry>` encoded with `CanonicalJSON.encoder` (sorted keys, no whitespace, one trailing LF):

| Key | Value |
|---|---|
| `schema` | 1 |
| `id` | "geode-locksmith" |
| `seed` | "00008d2ea7afd36b" (`CurriculumText.seedHex`) |
| `digest` | the catalog digest, 64 lowercase hex characters |
| `entries` | 100 entries in index order |
| `rejections` | counts of the generated attempts; model: ambiguous 55, noStart 1, untaught 18 |

Entry keys (all required except `idea` and `note`, present exactly on the authored entries):

| Key | Type | Meaning |
|---|---|---|
| `index` | Int | 0 … 99 |
| `band` | Int | index / 20 |
| `slot` | Int | generation position: 0 or 1 authored, 2 … 19 generated (a permutation inside the band) |
| `attempt` | Int | accepted attempt, or the recipe's search index |
| `authored` | Bool | index mod 20 < 2 |
| `level` | object | the canonical level object of R03-G25-01 (`StoredJSONValue`) |
| `target` | String | `GeodeLocksmithState.line`, for example "20/5/0" |
| `moves` | array | {`kind`: "ring", "cut" or "shift"; `ring`: index, −1 for the cut; `step`: 1 or −1} |
| `moveCount`, `solutionCount`, `work`, `repairs` | Int | witness facts; `solutionCount` 1 |
| `contrast` | object | {`move`, `reason`: canonical judgement text} |
| `idea`, `note` | String | authored entries only; the idea by its raw value |
| `palette`, `variety` | String, object | the variety record (outside the digest) |
| `world`, `tier` | Int | index / 10 + 1 |

No certificate is stored: host tests recompute and re-check it. Size at analyze: 78,021 bytes.

## Digest

Line of an entry: `<level fingerprint> <moveCount> <target line>`; catalog digest
`CurriculumText.catalogDigest(id: "geode-locksmith", lines:)` = SHA-256 of the id and the lines, each followed by LF.
First line (measured in scratch): `163d10f7d166e0cd5df4cd098712221474d96d621a8960d10329d87be4bf6bb3 1 20/5/0`.
Expected digest: `e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4` (model; equal in the Swift
prototype).

## Decoder refusals, in order (spec §Stored catalog refusals)

The shared `CurriculumDocument` reads the schema alone first (unreadable: `.resource`), then S1, then the whole document
and its seed text (a missing or mistyped field, or a seed that is not 16 lowercase hex digits: `.resource`), then the
game's steps. Two tampers per step, 26, and the 8 of the second table: 34 in all.

| Step | Refusal | Error | Tampers |
|---|---|---|---|
| S1 | schema other than 1 | `.schema(found)` | 0; 2 |
| S2 | catalog id other than "geode-locksmith" | `.resource` | "geode"; "phase-garden" |
| S3 | entry count other than 100 | `.resource` | last entry removed; first entry repeated |
| S4 | a band with other than 20 entries, or a band not index / 20 | `.resource` | entry 19 in band 1; bands of 19 and 20 swapped |
| S5 | an index other than its position, or an id not `gl-` + three digits in order | `.resource` | two ids swapped; an index off by one |
| S6 | a level that does not decode, `startSolved` included | `.resource` | an unsorted crystal list; the start set to the target state |
| S7 | a flagged level | `.resource` | the flag set on entry 0; on entry 99 |
| S8 | a target that is no board of the level or does not open it | `.resource` | a turn of 6; another board that does not open |
| S9 | a witness whose replay does not reach the target | `.resource` | an edit removed; a step reversed |
| S10 | a move count other than the witness's edits | `.resource` | + 1; − 1 |
| S11 | a budget below the moves | `.resource` | budget moves − 1 on entry 5 and on entry 80 |
| S12 | a repeated key or fingerprint | `.resource` | a copy of entry 40's geode at another start in place of entry 41; a turned copy of gl-041 in place of gl-042 |
| S13 | a digest other than the entries' digest | `.digest` | one digit of the digest; the stored budgets of entries 2 and 3 changed (the digest line holds the level fingerprint, so no earlier step sees it) |

S9 tampers keep `moveCount` in step with the edits, S11 and S12 tampers keep every earlier step satisfied, so each
tamper reaches the step it names. Every tamper except 25 … 27 carries a digest recomputed from its edited rows; without
that S13 would refuse it for the wrong reason. The two S12 tampers replace the whole entry 41: the level is
solved again, and the entry takes its own target, moves, budget and contrast from that solve. The other start is the
start of gl-041 with the cut shifted by one step. S3 … S5 run on the stored rows before any level is decoded.

Further refusals, all `.resource`, one tamper each:

| Refusal | When | Tamper |
|---|---|---|
| bytes that are no catalog document | before S1 | the `{}` bootstrap file |
| a seed text that is not canonical | after S1 | the seed in upper case |
| an edit row that is no edit (an unknown `kind`, or a cut or shift with `ring` other than −1) | S9 | `kind` "tilt" |
| an unknown idea | after S11 | "sparkle" on entry 0 |
| a contrast other than the recomputed first one | after S11 | another reason text |
| a witness that `GeodeLocksmithReplay.verify` refuses | after S11 | an edit and its inverse added on entry 80, `moveCount` 8 (budget 8): it reaches the target, but is no shortest witness |
| an `authored` flag other than index mod 20 < 2 | with S12 | flipped on entry 2 |
| an idea or a note absent on an authored entry or present on a generated one | with S12 | the note of entry 0 removed |

The target text (S8) is read strictly: R digits 0 … 5, "/", one digit, "/", the offset; the state read must print the
stored text again (`line`), so "+1" or "-0" is refused.

Numbering: 1 … 26 are the first table row by row, 27 … 34 the second table row by row.

## Tamper tree

`StoredJSONValue` holds null, booleans, integers, texts, lists and objects, and throws on a number with a fraction, so
it cannot decode the whole document: `variety` holds fractions. The tests use a small tree of their own in which a
number is an integer or a Double (Phase Garden's tests keep the variety field apart for the same reason). The untouched
tree, encoded again, must decode; that control runs beside the 34.

Not re-checked at load: the spec's list. Which idea and which note an authored entry carries is not re-checked; only
their presence is.

## Load time

No solve runs at load: the contrast is a scan of at most 10 edits, `GeodeLocksmithReplay.verify` replays the stored
edits, and the key is 12 images. `load()` over all 100 entries takes at most 1.0 s on the host in a debug build
(`load-measure`, printed, never asserted; 0.17 s of CPU at analyze, so the rest of this section is not expected to
run).

Above 1.0 s, `verify` and S12 move, and nothing else. Both are one internal call, `isProven(_:)`, which `decode` makes
last before S13. The move deletes that call from `decode`, and a host test, `everyStoredEntryIsProven`, makes it over
the stored entries. Three tampers then pass `decode` and must be refused by the test's call instead: 23 and 24
(repeated keys) and 32 (the detour); this was run at analyze, and they are exactly these three. The contrast scan and
tamper 31 stay in `decode`.

## Byte equality

1. `encoded()` of the decoded resource equals the resource bytes (`resourceIsCanonicalAndRoundTrips`).
2. Every entry recompiles to its stored bytes (`GeodeLocksmithRecompileTests`, seven ranges).
3. A second `writeCurriculum` run leaves the committed file unchanged (`resource-rewrite`, then `resource-diff`).

A changed palette or range name changes the bytes but not the digest: checks 2 and 3 catch it.
