# Changelog

Semua perubahan penting proyek ini dicatat di dokumen ini. Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/) dan versi mengikuti [Semantic Versioning](https://semver.org/lang/id/).

## [1.0.1] — 2026-12-28

Pemeliharaan **K-Maps v1.0.1** (build `2`): navigasi tahan pindah aplikasi, pemilih titik peta, dan 5 gaya notifikasi jam.

### Ditambahkan

- **5 gaya notifikasi jam** yang bisa dipilih di **Pengaturan → Notifikasi Jam**:
  - **Ringkas** (default): judul `200 m · Kiri`, isi `← Jl. Jend. Sudirman`.
  - **Panah Besar**: judul `⬅️ Kiri`, isi `200 m · Jl. Jend. Sudirman`.
  - **Jarak Besar**: judul `200 m`, isi `⬅️ Kiri · Jl. Jend. Sudirman`.
  - **Lengkap**: judul `200 m · Belok kiri`, isi `⬅️ Kiri di Jl. Jend. Sudirman`.
  - **Klasik**: judul `Kiri dalam 200 m`, isi `Belok kiri ke Jl. Jend. Sudirman`.
- Pratinjau notifikasi jam di Pengaturan mengikuti gaya terpilih; tombol uji mengirim sampel berputar dengan gaya tersebut.
- **Pemilih titik di peta** (`MapPickerSheet`) di lembar Simpan Tempat: geser peta di bawah pin tetap, alamat/nama tempat diisi lewat reverse geocoding Apple, tombol **Pilih Titik Ini** dan **kembali ke lokasi saya**.
- **Sesi navigasi tahan latar belakang** (`NavigationSessionStore`): snapshot rute, tujuan, moda, titik singgah, status Heading Back, dan posisi terakhir disimpan saat mulai/reroute/Heading Back/masuk latar belakang, lalu dipulihkan saat aplikasi dibuka kembali.
- `KMapsAppDelegate` (`UIApplicationDelegate`) untuk memasang delegate notifikasi sejak peluncuran, menyimpan snapshot saat masuk latar belakang, dan menjalankan pembersihan saat aplikasi ditutup paksa.

### Diubah

- **Pindah aplikasi tidak mereset navigasi**: membuka aplikasi lain, mengunci layar, atau kembali dari latar belakang mempertahankan rute, tujuan, HUD, dan notifikasi. Bila proses iOS dihentikan di latar belakang, sesi dipulihkan otomatis (berlaku hingga 12 jam).
- **Ketuk notifikasi K-Maps** kini membuka/melanjutkan layar navigasi yang sedang berjalan, bukan layar kosong; ketukan yang tiba sebelum UI siap ditampung sementara.
- **Tutup paksa** dari app switcher menghentikan navigasi, menghapus snapshot sesi, mengakhiri Live Activity, menghentikan GPS/suara, serta menghapus notifikasi K-Maps yang belum dan sudah tampil di Pusat Notifikasi iPhone. Notifikasi yang sudah terlanjur diteruskan ke jam GT 5 tidak bisa ditarik kembali oleh aplikasi (batasan Huawei Health).
- Navigasi yang selesai/dihentikan biasa menghapus snapshot, sehingga tidak dilanjutkan pada pembukaan berikutnya.
- Teks bantuan di Pengaturan, lembar Simpan Tempat, Tempat Tersimpan, dan Panduan diperbarui untuk pemilih titik peta, gaya notifikasi, dan perilaku daur hidup.
- Versi dinaikkan ke `1.0.1` (build `2`).

### Catatan Rilis

- IPA yang dibagikan **belum ditandatangani**; pasang dengan Apple ID Anda melalui Sideloadly/AltStore/Xcode.
- Kompilasi & pengemasan diverifikasi lewat GitHub Actions ([run 52327306629](https://github.com/galihnkk/K-MAPS/actions/runs/52327306629), percobaan ulang setelah percobaan pertama dibatalkan karena antrean runner); IPA `K-Maps-unsigned.ipa` berisi versi `1.0.1 (2)`.
- Pembaruan 2026-12-29: pengujian awal di iPhone fisik — butir **A1–A6** checklist (instalasi via Sideloadly, izin, peta Apple Maps tampil & responsif, tidak crash saat dibuka/masuk latar belakang/tutup paksa) — dilaporkan **LULUS**. Butir B–E (pencarian/rute, navigasi latar belakang, ketuk notifikasi, tutup paksa saat navigasi, notifikasi jam GT 5, fitur lain) belum dijalankan — lihat `docs/CHECKLIST.md`.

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

[1.0.1]: https://github.com/galihnkk/K-MAPS/releases/tag/v1.0.1
[1.0.0]: https://github.com/galihnkk/K-MAPS/releases/tag/v1.0.0
