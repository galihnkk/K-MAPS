import SwiftUI

/// Panduan singkat di dalam aplikasi: cara notifikasi belokan sampai ke Huawei Watch GT 5 (Opsi B).
struct GuideSheet: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    hero

                    SettingsCard(title: "Cara Kerja (Opsi B)", icon: "bell.badge.fill") {
                        cardLines([
                            "K-Maps memakai peta Apple Maps (MapKit) di iPhone dan tidak mengirim peta ke jam.",
                            "Setiap belokan dikirim sebagai notifikasi lokal iPhone. Ada 5 gaya yang bisa dipilih di Pengaturan: Ringkas (default, judul \"200 m · Kiri\" + isi \"← Jl. Jend. Sudirman\"), Panah Besar, Jarak Besar, Lengkap, dan Klasik.",
                            "Huawei Health di iPhone yang sama meneruskan notifikasi tersebut ke Huawei Watch GT 5.",
                            "Notifikasi hanya diperbarui saat arah/jalan berubah, melewati 100 m / 50 m, atau jeda anti-spam habis; auto-hapus menghilangkannya setelah beberapa detik.",
                            "Pindah ke aplikasi lain atau mengunci iPhone tidak menghentikan navigasi. Bila iOS menghentikan proses K-Maps di latar belakang, sesi navigasi dipulihkan otomatis saat aplikasi dibuka kembali atau saat notifikasi jam diketuk.",
                            "Menutup paksa K-Maps dari app switcher (geser ke atas) menghentikan navigasi, menghapus notifikasi K-Maps di iPhone, dan menghapus sesi tersimpan sehingga aplikasi dimulai dari awal."
                        ])
                    }

                    SettingsCard(title: "Langkah di iPhone", icon: "iphone", gradient: KMapsTheme.accentBlueGradient) {
                        cardLines([
                            "1. Pasang Huawei Health dari App Store dan login dengan akun Huawei Anda.",
                            "2. Izin notifikasi iOS untuk K-Maps harus Aktif (Pengaturan → Notifikasi → K-Maps → Izinkan Notifikasi, Banner, Suara).",
                            "3. Di Pengaturan iOS → Huawei Health → Notifikasi → Izinkan Notifikasi; aktifkan juga Pengaturan Lanjutan/Notifikasi Aplikasi bila muncul.",
                            "4. Di Huawei Health → Perangkat → GT 5 → Notifikasi / Pesan & notifikasi: aktifkan \"Notifikasi aplikasi\" dan pastikan K-Maps tidak diblokir.",
                            "5. Buka kunci iPhone minimal sekali setelah menyalakan Bluetooth agar notifikasi mengalir. Uji dengan tombol \"Kirim Notifikasi Uji ke Jam\" di Pengaturan."
                        ])
                    }

                    SettingsCard(title: "Langkah di Jam GT 5", icon: "applewatch", gradient: KMapsTheme.amberGradient) {
                        cardLines([
                            "1. Jam harus terhubung ke iPhone lewat Huawei Health (Bluetooth aktif, jarak dekat).",
                            "2. Di jam: Pengaturan → Notifikasi → aktifkan notifikasi aplikasi/pesan; atur \"Tampilkan detail\" bila ingin isi teks terlihat.",
                            "3. Saat uji, notifikasi sesuai gaya terpilih (mis. Ringkas: judul \"200 m · Kiri\" dan isi \"← Jl. Jend. Sudirman\") harus muncul di jam. Setiap tekan tombol uji memakai sampel berikutnya (kiri, putar balik, bundaran, kanan, lurus).",
                            "4. Bila tidak muncul: periksa mode Jangan Ganggu di jam/iPhone, izin notifikasi Huawei Health, dan apakah K-Maps diblokir di Huawei Health."
                        ])
                    }

                    SettingsCard(title: "Saat iPhone Terkunci", icon: "lock.fill", gradient: KMapsTheme.accentBlueGradient) {
                        cardLines([
                            "Navigasi memakai GPS latar belakang (izin Lokasi: Selalu). Saat iPhone terkunci atau Anda berpindah ke aplikasi lain, layar iPhone tetap menampilkan notifikasi dan jam meneruskannya.",
                            "Mengetuk notifikasi K-Maps membuka layar navigasi yang sedang berjalan, bukan layar kosong.",
                            "Bila iOS menghentikan proses di latar belakang karena memori, K-Maps memulihkan rute dan tujuan terakhir saat dibuka kembali (snapshot sesi disimpan hingga 12 jam).",
                            "Hindari mode Hemat Baterai saat navigasi panjang."
                        ])
                    }

                    SettingsCard(title: "Batasan", icon: "exclamationmark.triangle.fill", gradient: KMapsTheme.amberGradient) {
                        cardLines([
                            "Latensi notifikasi di jam bergantung pada Huawei Health (biasanya beberapa detik).",
                            "Saat K-Maps ditutup paksa, notifikasi K-Maps di Pusat Notifikasi iPhone ikut dihapus. Notifikasi yang sudah terlanjur diteruskan ke jam GT 5 tidak dapat ditarik kembali oleh aplikasi (batasan Huawei Health).",
                            "Auto-hapus notifikasi berjalan selama aplikasi aktif di latar belakang; bila iOS menangguhkan aplikasi, notifikasi lama bisa tetap terlihat sampai aplikasi aktif kembali.",
                            "K-Maps tidak bisa membaca notifikasi Google Maps atau aplikasi lain (batasan iOS); instruksi belokan dihitung sendiri oleh mesin navigasi K-Maps.",
                            "Peta Apple Maps (MapKit, tanpa API key); rute dari Valhalla/OSRM; pencarian & POI dari Photon, Nominatim, dan Overpass; cuaca & elevasi dari Open-Meteo."
                        ])
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Panduan Huawei Health")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Tutup") { model.activeSheet = nil }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var hero: some View {
        HStack(spacing: 13) {
            GradientIconTile(systemName: "book.fill", size: 50)
            VStack(alignment: .leading, spacing: 3) {
                Text("Dari iPhone ke GT 5")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("Panduan Huawei Health & notifikasi jam")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(17)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                KMapsTheme.heroGradient
                Circle()
                    .fill(KMapsTheme.accentBright.opacity(0.38))
                    .frame(width: 160, height: 160)
                    .blur(radius: 42)
                    .offset(x: 110, y: -55)
                Circle()
                    .fill(KMapsTheme.accentBlue.opacity(0.45))
                    .frame(width: 140, height: 140)
                    .blur(radius: 46)
                    .offset(x: 25, y: 70)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: KMapsTheme.accentBlue.opacity(0.25), radius: 14, x: 0, y: 7)
    }

    private func cardLines(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .top, spacing: 8) {
                    Circle()
                        .fill(KMapsTheme.accent)
                        .frame(width: 5, height: 5)
                        .padding(.top, 6)
                    Text(line)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }
            }
        }
    }
}
