import SwiftUI
import UniformTypeIdentifiers

/// Layar utama: peta Apple Maps (MapKit) penuh + pencarian, aksi cepat, chip kendaraan, HUD navigasi.
struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var showGpxImporter = false

    private var gpxTypes: [UTType] {
        var types: [UTType] = [.xml]
        if let gpx = UTType(filenameExtension: "gpx") {
            types.insert(gpx, at: 0)
        }
        return types
    }

    var body: some View {
        ZStack {
            MapRepresentable(model: model)
                .ignoresSafeArea()

            VStack(spacing: 9) {
                if model.isNavigating {
                    NavTopBanner()
                        .transition(.move(edge: .top).combined(with: .opacity))
                } else {
                    SearchBarView()
                        .transition(.move(edge: .top).combined(with: .opacity))
                    if !model.suggestions.isEmpty {
                        SuggestionsCard()
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

                Spacer(minLength: 0)

                if let notice = model.notice {
                    NoticeToast(text: notice) { model.notice = nil }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if model.isNavigating {
                    NavBottomBar()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    bottomControls
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
            .padding(.bottom, 6)
            .animation(.spring(response: 0.38, dampingFraction: 0.86), value: model.isNavigating)
            .animation(.snappy(duration: 0.26), value: model.notice)
            .animation(.snappy(duration: 0.26), value: model.suggestions.isEmpty)
        }
        .onAppear { model.onAppear() }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                model.onBecomeActive()
            case .background:
                model.onEnterBackground()
            case .inactive:
                break
            @unknown default:
                break
            }
        }
        .sheet(item: $model.activeSheet) { sheet in
            SheetRouter(sheet: sheet)
                .environmentObject(model)
                .tint(KMapsTheme.accent)
        }
        .fileImporter(isPresented: $showGpxImporter, allowedContentTypes: gpxTypes, allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    model.importGpx(url: url)
                }
            case .failure:
                model.showNotice("Gagal membuka pemilih berkas GPX.")
            }
        }
    }

    // MARK: - Kontrol bawah (mode jelajah)

    @ViewBuilder
    private var bottomControls: some View {
        VStack(spacing: 9) {
            if let pin = model.droppedPin {
                DroppedPinCard(pin: pin)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if model.selectedPlace != nil && (!model.routes.isEmpty || model.isRouting) {
                DestinationBar()
            }

            HStack(spacing: 8) {
                WatchStatusPill()
                if model.isRecording {
                    RecordingPill()
                }
                Spacer(minLength: 0)
                MapCircleButton(systemName: "location.fill", label: "Kembali ke lokasi saya", highlighted: true) {
                    model.bridge.center(on: model.currentLocation, zoom: 16.5)
                }
                MapCircleButton(systemName: "plus", label: "Perbesar peta") {
                    model.bridge.zoom(by: 1)
                }
                MapCircleButton(systemName: "minus", label: "Perkecil peta") {
                    model.bridge.zoom(by: -1)
                }
            }

            VehicleChipsScroll()

            quickActionsRow
        }
    }

    private var quickActionsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ActionChip(title: "Rumah", systemName: "house.fill") { quickGo(to: model.home, kind: .home) }
                ActionChip(title: "Kantor", systemName: "briefcase.fill") { quickGo(to: model.work, kind: .work) }
                ActionChip(title: "Favorit", systemName: "star.fill") { model.activeSheet = .favorites }
                ActionChip(title: "GPX", systemName: "map.fill") { showGpxImporter = true }
                ActionChip(title: "POI", systemName: "mappin.and.ellipse") { model.openPoiPicker() }
                ActionChip(
                    title: model.isRecording ? "Stop Rekam" : "Rekam",
                    systemName: model.isRecording ? "stop.circle.fill" : "record.circle",
                    tint: .red,
                    filled: model.isRecording
                ) {
                    model.toggleRecording()
                }
                ActionChip(title: "Simpan", systemName: "bookmark.fill") {
                    model.prepareSavePlace(kind: .favorite)
                }
                ActionChip(title: "Pengaturan", systemName: "gearshape.fill") {
                    model.activeSheet = .settings
                }
            }
            .padding(.vertical, 3)
            .padding(.horizontal, 2)
        }
    }

    private func quickGo(to place: SavedPlace?, kind: SavePlaceKind) {
        if let place {
            model.planRoute(to: place.location, name: place.name)
        } else {
            model.prepareSavePlace(kind: kind)
        }
    }
}

// MARK: - Kartu titik peta (tekan lama)

/// Kartu aksi untuk pin hasil tekan-lama: jadikan rute, Rumah, Kantor, atau Favorit.
private struct DroppedPinCard: View {
    @EnvironmentObject var model: AppModel
    let pin: LatLon

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 9) {
                ZStack {
                    Circle().fill(KMapsTheme.accent.opacity(0.16)).frame(width: 32, height: 32)
                    Image(systemName: "mappin")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(KMapsTheme.accent)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Titik Peta")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(String(format: "%.5f, %.5f", pin.lat, pin.lon))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button {
                    Haptics.tap()
                    model.clearDroppedPin()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 19))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Tutup titik peta")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    pinChip(title: "Rute", systemName: "arrow.triangle.turn.up.right.diamond.fill", tint: KMapsTheme.accentBlue, filled: true) {
                        model.routeToDroppedPin()
                    }
                    pinChip(title: "Rumah", systemName: "house.fill", tint: KMapsTheme.accent) {
                        model.saveDroppedPinAs(.home)
                    }
                    pinChip(title: "Kantor", systemName: "briefcase.fill", tint: KMapsTheme.accent) {
                        model.saveDroppedPinAs(.work)
                    }
                    pinChip(title: "Favorit", systemName: "star.fill", tint: KMapsTheme.amber) {
                        model.saveDroppedPinAs(.favorite)
                    }
                }
                .padding(.vertical, 1)
            }
        }
        .padding(12)
        .glassSurface(cornerRadius: 22)
    }

    private func pinChip(title: String, systemName: String, tint: Color, filled: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: systemName).font(.system(size: 11, weight: .bold))
                Text(title).font(.system(size: 13, weight: .bold, design: .rounded)).lineLimit(1)
            }
            .foregroundStyle(filled ? Color.white : tint)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background {
                if filled {
                    Capsule().fill(KMapsTheme.accentGradient)
                } else {
                    Capsule().fill(tint.opacity(0.14))
                }
            }
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Komponen kecil layar utama

/// Pil status kanal notifikasi jam (Huawei Health → GT 5); ketuk untuk membuka Pengaturan.
private struct WatchStatusPill: View {
    @EnvironmentObject var model: AppModel

    private var isLive: Bool { model.turnNotificationsEnabled && model.notificationAuthorized }

    private var statusColor: Color { isLive ? KMapsTheme.accent : KMapsTheme.amber }

    private var statusText: String {
        if !model.turnNotificationsEnabled { return "Notifikasi mati" }
        if !model.notificationAuthorized { return "Izin belum ada" }
        if model.watchCooldownSeconds > 0 { return "Aktif • jeda \(model.watchCooldownSeconds) dtk" }
        return "Aktif • langsung"
    }

    var body: some View {
        Button {
            Haptics.tap()
            model.activeSheet = .settings
        } label: {
            HStack(spacing: 7) {
                ZStack {
                    Circle().fill(statusColor.opacity(0.16)).frame(width: 28, height: 28)
                    Image(systemName: "applewatch")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(statusColor)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("Jam GT 5")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(statusText)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.leading, 7)
            .padding(.trailing, 12)
            .padding(.vertical, 6)
            .glassSurface(cornerRadius: 20)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Status notifikasi jam: \(statusText). Buka pengaturan.")
    }
}

private struct RecordingPill: View {
    @State private var pulsing = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(KMapsTheme.coral)
                .frame(width: 9, height: 9)
                .scaleEffect(pulsing ? 1.25 : 0.85)
                .opacity(pulsing ? 0.55 : 1.0)
                .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: pulsing)
            Text("Merekam")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(KMapsTheme.coral)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .glassSurface(cornerRadius: 20)
        .onAppear { pulsing = true }
    }
}

private struct NoticeToast: View {
    let text: String
    let dismiss: () -> Void

    var body: some View {
        Button(action: dismiss) {
            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(KMapsTheme.accent)
                Text(text)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .glassSurface(cornerRadius: 18)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityLabel(text)
    }
}

// MARK: - Router sheet

struct SheetRouter: View {
    let sheet: AppSheet
    @EnvironmentObject var model: AppModel

    var body: some View {
        switch sheet {
        case .routePreview:
            RoutePreviewSheet()
        case .settings:
            SettingsSheet()
        case .favorites:
            PlacesSheet()
        case .multiStop:
            MultiStopSheet()
        case .poiPicker:
            PoiPickerSheet()
        case .savePlace:
            SavePlaceSheet()
        case .steps:
            StepsSheet()
        case .tripSummary:
            TripSummarySheet()
        case .guide:
            GuideSheet()
        }
    }
}
