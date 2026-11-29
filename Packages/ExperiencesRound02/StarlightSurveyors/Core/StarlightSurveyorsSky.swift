// StarlightSurveyorsSky — feature 541 (R02-G25-01) T-R02G2501-002 (FR-R02G2501-002 … 005, 013, 014; clarifications
// Q1 … Q3; research R2 … R9, R17). The exact sky of Starlight Surveyors: the gimbal axes and the pose, the literal sine
// table, the camera basis, the camera coordinates of a star, the pinhole projection, the viewport and lens tests, the
// commit judge and the alignment report. Every value is a whole number or an exact reduced fraction; no floating point
// and no platform trigonometry decides anything.
//
// Axes: 0 x (inner), 1 y (middle), 2 z (outer). Pose: x 0 … 71, y −17 … 17, z 0 … 71, zoom q ∈ {4, 5, 6, 8, 10, 12, 16}
// (quarters, factor q/4); turning x or z wraps modulo 72; y never wraps. A step of +1 turns +5° counter-clockwise
// looking from the positive axis toward the origin.
//
// The law of one projection (data-model.md): t = the 19 literals of research R3; sin a = t[a] (a ≤ 18), t[36 − a]
// (≤ 36), −t[a − 36] (≤ 54), −t[72 − a] (else), for a mod 72; cos a = sin(a + 18). Rx, Ry, Rz on the table;
// P = Rz·Ry·Rx exactly at scale S³; R = round(P, S²). Camera: c_j = round(Σᵢ Rᵢⱼ·wᵢ, S); d = c_z.
// round(n, D) = sign(n)·⌊(|n| + D/2)/D⌋. Projected ⟺ d > near; then u = q·c_x/(4d), v = q·c_y/(4d); inside the viewport
// ⟺ q·|c_x| ≤ 4d ∧ q·|c_y| ≤ 4d. Lens (Lx, Ly, r): N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)²; inside ⟺ N ≤ (d·r)²;
// residual N/(256·d)²; error max(0, N − (d·r)²)/(256·d)². Every boundary counts as inside. Reduced fractions are
// ordered by cross multiplication (in 128 bits, so no product overflows).
//
// The law of one commit (data-model.md): locked checkpoints in lock order (checkpoint k at the k-th locked pose); on
// each, its pairs in level order: not projected → `depth`; q·|c_x| > 4d → `edge` (right when c_x > 0, else left) with
// the overshoot (q·|c_x| − 4d)/(4d); else q·|c_y| > 4d → `edge` (top or bottom) with (q·|c_y| − 4d)/(4d); N > (d·r)² →
// `aperture` against r²/256². Then glare: for each bright star b ascending, for each pair (s, l) of checkpoint k in
// order, b projected and inside lens l → `glare`. After the locked checkpoints, fewer locks than checkpoints →
// `unfinished(locks.count, locks.count, checkpoints.count)`; otherwise won. Plain stars are never judged. The report is
// exact; computed after every action; the preview never decides the failure or the outcome. It holds ordered arrays
// only, so its iteration order is fixed on every device.

/// A gimbal axis: 0 x (inner), 1 y (middle), 2 z (outer); ordered by number.
public enum StarlightSurveyorsAxis: Int, Sendable, Codable, CaseIterable, Comparable {
    case x, y, z

    /// The gimbal in words, "gimbal x".
    public var words: String {
        switch self {
        case .x: "gimbal x"
        case .y: "gimbal y"
        case .z: "gimbal z"
        }
    }

    /// Orders axes by number.
    public static func < (a: StarlightSurveyorsAxis, b: StarlightSurveyorsAxis) -> Bool {
        a.rawValue < b.rawValue
    }
}

/// The direction of a turn or a zoom: −1 (down) or +1 (up).
public enum StarlightSurveyorsStep: Int, Sendable, Codable, CaseIterable {
    case down = -1
    case up = 1
}

/// A pose of the observatory: three gimbal angles in whole 5° steps and the zoom in quarters.
public struct StarlightSurveyorsPose: Sendable, Hashable, Codable {
    /// The steps of one full turn, 72 (5° each).
    public static let stepsPerTurn: Int = 72
    /// The range of the x and z angles, 0 … 71 (they wrap).
    public static let angles: ClosedRange<Int> = 0...71
    /// The range of the y angle, −17 … 17 (strictly inside ±90°; it never wraps).
    public static let tilts: ClosedRange<Int> = -17...17

    /// The inner gimbal's angle in steps, 0 … 71.
    public let x: Int
    /// The middle gimbal's angle in steps, −17 … 17.
    public let y: Int
    /// The outer gimbal's angle in steps, 0 … 71.
    public let z: Int
    /// The zoom in quarters q (factor q/4).
    public let zoom: Int

    /// The pose of the given angles and zoom, as given (the level and the play keep them in range).
    public init(x: Int, y: Int, z: Int, zoom: Int) {
        self.x = x
        self.y = y
        self.z = z
        self.zoom = zoom
    }

    /// The angle of `axis` in steps.
    public func angle(_ axis: StarlightSurveyorsAxis) -> Int {
        switch axis {
        case .x: x
        case .y: y
        case .z: z
        }
    }

    /// The pose in words, "x 30°, y −15°, z 0°, zoom 2.5×".
    public var words: String {
        "x \(Self.degrees(x)), y \(Self.degrees(y)), z \(Self.degrees(z)), zoom \(Self.zoomWords(zoom))"
    }

    /// The pose with `axis` turned one step by `step`: x and z wrap modulo 72; nil when y would leave −17 … 17.
    func turned(_ axis: StarlightSurveyorsAxis, _ step: StarlightSurveyorsStep) -> StarlightSurveyorsPose? {
        let turn: Int = Self.stepsPerTurn
        switch axis {
        case .x:
            return StarlightSurveyorsPose(x: ((x + step.rawValue) % turn + turn) % turn, y: y, z: z, zoom: zoom)
        case .y:
            let next: Int = y + step.rawValue
            guard Self.tilts.contains(next) else { return nil }
            return StarlightSurveyorsPose(x: x, y: next, z: z, zoom: zoom)
        case .z:
            return StarlightSurveyorsPose(x: x, y: y, z: ((z + step.rawValue) % turn + turn) % turn, zoom: zoom)
        }
    }

    /// The pose with the zoom set to `zoom`.
    func zoomed(_ zoom: Int) -> StarlightSurveyorsPose {
        StarlightSurveyorsPose(x: x, y: y, z: z, zoom: zoom)
    }

    /// An angle of `steps` in degrees with a true minus sign, "−15°".
    static func degrees(_ steps: Int) -> String { "\(starlightSurveyorsNumber(5 * steps))°" }

    /// A zoom of `quarters` as a factor, "1×", "1.25×", "2.5×".
    static func zoomWords(_ quarters: Int) -> String {
        let sign: String = quarters < 0 ? "−" : ""
        let magnitude: Int = abs(quarters)
        let parts: [String] = ["", ".25", ".5", ".75"]
        return "\(sign)\(magnitude / 4)\(parts[magnitude % 4])×"
    }
}

/// An exact reduced fraction: denominator > 0 and gcd(|numerator|, denominator) = 1; ordered by cross multiplication.
public struct StarlightSurveyorsFraction: Sendable, Hashable, Codable, Comparable {
    /// The numerator, reduced.
    public let numerator: Int
    /// The denominator, reduced and positive.
    public let denominator: Int

    /// The fraction `numerator`/`denominator`, reduced with a positive denominator.
    ///
    /// - Precondition: `denominator != 0`.
    public init(_ numerator: Int, _ denominator: Int) {
        precondition(denominator != 0, "a Starlight Surveyors fraction needs a non-zero denominator")
        let sign: Int = denominator < 0 ? -1 : 1
        let n: Int = numerator * sign
        let d: Int = denominator * sign
        let divisor: Int = Self.gcd(abs(n), d)
        self.numerator = n / divisor
        self.denominator = d / divisor
    }

    /// Orders fractions by cross multiplication in 128 bits.
    public static func < (a: StarlightSurveyorsFraction, b: StarlightSurveyorsFraction) -> Bool {
        let left = a.numerator.multipliedFullWidth(by: b.denominator)
        let right = b.numerator.multipliedFullWidth(by: a.denominator)
        if left.high != right.high { return left.high < right.high }
        return left.low < right.low
    }

    /// The fraction in words with a true minus sign: "5/16", "−1/8", "0", "1".
    public var words: String {
        denominator == 1 ? starlightSurveyorsNumber(numerator)
            : "\(starlightSurveyorsNumber(numerator))/\(denominator)"
    }

    /// The zero fraction.
    static let zero = StarlightSurveyorsFraction(0, 1)

    /// The greatest common divisor of two non-negative numbers (1 when both are 0).
    static func gcd(_ a: Int, _ b: Int) -> Int {
        var p: Int = a
        var q: Int = b
        while q != 0 {
            let r: Int = p % q
            p = q
            q = r
        }
        return max(p, 1)
    }

    private enum Keys: String, CodingKey { case numerator, denominator }

    /// Decodes a fraction and reduces it; a zero denominator is refused.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let n: Int = try c.decode(Int.self, forKey: .numerator)
        let d: Int = try c.decode(Int.self, forKey: .denominator)
        guard d != 0 else {
            throw DecodingError.dataCorruptedError(forKey: .denominator, in: c, debugDescription: "zero denominator")
        }
        self.init(n, d)
    }

    /// Encodes the numerator and the denominator.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(numerator, forKey: .numerator)
        try c.encode(denominator, forKey: .denominator)
    }
}

/// A star's camera coordinates in whole units: x right, y up, z forward (the depth d).
public struct StarlightSurveyorsCamera: Sendable, Hashable {
    /// Right.
    public let x: Int
    /// Up.
    public let y: Int
    /// Forward: the depth d.
    public let z: Int

    /// The camera coordinates (x, y, z).
    public init(x: Int, y: Int, z: Int) {
        self.x = x
        self.y = y
        self.z = z
    }
}

/// A viewport edge, x edges before y edges.
public enum StarlightSurveyorsEdge: String, Sendable, Codable, CaseIterable {
    case right, left, top, bottom
}

/// One required star–lens pair measured at a pose.
public struct StarlightSurveyorsPairReport: Sendable, Equatable {
    /// The checkpoint index.
    public let checkpoint: Int
    /// The pair's index in its checkpoint.
    public let pair: Int
    /// The star index.
    public let star: Int
    /// The lens index.
    public let lens: Int
    /// The star's camera coordinates.
    public let camera: StarlightSurveyorsCamera
    /// Whether the depth lies beyond the near depth (d > near).
    public let projected: Bool
    /// Whether the star projects inside the viewport (false when not projected).
    public let insideViewport: Bool
    /// The edge crossed, x before y; nil when inside the viewport or not projected.
    public let edge: StarlightSurveyorsEdge?
    /// The overshoot (q·|c| − 4d)/(4d) beyond `edge`; nil with it.
    public let overshoot: StarlightSurveyorsFraction?
    /// The horizontal position u = q·c_x/(4d); nil when not projected.
    public let u: StarlightSurveyorsFraction?
    /// The vertical position v = q·c_y/(4d); nil when not projected.
    public let v: StarlightSurveyorsFraction?
    /// N = (64·q·c_x − d·Lx)² + (64·q·c_y − d·Ly)²; 0 when not projected.
    public let n: Int
    /// The limit (d·r)²; 0 when not projected.
    public let limit: Int
    /// The reprojection residual N/(256·d)²; 0 when not projected.
    public let residual: StarlightSurveyorsFraction
    /// The aperture intersection error max(0, N − (d·r)²)/(256·d)²; 0 when not projected.
    public let error: StarlightSurveyorsFraction
    /// Whether the star projects inside its lens (N ≤ (d·r)²; false when not projected).
    public let insideLens: Bool

    /// A pair report of the given values (the adapter and tests build expected values).
    public init(checkpoint: Int, pair: Int, star: Int, lens: Int, camera: StarlightSurveyorsCamera, projected: Bool,
                insideViewport: Bool, edge: StarlightSurveyorsEdge?, overshoot: StarlightSurveyorsFraction?,
                u: StarlightSurveyorsFraction?, v: StarlightSurveyorsFraction?, n: Int, limit: Int,
                residual: StarlightSurveyorsFraction, error: StarlightSurveyorsFraction, insideLens: Bool) {
        self.checkpoint = checkpoint
        self.pair = pair
        self.star = star
        self.lens = lens
        self.camera = camera
        self.projected = projected
        self.insideViewport = insideViewport
        self.edge = edge
        self.overshoot = overshoot
        self.u = u
        self.v = v
        self.n = n
        self.limit = limit
        self.residual = residual
        self.error = error
        self.insideLens = insideLens
    }
}

/// A bright star projected inside a lens a checkpoint uses.
public struct StarlightSurveyorsGlare: Sendable, Equatable {
    /// The checkpoint index.
    public let checkpoint: Int
    /// The bright star's index.
    public let star: Int
    /// The lens index.
    public let lens: Int
    /// N of the bright star against the lens.
    public let n: Int
    /// The limit (d·r)².
    public let limit: Int
    /// The residual N/(256·d)².
    public let residual: StarlightSurveyorsFraction

    /// A glare entry of the given values.
    public init(checkpoint: Int, star: Int, lens: Int, n: Int, limit: Int, residual: StarlightSurveyorsFraction) {
        self.checkpoint = checkpoint
        self.star = star
        self.lens = lens
        self.n = n
        self.limit = limit
        self.residual = residual
    }
}

/// One checkpoint measured at a pose: its pairs in level order and its glaring bright stars.
public struct StarlightSurveyorsCheckpointReport: Sendable, Equatable {
    /// The checkpoint index.
    public let checkpoint: Int
    /// The pose measured (the locked pose, or the current pose for the preview).
    public let pose: StarlightSurveyorsPose
    /// Whether the pose is locked (false for the preview).
    public let locked: Bool
    /// The pairs, in level order.
    public let pairs: [StarlightSurveyorsPairReport]
    /// Every bright star inside a lens of this checkpoint's pairs, by star then pair order.
    public let glare: [StarlightSurveyorsGlare]

    /// A checkpoint report of the given values.
    public init(checkpoint: Int, pose: StarlightSurveyorsPose, locked: Bool, pairs: [StarlightSurveyorsPairReport],
                glare: [StarlightSurveyorsGlare]) {
        self.checkpoint = checkpoint
        self.pose = pose
        self.locked = locked
        self.pairs = pairs
        self.glare = glare
    }
}

/// The first failure the commit names.
public enum StarlightSurveyorsFailure: Sendable, Hashable, Codable {
    /// A required star does not lie beyond the near depth (code `viewport`).
    case depth(checkpoint: Int, star: Int, depth: Int, near: Int)
    /// A required star projects beyond an edge by the overshoot (code `viewport`).
    case edge(checkpoint: Int, star: Int, edge: StarlightSurveyorsEdge, overshoot: StarlightSurveyorsFraction)
    /// A required star projects inside the viewport but outside its lens (code `aperture`; allowed r²/256²).
    case aperture(checkpoint: Int, star: Int, lens: Int, residual: StarlightSurveyorsFraction,
                  allowed: StarlightSurveyorsFraction)
    /// A bright star projects inside a lens the checkpoint uses (code `glare`; allowed r²/256²).
    case glare(checkpoint: Int, star: Int, lens: Int, residual: StarlightSurveyorsFraction,
               allowed: StarlightSurveyorsFraction)
    /// A checkpoint was not locked: `checkpoint` is the first not locked, `locked` of `total` are.
    case unfinished(checkpoint: Int, locked: Int, total: Int)

    /// The failure's code: `viewport` (depth, edge), `aperture`, `glare` or `unfinished`.
    public var code: String {
        switch self {
        case .depth, .edge: "viewport"
        case .aperture: "aperture"
        case .glare: "glare"
        case .unfinished: "unfinished"
        }
    }
}

/// The alignment report: every locked checkpoint, the preview of the next one, the first failure and the outcome.
public struct StarlightSurveyorsReport: Sendable, Equatable {
    /// One report per locked checkpoint, in lock order.
    public let checkpoints: [StarlightSurveyorsCheckpointReport]
    /// The current pose against the next checkpoint to lock; nil when every checkpoint is locked.
    public let preview: StarlightSurveyorsCheckpointReport?
    /// The first failure the commit would name now; nil when it would win.
    public let failure: StarlightSurveyorsFailure?

    /// Whether the commit would win now.
    public var wins: Bool { failure == nil }

    /// A report of the given values.
    public init(checkpoints: [StarlightSurveyorsCheckpointReport], preview: StarlightSurveyorsCheckpointReport?,
                failure: StarlightSurveyorsFailure?) {
        self.checkpoints = checkpoints
        self.preview = preview
        self.failure = failure
    }
}

/// The exact sky: the sine table, the basis, camera coordinates, projection, the judge and the report.
public enum StarlightSurveyorsSky {
    /// The fixed-point scale S of sines, cosines and the basis.
    public static let scale: Int = 16_384

    /// The 19 literals round(16384·sin(5°·i)), i = 0 … 18 (research R3), computed once by the project.
    public static let sineTable: [Int] = [
        0, 1428, 2845, 4240, 5604, 6924, 8192, 9397, 10531, 11585, 12551, 13421, 14189, 14849, 15396, 15826, 16135,
        16322, 16384,
    ]

    /// The sine of any whole step at scale S, by exact symmetry of the table.
    public static func sine(_ step: Int) -> Int {
        let turn: Int = StarlightSurveyorsPose.stepsPerTurn
        let a: Int = (step % turn + turn) % turn
        if a <= 18 { return sineTable[a] }
        if a <= 36 { return sineTable[36 - a] }
        if a <= 54 { return -sineTable[a - 36] }
        return -sineTable[72 - a]
    }

    /// The cosine of any whole step at scale S: sine(step + 18).
    public static func cosine(_ step: Int) -> Int {
        sine(step % StarlightSurveyorsPose.stepsPerTurn + 18)
    }

    /// The basis R = Rz·Ry·Rx of `pose` at scale S: the product formed exactly at scale S³ and rounded once by S²
    /// (row i, column j). The zoom plays no part.
    public static func basis(_ pose: StarlightSurveyorsPose) -> [[Int]] {
        let s: Int = scale
        let cx: Int = cosine(pose.x)
        let sx: Int = sine(pose.x)
        let cy: Int = cosine(pose.y)
        let sy: Int = sine(pose.y)
        let cz: Int = cosine(pose.z)
        let sz: Int = sine(pose.z)
        let rx: [[Int]] = [[s, 0, 0], [0, cx, -sx], [0, sx, cx]]
        let ry: [[Int]] = [[cy, 0, sy], [0, s, 0], [-sy, 0, cy]]
        let rz: [[Int]] = [[cz, -sz, 0], [sz, cz, 0], [0, 0, s]]
        let exact: [[Int]] = product(rz, product(ry, rx))
        var rounded: [[Int]] = []
        for row in exact {
            var line: [Int] = []
            for entry in row { line.append(Self.rounded(entry, by: s * s)) }
            rounded.append(line)
        }
        return rounded
    }

    /// The camera coordinates c = Rᵀ·w of `star`: c_j = round(Σᵢ Rᵢⱼ·wᵢ, S).
    public static func camera(_ star: StarlightSurveyorsStar, basis: [[Int]]) -> StarlightSurveyorsCamera {
        let w: [Int] = [star.x, star.y, star.z]
        var c: [Int] = [0, 0, 0]
        for j in 0..<3 {
            var sum: Int = 0
            for i in 0..<3 { sum += basis[i][j] * w[i] }
            c[j] = rounded(sum, by: scale)
        }
        return StarlightSurveyorsCamera(x: c[0], y: c[1], z: c[2])
    }

    /// `n` divided by `divisor`, rounded half away from zero: sign(n)·⌊(|n| + D/2)/D⌋.
    ///
    /// - Precondition: `divisor` is even and positive.
    public static func rounded(_ n: Int, by divisor: Int) -> Int {
        precondition(divisor > 0 && divisor % 2 == 0, "the rounding divisor is even and positive")
        if n < 0 { return -((-n + divisor / 2) / divisor) }
        return (n + divisor / 2) / divisor
    }

    /// Checkpoint `checkpoint` of `level` measured at `pose`: its pairs in level order and its glaring bright stars
    /// (no pairs when the checkpoint does not exist).
    public static func checkpointReport(_ level: StarlightSurveyorsLevel, checkpoint: Int,
                                        pose: StarlightSurveyorsPose,
                                        locked: Bool) -> StarlightSurveyorsCheckpointReport {
        guard (0..<level.checkpoints.count).contains(checkpoint) else {
            return StarlightSurveyorsCheckpointReport(checkpoint: checkpoint, pose: pose, locked: locked, pairs: [],
                                                      glare: [])
        }
        let r: [[Int]] = basis(pose)
        let q: Int = pose.zoom
        let pairs: [StarlightSurveyorsPair] = level.checkpoints[checkpoint]
        var reports: [StarlightSurveyorsPairReport] = []
        for index in 0..<pairs.count {
            let pair: StarlightSurveyorsPair = pairs[index]
            let c: StarlightSurveyorsCamera = camera(level.stars[pair.star], basis: r)
            reports.append(pairReport(checkpoint: checkpoint, pair: index, star: pair.star, lens: pair.lens,
                                      camera: c, lensValue: level.lenses[pair.lens], zoom: q, near: level.near))
        }
        var glare: [StarlightSurveyorsGlare] = []
        for b in 0..<level.stars.count where level.stars[b].kind == .bright {
            let c: StarlightSurveyorsCamera = camera(level.stars[b], basis: r)
            guard c.z > level.near else { continue }
            for pair in pairs {
                let lens: StarlightSurveyorsLens = level.lenses[pair.lens]
                let measured: (n: Int, limit: Int) = measure(c, lens: lens, zoom: q)
                if measured.n <= measured.limit {
                    let d: Int = c.z
                    glare.append(StarlightSurveyorsGlare(
                        checkpoint: checkpoint, star: b, lens: pair.lens, n: measured.n, limit: measured.limit,
                        residual: StarlightSurveyorsFraction(measured.n, 256 * d * 256 * d)))
                }
            }
        }
        return StarlightSurveyorsCheckpointReport(checkpoint: checkpoint, pose: pose, locked: locked, pairs: reports,
                                                  glare: glare)
    }

    /// The alignment report of `level` with the current `pose` and the locked poses `locks` (lock order; locks
    /// beyond the checkpoint count are ignored): every locked checkpoint, the preview and the commit's verdict.
    public static func report(_ level: StarlightSurveyorsLevel, pose: StarlightSurveyorsPose,
                              locks: [StarlightSurveyorsPose]) -> StarlightSurveyorsReport {
        let total: Int = level.checkpoints.count
        let lockedCount: Int = min(locks.count, total)
        var reports: [StarlightSurveyorsCheckpointReport] = []
        for k in 0..<lockedCount {
            reports.append(checkpointReport(level, checkpoint: k, pose: locks[k], locked: true))
        }
        let preview: StarlightSurveyorsCheckpointReport? = lockedCount < total
            ? checkpointReport(level, checkpoint: lockedCount, pose: pose, locked: false) : nil
        var failure: StarlightSurveyorsFailure?
        judging: for checkpoint in reports {
            for pair in checkpoint.pairs {
                if let found = verdict(pair, level: level) {
                    failure = found
                    break judging
                }
            }
            if let first = checkpoint.glare.first {
                let radius: Int = level.lenses[first.lens].radius
                failure = .glare(checkpoint: first.checkpoint, star: first.star, lens: first.lens,
                                 residual: first.residual, allowed: StarlightSurveyorsFraction(radius * radius, 65_536))
                break judging
            }
        }
        if failure == nil && lockedCount < total {
            failure = .unfinished(checkpoint: lockedCount, locked: lockedCount, total: total)
        }
        return StarlightSurveyorsReport(checkpoints: reports, preview: preview, failure: failure)
    }

    // MARK: Internal

    /// The 3 × 3 product a·b, exact.
    static func product(_ a: [[Int]], _ b: [[Int]]) -> [[Int]] {
        var result: [[Int]] = []
        for i in 0..<3 {
            var line: [Int] = []
            for j in 0..<3 {
                var sum: Int = 0
                for k in 0..<3 { sum += a[i][k] * b[k][j] }
                line.append(sum)
            }
            result.append(line)
        }
        return result
    }

    /// N and the limit (d·r)² of camera coordinates `c` against `lens` at zoom `q`.
    static func measure(_ c: StarlightSurveyorsCamera, lens: StarlightSurveyorsLens,
                        zoom q: Int) -> (n: Int, limit: Int) {
        let d: Int = c.z
        let dx: Int = 64 * q * c.x - d * lens.x
        let dy: Int = 64 * q * c.y - d * lens.y
        let reach: Int = d * lens.radius
        return (dx * dx + dy * dy, reach * reach)
    }

    /// The pair report of a star with camera coordinates `camera` against its lens at zoom `q` and near depth `near`.
    static func pairReport(checkpoint: Int, pair: Int, star: Int, lens: Int, camera c: StarlightSurveyorsCamera,
                           lensValue: StarlightSurveyorsLens, zoom q: Int, near: Int) -> StarlightSurveyorsPairReport {
        let d: Int = c.z
        guard d > near else {
            return StarlightSurveyorsPairReport(
                checkpoint: checkpoint, pair: pair, star: star, lens: lens, camera: c, projected: false,
                insideViewport: false, edge: nil, overshoot: nil, u: nil, v: nil, n: 0, limit: 0,
                residual: StarlightSurveyorsFraction.zero, error: StarlightSurveyorsFraction.zero, insideLens: false)
        }
        let spanX: Int = q * abs(c.x)
        let spanY: Int = q * abs(c.y)
        var edge: StarlightSurveyorsEdge?
        var overshoot: StarlightSurveyorsFraction?
        if spanX > 4 * d {
            edge = c.x > 0 ? .right : .left
            overshoot = StarlightSurveyorsFraction(spanX - 4 * d, 4 * d)
        } else if spanY > 4 * d {
            edge = c.y > 0 ? .top : .bottom
            overshoot = StarlightSurveyorsFraction(spanY - 4 * d, 4 * d)
        }
        let measured: (n: Int, limit: Int) = measure(c, lens: lensValue, zoom: q)
        let scaleSquared: Int = 256 * d * 256 * d
        return StarlightSurveyorsPairReport(
            checkpoint: checkpoint, pair: pair, star: star, lens: lens, camera: c, projected: true,
            insideViewport: edge == nil, edge: edge, overshoot: overshoot,
            u: StarlightSurveyorsFraction(q * c.x, 4 * d), v: StarlightSurveyorsFraction(q * c.y, 4 * d),
            n: measured.n, limit: measured.limit, residual: StarlightSurveyorsFraction(measured.n, scaleSquared),
            error: StarlightSurveyorsFraction(max(0, measured.n - measured.limit), scaleSquared),
            insideLens: measured.n <= measured.limit)
    }

    /// The failure a pair report names, if any: depth, then edge, then aperture.
    static func verdict(_ pair: StarlightSurveyorsPairReport,
                        level: StarlightSurveyorsLevel) -> StarlightSurveyorsFailure? {
        if !pair.projected {
            return .depth(checkpoint: pair.checkpoint, star: pair.star, depth: pair.camera.z, near: level.near)
        }
        if let edge = pair.edge, let overshoot = pair.overshoot {
            return .edge(checkpoint: pair.checkpoint, star: pair.star, edge: edge, overshoot: overshoot)
        }
        if !pair.insideLens {
            let radius: Int = level.lenses[pair.lens].radius
            return .aperture(checkpoint: pair.checkpoint, star: pair.star, lens: pair.lens, residual: pair.residual,
                             allowed: StarlightSurveyorsFraction(radius * radius, 65_536))
        }
        return nil
    }
}

/// A whole number in words, with a true minus sign for negatives: "12", "−3".
func starlightSurveyorsNumber(_ value: Int) -> String {
    value < 0 ? "−\(-value)" : "\(value)"
}
