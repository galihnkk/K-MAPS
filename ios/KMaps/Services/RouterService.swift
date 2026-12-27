import Foundation

/// Pencarian tempat (Photon + Nominatim) dan perutean (Valhalla + OSRM fallback).
/// Port langsung dari OsmRouter.kt Android.
final class RouterService {
    static let userAgent = "K-Maps/1.0 (+https://github.com/galihnkk/K-MAPS)"

    // MARK: - HTTP helper

    private func requestJSON(_ request: URLRequest) async -> (Any?, Int)? {
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard (200...299).contains(status) else { return (nil, status) }
            let json = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            return (json, status)
        } catch {
            return nil
        }
    }

    private func makeRequest(url: URL, timeout: TimeInterval, userAgent: String = RouterService.userAgent) -> URLRequest {
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = timeout
        req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        return req
    }

    private func url(_ base: String, query: [URLQueryItem]) -> URL? {
        var comps = URLComponents(string: base)
        comps?.queryItems = query
        return comps?.url
    }

    private func optString(_ any: Any?) -> String {
        if let s = any as? String { return s }
        return ""
    }

    private func optDouble(_ any: Any?) -> Double? {
        if let n = any as? NSNumber { return n.doubleValue }
        if let s = any as? String { return Double(s) }
        return nil
    }

    private func optInt(_ any: Any?) -> Int? {
        if let n = any as? NSNumber { return n.intValue }
        if let s = any as? String { return Int(s) }
        return nil
    }

    // MARK: - Pencarian tempat

    /// Saran pencarian ala Google Maps: Photon (bias lokasi) lalu Nominatim (Indonesia dulu).
    func searchSuggestions(query: String, bias: LatLon?, limit: Int = 6) async -> [PlaceSuggestion] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        var results: [PlaceSuggestion] = []

        // 1. Photon
        var photonItems = [URLQueryItem(name: "q", value: q), URLQueryItem(name: "limit", value: String(limit))]
        if let bias {
            photonItems.append(URLQueryItem(name: "lat", value: String(bias.lat)))
            photonItems.append(URLQueryItem(name: "lon", value: String(bias.lon)))
        }
        if let u = url("https://photon.komoot.io/api/", query: photonItems),
           let (json, _) = await requestJSON(makeRequest(url: u, timeout: 6)),
           let root = json as? [String: Any],
           let features = root["features"] as? [[String: Any]] {
            for f in features {
                guard let geometry = f["geometry"] as? [String: Any],
                      let coords = geometry["coordinates"] as? [Any],
                      coords.count >= 2,
                      let lon = optDouble(coords[0]),
                      let lat = optDouble(coords[1]) else { continue }
                let pt = LatLon(lat: lat, lon: lon)
                let props = f["properties"] as? [String: Any] ?? [:]
                let nameCandidate = optString(props["name"]).trimmingCharacters(in: .whitespacesAndNewlines)
                let street = optString(props["street"]).trimmingCharacters(in: .whitespacesAndNewlines)
                let name = !nameCandidate.isEmpty ? nameCandidate : (!street.isEmpty ? street : q)
                var parts: [String] = []
                let candidates: [String] = [
                    street != name ? street : "",
                    optString(props["district"]), optString(props["city"]),
                    optString(props["county"]), optString(props["state"]), optString(props["country"])
                ]
                for c in candidates {
                    let t = c.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty && !parts.contains(t) { parts.append(t) }
                }
                let sub = parts.isEmpty ? String(format: "%.5f, %.5f", lat, lon) : parts.joined(separator: ", ")
                results.append(PlaceSuggestion(name: name, subtitle: sub, location: pt, distanceMeters: bias.map { $0.distance(to: pt) }))
            }
        }
        if !results.isEmpty { return results }

        // 2. Nominatim fallback
        for country in ["id", ""] {
            var items = [
                URLQueryItem(name: "format", value: "json"),
                URLQueryItem(name: "limit", value: String(limit)),
                URLQueryItem(name: "q", value: q)
            ]
            if !country.isEmpty { items.insert(URLQueryItem(name: "countrycodes", value: country), at: 1) }
            guard let u = url("https://nominatim.openstreetmap.org/search", query: items),
                  let (json, _) = await requestJSON(makeRequest(url: u, timeout: 8)),
                  let arr = json as? [[String: Any]] else { continue }
            for item in arr {
                guard let lat = optDouble(item["lat"]), let lon = optDouble(item["lon"]) else { continue }
                let pt = LatLon(lat: lat, lon: lon)
                let full = optString(item["display_name"])
                let safeFull = full.isEmpty ? q : full
                let parts = safeFull.split(separator: ",", maxSplits: 1, omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                let name = parts.first ?? safeFull
                let sub = parts.count > 1 ? parts[1] : ""
                results.append(PlaceSuggestion(name: name, subtitle: sub, location: pt, distanceMeters: bias.map { $0.distance(to: pt) }))
            }
            if !results.isEmpty { break }
        }
        return results
    }

    // MARK: - Perutean

    func fetchRoutes(start: LatLon, end: LatLon, mode: VehicleMode, avoidTolls: Bool, viaPoints: [LatLon] = []) async -> [RouteResult] {
        let valhalla = await tryFetchValhalla(start: start, end: end, mode: mode, avoidTolls: avoidTolls, viaPoints: viaPoints)
        if !valhalla.isEmpty { return valhalla }
        if let osrm = await tryFetchOsrm(start: start, end: end, mode: mode, viaPoints: viaPoints) {
            return [osrm]
        }
        return []
    }

    private func tryFetchValhalla(start: LatLon, end: LatLon, mode: VehicleMode, avoidTolls: Bool, viaPoints: [LatLon]) async -> [RouteResult] {
        var costingOptions: [String: Any] = [:]
        switch mode {
        case .car:
            if avoidTolls {
                costingOptions["auto"] = ["use_tolls": 0.0, "toll_booth_penalty": 3600.0, "use_highways": 0.35]
            } else {
                costingOptions["auto"] = ["use_tolls": 0.85, "use_highways": 1.0]
            }
        case .motorcycle:
            // Motor di Indonesia wajib menghindari tol & jalan ekspres.
            costingOptions["motor_scooter"] = ["use_tolls": 0.0, "use_highways": 0.0, "use_primary": 0.7, "top_speed": 70]
        case .bike:
            costingOptions["bicycle"] = ["bicycle_type": "Hybrid", "cycling_speed": 20.0, "use_roads": 0.45, "use_hills": 0.5, "avoid_bad_surfaces": 0.4]
        case .walk:
            costingOptions["pedestrian"] = ["walking_speed": 5.1, "use_ferry": 0.0]
        case .hike:
            costingOptions["pedestrian"] = ["walking_speed": 3.6, "use_tracks": 1.0, "use_hills": 0.85, "use_ferry": 0.0]
        case .bus:
            costingOptions["bus"] = ["use_tolls": avoidTolls ? 0.0 : 0.3, "use_highways": 0.6]
        }

        let allPts = [start] + viaPoints + [end]
        var locations: [[String: Any]] = []
        for (i, p) in allPts.enumerated() {
            var d: [String: Any] = ["lat": p.lat, "lon": p.lon]
            if i > 0 && i < allPts.count - 1 { d["type"] = "break" }
            locations.append(d)
        }
        let body: [String: Any] = [
            "locations": locations,
            "costing": mode.valhallaCosting,
            "costing_options": costingOptions,
            "alternates": viaPoints.isEmpty ? 1 : 0,
            "directions_options": ["units": "kilometers", "language": "id-ID"]
        ]
        guard let bodyData = try? JSONSerialization.data(withJSONObject: body, options: []),
              let u = URL(string: "https://valhalla1.openstreetmap.de/route") else { return [] }
        var req = URLRequest(url: u)
        req.httpMethod = "POST"
        req.timeoutInterval = 12
        req.httpBody = bodyData
        req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.setValue("K-MapsCompanion/5.0 (iOS)", forHTTPHeaderField: "User-Agent")

        guard let (json, _) = await requestJSON(req),
              let root = json as? [String: Any] else { return [] }

        var out: [RouteResult] = []
        let mainLabel = (avoidTolls || mode == .motorcycle) ? "Tanpa Tol" : "Rute Utama"
        if let trip = root["trip"] as? [String: Any],
           let parsed = parseValhallaTrip(trip: trip, mode: mode, label: mainLabel) {
            out.append(parsed)
        }
        if let alts = root["alternates"] as? [[String: Any]] {
            for (i, alt) in alts.enumerated() {
                if let trip = alt["trip"] as? [String: Any],
                   let parsed = parseValhallaTrip(trip: trip, mode: mode, label: "Alternatif \(i + 1)") {
                    out.append(parsed)
                }
            }
        }
        return out
    }

    private func parseValhallaTrip(trip: [String: Any], mode: VehicleMode, label: String) -> RouteResult? {
        guard let legs = trip["legs"] as? [[String: Any]], !legs.isEmpty else { return nil }
        var geometry: [LatLon] = []
        var steps: [NavStep] = []

        for (legIdx, leg) in legs.enumerated() {
            let shapeStr = optString(leg["shape"])
            if shapeStr.isEmpty { continue }
            let legGeom = Self.decodePolyline6(shapeStr)
            if legGeom.count < 2 { continue }

            let offset = geometry.isEmpty ? 0 : geometry.count - 1
            if geometry.isEmpty {
                geometry.append(contentsOf: legGeom)
            } else {
                geometry.append(contentsOf: legGeom.dropFirst())
            }

            if let maneuvers = leg["maneuvers"] as? [[String: Any]] {
                for m in maneuvers {
                    let typeCode = optInt(m["type"]) ?? 8
                    let localIdx = (optInt(m["begin_shape_index"]) ?? 0).clamped(to: 0...(legGeom.count - 1))
                    let globalIdx = (offset + localIdx).clamped(to: 0...(max(0, geometry.count - 1)))
                    var street = ""
                    if let names = m["street_names"] as? [Any], let first = names.first {
                        street = optString(first)
                    }
                    let mappedMan = Self.mapValhallaManeuver(typeCode)
                    if mappedMan == "arrive" && legIdx < legs.count - 1 { continue }
                    var instruction = NavFormat.stripHTML(optString(m["instruction"]))
                    if instruction.isEmpty { instruction = Self.buildIndonesianInstruction(maneuver: mappedMan, street: street) }
                    guard geometry.indices.contains(globalIdx) else { continue }
                    steps.append(NavStep(
                        maneuver: mappedMan,
                        streetName: street,
                        instruction: instruction,
                        location: geometry[globalIdx],
                        shapeIndex: globalIdx,
                        distanceMeters: (optDouble(m["length"]) ?? 0) * 1000.0,
                        durationSeconds: optDouble(m["time"]) ?? 0
                    ))
                }
            }
        }
        guard geometry.count >= 2 else { return nil }
        let cumulative = Self.buildCumulativeMeters(geometry)
        let summary = trip["summary"] as? [String: Any] ?? [:]
        let totalDist = (optDouble(summary["length"]) ?? 0) * 1000.0
        let totalDur = optDouble(summary["time"]) ?? 0
        return RouteResult(
            mode: mode,
            geometry: geometry,
            cumulativeMeters: cumulative,
            steps: steps,
            totalDistanceMeters: totalDist > 0 ? totalDist : (cumulative.last ?? 0),
            totalDurationSeconds: totalDur,
            summaryLabel: label,
            engineUsed: "Valhalla"
        )
    }

    private func tryFetchOsrm(start: LatLon, end: LatLon, mode: VehicleMode, viaPoints: [LatLon]) async -> RouteResult? {
        let allPts = [start] + viaPoints + [end]
        let coordsPath = allPts.map { "\($0.lon),\($0.lat)" }.joined(separator: ";")
        let urlStr = "https://router.project-osrm.org/route/v1/\(mode.osrmProfile)/\(coordsPath)?steps=true&geometries=geojson&overview=full"
        guard let u = URL(string: urlStr),
              let (json, _) = await requestJSON(makeRequest(url: u, timeout: 10)),
              let root = json as? [String: Any],
              optString(root["code"]) == "Ok",
              let routes = root["routes"] as? [[String: Any]],
              let route = routes.first,
              let geomObj = route["geometry"] as? [String: Any],
              let coordsJson = geomObj["coordinates"] as? [[Any]] else { return nil }

        var geometry: [LatLon] = []
        for pt in coordsJson {
            guard pt.count >= 2, let lon = optDouble(pt[0]), let lat = optDouble(pt[1]) else { continue }
            geometry.append(LatLon(lat: lat, lon: lon))
        }
        guard geometry.count >= 2 else { return nil }
        let cumulative = Self.buildCumulativeMeters(geometry)

        var steps: [NavStep] = []
        if let legs = route["legs"] as? [[String: Any]] {
            for (legIdx, leg) in legs.enumerated() {
                guard let stepsJson = leg["steps"] as? [[String: Any]] else { continue }
                for s in stepsJson {
                    guard let man = s["maneuver"] as? [String: Any],
                          let loc = man["location"] as? [Any], loc.count >= 2,
                          let lat = optDouble(loc[1]), let lon = optDouble(loc[0]) else { continue }
                    let pt = LatLon(lat: lat, lon: lon)
                    let maneuver = Self.mapOsrmManeuver(type: optString(man["type"]), modifier: optString(man["modifier"]))
                    if maneuver == "arrive" && legIdx < legs.count - 1 { continue }
                    let street = optString(s["name"])
                    let (idx, _) = Self.findClosestPoint(pt, route: geometry)
                    steps.append(NavStep(
                        maneuver: maneuver,
                        streetName: street,
                        instruction: Self.buildIndonesianInstruction(maneuver: maneuver, street: street),
                        location: pt,
                        shapeIndex: idx,
                        distanceMeters: optDouble(s["distance"]) ?? 0,
                        durationSeconds: optDouble(s["duration"]) ?? 0
                    ))
                }
            }
        }
        return RouteResult(
            mode: mode,
            geometry: geometry,
            cumulativeMeters: cumulative,
            steps: steps,
            totalDistanceMeters: optDouble(route["distance"]) ?? (cumulative.last ?? 0),
            totalDurationSeconds: optDouble(route["duration"]) ?? 0,
            summaryLabel: "Rute OSRM",
            engineUsed: "OSRM"
        )
    }

    // MARK: - Polyline & geometri

    /// Decode polyline dengan presisi 1e-6 (format shape Valhalla).
    static func decodePolyline6(_ encoded: String) -> [LatLon] {
        var poly: [LatLon] = []
        let chars = Array(encoded.utf8)
        var index = 0
        let len = chars.count
        var lat: Int = 0
        var lng: Int = 0

        while index < len {
            var b: Int
            var shift = 0
            var result = 0
            repeat {
                guard index < len else { return poly }
                b = Int(chars[index]) - 63
                index += 1
                result |= (b & 0x1f) << shift
                shift += 5
            } while b >= 0x20 && index < len
            let dLat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1)
            lat += dLat

            shift = 0
            result = 0
            repeat {
                guard index < len else { return poly }
                b = Int(chars[index]) - 63
                index += 1
                result |= (b & 0x1f) << shift
                shift += 5
            } while b >= 0x20 && index < len
            let dLng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1)
            lng += dLng
            poly.append(LatLon(lat: Double(lat) / 1e6, lon: Double(lng) / 1e6))
        }
        return poly
    }

    static func buildCumulativeMeters(_ geometry: [LatLon]) -> [Double] {
        var arr = [Double](repeating: 0, count: geometry.count)
        var acc = 0.0
        if geometry.count > 1 {
            for i in 1..<geometry.count {
                acc += geometry[i - 1].distance(to: geometry[i])
                arr[i] = acc
            }
        }
        return arr
    }

    static func findClosestPoint(_ userPos: LatLon, route: [LatLon]) -> (index: Int, distance: Double) {
        var closestIdx = 0
        var minD = Double.greatestFiniteMagnitude
        for (i, pt) in route.enumerated() {
            let d = userPos.distance(to: pt)
            if d < minD {
                minD = d
                closestIdx = i
            }
        }
        return (closestIdx, minD)
    }

    static func bearingDegrees(from: LatLon, to: LatLon) -> Double {
        from.bearing(to: to)
    }

    // MARK: - Manuver & instruksi

    static func mapValhallaManeuver(_ type: Int) -> String {
        switch type {
        case 4, 5, 6: return "arrive"
        case 9, 18, 20, 23: return "slight-right"
        case 10: return "turn-right"
        case 11: return "sharp-right"
        case 12, 13: return "uturn"
        case 14: return "sharp-left"
        case 15: return "turn-left"
        case 16, 19, 21, 24: return "slight-left"
        case 26, 27: return "roundabout"
        default: return "straight"
        }
    }

    static func mapOsrmManeuver(type: String, modifier: String) -> String {
        if type == "arrive" { return "arrive" }
        if type == "roundabout" || type == "rotary" { return "roundabout" }
        switch modifier {
        case "left": return "turn-left"
        case "right": return "turn-right"
        case "sharp left": return "sharp-left"
        case "sharp right": return "sharp-right"
        case "slight left": return "slight-left"
        case "slight right": return "slight-right"
        case "uturn": return "uturn"
        default: return "straight"
        }
    }

    static func buildIndonesianInstruction(maneuver: String, street: String) -> String {
        let action: String
        switch maneuver {
        case "turn-left": action = "Belok kiri"
        case "turn-right": action = "Belok kanan"
        case "sharp-left": action = "Belok tajam ke kiri"
        case "sharp-right": action = "Belok tajam ke kanan"
        case "slight-left": action = "Ambil serong kiri"
        case "slight-right": action = "Ambil serong kanan"
        case "uturn": action = "Putar balik"
        case "roundabout": action = "Masuk bundaran"
        case "arrive": action = "Anda telah tiba di tujuan"
        default: action = "Lurus terus"
        }
        let s = street.trimmingCharacters(in: .whitespacesAndNewlines)
        if !s.isEmpty && maneuver != "arrive" { return "\(action) ke \(s)" }
        return action
    }
}
