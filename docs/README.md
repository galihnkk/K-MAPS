# Dokumentasi K-Maps

K-Maps adalah aplikasi navigasi iPhone native (Swift + SwiftUI, iOS 17+, iPhone) yang menampilkan peta **Apple Maps (MapKit)** dan mengirim setiap belokan sebagai notifikasi lokal (5 gaya pilihan) yang diteruskan **Huawei Health** ke **Huawei Watch GT 5**.

## Daftar Dokumen

| Dokumen | Untuk siapa | Isi |
| --- | --- | --- |
| [INSTALL-IOS.md](INSTALL-IOS.md) | Semua pengguna | Pasang `K-Maps-unsigned.ipa` lewat Sideloadly di Windows, atau build dari Xcode di Mac; izin iOS; pemeriksaan pertama |
| [INSTALL-WATCH.md](INSTALL-WATCH.md) | Pengguna Huawei Watch GT 5 | Menyiapkan Huawei Health, meneruskan notifikasi K-Maps, menguji, dan mengatasi masalah |
| [USAGE.md](USAGE.md) | Semua pengguna | Panduan memakai peta, pencarian, **Rumah/Kantor lewat pencarian atau titik peta**, rute, navigasi, pengaturan jam |
| [CHECKLIST.md](CHECKLIST.md) | Penguji perangkat nyata | Daftar uji lengkap dengan status jujur (saat ini: **A1–A6 LULUS; lainnya belum dijalankan**) |
| [TECHNICAL.md](TECHNICAL.md) | Pengembang | Arsitektur, alur data, layanan eksternal, CI/CD, batasan |
| [CHANGELOG.md](CHANGELOG.md) | Semua | Catatan rilis v1.0.1 dan v1.0.0 |

## Identitas Rilis

| Item | Nilai |
| --- | --- |
| Nama aplikasi | **K-Maps** |
| Versi | `1.0.1` (build `2`) — pembaruan latar belakang, pemilih titik peta, 5 gaya notifikasi |
| Bundle id | `id.kmaps.nav` |
| Ekstensi widget / Live Activity | `id.kmaps.nav.widget` (`K-Maps Widget`) |
| Target Xcode | `KMaps` + `KMapsWidget` (`ios/KMaps.xcodeproj`, skema `KMaps`) |
| Artifact CI | `KMaps-unsigned-ipa` → `K-Maps-unsigned.ipa` |
| Repositori | <https://github.com/galihnkk/K-MAPS> |

## Status Verifikasi

- ✅ **Kompilasi & pengemasan v1.0.1** lolos di GitHub Actions (runner `macos-15`, Xcode 16.4, Simulator + perangkat, unsigned) — [run 52327306629](https://github.com/galihnkk/K-MAPS/actions/runs/52327306629) percobaan ulang setelah percobaan pertama dibatalkan karena antrean runner. IPA `K-Maps-unsigned.ipa` terverifikasi `1.0.1 (2)` dan diterbitkan di rilis `v1.0.1`.
- 🟡 **Pengujian perangkat nyata sebagian:** A1–A6 di [CHECKLIST.md](CHECKLIST.md) (instalasi, izin, peta Apple Maps tampil & responsif, tidak crash saat dibuka/masuk latar belakang/tutup paksa) dilaporkan **LULUS** pada 2026-12-29. Butir B–E (pencarian/rute, navigasi latar belakang, notifikasi jam GT 5, fitur lain) masih `BELUM DIJALANKAN` sampai ada bukti lebih lanjut.
