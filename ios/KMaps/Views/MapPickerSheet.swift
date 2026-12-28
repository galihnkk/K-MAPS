import SwiftUI
import MapKit
import CoreLocation

/// Lembar pemilih titik di peta (ala Google Maps): geser peta dan letakkan pin di tengah
/// pada lokasi yang diinginkan, lalu ketuk "Pilih Titik Ini".
struct MapPickerSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    let initial: LatLon
    let kindLabel: String
    let onPick: (LatLon, String?) -> Void

    @State private var center: LatLon
    @State private var address: String?
    @State private var isGeocoding = false
    @State private var geocodeTask: Task<Void, Never>?
    @State private var lastGeocoded: LatLon?
    @State private var recenterTarget: LatLon?
    @State private var recenterToken = 0

    init(initial: LatLon, kindLabel: String, onPick: @escaping (LatLon, String?) -> Void) {
        self.initial = initial
        self.kindLabel = kindLabel
        self.onPick = onPick
        _center = State(initialValue: initial)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                PinPickerMapView(
                    initial: initial,
                    darkMode: model.darkMapMode,
                    recenterTarget: recenterTarget,
                    recenterToken: recenterToken,
                    onCenterChange: { coord in
                        center = coord
                        scheduleReverseGeocode(for: coord)
                    }
                )
                .ignoresSafeArea(edges: .bottom)

                // Pin tetap di tengah peta; peta yang bergeser di bawahnya.
                pinMarker
                    .allowsHitTesting(false)

                VStack {
                    Spacer()
                    bottomCard
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
            .navigationTitle("Pilih Titik di Peta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Batal") {
                        geocodeTask?.cancel()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.tap()
                        guard model.hasFix else { return }
                        recenterTarget = model.currentLocation
                        recenterToken += 1
                    } label: {
                        Image(systemName: "location.fill")
                    }
                    .disabled(!model.hasFix)
                    .accessibilityLabel("Kembali ke lokasi saya")
                }
            }
        }
        .onAppear {
            scheduleReverseGeocode(for: initial)
        }
        .onDisappear {
            geocodeTask?.cancel()
        }
    }

    // MARK: - Pin tengah

    private var pinMarker: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(KMapsTheme.accentGradient)
                    .frame(width: 36, height: 36)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2.5))
                    .shadow(color: Color.black.opacity(0.35), radius: 6, x: 0, y: 4)
                Image(systemName: "mappin")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(.white)
            }
            PinTip()
                .fill(Color.white)
                .frame(width: 14, height: 10)
                .offset(y: -1.5)
                .shadow(color: Color.black.opacity(0.28), radius: 2, x: 0, y: 2)
        }
        .offset(y: -23)
        .accessibilityHidden(true)
    }

    // MARK: - Kartu bawah

    private var bottomCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                ZStack {
                    Circle()
                        .fill(KMapsTheme.accent.opacity(0.14))
                        .frame(width: 34, height: 34)
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(KMapsTheme.accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(address ?? (isGeocoding ? "Mencari alamat…" : "Titik di peta"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Text(String(format: "%.5f, %.5f", center.lat, center.lon))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                if isGeocoding {
                    ProgressView().controlSize(.small)
                }
            }

            Text("Geser peta hingga pin tepat berada di lokasi \(kindLabel) yang Anda inginkan.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            PrimaryActionButton(title: "Pilih Titik Ini", systemName: "checkmark.circle.fill") {
                geocodeTask?.cancel()
                onPick(center, address)
                dismiss()
            }
        }
        .padding(14)
        .glassSurface(cornerRadius: 22)
    }

    // MARK: - Reverse geocoding (nama tempat dari titik)

    private func scheduleReverseGeocode(for coord: LatLon) {
        guard coord.isValid else { return }
        if let last = lastGeocoded, last.distance(to: coord) < 10 { return }
        geocodeTask?.cancel()
        address = nil
        isGeocoding = true
        geocodeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled else { return }
            let placemarks = try? await CLGeocoder().reverseGeocodeLocation(coord.clLocation)
            guard !Task.isCancelled else { return }
            isGeocoding = false
            lastGeocoded = coord
            if let placemark = placemarks?.first {
                address = Self.addressLabel(from: placemark)
            } else {
                address = nil
            }
        }
    }

    private static func addressLabel(from placemark: CLPlacemark) -> String? {
        if let name = placemark.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            return name
        }
        let parts = [placemark.thoroughfare, placemark.subLocality, placemark.locality]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}

/// Ujung bawah pin (segitiga mengarah ke titik tengah peta).
private struct PinTip: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Peta MKMapView untuk memilih titik

private struct PinPickerMapView: UIViewRepresentable {
    let initial: LatLon
    let darkMode: Bool
    let recenterTarget: LatLon?
    let recenterToken: Int
    let onCenterChange: (LatLon) -> Void

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView(frame: CGRect(x: 0, y: 0, width: 360, height: 560))
        map.delegate = context.coordinator
        map.preferredConfiguration = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        map.overrideUserInterfaceStyle = darkMode ? .dark : .light
        map.isRotateEnabled = false
        map.isPitchEnabled = false
        map.isZoomEnabled = true
        map.isScrollEnabled = true
        map.showsCompass = false
        map.showsScale = false
        map.showsUserLocation = false

        let region = MKCoordinateRegion(center: initial.coordinate, latitudinalMeters: 800, longitudinalMeters: 800)
        map.setRegion(region, animated: false)
        context.coordinator.lastRecenterToken = recenterToken
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        context.coordinator.parent = self
        let style: UIUserInterfaceStyle = darkMode ? .dark : .light
        if map.overrideUserInterfaceStyle != style {
            map.overrideUserInterfaceStyle = style
        }
        if context.coordinator.lastRecenterToken != recenterToken, let target = recenterTarget, target.isValid {
            context.coordinator.lastRecenterToken = recenterToken
            let region = MKCoordinateRegion(center: target.coordinate, latitudinalMeters: 700, longitudinalMeters: 700)
            map.setRegion(region, animated: true)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: PinPickerMapView
        var lastRecenterToken = 0

        init(_ parent: PinPickerMapView) {
            self.parent = parent
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            let coord = LatLon(mapView.centerCoordinate)
            guard coord.isValid else { return }
            let handler = parent.onCenterChange
            DispatchQueue.main.async {
                handler(coord)
            }
        }
    }
}
