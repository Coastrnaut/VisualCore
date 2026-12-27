# Contract: `MoireObservatoryCurriculum.json` (schema 1)

Path: `Packages/ExperiencesRound03/MoireObservatory/Core/Resources/MoireObservatoryCurriculum.json`, copied into
`MoireObservatoryCore`'s bundle (`resources: [.copy(...)]`). Written only by `MoireObservatoryProbeTests/
writeCurriculum` under `VC_WRITE_CURRICULUM=1` (`resource-write`); never edited by hand. Size 78,929 bytes
(`resource-write`).

## Form

The shared `CurriculumDocument` (`CurriculumDocument.swift:24`) encoded by its `encoded(using:)` (:62) with
`CanonicalJSON.encoder`: sorted keys, no whitespace, one trailing LF. Top-level keys: `digest`
(64 lowercase hex), `entries` (100), `id` ("moire-observatory"), `rejections` ({reason: count}, the generated
attempts' rejections over the whole compile), `schema` (1), `seed` ("00002882fa558351", 16 lowercase hex digits).

Entry keys (sorted): `attempt`, `authored`, `band`, `contrast` ({move {layer, dial, value}, reason}), `idea` and `note`
(absent when nil), `index`, `level` (the R03-G22-01 canonical level object, so its fingerprint survives the
round trip), `moveCount`, `moves` ([{layer, dial, value}]), `palette`, `repairs`, `slot`, `solutionCount`, `target`
(the hidden setting's line), `tier`, `variety` (JSON numbers), `work`, `world`.
`idea` is stored as text and read after the level checks, so an unknown tag is refused in the decoder's order.
No certificate and no geometry key are stored (the decoder recomputes the keys, as Phase Garden's `seenKeys(of:)`).

## Digest

`CurriculumText.catalogDigest(id: "moire-observatory", lines:)` over one line per entry in index order: "<fingerprint
of the stored level> <moveCount> <target line>". Model value
`ab7c58365f08c5a5e7cf9b1b94ab810ec2af23122f0ef899641db2e73a6fd26b`; pinned by the RECORD rule from two agreeing host
runs (`host-core`, `host-core-r2`; research D9). The variety is outside the digest; the byte-for-byte recompile covers
it.

## Loading

`MoireObservatoryCurriculum.load()`: `resourceBytes()`, which reads the bundled file through
`CurriculumText.resourceData(bundle: .module, name: "MoireObservatoryCurriculum")` (`CurriculumText.swift:111`) →
`decode` (data-model.md §Decoder, S1 … S13). Any failure is a typed `MoireObservatoryCurriculumError`;
the app never falls back to a partial or recompiled catalog.

## Change rule

A change of the compiler, the manifest, a variety name or a shared helper that alters the bytes fails
`MoireObservatoryRecompileTests`; the resource is then rewritten only through `resource-write` and the digest
re-pinned through the RECORD rule in the same gate.
