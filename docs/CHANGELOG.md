# Changelog

Semua perubahan penting proyek ini dicatat di dokumen ini. Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/) dan versi mengikuti [Semantic Versioning](https://semver.org/lang/id/).

## [1.0.0] — 2026-12-27

Rilis perdana **K-Maps**: navigasi iPhone untuk Huawei Watch GT 5.

### Ditambahkan

- Peta **Apple Maps (MapKit)** bawaan iOS: vektor, gratis, akurat, tanpa API key; mode gelap/terang; peta mengikuti arah hadap saat navigasi atau dikunci utara ke atas.
- Pin rute (garis utama dengan casing, rute alternatif, mode jelajah/trail), penanda tujuan, titik singgah bernomor, dan penanda posisi pengguna dengan panah arah hadap.
- **Rumah & Kantor fleksibel**: atur dari hasil pencarian tempat, lokasi GPS saat ini, atau pin peta; bisa diganti/dihapus dari Tempat Tersimpan.
- **Tekan lama peta** menjatuhkan pin dan menampilkan kartu aksi: **Rute**, **Rumah**, **Kantor**, **Favorit**.
- Lembar Simpan Tempat dengan pencarian tempat (Photon + Nominatim), lokasi GPS, dan titik peta terakhir.
- Notifikasi jam **minimalis & futuristik**: judul `jarak · arah` (mis. `200 m · Kiri`) dan isi `glyph nama jalan` (mis. `← Jl. Jend. Sudirman`), tanpa seni blok emoji.
- Pratinjau notifikasi jam baru di Pengaturan, auto-hapus (3/5/8 detik atau tetap), anti-spam (jeda 5/10 detik atau tanpa jeda), sakelar utama, dan tombol uji dengan 5 sampel berputar.
- Ikon aplikasi K-Maps baru: huruf **K** geometris minimalis di atas latar malam biru dengan pendar aurora.
- Rute multimoda (mobil, motor, sepeda, jalan kaki, hiking/trail, bus), hindari tol, multi-stop, cuaca tujuan, elevasi hiking, Heading Back.
- Suara navigasi Bahasa Indonesia, Live Activity + Dynamic Island, impor/ekspor GPX, POI terdekat, perekam perjalanan.
- Workflow CI GitHub Actions yang membangun aplikasi tanpa signing, memverifikasi isi paket, dan mengunggah artifact `KMaps-unsigned-ipa`.
- Dokumentasi lengkap: instalasi iOS & jam, panduan pemakaian, checklist uji perangkat nyata, catatan teknis.

### Diubah

- Rebranding penuh dari proyek sebelumnya menjadi **K-Maps** (nama target, bundle id `id.kmaps.nav` / `id.kmaps.nav.widget`, berkas, skema, GPX prefix `kmaps_`, thread notifikasi `kmaps-nav`, User-Agent `K-Maps/1.0`).
- Judul notifikasi non-belokan dibuat senada: `Navigasi Dimulai`, `Rute Dihitung Ulang`, `Tiba di Tujuan`, `Kembali ke Titik Awal`, `Heading Back`, `Keluar Jalur`, `Melebihi Batas Kecepatan`.
- Versi dinaikkan ke `1.0.0` (build `1`).

### Dihapus

- Renderer peta ubin kustom (OpenStreetMap/Carto/OSM.de/ArcGIS) yang menyebabkan peta membeku, beserta cache ubin dan unduhan peta offline.
- Pilihan gaya panah emoji ala RIGTEXNAV dan format notifikasi lamanya.

### Catatan Rilis

- IPA yang dibagikan **belum ditandatangani**; pasang dengan Apple ID Anda melalui Sideloadly/AltStore/Xcode.
- Kompilasi diverifikasi lewat CI; pengujian di iPhone fisik dan Huawei Watch GT 5 belum dijalankan (lihat `docs/CHECKLIST.md`).

[1.0.0]: https://github.com/galihnkk/K-MAPS/releases/tag/v1.0.0
