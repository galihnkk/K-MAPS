<div align="center">

# K-Maps

**Peta jernih. Belokan tepat di pergelangan tangan.**
Aplikasi navigasi iPhone native untuk Huawei Watch GT 5.

[![Build iOS App (Unsigned IPA)](https://github.com/galihnkk/K-MAPS/actions/workflows/ios-build.yml/badge.svg)](https://github.com/galihnkk/K-MAPS/actions/workflows/ios-build.yml)
[![Release](https://img.shields.io/github/v/release/galihnkk/K-MAPS?label=release)](https://github.com/galihnkk/K-MAPS/releases/latest)
[![iOS](https://img.shields.io/badge/iOS-17%2B-0b1220?logo=apple&logoColor=white)](#)
[![License](https://img.shields.io/badge/lisensi-MIT-22d3ee)](LICENSE)

</div>

---

**K-Maps v1.0.1** adalah aplikasi navigasi iPhone native (Swift + SwiftUI, iOS 17+, iPhone) yang dikembangkan dari [Amazfit Nav v5.0](https://github.com/just-era/amazfit-balance2-nav). Peta memakai **Apple Maps (MapKit)** yang gratis, akurat, dan tanpa API key. Setiap belokan dikirim sebagai **notifikasi lokal iPhone** (5 gaya pilihan, default minimalis-futuristik), lalu diteruskan **Huawei Health** ke Huawei Watch GT 5 — tanpa aplikasi jam dan tanpa Wear Engine.

## ✨ Fitur Utama

- **Peta Apple Maps (MapKit)** — vektor, mulus, gratis, tanpa API key; mode gelap/terang; peta berputar mengikuti arah hadap saat navigasi atau dikunci utara ke atas.
- **Rumah & Kantor dengan empat cara** — cari nama tempat/alamat, pakai lokasi GPS saat ini, **Pilih titik di peta** (geser peta dan letakkan pin, ala Google Maps, lengkap dengan nama jalan hasil reverse geocoding), atau **tekan lama peta** lalu jadikan Rumah/Kantor.
- **Peta interaktif** — tekan lama untuk menjatuhkan pin, lalu pilih **Rute**, **Rumah**, **Kantor**, atau **Favorit**.
- **Rute cerdas** — Valhalla (utama) + OSRM (cadangan), multi-moda (mobil, motor, sepeda, jalan kaki, hiking/trail, bus), hindari tol, multi-stop, cuaca tujuan, profil elevasi untuk hiking.
- **Notifikasi jam dengan 5 gaya** — **Ringkas** (default: judul `200 m · Kiri`, isi `← Jl. Jend. Sudirman`), **Panah Besar**, **Jarak Besar**, **Lengkap**, dan **Klasik**. Dilengkapi pratinjau langsung, auto-hapus, anti-spam, sakelar utama, dan tombol uji dengan sampel berputar.
- **Tahan pindah aplikasi** — navigasi tetap berjalan saat Anda membuka Instagram, mengunci layar, atau berpindah aplikasi. Bila iOS menghentikan proses di latar belakang, rute dan tujuan dipulihkan otomatis; mengetuk notifikasi K-Maps membuka layar navigasi yang sedang berjalan. Menutup paksa aplikasi dari app switcher menghentikan navigasi, menghapus notifikasi K-Maps di iPhone, dan memulai dari awal saat dibuka lagi.
- **Suara Bahasa Indonesia** — perintah belokan diucapkan saat navigasi.
- **Live Activity & Dynamic Island** — informasi belokan, jarak, ETA, dan batas kecepatan di layar kunci.
- **GPX** — impor jalur GPX dan ekspor rute terpilih.
- **POI terdekat** — SPBU, masjid, kafe/rest area, bengkel, klinik/RS/apotek.
- **Perekam perjalanan** — rekam, ringkasan, dan ekspor GPX.

## ⌚ Tampilan Notifikasi Jam

Pilih gaya favorit di **Pengaturan → Notifikasi Jam**. Contoh untuk belokan kiri 200 m ke Jl. Jend. Sudirman:

| Gaya | Judul | Isi |
| --- | --- | --- |
| **Ringkas** (default) | `200 m · Kiri` | `← Jl. Jend. Sudirman` |
| **Panah Besar** | `⬅️ Kiri` | `200 m · Jl. Jend. Sudirman` |
| **Jarak Besar** | `200 m` | `⬅️ Kiri · Jl. Jend. Sudirman` |
| **Lengkap** | `200 m · Belok kiri` | `⬅️ Kiri di Jl. Jend. Sudirman` |
| **Klasik** | `Kiri dalam 200 m` | `Belok kiri ke Jl. Jend. Sudirman` |

- Satu ID notifikasi tetap → notifikasi baru selalu menggantikan yang lama.
- Dikirim ulang hanya saat arah/jalan berubah, melewati ambang **100 m / 50 m**, atau **jeda anti-spam** habis.
- **Auto-hapus** 3 / 5 / 8 detik atau Tetap Tampil.
- Mengetuk notifikasi K-Maps membuka layar navigasi yang sedang berjalan (tidak reset).
- Teks notifikasi lain tetap ringkas: `Navigasi Dimulai`, `Rute Dihitung Ulang`, `Tiba di Tujuan`, `Heading Back`.

## ⌚ Aplikasi Jam K-Maps Watch (Lite Wearable, eksperimental)

Selain notifikasi Huawei Health, repo ini berisi proyek **aplikasi jam mandiri K-Maps** di [`huawei/watch-lite/`](huawei/watch-lite/) untuk jam Huawei lite wearable (Watch GT 5/GT/GT 6, Watch Fit, Watch D/D2, Watch Ultimate). Aplikasi ini menampilkan HUD peta penuh bergaya K-Maps: peta vektor (demo) atau PNG peta dari companion, panah belokan, jarak, nama jalan, progres, rambu batas kecepatan + getar overspeed, panel trail (pace, waypoint, tanjakan), kompas, zoom, footer elevasi ↔ metrik, tirai hemat baterai otomatis, dan **5 wajah jam** (Aurora, Senja, Hutan, Royal, Monokrom).

- **5 wajah jam** — ketuk pil `K-MAPS` di pita atas untuk membuka panel `WAJAH JAM`, lalu pilih tema; seluruh HUD, peta demo, dan grafik elevasi berganti warna, status menampilkan `Wajah <Nama>`, dan pilihan tersimpan di jam (`@system.storage`, kunci `kmaps.face`) sehingga tetap terpakai saat dibuka ulang. Panel menutup sendiri dan layar tidur setelah ±12 dtk tanpa sentuhan.
- **Mode demo otomatis** — mulai 3,2 dtk setelah dibuka tanpa companion; tiga profil (Motor, Sepeda, Hiking) di rute Jakarta 5 ruas; ketuk badge untuk berganti profil, ketuk footer untuk elevasi/metrik. Pratinjau: buka `huawei/watch-lite/tools/preview/preview.html`.
- **Mode live (Wear Engine)** — menerima telemetri JSON + peta PNG dari companion Android/Huawei dan mengirim perintah zoom/kompas; kompatibel dengan protokol companion [Amazfit Nav v5.0](https://github.com/just-era/amazfit-balance2-nav).
- **Status:** build JS + cek ES5/ukuran (46.748 / 49.152 byte), 291 asersi uji logika Node, dan pratinjau visual di browser (termasuk 5 wajah jam) **lulus di lingkungan pengembang**. **HAP belum dikompilasi/ditandatangani dan belum diuji di jam** — butuh DevEco Studio legacy 3.1 + SDK API 6 + akun Huawei Developer terverifikasi.
- **GT 5 + iPhone = mode demo saja:** Wear Engine tidak mendukung iOS dan `fetch` diblokir pada jam lite yang terpasang ke iPhone. Navigasi live butuh companion Android/Huawei; pindah pasangan jam kemungkinan mereset jam.

Panduan lengkap langkah demi langkah setelah akun Huawei Developer terverifikasi: **[docs/HUAWEI-WATCH.md](docs/HUAWEI-WATCH.md)**.

## 📦 Unduh & Pasang

Rilis siap pasang tersedia di halaman **[Releases](https://github.com/galihnkk/K-MAPS/releases/latest)** (`K-Maps-unsigned.ipa`, build unsigned dari GitHub Actions). IPA **belum ditandatangani**, jadi pasang dengan Apple ID Anda sendiri lewat **Sideloadly** di Windows (tanpa perlu Mac/Xcode) atau AltStore/Xcode.

1. Unduh `K-Maps-unsigned.ipa` dari halaman **Releases**.
2. Di Windows, buka [Sideloadly](https://sideloadly.io/), seret IPA, masukkan **Apple ID** Anda, klik **Start**.
3. Di iPhone: **Settings → General → VPN & Device Management** → percayai sertifikat developer Anda (aktifkan **Developer Mode** bila diminta).
4. Buka **K-Maps**, izinkan **Lokasi**, **Notifikasi**, dan **Live Activities**.
5. Atur Huawei Health agar meneruskan notifikasi K-Maps ke jam (lihat [docs/INSTALL-WATCH.md](docs/INSTALL-WATCH.md)).

Panduan lengkap langkah demi langkah: **[docs/INSTALL-IOS.md](docs/INSTALL-IOS.md)** · **[docs/INSTALL-WATCH.md](docs/INSTALL-WATCH.md)**.

> Butuh mengompilasi sendiri? Buka `ios/KMaps.xcodeproj` di Xcode 16 (iOS 17+), atau biarkan GitHub Actions membangunnya di `.github/workflows/ios-build.yml`. Artifact CI bernama `KMaps-unsigned-ipa`.

## 🗂️ Struktur Repositori

```text
.
├── .github/workflows/ios-build.yml   # CI: build Simulator + iPhone (unsigned) → K-Maps-unsigned.ipa
├── docs/                             # Panduan instalasi, pemakaian, uji, teknis, changelog
├── ios/
│   ├── KMaps.xcodeproj               # Proyek Xcode (target KMaps + KMapsWidget)
│   ├── Config/                       # Info.plist aplikasi & widget
│   ├── KMaps/                        # Kode aplikasi (Map, Models, Services, Views, Assets)
│   ├── KMapsWidget/                  # Live Activity / Dynamic Island
│   ├── Shared/                       # ActivityAttributes bersama
│   └── README.md                     # Catatan teknis proyek iOS
├── huawei/
│   ├── README.md                     # Ringkasan aplikasi jam K-Maps Watch (Lite Wearable)
│   └── watch-lite/                   # Proyek jam lite wearable (HML/CSS/JS, id.kmaps.watch)
│       ├── entry/                    # Manifest, halaman HUD, ikon, konfigurasi companion
│       └── tools/                    # Sumber JS, minifier, 291 asersi uji, pratinjau browser
├── tools/make-app-icon.ps1           # Generator ikon K-Maps 1024×1024
├── LICENSE
└── README.md
```

## 📚 Dokumentasi

| Dokumen | Isi |
| --- | --- |
| [docs/INSTALL-IOS.md](docs/INSTALL-IOS.md) | Pasang IPA lewat Sideloadly (Windows) atau build dari Xcode di Mac |
| [docs/INSTALL-WATCH.md](docs/INSTALL-WATCH.md) | Menghubungkan notifikasi K-Maps ke Huawei Health & Watch GT 5 |
| [docs/HUAWEI-WATCH.md](docs/HUAWEI-WATCH.md) | Aplikasi jam K-Maps Watch (Lite Wearable): langkah setelah akun Huawei Developer terverifikasi, signing, build HAP, DevEco Assistant, mode demo vs live, batasan |
| [docs/USAGE.md](docs/USAGE.md) | Panduan memakai peta, mencari tempat, mengatur Rumah/Kantor, navigasi, pengaturan jam |
| [docs/CHECKLIST.md](docs/CHECKLIST.md) | Checklist uji perangkat nyata (status jujur: A1–A6 LULUS; B–E dan W belum dijalankan) |
| [docs/TECHNICAL.md](docs/TECHNICAL.md) | Arsitektur, alur data, layanan eksternal, CI/CD, dan batasan |
| [docs/CHANGELOG.md](docs/CHANGELOG.md) | Catatan rilis v1.0.1, v1.0.0, dan draf K-Maps Watch Lite (belum dirilis) |
| [docs/README.md](docs/README.md) | Indeks dokumentasi |

## 🧪 Status Verifikasi

| Pemeriksaan | Status |
| --- | --- |
| Kompilasi Swift (Simulator + perangkat, Xcode 16.4, unsigned) di GitHub Actions | ✅ Lulus — [run 52327306629](https://github.com/galihnkk/K-MAPS/actions/runs/52327306629) (commit `9497462`) |
| Isi paket IPA (`Payload/KMaps.app`, `PlugIns/KMapsWidget.appex`, ikon, bundle id, versi 1.0.1 (2)) | ✅ Diverifikasi: `id.kmaps.nav` + `id.kmaps.nav.widget`, versi `1.0.1 (2)`, 1.023.411 byte, SHA-256 `a209585c314a6a56f9abba57bc687421ceeddb5b07a3c52b803cf478fe8db6b8` |
| Uji di iPhone fisik & Huawei Watch GT 5 | 🟡 **Sebagian** — A1–A6 (instalasi, izin, peta dasar, stabilitas awal) **LULUS** per laporan pengguna (2026-12-29); butir lain belum dijalankan — lihat [docs/CHECKLIST.md](docs/CHECKLIST.md) |
| Aplikasi jam K-Maps Watch Lite (hanya uji lokal, tanpa perangkat) | ✅ Build minify + cek ES5/ukuran (**46.748 / 49.152 byte**), **291 asersi lulus** (`node tools/test-logic.mjs`), pratinjau browser 466×466 & 408×480 dengan 5 wajah jam. ⛔ **HAP belum dikompilasi/ditandatangani, belum diuji di jam** — lihat [docs/HUAWEI-WATCH.md](docs/HUAWEI-WATCH.md) |

K-Maps dibangun di lingkungan tanpa Mac; kompilasi dan pengemasan diverifikasi di CI macOS. Pengujian perangkat nyata tahap awal (A1–A6: instalasi, izin, peta dasar, stabilitas awal) sudah dicatat; pengujian lanjutan (pencarian/rute, navigasi, GPS latar belakang, notifikasi Huawei Health GT 5, ketuk notifikasi, tutup paksa saat navigasi) harus dijalankan pemilik perangkat dan dicatat di checklist. Pada CI v1.0.1, percobaan pertama dibatalkan GitHub karena job tidak mendapat runner `macos-15` (antrean kapasitas); percobaan ulang (`attempt 2`) lulus.

Aplikasi jam K-Maps Watch Lite ditulis dan diuji di lingkungan tanpa DevEco Studio, tanpa Java/Android SDK, tanpa akun Huawei Developer terverifikasi, dan tanpa jam yang terpasang ke HP Android. Karena itu seluruh pengujiannya bersifat lokal (Node + browser); kompilasi HAP, signing manual, dan pemasangan lewat HUAWEI DevEco Assistant adalah langkah berikutnya yang harus dijalankan pemilik perangkat setelah akun Huawei Developer disetujui.

## ⚠️ Batasan & Catatan

- **Peta, pencarian, dan rute butuh internet.** Peta dari Apple Maps (MapKit); pencarian dari Photon/Nominatim; rute dari Valhalla/OSRM; elevasi & cuaca dari Open-Meteo; POI dari Overpass. Tidak ada unduhan peta offline.
- **Latensi notifikasi di jam** bergantung pada Huawei Health (biasanya beberapa detik).
- **Auto-hapus** berjalan selama aplikasi hidup di latar belakang; bila iOS menangguhkan aplikasi, penghapusan menyusul saat aplikasi aktif kembali.
- **Tutup paksa** dari app switcher menghapus notifikasi K-Maps di Pusat Notifikasi iPhone dan menghentikan navigasi. Notifikasi yang sudah terlanjur diteruskan ke jam GT 5 tidak dapat ditarik kembali oleh aplikasi (batasan Huawei Health).
- **Sesi latar belakang** disimpan hingga 12 jam agar navigasi bisa dilanjutkan bila proses iOS dihentikan sistem; ini bukan pengganti pengujian pada perjalanan nyata.
- **Apple ID gratis**: aplikasi yang dipasang lewat Sideloadly berhenti setelah 7 hari dan perlu dipasang ulang (akun Developer Program berbayar: 1 tahun).
- **Aplikasi jam K-Maps Watch (Lite Wearable)**: GT 5 yang dipasangkan ke iPhone hanya menjalankan **mode demo** — Wear Engine tidak mendukung iOS dan `fetch` diblokir pada jam lite yang terpasang ke iPhone, jadi navigasi live dari K-Maps iPhone tidak bisa dikirim ke aplikasi jam (notifikasi Huawei Health tetap berjalan). Navigasi live butuh companion Android/Huawei; pindah pasangan jam kemungkinan mereset jam dan menghapus aplikasi. HAP belum dikompilasi/ditandatangani dan belum diuji di jam.
- K-Maps tidak berafiliasi dengan Apple, Huawei, Xiaomi, atau Zepp. Nama dan merek dagang milik pemiliknya masing-masing.

## 🤝 Kredit & Lisensi

- Pengembangan awal & logika navigasi: **[Amazfit Nav v5.0](https://github.com/just-era/amazfit-balance2-nav)** oleh just-era (MIT).
- Peta: Apple Maps (MapKit). Data pencarian/POI: OpenStreetMap contributors (ODbL) via Photon, Nominatim, dan Overpass.
- Rute: Valhalla & OSRM. Cuaca & elevasi: Open-Meteo.
- K-Maps dilisensikan di bawah **[MIT License](LICENSE)**.

<div align="center"><sub>Dibuat dengan tenang untuk perjalanan yang tenang. © 2026 K-Maps</sub></div>
