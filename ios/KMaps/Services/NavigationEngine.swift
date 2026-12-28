import Foundation
import CoreLocation

/// Peristiwa yang dihasilkan mesin navigasi; AppModel yang mengeksekusi suara/notifikasi/rerute.
enum NavEvent {
    case speak(String)
    case notify(title: String, body: String, id: String)
    case arrived(String)
    case rerouteRequested
}

/// Mesin navigasi: kemajuan langkah, jarak ke belokan, peringatan belokan/tiba,
/// batas kecepatan, keluar jalur GPX, permintaan hitung ulang rute, dan Heading Back otomatis.
/// Port logika navigasi MainActivity.kt Android.
@MainActor
final class NavigationEngine {
    private(set) var route: RouteResult
    let mode: VehicleMode
    private(set) var destination: LatLon
    private(set) var destinationName: String
    private(set) var viaPoints: [LatLon]
    private(set) var isGpx: Bool
    private(set) var headingBack = false
    private(set) var arrived = false
    private(set) var hud = NavHUD()
    private(set) var closestIdx = 0
    private(set) var offRouteDistance: Double = 0
    private(set) var speedLimitSetting: Int

    /// Diatur AppModel dari SettingsStore.
    var northUpLocked = false
    var voiceEnabled = true

    private var stepIdx = 0
    private var farAnnounced = Set<Int>()
    private var nearAnnounced = Set<Int>()
    private var arriveAnnounced = false
    private var lastOffRouteAlertAt = Date.distantPast
    private var lastRerouteRequestAt = Date.distantPast
    private var lastOverspeedSpeakAt = Date.distantPast
    private var lastOverspeedNotifyAt = Date.distantPast
    private var wasOverspeed = false
    private var isRerouting = false

    private var maxProgressCum: Double = 0
    private var reverseCount = 0
    private var lastHeadingDeg: Double = 0
    private var hasHeading = false

    private var elevAhead = ElevationAheadInfo(climbAheadM: 0, descentAheadM: 0, currentEleM: 0, hasElevation: false, bins: [])
    private var elevComputedIdx = -1
    private var limitCacheStep = -1
    private var limitCacheValue = 0
    private var nextWpCache: NextWaypointInfo?
    private var nextWpComputedIdx = -1

    // MARK: - Inisialisasi

    init(
        route: RouteResult,
        mode: VehicleMode,
        destination: LatLon,
        destinationName: String,
        viaPoints: [LatLon] = [],
        isGpx: Bool = false,
        speedLimitSetting: Int = -1,
        northUpLocked: Bool = false,
        voiceEnabled: Bool = true,
        headingBack: Bool = false
    ) {
        var r = route
        if r.steps.isEmpty {
            let first = r.geometry.first ?? destination
            let last = r.geometry.last ?? destination
            r.steps = [
                NavStep(maneuver: "straight", streetName: "", instruction: "Mulai perjalanan", location: first, shapeIndex: 0, distanceMeters: 0, durationSeconds: 0),
                NavStep(maneuver: "arrive", streetName: destinationName, instruction: "Tiba di \(destinationName)", location: last, shapeIndex: max(0, r.geometry.count - 1), distanceMeters: r.totalDistanceMeters, durationSeconds: r.totalDurationSeconds)
            ]
        }
        self.route = r
        self.mode = mode
        self.destination = destination
        self.destinationName = destinationName
        self.viaPoints = viaPoints
        self.isGpx = isGpx
        self.headingBack = headingBack
        self.speedLimitSetting = speedLimitSetting
        self.northUpLocked = northUpLocked
        self.voiceEnabled = voiceEnabled
        self.stepIdx = Self.initialStepIndex(route: r)
        self.hud = NavHUD()
        self.hud.active = true
        self.hud.vehicle = mode.shortLabel
        self.hud.vehicleMode = mode
        self.hud.destinationLabel = destinationName
        self.hud.northUp = northUpLocked
        self.hud.maneuver = r.steps[safe: stepIdx]?.maneuver ?? "straight"
        self.hud.instruction = r.steps[safe: stepIdx]?.instruction ?? ""
        self.hud.totalDistance = Int(r.totalDistanceMeters.rounded())
        self.hud.etaSeconds = Int(r.totalDurationSeconds.rounded())
    }

    private static func initialStepIndex(route: RouteResult) -> Int {
        let steps = route.steps
        guard steps.count > 1 else { return 0 }
        // Lewati langkah "berangkat" di titik awal (shapeIndex 0, lurus) bila ada belokan berikutnya.
        if steps[0].shapeIndex == 0 && steps[0].maneuver == "straight" && steps[1].shapeIndex > 0 {
            return 1
        }
        return 0
    }

    // MARK: - Pengaturan & umpan

    func setSpeedLimitSetting(_ value: Int) {
        speedLimitSetting = value
        limitCacheStep = -1
    }

    func setRerouting(_ value: Bool) {
        isRerouting = value
    }

    func updateHeading(_ headingDeg: Double) {
        lastHeadingDeg = headingDeg
        hasHeading = true
    }

    // MARK: - Pembaruan lokasi

    func update(location: CLLocation) -> [NavEvent] {
        guard !arrived, route.geometry.count >= 2 else { return [] }
        var events: [NavEvent] = []
        let now = Date()
        let userPos = LatLon(location.coordinate)
        let (idx, dist) = Self.closestPointOnRoute(userPos, route: route.geometry)
        closestIdx = idx
        offRouteDistance = dist

        let cum = route.cumulativeMeters
        let total = route.totalDistanceMeters
        let idxCum = cum[safe: idx] ?? 0
        let steps = route.steps

        // 1. Titik singgah (multi-stop) terlewati?
        if let firstVia = viaPoints.first, userPos.distance(to: firstVia) <= 35.0 {
            viaPoints.removeFirst()
            if let next = viaPoints.first {
                events.append(.speak("Titik singgah tercapai. Lanjut ke titik singgah berikutnya."))
                _ = next
            } else {
                events.append(.speak("Titik singgah tercapai. Lanjut ke tujuan."))
            }
        }

        // 2. Majukan langkah bila titik belok sudah terlewati.
        var guardCount = 0
        while stepIdx + 1 < steps.count && guardCount < steps.count {
            let next = steps[stepIdx + 1]
            let nextCum = cum[safe: next.shapeIndex] ?? total
            if idx >= next.shapeIndex || idxCum + 3.0 >= nextCum {
                stepIdx += 1
                guardCount += 1
            } else {
                break
            }
        }

        let step = steps[safe: stepIdx] ?? NavStep(maneuver: "arrive", streetName: destinationName, instruction: "Tiba di \(destinationName)", location: destination, shapeIndex: max(0, route.geometry.count - 1), distanceMeters: 0, durationSeconds: 0)
        let isArrive = step.maneuver == "arrive"
        let stepCum = cum[safe: step.shapeIndex] ?? total
        let distToTurn = isArrive ? max(0, total - idxCum) : max(0, stepCum - idxCum)
        let remaining = max(0, total - idxCum)

        // 3. Progres menuju belokan berikutnya (0..100).
        let prevBoundary: Double = stepIdx > 0 ? (cum[safe: steps[safe: stepIdx - 1]?.shapeIndex ?? 0] ?? 0) : 0
        let endBoundary: Double = isArrive ? total : stepCum
        let segLen = endBoundary - prevBoundary
        let turnProgress = segLen > 1.0
            ? Int((((idxCum - prevBoundary) / segLen) * 100.0).rounded().clamped(to: 0...100))
            : (isArrive ? 100 : 0)

        // 4. Kecepatan & batas kecepatan.
        let rawSpeed = location.speed
        let speedMs = rawSpeed.isFinite && rawSpeed > 0 ? rawSpeed : 0
        let speedKmh = Int((speedMs * 3.6).rounded())
        let limit = speedLimit(for: step, stepIndex: stepIdx, isArrive: isArrive)
        let overspeed = limit > 0 && speedMs * 3.6 > Double(limit) + 2.0

        if overspeed {
            if !wasOverspeed || now.timeIntervalSince(lastOverspeedSpeakAt) >= 20.0 {
                events.append(.speak("Anda melebihi batas kecepatan \(limit) kilometer per jam"))
                lastOverspeedSpeakAt = now
            }
            if !wasOverspeed || now.timeIntervalSince(lastOverspeedNotifyAt) >= 30.0 {
                events.append(.notify(
                    title: "Melebihi Batas Kecepatan",
                    body: "Kecepatan \(speedKmh) km/j • Batas \(limit) km/j",
                    id: NotificationIds.overspeed
                ))
                lastOverspeedNotifyAt = now
            }
            wasOverspeed = true
        } else {
            wasOverspeed = false
        }

        // 5. Keluar jalur GPX / minta hitung ulang rute.
        let gpxOffRoute = isGpx && dist > 55.0
        if gpxOffRoute {
            if now.timeIntervalSince(lastOffRouteAlertAt) >= 25.0 {
                events.append(.speak("Anda keluar dari jalur. Kembali ke jalur GPX."))
                events.append(.notify(
                    title: "Keluar Jalur",
                    body: "Anda \(Int(dist.rounded())) m dari jalur GPX. Kembali ke jalur.",
                    id: NotificationIds.offRoute
                ))
                lastOffRouteAlertAt = now
            }
        } else if isGpx {
            lastOffRouteAlertAt = .distantPast
        }
        if !isGpx && dist > 65.0 && !isRerouting && now.timeIntervalSince(lastRerouteRequestAt) >= 10.0 {
            lastRerouteRequestAt = now
            isRerouting = true
            events.append(.rerouteRequested)
        }

        // 6. Peringatan belokan & tiba (lewati bila pengguna sedang jauh dari rute).
        let farFromRoute = isGpx ? gpxOffRoute : dist > 80.0
        if !farFromRoute {
            if isArrive {
                if distToTurn <= 35.0 && !arriveAnnounced {
                    arriveAnnounced = true
                    arrived = true
                    let msg = headingBack
                        ? "Anda telah kembali ke titik awal."
                        : "Anda telah tiba di \(destinationName)."
                    events.append(.speak(msg))
                    events.append(.notify(
                        title: headingBack ? "Kembali ke Titik Awal" : "Tiba di Tujuan",
                        body: msg,
                        id: NotificationIds.arrival
                    ))
                    events.append(.arrived(msg))
                }
            } else {
                // Suara belokan tetap dari mesin; notifikasi belokan ke jam diatur AppModel
                // lewat gerbang anti-spam (judul `jarak · arah` + isi `glyph nama jalan`).
                if distToTurn >= 110.0 && distToTurn <= 180.0 && !farAnnounced.contains(stepIdx) {
                    farAnnounced.insert(stepIdx)
                    let rounded = max(10, Int((distToTurn / 10.0).rounded()) * 10)
                    events.append(.speak("\(step.instruction) dalam \(rounded) meter"))
                }
                if distToTurn <= 45.0 && !nearAnnounced.contains(stepIdx) {
                    nearAnnounced.insert(stepIdx)
                    farAnnounced.insert(stepIdx)
                    if distToTurn <= 20.0 {
                        events.append(.speak("\(step.instruction) sekarang"))
                    } else {
                        events.append(.speak("\(step.instruction) dalam \(Int(distToTurn.rounded())) meter"))
                    }
                }
            }
        }

        // 7. Heading Back otomatis untuk Hiking / Jalan Kaki di jalur (GPX).
        if !headingBack && !arrived && (mode == .hike || mode == .walk) && (isGpx || isTrailRoute()) {
            maxProgressCum = max(maxProgressCum, idxCum)
            let backedUp = maxProgressCum - idxCum
            if maxProgressCum >= 85.0 && backedUp >= 45.0 {
                let routeBearing = self.routeBearing(at: idx)
                var travelBearing: Double?
                if location.course >= 0 && location.speed > 0.4 {
                    travelBearing = location.course
                } else if hasHeading {
                    travelBearing = lastHeadingDeg
                }
                if let tb = travelBearing, Self.angleDifference(tb, routeBearing) >= 120.0 {
                    reverseCount += 1
                } else {
                    reverseCount = 0
                }
            } else {
                reverseCount = 0
            }
            if reverseCount >= 2 {
                reverseCount = 0
                events.append(contentsOf: activateHeadingBack())
            }
        }

        // 8. Elevasi & waypoint (hanya bila berubah).
        let elevCount = route.elevations.count
        if elevCount == route.geometry.count && elevCount >= 2 {
            if elevComputedIdx != idx {
                elevAhead = GpxService.computeElevationAhead(route: route, closestIdx: idx)
                elevComputedIdx = idx
            }
        }
        if nextWpComputedIdx != idx {
            nextWpCache = GpxService.computeNextWaypoint(route: route, closestIdx: idx)
            nextWpComputedIdx = idx
        }

        // 9. ETA.
        let etaSec: Double
        if route.totalDurationSeconds > 0 && total > 1 {
            etaSec = remaining / (total / route.totalDurationSeconds)
        } else {
            let fallback: Double
            switch mode {
            case .hike: fallback = 1.05
            case .walk: fallback = 1.25
            case .bike: fallback = 5.2
            case .motorcycle: fallback = 13.3
            case .car: fallback = 15.0
            case .bus: fallback = 10.0
            }
            etaSec = remaining / fallback
        }

        // 10. Susun HUD.
        var h = navHudBase()
        h.active = true
        h.maneuver = step.maneuver
        h.distanceToTurn = Int(distToTurn.rounded())
        h.turnProgress = turnProgress
        h.totalDistance = Int(remaining.rounded())
        h.etaSeconds = Int(etaSec.rounded())
        h.speedKmh = speedKmh
        h.paceText = NavFormat.pace(speedMs: speedMs)
        h.speedLimit = limit
        h.overspeed = overspeed
        h.streetName = step.streetName
        var nextStreet = ""
        if stepIdx + 1 < steps.count, steps[stepIdx + 1].maneuver != "arrive" {
            nextStreet = steps[stepIdx + 1].streetName
        }
        h.nextStreet = nextStreet
        h.instruction = step.instruction
        h.arrivalTime = NavFormat.arrivalClock(etaSec)
        h.trailMode = isGpx || mode == .hike
        h.headingBack = headingBack
        h.offRoute = gpxOffRoute
        h.offRouteDist = Int(dist.rounded())
        h.wakeAlert = !isArrive && distToTurn <= 120.0
        h.nextWpName = nextWpCache?.name ?? ""
        h.nextWpDist = nextWpCache?.distanceM ?? 0
        h.nextWpClimb = nextWpCache?.climbM ?? 0
        h.hasElevation = elevAhead.hasElevation
        h.climbAhead = elevAhead.climbAheadM
        h.descentAhead = elevAhead.descentAheadM
        h.currentEle = elevAhead.currentEleM
        h.hasFix = true
        h.northUp = northUpLocked
        h.vehicle = mode.shortLabel
        h.vehicleMode = mode
        h.destinationLabel = destinationName
        hud = h

        return events
    }

    private func navHudBase() -> NavHUD { hud }

    // MARK: - Batas kecepatan

    private func speedLimit(for step: NavStep, stepIndex: Int, isArrive: Bool) -> Int {
        // Pejalan kaki & pesepeda tidak memakai batas kecepatan kendaraan.
        switch mode {
        case .walk, .hike, .bike:
            return 0
        default:
            break
        }
        if speedLimitSetting == 0 { return 0 }
        if speedLimitSetting > 0 { return speedLimitSetting }
        // Mode otomatis: tidak ada batas untuk rute GPX atau langkah tiba.
        if isGpx || isArrive { return 0 }
        if limitCacheStep == stepIndex { return limitCacheValue }
        guard step.durationSeconds > 0.5, step.distanceMeters > 10 else {
            limitCacheStep = stepIndex
            limitCacheValue = 0
            return 0
        }
        let rawKmh = (step.distanceMeters / step.durationSeconds) * 3.6
        var rounded = Int((rawKmh / 10.0).rounded()) * 10
        rounded = rounded.clamped(to: 40...100)
        if mode == .motorcycle { rounded = min(rounded, 80) }
        limitCacheStep = stepIndex
        limitCacheValue = rounded
        return rounded
    }

    // MARK: - Heading Back

    private func isTrailRoute() -> Bool {
        route.elevations.count == route.geometry.count && !route.elevations.isEmpty
    }

    /// Heading Back manual (tombol) atau otomatis (deteksi arah balik).
    func activateHeadingBack() -> [NavEvent] {
        guard route.geometry.count >= 2, !arrived else { return [] }
        let lastIndex = route.geometry.count - 1
        let sliceIdx = closestIdx.clamped(to: 1...max(1, lastIndex))
        guard sliceIdx >= 1 else { return [] }
        let back = GpxService.buildHeadingBackRoute(original: route, currentClosestIdx: sliceIdx)
        headingBack = true
        apply(route: back)
        return [
            .speak("Mode kembali ke titik awal. Heading back."),
            .notify(
                title: "Heading Back",
                body: "Rute dibalik menuju titik awal.",
                id: NotificationIds.headingBack
            )
        ]
    }

    /// Ganti rute setelah hitung ulang (reroute).
    func replaceRoute(_ newRoute: RouteResult, viaPoints newVia: [LatLon]? = nil) {
        if let newVia { viaPoints = newVia }
        isRerouting = false
        apply(route: newRoute)
    }

    /// Tandai reroute gagal agar dicoba lagi setelah jeda 10 detik.
    func rerouteFailed() {
        isRerouting = false
        lastRerouteRequestAt = Date()
    }

    private func apply(route newRoute: RouteResult) {
        route = newRoute
        stepIdx = Self.initialStepIndex(route: newRoute)
        farAnnounced.removeAll()
        nearAnnounced.removeAll()
        arriveAnnounced = false
        maxProgressCum = 0
        reverseCount = 0
        lastOffRouteAlertAt = .distantPast
        lastRerouteRequestAt = .distantPast
        elevComputedIdx = -1
        elevAhead = ElevationAheadInfo(climbAheadM: 0, descentAheadM: 0, currentEleM: 0, hasElevation: false, bins: [])
        nextWpComputedIdx = -1
        nextWpCache = nil
        limitCacheStep = -1
        wasOverspeed = false
        lastOverspeedSpeakAt = .distantPast
        lastOverspeedNotifyAt = .distantPast
        if let s = newRoute.steps[safe: stepIdx] {
            hud.maneuver = s.maneuver
            hud.instruction = s.instruction
        }
    }

    // MARK: - Geometri

    static func closestPointOnRoute(_ pos: LatLon, route: [LatLon]) -> (index: Int, distance: Double) {
        let n = route.count
        guard n > 0 else { return (0, 0) }
        guard n > 1 else { return (0, pos.distance(to: route[0])) }
        let cosLat = cos(pos.lat * .pi / 180.0)
        let kx = cosLat * 111_320.0
        let ky = 110_540.0
        var bestDist = Double.greatestFiniteMagnitude
        var bestIdx = 0
        for i in 0..<(n - 1) {
            let a = route[i]
            let b = route[i + 1]
            let ax = (a.lon - pos.lon) * kx
            let ay = (a.lat - pos.lat) * ky
            let bx = (b.lon - pos.lon) * kx
            let by = (b.lat - pos.lat) * ky
            let dx = bx - ax
            let dy = by - ay
            let len2 = dx * dx + dy * dy
            var t = 0.0
            if len2 > 0 {
                t = (-(ax * dx + ay * dy) / len2).clamped(to: 0.0...1.0)
            }
            let px = ax + dx * t
            let py = ay + dy * t
            let d = (px * px + py * py).squareRoot()
            if d < bestDist {
                bestDist = d
                bestIdx = t < 0.5 ? i : i + 1
            }
        }
        return (bestIdx, bestDist)
    }

    private func routeBearing(at idx: Int) -> Double {
        let geom = route.geometry
        guard geom.count >= 2 else { return 0 }
        let i = idx.clamped(to: 0...(geom.count - 1))
        if i + 2 <= geom.count - 1 {
            return geom[i].bearing(to: geom[i + 2])
        } else if i - 2 >= 0 {
            return geom[i - 2].bearing(to: geom[i])
        } else if i + 1 <= geom.count - 1 {
            return geom[i].bearing(to: geom[i + 1])
        }
        return geom[geom.count - 2].bearing(to: geom[geom.count - 1])
    }

    static func angleDifference(_ a: Double, _ b: Double) -> Double {
        let d = abs(a - b).truncatingRemainder(dividingBy: 360.0)
        return d > 180.0 ? 360.0 - d : d
    }
}
