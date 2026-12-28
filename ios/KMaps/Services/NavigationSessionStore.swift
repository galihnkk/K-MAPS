import Foundation

/// Snapshot sesi navigasi yang sedang berjalan agar bisa dilanjutkan bila aplikasi
/// dihentikan sistem di latar belakang (atau dibuka lewat notifikasi jam).
struct NavigationSessionSnapshot: Codable {
    var destination: PlaceSuggestion
    var destinationName: String
    var route: RouteResult
    var viaPoints: [LatLon]
    var vehicle: VehicleMode
    var isGpxRoute: Bool
    var avoidTolls: Bool
    var headingBack: Bool
    var lastLocation: LatLon?
    var savedAt: Date

    init(
        destination: PlaceSuggestion,
        destinationName: String,
        route: RouteResult,
        viaPoints: [LatLon],
        vehicle: VehicleMode,
        isGpxRoute: Bool,
        avoidTolls: Bool = true,
        headingBack: Bool = false,
        lastLocation: LatLon? = nil,
        savedAt: Date = Date()
    ) {
        self.destination = destination
        self.destinationName = destinationName
        self.route = route
        self.viaPoints = viaPoints
        self.vehicle = vehicle
        self.isGpxRoute = isGpxRoute
        self.avoidTolls = avoidTolls
        self.headingBack = headingBack
        self.lastLocation = lastLocation
        self.savedAt = savedAt
    }
}

/// Penyimpanan sesi navigasi aktif di `UserDefaults`.
///
/// Aturan:
/// - Disimpan saat navigasi dimulai / rute berubah (reroute, Heading Back) dan saat aplikasi masuk latar belakang.
/// - Dihapus saat navigasi selesai/dihentikan biasa, dan saat aplikasi ditutup paksa (`applicationWillTerminate`).
/// - Bila proses dimatikan sistem saat di latar belakang (tanpa kesempatan membersihkan),
///   snapshot masih ada dan navigasi dilanjutkan pada peluncuran berikutnya.
enum NavigationSessionStore {
    private static let sessionKey = "kmaps.active_navigation.v2"
    private static let defaults = UserDefaults.standard

    private static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.nonConformingFloatEncodingStrategy = .convertToString(
            positiveInfinity: "inf",
            negativeInfinity: "-inf",
            nan: "nan"
        )
        return e
    }

    private static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.nonConformingFloatDecodingStrategy = .convertFromString(
            positiveInfinity: "inf",
            negativeInfinity: "-inf",
            nan: "nan"
        )
        return d
    }

    static func save(_ snapshot: NavigationSessionSnapshot) {
        guard let data = try? encoder.encode(snapshot) else { return }
        defaults.set(data, forKey: sessionKey)
        // Snapshot lama dari versi sebelumnya tidak dipakai lagi.
        defaults.removeObject(forKey: "kmaps.active_navigation.v1")
    }

    static func load() -> NavigationSessionSnapshot? {
        guard let data = defaults.data(forKey: sessionKey) else { return nil }
        return try? decoder.decode(NavigationSessionSnapshot.self, from: data)
    }

    static func clear() {
        defaults.removeObject(forKey: sessionKey)
        defaults.removeObject(forKey: "kmaps.active_navigation.v1")
    }

    static var hasSession: Bool {
        defaults.data(forKey: sessionKey) != nil
    }
}
