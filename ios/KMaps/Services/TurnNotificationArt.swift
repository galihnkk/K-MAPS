import Foundation

/// Jenis arah belokan. Label & glyph dipakai untuk notifikasi jam bergaya minimalis K-Maps.
enum TurnKind: String, CaseIterable {
    case uTurn, roundabout, slightLeft, slightRight, left, right, straight, destination, unknown

    /// Label pendek Title Case yang tampil di judul notifikasi jam (mis. "Kiri").
    var titleLabel: String {
        switch self {
        case .uTurn: return "Putar Balik"
        case .roundabout: return "Bundaran"
        case .slightLeft: return "Agak Kiri"
        case .slightRight: return "Agak Kanan"
        case .left: return "Kiri"
        case .right: return "Kanan"
        case .straight: return "Lurus"
        case .destination: return "Tiba"
        case .unknown: return "Navigasi"
        }
    }

    /// Satu glyph tipis (bukan blok emoji) untuk isi notifikasi jam.
    var glyph: String {
        switch self {
        case .uTurn: return "↩"
        case .roundabout: return "↻"
        case .slightLeft: return "↖"
        case .slightRight: return "↗"
        case .left: return "←"
        case .right: return "→"
        case .straight: return "↑"
        case .destination: return "◎"
        case .unknown: return "↑"
        }
    }

    /// Tentukan arah dari kode manuver mesin rute; bila tidak dikenali, tebak dari teks instruksi.
    init(maneuver: String, instruction: String) {
        switch maneuver.lowercased() {
        case "uturn", "u-turn":
            self = .uTurn
        case "roundabout", "rotary":
            self = .roundabout
        case "slight-left":
            self = .slightLeft
        case "slight-right":
            self = .slightRight
        case "turn-left", "sharp-left", "fork-left", "merge-left", "ramp-left":
            self = .left
        case "turn-right", "sharp-right", "fork-right", "merge-right", "ramp-right":
            self = .right
        case "arrive":
            self = .destination
        case "straight", "depart", "continue", "new-name", "keep-straight":
            self = .straight
        default:
            self = TurnKind.resolve(instruction: instruction)
        }
    }

    private static let rules: [([String], TurnKind)] = [
        (["putar balik", "u-turn"], .uTurn),
        (["bundaran", "roundabout"], .roundabout),
        (["serong kiri", "slight left", "keep left"], .slightLeft),
        (["serong kanan", "slight right", "keep right"], .slightRight),
        (["belok kiri", "turn left", "kiri", "left"], .left),
        (["belok kanan", "turn right", "kanan", "right"], .right),
        (["lurus", "straight", "continue"], .straight),
        (["tujuan", "arrived", "destination", "tiba"], .destination)
    ]

    /// Tebak arah dari teks instruksi.
    static func resolve(instruction: String) -> TurnKind {
        let text = instruction.lowercased()
        for (keywords, kind) in rules where keywords.contains(where: { text.contains($0) }) {
            return kind
        }
        return .unknown
    }
}

/// Contoh notifikasi untuk tombol uji.
struct WatchNotificationSample: Identifiable, Hashable {
    let distance: String
    let kind: TurnKind
    let road: String

    var id: String { "\(distance)|\(kind.rawValue)|\(road)" }
}

/// Perakit judul + isi notifikasi jam K-Maps yang sederhana dan futuristik:
/// judul `jarak · arah` (mis. `200 m · Kiri`) dan isi satu baris `glyph nama jalan` (mis. `← Jl. Jend. Sudirman`).
enum TurnNotificationArt {
    static let maxDetailLength = 36

    static let samples: [WatchNotificationSample] = [
        WatchNotificationSample(distance: "200 m", kind: .left, road: "Jl. Jend. Sudirman"),
        WatchNotificationSample(distance: "50 m", kind: .uTurn, road: "Jl. Sudirman"),
        WatchNotificationSample(distance: "300 m", kind: .roundabout, road: "Jl. Merdeka"),
        WatchNotificationSample(distance: "150 m", kind: .right, road: "Jl. Gatot Subroto"),
        WatchNotificationSample(distance: "500 m", kind: .straight, road: "Jl. Thamrin")
    ]

    /// Format judul ("200 m · Kiri") dan isi ("← Jl. Jend. Sudirman").
    static func format(distance: String?, kind: TurnKind, roadOrDetail: String) -> (title: String, body: String) {
        let d = (distance ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let title = d.isEmpty ? kind.titleLabel : "\(d) · \(kind.titleLabel)"
        let detail = String(roadOrDetail.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxDetailLength))
        let body = detail.isEmpty ? kind.glyph : "\(kind.glyph) \(detail)"
        return (title, body)
    }

    /// Jarak ringkas ala notifikasi navigasi: "200 m", "1.2 km".
    static func distanceText(meters: Int) -> String {
        let m = max(0, meters)
        if m >= 1000 { return String(format: "%.1f km", Double(m) / 1000.0) }
        if m >= 50 { return "\(Int((Double(m) / 10.0).rounded()) * 10) m" }
        return "\(m) m"
    }
}

/// Filter anti-spam notifikasi jam. Notifikasi hanya dikirim ulang saat:
/// arah berubah, nama jalan/detail berubah, melewati ambang 100 m / 50 m, atau jeda anti-spam habis.
struct TurnNotificationGate {
    private var lastSignature = ""
    private var lastKind: TurnKind?
    private var lastRoad = ""
    private var lastDistanceMeters: Int?
    private var lastSentAt: TimeInterval = 0

    mutating func reset() {
        lastSignature = ""
        lastKind = nil
        lastRoad = ""
        lastDistanceMeters = nil
        lastSentAt = 0
    }

    mutating func shouldSend(
        signature: String,
        kind: TurnKind,
        road: String,
        distanceMeters: Int,
        cooldownSeconds: Int,
        now: TimeInterval
    ) -> Bool {
        if signature == lastSignature { return false }

        let allowed: Bool
        if lastSentAt == 0 {
            allowed = true
        } else if kind != lastKind {
            allowed = true
        } else if !road.isEmpty && road != lastRoad {
            allowed = true
        } else if let prev = lastDistanceMeters {
            if prev > 100 && distanceMeters <= 100 {
                allowed = true
            } else if prev > 50 && distanceMeters <= 50 {
                allowed = true
            } else {
                allowed = cooldownSeconds <= 0 || (now - lastSentAt) >= Double(cooldownSeconds)
            }
        } else {
            allowed = cooldownSeconds <= 0 || (now - lastSentAt) >= Double(cooldownSeconds)
        }

        if allowed {
            lastSignature = signature
            lastKind = kind
            lastRoad = road
            lastDistanceMeters = distanceMeters
            lastSentAt = now
        }
        return allowed
    }
}
