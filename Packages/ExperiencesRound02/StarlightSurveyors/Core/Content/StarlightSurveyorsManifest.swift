// StarlightSurveyorsManifest — feature 542 (R02-G25-02) T-R02G2502-002 (FR-R02G2502-001, 009; clarification Q1). The
// 100 planned levels of Starlight Surveyors, copied from the project's own archived design: number, planned seed, band,
// moves budget, control emphasis, required concept and keep-out phrase, and the path of each level's witness file.
// Modelled on `CrystalQuarryManifest` (feature 532).

/// One planned level of the manifest.
public struct StarlightSurveyorsManifestEntry: Sendable, Hashable, Codable {
    /// The level number, 1 … 100.
    public let number: Int
    /// The planned seed.
    public let plannedSeed: UInt64
    /// The difficulty band, 1 … 5.
    public let band: Int
    /// The moves budget, 8 … 19.
    public let budget: Int
    /// The control emphasis: inspect parallax, commit alignment, rotate observatory, align aperture or move sightline.
    public let emphasis: String
    /// The required concept named by the entry.
    public let concept: String
    /// The keep-out phrase the entry keeps outside the admissible zone.
    public let keepOut: String

    /// An entry of the given values.
    public init(number: Int, plannedSeed: UInt64, band: Int, budget: Int, emphasis: String, concept: String,
                keepOut: String) {
        self.number = number
        self.plannedSeed = plannedSeed
        self.band = band
        self.budget = budget
        self.emphasis = emphasis
        self.concept = concept
        self.keepOut = keepOut
    }

    /// The repository path of the level's witness file, "docs/games/starlight-surveyors/levels/NNN.witness.json".
    public var witnessPath: String {
        var digits: String = String(number)
        while digits.count < 3 { digits = "0" + digits }
        return "docs/games/starlight-surveyors/levels/" + digits + ".witness.json"
    }
}

/// The 100 planned levels in manifest order.
public enum StarlightSurveyorsManifest {
    /// Where the entries come from.
    public static let provenance: String =
        "docs/archive/planning/rounds/round2.md, section 6.25.18 "
        + "(python3 scripts/planning_index.py levels --experience R02-G25)"

    /// One entry (a short name keeps the table readable).
    private static func e(_ number: Int, _ seed: UInt64, _ band: Int, _ budget: Int, _ emphasis: String,
                          _ concept: String, _ keepOut: String) -> StarlightSurveyorsManifestEntry {
        StarlightSurveyorsManifestEntry(number: number, plannedSeed: seed, band: band, budget: budget,
                                        emphasis: emphasis, concept: concept, keepOut: keepOut)
    }

    /// The entries, levels 1 … 100.
    public static let entries: [StarlightSurveyorsManifestEntry] = [
        e(1, 0xf20c313f44ff4e65, 1, 9, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(2, 0xbc0d5c13181c20e2, 1, 10, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(3, 0xcce64e93dd80f08e, 1, 11, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(4, 0xe408a0bd350e4bc3, 1, 8, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(5, 0x941b8b282712baaa, 1, 9, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(6, 0xf18863f28f3f7158, 1, 10, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(7, 0x58c40d0895344a06, 1, 11, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(8, 0x9f0d3f5bd7ec4a10, 1, 8, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(9, 0x8d1f27ffe0dcc73b, 1, 9, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(10, 0x9369dd694a3c42df, 1, 10, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(11, 0xef3e0b602495540d, 1, 11, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(12, 0x22660934c4a144e7, 1, 8, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(13, 0xd0d56c8dc114d44a, 1, 9, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(14, 0xb550228325ab8e5c, 1, 10, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(15, 0x3f56fd566c681ded, 1, 11, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(16, 0x028178ccefe83ecc, 1, 8, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(17, 0x5682cd08aa96f093, 1, 9, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(18, 0xcade8c06545a45bb, 1, 10, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(19, 0xb8385fe97a01ed3c, 1, 11, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(20, 0x78268b9a1cd704c6, 1, 8, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(21, 0x2da5324049f3b248, 2, 11, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(22, 0xca93f801fd5b244c, 2, 12, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(23, 0xa8c7e9bbcab8732a, 2, 13, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(24, 0xfec70e5c43bf6602, 2, 10, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(25, 0x97a3cc36e3df79c7, 2, 11, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(26, 0x85421df8fb2e8668, 2, 12, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(27, 0xfb2844a554279aa2, 2, 13, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(28, 0x2f16a14e963f2c53, 2, 10, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(29, 0xd348410954c7ad96, 2, 11, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(30, 0xb049d501f9f175b7, 2, 12, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(31, 0xc5ee5c43f29c62c4, 2, 13, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(32, 0xa73ac2a8a1a4cca3, 2, 10, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(33, 0xc5933dbd625db834, 2, 11, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(34, 0x14b2b2cf597f7c65, 2, 12, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(35, 0x2b343399ba164e1e, 2, 13, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(36, 0x473b736bd5bedc80, 2, 10, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(37, 0x0b863da6c5dbda45, 2, 11, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(38, 0x906c219fbaa62b1f, 2, 12, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(39, 0x2ced306633723615, 2, 13, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(40, 0xee9d1a6dfe873b99, 2, 10, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(41, 0x0cf395e12f9a9c07, 3, 13, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(42, 0x47901508a6f44785, 3, 14, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(43, 0x2837d86e7158d5c2, 3, 15, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(44, 0x917ac2efb6648586, 3, 12, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(45, 0x44df8bfa2d39b5a4, 3, 13, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(46, 0x9b58fe656a3f180f, 3, 14, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(47, 0xd9c77047d8667a3f, 3, 15, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(48, 0xa162a8840acb7c70, 3, 12, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(49, 0x2d0e6dfed6a3b5fc, 3, 13, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(50, 0x6dd770f5b1a7d246, 3, 14, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(51, 0xe60b32185f721f64, 3, 15, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(52, 0x53ab9bd0821fef8c, 3, 12, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(53, 0xd0d4d562045cfece, 3, 13, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(54, 0x6e99215ddd5c9b89, 3, 14, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(55, 0xb73ae204f7491638, 3, 15, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(56, 0xb006825f82f36231, 3, 12, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(57, 0xc2e1f60b6a6be701, 3, 13, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(58, 0xf18331194ba94b89, 3, 14, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(59, 0x01da573dbae59910, 3, 15, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(60, 0xfae11a371308dba6, 3, 12, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(61, 0x13a22e502160750c, 4, 15, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(62, 0x56dfc7d2cd184053, 4, 16, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(63, 0xee523a05a8be6274, 4, 17, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(64, 0x4cd562e849ea46c1, 4, 14, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(65, 0x442d7ee2e9335e4e, 4, 15, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(66, 0x120a1f855419b6fb, 4, 16, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(67, 0x26f5463820bce591, 4, 17, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(68, 0x728ea9c4379f5276, 4, 14, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(69, 0x6aa8c58f7fb417d5, 4, 15, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(70, 0x1172f3d981f4e542, 4, 16, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(71, 0x2e5df634a1a9f29f, 4, 17, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(72, 0xb2d1d22628d5e1ac, 4, 14, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(73, 0xffb4c6f8c094d742, 4, 15, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(74, 0x5efaaa170f72a65e, 4, 16, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(75, 0x9a7b567c20c2ad4f, 4, 17, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(76, 0xdf873058756172c6, 4, 14, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(77, 0x1d5265bcba78e47e, 4, 15, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(78, 0x596b7d7b64780b49, 4, 16, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(79, 0xa01e249053369a52, 4, 17, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(80, 0x77099aa1ab629c4d, 4, 14, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(81, 0xcb5af88741458f6f, 5, 17, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(82, 0x49cfaa187d380257, 5, 18, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(83, 0x1791314cd3248b7d, 5, 19, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(84, 0x45c84f44526dad55, 5, 16, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(85, 0x6d7dfca0673840bb, 5, 17, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(86, 0xbcfee1b37c03418e, 5, 18, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(87, 0x1981dd636ded12b4, 5, 19, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(88, 0x30082515b19d4bd4, 5, 16, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(89, 0xa9131a62cd563239, 5, 17, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(90, 0xf30549a96dc8e54a, 5, 18, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(91, 0xb9525a031d13e4b7, 5, 19, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(92, 0x8c153588ab8e2238, 5, 16, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(93, 0xc1e0604fe5758dd9, 5, 17, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(94, 0x0eae934bf961280d, 5, 18, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(95, 0x5b1c6f75dabac8e7, 5, 19, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
        e(96, 0x6294ac0a25f0e4f1, 5, 16, "inspect parallax",
          "pinhole projection residual", "bright rays obscure aperture"),
        e(97, 0x0159caf7ab863eb2, 5, 17, "commit alignment",
          "three-axis rotation bounds", "gimbal lock from Euler controls"),
        e(98, 0x49bf0a026e0ee015, 5, 18, "rotate observatory",
          "aperture intersection", "negative depth projection"),
        e(99, 0x448c82ef815e84e4, 5, 19, "align aperture",
          "near-plane positive depth", "unreachable target ray"),
        e(100, 0x446f73a9c9a3201f, 5, 16, "move sightline",
          "target ray uniqueness", "viewpoint affects win"),
    ]
}
