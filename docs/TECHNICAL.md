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
  - `KMaps` → `id.kmaps.nav`, display name `K-Maps`, versi `1.0.1` (build `2`).
  - `KMapsWidget` → `id.kmaps.nav.widget`, display name `K-Maps Widget`, ekstensi WidgetKit untuk Live Activity/Dynamic Island.
- `ios/Config/KMaps-Info.plist` — izin lokasi, `UIBackgroundModes = location, audio`, `NSSupportsLiveActivities = YES`.
- `ios/KMaps/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` — ikon 1024×1024 (dibuat `tools/make-app-icon.ps1`).

## 3. Arsitektur Swift

| Berkas | Peran |
| --- | --- |
| `KMapsApp.swift` | `@main` SwiftUI App + `KMapsAppDelegate` (`UIApplicationDelegate`) untuk delegate notifikasi, simpan snapshot saat latar belakang, dan pembersihan saat tutup paksa |
| `Services/AppModel.swift` | `@MainActor ObservableObject` singleton (`AppModel.shared`) — seluruh state UI, aksi peta/pencarian/rute/tempat tersimpan/pengaturan, koordinasi layanan, pemulihan sesi navigasi |
| `Services/NavigationSessionStore.swift` | Snapshot `Codable` sesi navigasi aktif di `UserDefaults` (kunci `kmaps.active_navigation.v2`; encoder aman-NaN) |
| `Map/MapView.swift` | `NavigationMapView: MKMapView` + `MapRepresentable: UIViewRepresentable` + `MapBridge` + `NavMapContent` |
| `Services/RouterService.swift` | Pencarian (Photon → Nominatim) dan rute (Valhalla → OSRM), polyline6/polyline5, instruksi Bahasa Indonesia |
| `Services/NavigationEngine.swift` | Progres rute, perintah belokan, peringatan jarak, off-route/reroute, Heading Back, batas kecepatan |
| `Services/LocationService.swift` | `CLLocationManager` (`bestForNavigation`, background updates) |
| `Services/SpeechService.swift` | `AVSpeechSynthesizer` (`id-ID`) |
| `Services/NotificationService.swift` | `UNUserNotificationCenter` + delegate: notifikasi lokal, `threadIdentifier = kmaps-nav`, auto-hapus, uji berputar sesuai gaya, penanganan ketukan notifikasi, hapus semua notifikasi |
| `Services/TurnNotificationArt.swift` | `TurnKind` (label + glyph + emoji + frasa), `WatchNotificationStyle` (5 gaya), `WatchNotificationSample`, `TurnNotificationArt.format(..., style:)`, `TurnNotificationGate` |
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
- Pemilih titik: `SavePlaceSheet` → `MapPickerSheet` (MKMapView interaktif dengan pin tetap di tengah, reverse geocoding `CLGeocoder`, tombol lokasi saya) → `onPick(LatLon, String?)` mengisi lokasi & nama tempat.

### Alur notifikasi jam

1. `NavigationEngine` menghasilkan HUD dengan jarak & jenis belokan.
2. `AppModel` memanggil `TurnNotificationArt.format(distance:kind:roadOrDetail:style:)` dengan `watchNotificationStyle` pilihan pengguna (tersimpan di `UserDefaults` kunci `watch_notification_style`, default `.ringkas`).
3. `TurnNotificationGate.shouldSend` menyaring: kirim ulang hanya bila tanda tangan (judul+isi) berubah dan (arah berubah, jalan berubah, melewati ambang 100 m/50 m, atau jeda anti-spam habis).
4. `NotificationService.notifyTurn` mengirim notifikasi lokal dengan ID tetap; auto-hapus dijadwalkan dengan `DispatchQueue.main.asyncAfter` bila durasi > 0.
5. Huawei Health di iPhone yang sama meneruskan notifikasi tersebut ke Huawei Watch GT 5.

Lima gaya tersedia:

| Gaya | Judul | Isi |
| --- | --- | --- |
| `.ringkas` (default) | `200 m · Kiri` | `← Jl. Jend. Sudirman` |
| `.panahBesar` | `⬅️ Kiri` | `200 m · Jl. Jend. Sudirman` |
| `.jarakBesar` | `200 m` | `⬅️ Kiri · Jl. Jend. Sudirman` |
| `.lengkap` | `200 m · Belok kiri` | `⬅️ Kiri di Jl. Jend. Sudirman` |
| `.klasik` | `Kiri dalam 200 m` | `Belok kiri ke Jl. Jend. Sudirman` |

Detail dipotong maks. 36 karakter untuk gaya Ringkas dan 44 karakter untuk gaya lain agar tetap terbaca di layar jam.

### Alur daur hidup & sesi navigasi

- `KMapsAppDelegate.application(_:didFinishLaunchingWithOptions:)` memanggil `NotificationService.shared.configure()` agar `UNUserNotificationCenter.delegate` terpasang sejak awal.
- `ContentView` (`scenePhase`) dan `applicationDidEnterBackground` memanggil `AppModel.onEnterBackground()`; saat `isNavigating`, snapshot disimpan dan GPS dilanjutkan.
- Snapshot (`NavigationSessionSnapshot`) memuat `destination`, `destinationName`, `route`, `viaPoints`, `vehicle`, `isGpxRoute`, `avoidTolls`, `headingBack`, `lastLocation`, `savedAt`. Disimpan saat mulai navigasi, reroute, Heading Back, perubahan titik singgah, dan masuk latar belakang.
- `onAppear`/`onBecomeActive` memanggil `restoreNavigationSessionIfNeeded()`: snapshot ≤12 jam dengan geometri rute valid dibangun ulang menjadi `NavigationEngine` (termasuk `headingBack`), posisi terakhir diputar ulang tanpa mengulang suara (`isRestoringSession`), lalu HUD/peta/Live Activity dilanjutkan. Snapshot kedaluwarsa/tidak valid dibersihkan.
- Navigasi selesai/dihentikan biasa (`finishNavigation`) menghapus snapshot.
- `UNUserNotificationCenterDelegate.userNotificationCenter(_:didReceive:withCompletionHandler:)` meneruskan ID notifikasi ke `AppModel.handleNotificationTap(_:)`; bila handler belum terpasang, ID ditampung di `pendingTapId`. Ketukan pada notifikasi navigasi menutup sheet dan memastikan layar navigasi aktif (memulihkan snapshot bila perlu).
- `applicationWillTerminate` (tutup paksa dari app switcher) memanggil `NotificationService.clearAllNotifications()` (pending + delivered), `AppModel.handleForceQuit()` yang menghapus snapshot, mengakhiri Live Activity, menghentikan GPS/suara, dan mereset state navigasi.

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

Rilis `v1.0.1` (build `2`) diterbitkan di halaman GitHub Releases dengan lampiran `K-Maps-unsigned.ipa` (CI run `52327306629`); rilis `v1.0.0` tetap tersedia sebagai arsip. Pada run tersebut, percobaan pertama dibatalkan karena job tidak mendapat runner `macos-15`; percobaan ulang (`attempt 2`) lulus.

## 6. Batasan & Risiko

- **Belum diuji di perangkat fisik.** Semua verifikasi saat ini hanya kompilasi + pemeriksaan paket di CI.
- **Notifikasi latar belakang** bergantung pada `UIBackgroundModes = location`; iOS dapat menangguhkan aplikasi (mis. Low Power Mode) sehingga auto-hapus tertunda sampai aplikasi aktif kembali.
- **Tutup paksa**: `applicationWillTerminate` tidak dipanggil untuk aplikasi yang sudah disuspensi iOS. Karena navigasi memakai background location, aplikasi umumnya tetap berjalan di latar belakang dan callback ini terpanggil saat ditutup paksa; bila iOS sudah menyuspensikannya lebih dulu, snapshot dapat tersisa dan sesi dilanjutkan saat dibuka (perilaku ini perlu diuji di perangkat nyata).
- **Notifikasi di jam saat tutup paksa**: K-Maps dapat menghapus notifikasi pending/delivered di iPhone, tetapi notifikasi yang sudah terlanjur diteruskan ke GT 5 tidak dapat ditarik kembali (batasan Huawei Health).
- **Penerusan notifikasi ke GT 5** sepenuhnya milik Huawei Health.
- **Tanpa mode offline**: peta, pencarian, dan rute membutuhkan internet.
- **Apple ID gratis**: masa berlaku pemasangan 7 hari.
- **MapKit**: `MKStandardMapConfiguration` dengan `elevationStyle: .flat`; tampilan dan warna mengikuti dukungan iOS 17+.

## 7. Proyek Terpisah — K-Maps Watch Lite (Huawei Lite Wearable)

Di luar aplikasi iOS, folder `huawei/watch-lite/` berisi aplikasi jam mandiri untuk jam Huawei lite wearable (bundle `id.kmaps.watch`, modul `id.kmaps.watch.lite`, `deviceType: liteWearable`, izin hanya `VIBRATE`, versi `1.0.0` code `10000`). Proyek ini **tidak** menyentuh kode atau rilis iOS.

- **Teknologi:** HML + CSS + JavaScript ES5 (tanpa framework), Gradle legacy `com.huawei.ohos:hap:3.1.5.0` (Gradle 7.3), `compileSdkVersion 6`, `compatibleSdkVersion 3`, proguard release nonaktif.
- **Alur sumber:** `tools/index.source.js` (halaman) dan `tools/vendor/wearengine.source.js` (bridge Wear Engine, diadaptasi dari upstream lalu diringkas: tanpa log konsol, `File`, `PeerDeviceClient`, `ping`) diminifikasi oleh `tools/build.mjs` menjadi `pages/index/index.js` dan `common/wearengine.js`. Build juga memeriksa tidak ada `=>`, `const`, `let`, template literal, dan total seluruh `.js` halaman ≤ 47.000 byte (batas Huawei 48 KB = 49.152 byte).
- **Ukuran saat ini:** halaman 39.425 byte, bridge 6.857 byte, total dengan `app.js` + `kmaps-config.js` = **46.748 byte (95,1%)**.
- **Tata letak:** geometri dihitung di JS dari `device.getInfo()` untuk layar bulat 466×466 dan kotak 408×480 (skala proporsional); `config.json` tidak memakai `autoDesignWidth`.
- **5 wajah jam:** palet 35 warna per tema dalam `TH` + `PK` (`pal(i)` → objek `C`): Aurora (default), Senja, Hutan, Royal, Monokrom. `applyFace(idx, silent)` mengikat ulang seluruh warna HUD, peta demo, grafik elevasi, rambu kecepatan, badge, dan baris pemilih; `openFacePicker`/`closeFacePicker`/`pickFace0..4` mengatur overlay `WAJAH JAM`; `saveFace`/`loadFace` menyimpan pilihan ke `@system.storage` kunci `kmaps.face`. Selama panel terbuka, tidur 12 dtk ditunda, lalu panel menutup sendiri lewat `setSleepMode(true)`; latar panel memakai `rgba(4,7,12,0.88)` netral.
- **Sumber data:** mode demo internal (mulai 3,2 dtk tanpa companion; profil Motor/Sepeda/Hiking; rute 5 ruas ~2,1 km) atau pesan Wear Engine dari companion (telemetri JSON `data.message` + peta PNG `internal://app/<nama>`; jam mengirim `{"cmd":"zoom","zoom":N}` dan `{"cmd":"toggleCompass"}`).
- **Konfigurasi companion:** `common/kmaps-config.js` → `phonePkgName: 'id.kmaps.companion'`, `phoneFingerprint` (diisi SHA-256 sertifikat companion saat build), `demoAfterMs: 3200`.
- **Verifikasi lokal:** `node tools/build.mjs`, `node tools/test-logic.mjs` (291 asersi: inisialisasi, siklus demo, badge/footer, mode companion, hemat baterai, geometri kotak, semua glyph panah, 5 wajah jam termasuk penyimpanan & auto-tutup 12 dtk), `node tools/build-preview.mjs` (pratinjau browser).
- **Belum diverifikasi:** kompilasi HAP, signing manual, instalasi via HUAWEI DevEco Assistant, uji jam fisik, dan navigasi live companion. Langkah lengkap: [HUAWEI-WATCH.md](HUAWEI-WATCH.md).
