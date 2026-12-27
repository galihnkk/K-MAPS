# Dokumentasi K-Maps

K-Maps adalah aplikasi navigasi iPhone native (Swift + SwiftUI, iOS 17+, iPhone) yang menampilkan peta **Apple Maps (MapKit)** dan mengirim setiap belokan sebagai notifikasi lokal ringkas yang diteruskan **Huawei Health** ke **Huawei Watch GT 5**.

## Daftar Dokumen

| Dokumen | Untuk siapa | Isi |
| --- | --- | --- |
| [INSTALL-IOS.md](INSTALL-IOS.md) | Semua pengguna | Pasang `K-Maps-unsigned.ipa` lewat Sideloadly di Windows, atau build dari Xcode di Mac; izin iOS; pemeriksaan pertama |
| [INSTALL-WATCH.md](INSTALL-WATCH.md) | Pengguna Huawei Watch GT 5 | Menyiapkan Huawei Health, meneruskan notifikasi K-Maps, menguji, dan mengatasi masalah |
| [USAGE.md](USAGE.md) | Semua pengguna | Panduan memakai peta, pencarian, **Rumah/Kantor lewat pencarian atau titik peta**, rute, navigasi, pengaturan jam |
| [CHECKLIST.md](CHECKLIST.md) | Penguji perangkat nyata | Daftar uji lengkap dengan status jujur (saat ini: **belum dijalankan**) |
| [TECHNICAL.md](TECHNICAL.md) | Pengembang | Arsitektur, alur data, layanan eksternal, CI/CD, batasan |
| [CHANGELOG.md](CHANGELOG.md) | Semua | Catatan rilis v1.0.0 |

## Identitas Rilis

| Item | Nilai |
| --- | --- |
| Nama aplikasi | **K-Maps** |
| Versi | `1.0.0` (build `1`) — rilis perdana |
| Bundle id | `id.kmaps.nav` |
| Ekstensi widget / Live Activity | `id.kmaps.nav.widget` (`K-Maps Widget`) |
| Target Xcode | `KMaps` + `KMapsWidget` (`ios/KMaps.xcodeproj`, skema `KMaps`) |
| Artifact CI | `KMaps-unsigned-ipa` → `K-Maps-unsigned.ipa` |
| Repositori | <https://github.com/galihnkk/K-MAPS> |

## Status Verifikasi

- ✅ **Kompilasi & pengemasan** diverifikasi di GitHub Actions (runner `macos-15`, Xcode 16.4, Simulator + perangkat, unsigned).
- ⏳ **Pengujian di iPhone fisik dan Huawei Watch GT 5 belum dijalankan.** Semua butir di [CHECKLIST.md](CHECKLIST.md) berstatus `BELUM DIJALANKAN` sampai ada bukti dari perangkat nyata.
