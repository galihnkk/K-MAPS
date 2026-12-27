import SwiftUI
import UIKit

extension PoiCategory {
    var shortLabel: String {
        switch self {
        case .fuel: return "SPBU"
        case .mosque: return "Masjid"
        case .cafe: return "Kafe"
        case .workshop: return "Bengkel"
        case .clinic: return "Klinik"
        }
    }
}

/// Pencarian POI terdekat (SPBU, masjid, kafe/rest area, bengkel, klinik) via Overpass.
struct PoiPickerSheet: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(PoiCategory.allCases) { category in
                            Button {
                                model.loadPois(category)
                            } label: {
                                HStack(spacing: 4) {
                                    Text(category.icon)
                                    Text(category.shortLabel).font(.footnote.weight(.semibold))
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8)
                                .foregroundStyle(model.poiCategory == category ? Color.white : Color.primary)
                                .background(
                                    model.poiCategory == category
                                        ? AnyShapeStyle(Color.accentColor)
                                        : AnyShapeStyle(Color(uiColor: .secondarySystemGroupedBackground)),
                                    in: Capsule()
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }

                if model.isPoiLoading {
                    Spacer()
                    ProgressView("Mencari POI terdekat…")
                    Spacer()
                } else if model.poiResults.isEmpty {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "mappin.slash").font(.title).foregroundStyle(.secondary)
                        Text("Tidak ada \(model.poiCategory.label) dalam radius 3,5 km.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Cari Lagi") { model.loadPois(model.poiCategory) }
                            .font(.footnote.weight(.semibold))
                    }
                    .padding()
                    Spacer()
                } else {
                    List(model.poiResults) { poi in
                        Button {
                            model.choosePoi(poi)
                        } label: {
                            HStack(spacing: 10) {
                                Text(poi.category.icon).font(.title3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(poi.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    Text("\(poi.category.label) • \(NavFormat.distance(poi.distanceMeters))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                            }
                        }
                    }
                }
            }
            .navigationTitle("POI Terdekat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Tutup") { model.activeSheet = nil }
                }
            }
        }
        .onAppear {
            if model.poiResults.isEmpty && !model.isPoiLoading {
                model.loadPois(model.poiCategory)
            }
        }
    }
}
