import SwiftUI
import UIKit

/// Titik singgah (multi-stop) untuk mode touring: urutan singgahan sebelum tujuan akhir.
struct MultiStopSheet: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Cari tempat singgah", text: Binding(
                        get: { model.viaQuery },
                        set: { model.viaTextChanged($0) }
                    ))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    if model.isViaSearching {
                        ProgressView().controlSize(.small)
                    }
                }
                .padding(12)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 16)
                .padding(.top, 8)

                List {
                    if !model.viaPoints.isEmpty {
                        Section("Titik Singgah (urutan)") {
                            ForEach(Array(model.viaPoints.enumerated()), id: \.offset) { index, point in
                                HStack(spacing: 10) {
                                    Text("\(index + 1)")
                                        .font(.caption.weight(.bold))
                                        .frame(width: 24, height: 24)
                                        .background(Color.accentColor.opacity(0.15), in: Circle())
                                        .foregroundStyle(Color.accentColor)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Singgah \(index + 1)").font(.subheadline.weight(.semibold))
                                        Text(String(format: "%.5f, %.5f", point.lat, point.lon))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button(role: .destructive) {
                                        model.removeViaPoint(at: index)
                                    } label: {
                                        Image(systemName: "minus.circle.fill").foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Hapus singgah \(index + 1)")
                                }
                            }
                        }
                    }
                    Section("Hasil Pencarian") {
                        if model.viaSuggestions.isEmpty {
                            Text(model.isViaSearching ? "Mencari…" : "Ketik nama tempat atau alamat (min. 2 huruf), lalu pilih untuk menambah titik singgah.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(model.viaSuggestions) { s in
                                Button {
                                    model.addViaPoint(s)
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(s.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        if !s.subtitle.isEmpty {
                                            Text(s.subtitle)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(2)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Titik Singgah")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Selesai") {
                        model.activeSheet = model.selectedPlace != nil ? .routePreview : nil
                    }
                }
            }
        }
    }
}
