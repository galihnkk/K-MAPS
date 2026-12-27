# Checklist Uji Perangkat Nyata — K-Maps v1.0.0

> **Status keseluruhan: BELUM DIJALANKAN.** Kode ditulis dan dikompilasi di lingkungan tanpa perangkat (GitHub Actions macOS). Tidak ada butir di bawah ini yang boleh dianggap lulus sampai diuji di iPhone fisik dan Huawei Watch GT 5. Isi kolom **Hasil** dengan `LULUS` / `GAGAL` + catatan singkat.

Identitas build yang diuji:

| Item | Nilai |
| --- | --- |
| Versi / build | `1.0.0 (1)` |
| Bundle id | `id.kmaps.nav` (`id.kmaps.nav.widget`) |
| iPhone / iOS | ______________________ |
| Huawei Health / firmware GT 5 | ______________________ |
| Tanggal uji | ______________________ |

## A. Instalasi & Izin

| # | Uji | Hasil |
| --- | --- | --- |
| A1 | IPA terpasang lewat Sideloadly (Windows) tanpa error dan ikon **K-Maps** tampil di layar utama | BELUM DIJALANKAN |
| A2 | Aplikasi terbuka; nama di Settings iOS = **K-Maps**; versi di Pengaturan = `1.0.0 (1)` | BELUM DIJALANKAN |
| A3 | Izin Lokasi (While Using → Always), Notifikasi, Live Activities muncul dan bisa diberikan | BELUM DIJALANKAN |
| A4 | **Peta Apple Maps** tampil penuh (bukan kosong/abu-abu) dan bisa digeser, di-pinch, di-zoom dengan tombol + / − | BELUM DIJALANKAN |
| A5 | Peta merespons cepat, tidak membeku saat digeser/zoom/rotasi, baik mode gelap maupun terang | BELUM DIJALANKAN |

## B. Pencarian & Rumah/Kantor

| # | Uji | Hasil |
| --- | --- | --- |
| B1 | Pencarian tempat (mis. `Monas`) menampilkan hasil dan memilihnya menghitung rute | BELUM DIJALANKAN |
| B2 | Chip **Rumah** (belum diatur) membuka lembar Simpan Tempat → cari tempat → pilih hasil → nama terisi → **Simpan Rumah** berhasil; chip Rumah kemudian langsung menghitung rute | BELUM DIJALANKAN |
| B3 | **Atur Kantor** lewat pencarian berhasil; chip Kantor langsung menghitung rute | BELUM DIJALANKAN |
| B4 | Simpan tempat memakai **Gunakan lokasi saya saat ini** (aktif setelah GPS terkunci) | BELUM DIJALANKAN |
| B5 | Tekan lama peta → kartu **Titik Peta** muncul → **Rumah** langsung menyimpan titik; chip Rumah menuju titik tersebut | BELUM DIJALANKAN |
| B6 | Tekan lama peta → **Kantor** langsung menyimpan titik | BELUM DIJALANKAN |
| B7 | Tekan lama peta → **Favorit** membuka Simpan Tempat dengan lokasi & nama titik terisi → Simpan → muncul di daftar Favorit | BELUM DIJALANKAN |
| B8 | Tekan lama peta → **Rute** langsung menghitung rute ke titik; tombol **✕** menutup pin | BELUM DIJALANKAN |
| B9 | Di Tempat Tersimpan: geser kiri menghapus, tekan lama menampilkan **Ganti lokasi / Hapus** | BELUM DIJALANKAN |

## C. Rute & Navigasi

| # | Uji | Hasil |
| --- | --- | --- |
| C1 | Rute dihitung untuk semua moda (Mobil, Motor, Sepeda, Jalan Kaki, Hiking, Bus); **Hindari Tol** bekerja pada Mobil/Bus | BELUM DIJALANKAN |
| C2 | Rute alternatif bisa dipilih dan garis peta berubah | BELUM DIJALANKAN |
| C3 | Multi-stop menambah titik singgah bernomor di peta dan daftar langkah | BELUM DIJALANKAN |
| C4 | Cuaca tujuan tampil di Pratinjau Rute; profil elevasi muncul untuk hiking/GPX | BELUM DIJALANKAN |
| C5 | Mulai Navigasi: banner manuver, bilah ETA/kecepatan/pace, rute bergaris tebal + casing, penanda tujuan, panah posisi pengguna tampil benar | BELUM DIJALANKAN |
| C6 | Peta berputar mengikuti arah hadap saat **Kunci Utara ke Atas** nonaktif; terkunci utara saat aktif | BELUM DIJALANKAN |
| C7 | Suara Bahasa Indonesia mengucapkan perintah belokan (dan berhenti saat dimatikan) | BELUM DIJALANKAN |
| C8 | Peringatan jarak jauh/dekat, tiba di tujuan, dan keluar jalur (reroute otomatis untuk rute biasa) bekerja | BELUM DIJALANKAN |
| C9 | Latar belakang: navigasi, GPS, suara, dan notifikasi tetap berjalan saat layar iPhone terkunci (di luar Low Power Mode) | BELUM DIJALANKAN |

## D. Notifikasi Jam (iPhone → Huawei Health → GT 5)

| # | Uji | Hasil |
| --- | --- | --- |
| D1 | **Kirim Notifikasi Uji ke Jam** #1: banner iPhone `200 m · Kiri` / `← Jl. Jend. Sudirman` muncul | BELUM DIJALANKAN |
| D2 | Notifikasi yang sama muncul di layar GT 5 (dengan getar) dalam beberapa detik | BELUM DIJALANKAN |
| D3 | Uji berulang memutar sampel: `50 m · Putar Balik` (`↩`), `300 m · Bundaran` (`↻`), `150 m · Kanan` (`→`), `500 m · Lurus` (`↑`) | BELUM DIJALANKAN |
| D4 | Notifikasi baru menggantikan yang lama (tidak menumpuk di Pusat Notifikasi) | BELUM DIJALANKAN |
| D5 | **Auto-Hapus** 3 / 5 / 8 dtk menghapus notifikasi dari iPhone; `Tetap Tampil` mempertahankannya | BELUM DIJALANKAN |
| D6 | **Anti-Spam** Jeda 5 dtk / 10 dtk / Tanpa Jeda membatasi frekuensi notifikasi saat navigasi nyata | BELUM DIJALANKAN |
| D7 | Sakelar **Teruskan Belokan ke Jam** dimatikan → tidak ada notifikasi belokan; dinyalakan → kembali normal | BELUM DIJALANKAN |
| D8 | Navigasi nyata: notifikasi belokan, `Rute Dihitung Ulang`, `Tiba di Tujuan`, `Heading Back` muncul di jam dengan format ringkas | BELUM DIJALANKAN |
| D9 | Pratinjau di Pengaturan berubah sesuai sampel dan pilihan auto-hapus | BELUM DIJALANKAN |

## E. Fitur Lain

| # | Uji | Hasil |
| --- | --- | --- |
| E1 | Impor berkas GPX berhasil; rute tampil; Heading Back otomatis bekerja saat berbalik arah | BELUM DIJALANKAN |
| E2 | Ekspor rute ke GPX dan berbagi berkas `kmaps_route_…` berhasil | BELUM DIJALANKAN |
| E3 | POI terdekat menampilkan hasil sesuai kategori | BELUM DIJALANKAN |
| E4 | Perekam perjalanan: mulai, stop, ringkasan, ekspor `kmaps_trip_…` | BELUM DIJALANKAN |
| E5 | Live Activity / Dynamic Island menampilkan informasi belokan, jarak, ETA, dan batas kecepatan | BELUM DIJALANKAN |
| E6 | Layar terkunci: izin Lokasi **Always** dan **Precise Location** tetap aktif setelah beberapa jam | BELUM DIJALANKAN |
