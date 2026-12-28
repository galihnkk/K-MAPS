import Foundation

/// Jenis arah belokan. Label, glyph tipis, dan panah emoji dipakai untuk notifikasi jam K-Maps.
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

    /// Satu glyph tipis (bukan blok emoji) untuk gaya ringkas.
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

    /// Panah emoji besar untuk gaya "Panah Besar" / "Jarak Besar" / "Lengkap".
    var emojiArrow: String {
        switch self {
        case .uTurn: return "↩️"
        case .roundabout: return "🔄"
        case .slightLeft: return "↖️"
        case .slightRight: return "↗️"
        case .left: return "⬅️"
        case .right: return "➡️"
        case .straight: return "⬆️"
        case .destination: return "🏁"
        case .unknown: return "⬆️"
        }
    }

    /// Frasa perintah untuk gaya berbasis teks (mis. "Belok kiri").
    var instructionPhrase: String {
        switch self {
        case .uTurn: return "Putar balik"
        case .roundabout: return "Masuk bundaran"
        case .slightLeft: return "Agak ke kiri"
        case .slightRight: return "Agak ke kanan"
        case .left: return "Belok kiri"
        case .right: return "Belok kanan"
        case .straight: return "Lurus terus"
        case .destination: return "Tiba di tujuan"
        case .unknown: return "Ikuti rute"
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

/// Gaya tampilan notifikasi jam yang bisa dipilih pengguna (5 pilihan).
enum WatchNotificationStyle: String, CaseIterable, Identifiable {
    /// Judul `200 m · Kiri`, isi `← Jl. Jend. Sudirman`.
    case ringkas
    /// Judul `⬅️ Kiri` (panah emoji besar), isi `200 m · Jl. Jend. Sudirman`.
    case panahBesar
    /// Judul `200 m` (jarak besar), isi `⬅️ Kiri · Jl. Jend. Sudirman`.
    case jarakBesar
    /// Judul `200 m · Belok kiri`, isi `⬅️ Kiri di Jl. Jend. Sudirman`.
    case lengkap
    /// Judul `Kiri dalam 200 m`, isi `Belok kiri ke Jl. Jend. Sudirman`.
    case klasik

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ringkas: return "Ringkas"
        case .panahBesar: return "Panah Besar"
        case .jarakBesar: return "Jarak Besar"
        case .lengkap: return "Lengkap"
        case .klasik: return "Klasik"
        }
    }

    var detail: String {
        switch self {
        case .ringkas:
            return "Satu baris judul jarak · arah dan panah tipis + nama jalan. Paling tenang di layar jam."
        case .panahBesar:
            return "Panah emoji besar + arah menjadi judul, jarak dan nama jalan di isi."
        case .jarakBesar:
            return "Jarak tampil besar sebagai judul; panah, arah, dan nama jalan di isi."
        case .lengkap:
            return "Judul memuat jarak + perintah (mis. \"200 m · Belok kiri\"), isi memuat panah, arah, dan nama jalan."
        case .klasik:
            return "Kalimat perintah seperti aplikasi peta umum (mis. \"Kiri dalam 200 m\" / \"Belok kiri ke Jl. ...\")."
        }
    }

    var usesBigEmojiArrow: Bool {
        switch self {
        case .ringkas, .klasik: return false
        case .panahBesar, .jarakBesar, .lengkap: return true
        }
    }
}

/// Contoh notifikasi untuk tombol uji & pratinjau.
struct WatchNotificationSample: Identifiable, Hashable {
    let distance: String
    let kind: TurnKind
    let road: String

    var id: String { "\(distance)|\(kind.rawValue)|\(road)" }
}

/// Perakit judul + isi notifikasi jam K-Maps dengan 5 gaya pilihan.
enum TurnNotificationArt {
    static let maxDetailLength = 36
    static let maxDetailLengthLong = 44

    static let samples: [WatchNotificationSample] = [
        WatchNotificationSample(distance: "200 m", kind: .left, road: "Jl. Jend. Sudirman"),
        WatchNotificationSample(distance: "50 m", kind: .uTurn, road: "Jl. Sudirman"),
        WatchNotificationSample(distance: "300 m", kind: .roundabout, road: "Jl. Merdeka"),
        WatchNotificationSample(distance: "150 m", kind: .right, road: "Jl. Gatot Subroto"),
        WatchNotificationSample(distance: "500 m", kind: .straight, road: "Jl. Thamrin")
    ]

    /// Format judul & isi notifikasi sesuai gaya yang dipilih.
    static func format(
        distance: String?,
        kind: TurnKind,
        roadOrDetail: String,
        style: WatchNotificationStyle = .ringkas
    ) -> (title: String, body: String) {
        let d = (distance ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let limit = style == .ringkas ? maxDetailLength : maxDetailLengthLong
        let rawDetail = roadOrDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = String(rawDetail.prefix(limit))

        switch style {
        case .ringkas:
            let title = d.isEmpty ? kind.titleLabel : "\(d) · \(kind.titleLabel)"
            let body = detail.isEmpty ? kind.glyph : "\(kind.glyph) \(detail)"
            return (title, body)

        case .panahBesar:
            let title = "\(kind.emojiArrow) \(kind.titleLabel)"
            let parts = [d, detail].filter { !$0.isEmpty }
            let body = parts.isEmpty ? kind.instructionPhrase : parts.joined(separator: " · ")
            return (title, body)

        case .jarakBesar:
            let title = d.isEmpty ? kind.titleLabel : d
            let head = "\(kind.emojiArrow) \(kind.titleLabel)"
            let body = detail.isEmpty ? head : "\(head) · \(detail)"
            return (title, body)

        case .lengkap:
            let title = d.isEmpty ? kind.instructionPhrase : "\(d) · \(kind.instructionPhrase)"
            let body: String
            if detail.isEmpty {
                body = "\(kind.emojiArrow) \(kind.titleLabel)"
            } else if kind == .destination {
                body = "\(kind.emojiArrow) Tiba di \(detail)"
            } else {
                body = "\(kind.emojiArrow) \(kind.titleLabel) di \(detail)"
            }
            return (title, body)

        case .klasik:
            let title = d.isEmpty ? kind.instructionPhrase : "\(kind.titleLabel) dalam \(d)"
            let body: String
            if detail.isEmpty {
                body = kind.instructionPhrase
            } else if kind == .destination {
                body = "Tiba di \(detail)"
            } else {
                body = "\(kind.instructionPhrase) ke \(detail)"
            }
            return (title, body)
        }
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
