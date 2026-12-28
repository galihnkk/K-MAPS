import SwiftUI
import Combine
import CoreLocation
import UIKit
import UniformTypeIdentifiers

struct ShareFile: Identifiable {
    let id = UUID()
    let url: URL
}

enum SavePlaceKind: String, CaseIterable, Identifiable {
    case home, work, favorite
    var id: String { rawValue }
    var label: String {
        switch self {
        case .home: return "Rumah"
        case .work: return "Kantor"
        case .favorite: return "Favorit"
        }
    }
}

/// Model utama aplikasi (padanan MainActivity.kt Android): mengoordinasi peta, pencarian,
/// rute, navigasi, suara, notifikasi, Live Activity, POI, dan perekam perjalanan.
@MainActor
final class AppModel: ObservableObject {
    /// Instance tunggal agar `KMapsAppDelegate` (tutup paksa / latar belakang) selalu
    /// berbicara dengan model yang sama dengan yang dipakai SwiftUI.
    static let shared = AppModel()

    // MARK: - Layanan
    let settings = SettingsStore()
    let router = RouterService()
    let location = LocationService()
    let speech = SpeechService()
    let liveActivity = LiveActivityManager()
    let bridge = MapBridge()
    let recorder = TripRecorder()

    // MARK: - Status peta & izin
    @Published var authStatus: CLAuthorizationStatus = .notDetermined
    @Published var notificationAuthorized = false
    @Published var currentLocation: LatLon = .defaultLocation
    @Published var hasFix = false
    @Published var headingDeg: Double = 0
    @Published var mapContent = NavMapContent()

    // MARK: - Pencarian & tujuan
    @Published var query = ""
    @Published var suggestions: [PlaceSuggestion] = []
    @Published var isSearching = false
    @Published var selectedPlace: PlaceSuggestion?
    @Published var destinationName = ""
    @Published var viaPoints: [LatLon] = []
    @Published var viaQuery = ""
    @Published var viaSuggestions: [PlaceSuggestion] = []
    @Published var isViaSearching = false

    // MARK: - Rute
    @Published var vehicle: VehicleMode = .motorcycle
    @Published var avoidTolls = true
    @Published var routes: [RouteResult] = []
    @Published var selectedRouteIndex = 0
    @Published var isRouting = false
    @Published var routingError: String?
    @Published var weatherSummary: String?
    @Published var isGpxRoute = false

    // MARK: - Navigasi
    @Published var isNavigating = false
    @Published var hud = NavHUD()
    @Published var activeSheet: AppSheet?
    @Published var notice: String?
    @Published var saveKind: SavePlaceKind = .favorite
    /// Pin sementara hasil tekan-lama di peta (belum tentu menjadi tujuan).
    @Published var droppedPin: LatLon?
    /// Lokasi & label awal untuk lembar Simpan Tempat (mis. dari pin peta).
    @Published var saveDraftLocation: LatLon?
    @Published var saveDraftLabel: String?

    // MARK: - POI & perekam
    @Published var poiCategory: PoiCategory = .fuel
    @Published var poiResults: [NearbyPoi] = []
    @Published var isPoiLoading = false
    @Published var isRecording = false
    @Published var tripSummary: TripSummary?

    // MARK: - Ekspor / bagikan
    @Published var shareFile: ShareFile?

    // MARK: - Salinan pengaturan untuk UI
    @Published var darkMapMode = true
    @Published var northUpLocked = false
    @Published var voiceEnabled = true
    @Published var turnNotificationsEnabled = true
    @Published var watchAutoDismissSeconds = 5
    @Published var watchCooldownSeconds = 5
    @Published var watchNotificationStyle: WatchNotificationStyle = .ringkas
    @Published var lastTestSample: WatchNotificationSample?
    @Published var speedLimitSetting = -1
    @Published var home: SavedPlace?
    @Published var work: SavedPlace?
    @Published var favorites: [SavedPlace] = []
    @Published var recents: [PlaceSuggestion] = []

    // MARK: - Internal
    private var engine: NavigationEngine?
    private var lastRawLocation: CLLocation?
    private var didAppear = false
    private var didCenterOnFirstFix = false
    private var searchTask: Task<Void, Never>?
    private var viaSearchTask: Task<Void, Never>?
    private var routeTask: Task<Void, Never>?
    private var enrichmentTask: Task<Void, Never>?
    private var noticeTask: Task<Void, Never>?
    private var turnGate = TurnNotificationGate()
    private var isRestoringSession = false
    private var lastPersistedViaCount = -1
    /// Batas umur snapshot sesi agar sesi lama tidak dihidupkan kembali secara tak sengaja.
    private static let maxSessionAge: TimeInterval = 12 * 60 * 60
    /// Notifikasi yang membuka/melanjutkan tampilan navigasi saat diketuk.
    private static let navigationNotificationIds: Set<String> = [
        NotificationIds.turn, NotificationIds.overspeed, NotificationIds.offRoute,
        NotificationIds.arrival, NotificationIds.headingBack, NotificationIds.reroute,
        NotificationIds.start
    ]

    var selectedRoute: RouteResult? { routes[safe: selectedRouteIndex] }
    var mapRotation: Double { (isNavigating && !northUpLocked) ? -headingDeg * .pi / 180.0 : 0 }

    // MARK: - Inisialisasi

    init() {
        reloadSettings()
        NotificationService.shared.onNotificationTap = { [weak self] id in
            Task { @MainActor in self?.handleNotificationTap(id) }
        }
        location.onLocation = { [weak self] loc in
            Task { @MainActor in self?.handleLocation(loc) }
        }
        location.onHeading = { [weak self] heading in
            let deg = heading.trueHeading >= 0 ? heading.trueHeading : heading.magneticHeading
            Task { @MainActor in self?.handleHeading(deg) }
        }
        location.onAuthorization = { [weak self] status in
            Task { @MainActor in self?.authStatus = status }
        }
        location.setActivityType(for: vehicle)
        refreshMapContent()
    }

    // MARK: - Daur hidup

    func onAppear() {
        guard !didAppear else { return }
        didAppear = true
        // Lanjutkan sesi navigasi yang tersimpan (mis. proses dimatikan sistem di latar belakang
        // atau aplikasi dibuka dari ketukan notifikasi jam).
        restoreNavigationSessionIfNeeded()
        location.start()
        Task {
            _ = await NotificationService.shared.requestAuthorization()
            await refreshNotificationStatus()
        }
    }

    func onBecomeActive() {
        restoreNavigationSessionIfNeeded()
        Task { await refreshNotificationStatus() }
    }

    /// Dipanggil saat aplikasi masuk latar belakang (pindah ke Instagram, mengunci layar, dll.).
    /// Navigasi TIDAK dihentikan: snapshot disimpan agar bisa dilanjutkan, dan GPS tetap berjalan.
    func onEnterBackground() {
        if isNavigating {
            saveNavigationSession()
            location.resumeIfAuthorized()
        }
    }

    /// Dipanggil dari `applicationWillTerminate` saat pengguna menutup paksa aplikasi dari app switcher.
    /// Menghentikan navigasi, menghapus snapshot, dan menghapus semua notifikasi K-Maps.
    func handleForceQuit() {
        NavigationSessionStore.clear()
        NotificationService.shared.clearAllNotifications()
        liveActivity.endAll()
        speech.stop()
        location.stop()
        isNavigating = false
        isRestoringSession = false
        engine = nil
        hud = NavHUD()
        activeSheet = nil
        selectedPlace = nil
        destinationName = ""
        viaPoints = []
        routes = []
        selectedRouteIndex = 0
        droppedPin = nil
        isGpxRoute = false
        isRouting = false
        turnGate.reset()
        lastPersistedViaCount = -1
    }

    func refreshNotificationStatus() async {
        let status = await NotificationService.shared.authorizationStatus()
        notificationAuthorized = (status == .authorized || status == .provisional || status == .ephemeral)
    }

    func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    private func reloadSettings() {
        darkMapMode = settings.darkMapMode
        northUpLocked = settings.northUpLocked
        voiceEnabled = settings.voiceEnabled
        turnNotificationsEnabled = settings.turnNotificationsEnabled
        watchAutoDismissSeconds = settings.watchAutoDismissSeconds
        watchCooldownSeconds = settings.watchCooldownSeconds
        watchNotificationStyle = settings.watchNotificationStyle
        speedLimitSetting = settings.speedLimitSetting
        home = settings.home
        work = settings.work
        favorites = settings.favorites
        recents = settings.recents
    }

    // MARK: - Pesan singkat (toast)

    func showNotice(_ text: String) {
        notice = text
        noticeTask?.cancel()
        noticeTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard let self, !Task.isCancelled else { return }
            if self.notice == text { self.notice = nil }
        }
    }

    // MARK: - Lokasi & heading

    private func handleLocation(_ loc: CLLocation) {
        lastRawLocation = loc
        let wasFixed = hasFix
        if loc.horizontalAccuracy >= 0 && loc.horizontalAccuracy <= 150 {
            currentLocation = LatLon(loc.coordinate)
            hasFix = true
        }
        // Pusatkan peta ke lokasi pengguna saat sinyal GPS pertama kali terkunci
        // (kecuali pengguna sudah memilih tujuan atau menjatuhkan pin).
        if hasFix && !wasFixed && !didCenterOnFirstFix {
            didCenterOnFirstFix = true
            if !isNavigating, selectedPlace == nil, routes.isEmpty, droppedPin == nil {
                bridge.center(on: currentLocation, zoom: 16.0)
            }
        }
        if loc.course >= 0 && loc.speed > 1.0 {
            headingDeg = loc.course
        }
        if recorder.isRecording {
            recorder.onLocation(loc)
        }
        if isNavigating, let eng = engine {
            eng.northUpLocked = northUpLocked
            eng.updateHeading(headingDeg)
            let events = eng.update(location: loc)
            handle(events)
            if isNavigating { applyHUD() } else { refreshMapContent() }
        } else {
            refreshMapContent()
        }
    }

    private func handleHeading(_ deg: Double) {
        guard deg.isFinite, deg >= 0 else { return }
        if !isNavigating || engine == nil {
            headingDeg = deg
            if hasFix { refreshMapContent() }
        } else {
            headingDeg = deg
            engine?.updateHeading(deg)
            applyHUD()
        }
    }

    // MARK: - Pencarian

    func searchTextChanged(_ text: String) {
        query = text
        searchTask?.cancel()
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty {
            suggestions = recents
            isSearching = false
            return
        }
        guard q.count >= 2 else {
            suggestions = []
            isSearching = false
            return
        }
        isSearching = true
        searchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 320_000_000)
            guard let self, !Task.isCancelled else { return }
            let bias: LatLon? = self.hasFix ? self.currentLocation : nil
            let results = await self.router.searchSuggestions(query: q, bias: bias)
            guard !Task.isCancelled else { return }
            self.suggestions = results
            self.isSearching = false
            if results.isEmpty {
                self.showNotice("Tempat tidak ditemukan. Coba kata kunci lain.")
            }
        }
    }

    func clearSearch() {
        searchTask?.cancel()
        query = ""
        suggestions = []
        isSearching = false
    }

    func hideSuggestions() {
        suggestions = []
    }

    func showRecents() {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            suggestions = recents
        }
    }

    func selectSuggestion(_ s: PlaceSuggestion) {
        clearSearch()
        settings.addRecent(name: s.name, subtitle: s.subtitle, location: s.location)
        recents = settings.recents
        planRoute(to: s.location, name: s.name)
    }

    func viaTextChanged(_ text: String) {
        viaQuery = text
        viaSearchTask?.cancel()
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 2 else {
            viaSuggestions = []
            isViaSearching = false
            return
        }
        isViaSearching = true
        viaSearchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 320_000_000)
            guard let self, !Task.isCancelled else { return }
            let bias: LatLon? = self.selectedPlace?.location
            let results = await self.router.searchSuggestions(query: q, bias: bias)
            guard !Task.isCancelled else { return }
            self.viaSuggestions = results
            self.isViaSearching = false
        }
    }

    func addViaPoint(_ s: PlaceSuggestion) {
        guard let dest = selectedPlace else { return }
        viaPoints.append(s.location)
        viaQuery = ""
        viaSuggestions = []
        planRoute(to: dest.location, name: destinationName, clearVia: false)
    }

    func removeViaPoint(at index: Int) {
        guard let dest = selectedPlace, viaPoints.indices.contains(index) else { return }
        viaPoints.remove(at: index)
        planRoute(to: dest.location, name: destinationName, clearVia: false)
    }

    // MARK: - Perencanaan rute

    func planRoute(to dest: LatLon, name: String, clearVia: Bool = true) {
        if clearVia {
            viaPoints = []
            isGpxRoute = false
        }
        routeTask?.cancel()
        enrichmentTask?.cancel()
        droppedPin = nil
        saveDraftLocation = nil
        saveDraftLabel = nil
        selectedPlace = PlaceSuggestion(name: name, subtitle: "", location: dest, distanceMeters: nil)
        destinationName = name
        routes = []
        selectedRouteIndex = 0
        weatherSummary = nil
        routingError = nil
        isRouting = true
        activeSheet = .routePreview
        refreshMapContent()

        let start = hasFix ? currentLocation : .defaultLocation
        let mode = vehicle
        let avoid = avoidTolls
        let vias = viaPoints
        let isGpx = isGpxRoute

        routeTask = Task { [weak self] in
            guard let self else { return }
            var results = await self.router.fetchRoutes(start: start, end: dest, mode: mode, avoidTolls: avoid, viaPoints: vias)
            guard !Task.isCancelled else { return }
            if results.isEmpty {
                self.isRouting = false
                self.routingError = "Rute tidak ditemukan. Periksa koneksi internet atau coba moda kendaraan lain."
                return
            }
            if mode == .hike && !isGpx {
                var enriched: [RouteResult] = []
                for r in results {
                    enriched.append(await GpxService.enrichRouteWithElevation(r))
                    if Task.isCancelled { return }
                }
                results = enriched
            }
            guard !Task.isCancelled else { return }
            self.routes = results
            self.selectedRouteIndex = 0
            self.isRouting = false
            self.onRoutesChanged(fit: true)

            if let w = await TouringService.fetchWeatherSummary(lat: dest.lat, lon: dest.lon), !Task.isCancelled {
                self.weatherSummary = w
            }
        }
    }

    /// Hitung ulang untuk tujuan terpilih (mis. setelah ganti kendaraan / via).
    private func replanCurrentDestination() {
        guard let dest = selectedPlace, !isGpxRoute, !isNavigating else { return }
        planRoute(to: dest.location, name: destinationName, clearVia: false)
    }

    func selectRoute(at index: Int) {
        guard routes.indices.contains(index) else { return }
        selectedRouteIndex = index
        let route = routes[index]
        if route.mode == .hike && route.elevations.isEmpty {
            enrichmentTask?.cancel()
            enrichmentTask = Task { [weak self] in
                let enriched = await GpxService.enrichRouteWithElevation(route)
                guard let self, !Task.isCancelled, let idx = self.routes.firstIndex(where: { $0.summaryLabel == route.summaryLabel && $0.engineUsed == route.engineUsed && $0.geometry.count == route.geometry.count }) else { return }
                self.routes[idx] = enriched
                if self.selectedRouteIndex == idx { self.refreshMapContent() }
            }
        }
        onRoutesChanged(fit: true)
    }

    private func onRoutesChanged(fit: Bool) {
        refreshMapContent()
        if fit, let route = selectedRoute {
            bridge.fit(route.geometry)
        }
    }

    func cycleVehicle() {
        let all = VehicleMode.allCases
        guard let idx = all.firstIndex(of: vehicle) else { return }
        setVehicle(all[(idx + 1) % all.count])
    }

    func setVehicle(_ mode: VehicleMode) {
        guard !isNavigating else {
            showNotice("Hentikan navigasi untuk mengganti kendaraan.")
            return
        }
        vehicle = mode
        location.setActivityType(for: mode)
        replanCurrentDestination()
    }

    func setAvoidTolls(_ value: Bool) {
        guard avoidTolls != value else { return }
        avoidTolls = value
        replanCurrentDestination()
    }

    func clearRoute() {
        guard !isNavigating else { return }
        routeTask?.cancel()
        enrichmentTask?.cancel()
        routes = []
        selectedRouteIndex = 0
        selectedPlace = nil
        destinationName = ""
        viaPoints = []
        weatherSummary = nil
        routingError = nil
        isRouting = false
        isGpxRoute = false
        refreshMapContent()
    }

    /// Tekan lama peta: jatuhkan pin dulu, lalu pengguna memilih mau diapakan titik itu
    /// (rute, dijadikan Rumah/Kantor, atau disimpan sebagai Favorit).
    func handleMapLongPress(_ coord: LatLon) {
        guard coord.isValid else { return }
        if isNavigating {
            showNotice("Hentikan navigasi dulu untuk memilih tujuan baru.")
            return
        }
        clearSearch()
        Haptics.select()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
            droppedPin = coord
        }
        refreshMapContent()
        showNotice("Titik dipilih. Pilih Rute, Rumah, Kantor, atau Favorit.")
    }

    var droppedPinLabel: String {
        guard let pin = droppedPin else { return "Titik Peta" }
        return String(format: "Titik Peta %.5f, %.5f", pin.lat, pin.lon)
    }

    func clearDroppedPin() {
        withAnimation(.easeOut(duration: 0.2)) {
            droppedPin = nil
        }
        refreshMapContent()
    }

    func routeToDroppedPin() {
        guard let pin = droppedPin, pin.isValid else { return }
        let label = droppedPinLabel
        planRoute(to: pin, name: label)
    }

    /// Simpan pin peta langsung sebagai Rumah/Kantor, atau buka lembar nama untuk Favorit.
    func saveDroppedPinAs(_ kind: SavePlaceKind) {
        guard let pin = droppedPin, pin.isValid else { return }
        switch kind {
        case .home, .work:
            savePlace(kind: kind, name: kind.label, location: pin)
        case .favorite:
            prepareSavePlace(kind: .favorite, at: pin, label: "Titik Peta")
        }
    }

    // MARK: - Pratinjau rute

    func openRoutePreview() {
        guard selectedPlace != nil else { return }
        activeSheet = .routePreview
    }

    // MARK: - Navigasi

    func startNavigation() {
        guard let dest = selectedPlace else { return }
        guard var route = selectedRoute else {
            showNotice("Rute belum siap.")
            return
        }
        if authStatus == .denied || authStatus == .restricted {
            showNotice("Izin lokasi ditolak. Aktifkan di Pengaturan iOS terlebih dahulu.")
            return
        }
        // Pastikan rute memakai moda kendaraan saat ini.
        if route.mode != vehicle && !isGpxRoute { route.mode = vehicle }

        let eng = NavigationEngine(
            route: route,
            mode: vehicle,
            destination: dest.location,
            destinationName: destinationName,
            viaPoints: viaPoints,
            isGpx: isGpxRoute,
            speedLimitSetting: speedLimitSetting,
            northUpLocked: northUpLocked,
            voiceEnabled: voiceEnabled
        )
        eng.updateHeading(headingDeg)
        engine = eng
        isNavigating = true
        activeSheet = nil
        hud = eng.hud
        turnGate.reset()

        location.requestAlwaysIfNeeded()
        location.resumeIfAuthorized()
        location.setActivityType(for: vehicle)
        bridge.center(on: currentLocation, zoom: 17.0)

        if let last = lastRawLocation {
            let events = eng.update(location: last)
            handle(events)
        }
        if isNavigating {
            applyHUD()
        }
        refreshMapContent()

        let startMsg = "Mulai navigasi ke \(destinationName). \(NavFormat.distance(route.totalDistanceMeters)), perkiraan \(NavFormat.duration(route.totalDurationSeconds))."
        if voiceEnabled {
            speech.speak(startMsg, enabled: true)
        }
        if turnNotificationsEnabled {
            NotificationService.shared.notify(
                title: "Navigasi Dimulai",
                body: "\(destinationName) · \(NavFormat.distance(route.totalDistanceMeters)) · \(NavFormat.duration(route.totalDurationSeconds))",
                id: NotificationIds.start,
                autoDismissSeconds: watchAutoDismissSeconds
            )
        }
        if !hasFix {
            showNotice("Menunggu sinyal GPS. Tetap di tempat terbuka bila belum ada titik biru.")
        }
        saveNavigationSession()
    }

    private func handle(_ events: [NavEvent]) {
        for event in events {
            switch event {
            case .speak(let text):
                // Saat memulihkan sesi, jangan ulangi pengumuman suara yang sudah lewat.
                if voiceEnabled && !isRestoringSession {
                    speech.speak(text, enabled: true)
                }
            case .notify(let title, let body, let id):
                if turnNotificationsEnabled {
                    NotificationService.shared.notify(
                        title: title,
                        body: body,
                        id: id,
                        autoDismissSeconds: watchAutoDismissSeconds
                    )
                }
            case .rerouteRequested:
                performReroute()
            case .arrived(let message):
                finishNavigation(arrived: true, message: message)
            }
        }
    }

    private func performReroute() {
        guard let eng = engine, isNavigating, let dest = selectedPlace?.location else { return }
        let start = currentLocation
        let mode = vehicle
        let avoid = avoidTolls
        let vias = eng.viaPoints
        Task { [weak self] in
            guard let self else { return }
            let results = await self.router.fetchRoutes(start: start, end: dest, mode: mode, avoidTolls: avoid, viaPoints: vias)
            guard self.isNavigating, let currentEngine = self.engine, currentEngine === eng else { return }
            guard var best = results.first else {
                eng.rerouteFailed()
                return
            }
            if mode == .hike {
                best = await GpxService.enrichRouteWithElevation(best)
            }
            guard self.isNavigating, self.engine === eng else { return }
            eng.replaceRoute(best, viaPoints: vias)
            self.routes = [best]
            self.selectedRouteIndex = 0
            if self.voiceEnabled {
                self.speech.speak("Rute dihitung ulang.", enabled: true)
            }
            self.turnGate.reset()
            if self.turnNotificationsEnabled {
                NotificationService.shared.notify(
                    title: "Rute Dihitung Ulang",
                    body: "Rute baru ke \(self.destinationName).",
                    id: NotificationIds.reroute,
                    autoDismissSeconds: self.watchAutoDismissSeconds
                )
            }
            self.applyHUD()
            self.saveNavigationSession()
        }
    }

    func requestHeadingBack() {
        guard let eng = engine, isNavigating else { return }
        let events = eng.activateHeadingBack()
        guard !events.isEmpty else {
            showNotice("Heading Back belum tersedia untuk rute ini.")
            return
        }
        handle(events)
        if isNavigating {
            routes = [eng.route]
            selectedRouteIndex = 0
            applyHUD()
            saveNavigationSession()
        }
    }

    func stopNavigation() {
        finishNavigation(arrived: false, message: nil)
    }

    private func finishNavigation(arrived: Bool, message: String?) {
        guard isNavigating else { return }
        isNavigating = false
        engine = nil
        hud = NavHUD()
        turnGate.reset()
        lastPersistedViaCount = -1
        NavigationSessionStore.clear()
        liveActivity.end()
        // Saat tiba, biarkan notifikasi "Tiba di Tujuan"/"Kembali ke Titik Awal" yang baru
        // dijadwalkan tetap tampil; notifikasi belokan sebelumnya tetap dibersihkan.
        NotificationService.shared.cancelNavigationNotifications(
            keeping: arrived ? [NotificationIds.arrival] : []
        )
        if arrived {
            viaPoints = []
        }
        if let message {
            if arrived && message.lowercased().contains("kembali") {
                // Heading Back selesai: rute lama tidak relevan lagi.
                routes = []
                selectedPlace = nil
                destinationName = ""
                isGpxRoute = false
            } else {
                showNotice(message)
            }
        }
        bridge.fit(routes[safe: selectedRouteIndex]?.geometry ?? [currentLocation])
        applyHUD()
    }

    private func applyHUD() {
        guard let eng = engine else {
            hud = NavHUD()
            refreshMapContent()
            return
        }
        var h = eng.hud
        h.active = isNavigating
        h.heading = headingDeg
        h.northUp = northUpLocked || !isNavigating
        h.destinationLabel = destinationName
        hud = h
        if isNavigating {
            if let eng = engine, eng.viaPoints.count != lastPersistedViaCount {
                saveNavigationSession()
            }
            liveActivity.update(
                hud: h,
                destination: h.headingBack ? "Titik Awal" : destinationName,
                vehicle: vehicle.label
            )
            maybeSendWatchTurnNotification(h)
        }
        refreshMapContent()
    }

    /// Kirim notifikasi belokan sesuai gaya pilihan pengguna
    /// dengan filter anti-spam: hanya saat arah/jalan berubah, melewati 100 m/50 m, atau jeda habis.
    private func maybeSendWatchTurnNotification(_ h: NavHUD) {
        guard turnNotificationsEnabled, !h.offRoute else { return }
        let kind = TurnKind(maneuver: h.maneuver, instruction: h.instruction)
        let detail = h.streetName.isEmpty ? h.instruction : h.streetName
        let formatted = TurnNotificationArt.format(
            distance: TurnNotificationArt.distanceText(meters: h.distanceToTurn),
            kind: kind,
            roadOrDetail: detail,
            style: watchNotificationStyle
        )
        let signature = formatted.title + "|" + formatted.body
        let now = Date().timeIntervalSinceReferenceDate
        guard turnGate.shouldSend(
            signature: signature,
            kind: kind,
            road: detail,
            distanceMeters: h.distanceToTurn,
            cooldownSeconds: watchCooldownSeconds,
            now: now
        ) else { return }
        NotificationService.shared.notifyTurn(
            title: formatted.title,
            body: formatted.body,
            autoDismissSeconds: watchAutoDismissSeconds
        )
    }

    // MARK: - Konten peta

    private func refreshMapContent() {
        let route = selectedRoute
        let navigating = isNavigating && route != nil
        let rotation = navigating ? mapRotation : 0.0
        let altRoutes: [[LatLon]]
        if navigating {
            altRoutes = []
        } else {
            altRoutes = routes.enumerated().filter { $0.offset != selectedRouteIndex }.map { $0.element.geometry }
        }
        let trail = route.map { $0.mode == .hike || isGpxRoute || !$0.elevations.isEmpty } ?? false
        mapContent = NavMapContent(
            selectedRoute: route?.geometry ?? [],
            alternateRoutes: altRoutes,
            waypoints: route?.waypoints ?? [],
            destination: selectedPlace?.location,
            droppedPin: droppedPin,
            userLocation: hasFix ? currentLocation : nil,
            hasFix: hasFix,
            headingDeg: headingDeg,
            rotationRadians: rotation,
            darkMode: darkMapMode,
            northUp: northUpLocked || !navigating,
            trailMode: trail
        )
    }

    // MARK: - Pengaturan

    func setDarkMap(_ value: Bool) {
        darkMapMode = value
        settings.darkMapMode = value
        refreshMapContent()
    }

    func setNorthUpLocked(_ value: Bool) {
        northUpLocked = value
        settings.northUpLocked = value
        engine?.northUpLocked = value
        hud.northUp = value || !isNavigating
        if isNavigating, let last = lastRawLocation, let eng = engine {
            eng.northUpLocked = value
            let events = eng.update(location: last)
            handle(events)
            if isNavigating { applyHUD() } else { refreshMapContent() }
        } else {
            refreshMapContent()
        }
    }

    func setVoiceEnabled(_ value: Bool) {
        voiceEnabled = value
        settings.voiceEnabled = value
        engine?.voiceEnabled = value
        if !value { speech.stop() }
    }

    func setTurnNotifications(_ value: Bool) {
        turnNotificationsEnabled = value
        settings.turnNotificationsEnabled = value
        if !value {
            turnGate.reset()
            NotificationService.shared.cancelNavigationNotifications()
        }
    }

    func setWatchAutoDismissSeconds(_ seconds: Int) {
        let value = seconds.clamped(to: 0...300)
        watchAutoDismissSeconds = value
        settings.watchAutoDismissSeconds = value
    }

    func setWatchCooldownSeconds(_ seconds: Int) {
        let value = seconds.clamped(to: 0...300)
        watchCooldownSeconds = value
        settings.watchCooldownSeconds = value
    }

    func setWatchNotificationStyle(_ style: WatchNotificationStyle) {
        watchNotificationStyle = style
        settings.watchNotificationStyle = style
    }

    func setSpeedLimitSetting(_ value: Int) {
        speedLimitSetting = value
        settings.speedLimitSetting = value
        engine?.setSpeedLimitSetting(value)
        hud.speedLimit = value > 0 ? value : (value == 0 ? 0 : hud.speedLimit)
    }

    // MARK: - Tempat tersimpan

    /// Buka lembar Simpan Tempat. `at`/`label` opsional untuk mengisi lokasi awal (mis. dari pin peta).
    func prepareSavePlace(kind: SavePlaceKind, at location: LatLon? = nil, label: String? = nil) {
        saveKind = kind
        saveDraftLocation = location
        saveDraftLabel = label
        activeSheet = .savePlace
    }

    func savePlace(kind: SavePlaceKind, name: String, location: LatLon) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let coordText = String(format: "%.5f, %.5f", location.lat, location.lon)
        switch kind {
        case .home:
            settings.home = SavedPlace(name: clean.isEmpty ? "Rumah" : clean, subtitle: coordText, location: location)
            showNotice("Rumah disimpan. Ketuk chip Rumah untuk langsung navigasi.")
        case .work:
            settings.work = SavedPlace(name: clean.isEmpty ? "Kantor" : clean, subtitle: coordText, location: location)
            showNotice("Kantor disimpan. Ketuk chip Kantor untuk langsung navigasi.")
        case .favorite:
            settings.addFavorite(SavedPlace(name: clean.isEmpty ? "Favorit" : clean, subtitle: coordText, location: location))
            showNotice("Favorit disimpan.")
        }
        droppedPin = nil
        saveDraftLocation = nil
        saveDraftLabel = nil
        reloadSettings()
        activeSheet = nil
        refreshMapContent()
    }

    func removeFavorite(_ place: SavedPlace) {
        settings.removeFavorite(named: place.name)
        reloadSettings()
    }

    func removeHome() {
        settings.home = nil
        reloadSettings()
    }

    func removeWork() {
        settings.work = nil
        reloadSettings()
    }

    func toggleFavoriteForDestination() {
        guard let dest = selectedPlace else { return }
        let name = destinationName
        if settings.isFavorite(named: name) {
            settings.removeFavorite(named: name)
            showNotice("Dihapus dari favorit.")
        } else {
            let coordText = String(format: "%.5f, %.5f", dest.location.lat, dest.location.lon)
            settings.addFavorite(SavedPlace(name: name, subtitle: coordText, location: dest.location))
            showNotice("Disimpan ke favorit.")
        }
        reloadSettings()
    }

    func choosePlace(_ place: SavedPlace) {
        activeSheet = nil
        planRoute(to: place.location, name: place.name)
    }

    // MARK: - POI

    func openPoiPicker() {
        activeSheet = .poiPicker
        loadPois(poiCategory)
    }

    func loadPois(_ category: PoiCategory) {
        poiCategory = category
        poiResults = []
        isPoiLoading = true
        let center = hasFix ? currentLocation : .defaultLocation
        Task { [weak self] in
            let results = await TouringService.searchNearbyPois(center: center, category: category)
            guard let self, self.poiCategory == category else { return }
            self.poiResults = results
            self.isPoiLoading = false
        }
    }

    func choosePoi(_ poi: NearbyPoi) {
        activeSheet = nil
        planRoute(to: poi.location, name: poi.name)
    }

    // MARK: - GPX

    func importGpx(url: URL) {
        guard !isNavigating else {
            showNotice("Hentikan navigasi sebelum mengimpor GPX.")
            return
        }
        let secured = url.startAccessingSecurityScopedResource()
        defer { if secured { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            showNotice("Gagal membaca berkas GPX.")
            return
        }
        let fallback = url.deletingPathExtension().lastPathComponent
        guard let route = GpxService.parseGpx(data: data, fallbackName: fallback, targetMode: vehicle) else {
            showNotice("Berkas GPX tidak valid atau kurang dari 2 titik.")
            return
        }
        routeTask?.cancel()
        enrichmentTask?.cancel()
        let rawLabel = route.summaryLabel
        let displayName = rawLabel.hasPrefix("GPX: ") ? String(rawLabel.dropFirst(5)) : fallback
        let endLocation = route.geometry.last ?? currentLocation
        isGpxRoute = true
        viaPoints = []
        routes = [route]
        selectedRouteIndex = 0
        isRouting = false
        routingError = nil
        weatherSummary = nil
        selectedPlace = PlaceSuggestion(name: displayName, subtitle: "Jalur GPX", location: endLocation, distanceMeters: nil)
        destinationName = displayName
        activeSheet = .routePreview
        onRoutesChanged(fit: true)

        if route.elevations.isEmpty {
            enrichmentTask = Task { [weak self] in
                let enriched = await GpxService.enrichRouteWithElevation(route)
                guard let self, !Task.isCancelled, self.isGpxRoute, !self.isNavigating, self.routes.count == 1 else { return }
                self.routes[0] = enriched
                self.refreshMapContent()
            }
        }
    }

    func exportSelectedRouteGpx() {
        guard let route = selectedRoute else {
            showNotice("Belum ada rute untuk diekspor.")
            return
        }
        let index = settings.nextGpxExportIndex()
        let gpx = GpxService.exportRouteToGpx(route: route, title: destinationName)
        guard let data = gpx.data(using: .utf8) else {
            showNotice("Gagal menyiapkan GPX.")
            return
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd_HHmm"
        let fileName = String(format: "kmaps_route_%02d_%@.gpx", index, formatter.string(from: Date()))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: url, options: .atomic)
            shareFile = ShareFile(url: url)
        } catch {
            showNotice("Gagal menulis berkas GPX.")
        }
    }

    // MARK: - Perekam perjalanan

    func toggleRecording() {
        if isRecording {
            let summary = recorder.stop()
            isRecording = false
            tripSummary = summary
            if summary.pointCount >= 2 {
                activeSheet = .tripSummary
            } else {
                tripSummary = nil
                showNotice("Rekaman terlalu pendek (butuh minimal 2 titik).")
            }
        } else {
            recorder.start()
            isRecording = true
            showNotice("Mulai merekam perjalanan.")
            location.requestAlwaysIfNeeded()
            location.resumeIfAuthorized()
        }
    }

    func exportRecordedTripGpx() {
        guard tripSummary != nil else { return }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd_HHmm"
        let stamp = formatter.string(from: Date())
        guard let gpx = recorder.exportRecordedGpx(title: "Rekaman \(stamp)"), let data = gpx.data(using: .utf8) else {
            showNotice("Rekaman belum cukup untuk diekspor.")
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("kmaps_trip_\(stamp).gpx")
        do {
            try data.write(to: url, options: .atomic)
            shareFile = ShareFile(url: url)
        } catch {
            showNotice("Gagal menulis berkas GPX.")
        }
    }

    func closeTripSummary() {
        tripSummary = nil
        activeSheet = nil
    }

    // MARK: - Notifikasi uji

    func sendTestNotification() {
        if !notificationAuthorized {
            Task {
                let granted = await NotificationService.shared.requestAuthorization()
                await refreshNotificationStatus()
                if granted || notificationAuthorized {
                    deliverTestNotification()
                } else {
                    showNotice("Izin notifikasi belum diberikan. Aktifkan di Pengaturan iOS.")
                }
            }
            return
        }
        deliverTestNotification()
    }

    private func deliverTestNotification() {
        let sample = NotificationService.shared.sendTurnTestNotification(
            autoDismissSeconds: watchAutoDismissSeconds,
            style: watchNotificationStyle
        )
        lastTestSample = sample
        showNotice("Notifikasi uji (\(watchNotificationStyle.label)) dikirim: \(sample.distance) · \(sample.kind.titleLabel). Periksa iPhone dan jam.")
    }

    /// Sampel berikutnya yang akan dikirim tombol uji (untuk teks di Pengaturan).
    var nextTestSample: WatchNotificationSample {
        TurnNotificationArt.samples[NotificationService.shared.nextTestIndex % TurnNotificationArt.samples.count]
    }

    // MARK: - Daur hidup sesi navigasi (lanjut di latar belakang, reset saat ditutup)

    /// Simpan snapshot sesi navigasi aktif. Dipanggil saat mulai, rute berubah, dan saat masuk latar belakang.
    private func saveNavigationSession() {
        guard isNavigating, let eng = engine else { return }
        let dest = selectedPlace ?? PlaceSuggestion(
            name: destinationName,
            subtitle: "",
            location: eng.destination,
            distanceMeters: nil
        )
        let snapshot = NavigationSessionSnapshot(
            destination: dest,
            destinationName: destinationName,
            route: eng.route,
            viaPoints: eng.viaPoints,
            vehicle: vehicle,
            isGpxRoute: isGpxRoute,
            avoidTolls: avoidTolls,
            headingBack: eng.headingBack,
            lastLocation: lastRawLocation.map { LatLon($0.coordinate) } ?? (hasFix ? currentLocation : nil),
            savedAt: Date()
        )
        NavigationSessionStore.save(snapshot)
        lastPersistedViaCount = eng.viaPoints.count
    }

    /// Lanjutkan navigasi dari snapshot bila ada dan belum kedaluwarsa.
    private func restoreNavigationSessionIfNeeded() {
        guard !isNavigating else { return }
        guard let snap = NavigationSessionStore.load() else { return }
        let age = Date().timeIntervalSince(snap.savedAt)
        let isValid = snap.route.geometry.count >= 2
            && snap.destination.location.isValid
            && age >= -60
            && age <= Self.maxSessionAge
        guard isValid else {
            NavigationSessionStore.clear()
            liveActivity.endAll()
            NotificationService.shared.cancelNavigationNotifications()
            return
        }

        let eng = NavigationEngine(
            route: snap.route,
            mode: snap.vehicle,
            destination: snap.destination.location,
            destinationName: snap.destinationName,
            viaPoints: snap.viaPoints,
            isGpx: snap.isGpxRoute,
            speedLimitSetting: speedLimitSetting,
            northUpLocked: northUpLocked,
            voiceEnabled: voiceEnabled,
            headingBack: snap.headingBack
        )
        eng.updateHeading(headingDeg)
        engine = eng
        selectedPlace = snap.destination
        destinationName = snap.destinationName.isEmpty ? "Tujuan" : snap.destinationName
        viaPoints = snap.viaPoints
        vehicle = snap.vehicle
        avoidTolls = snap.avoidTolls
        isGpxRoute = snap.isGpxRoute
        routes = [eng.route]
        selectedRouteIndex = 0
        weatherSummary = nil
        routingError = nil
        isRouting = false
        isNavigating = true
        activeSheet = nil
        droppedPin = nil
        turnGate.reset()
        lastPersistedViaCount = eng.viaPoints.count
        location.setActivityType(for: snap.vehicle)
        location.requestAlwaysIfNeeded()
        location.resumeIfAuthorized()

        // Pulihkan posisi terakhir agar HUD tidak kosong sebelum GPS pertama masuk.
        isRestoringSession = true
        if let saved = snap.lastLocation, saved.isValid {
            currentLocation = saved
            hasFix = true
            let loc = CLLocation(latitude: saved.lat, longitude: saved.lon)
            lastRawLocation = loc
            let events = eng.update(location: loc)
            handle(events)
        }
        isRestoringSession = false

        guard isNavigating else { return }
        applyHUD()
        if hasFix {
            bridge.center(on: currentLocation, zoom: 17.0)
        } else {
            bridge.fit(eng.route.geometry)
        }
        showNotice("Navigasi dilanjutkan ke \(destinationName).")
        saveNavigationSession()
    }

    /// Pengguna mengetuk notifikasi K-Maps: pastikan layar navigasi (bukan layar kosong) yang tampil.
    private func handleNotificationTap(_ id: String) {
        guard Self.navigationNotificationIds.contains(id) else { return }
        if !isNavigating {
            restoreNavigationSessionIfNeeded()
        }
        guard isNavigating else { return }
        activeSheet = nil
        if hasFix {
            bridge.center(on: currentLocation, zoom: 17.0)
        }
    }
}
