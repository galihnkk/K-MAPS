import SwiftUI
import UIKit

/// Pratinjau rute: pilihan rute & moda, cuaca, multi-stop, ekspor GPX, langkah, mulai navigasi.
struct RoutePreviewSheet: View {
    @EnvironmentObject var model: AppModel

    private var isFavorite: Bool {
        model.settings.isFavorite(named: model.destinationName)
    }

    private var cardBackground: Color { Color(uiColor: .secondarySystemGroupedBackground) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    if model.isRouting {
                        loadingCard
                    } else if let error = model.routingError, model.routes.isEmpty {
                        errorCard(error)
                    } else if model.routes.isEmpty {
                        emptyCard
                    } else {
                        routeContent
                    }
                }
                .padding(16)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .safeAreaInset(edge: .bottom) { startBar }
            .navigationTitle("Pratinjau Rute")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Tutup") { model.activeSheet = nil }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.toggleFavoriteForDestination()
                    } label: {
                        Image(systemName: isFavorite ? "star.fill" : "star")
                            .foregroundStyle(Color.yellow)
                    }
                    .accessibilityLabel("Simpan ke favorit")
                }
            }
        }
        .sheet(item: $model.shareFile) { file in
            ShareSheet(url: file.url)
        }
    }

    // MARK: - Bagian atas

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: model.isGpxRoute ? "figure.hiking" : "mappin.circle.fill")
                .font(.title2)
                .foregroundStyle(model.isGpxRoute ? Color.accentColor : Color.red)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(model.isGpxRoute ? "JALUR GPX" : "TUJUAN")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(model.destinationName)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.primary)
                if let route = model.selectedRoute {
                    Text("\(NavFormat.distance(route.totalDistanceMeters)) • \(NavFormat.duration(route.totalDurationSeconds)) • \(route.engineUsed)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(cardBackground, in: RoundedRectangle(cornerRadius: 16))
    }

    private var loadingCard: some View {
        HStack(spacing: 12) {
            ProgressView()
            VStack(alignment: .leading, spacing: 2) {
                Text("Mencari rute terbaik…").font(.subheadline.weight(.semibold))
                Text("Valhalla (utama) lalu OSRM bila gagal.").font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground, in: RoundedRectangle(cornerRadius: 16))
    }

    private func errorCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Rute gagal dimuat", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.orange)
            Text(text).font(.subheadline).foregroundStyle(.secondary)
            if let dest = model.selectedPlace {
                PrimaryActionButton(title: "Coba Lagi", systemName: "arrow.clockwise") {
                    model.planRoute(to: dest.location, name: model.destinationName, clearVia: false)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground, in: RoundedRectangle(cornerRadius: 16))
    }

    private var emptyCard: some View {
        Text("Belum ada rute. Pilih tujuan di peta terlebih dahulu.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Isi rute

    @ViewBuilder
    private var routeContent: some View {
        if !model.isGpxRoute {
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle("MODA KENDARAAN")
                VehicleChipsScroll()
            }
        } else {
            HStack(spacing: 8) {
                Image(systemName: "map.fill").foregroundStyle(Color.accentColor)
                Text("Jalur GPX diimpor apa adanya. Moda kendaraan tidak mengubah geometri jalur.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground, in: RoundedRectangle(cornerRadius: 14))
        }

        routeCards
        routeMeta
        actionButtons
        stepsButton
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)
            .padding(.leading, 2)
    }

    private var routeCards: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("PILIH RUTE")
            ForEach(Array(model.routes.enumerated()), id: \.offset) { index, route in
                let selected = model.selectedRouteIndex == index
                Button {
                    model.selectRoute(at: index)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                            .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(route.summaryLabel)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text("\(NavFormat.distance(route.totalDistanceMeters)) • \(NavFormat.duration(route.totalDurationSeconds)) • \(route.engineUsed)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let ele = elevationSummary(route) {
                                Text(ele)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(selected ? Color.accentColor.opacity(0.12) : cardBackground, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? Color.accentColor : Color.clear, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var routeMeta: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "cloud.sun.fill").foregroundStyle(Color.orange)
                if let w = model.weatherSummary {
                    Text(w).font(.footnote.weight(.medium)).foregroundStyle(.primary)
                } else if model.isGpxRoute {
                    Text("Cuaca tidak dimuat untuk jalur GPX.").font(.footnote).foregroundStyle(.secondary)
                } else {
                    Text("Memuat cuaca tujuan…").font(.footnote).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(cardBackground, in: RoundedRectangle(cornerRadius: 14))

            if !model.isGpxRoute {
                Button {
                    model.activeSheet = .multiStop
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill").foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(model.viaPoints.isEmpty ? "Titik singgah (multi-stop)" : "\(model.viaPoints.count) titik singgah")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(model.viaPoints.isEmpty ? "Tambahkan tempat yang dilewati sebelum tujuan." : "Ketuk untuk mengatur titik singgah.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(cardBackground, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var actionButtons: some View {
        Button {
            model.exportSelectedRouteGpx()
        } label: {
            Label("Ekspor Rute ke GPX", systemImage: "square.and.arrow.up")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(cardBackground, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.accentColor)
    }

    private var stepsButton: some View {
        let count = model.selectedRoute?.steps.count ?? 0
        return Button {
            model.activeSheet = .steps
        } label: {
            HStack {
                Label("Langkah Rute (\(count))", systemImage: "list.bullet.indent")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .padding(12)
            .background(cardBackground, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private var startBar: some View {
        VStack(spacing: 5) {
            PrimaryActionButton(
                title: navigationButtonTitle,
                systemName: "location.north.line.fill",
                disabled: model.selectedRoute == nil || model.isRouting
            ) {
                model.startNavigation()
            }
            if model.isGpxRoute {
                Text("Heading Back tersedia saat navigasi (tombol Kembali).")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if model.vehicle == .hike {
                Text("Mode Hiking: profil elevasi, peringatan belokan, dan Heading Back aktif.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.bar)
    }

    private var navigationButtonTitle: String {
        if model.isGpxRoute { return "Mulai Navigasi Jalur GPX" }
        if model.selectedRoute == nil { return "Menyiapkan Rute…" }
        return "Mulai Navigasi (\(model.vehicle.label))"
    }

    private func elevationSummary(_ route: RouteResult) -> String? {
        let eles = route.elevations
        guard eles.count == route.geometry.count, eles.count >= 2 else { return nil }
        var climb = 0.0
        var ref = eles[0]
        var maxEle = eles[0]
        for i in 1..<eles.count {
            let diff = eles[i] - ref
            if diff >= 1.5 {
                climb += diff
                ref = eles[i]
            } else if diff <= -1.5 {
                ref = eles[i]
            }
            if eles[i] > maxEle { maxEle = eles[i] }
        }
        var text = "Elevasi +\(Int(climb.rounded())) m • puncak \(Int(maxEle.rounded())) m"
        if !route.waypoints.isEmpty {
            text += " • \(route.waypoints.count) waypoint"
        }
        return text
    }
}
