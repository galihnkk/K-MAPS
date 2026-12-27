import SwiftUI
import UIKit

/// Ringkasan rekaman perjalanan + ekspor GPX (kompatibel Strava).
struct TripSummarySheet: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if let s = model.tripSummary {
                    ScrollView {
                        VStack(spacing: 12) {
                            Image(systemName: "flag.checkered")
                                .font(.system(size: 38, weight: .bold))
                                .foregroundStyle(Color.accentColor)
                            Text("Ringkasan Perjalanan")
                                .font(.title3.weight(.bold))
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                stat("Jarak", NavFormat.distance(s.distanceMeters), "point.topleft.down.to.point.bottomright.curvepath")
                                stat("Durasi", NavFormat.duration(s.durationSeconds), "clock")
                                stat("Kecepatan Maks", "\(s.maxSpeedKmh) km/j", "speedometer")
                                stat("Total Tanjakan", "\(s.climbMeters) m", "arrow.up.right")
                                stat("Jumlah Titik GPS", "\(s.pointCount)", "mappin.and.ellipse")
                            }
                            PrimaryActionButton(title: "Ekspor GPX (Strava)", systemName: "square.and.arrow.up") {
                                model.exportRecordedTripGpx()
                            }
                            Button("Tutup") {
                                model.closeTripSummary()
                            }
                            .font(.subheadline.weight(.semibold))
                            .padding(.top, 4)
                        }
                        .padding(16)
                    }
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "flag.checkered").font(.title).foregroundStyle(.secondary)
                        Text("Tidak ada data perjalanan.").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Rekaman Perjalanan")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .sheet(item: $model.shareFile) { file in
            ShareSheet(url: file.url)
        }
    }

    private func stat(_ title: String, _ value: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}
