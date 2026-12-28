import SwiftUI

/// Pengaturan K-Maps: kanal notifikasi jam (5 gaya pilihan), peta Apple Maps, suara & kecepatan.
struct SettingsSheet: View {
    @EnvironmentObject var model: AppModel

    private let limitOptions = [-1, 40, 50, 60, 80, 100, 0]
    private let autoDismissOptions = [3, 5, 8, 0]
    private let cooldownOptions = [5, 10, 0]

    private var previewSample: WatchNotificationSample {
        TurnNotificationArt.samples[0]
    }

    private var nextSample: WatchNotificationSample {
        model.nextTestSample
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    watchSection
                    mapSection
                    navigationSection
                    aboutSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Pengaturan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Selesai") { model.activeSheet = nil }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Hero

    private var hero: some View {
        HStack(spacing: 14) {
            GradientIconTile(systemName: "location.north.line.fill", size: 56)
            VStack(alignment: .leading, spacing: 3) {
                Text("K-Maps")
                    .font(.system(size: 25, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("Setiap belokan, di pergelangan tangan.")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                HStack(spacing: 6) {
                    Circle()
                        .fill(isWatchLive ? KMapsTheme.accentBright : KMapsTheme.amber)
                        .frame(width: 7, height: 7)
                    Text(heroStatusText)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                KMapsTheme.heroGradient
                Circle()
                    .fill(KMapsTheme.accentBright.opacity(0.38))
                    .frame(width: 170, height: 170)
                    .blur(radius: 42)
                    .offset(x: 115, y: -60)
                Circle()
                    .fill(KMapsTheme.accentBlue.opacity(0.50))
                    .frame(width: 150, height: 150)
                    .blur(radius: 48)
                    .offset(x: 30, y: 75)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: KMapsTheme.accentBlue.opacity(0.28), radius: 16, x: 0, y: 8)
    }

    private var isWatchLive: Bool {
        model.turnNotificationsEnabled && model.notificationAuthorized
    }

    private var heroStatusText: String {
        if !model.turnNotificationsEnabled { return "Notifikasi jam sedang dimatikan" }
        if !model.notificationAuthorized { return "Izin notifikasi iOS belum diberikan" }
        return "Notifikasi jam aktif → Huawei Health → GT 5"
    }

    // MARK: - Notifikasi Jam

    private var watchSection: some View {
        SettingsCard(title: "Notifikasi Jam", icon: "applewatch") {
            Toggle(isOn: Binding(
                get: { model.turnNotificationsEnabled },
                set: { model.setTurnNotifications($0) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Teruskan Belokan ke Jam")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("Notifikasi lokal iPhone → Huawei Health → Huawei Watch GT 5")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(KMapsTheme.accent)

            HStack(spacing: 8) {
                Circle()
                    .fill(model.notificationAuthorized ? KMapsTheme.accent : KMapsTheme.amber)
                    .frame(width: 8, height: 8)
                Text(model.notificationAuthorized ? "Izin notifikasi iOS aktif" : "Izin notifikasi iOS belum diberikan")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                if !model.notificationAuthorized {
                    Button("Izinkan") {
                        Task {
                            _ = await NotificationService.shared.requestAuthorization()
                            await model.refreshNotificationStatus()
                        }
                    }
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .buttonStyle(.borderedProminent)
                    .tint(KMapsTheme.accent)
                    .controlSize(.small)
                }
                Button("Pengaturan iOS") {
                    model.openSystemSettings()
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Gaya Notifikasi")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                Text("Pilih tampilan notifikasi jam dari 5 gaya. Pratinjau di bawah mengikuti gaya yang dipilih.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 6) {
                    ForEach(WatchNotificationStyle.allCases) { style in
                        styleRow(style)
                    }
                }
            }

            WatchNotificationPreview(
                sample: previewSample,
                style: model.watchNotificationStyle,
                autoDismissSeconds: model.watchAutoDismissSeconds
            )

            Text("Notifikasi belokan memakai gaya yang dipilih. \"Ringkas\" adalah default; gaya lain menampilkan panah besar atau detail lebih lengkap.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 8) {
                Text("Auto-Hapus Notifikasi")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                HStack(spacing: 8) {
                    ForEach(autoDismissOptions, id: \.self) { value in
                        ChoiceChip(
                            title: value == 0 ? "Tetap Tampil" : "\(value) dtk",
                            selected: model.watchAutoDismissSeconds == value
                        ) {
                            Haptics.select()
                            model.setWatchAutoDismissSeconds(value)
                        }
                    }
                }
                Text("Notifikasi jam dihapus dari Pusat Notifikasi setelah durasi ini. Bila aplikasi sedang ditangguhkan iOS, penghapusan menyusul saat aplikasi aktif kembali.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Anti-Spam (Jeda Notifikasi)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                HStack(spacing: 8) {
                    ForEach(cooldownOptions, id: \.self) { value in
                        ChoiceChip(
                            title: value == 0 ? "Tanpa Jeda" : "Jeda \(value) dtk",
                            selected: model.watchCooldownSeconds == value
                        ) {
                            Haptics.select()
                            model.setWatchCooldownSeconds(value)
                        }
                    }
                }
                Text("Notifikasi hanya dikirim ulang saat arah atau nama jalan berubah, melewati ambang 100 m / 50 m, atau jeda ini habis. Jam tidak bergetar terus-menerus.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 6) {
                PrimaryActionButton(title: "Kirim Notifikasi Uji ke Jam", systemName: "bell.badge.fill") {
                    model.sendTestNotification()
                }
                Text("Contoh berikutnya (\(model.watchNotificationStyle.label)): \(nextSample.distance) · \(nextSample.kind.titleLabel) • \(nextSample.road). Sampel berputar: kiri, putar balik, bundaran, kanan, lurus.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                model.activeSheet = .guide
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "book.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("Panduan Huawei Health & GT 5")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(KMapsTheme.accent)
                .padding(11)
                .background(KMapsTheme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(PressableStyle(scale: 0.98))
        }
    }

    /// Baris pilihan gaya notifikasi jam beserta contoh judul & isi.
    private func styleRow(_ style: WatchNotificationStyle) -> some View {
        let selected = model.watchNotificationStyle == style
        let sample = previewSample
        let formatted = TurnNotificationArt.format(
            distance: sample.distance,
            kind: sample.kind,
            roadOrDetail: sample.road,
            style: style
        )
        return Button {
            Haptics.select()
            model.setWatchNotificationStyle(style)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(selected ? KMapsTheme.accent : Color.secondary.opacity(0.55))
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 3) {
                    Text(style.label)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text("Judul: \(formatted.title)")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text("Isi: \(formatted.body)")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                selected ? KMapsTheme.accent.opacity(0.10) : Color.primary.opacity(0.04),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(selected ? KMapsTheme.accent.opacity(0.55) : Color.clear, lineWidth: 1.2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityLabel("Gaya \(style.label): judul \(formatted.title), isi \(formatted.body)")
    }

    // MARK: - Peta

    private var mapSection: some View {
        SettingsCard(title: "Peta", icon: "map.fill", gradient: KMapsTheme.amberGradient) {
            Toggle(isOn: Binding(
                get: { model.darkMapMode },
                set: { model.setDarkMap($0) }
            )) {
                settingTitle("Peta Gelap", subtitle: "Warna gelap agar nyaman saat berkendara malam.")
            }
            .tint(KMapsTheme.accent)

            Divider().opacity(0.5)

            Toggle(isOn: Binding(
                get: { model.northUpLocked },
                set: { model.setNorthUpLocked($0) }
            )) {
                settingTitle("Kunci Utara ke Atas", subtitle: "Bila nonaktif, peta berputar mengikuti arah hadap saat navigasi.")
            }
            .tint(KMapsTheme.accent)

            Divider().opacity(0.5)

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(KMapsTheme.accent)
                    .padding(.top, 1)
                Text("Tekan lama peta untuk menjatuhkan pin, lalu pilih Rute, Rumah, Kantor, atau Favorit. Saat menyimpan tempat, pilih \"Pilih titik di peta\" untuk menggeser pin bebas.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Navigasi

    private var navigationSection: some View {
        SettingsCard(title: "Navigasi & Suara", icon: "speaker.wave.2.fill", gradient: KMapsTheme.accentBlueGradient) {
            Toggle(isOn: Binding(
                get: { model.voiceEnabled },
                set: { model.setVoiceEnabled($0) }
            )) {
                settingTitle("Suara Bahasa Indonesia", subtitle: "Perintah belokan diucapkan saat navigasi.")
            }
            .tint(KMapsTheme.accent)

            Divider().opacity(0.5)

            Menu {
                ForEach(limitOptions, id: \.self) { value in
                    Button {
                        Haptics.select()
                        model.setSpeedLimitSetting(value)
                    } label: {
                        if model.speedLimitSetting == value {
                            Label(NavFormat.speedLimitLabel(value), systemImage: "checkmark")
                        } else {
                            Text(NavFormat.speedLimitLabel(value))
                        }
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Batas Kecepatan")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text("Otomatis memperkirakan batas dari rute; peringatan bila kecepatan > batas + 2 km/j.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Text(NavFormat.speedLimitLabel(model.speedLimitSetting))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(KMapsTheme.accent)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
                .contentShape(Rectangle())
            }
        }
    }

    // MARK: - Tentang

    private var aboutSection: some View {
        SettingsCard(title: "Tentang", icon: "info.circle.fill", gradient: KMapsTheme.amberGradient) {
            infoRow("Versi", appVersionText)
            Divider().opacity(0.5)
            infoRow("Peta", "Apple Maps (MapKit)")
            Divider().opacity(0.5)
            infoRow("Mesin rute", "Valhalla (utama) + OSRM")
            Divider().opacity(0.5)
            infoRow("Pencarian", "Photon + Nominatim")
            Divider().opacity(0.5)
            infoRow("Notifikasi jam", "Huawei Health → GT 5")
        }
    }

    private func settingTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .multilineTextAlignment(.trailing)
        }
    }

    private var appVersionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.1"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "2"
        return "\(version) (\(build))"
    }
}

// MARK: - Komponen Pengaturan

/// Kartu bagian Pengaturan dengan judul berikon gradien.
struct SettingsCard<Content: View>: View {
    let title: String
    let icon: String
    var gradient: LinearGradient = KMapsTheme.accentGradient
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 9) {
                GradientIconTile(systemName: icon, size: 30, gradient: gradient)
                Text(title)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                Spacer(minLength: 0)
            }
            content
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.primary.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 5)
    }
}

/// Chip pilihan tunggal (auto-hapus / jeda anti-spam).
struct ChoiceChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(selected ? Color.white : Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity)
                .background {
                    if selected {
                        Capsule().fill(KMapsTheme.accentGradient)
                    } else {
                        Capsule().fill(Color.primary.opacity(0.06))
                    }
                }
                .overlay(Capsule().stroke(Color.white.opacity(selected ? 0.30 : 0.0), lineWidth: 0.7))
                .shadow(color: selected ? KMapsTheme.accentBlue.opacity(0.32) : Color.clear, radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PressableStyle())
    }
}

/// Pratinjau notifikasi jam K-Maps sesuai gaya terpilih (judul + isi persis seperti yang dikirim).
struct WatchNotificationPreview: View {
    let sample: WatchNotificationSample
    let style: WatchNotificationStyle
    let autoDismissSeconds: Int

    private var formatted: (title: String, body: String) {
        TurnNotificationArt.format(
            distance: sample.distance,
            kind: sample.kind,
            roadOrDetail: sample.road,
            style: style
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "applewatch")
                    .font(.system(size: 11, weight: .bold))
                Text("K-MAPS • \(style.label.uppercased())")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                Spacer(minLength: 0)
                Text(autoDismissSeconds > 0 ? "hilang \(autoDismissSeconds) dtk" : "tetap tampil")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
            }
            .foregroundStyle(Color.white.opacity(0.55))

            HStack(alignment: .top, spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(KMapsTheme.accentGradient)
                        .frame(width: 30, height: 30)
                    Image(systemName: "location.north.line.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(formatted.title)
                        .font(.system(size: style.usesBigEmojiArrow ? 28 : 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.65)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.numericText())
                    Text(formatted.body)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.88))
                        .lineLimit(2)
                        .minimumScaleFactor(0.78)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Text("sekarang")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.top, 4)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                KMapsTheme.watchGradient
                Circle()
                    .fill(KMapsTheme.accent.opacity(0.22))
                    .frame(width: 150, height: 150)
                    .blur(radius: 46)
                    .offset(x: 130, y: -50)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [KMapsTheme.accentBright.opacity(0.55), Color.white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.30), radius: 12, x: 0, y: 6)
        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: sample)
        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: style)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pratinjau notifikasi jam: \(formatted.title). \(formatted.body).")
    }
}
