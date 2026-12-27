# Catatan Teknis — K-Maps

## 1. Ringkasan

K-Maps adalah aplikasi iPhone native (Swift 5 + SwiftUI, iOS 17+, iPhone saja) yang:

1. menampilkan peta **Apple Maps** melalui `MKMapView` (framework `MapKit`),
2. mencari tempat, menghitung rute multimoda, dan memandu navigasi belokan demi belokan,
3. mengirim setiap belokan sebagai **notifikasi lokal** yang diteruskan **Huawei Health** ke Huawei Watch GT 5 (Opsi B).

Tidak ada dependensi pihak ketiga, CocoaPods/SPM, SDK Huawei, atau API key peta.

## 2. Struktur Proyek

- `ios/KMaps.xcodeproj/project.pbxproj` — proyek ditulis tangan, `objectVersion = 77`, memakai `PBXFileSystemSynchronizedRootGroup` (butuh Xcode 16+). Folder `KMaps/`, `KMapsWidget/`, dan `Shared/` tersinkron otomatis.
- Target:
  - `KMaps` → `id.kmaps.nav`, display name `K-Maps`, versi `1.0.0` (build `1`).
  - `KMapsWidget` → `id.kmaps.nav.widget`, display name `K-Maps Widget`, ekstensi WidgetKit untuk Live Activity/Dynamic Island.
- `ios/Config/KMaps-Info.plist` — izin lokasi, `UIBackgroundModes = location, audio`, `NSSupportsLiveActivities = YES`.
- `ios/KMaps/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` — ikon 1024×1024 (dibuat `tools/make-app-icon.ps1`).

## 3. Arsitektur Swift

| Berkas | Peran |
| --- | --- |
| `Services/AppModel.swift` | `@MainActor ObservableObject` — seluruh state UI, aksi peta/pencarian/rute/tempat tersimpan/pengaturan, koordinasi layanan |
| `Map/MapView.swift` | `NavigationMapView: MKMapView` + `MapRepresentable: UIViewRepresentable` + `MapBridge` + `NavMapContent` |
| `Services/RouterService.swift` | Pencarian (Photon → Nominatim) dan rute (Valhalla → OSRM), polyline6/polyline5, instruksi Bahasa Indonesia |
| `Services/NavigationEngine.swift` | Progres rute, perintah belokan, peringatan jarak, off-route/reroute, Heading Back, batas kecepatan |
| `Services/LocationService.swift` | `CLLocationManager` (`bestForNavigation`, background updates) |
| `Services/SpeechService.swift` | `AVSpeechSynthesizer` (`id-ID`) |
| `Services/NotificationService.swift` | `UNUserNotificationCenter`: notifikasi lokal, `threadIdentifier = kmaps-nav`, auto-hapus, uji berputar |
| `Services/TurnNotificationArt.swift` | `TurnKind` (label + glyph), `WatchNotificationSample`, `TurnNotificationArt.format`, `TurnNotificationGate` |
| `Services/SettingsStore.swift` | Persistensi `UserDefaults` (Rumah/Kantor/Favorit/riwayat/pengaturan) |
| `Services/GpxService.swift` | Impor/ekspor GPX 1.1, prefix `kmaps_route_`/`kmaps_trip_`, elevasi Open-Meteo |
| `Services/TouringService.swift` | Cuaca & elevasi Open-Meteo, POI Overpass, `TripRecorder` |
| `Services/LiveActivityManager.swift` | ActivityKit (throttle 1,5 dtk) |
| `Views/*` | Antarmuka SwiftUI (tema aurora, kartu kaca, pengaturan, lembar simpan tempat, dll.) |

### Alur peta (MapKit)

- `AppModel` menyusun `NavMapContent` (rute utama, alternatif, waypoint, tujuan, `droppedPin`, posisi pengguna, heading, rotasi, mode gelap, trail) setiap state berubah lalu menugaskannya ke `mapContent`.
- `MapRepresentable.updateUIView` meneruskan `model.mapContent` ke `NavigationMapView.content`; `didSet` memanggil `applyContent(from:)` yang hanya membangun ulang overlay/annotasi bila bagian terkait berubah.
- Overlay rute: `MKPolyline` casing + garis utama (warna berbeda untuk mode gelap, terang, dan trail) + alternatif abu-abu; gaya disimpan per `ObjectIdentifier` polyline.
- Anotasi: `MKMarkerAnnotationView` untuk tujuan (bendera), waypoint (nomor), dan pin tekan-lama; `MKAnnotationView` kustom untuk posisi pengguna (panah berputar).
- Kamera: `MapBridge` (center/fit/zoom) memakai `MKCoordinateRegion` yang dihitung dari level zoom; rotasi memakai `camera.heading`.
- Tekan lama: `UILongPressGestureRecognizer` → `AppModel.handleMapLongPress` → `droppedPin` → kartu `DroppedPinCard` (Rute / Rumah / Kantor / Favorit / tutup).

### Alur notifikasi jam

1. `NavigationEngine` menghasilkan HUD dengan jarak & jenis belokan.
2. `AppModel` memanggil `TurnNotificationArt.format(distance:kind:roadOrDetail:)` → `(title, body)`, mis. `("200 m · Kiri", "← Jl. Jend. Sudirman")`.
3. `TurnNotificationGate.shouldSend` menyaring: kirim ulang hanya bila tanda tangan (judul+isi) berubah dan (arah berubah, jalan berubah, melewati ambang 100 m/50 m, atau jeda anti-spam habis).
4. `NotificationService.notifyTurn` mengirim notifikasi lokal dengan ID tetap; auto-hapus dijadwalkan dengan `DispatchQueue.main.asyncAfter` bila durasi > 0.
5. Huawei Health di iPhone yang sama meneruskan notifikasi tersebut ke Huawei Watch GT 5.

Tidak ada pilihan gaya panah; format di atas adalah satu-satunya format notifikasi belokan.

## 4. Layanan Eksternal

| Kebutuhan | Layanan | Catatan |
| --- | --- | --- |
| Peta | Apple Maps (MapKit) | Gratis, tanpa API key, butuh internet |
| Pencarian | Photon (utama), Nominatim (cadangan) | `User-Agent: K-Maps/1.0 (+https://github.com/galihnkk/K-MAPS)` |
| Rute | Valhalla (utama), OSRM (cadangan) | Polyline6 / Polyline5 |
| Elevasi & cuaca | Open-Meteo | |
| POI | Overpass API | |
| Notifikasi jam | iOS Local Notification → Huawei Health | Tidak ada SDK Huawei |

Layanan publik dapat membatasi laju; aplikasi menangani kegagalan dengan fallback dan pesan kesalahan.

## 5. CI/CD

`.github/workflows/ios-build.yml` (trigger: push/PR yang menyentuh `ios/**` atau workflow, serta `workflow_dispatch`):

1. Pilih Xcode 16.4 di runner `macos-15`, cek skema `KMaps`.
2. Build Simulator (`generic/platform=iOS Simulator`, Debug) untuk verifikasi kompilasi Swift.
3. Build perangkat (`iphoneos`, Release) tanpa signing → `KMaps.app` dengan `PlugIns/KMapsWidget.appex`.
4. Verifikasi Info.plist (bundle id, display name, versi, background modes, Live Activities) dan keberadaan ikon.
5. Kemas `dist/K-Maps-unsigned.ipa` (`Payload/KMaps.app`) dan unggah artifact `KMaps-unsigned-ipa`.
6. Bila gagal, unggah `build-simulator.log` dan `build-device.log` sebagai artifact `ios-build-logs`.

Rilis `v1.0.0` dipublikasikan di halaman GitHub Releases dengan lampiran `K-Maps-unsigned.ipa`.

## 6. Batasan & Risiko

- **Belum diuji di perangkat fisik.** Semua verifikasi saat ini hanya kompilasi + pemeriksaan paket di CI.
- **Notifikasi latar belakang** bergantung pada `UIBackgroundModes = location`; iOS dapat menangguhkan aplikasi (mis. Low Power Mode) sehingga auto-hapus tertunda sampai aplikasi aktif kembali.
- **Penerusan notifikasi ke GT 5** sepenuhnya milik Huawei Health.
- **Tanpa mode offline**: peta, pencarian, dan rute membutuhkan internet.
- **Apple ID gratis**: masa berlaku pemasangan 7 hari.
- **MapKit**: `MKStandardMapConfiguration` dengan `elevationStyle: .flat`; tampilan dan warna mengikuti dukungan iOS 17+.
