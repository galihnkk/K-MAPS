# K-Maps iOS — Aplikasi iPhone untuk Huawei Watch GT 5

Aplikasi navigasi iPhone native (Swift + SwiftUI, iOS 17+, iPhone) hasil port dari logika **[Amazfit Nav v5.0](https://github.com/just-era/amazfit-balance2-nav)** (Android). Di **Opsi B**, Huawei Watch GT 5 menerima **notifikasi belokan lewat Huawei Health**; tidak ada aplikasi jam dan tidak ada Wear Engine.

- **Nama aplikasi:** K-Maps (`1.0.1`, build `2`) — pembaruan latar belakang, pemilih titik peta, dan 5 gaya notifikasi.
- **Peta:** Apple Maps via **MapKit** (gratis, akurat, tanpa API key). Renderer ubin kustom dan fitur unduhan offline sudah dihapus.
- **Notifikasi jam:** 5 gaya pilihan — **Ringkas** (default, judul `200 m · Kiri`, isi `← Jl. Jend. Sudirman`), **Panah Besar**, **Jarak Besar**, **Lengkap**, **Klasik**. Auto-hapus, anti-spam, sakelar utama, pratinjau langsung, dan 5 sampel uji berputar.
- **Rumah/Kantor:** bisa diatur dari hasil **pencarian**, **lokasi GPS saat ini**, **pemilih titik di peta** (geser peta + pin tetap di tengah, ala Google Maps), atau **pin peta** tekan lama.
- **Daur hidup:** navigasi tetap berjalan saat pindah aplikasi; snapshot sesi memulihkan rute/tujuan bila proses dihentikan iOS; ketuk notifikasi membuka navigasi aktif; tutup paksa menghapus notifikasi iPhone dan mereset sesi.

> **STATUS:** Kode ini ditulis di mesin Windows tanpa Xcode/Swift, sehingga kompilasi diverifikasi lewat GitHub Actions (`.github/workflows/ios-build.yml`: Simulator + perangkat, Xcode 16.4, unsigned). Lihat hasil run terbaru di tab **Actions**. Aplikasi **belum ditandatangani** dan **belum diuji di iPhone/GT 5 fisik**; seluruh butir di [../docs/CHECKLIST.md](../docs/CHECKLIST.md) berstatus `BELUM DIJALANKAN`.

## Target & Konfigurasi

| Target | Produk | Bundle ID | Keterangan |
|---|---|---|---|
| `KMaps` | `KMaps.app` | `id.kmaps.nav` | Aplikasi utama, iPhone saja, iOS 17.0+ |
| `KMapsWidget` | `KMapsWidget.appex` | `id.kmaps.nav.widget` | Ekstensi WidgetKit untuk Live Activity (Dynamic Island + Lock Screen), tertanam di aplikasi |

- Proyek Xcode: `KMaps.xcodeproj/project.pbxproj` (`objectVersion = 77`, `PBXFileSystemSynchronizedRootGroup` → butuh **Xcode 16+**).
- Folder `KMaps/` dan `KMapsWidget/` disinkronkan otomatis ke target masing-masing; folder `Shared/` ikut kedua target.
- Menambah berkas Swift baru cukup dengan meletakkannya di folder yang sesuai (grup tersinkron) — tidak perlu mengedit `project.pbxproj`.
- `Config/KMaps-Info.plist`: izin lokasi (When In Use + Always), `UIBackgroundModes = location, audio`, `NSSupportsLiveActivities = YES`, `NSSupportsLiveActivitiesFrequentUpdates = YES`.
- `Config/KMapsWidget-Info.plist`: `NSExtensionPointIdentifier = com.apple.widgetkit-extension`.
- Tanpa dependensi pihak ketiga, tanpa CocoaPods/SPM, tanpa SDK Huawei.
- `KMaps/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`: ikon K-Maps 1024×1024 (dibuat dengan `tools/make-app-icon.ps1`, dipilih lewat `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`).
- Versi: `MARKETING_VERSION = 1.0.1`, `CURRENT_PROJECT_VERSION = 2`.
- Nama tampilan: `K-Maps` / `K-Maps Widget`.

## Struktur Berkas

```
ios/
├─ KMaps.xcodeproj/project.pbxproj
├─ Config/
│  ├─ KMaps-Info.plist
│  └─ KMapsWidget-Info.plist
├─ Shared/
│  └─ NavActivityAttributes.swift      # ActivityAttributes + ManeuverStyle
├─ KMaps/
│  ├─ KMapsApp.swift                   # @main, AppDelegate (notifikasi, latar belakang, tutup paksa), inject AppModel.shared
│  ├─ Models/
│  │  └─ Models.swift                  # LatLon, VehicleMode, RouteResult (Codable), NavHUD, PoiCategory, NavFormat, dll.
│  ├─ Services/
│  │  ├─ AppModel.swift                # @MainActor ObservableObject singleton: state & aksi UI, restore sesi, tangani ketukan notifikasi
│  │  ├─ NavigationSessionStore.swift  # snapshot Codable sesi navigasi (UserDefaults v2, aman-NaN)
│  │  ├─ SettingsStore.swift           # UserDefaults: rumah/kantor/favorit/riwayat, tema, suara, batas kecepatan, gaya notifikasi jam
│  │  ├─ RouterService.swift           # Photon (+Nominatim), Valhalla (+OSRM), polyline6, instruksi Indonesia
│  │  ├─ GpxService.swift              # impor/ekspor GPX, elevasi Open-Meteo, Heading Back, waypoint
│  │  ├─ TouringService.swift          # cuaca Open-Meteo, POI Overpass, TripRecorder
│  │  ├─ NavigationEngine.swift        # langkah, peringatan belokan, batas kecepatan, off-route, reroute, Heading Back
│  │  ├─ LocationService.swift         # CLLocationManager bestForNavigation + latar belakang
│  │  ├─ SpeechService.swift           # AVSpeechSynthesizer id-ID
│  │  ├─ NotificationService.swift     # UNUserNotificationCenter + delegate: notifikasi belokan, auto-hapus, uji sesuai gaya, ketukan notifikasi, hapus semua
│  │  ├─ TurnNotificationArt.swift     # 5 gaya notifikasi, sampel uji, gate anti-spam
│  │  └─ LiveActivityManager.swift     # ActivityKit (throttle 1,5 dtk, restart bila tujuan berubah, endAll)
│  ├─ Map/
│  │  └─ MapView.swift                 # MKMapView (Apple Maps): rute, casing, alternatif, waypoint, penanda, tekan lama, rotasi
│  └─ Views/
│     ├─ Theme.swift                   # palet aurora, gradien, glassSurface, PressableStyle, GradientIconTile, Haptics
│     ├─ ContentView.swift             # layar utama, kartu pin peta, SheetRouter, fileImporter GPX, WatchStatusPill
│     ├─ Components.swift              # NavTopBanner, NavBottomBar, SearchBarView, SpeedLimitBadge, dll.
│     ├─ RoutePreviewSheet.swift       # pilih rute/moda, cuaca, multi-stop, ekspor GPX, mulai
│     ├─ SettingsSheet.swift           # hero, Notifikasi Jam (5 gaya + pratinjau + auto-hapus + jeda + uji), peta, suara, tentang
│     ├─ PlacesSheet.swift             # Rumah, Kantor, Favorit, riwayat
│     ├─ MultiStopSheet.swift          # titik singgah
│     ├─ PoiPickerSheet.swift          # POI terdekat
│     ├─ MapPickerSheet.swift          # pemilih titik di peta (pin tengah, reverse geocoding, lokasi saya)
│     ├─ SavePlaceSheet.swift          # simpan tempat: cari / GPS / pilih titik di peta / pin peta
│     ├─ StepsSheet.swift              # daftar langkah rute
│     ├─ TripSummarySheet.swift        # ringkasan rekaman + ekspor GPX
│     └─ GuideSheet.swift              # panduan Huawei Health di dalam aplikasi
└─ KMapsWidget/
   └─ KMapsWidget.swift                # WidgetBundle + ActivityConfiguration (Dynamic Island & Lock Screen)
```

## Fitur

- **Peta Apple Maps (MapKit)** — vektor, mulus, gratis, tanpa API key; mode gelap/terang; kunci utara atau rotasi mengikuti arah hadap saat navigasi; pinch/geser/ketuk dua kali.
- **Pencarian tempat** (Photon, fallback Nominatim), riwayat pencarian, **tekan lama peta** untuk menjatuhkan pin dengan kartu aksi **Rute / Rumah / Kantor / Favorit**.
- **Rumah & Kantor fleksibel** — dipilih lewat pencarian tempat, lokasi GPS saat ini, pemilih titik di peta (geser peta + pin tengah), atau pin peta tekan lama; bisa diganti lewat tekan lama di Tempat Tersimpan.
- **Rute multimoda** (Mobil, Motor, Sepeda, Jalan Kaki, Hiking, Bus), Hindari Tol untuk Mobil/Bus, Valhalla (utama) + OSRM (cadangan), beberapa alternatif rute, multi-stop, cuaca tujuan.
- **Impor/ekspor GPX 1.1** (`kmaps_route_…`, `kmaps_trip_…`), pengayaan elevasi Open-Meteo, waypoint puncak, profil naik/turun.
- **Navigasi** — banner manuver, bilah ETA/kecepatan/pace, suara Bahasa Indonesia, peringatan belokan, tiba di tujuan, batas kecepatan otomatis/tetap (40–100 km/j; motor maks. 80), peringatan melebihi batas.
- **Keluar jalur** — GPX: peringatan tanpa reroute; rute biasa: hitung ulang otomatis. **Heading Back** otomatis (Hiking/Jalan di GPX) atau manual.
- **Notifikasi jam 5 gaya** — **Ringkas** (default: `200 m · Kiri` / `← Jl. Jend. Sudirman`), **Panah Besar**, **Jarak Besar**, **Lengkap**, **Klasik**; satu ID notifikasi tetap; auto-hapus 3/5/8 dtk atau tetap; anti-spam 5/10 dtk atau tanpa jeda; gate mengirim ulang saat arah/jalan berubah atau melewati ambang 100 m / 50 m; tombol uji dengan 5 sampel berputar sesuai gaya; pengaturan di `UserDefaults` (`watch_auto_dismiss_seconds`, `watch_cooldown_seconds`, `watch_notification_style`).
- **Tahan pindah aplikasi & tutup paksa** — snapshot sesi (`NavigationSessionSnapshot`) disimpan saat mulai/reroute/Heading Back/masuk latar belakang dan dipulihkan saat dibuka kembali (≤12 jam); ketukan notifikasi membuka navigasi aktif; `applicationWillTerminate` menghapus snapshot, notifikasi K-Maps, Live Activity, GPS, dan suara.
- **Live Activity** — Dynamic Island (ringkas, minimal, diperluas) + Lock Screen.
- **POI terdekat** (Overpass) dan **perekam perjalanan** + ekspor GPX.

## Catatan Teknis & Risiko yang Belum Terverifikasi di Perangkat

1. **Verifikasi kompilasi lewat CI.** Setiap perubahan kode diverifikasi `.github/workflows/ios-build.yml` (Xcode 16.4, Simulator + perangkat).
2. **`project.pbxproj` tulisan tangan.** Bila Xcode 16 menolak membuka, buat proyek baru (iOS App, SwiftUI, nama `KMaps`), tambahkan target Widget Extension `KMapsWidget`, lalu seret folder `KMaps/`, `Shared/`, dan `KMapsWidget/`; salin kunci `Info.plist` dari `Config/`.
3. **Notifikasi latar belakang & daur hidup.** `UIBackgroundModes = location` + `allowsBackgroundLocationUpdates` menjaga GPS hidup saat terkunci, tetapi iOS dapat menangguhkan aplikasi (mis. Low Power Mode). `applicationWillTerminate` umumnya terpanggil saat tutup paksa karena background location aktif, tetapi tidak dijamin untuk aplikasi yang sudah disuspensi; skenario ini wajib diuji di perangkat nyata.
4. **Penerusan ke GT 5** sepenuhnya bergantung pada Huawei Health (izin notifikasi iOS + Notifikasi aplikasi Huawei Health).
5. **Live Activity** butuh Settings iOS → K-Maps → Live Activities aktif.
6. **Kunci API publik** (Photon, Nominatim, Valhalla OSM.de, OSRM, Overpass, Open-Meteo, Apple Maps) dapat membatasi laju; aplikasi menangani kegagalan dengan fallback/pesan, tetapi belum diuji beban nyata.
7. **Polyline**: `RouterService` mendekode polyline6 untuk Valhalla dan polyline5 untuk OSRM.
8. **Apple ID gratis**: build kedaluwarsa setelah 7 hari (pasang ulang lewat Sideloadly/Xcode).

## Mulai di Mac

```bash
cd ios
open KMaps.xcodeproj
```

Lalu ikuti [../docs/INSTALL-IOS.md](../docs/INSTALL-IOS.md) Jalur B (Signing & Capabilities).
