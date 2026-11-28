// ErosionPainterManifest — feature 522 (R02-G23-02) T-R02G2302-003 (FR-R02G2302-001; clarification Q2). The 100
// planned levels of Erosion Painter, copied from the project's own archived design: number, planned seed, band, moves
// budget, control emphasis and required concept. Modelled on `MyceliumArchitectManifest` (feature 512).

/// One planned level of the manifest.
public struct ErosionPainterManifestEntry: Sendable, Hashable, Codable {
    /// The level number, 1 … 100.
    public let number: Int
    /// The planned seed.
    public let plannedSeed: UInt64
    /// The difficulty band, 1 … 5.
    public let band: Int
    /// The moves budget, 8 … 19.
    public let budget: Int
    /// The control emphasis: raise terrain, lower terrain, place rain, dig spillway or simulate erosion.
    public let emphasis: String
    /// The required concept named by the entry.
    public let concept: String

    /// An entry of the given values.
    public init(number: Int, plannedSeed: UInt64, band: Int, budget: Int, emphasis: String, concept: String) {
        self.number = number
        self.plannedSeed = plannedSeed
        self.band = band
        self.budget = budget
        self.emphasis = emphasis
        self.concept = concept
    }
}

/// The 100 planned levels in manifest order.
public enum ErosionPainterManifest {
    /// Where the entries come from.
    public static let provenance: String =
        "docs/archive/planning/rounds/round2.md, section 6.23.18 "
        + "(python3 scripts/planning_index.py levels --experience R02-G23)"

    /// One entry (a short name keeps the table readable).
    private static func e(_ number: Int, _ seed: UInt64, _ band: Int, _ budget: Int, _ emphasis: String,
                          _ concept: String) -> ErosionPainterManifestEntry {
        ErosionPainterManifestEntry(number: number, plannedSeed: seed, band: band, budget: budget,
                                    emphasis: emphasis, concept: concept)
    }

    /// The entries, levels 1 … 100.
    public static let entries: [ErosionPainterManifestEntry] = [
        e(1, 0xba79d2bc238015be, 1, 9, "dig spillway", "terrain+sediment ledger"),
        e(2, 0x3aae7f37235c7f71, 1, 10, "simulate erosion", "positive water volumes"),
        e(3, 0x8da012358d1da57d, 1, 11, "raise terrain", "flow downhill constraint"),
        e(4, 0x032a67829a06bf9e, 1, 8, "lower terrain", "outlet graph reachability"),
        e(5, 0x76dd056148481e39, 1, 9, "place rain", "protected ridge preservation"),
        e(6, 0xd59e62a044badb68, 1, 10, "dig spillway", "terrain+sediment ledger"),
        e(7, 0xa9f354337000c0f1, 1, 11, "simulate erosion", "positive water volumes"),
        e(8, 0x7e826e296117817f, 1, 8, "raise terrain", "flow downhill constraint"),
        e(9, 0x18860caced60166e, 1, 9, "lower terrain", "outlet graph reachability"),
        e(10, 0xb13c415fbc348b0b, 1, 10, "place rain", "protected ridge preservation"),
        e(11, 0x4cfc3ccce666a7de, 1, 11, "dig spillway", "terrain+sediment ledger"),
        e(12, 0x8708a619012765ac, 1, 8, "simulate erosion", "positive water volumes"),
        e(13, 0xa7db577c4727b338, 1, 9, "raise terrain", "flow downhill constraint"),
        e(14, 0x1ddfd317602b0bf1, 1, 10, "lower terrain", "outlet graph reachability"),
        e(15, 0x6b6bb35ec187dc10, 1, 11, "place rain", "protected ridge preservation"),
        e(16, 0xee28e7582c080333, 1, 8, "dig spillway", "terrain+sediment ledger"),
        e(17, 0xcbcd48cf1379b2ad, 1, 9, "simulate erosion", "positive water volumes"),
        e(18, 0x1974f867841a09a2, 1, 10, "raise terrain", "flow downhill constraint"),
        e(19, 0x152ce8de6f76cd74, 1, 11, "lower terrain", "outlet graph reachability"),
        e(20, 0xf65dc745f5d1814c, 1, 8, "place rain", "protected ridge preservation"),
        e(21, 0xfb876b6f77383620, 2, 11, "dig spillway", "terrain+sediment ledger"),
        e(22, 0x7d9a695ee7ab226c, 2, 12, "simulate erosion", "positive water volumes"),
        e(23, 0x5ee082f602f2f01f, 2, 13, "raise terrain", "flow downhill constraint"),
        e(24, 0x35e5e630d2794e66, 2, 10, "lower terrain", "outlet graph reachability"),
        e(25, 0xf4136e720bddf1eb, 2, 11, "place rain", "protected ridge preservation"),
        e(26, 0xe54a972c1e3d7976, 2, 12, "dig spillway", "terrain+sediment ledger"),
        e(27, 0xa4916507d3380044, 2, 13, "simulate erosion", "positive water volumes"),
        e(28, 0x0abe9c11631168fe, 2, 10, "raise terrain", "flow downhill constraint"),
        e(29, 0x8a3127089953d713, 2, 11, "lower terrain", "outlet graph reachability"),
        e(30, 0xea8f8f88e53773f6, 2, 12, "place rain", "protected ridge preservation"),
        e(31, 0x048ab918c0098297, 2, 13, "dig spillway", "terrain+sediment ledger"),
        e(32, 0x500536f5d9a451d4, 2, 10, "simulate erosion", "positive water volumes"),
        e(33, 0xa1a350e637128b7f, 2, 11, "raise terrain", "flow downhill constraint"),
        e(34, 0x560d3fa78e5ff3f6, 2, 12, "lower terrain", "outlet graph reachability"),
        e(35, 0x6a724bd5c20128ce, 2, 13, "place rain", "protected ridge preservation"),
        e(36, 0xb27398c9cd1024bb, 2, 10, "dig spillway", "terrain+sediment ledger"),
        e(37, 0xdd68bcde7f5045fd, 2, 11, "simulate erosion", "positive water volumes"),
        e(38, 0xa68f3c8f673d69bd, 2, 12, "raise terrain", "flow downhill constraint"),
        e(39, 0xe138b6f4201722e2, 2, 13, "lower terrain", "outlet graph reachability"),
        e(40, 0x6c949e20d3abeb52, 2, 10, "place rain", "protected ridge preservation"),
        e(41, 0x91b8ddc9db02543c, 3, 13, "dig spillway", "terrain+sediment ledger"),
        e(42, 0xe2ffe3b84e05dedf, 3, 14, "simulate erosion", "positive water volumes"),
        e(43, 0x5149d295210b2b5b, 3, 15, "raise terrain", "flow downhill constraint"),
        e(44, 0x99e7ad869c1ccee9, 3, 12, "lower terrain", "outlet graph reachability"),
        e(45, 0x2d3a064564ffdc62, 3, 13, "place rain", "protected ridge preservation"),
        e(46, 0xa4cdfc38e5582af3, 3, 14, "dig spillway", "terrain+sediment ledger"),
        e(47, 0x6d517604c0060982, 3, 15, "simulate erosion", "positive water volumes"),
        e(48, 0x5e186949053d9993, 3, 12, "raise terrain", "flow downhill constraint"),
        e(49, 0x6a89e831adf9d2a7, 3, 13, "lower terrain", "outlet graph reachability"),
        e(50, 0xf9bc5cab29717f1b, 3, 14, "place rain", "protected ridge preservation"),
        e(51, 0xcc55bfe107c1bdff, 3, 15, "dig spillway", "terrain+sediment ledger"),
        e(52, 0x6e627e721896b636, 3, 12, "simulate erosion", "positive water volumes"),
        e(53, 0x915e200a9b6de579, 3, 13, "raise terrain", "flow downhill constraint"),
        e(54, 0x087e574e96de588a, 3, 14, "lower terrain", "outlet graph reachability"),
        e(55, 0x20f28e8ae7e1c538, 3, 15, "place rain", "protected ridge preservation"),
        e(56, 0xcc4a3562c4e3ef29, 3, 12, "dig spillway", "terrain+sediment ledger"),
        e(57, 0x038c0a0abf88d78a, 3, 13, "simulate erosion", "positive water volumes"),
        e(58, 0x3d356febfbeefb14, 3, 14, "raise terrain", "flow downhill constraint"),
        e(59, 0x0f8e6e73fb0faca2, 3, 15, "lower terrain", "outlet graph reachability"),
        e(60, 0x3f6c56abaeb01db4, 3, 12, "place rain", "protected ridge preservation"),
        e(61, 0x29f652a15488c5fb, 4, 15, "dig spillway", "terrain+sediment ledger"),
        e(62, 0x6a951f3ab0c83532, 4, 16, "simulate erosion", "positive water volumes"),
        e(63, 0x0647c95eaa4e67ec, 4, 17, "raise terrain", "flow downhill constraint"),
        e(64, 0x463ee5130085d19f, 4, 14, "lower terrain", "outlet graph reachability"),
        e(65, 0x8a58377dd12aee76, 4, 15, "place rain", "protected ridge preservation"),
        e(66, 0x933608df882635a9, 4, 16, "dig spillway", "terrain+sediment ledger"),
        e(67, 0xdef6a603457ed632, 4, 17, "simulate erosion", "positive water volumes"),
        e(68, 0x908dbfb435da0af8, 4, 14, "raise terrain", "flow downhill constraint"),
        e(69, 0x2c64663cddc561fc, 4, 15, "lower terrain", "outlet graph reachability"),
        e(70, 0xcb40cf3abc30cb5f, 4, 16, "place rain", "protected ridge preservation"),
        e(71, 0x7c51d47795afb8d6, 4, 17, "dig spillway", "terrain+sediment ledger"),
        e(72, 0x2ea10b5a31526ae1, 4, 14, "simulate erosion", "positive water volumes"),
        e(73, 0x38c449a4f58e0f8a, 4, 15, "raise terrain", "flow downhill constraint"),
        e(74, 0xd01f122d46505826, 4, 16, "lower terrain", "outlet graph reachability"),
        e(75, 0xfad247da732d3c0d, 4, 17, "place rain", "protected ridge preservation"),
        e(76, 0xc17a53c9ec18ab35, 4, 14, "dig spillway", "terrain+sediment ledger"),
        e(77, 0x7e0ec6b91a0853d8, 4, 15, "simulate erosion", "positive water volumes"),
        e(78, 0x9ba164f046d69a42, 4, 16, "raise terrain", "flow downhill constraint"),
        e(79, 0xf454c45cc7173240, 4, 17, "lower terrain", "outlet graph reachability"),
        e(80, 0xddfd784daa34fa5c, 4, 14, "place rain", "protected ridge preservation"),
        e(81, 0x0df4f8249bd8cd4b, 5, 17, "dig spillway", "terrain+sediment ledger"),
        e(82, 0xd3f2528143e1df8e, 5, 18, "simulate erosion", "positive water volumes"),
        e(83, 0x5687e9524abb8fdf, 5, 19, "raise terrain", "flow downhill constraint"),
        e(84, 0x1d0a46fdea17db0e, 5, 16, "lower terrain", "outlet graph reachability"),
        e(85, 0x4c833c557dcad6ed, 5, 17, "place rain", "protected ridge preservation"),
        e(86, 0x5d7f888ecf1cdab0, 5, 18, "dig spillway", "terrain+sediment ledger"),
        e(87, 0xd81d5829490fc700, 5, 19, "simulate erosion", "positive water volumes"),
        e(88, 0x8caf455826e1ad24, 5, 16, "raise terrain", "flow downhill constraint"),
        e(89, 0x063f453f3226327e, 5, 17, "lower terrain", "outlet graph reachability"),
        e(90, 0x7e7fd0de4402d8bb, 5, 18, "place rain", "protected ridge preservation"),
        e(91, 0x7ddcefd062be42cf, 5, 19, "dig spillway", "terrain+sediment ledger"),
        e(92, 0x3514383391622c94, 5, 16, "simulate erosion", "positive water volumes"),
        e(93, 0x1e8cf9055460adfe, 5, 17, "raise terrain", "flow downhill constraint"),
        e(94, 0xbc86946c3bc39335, 5, 18, "lower terrain", "outlet graph reachability"),
        e(95, 0x69554070f1e88e9f, 5, 19, "place rain", "protected ridge preservation"),
        e(96, 0x6823635d2660011a, 5, 16, "dig spillway", "terrain+sediment ledger"),
        e(97, 0xb22d93001b865ab9, 5, 17, "simulate erosion", "positive water volumes"),
        e(98, 0x6a307f283cd0b734, 5, 18, "raise terrain", "flow downhill constraint"),
        e(99, 0x4fb5b80db132f594, 5, 19, "lower terrain", "outlet graph reachability"),
        e(100, 0x13b66fd1d344ca54, 5, 16, "place rain", "protected ridge preservation"),
    ]
}
