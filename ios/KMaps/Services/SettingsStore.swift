import Foundation

/// Penyimpanan pengaturan & tempat tersimpan (UserDefaults).
/// Padanan SavedPlacesManager Android + SharedPreferences "nav_recent".
final class SettingsStore {
    private let defaults: UserDefaults

    private enum Key {
        static let home = "place_home"
        static let work = "place_work"
        static let favorites = "place_favorites"
        static let recents = "nav_recent_items"
        static let speedLimit = "speed_limit_mode"
        static let turnNotifications = "turn_notifications_enabled"
        static let darkMap = "map_dark_mode"
        static let northUpLock = "map_north_up_lock"
        static let voice = "voice_enabled"
        static let gpxExportCount = "gpx_export_count"
        static let watchAutoDismiss = "watch_auto_dismiss_seconds"
        static let watchCooldown = "watch_cooldown_seconds"
        static let watchStyle = "watch_notification_style"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Default: notifikasi belokan aktif karena ini kanal utama ke jam.
        // Auto-hapus 5 dtk dan jeda anti-spam 5 dtk.
        defaults.register(defaults: [
            Key.speedLimit: -1,
            Key.turnNotifications: true,
            Key.darkMap: true,
            Key.northUpLock: false,
            Key.voice: true,
            Key.watchAutoDismiss: 5,
            Key.watchCooldown: 5,
            Key.watchStyle: WatchNotificationStyle.ringkas.rawValue
        ])
    }

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private func decode<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private func encode<T: Encodable>(_ value: T, key: String) {
        guard let data = try? encoder.encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    // MARK: Tempat

    var home: SavedPlace? {
        get { decode(SavedPlace.self, key: Key.home) }
        set {
            if let newValue { encode(newValue, key: Key.home) } else { defaults.removeObject(forKey: Key.home) }
        }
    }

    var work: SavedPlace? {
        get { decode(SavedPlace.self, key: Key.work) }
        set {
            if let newValue { encode(newValue, key: Key.work) } else { defaults.removeObject(forKey: Key.work) }
        }
    }

    var favorites: [SavedPlace] {
        get { decode([SavedPlace].self, key: Key.favorites) ?? [] }
        set { encode(Array(newValue.prefix(20)), key: Key.favorites) }
    }

    func addFavorite(_ place: SavedPlace) {
        var list = favorites.filter { $0.name.caseInsensitiveCompare(place.name) != .orderedSame }
        list.insert(place, at: 0)
        favorites = list
    }

    func removeFavorite(named name: String) {
        favorites = favorites.filter { $0.name.caseInsensitiveCompare(name) != .orderedSame }
    }

    func isFavorite(named name: String) -> Bool {
        favorites.contains { $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }

    // MARK: Pencarian terakhir (maks. 6)

    var recents: [PlaceSuggestion] {
        get {
            let stored = decode([RecentItem].self, key: Key.recents) ?? []
            return stored.map { PlaceSuggestion(name: $0.name, subtitle: $0.sub, location: LatLon(lat: $0.lat, lon: $0.lon), distanceMeters: nil) }
        }
        set {
            let items = newValue.prefix(6).map { RecentItem(name: $0.name, sub: $0.subtitle, lat: $0.location.lat, lon: $0.location.lon) }
            encode(Array(items), key: Key.recents)
        }
    }

    func addRecent(name: String, subtitle: String, location: LatLon) {
        let stripped = subtitle.replacingOccurrences(of: "Riwayat • ", with: "")
        var items = recents.filter { $0.name != name }
        items.insert(PlaceSuggestion(name: name, subtitle: stripped, location: location, distanceMeters: nil), at: 0)
        recents = items
    }

    private struct RecentItem: Codable {
        var name: String
        var sub: String
        var lat: Double
        var lon: Double
    }

    // MARK: Pengaturan navigasi

    /// -1 = Otomatis (data jalan), 0 = Nonaktif, >0 = batas tetap km/j.
    var speedLimitSetting: Int {
        get { defaults.integer(forKey: Key.speedLimit) }
        set { defaults.set(newValue, forKey: Key.speedLimit) }
    }

    var turnNotificationsEnabled: Bool {
        get { defaults.bool(forKey: Key.turnNotifications) }
        set { defaults.set(newValue, forKey: Key.turnNotifications) }
    }

    var darkMapMode: Bool {
        get { defaults.bool(forKey: Key.darkMap) }
        set { defaults.set(newValue, forKey: Key.darkMap) }
    }

    var northUpLocked: Bool {
        get { defaults.bool(forKey: Key.northUpLock) }
        set { defaults.set(newValue, forKey: Key.northUpLock) }
    }

    var voiceEnabled: Bool {
        get { defaults.bool(forKey: Key.voice) }
        set { defaults.set(newValue, forKey: Key.voice) }
    }

    // MARK: Notifikasi jam

    /// 0 = Tetap Tampil; 1...300 = hapus otomatis setelah N detik.
    var watchAutoDismissSeconds: Int {
        get { defaults.integer(forKey: Key.watchAutoDismiss) }
        set { defaults.set(newValue.clamped(to: 0...300), forKey: Key.watchAutoDismiss) }
    }

    /// 0 = Tanpa Jeda; 1...300 = jeda anti-spam dalam detik.
    var watchCooldownSeconds: Int {
        get { defaults.integer(forKey: Key.watchCooldown) }
        set { defaults.set(newValue.clamped(to: 0...300), forKey: Key.watchCooldown) }
    }

    /// Gaya tampilan notifikasi jam (5 pilihan). Default: Ringkas.
    var watchNotificationStyle: WatchNotificationStyle {
        get {
            let raw = defaults.string(forKey: Key.watchStyle) ?? ""
            return WatchNotificationStyle(rawValue: raw) ?? .ringkas
        }
        set { defaults.set(newValue.rawValue, forKey: Key.watchStyle) }
    }

    // MARK: Bookkeeping

    func nextGpxExportIndex() -> Int {
        let v = defaults.integer(forKey: Key.gpxExportCount) + 1
        defaults.set(v, forKey: Key.gpxExportCount)
        return v
    }
}
