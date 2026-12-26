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
| `idea`, `note` | String | authored entries only |
| `palette`, `variety` | String, object | the variety record (outside the digest) |
| `world`, `tier` | Int | index / 10 + 1 |

No certificate is stored: host tests recompute and re-check it.

## Digest

Line of an entry: `<level fingerprint> <moveCount> <target line>`; catalog digest
`CurriculumText.catalogDigest(id: "geode-locksmith", lines:)` = SHA-256 of the id and the lines, each followed by LF.
First line (measured in scratch): `163d10f7d166e0cd5df4cd098712221474d96d621a8960d10329d87be4bf6bb3 1 20/5/0`.
Expected digest: `e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4` (model; equal in the Swift
prototype).

## Decoder refusals, in order (spec §Stored catalog refusals)

Bytes that are not a catalog document give `.resource` before S1. Two tampers per step, 26 in all.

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
| S13 | a digest other than the entries' digest | `.digest` | one digit of the digest; two entries' slack changed |

S9 tampers keep `moveCount` in step with the edits, S11 and S12 tampers keep every earlier step satisfied, so each
tamper reaches the step it names. S3 … S5 run on the stored rows before any level is decoded. Between S11 and S12,
per entry and `.resource`: an unknown idea or edit kind, a stored contrast other than the recomputed first one, a
witness that `GeodeLocksmithReplay.verify` refuses; with S12, an `authored` flag, idea or note that does not match the
position. Not re-checked at load: the spec's list (uniqueness, ideas, order, world, tier, variety, attempts).

## Byte equality

1. `encoded()` of the decoded resource equals the resource bytes (`resourceIsCanonicalAndRoundTrips`).
2. Every entry recompiles to its stored bytes (`GeodeLocksmithRecompileTests`, seven ranges).
3. A second `writeCurriculum` run leaves the committed file unchanged (`resource-rewrite`, then `resource-diff`).

A changed palette or range name changes the bytes but not the digest: checks 2 and 3 catch it.
