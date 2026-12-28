import SwiftUI

/// Tempat tersimpan: Rumah, Kantor, Favorit, dan pencarian terakhir.
struct PlacesSheet: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let home = model.home {
                        placeButton(home, icon: "house.fill", tint: .blue)
                            .swipeActions {
                                Button(role: .destructive) { model.removeHome() } label: { Label("Hapus", systemImage: "trash") }
                            }
                            .contextMenu {
                                Button { model.prepareSavePlace(kind: .home) } label: { Label("Ganti lokasi Rumah", systemImage: "house") }
                                Button(role: .destructive) { model.removeHome() } label: { Label("Hapus Rumah", systemImage: "trash") }
                            }
                    } else {
                        Button {
                            model.prepareSavePlace(kind: .home)
                        } label: {
                            addRow(title: "Atur Rumah", subtitle: "Cari tempat, lokasi GPS, atau pilih titik di peta", icon: "house", tint: .blue)
                        }
                    }
                    if let work = model.work {
                        placeButton(work, icon: "briefcase.fill", tint: .indigo)
                            .swipeActions {
                                Button(role: .destructive) { model.removeWork() } label: { Label("Hapus", systemImage: "trash") }
                            }
                            .contextMenu {
                                Button { model.prepareSavePlace(kind: .work) } label: { Label("Ganti lokasi Kantor", systemImage: "briefcase") }
                                Button(role: .destructive) { model.removeWork() } label: { Label("Hapus Kantor", systemImage: "trash") }
                            }
                    } else {
                        Button {
                            model.prepareSavePlace(kind: .work)
                        } label: {
                            addRow(title: "Atur Kantor", subtitle: "Cari tempat, lokasi GPS, atau pilih titik di peta", icon: "briefcase", tint: .indigo)
                        }
                    }
                } header: {
                    Text("Rumah & Kantor")
                } footer: {
                    Text("Bisa lewat Simpan Tempat → Pilih titik di peta, atau tekan lama peta lalu pilih Rumah/Kantor.")
                }

                Section("Favorit (\(model.favorites.count))") {
                    if model.favorites.isEmpty {
                        Text("Belum ada favorit. Buka pratinjau rute lalu tekan ikon ☆, atau gunakan tombol Simpan di layar utama.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(model.favorites) { place in
                            placeButton(place, icon: "star.fill", tint: .yellow)
                                .swipeActions {
                                    Button(role: .destructive) { model.removeFavorite(place) } label: { Label("Hapus", systemImage: "trash") }
                                }
                        }
                    }
                }

                Section("Pencarian Terakhir") {
                    if model.recents.isEmpty {
                        Text("Belum ada riwayat pencarian.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(model.recents) { s in
                            Button {
                                model.selectSuggestion(s)
                            } label: {
                                row(name: s.name, subtitle: s.subtitle, icon: "clock.arrow.circlepath", tint: .gray)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Tempat Tersimpan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Tutup") { model.activeSheet = nil }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        model.prepareSavePlace(kind: .favorite)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Tambah tempat tersimpan")
                }
            }
        }
    }

    private func placeButton(_ place: SavedPlace, icon: String, tint: Color) -> some View {
        Button {
            model.choosePlace(place)
        } label: {
            row(name: place.name, subtitle: place.subtitle, icon: icon, tint: tint)
        }
    }

    private func addRow(title: String, subtitle: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Image(systemName: "plus.circle.fill")
                .foregroundStyle(tint)
        }
    }

    private func row(name: String, subtitle: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
