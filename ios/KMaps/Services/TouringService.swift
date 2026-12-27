import Foundation
import CoreLocation

/// Cuaca tujuan (Open-Meteo) + POI terdekat (Overpass). Port dari TouringServicesManager.kt.
enum TouringService {
    private static let posix = Locale(identifier: "en_US_POSIX")
    private static let userAgent = "K-Maps/1.0 (+https://github.com/galihnkk/K-MAPS)"

    // MARK: - Cuaca

    static func fetchWeatherSummary(lat: Double, lon: Double) async -> String? {
        let urlStr = String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&current=temperature_2m,weather_code,wind_speed_10m&hourly=precipitation_probability&forecast_hours=3&timezone=auto", locale: posix, lat, lon)
        guard let url = URL(string: urlStr) else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 6
        req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let cur = root["current"] as? [String: Any],
                  let temp = (cur["temperature_2m"] as? NSNumber)?.doubleValue else { return nil }
            let code = (cur["weather_code"] as? NSNumber)?.intValue ?? 0
            let wind = Int(((cur["wind_speed_10m"] as? NSNumber)?.doubleValue ?? 0).rounded())
            var rainPct = 0
            if let hourly = root["hourly"] as? [String: Any],
               let arr = hourly["precipitation_probability"] as? [Any] {
                for item in arr {
                    if let n = item as? NSNumber { rainPct = max(rainPct, n.intValue) }
                }
            }
            let (icon, desc) = weatherCodeInfo(code)
            return String(format: "%@ %.0f°C %@ • Hujan %d%% • Angin %d km/j", locale: posix, icon, temp, desc, rainPct, wind)
        } catch {
            return nil
        }
    }

    private static func weatherCodeInfo(_ code: Int) -> (String, String) {
        switch code {
        case 0: return ("☀️", "Cerah")
        case 1, 2: return ("🌤️", "Cerah Berawan")
        case 3: return ("☁️", "Berawan")
        case 45, 48: return ("🌫️", "Berkabut")
        case 51, 53, 55, 61, 63, 80, 81: return ("🌧️", "Hujan")
        case 65, 82: return ("⛈️", "Hujan Lebat")
        case 95, 96, 99: return ("⛈️", "Badai Petir")
        default: return ("⛅", "Berawan")
        }
    }

    // MARK: - POI terdekat

    static func searchNearbyPois(center: LatLon, category: PoiCategory, radiusM: Int = 3500) async -> [NearbyPoi] {
        let query = String(format: "[out:json][timeout:8];(%@(around:%d,%.5f,%.5f););out center 15;", locale: posix, category.overpassFilter, radiusM, center.lat, center.lon)
        let endpoints = [
            "https://overpass-api.de/api/interpreter",
            "https://overpass.kumi.systems/api/interpreter"
        ]
        for base in endpoints {
            guard var comps = URLComponents(string: base) else { continue }
            comps.queryItems = [URLQueryItem(name: "data", value: query)]
            guard let url = comps.url else { continue }
            var req = URLRequest(url: url)
            req.timeoutInterval = 9
            req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            do {
                let (data, response) = try await URLSession.shared.data(for: req)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                      let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let elements = root["elements"] as? [[String: Any]] else { continue }
                var results: [NearbyPoi] = []
                for el in elements {
                    let centerObj = el["center"] as? [String: Any]
                    let lat = (el["lat"] as? NSNumber)?.doubleValue ?? (centerObj?["lat"] as? NSNumber)?.doubleValue
                    let lon = (el["lon"] as? NSNumber)?.doubleValue ?? (centerObj?["lon"] as? NSNumber)?.doubleValue
                    guard let lat, let lon, abs(lat) <= 90, abs(lon) <= 180 else { continue }
                    let tags = el["tags"] as? [String: Any] ?? [:]
                    let nameTag = (tags["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    let brandTag = (tags["brand"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    let name = !nameTag.isEmpty ? nameTag : (!brandTag.isEmpty ? brandTag : category.label)
                    let pt = LatLon(lat: lat, lon: lon)
                    results.append(NearbyPoi(name: name, category: category, location: pt, distanceMeters: center.distance(to: pt)))
                }
                return Array(results.sorted { $0.distanceMeters < $1.distanceMeters }.prefix(12))
            } catch {
                continue
            }
        }
        return []
    }
}

/// Perekam jejak perjalanan + ekspor GPX kompatibel Strava. Hanya dipanggil dari main thread.
final class TripRecorder {
    private(set) var isRecording = false
    private var points: [RecordedTrackPoint] = []
    private var startDate: Date?
    private var endDate: Date?
    private var totalDistM = 0.0
    private var maxSpeedKmh = 0
    private var totalClimbM = 0.0
    private var lastRefEleM = Double.nan

    func start() {
        points.removeAll()
        totalDistM = 0
        maxSpeedKmh = 0
        totalClimbM = 0
        lastRefEleM = .nan
        startDate = Date()
        endDate = nil
        isRecording = true
    }

    @discardableResult
    func stop() -> TripSummary {
        isRecording = false
        endDate = Date()
        return summary()
    }

    func summary() -> TripSummary {
        let now = endDate ?? Date()
        let dur = startDate.map { max(0, now.timeIntervalSince($0)) } ?? 0
        return TripSummary(
            pointCount: points.count,
            distanceMeters: totalDistM,
            durationSeconds: dur,
            maxSpeedKmh: maxSpeedKmh,
            climbMeters: Int(totalClimbM.rounded())
        )
    }

    func onLocation(_ location: CLLocation) {
        guard isRecording else { return }
        let speedMs = max(0, location.speed)
        let speedKmh = Int((speedMs * 3.6).rounded())
        let rawAlt = location.altitude
        let ele: Double = (location.verticalAccuracy >= 0 && rawAlt != 0) ? rawAlt : .nan
        if speedKmh > maxSpeedKmh { maxSpeedKmh = speedKmh }

        let newCoord = LatLon(location.coordinate)
        if let prev = points.last {
            let dist = LatLon(lat: prev.lat, lon: prev.lon).distance(to: newCoord)
            if dist < 8.0 { return }
            totalDistM += dist
        }
        if !ele.isNaN {
            if lastRefEleM.isNaN {
                lastRefEleM = ele
            } else {
                let diff = ele - lastRefEleM
                if diff >= 2.0 && diff <= 45.0 {
                    totalClimbM += diff
                    lastRefEleM = ele
                } else if diff <= -2.0 && diff >= -45.0 {
                    lastRefEleM = ele
                } else if abs(diff) > 45.0 {
                    // Reset baseline saat lompatan altitude GPS besar agar tanjakan tidak menggelembung.
                    lastRefEleM = ele
                }
            }
        }
        points.append(RecordedTrackPoint(lat: location.coordinate.latitude, lon: location.coordinate.longitude, eleM: ele, timestamp: Date()))
    }

    func exportRecordedGpx(title: String) -> String? {
        guard points.count >= 2 else { return nil }
        let iso = DateFormatter()
        iso.locale = Locale(identifier: "en_US_POSIX")
        iso.timeZone = TimeZone(identifier: "UTC")
        iso.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawTitle = cleanTitle.isEmpty ? "Rekaman Perjalanan" : cleanTitle
        let safeTitle = rawTitle.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
        let posix = Locale(identifier: "en_US_POSIX")
        var sb = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        sb += "<gpx version=\"1.1\" creator=\"K-Maps v1.0\" xmlns=\"http://www.topografix.com/GPX/1/1\">\n"
        sb += "  <metadata><name>\(safeTitle)</name></metadata>\n"
        sb += "  <trk>\n    <name>\(safeTitle)</name>\n    <trkseg>\n"
        for p in points {
            sb += String(format: "      <trkpt lat=\"%.6f\" lon=\"%.6f\">", locale: posix, p.lat, p.lon)
            if !p.eleM.isNaN {
                sb += String(format: "<ele>%.1f</ele>", locale: posix, p.eleM)
            }
            sb += "<time>\(iso.string(from: p.timestamp))</time>"
            sb += "</trkpt>\n"
        }
        sb += "    </trkseg>\n  </trk>\n</gpx>\n"
        return sb
    }
}
