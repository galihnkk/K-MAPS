import Foundation
import CoreLocation

// MARK: - Koordinat

struct LatLon: Hashable, Codable {
    var lat: Double
    var lon: Double

    static let defaultLocation = LatLon(lat: -6.2, lon: 106.816666)

    init(lat: Double, lon: Double) {
        self.lat = lat
        self.lon = lon
    }

    init(_ coordinate: CLLocationCoordinate2D) {
        self.lat = coordinate.latitude
        self.lon = coordinate.longitude
    }

    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: lat, longitude: lon) }
    var clLocation: CLLocation { CLLocation(latitude: lat, longitude: lon) }

    func distance(to other: LatLon) -> Double {
        CLLocation(latitude: lat, longitude: lon).distance(from: CLLocation(latitude: other.lat, longitude: other.lon))
    }

    /// Bearing awal (derajat, 0 = utara, searah jarum jam).
    func bearing(to other: LatLon) -> Double {
        let lat1 = lat * .pi / 180
        let lat2 = other.lat * .pi / 180
        let dLon = (other.lon - lon) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    var isValid: Bool { lat.isFinite && lon.isFinite && abs(lat) <= 90 && abs(lon) <= 180 }
}

// MARK: - Modalitas

enum VehicleMode: String, CaseIterable, Identifiable, Codable {
    case car, motorcycle, bike, walk, hike, bus

    var id: String { rawValue }

    var label: String {
        switch self {
        case .car: return "Mobil"
        case .motorcycle: return "Motor"
        case .bike: return "Bersepeda"
        case .walk: return "Jalan Kaki"
        case .hike: return "Hiking / Trail"
        case .bus: return "Bus"
        }
    }

    var shortLabel: String {
        switch self {
        case .car: return "Mobil"
        case .motorcycle: return "Motor"
        case .bike: return "Sepeda"
        case .walk: return "Jalan"
        case .hike: return "Hiking"
        case .bus: return "Bus"
        }
    }

    var valhallaCosting: String {
        switch self {
        case .car: return "auto"
        case .motorcycle: return "motor_scooter"
        case .bike: return "bicycle"
        case .walk, .hike: return "pedestrian"
        case .bus: return "bus"
        }
    }

    var osrmProfile: String {
        switch self {
        case .car, .motorcycle, .bus: return "driving"
        case .bike: return "bike"
        case .walk, .hike: return "foot"
        }
    }

    var sfSymbol: String {
        switch self {
        case .car: return "car.fill"
        case .motorcycle: return "scooter"
        case .bike: return "bicycle"
        case .walk: return "figure.walk"
        case .hike: return "figure.hiking"
        case .bus: return "bus.fill"
        }
    }
}

// MARK: - Tempat tersimpan

struct SavedPlace: Codable, Hashable, Identifiable {
    var name: String
    var subtitle: String
    var lat: Double
    var lon: Double

    var id: String { "\(name)|\(lat)|\(lon)" }
    var location: LatLon { LatLon(lat: lat, lon: lon) }

    init(name: String, subtitle: String, lat: Double, lon: Double) {
        self.name = name
        self.subtitle = subtitle
        self.lat = lat
        self.lon = lon
    }

    init(name: String, subtitle: String, location: LatLon) {
        self.init(name: name, subtitle: subtitle, lat: location.lat, lon: location.lon)
    }
}

struct PlaceSuggestion: Identifiable, Hashable, Codable {
    var name: String
    var subtitle: String
    var location: LatLon
    var distanceMeters: Double?

    var id: String { "\(name)|\(location.lat)|\(location.lon)" }
}

// MARK: - Rute

struct NavStep: Hashable, Codable {
    var maneuver: String
    var streetName: String
    var instruction: String
    var location: LatLon
    var shapeIndex: Int
    var distanceMeters: Double
    var durationSeconds: Double
}

struct RouteWaypoint: Hashable, Codable {
    var name: String
    var location: LatLon
    var elevationM: Double = .nan
    var shapeIndex: Int = 0
}

struct RouteResult: Codable {
    var mode: VehicleMode
    var geometry: [LatLon]
    var cumulativeMeters: [Double]
    var steps: [NavStep]
    var totalDistanceMeters: Double
    var totalDurationSeconds: Double
    var summaryLabel: String
    var engineUsed: String
    var elevations: [Double] = []
    var waypoints: [RouteWaypoint] = []
    var isHeadingBack: Bool = false

    func cum(_ index: Int) -> Double {
        guard index >= 0 && index < cumulativeMeters.count else { return 0 }
        return cumulativeMeters[index]
    }
}

struct ElevationAheadInfo {
    var climbAheadM: Int
    var descentAheadM: Int
    var currentEleM: Int
    var hasElevation: Bool
    var bins: [Int]
}

struct NextWaypointInfo: Hashable {
    var name: String
    var distanceM: Int
    var climbM: Int
}

// MARK: - HUD navigasi

struct NavHUD {
    var active: Bool = false
    var maneuver: String = "straight"
    var distanceToTurn: Int = 0
    var turnProgress: Int = 0
    var totalDistance: Int = 0
    var etaSeconds: Int = 0
    var speedKmh: Int = 0
    var paceText: String = "--:--"
    var speedLimit: Int = 0
    var overspeed: Bool = false
    var streetName: String = ""
    var nextStreet: String = ""
    var instruction: String = ""
    var vehicle: String = "Motor"
    var arrivalTime: String = ""
    var heading: Double = 0
    var northUp: Bool = false
    var trailMode: Bool = false
    var headingBack: Bool = false
    var offRoute: Bool = false
    var offRouteDist: Int = 0
    var wakeAlert: Bool = false
    var nextWpName: String = ""
    var nextWpDist: Int = 0
    var nextWpClimb: Int = 0
    var climbAhead: Int = 0
    var descentAhead: Int = 0
    var currentEle: Int = 0
    var hasElevation: Bool = false
    var hasFix: Bool = false
    var destinationLabel: String = ""
    var vehicleMode: VehicleMode = .motorcycle

    var distanceText: String {
        if offRoute { return "Keluar Jalur" }
        if headingBack && wakeAlert && maneuver == "uturn" { return "Heading back" }
        return NavFormat.distance(Double(distanceToTurn))
    }

    var remainingText: String { NavFormat.distance(Double(totalDistance)) }
    var etaText: String { NavFormat.duration(Double(etaSeconds)) }
}

// MARK: - POI & perekam

enum PoiCategory: String, CaseIterable, Identifiable {
    case fuel, mosque, cafe, workshop, clinic

    var id: String { rawValue }
    var label: String {
        switch self {
        case .fuel: return "SPBU / Bensin"
        case .mosque: return "Masjid / Musholla"
        case .cafe: return "Rest Area / Kafe"
        case .workshop: return "Bengkel Motor/Sepeda"
        case .clinic: return "Klinik / RS / Apotek"
        }
    }
    var icon: String {
        switch self {
        case .fuel: return "⛽"
        case .mosque: return "🕌"
        case .cafe: return "☕"
        case .workshop: return "🔧"
        case .clinic: return "🏥"
        }
    }
    var overpassFilter: String {
        switch self {
        case .fuel: return "nwr[\"amenity\"=\"fuel\"]"
        case .mosque: return "nwr[\"amenity\"=\"place_of_worship\"][\"religion\"=\"muslim\"]"
        case .cafe: return "nwr[\"amenity\"~\"cafe|restaurant|fast_food\"]"
        case .workshop: return "nwr[\"shop\"~\"motorcycle|car_repair|bicycle\"]"
        case .clinic: return "nwr[\"amenity\"~\"hospital|clinic|pharmacy\"]"
        }
    }
}

struct NearbyPoi: Identifiable, Hashable {
    var name: String
    var category: PoiCategory
    var location: LatLon
    var distanceMeters: Double

    var id: String { "\(category.rawValue)|\(name)|\(location.lat)|\(location.lon)" }
}

struct RecordedTrackPoint {
    var lat: Double
    var lon: Double
    var eleM: Double
    var timestamp: Date
}

struct TripSummary {
    var pointCount: Int
    var distanceMeters: Double
    var durationSeconds: TimeInterval
    var maxSpeedKmh: Int
    var climbMeters: Int
}

// MARK: - Sheet

enum AppSheet: String, Identifiable {
    case routePreview, settings, favorites, multiStop, poiPicker, savePlace, steps, tripSummary, guide
    var id: String { rawValue }
}

// MARK: - Format (Bahasa Indonesia)

enum NavFormat {
    private static let clockFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "id_ID")
        f.dateFormat = "HH:mm"
        return f
    }()

    static func distance(_ meters: Double) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000)
        }
        return "\(max(0, Int(meters))) m"
    }

    static func duration(_ seconds: Double) -> String {
        let mins = max(1, Int(seconds / 60))
        if mins >= 60 {
            return "\(mins / 60) j \(mins % 60) mnt"
        }
        return "\(mins) mnt"
    }

    static func arrivalClock(_ secondsFromNow: Double) -> String {
        clockFormatter.string(from: Date().addingTimeInterval(secondsFromNow))
    }

    static func pace(speedMs: Double) -> String {
        guard speedMs >= 0.35 else { return "--:--" }
        let secPerKm = min(3599, max(120, Int((1000.0 / speedMs).rounded())))
        return String(format: "%d:%02d", secPerKm / 60, secPerKm % 60)
    }

    static func speedLimitLabel(_ setting: Int) -> String {
        if setting < 0 { return "Otomatis (Data Jalan)" }
        if setting == 0 { return "Nonaktif" }
        return "\(setting) km/j"
    }

    static func stripHTML(_ raw: String) -> String {
        guard raw.contains("<") || raw.contains("&") else { return raw.trimmingCharacters(in: .whitespacesAndNewlines) }
        var s = raw
        s = s.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        let entities: [(String, String)] = [
            ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""),
            ("&#39;", "'"), ("&apos;", "'"), ("&nbsp;", " ")
        ]
        for (k, v) in entities { s = s.replacingOccurrences(of: k, with: v) }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func fileSlug(_ title: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_-"))
        let slug = String(title.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" }).prefix(32)
        let result = String(slug)
        return result.isEmpty ? "route" : result
    }
}

// MARK: - Utilitas kecil

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
