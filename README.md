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

**K-Maps v1.0.0** adalah rilis perdana aplikasi navigasi iPhone native (Swift + SwiftUI, iOS 17+, iPhone) yang dikembangkan dari [Amazfit Nav v5.0](https://github.com/just-era/amazfit-balance2-nav). Peta memakai **Apple Maps (MapKit)** yang gratis, akurat, dan tanpa API key. Setiap belokan dikirim sebagai **notifikasi lokal iPhone yang ringkas dan futuristik**, lalu diteruskan **Huawei Health** ke Huawei Watch GT 5 — tanpa aplikasi jam dan tanpa Wear Engine.

## ✨ Fitur Utama

- **Peta Apple Maps (MapKit)** — vektor, mulus, gratis, tanpa API key; mode gelap/terang; peta berputar mengikuti arah hadap saat navigasi atau dikunci utara ke atas.
- **Rumah & Kantor dengan tiga cara** — cari nama tempat/alamat, pakai lokasi GPS saat ini, atau **tekan lama peta** lalu jadikan Rumah/Kantor.
- **Peta interaktif** — tekan lama untuk menjatuhkan pin, lalu pilih **Rute**, **Rumah**, **Kantor**, atau **Favorit**.
- **Rute cerdas** — Valhalla (utama) + OSRM (cadangan), multi-moda (mobil, motor, sepeda, jalan kaki, hiking/trail, bus), hindari tol, multi-stop, cuaca tujuan, profil elevasi untuk hiking.
- **Notifikasi jam minimalis** — judul `jarak · arah` (mis. `200 m · Kiri`) dan isi satu panah tipis + nama jalan (mis. `← Jl. Jend. Sudirman`). Dilengkapi auto-hapus, anti-spam, sakelar utama, dan tombol uji dengan sampel berputar.
- **Suara Bahasa Indonesia** — perintah belokan diucapkan saat navigasi.
- **Live Activity & Dynamic Island** — informasi belokan, jarak, ETA, dan batas kecepatan di layar kunci.
- **GPX** — impor jalur GPX dan ekspor rute terpilih.
- **POI terdekat** — SPBU, masjid, kafe/rest area, bengkel, klinik/RS/apotek.
- **Perekam perjalanan** — rekam, ringkasan, dan ekspor GPX.

## ⌚ Tampilan Notifikasi Jam

Notifikasi dirancang ulang dari nol: tenang, sederhana, dan mudah dibaca sekilas.

| Di iPhone (diteruskan Huawei Health) | Di Huawei Watch GT 5 |
| --- | --- |
| **200 m · Kiri**<br>← Jl. Jend. Sudirman | Judul: `200 m · Kiri`<br>Isi: `← Jl. Jend. Sudirman` |

- Satu ID notifikasi tetap → notifikasi baru selalu menggantikan yang lama.
- Dikirim ulang hanya saat arah/jalan berubah, melewati ambang **100 m / 50 m**, atau **jeda anti-spam** habis.
- **Auto-hapus** 3 / 5 / 8 detik atau Tetap Tampil.
- Teks notifikasi lain juga memakai bahasa yang sama tanpa emoji: `Navigasi Dimulai`, `Rute Dihitung Ulang`, `Tiba di Tujuan`, `Heading Back`.

## 📦 Unduh & Pasang

Rilis siap pasang tersedia di halaman **[Releases](../../releases/latest)** (`K-Maps-unsigned.ipa`, build unsigned dari GitHub Actions). IPA **belum ditandatangani**, jadi pasang dengan Apple ID Anda sendiri lewat **Sideloadly** di Windows (tanpa perlu Mac/Xcode) atau AltStore/Xcode.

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
├── tools/make-app-icon.ps1           # Generator ikon K-Maps 1024×1024
├── LICENSE
└── README.md
```

## 📚 Dokumentasi

| Dokumen | Isi |
| --- | --- |
| [docs/INSTALL-IOS.md](docs/INSTALL-IOS.md) | Pasang IPA lewat Sideloadly (Windows) atau build dari Xcode di Mac |
| [docs/INSTALL-WATCH.md](docs/INSTALL-WATCH.md) | Menghubungkan notifikasi K-Maps ke Huawei Health & Watch GT 5 |
| [docs/USAGE.md](docs/USAGE.md) | Panduan memakai peta, mencari tempat, mengatur Rumah/Kantor, navigasi, pengaturan jam |
| [docs/CHECKLIST.md](docs/CHECKLIST.md) | Checklist uji perangkat nyata (status jujur: belum dijalankan) |
| [docs/TECHNICAL.md](docs/TECHNICAL.md) | Arsitektur, alur data, layanan eksternal, CI/CD, dan batasan |
| [docs/CHANGELOG.md](docs/CHANGELOG.md) | Catatan rilis v1.0.0 |
| [docs/README.md](docs/README.md) | Indeks dokumentasi |

## 🧪 Status Verifikasi

| Pemeriksaan | Status |
| --- | --- |
| Kompilasi Swift (Simulator + perangkat, Xcode 16.4, unsigned) di GitHub Actions | ✅ Lulus (lihat tab Actions) |
| Isi paket IPA (`Payload/KMaps.app`, `PlugIns/KMapsWidget.appex`, ikon, bundle id, versi 1.0.0 (1)) | ✅ Diverifikasi CI |
| Uji di iPhone fisik & Huawei Watch GT 5 | ⏳ **Belum dijalankan** — lihat [docs/CHECKLIST.md](docs/CHECKLIST.md) |

K-Maps dibangun di lingkungan tanpa Mac; kompilasi dan pengemasan diverifikasi di CI macOS, sedangkan pengujian perangkat nyata (GPS, notifikasi Huawei Health, latar belakang) harus dijalankan pemilik perangkat dan dicatat di checklist.

## ⚠️ Batasan & Catatan

- **Peta, pencarian, dan rute butuh internet.** Peta dari Apple Maps (MapKit); pencarian dari Photon/Nominatim; rute dari Valhalla/OSRM; elevasi & cuaca dari Open-Meteo; POI dari Overpass. Tidak ada unduhan peta offline.
- **Latensi notifikasi di jam** bergantung pada Huawei Health (biasanya beberapa detik).
- **Auto-hapus** berjalan selama aplikasi hidup di latar belakang; bila iOS menangguhkan aplikasi, penghapusan menyusul saat aplikasi aktif kembali.
- **Apple ID gratis**: aplikasi yang dipasang lewat Sideloadly berhenti setelah 7 hari dan perlu dipasang ulang (akun Developer Program berbayar: 1 tahun).
- K-Maps tidak berafiliasi dengan Apple, Huawei, Xiaomi, atau Zepp. Nama dan merek dagang milik pemiliknya masing-masing.

## 🤝 Kredit & Lisensi

- Pengembangan awal & logika navigasi: **[Amazfit Nav v5.0](https://github.com/just-era/amazfit-balance2-nav)** oleh just-era (MIT).
- Peta: Apple Maps (MapKit). Data pencarian/POI: OpenStreetMap contributors (ODbL) via Photon, Nominatim, dan Overpass.
- Rute: Valhalla & OSRM. Cuaca & elevasi: Open-Meteo.
- K-Maps dilisensikan di bawah **[MIT License](LICENSE)**.

<div align="center"><sub>Dibuat dengan tenang untuk perjalanan yang tenang. © 2026 K-Maps</sub></div>
