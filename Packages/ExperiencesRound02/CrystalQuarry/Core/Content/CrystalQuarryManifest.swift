// CrystalQuarryManifest — feature 532 (R02-G24-02) T-R02G2402-002 (FR-R02G2402-001; clarification Q1). The 100
// planned levels of Crystal Quarry, copied from the project's own archived design: number, planned seed, band, moves
// budget, control emphasis and required concept. Modelled on `ErosionPainterManifest` (feature 522).

/// One planned level of the manifest.
public struct CrystalQuarryManifestEntry: Sendable, Hashable, Codable {
    /// The level number, 1 … 100.
    public let number: Int
    /// The planned seed.
    public let plannedSeed: UInt64
    /// The difficulty band, 1 … 5.
    public let band: Int
    /// The moves budget, 8 … 19.
    public let budget: Int
    /// The control emphasis: expose gem, commit path, select fracture seam, rotate cleavage or split chunk.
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
public enum CrystalQuarryManifest {
    /// Where the entries come from.
    public static let provenance: String =
        "docs/archive/planning/rounds/round2.md, section 6.24.18 "
        + "(python3 scripts/planning_index.py levels --experience R02-G24)"

    /// One entry (a short name keeps the table readable).
    private static func e(_ number: Int, _ seed: UInt64, _ band: Int, _ budget: Int, _ emphasis: String,
                          _ concept: String) -> CrystalQuarryManifestEntry {
        CrystalQuarryManifestEntry(number: number, plannedSeed: seed, band: band, budget: budget,
                                   emphasis: emphasis, concept: concept)
    }

    /// The entries, levels 1 … 100.
    public static let entries: [CrystalQuarryManifestEntry] = [
        e(1, 0xc1aac3e84cdbabba, 1, 9, "expose gem", "Voronoi chunk adjacency"),
        e(2, 0x14e36bb5a5f7f839, 1, 10, "commit path", "valid cut-set"),
        e(3, 0xc0403a5e71d704d5, 1, 11, "select fracture seam", "gem survival"),
        e(4, 0x7dd8cc26f8beedb3, 1, 8, "rotate cleavage", "exposed seam connectivity"),
        e(5, 0x418fc288e87a9a69, 1, 9, "split chunk", "fracture action budget"),
        e(6, 0x9f58bc0fffe7fb90, 1, 10, "expose gem", "Voronoi chunk adjacency"),
        e(7, 0xd3c4f96cde23f3d1, 1, 11, "commit path", "valid cut-set"),
        e(8, 0x8025c4fdedd70f28, 1, 8, "select fracture seam", "gem survival"),
        e(9, 0xd22ae69b77feee97, 1, 9, "rotate cleavage", "exposed seam connectivity"),
        e(10, 0xf73f1aac31518830, 1, 10, "split chunk", "fracture action budget"),
        e(11, 0x0d5183fdf3f767c0, 1, 11, "expose gem", "Voronoi chunk adjacency"),
        e(12, 0x88c4e6c5a0b81684, 1, 8, "commit path", "valid cut-set"),
        e(13, 0xb151f56a8af8ca85, 1, 9, "select fracture seam", "gem survival"),
        e(14, 0x8cd33ebec3935dcc, 1, 10, "rotate cleavage", "exposed seam connectivity"),
        e(15, 0xa88a8bc641e3130e, 1, 11, "split chunk", "fracture action budget"),
        e(16, 0x55baa1cb2fcf6bab, 1, 8, "expose gem", "Voronoi chunk adjacency"),
        e(17, 0x996179a4b0de7879, 1, 9, "commit path", "valid cut-set"),
        e(18, 0x0e925db005e7961c, 1, 10, "select fracture seam", "gem survival"),
        e(19, 0x6bed6dc8a63377d6, 1, 11, "rotate cleavage", "exposed seam connectivity"),
        e(20, 0xa02541acc5fe6593, 1, 8, "split chunk", "fracture action budget"),
        e(21, 0x821e7423ce0d5442, 2, 11, "expose gem", "Voronoi chunk adjacency"),
        e(22, 0x6211946cd79caf8d, 2, 12, "commit path", "valid cut-set"),
        e(23, 0xac510ee2cc600026, 2, 13, "select fracture seam", "gem survival"),
        e(24, 0xd3f8ca515146a0c5, 2, 10, "rotate cleavage", "exposed seam connectivity"),
        e(25, 0xd2161aef8da383e0, 2, 11, "split chunk", "fracture action budget"),
        e(26, 0x63c335bad683a334, 2, 12, "expose gem", "Voronoi chunk adjacency"),
        e(27, 0xe8960f3abad92706, 2, 13, "commit path", "valid cut-set"),
        e(28, 0xf70dd4f5609799ba, 2, 10, "select fracture seam", "gem survival"),
        e(29, 0x4903f2697091c9c1, 2, 11, "rotate cleavage", "exposed seam connectivity"),
        e(30, 0x7b863a128c91fe60, 2, 12, "split chunk", "fracture action budget"),
        e(31, 0x4b1c7e7f816488ac, 2, 13, "expose gem", "Voronoi chunk adjacency"),
        e(32, 0x1a48874b66c0bde2, 2, 10, "commit path", "valid cut-set"),
        e(33, 0x80bf81088bedb8c2, 2, 11, "select fracture seam", "gem survival"),
        e(34, 0x677580644dff0879, 2, 12, "rotate cleavage", "exposed seam connectivity"),
        e(35, 0x9fbd01f7f066d30c, 2, 13, "split chunk", "fracture action budget"),
        e(36, 0xfdd4f3d0da58c3f8, 2, 10, "expose gem", "Voronoi chunk adjacency"),
        e(37, 0x81970c9001114a86, 2, 11, "commit path", "valid cut-set"),
        e(38, 0xd60d683c2c595e88, 2, 12, "select fracture seam", "gem survival"),
        e(39, 0x5a9825a32853da2c, 2, 13, "rotate cleavage", "exposed seam connectivity"),
        e(40, 0x13db1b0fe0cbfbcd, 2, 10, "split chunk", "fracture action budget"),
        e(41, 0x2aae68c0fb422816, 3, 13, "expose gem", "Voronoi chunk adjacency"),
        e(42, 0xcc3d520f9132bc19, 3, 14, "commit path", "valid cut-set"),
        e(43, 0x5b09d5eb2ac72399, 3, 15, "select fracture seam", "gem survival"),
        e(44, 0x105a118fc39a9558, 3, 12, "rotate cleavage", "exposed seam connectivity"),
        e(45, 0x474c88563e3854a9, 3, 13, "split chunk", "fracture action budget"),
        e(46, 0x9850c8b43b8c4c21, 3, 14, "expose gem", "Voronoi chunk adjacency"),
        e(47, 0xe7ef103ec95a7368, 3, 15, "commit path", "valid cut-set"),
        e(48, 0x7c018238dee1d533, 3, 12, "select fracture seam", "gem survival"),
        e(49, 0x8635b54937f8d9cc, 3, 13, "rotate cleavage", "exposed seam connectivity"),
        e(50, 0x8de2c756d2265384, 3, 14, "split chunk", "fracture action budget"),
        e(51, 0xed2c361ce1d4e030, 3, 15, "expose gem", "Voronoi chunk adjacency"),
        e(52, 0x460a04fd720fc122, 3, 12, "commit path", "valid cut-set"),
        e(53, 0xbb415068fe44456d, 3, 13, "select fracture seam", "gem survival"),
        e(54, 0x57c4db85e76b621d, 3, 14, "rotate cleavage", "exposed seam connectivity"),
        e(55, 0xe4552bc87c30a089, 3, 15, "split chunk", "fracture action budget"),
        e(56, 0x1593912784712ead, 3, 12, "expose gem", "Voronoi chunk adjacency"),
        e(57, 0x41f730ae74f5470f, 3, 13, "commit path", "valid cut-set"),
        e(58, 0x2254dbf2e2733c56, 3, 14, "select fracture seam", "gem survival"),
        e(59, 0x38084c8425d12d93, 3, 15, "rotate cleavage", "exposed seam connectivity"),
        e(60, 0xdb7f9ec073018a8b, 3, 12, "split chunk", "fracture action budget"),
        e(61, 0x6104518fde127fc0, 4, 15, "expose gem", "Voronoi chunk adjacency"),
        e(62, 0x71eadc7d0e4d4d08, 4, 16, "commit path", "valid cut-set"),
        e(63, 0x1060a21ed7d3e63d, 4, 17, "select fracture seam", "gem survival"),
        e(64, 0x75b7eb6114380729, 4, 14, "rotate cleavage", "exposed seam connectivity"),
        e(65, 0x6a05fa72c14f49c3, 4, 15, "split chunk", "fracture action budget"),
        e(66, 0xfba6809034a394be, 4, 16, "expose gem", "Voronoi chunk adjacency"),
        e(67, 0x515c3fc63eccd052, 4, 17, "commit path", "valid cut-set"),
        e(68, 0x4d927c5de422cb76, 4, 14, "select fracture seam", "gem survival"),
        e(69, 0x4e9ba7e494a1768c, 4, 15, "rotate cleavage", "exposed seam connectivity"),
        e(70, 0x4b6854d79aae2de7, 4, 16, "split chunk", "fracture action budget"),
        e(71, 0x8bb169a9b76d35b5, 4, 17, "expose gem", "Voronoi chunk adjacency"),
        e(72, 0xe0a9467e622af0c9, 4, 14, "commit path", "valid cut-set"),
        e(73, 0x1da45dd677860ea0, 4, 15, "select fracture seam", "gem survival"),
        e(74, 0xc99eed8af1626d22, 4, 16, "rotate cleavage", "exposed seam connectivity"),
        e(75, 0xfc65699fa100aaae, 4, 17, "split chunk", "fracture action budget"),
        e(76, 0xb9e3ac47686c2951, 4, 14, "expose gem", "Voronoi chunk adjacency"),
        e(77, 0xab2e6d95ca6c96c7, 4, 15, "commit path", "valid cut-set"),
        e(78, 0xc97f1ed5299a65b4, 4, 16, "select fracture seam", "gem survival"),
        e(79, 0xd9bc5db4283e63b7, 4, 17, "rotate cleavage", "exposed seam connectivity"),
        e(80, 0xcbf073d326500355, 4, 14, "split chunk", "fracture action budget"),
        e(81, 0x5454378d2da0de99, 5, 17, "expose gem", "Voronoi chunk adjacency"),
        e(82, 0xab07160b9a44b088, 5, 18, "commit path", "valid cut-set"),
        e(83, 0x16655e7f43a419b4, 5, 19, "select fracture seam", "gem survival"),
        e(84, 0xac8edaa57876279f, 5, 16, "rotate cleavage", "exposed seam connectivity"),
        e(85, 0x501fb1a02ee8eb3b, 5, 17, "split chunk", "fracture action budget"),
        e(86, 0x46cad3f0164bf064, 5, 18, "expose gem", "Voronoi chunk adjacency"),
        e(87, 0x2a085c79abf8d194, 5, 19, "commit path", "valid cut-set"),
        e(88, 0x350ff0f4fe591861, 5, 16, "select fracture seam", "gem survival"),
        e(89, 0xfc96df18b4950e32, 5, 17, "rotate cleavage", "exposed seam connectivity"),
        e(90, 0xfe56d70ddf3c8651, 5, 18, "split chunk", "fracture action budget"),
        e(91, 0xcc99dd7e019c7b23, 5, 19, "expose gem", "Voronoi chunk adjacency"),
        e(92, 0x57c20ecf45e146ff, 5, 16, "commit path", "valid cut-set"),
        e(93, 0x677100614d67e2f4, 5, 17, "select fracture seam", "gem survival"),
        e(94, 0x4f9be94399d00a72, 5, 18, "rotate cleavage", "exposed seam connectivity"),
        e(95, 0x1708f00747b905e8, 5, 19, "split chunk", "fracture action budget"),
        e(96, 0x79670e5150e551bc, 5, 16, "expose gem", "Voronoi chunk adjacency"),
        e(97, 0x17ca5a4b7d58a6f7, 5, 17, "commit path", "valid cut-set"),
        e(98, 0xd7b40ecff4a5563e, 5, 18, "select fracture seam", "gem survival"),
        e(99, 0x594a23ada1c76e70, 5, 19, "rotate cleavage", "exposed seam connectivity"),
        e(100, 0x9333f0c5a7576dbd, 5, 16, "split chunk", "fracture action budget"),
    ]
}
