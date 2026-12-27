import Foundation

/// GPX import/export, elevasi Open-Meteo, profil ClimbPro, waypoint, dan Heading Back.
/// Port dari GpxAndElevationManager.kt Android.
enum GpxService {
    static let profileBins = 20
    private static let posix = Locale(identifier: "en_US_POSIX")

    private static func f(_ format: String, _ args: CVarArg...) -> String {
        String(format: format, locale: posix, arguments: args)
    }

    // MARK: - Parsing GPX

    static func parseGpx(data: Data, fallbackName: String, targetMode: VehicleMode = .hike) -> RouteResult? {
        let delegate = GPXParserDelegate()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() else { return nil }

        let trackPts = delegate.trackPts
        let trackEles = delegate.trackEles
        guard trackPts.count >= 2 else { return nil }

        // Downsample jejak sangat padat (> 1500 titik).
        let stride = max(1, trackPts.count / 1200)
        var geom: [LatLon] = []
        var eles: [Double] = []
        var i = 0
        while i < trackPts.count {
            geom.append(trackPts[i])
            eles.append(trackEles[i])
            i += stride
        }
        if geom.last != trackPts.last, let lp = trackPts.last, let le = trackEles.last {
            geom.append(lp)
            eles.append(le)
        }

        let cum = RouterService.buildCumulativeMeters(geom)
        let totalDist = cum.last ?? 0
        var eleArray = eles
        let hasValidEle = eleArray.contains { !$0.isNaN }
        if hasValidEle { fillMissingElevations(&eleArray) }

        let projectedWps = projectWaypoints(delegate.rawWaypoints, geom: geom, eles: eleArray, hasEle: hasValidEle)
        let label = delegate.trackName.isEmpty ? fallbackName : delegate.trackName
        let steps = generateTrailTurnSteps(geom: geom, cum: cum, destLabel: label)
        let totalClimb = hasValidEle ? computeTotalClimb(eleArray) : 0
        let durationSec: Double
        switch targetMode {
        case .motorcycle: durationSec = totalDist / 13.3
        case .car: durationSec = totalDist / 15.0
        case .bike: durationSec = (totalDist / 5.2) + (totalClimb / 450.0) * 1800.0
        case .walk: durationSec = totalDist / 1.3
        default: durationSec = (totalDist / 0.97) + (totalClimb / 600.0) * 3600.0
        }

        var cleanFallback = fallbackName
        for suffix in [".gpx", ".GPX"] where cleanFallback.hasSuffix(suffix) {
            cleanFallback.removeLast(suffix.count)
        }
        let summaryName = delegate.trackName.isEmpty ? cleanFallback : delegate.trackName
        return RouteResult(
            mode: targetMode,
            geometry: geom,
            cumulativeMeters: cum,
            steps: steps,
            totalDistanceMeters: totalDist,
            totalDurationSeconds: durationSec,
            summaryLabel: "GPX: \(summaryName)",
            engineUsed: "GPX Trail",
            elevations: hasValidEle ? eleArray : [],
            waypoints: projectedWps
        )
    }

    // MARK: - Ekspor GPX

    static func exportRouteToGpx(route: RouteResult, title: String) -> String {
        let rawTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeTitle = escapeXml(rawTitle.isEmpty ? "K-Maps Route" : rawTitle)
        var sb = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        sb += "<gpx version=\"1.1\" creator=\"K-Maps v1.0\" xmlns=\"http://www.topografix.com/GPX/1/1\">\n"
        sb += "  <metadata><name>\(safeTitle)</name></metadata>\n"
        for wp in route.waypoints {
            sb += "  <wpt lat=\"\(f("%.6f", wp.location.lat))\" lon=\"\(f("%.6f", wp.location.lon))\">"
            if !wp.elevationM.isNaN { sb += "<ele>\(f("%.1f", wp.elevationM))</ele>" }
            sb += "<name>\(escapeXml(wp.name))</name></wpt>\n"
        }
        sb += "  <trk>\n    <name>\(safeTitle)</name>\n    <trkseg>\n"
        let hasEle = route.elevations.count == route.geometry.count
        for (idx, pt) in route.geometry.enumerated() {
            sb += "      <trkpt lat=\"\(f("%.6f", pt.lat))\" lon=\"\(f("%.6f", pt.lon))\">"
            if hasEle && !route.elevations[idx].isNaN {
                sb += "<ele>\(f("%.1f", route.elevations[idx]))</ele>"
            }
            sb += "</trkpt>\n"
        }
        sb += "    </trkseg>\n  </trk>\n</gpx>\n"
        return sb
    }

    private static func escapeXml(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    // MARK: - Elevasi Open-Meteo

    static func enrichRouteWithElevation(_ route: RouteResult) async -> RouteResult {
        if route.elevations.count == route.geometry.count && !route.elevations.isEmpty {
            var copy = route
            if copy.waypoints.isEmpty {
                copy.waypoints = autoDetectSummitWaypoint(geom: copy.geometry, eles: copy.elevations)
            }
            return copy
        }
        let geom = route.geometry
        guard geom.count >= 2 else { return route }

        let sampleCount = min(75, geom.count)
        var sampleIndices: [Int] = []
        for i in 0..<sampleCount {
            let idx = sampleCount == 1 ? 0 : Int((Double(i) / Double(sampleCount - 1) * Double(geom.count - 1)).rounded())
            sampleIndices.append(idx.clamped(to: 0...(geom.count - 1)))
        }
        let lats = sampleIndices.map { f("%.5f", geom[$0].lat) }.joined(separator: ",")
        let lons = sampleIndices.map { f("%.5f", geom[$0].lon) }.joined(separator: ",")
        guard let url = URL(string: "https://api.open-meteo.com/v1/elevation?latitude=\(lats)&longitude=\(lons)") else { return route }
        var req = URLRequest(url: url)
        req.timeoutInterval = 6
        req.setValue("K-Maps/1.0 (+https://github.com/galihnkk/K-MAPS)", forHTTPHeaderField: "User-Agent")
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        var sampled = [Double](repeating: .nan, count: sampleCount)
        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let arr = root["elevation"] as? [Any], arr.count == sampleCount else { return route }
            for i in 0..<sampleCount {
                if let n = arr[i] as? NSNumber { sampled[i] = n.doubleValue }
            }
        } catch {
            return route
        }
        if sampled.allSatisfy({ $0.isNaN }) { return route }
        fillMissingElevations(&sampled)

        var fullEle = [Double](repeating: 0, count: geom.count)
        if sampleCount >= 2 {
            for s in 0..<(sampleCount - 1) {
                let idx0 = sampleIndices[s]
                let idx1 = sampleIndices[s + 1]
                let e0 = sampled[s]
                let e1 = sampled[s + 1]
                let span = max(1, idx1 - idx0)
                if idx0 <= idx1 {
                    for k in idx0...idx1 {
                        let t = Double(k - idx0) / Double(span)
                        fullEle[k] = e0 + (e1 - e0) * t
                    }
                }
            }
        }
        fullEle[geom.count - 1] = sampled[sampleCount - 1]

        var copy = route
        copy.elevations = fullEle
        if copy.waypoints.isEmpty {
            copy.waypoints = autoDetectSummitWaypoint(geom: geom, eles: fullEle)
        }
        return copy
    }

    // MARK: - Heading Back

    static func buildHeadingBackRoute(original: RouteResult, currentClosestIdx: Int) -> RouteResult {
        guard original.geometry.count >= 2 else { return original }
        let lastIndex = original.geometry.count - 1
        let sliceEnd = currentClosestIdx.clamped(to: 1...lastIndex)
        let revGeom = Array(original.geometry[0...sliceEnd].reversed())
        let cum = RouterService.buildCumulativeMeters(revGeom)
        let totalDist = cum.last ?? 0

        var revEles: [Double] = []
        if original.elevations.count == original.geometry.count {
            revEles = (0..<revGeom.count).map { original.elevations[sliceEnd - $0] }
        }

        var revWps: [RouteWaypoint] = []
        for wp in original.waypoints where wp.shapeIndex >= 1 && wp.shapeIndex < sliceEnd {
            var copy = wp
            copy.shapeIndex = sliceEnd - wp.shapeIndex
            revWps.append(copy)
        }
        if let startLoc = revGeom.last {
            revWps.append(RouteWaypoint(
                name: "Start",
                location: startLoc,
                elevationM: revEles.last ?? .nan,
                shapeIndex: revGeom.count - 1
            ))
        }
        revWps.sort { $0.shapeIndex < $1.shapeIndex }

        let steps = generateTrailTurnSteps(geom: revGeom, cum: cum, destLabel: "Start")
        let speedMs: Double
        switch original.mode {
        case .hike: speedMs = 1.05
        case .walk: speedMs = 1.25
        case .bike: speedMs = 5.2
        case .motorcycle: speedMs = 13.3
        default: speedMs = 12.0
        }
        return RouteResult(
            mode: original.mode,
            geometry: revGeom,
            cumulativeMeters: cum,
            steps: steps,
            totalDistanceMeters: totalDist,
            totalDurationSeconds: speedMs > 0 ? totalDist / speedMs : totalDist,
            summaryLabel: "Heading back → Start",
            engineUsed: original.engineUsed,
            elevations: revEles,
            waypoints: revWps,
            isHeadingBack: true
        )
    }

    // MARK: - Profil elevasi di depan

    static func computeElevationAhead(route: RouteResult, closestIdx: Int) -> ElevationAheadInfo {
        let eles = route.elevations
        let cum = route.cumulativeMeters
        guard eles.count == route.geometry.count, eles.count >= 2, cum.count == eles.count else {
            return ElevationAheadInfo(climbAheadM: 0, descentAheadM: 0, currentEleM: 0, hasElevation: false, bins: [])
        }
        let startIdx = closestIdx.clamped(to: 0...(eles.count - 1))
        var climb = 0.0
        var descent = 0.0
        var refEle = eles[startIdx]
        if startIdx + 1 <= eles.count - 1 {
            for i in (startIdx + 1)..<eles.count {
                let diff = eles[i] - refEle
                if diff >= 1.5 {
                    climb += diff
                    refEle = eles[i]
                } else if diff <= -1.5 {
                    descent += -diff
                    refEle = eles[i]
                }
            }
        }

        let startDist = cum[startIdx]
        let totalDist = cum.last ?? startDist
        let remaining = max(1.0, totalDist - startDist)
        let windowDist = min(remaining, 5000.0)

        var binEles = [Double](repeating: 0, count: profileBins)
        var cursor = startIdx
        for b in 0..<profileBins {
            let targetD = startDist + (windowDist * Double(b) / Double(max(1, profileBins - 1)))
            while cursor < cum.count - 1 && cum[cursor] < targetD { cursor += 1 }
            binEles[b] = eles[cursor]
        }

        let minEle = binEles.min() ?? eles[startIdx]
        let maxEle = binEles.max() ?? eles[startIdx]
        let spanEle = max(15.0, maxEle - minEle)
        let stepDist = max(10.0, windowDist / Double(max(1, profileBins - 1)))

        var outBins = [Int](repeating: 0, count: profileBins * 2)
        for b in 0..<profileBins {
            let hPct = Int((((binEles[b] - minEle) / spanEle) * 82.0 + 14.0).rounded()).clamped(to: 8...100)
            let prevE = b > 0 ? binEles[b - 1] : binEles[b]
            let nextE = b < profileBins - 1 ? binEles[b + 1] : binEles[b]
            let localDist = (b == 0 || b == profileBins - 1) ? stepDist : stepDist * 2.0
            let gradePct = ((nextE - prevE) / localDist) * 100.0
            let gradeCode: Int
            if gradePct < 2.0 { gradeCode = 1 }
            else if gradePct < 6.0 { gradeCode = 2 }
            else if gradePct < 11.0 { gradeCode = 3 }
            else { gradeCode = 4 }
            outBins[b * 2] = hPct
            outBins[b * 2 + 1] = gradeCode
        }
        return ElevationAheadInfo(
            climbAheadM: Int(climb.rounded()),
            descentAheadM: Int(descent.rounded()),
            currentEleM: Int(eles[startIdx].rounded()),
            hasElevation: true,
            bins: outBins
        )
    }

    static func computeNextWaypoint(route: RouteResult, closestIdx: Int) -> NextWaypointInfo? {
        guard !route.waypoints.isEmpty else { return nil }
        let cum = route.cumulativeMeters
        let eles = route.elevations
        let safeIdx = closestIdx.clamped(to: 0...(max(0, route.geometry.count - 1)))
        let curDist = cum[safe: safeIdx] ?? 0
        guard let wp = route.waypoints.first(where: { $0.shapeIndex > safeIdx + 2 }),
              let wpCum = cum[safe: wp.shapeIndex] else { return nil }
        let wpDist = max(0, wpCum - curDist)
        var climbToWp = 0.0
        if eles.count == route.geometry.count, wp.shapeIndex > safeIdx, wp.shapeIndex < eles.count {
            var ref = eles[safeIdx]
            if safeIdx + 1 <= wp.shapeIndex {
                for i in (safeIdx + 1)...wp.shapeIndex {
                    let diff = eles[i] - ref
                    if diff >= 1.5 {
                        climbToWp += diff
                        ref = eles[i]
                    } else if diff <= -1.5 {
                        ref = eles[i]
                    }
                }
            }
        }
        return NextWaypointInfo(name: wp.name, distanceM: Int(wpDist.rounded()), climbM: Int(climbToWp.rounded()))
    }

    // MARK: - Helper internal

    private static func fillMissingElevations(_ arr: inout [Double]) {
        var lastValid = arr.first(where: { !$0.isNaN }) ?? 0.0
        for i in arr.indices {
            if arr[i].isNaN {
                arr[i] = lastValid
            } else {
                lastValid = arr[i]
            }
        }
    }

    private static func computeTotalClimb(_ eles: [Double]) -> Double {
        guard eles.count >= 2 else { return 0 }
        var climb = 0.0
        var ref = eles[0]
        for i in 1..<eles.count {
            let d = eles[i] - ref
            if d >= 1.5 {
                climb += d
                ref = eles[i]
            } else if d <= -1.5 {
                ref = eles[i]
            }
        }
        return climb
    }

    private static func projectWaypoints(_ raw: [RouteWaypoint], geom: [LatLon], eles: [Double], hasEle: Bool) -> [RouteWaypoint] {
        var out: [RouteWaypoint] = []
        for wp in raw {
            let (idx, dist) = RouterService.findClosestPoint(wp.location, route: geom)
            if dist <= 350.0 {
                var copy = wp
                copy.shapeIndex = idx
                if copy.elevationM.isNaN {
                    copy.elevationM = (hasEle && eles.indices.contains(idx)) ? eles[idx] : .nan
                }
                out.append(copy)
            }
        }
        if out.isEmpty && hasEle {
            out.append(contentsOf: autoDetectSummitWaypoint(geom: geom, eles: eles))
        }
        return out.sorted { $0.shapeIndex < $1.shapeIndex }
    }

    private static func autoDetectSummitWaypoint(geom: [LatLon], eles: [Double]) -> [RouteWaypoint] {
        guard geom.count >= 4, eles.count == geom.count else { return [] }
        var maxIdx = 0
        var maxEle = eles[0]
        var minEle = eles[0]
        for i in eles.indices {
            if eles[i] > maxEle {
                maxEle = eles[i]
                maxIdx = i
            }
            if eles[i] < minEle { minEle = eles[i] }
        }
        if maxEle - minEle < 40.0 || maxIdx <= 2 { return [] }
        return [RouteWaypoint(name: "Summit", location: geom[maxIdx], elevationM: maxEle, shapeIndex: maxIdx)]
    }

    /// Mensintesis belokan dari geometri GPX / jalur balik dengan menganalisis perubahan bearing tiap ~35 m.
    private static func generateTrailTurnSteps(geom: [LatLon], cum: [Double], destLabel: String) -> [NavStep] {
        guard let first = geom.first, let last = geom.last else { return [] }
        var steps: [NavStep] = [
            NavStep(
                maneuver: "straight",
                streetName: destLabel,
                instruction: "Ikuti jalur menuju \(destLabel)",
                location: first,
                shapeIndex: 0,
                distanceMeters: 0,
                durationSeconds: 0
            )
        ]
        var lastStepCum = 0.0
        if geom.count > 4 {
            for i in 2..<(geom.count - 2) {
                if cum[i] - lastStepCum < 65.0 { continue }
                var backIdx = i - 1
                while backIdx > 0 && cum[i] - cum[backIdx] < 25.0 { backIdx -= 1 }
                var fwdIdx = i + 1
                while fwdIdx < geom.count - 1 && cum[fwdIdx] - cum[i] < 25.0 { fwdIdx += 1 }
                let bIn = RouterService.bearingDegrees(from: geom[backIdx], to: geom[i])
                let bOut = RouterService.bearingDegrees(from: geom[i], to: geom[fwdIdx])
                let delta = (bOut - bIn + 540.0).truncatingRemainder(dividingBy: 360.0) - 180.0
                if abs(delta) >= 42.0 {
                    let maneuver: String
                    let instr: String
                    if delta <= -120.0 {
                        maneuver = "sharp-left"; instr = "Belok tajam ke kiri"
                    } else if delta <= -42.0 {
                        maneuver = "turn-left"; instr = "Belok kiri mengikuti jalur"
                    } else if delta >= 120.0 {
                        maneuver = "sharp-right"; instr = "Belok tajam ke kanan"
                    } else {
                        maneuver = "turn-right"; instr = "Belok kanan mengikuti jalur"
                    }
                    let segDist = cum[i] - lastStepCum
                    steps.append(NavStep(
                        maneuver: maneuver,
                        streetName: destLabel,
                        instruction: instr,
                        location: geom[i],
                        shapeIndex: i,
                        distanceMeters: segDist,
                        durationSeconds: segDist
                    ))
                    lastStepCum = cum[i]
                }
            }
        }
        let finalSeg = max(0, (cum.last ?? 0) - lastStepCum)
        steps.append(NavStep(
            maneuver: "arrive",
            streetName: destLabel,
            instruction: "Tiba di \(destLabel)",
            location: last,
            shapeIndex: geom.count - 1,
            distanceMeters: finalSeg,
            durationSeconds: finalSeg
        ))
        return steps
    }
}

// MARK: - Delegate XMLParser

private final class GPXParserDelegate: NSObject, XMLParserDelegate {
    var trackPts: [LatLon] = []
    var trackEles: [Double] = []
    var rawWaypoints: [RouteWaypoint] = []
    var trackName = ""

    private var inTrkPt = false
    private var inWpt = false
    private var inMetadata = false
    private var curLat = Double.nan
    private var curLon = Double.nan
    private var curEle = Double.nan
    private var curName = ""
    private var currentText = ""
    private var captureEle = false
    private var captureName = false

    private func localName(_ elementName: String) -> String {
        let lower = elementName.lowercased()
        if let idx = lower.lastIndex(of: ":") {
            return String(lower[lower.index(after: idx)...])
        }
        return lower
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        let tag = localName(elementName)
        switch tag {
        case "metadata":
            inMetadata = true
        case "trkpt", "rtept":
            curLat = attributeDict["lat"].flatMap { Double($0) } ?? .nan
            curLon = attributeDict["lon"].flatMap { Double($0) } ?? .nan
            curEle = .nan
            inTrkPt = !curLat.isNaN && !curLon.isNaN
            currentText = ""
        case "wpt":
            curLat = attributeDict["lat"].flatMap { Double($0) } ?? .nan
            curLon = attributeDict["lon"].flatMap { Double($0) } ?? .nan
            curEle = .nan
            curName = ""
            inWpt = !curLat.isNaN && !curLon.isNaN
            currentText = ""
        case "ele":
            currentText = ""
            captureEle = true
        case "name":
            currentText = ""
            captureName = true
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if captureEle || captureName { currentText += string }
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        if captureEle || captureName, let s = String(data: CDATABlock, encoding: .utf8) { currentText += s }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let tag = localName(elementName)
        switch tag {
        case "metadata":
            inMetadata = false
        case "ele":
            if let v = Double(currentText.trimmingCharacters(in: .whitespacesAndNewlines)), (inTrkPt || inWpt) {
                curEle = v
            }
            captureEle = false
            currentText = ""
        case "name":
            let text = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
            if inWpt && !text.isEmpty {
                curName = text
            } else if !inTrkPt && !inWpt && trackName.isEmpty && !text.isEmpty && !inMetadata {
                trackName = text
            } else if inMetadata && trackName.isEmpty && !text.isEmpty {
                trackName = text
            }
            captureName = false
            currentText = ""
        case "trkpt", "rtept":
            if inTrkPt {
                trackPts.append(LatLon(lat: curLat, lon: curLon))
                trackEles.append(curEle)
            }
            inTrkPt = false
        case "wpt":
            if inWpt {
                rawWaypoints.append(RouteWaypoint(
                    name: curName.isEmpty ? "Waypoint \(rawWaypoints.count + 1)" : curName,
                    location: LatLon(lat: curLat, lon: curLon),
                    elevationM: curEle
                ))
            }
            inWpt = false
        default:
            break
        }
    }
}
