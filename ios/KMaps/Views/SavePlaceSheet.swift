import SwiftUI

/// Menyimpan Rumah, Kantor, atau Favorit dengan lokasi yang bisa dipilih dari:
/// lokasi GPS saat ini, pin peta (tekan lama), atau hasil pencarian tempat.
struct SavePlaceSheet: View {
    @EnvironmentObject var model: AppModel
    @State private var name = ""
    @State private var searchText = ""
    @State private var results: [PlaceSuggestion] = []
    @State private var isSearching = false
    @State private var searchTask: Task<Void, Never>?

    @State private var selectedLocation: LatLon?
    @State private var locationLabel = ""
    @State private var didInit = false
    @State private var showMapPicker = false

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        selectedLocation != nil && !trimmedName.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nama tempat", text: $name)
                    locationRow
                } header: {
                    Text("Simpan sebagai \(model.saveKind.label)")
                } footer: {
                    Text(footerText)
                }

                Section("Pilih Lokasi") {
                    Button {
                        Haptics.select()
                        showMapPicker = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "mappin.and.ellipse")
                                .foregroundStyle(KMapsTheme.accent)
                                .frame(width: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Pilih titik di peta")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("Geser peta dan letakkan pin seperti Google Maps")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button {
                        Haptics.select()
                        useCurrentLocation()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "location.fill")
                                .foregroundStyle(KMapsTheme.accent)
                                .frame(width: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Gunakan lokasi saya saat ini")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(model.hasFix
                                     ? String(format: "%.5f, %.5f", model.currentLocation.lat, model.currentLocation.lon)
                                     : "Menunggu sinyal GPS…")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    .disabled(!model.hasFix)
                    .opacity(model.hasFix ? 1 : 0.55)

                    if let pin = model.droppedPin, pin.isValid {
                        Button {
                            Haptics.select()
                            selectLocation(pin, label: "Titik peta", replaceName: false)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "mappin")
                                    .foregroundStyle(KMapsTheme.accentBlue)
                                    .frame(width: 22)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Titik peta terakhir")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(String(format: "%.5f, %.5f", pin.lat, pin.lon))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.secondary)
                            TextField("Cari tempat, jalan, atau alamat", text: $searchText)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .submitLabel(.search)
                                .onSubmit { performSearch(searchText) }
                            if isSearching {
                                ProgressView().controlSize(.small)
                            }
                            if !searchText.isEmpty {
                                Button {
                                    searchText = ""
                                    results = []
                                    isSearching = false
                                    searchTask?.cancel()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Hapus pencarian")
                            }
                        }
                        if !results.isEmpty {
                            Divider()
                            ForEach(results) { s in
                                Button {
                                    Haptics.select()
                                    selectLocation(s.location, label: s.name, replaceName: true, fallbackName: s.name)
                                    searchTask?.cancel()
                                    results = []
                                    searchText = ""
                                    isSearching = false
                                } label: {
                                    HStack(alignment: .top, spacing: 10) {
                                        Image(systemName: "mappin.and.ellipse")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(KMapsTheme.accent)
                                            .frame(width: 22)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(s.name)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.primary)
                                                .multilineTextAlignment(.leading)
                                            if !s.subtitle.isEmpty {
                                                Text(s.subtitle)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.leading)
                                            }
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .padding(.vertical, 2)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        } else if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSearching {
                            Text("Ketik minimal 2 huruf. Hasil pencarian muncul di sini.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section {
                    PrimaryActionButton(
                        title: "Simpan \(model.saveKind.label)",
                        systemName: "checkmark.circle.fill",
                        disabled: !canSave
                    ) {
                        guard let location = selectedLocation else { return }
                        model.savePlace(kind: model.saveKind, name: trimmedName, location: location)
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
                }
            }
            .navigationTitle("Simpan Tempat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Batal") {
                        searchTask?.cancel()
                        model.activeSheet = nil
                    }
                }
            }
        }
        .presentationDetents([.large])
        .onAppear(perform: initializeDraft)
        .onChange(of: searchText) { _, text in
            scheduleSearch(text)
        }
        .onDisappear { searchTask?.cancel() }
        .sheet(isPresented: $showMapPicker) {
            MapPickerSheet(
                initial: selectedLocation ?? (model.hasFix ? model.currentLocation : .defaultLocation),
                kindLabel: model.saveKind.label
            ) { location, address in
                let cleanAddress = address?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let label = cleanAddress.isEmpty ? "Titik peta" : cleanAddress
                selectLocation(
                    location,
                    label: label,
                    replaceName: model.saveKind == .favorite,
                    fallbackName: cleanAddress.isEmpty ? nil : cleanAddress
                )
            }
            .environmentObject(model)
        }
    }

    // MARK: - Bagian lokasi terpilih

    @ViewBuilder
    private var locationRow: some View {
        if let location = selectedLocation {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(KMapsTheme.accent)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lokasi terpilih: \(locationLabel.isEmpty ? "Titik" : locationLabel)")
                        .font(.subheadline.weight(.semibold))
                    Text(String(format: "%.5f, %.5f", location.lat, location.lon))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "mappin.slash")
                    .foregroundStyle(KMapsTheme.amber)
                    .padding(.top, 1)
                Text("Belum ada lokasi. Pilih titik di peta, cari tempat, pakai lokasi GPS saat ini, atau tekan lama peta lalu pilih \(model.saveKind.label).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var footerText: String {
        switch model.saveKind {
        case .home:
            return "Rumah muncul sebagai chip cepat di layar utama. Setelah tersimpan, ketuk chip Rumah untuk langsung menghitung rute."
        case .work:
            return "Kantor muncul sebagai chip cepat di layar utama. Setelah tersimpan, ketuk chip Kantor untuk langsung menghitung rute."
        case .favorite:
            return "Favorit muncul di daftar Favorit dan bisa dipilih sebagai tujuan. Untuk menyimpan destinasi hasil pencarian, gunakan ikon ☆ di pratinjau rute."
        }
    }

    // MARK: - Aksi

    private func initializeDraft() {
        guard !didInit else { return }
        didInit = true
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            name = model.saveKind.label
        }
        if let draft = model.saveDraftLocation, draft.isValid {
            selectedLocation = draft
            locationLabel = model.saveDraftLabel ?? "Titik peta"
        } else if model.hasFix {
            selectedLocation = model.currentLocation
            locationLabel = "Lokasi saat ini"
        }
    }

    private func useCurrentLocation() {
        guard model.hasFix else { return }
        selectLocation(model.currentLocation, label: "Lokasi saat ini", replaceName: false)
    }

    private func selectLocation(_ location: LatLon, label: String, replaceName: Bool, fallbackName: String? = nil) {
        selectedLocation = location
        locationLabel = label
        let current = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if replaceName, current.isEmpty || current == model.saveKind.label {
            name = fallbackName ?? label
        }
    }

    private func scheduleSearch(_ text: String) {
        searchTask?.cancel()
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 2 else {
            results = []
            isSearching = false
            return
        }
        isSearching = true
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 320_000_000)
            guard !Task.isCancelled else { return }
            await runSearch(q)
        }
    }

    private func performSearch(_ text: String) {
        searchTask?.cancel()
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 2 else {
            results = []
            isSearching = false
            return
        }
        isSearching = true
        searchTask = Task {
            guard !Task.isCancelled else { return }
            await runSearch(q)
        }
    }

    private func runSearch(_ q: String) async {
        let bias: LatLon? = model.hasFix ? model.currentLocation : nil
        let found = await model.router.searchSuggestions(query: q, bias: bias)
        guard !Task.isCancelled else { return }
        results = found
        isSearching = false
    }
}
