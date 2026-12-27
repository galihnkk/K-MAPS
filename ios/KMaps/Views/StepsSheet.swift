import SwiftUI

/// Daftar langkah belokan rute terpilih.
struct StepsSheet: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if let route = model.selectedRoute, !route.steps.isEmpty {
                    List {
                        ForEach(Array(route.steps.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .top, spacing: 12) {
                                ManeuverGlyph(maneuver: step.maneuver)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(step.instruction)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    HStack(spacing: 6) {
                                        if !step.streetName.isEmpty && step.maneuver != "arrive" {
                                            Text(step.streetName).lineLimit(1)
                                            Text("•")
                                        }
                                        Text(NavFormat.distance(step.distanceMeters))
                                        if step.durationSeconds > 0 {
                                            Text("•")
                                            Text(NavFormat.duration(step.durationSeconds))
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                Text("\(index + 1)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "list.bullet.indent").font(.title).foregroundStyle(.secondary)
                        Text("Tidak ada langkah rute.").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Langkah Rute")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        model.activeSheet = .routePreview
                    } label: {
                        Label("Kembali", systemImage: "chevron.left")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Tutup") { model.activeSheet = nil }
                }
            }
        }
    }
}
