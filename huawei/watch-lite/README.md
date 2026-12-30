# K-Maps Watch Lite — proyek jam (HML/CSS/JS)

Proyek Lite Wearable untuk **K-Maps Watch** (nama tampilan **K-Maps**), dibuat dengan scaffold Gradle legacy (API 6) dan gaya visual K-Maps dengan **5 wajah jam**: **Aurora** (default, navy gelap `#070D18` / `#0B1424`, aksen mint `#2EE6C5`), **Senja** (jingga–magenta), **Hutan** (zamrud–limau), **Royal** (indigo–violet), dan **Monokrom** (hitam putih–grafit).

Panduan pengguna & instalasi (Bahasa Indonesia): **[../../docs/HUAWEI-WATCH.md](../../docs/HUAWEI-WATCH.md)**. Ringkasan folder: [../README.md](../README.md).

## Identitas aplikasi

| Item | Nilai | Letak |
| --- | --- | --- |
| Bundle name | `id.kmaps.watch` | `entry/src/main/config.json` |
| Vendor | `kmaps` | idem |
| Nama modul / package | `id.kmaps.watch.lite` | idem |
| Label di jam | `K-Maps` (7 karakter, batas 22) | idem |
| Versi | `1.0.0` (code `10000`) | idem |
| Tipe perangkat | `["liteWearable"]` | idem |
| Izin | hanya `ohos.permission.VIBRATE` | idem |
| Ikon | `icon.png` 114×114, 12.640 byte | `entry/src/main/resources/base/media/icon.png` |
| `compileSdkVersion` | 6 | `entry/build.gradle` |
| `compatibleSdkVersion` | 3 (menghindari error 47 saat instalasi) | `entry/build.gradle` |
| Plugin Gradle | `com.huawei.ohos:hap:3.1.5.0`, Gradle 7.3 | `build.gradle`, `gradle/wrapper` |
| Proguard release | nonaktif | `entry/build.gradle` |
| `rootProject.name` | `KMapsWatch` | `settings.gradle` |

Catatan: `config.json` sengaja **tidak** memakai `window.autoDesignWidth` seperti proyek upstream. Tata letak dihitung manual oleh halaman dari `device.getInfo()` (`windowWidth`, `windowHeight`, `screenShape`) sehingga tidak terjadi penskalaan ganda.

## Dua tata letak, satu halaman

Halaman membaca ukuran layar jam lalu menghitung semua koordinat, ukuran, dan ukuran font di JS (`applyGeom` di `tools/index.source.js`):

- **Bulat 466×466** (Watch GT 5/GT 4/GT 3/GT 6, Watch Ultimate, Watch D2): pita atas melengkung di tengah atas, footer melengkung di bawah, kolom kiri/kanan mengikuti lengkung lingkaran.
- **Kotak 408×480** (Watch Fit): tata letak persegi dengan margin dan skala proporsional (`k = lebar / 466`); juga dipakai untuk ukuran layar lain dengan lebar berbeda.

Elemen HUD (dari bawah ke atas di `index.hml`):

1. **Peta** — `<canvas id="mapCanvas">` (peta vektor demo) **atau** `<image>` PNG peta dari companion (`hasMap`).
2. **Pita atas** — pil wordmark `K-MAPS` (ketuk untuk membuka pemilih wajah jam), panah belokan (digambar di `<canvas id="arrowCanvas">`), jarak ke belokan, nama jalan, bilah progres belokan.
3. **Kolom kiri** — badge mode (`COBA DEMO` / `DEMO MOTOR` / `DEMO SEPEDA` / `DEMO HIKING`), rambu batas kecepatan (hanya jika ada batas & belum tiba), panel trail (pace, waypoint, sisa jarak, tanjakan ke waypoint).
4. **Kolom kanan** — tombol kompas `N` (kunci utara), total jarak & jam tiba (mode trail), tombol zoom `+` / `−`.
5. **Pita bawah** (ketuk untuk ganti) — footer **elevasi** (grafik `<canvas id="elevCanvas">` + label `Naik/Turun … m`) **atau** footer **metrik** (ETA, SISA, LAJU) + baris status (`Demo Motor • ETA 10:15`, `Siap • Menunggu rute HP`, dst.).
6. **Tirai hemat baterai** — muncul setelah ±12 dtk tanpa sentuhan saat navigasi aktif (jika `autoScreenOff`), berisi `K-MAPS`, `Hemat baterai`, `Ketuk untuk bangun`.
7. **Pemilih wajah jam** — overlay `WAJAH JAM` berisi 5 baris tema; baris aktif ditandai `AKTIF`. Ketuk pil `K-MAPS` untuk membuka, ketuk baris untuk memilih, atau ketuk latar gelap untuk menutup.

### 5 wajah jam

| Indeks | Wajah | Nuansa | Latar | Aksen | Warna pendukung |
| --- | --- | --- | --- | --- | --- |
| 0 | **Aurora** (default) | Malam biru • mint | `#070D18` / `#0B1424` | `#2EE6C5` | cyan `#22D3EE`, biru `#38BDF8` |
| 1 | **Senja** | Jingga • magenta | `#150B12` / `#1B0F18` | `#FF8A5B` | magenta `#FF5D8F`, amber `#FFB86B` |
| 2 | **Hutan** | Zamrud • limau | `#05130E` / `#081A13` | `#34D399` | limau `#A3E635`, teal `#5EEAD4` |
| 3 | **Royal** | Indigo • violet | `#0A091D` / `#0F0D28` | `#8B7CFF` | biru `#60A5FA`, lavender `#C4B5FD` |
| 4 | **Monokrom** | Hitam putih • grafit | `#05080C` / `#0B0F14` | `#F4F6F8` | perak `#C9CFD6`, grafit `#AEB7C2` |

- Setiap wajah adalah palet **35 warna** (`PK` + string hex di `TH`, `tools/index.source.js`); `pal(i)` membangun objek warna `C`, lalu `applyFace(idx, silent)` mengikat ulang semua warna HUD, peta demo, grafik elevasi, rambu kecepatan (normal vs overspeed), badge, panah/status, dan baris pemilih.
- Saat memilih: status menjadi `Wajah <Nama>`, getar pendek, peta demo langsung digambar ulang, dan pilihan disimpan ke `@system.storage` dengan kunci `kmaps.face` (`"0"`–`"4"`). Saat halaman dibuka lagi, `loadFace()` memulihkan pilihan tanpa menimpa status; nilai rusak/di luar 0–4 kembali ke Aurora.
- Panel pemilih tidak menghentikan mode demo. Selama panel terbuka, hitungan tidur 12 dtk ditunda; setelah ±12 dtk panel menutup sendiri lewat `setSleepMode(true)` dan layar masuk tirai hemat baterai. Menutup panel secara manual mengatur ulang hitungan tidur.
- Latar belakang panel memakai satu warna transparan netral `rgba(4,7,12,0.88)` untuk semua tema; warna panel/baris mengikuti palet aktif.

Semua panah (kiri/kanan/lurus/putar balik/bundaran/tiba/trail/off-route/heading-back) digambar sebagai vektor di `arrowCanvas`; tidak ada berkas gambar panah.

## Dua sumber data

### 1. Mode demo (tanpa companion)

Aktif otomatis **3,2 detik** setelah halaman dibuka (`demoAfterMs` di `common/kmaps-config.js`) bila tidak ada pesan dari companion. Ketuk badge untuk berpindah profil:

| Profil | Kecepatan | Batas | Skala gerak | Trail | Waypoint | Tanjakan |
| --- | --- | --- | --- | --- | --- | --- |
| `DEMO MOTOR` | ±44 km/j (berayun 40–48) | 40 km/j → rambu + getar overspeed | 4× | – | – | – |
| `DEMO SEPEDA` | 23 km/j | – | 3× | ✓ | Pos Puncak | 86 m |
| `DEMO HIKING` | 5 km/j | – | 8× | ✓ | Pos 2 | 64 m, pace 12:00/km |

Rute demo 5 ruas (~2.140 m): Jl. Asia Afrika → Jl. Jend. Sudirman → Jl. M.H. Thamrin → Jl. Kebon Sirih → Jl. Menteng Raya. Setelah tiba (`Tiba`, panah tiba, footer metrik), demo mengulang dari awal setelah 5 detik. Profil Motor memakai footer elevasi default; ketuk footer untuk melihat metrik.

Peta demo digambar di canvas: jalan, blok bangunan, rute cyan dengan casing, panah posisi, titik tujuan, dan leg yang sudah dilewati.

### 2. Mode companion (Wear Engine)

Halaman berlangganan pesan Wear Engine lewat bridge di `common/wearengine.js` (sumber: `tools/vendor/wearengine.source.js`, diringkas dari SDK upstream 5.0.2.306 dengan membuang log konsol serta `File`/`PeerDeviceClient`/`ping` yang tidak dipakai). Saat pesan file PNG atau JSON telemetri masuk, mode demo otomatis dihentikan; wajah jam yang aktif tetap dipakai dan warna HUD dihitung ulang saat payload berikutnya masuk.

- **Terima telemetri** — `data.message` berisi JSON (string) dengan field yang dipakai halaman: `active`, `arrived`, `maneuver`, `distanceToTurn`, `turnProgress`, `totalDistance`, `etaSeconds`, `speedKmh`, `speedLimit`, `overspeed`, `streetName`, `nextStreet`, `vehicle`, `arrivalTime`, `zoom`, `northUp`, `trailMode`, `headingBack`, `offRoute`, `offRouteDist`, `autoScreenOff`, `wakeAlert`, `paceText`, `nextWpName`, `nextWpDist`, `nextWpClimb`, `climbAhead`, `descentAhead`, `hasElevation`, `elevBins`.
- **Terima peta** — `data.isFileType && data.name` → gambar peta disimpan sebagai `internal://app/<name>` dan ditampilkan penuh di belakang HUD.
- **Kirim perintah** — tombol zoom mengirim `{"cmd":"zoom","zoom":15..18}` (rentang 14–18, default 16); tombol kompas mengirim `{"cmd":"toggleCompass"}`.
- **Payload tidak aktif** (`active:false`, bukan tiba) → HUD idle: `Siap`, badge amber `COBA DEMO` (bisa diketuk untuk memulai demo), footer metrik `--`.
- **Payload rusak / bukan JSON** diabaikan; halaman tetap di keadaan terakhir.

Konfigurasi tujuan di `entry/src/main/js/default/common/kmaps-config.js`:

```js
var CONFIG = {
  phonePkgName: 'id.kmaps.companion', // package name aplikasi companion K-Maps (Android/Huawei)
  phoneFingerprint: '',               // SHA-256 sertifikat companion, tanpa titik dua
  demoAfterMs: 3200
};
```

`phoneFingerprint` sengaja kosong: isi dengan SHA-256 sertifikat aplikasi companion Anda sebelum membangun HAP. Di sisi companion, daftarkan **watch package** `id.kmaps.watch` dan **SHA-256 sertifikat watch** (dari DevEco Studio / berkas `.cer`) agar Wear Engine mau bertukar pesan.

> Protokol ini kompatibel dengan companion upstream `HuaweiWearBridge.kt` (Amazfit Nav v5.0) setelah package/fingerprint disesuaikan. Lihat batasan iPhone di [../../docs/HUAWEI-WATCH.md](../../docs/HUAWEI-WATCH.md).

## Sumber yang diedit vs hasil build

| Berkas | Peran | Edit manual? |
| --- | --- | --- |
| `tools/index.source.js` | sumber halaman yang mudah dibaca (ES5) | ✅ ya |
| `tools/vendor/wearengine.source.js` | sumber bridge Wear Engine (dari upstream, diringkas untuk K-Maps) | ✅ ya |
| `entry/.../pages/index/index.hml` | tata letak HUD | ✅ ya |
| `entry/.../pages/index/index.css` | gaya dasar komponen | ✅ ya |
| `entry/.../common/kmaps-config.js` | konfigurasi companion | ✅ ya |
| `entry/.../pages/index/index.js` | hasil minify `index.source.js` | ❌ jangan (jalankan `node tools/build.mjs`) |
| `entry/.../common/wearengine.js` | hasil minify `wearengine.source.js` | ❌ jangan (jalankan `node tools/build.mjs`) |
| `tools/preview/*` | hasil `node tools/build-preview.mjs` | ❌ jangan |

Alur edit: ubah `tools/index.source.js` (atau HML/CSS) → `node tools/build.mjs` → `node tools/test-logic.mjs` → `node tools/build-preview.mjs` → periksa `tools/preview/preview.html` di browser.

## Alat di folder `tools/`

- **`build.mjs`** — minifier berbasis token (membuang komentar & spasi, menjaga string/regex), menambahkan `;` pada baris `import` agar hasilnya aman saat digabung modul, lalu memeriksa: tidak ada `=>`, `const`, `let`, template literal di halaman; total seluruh `.js` di bawah `entry/src/main/js/default` dijaga di bawah 47.000 byte (batas Huawei 48 KB = 49.152 byte).
- **`test-logic.mjs`** — menjalankan halaman hasil build di Node dengan stub `@system.device`, `@system.brightness`, `@system.vibrator`, `@system.storage`, `wearengine`, canvas 2D, dan jam. **291 asersi** dalam 8 kelompok: inisialisasi + Wear Engine + auto-demo; siklus demo penuh (belokan, overspeed, tiba, ulang); badge/footer; mode companion (telemetri, file peta, perintah, fallback); hemat baterai; geometri kotak 408×480 (termasuk panel wajah); semua glyph panah + format jarak/ETA; 5 wajah jam (pemilih, warna, penyimpanan, recolor overspeed, auto-tutup 12 dtk).
- **`build-preview.mjs`** — mengubah HML menjadi DOM (stack→div, text→span, canvas/image/button), mengikat `{{ data }}`, `if`, dan `onclick` ke halaman hasil build, lalu menulis `tools/preview/preview.html` + `page-module.js`. Pratinjau menampilkan jam bulat 466×466 dan kotak 408×480 berdampingan; ini **emulasi browser**, bukan rekaman perangkat.

## Hasil build saat ini

| Berkas | Ukuran | Keterangan |
| --- | --- | --- |
| `pages/index/index.js` | 39.425 byte (dari 53.990) | halaman + peta demo + HUD + 5 wajah jam |
| `common/wearengine.js` | 6.857 byte (dari 11.425; sumber upstream asli 17.012) | bridge Wear Engine diringkas |
| `app.js` + `kmaps-config.js` | 466 byte | |
| **Total JS halaman** | **46.748 byte / 49.152 (95,1%)** | batas 48 KB; ambang build 47.000 |
| `index.hml` / `index.css` | 14.118 / 3.121 byte | |
| `icon.png` | 12.640 byte | 114×114 |

## Batasan platform yang membentuk desain ini

- Lite wearable hanya mendukung HML/CSS/JS (ES5), tanpa background service, tanpa GPS berkelanjutan.
- Total JS halaman ≤ 48 KB dan HAP ≤ 10 MB. Fitur 5 wajah jam menambah ±6,6 KB pada halaman (`index.js` 32.810 → 39.425 byte); karena itu bridge Wear Engine diringkas dari 10.805 → 6.857 byte (log konsol, `File`, `PeerDeviceClient`, `ping` dibuang) dan palet dipadatkan agar tetap di bawah batas.
- Pada jam yang dipasangkan ke iPhone, `fetch` diblokir dan Wear Engine tidak tersedia → hanya mode demo yang berjalan.
- Jam layar kotak membutuhkan `distroFilter` bila suatu saat dipublikasikan ke AppGallery.
- Belum ada kompilasi HAP, signing, maupun uji perangkat untuk proyek ini. Langkahnya ada di [../../docs/HUAWEI-WATCH.md](../../docs/HUAWEI-WATCH.md).
