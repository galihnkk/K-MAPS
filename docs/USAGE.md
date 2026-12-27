# Panduan Memakai K-Maps

Semua teks aplikasi dan suara navigasi memakai Bahasa Indonesia. Peta memakai **Apple Maps (MapKit)** sehingga membutuhkan koneksi internet.

## 1. Layar Utama

- **Peta Apple Maps** penuh layar. Geser untuk mengelilingi, cubit untuk zoom, atau gunakan tombol **+ / − / lokasi** di kiri bawah.
- **Bilah pencarian** di atas: ketik nama tempat, jalan, atau alamat (minimal 2 huruf). Hasil muncul di kartu bawah; ketuk salah satunya untuk menghitung rute.
- **Tombol lokasi** (ikon panah) memusatkan peta ke posisi Anda.
- **Pil status jam** (kiri bawah): `Jam GT 5 • Aktif`, `Izin belum ada`, atau `Notifikasi mati`. Ketuk untuk membuka Pengaturan.
- **Chip kendaraan**: Mobil, Motor, Sepeda, Jalan Kaki, Hiking, Bus.
- **Chip aksi cepat**: **Rumah**, **Kantor**, **Favorit**, **GPX**, **POI**, **Rekam**, **Simpan**, **Pengaturan**.

Saat GPS pertama kali terkunci, peta otomatis memusat ke posisi Anda dan penanda panah muncul.

## 2. Mengatur Rumah & Kantor

Ada tiga cara, semuanya tersedia:

### A. Dari pencarian tempat
1. Ketuk chip **Rumah** (atau **Kantor**) saat belum diatur — atau buka **Favorit → Atur Rumah / Atur Kantor**.
2. Di lembar **Simpan Tempat**, ketik nama tempat/alamat di kolom **Cari tempat, jalan, atau alamat**, lalu pilih salah satu hasil.
3. Nama terisi otomatis (bisa diubah), lokasi terpilih tampil, lalu ketuk **Simpan Rumah** / **Simpan Kantor**.

### B. Dari lokasi GPS saat ini
1. Buka lembar **Simpan Tempat** (cara di atas, atau chip **Simpan** untuk Favorit).
2. Ketuk **Gunakan lokasi saya saat ini**.
3. Beri nama bila perlu, lalu **Simpan**.

### C. Dari titik di peta (tekan lama)
1. **Tekan lama** titik tujuan di peta hingga pin muncul dan kartu **Titik Peta** tampil di bawah.
2. Ketuk **Rumah** atau **Kantor** — titik itu langsung tersimpan dengan nama `Rumah` / `Kantor` (koordinat tersimpan sebagai keterangan).
3. Untuk **Favorit**, ketuk **Favorit** pada kartu pin → lembar Simpan Tempat terbuka dengan lokasi pin sudah terisi → ubah nama → **Simpan Favorit**.

### Mengganti atau menghapus
- Buka **Favorit** (chip **Favorit**): bagian **Rumah & Kantor** menampilkan keduanya bila sudah diatur.
- **Geser ke kiri** untuk menghapus, atau **tekan lama** barisnya untuk memilih **Ganti lokasi** / **Hapus**.
- Baris **Atur Rumah** / **Atur Kantor** membuka lembar Simpan Tempat untuk memilih lokasi baru.

Setelah Rumah/Kantor tersimpan, ketuk chip **Rumah** atau **Kantor** di layar utama untuk langsung menghitung rute.

## 3. Pin Peta (Tekan Lama)

Tekan lama di peta (saat tidak sedang navigasi) menjatuhkan pin dan menampilkan kartu **Titik Peta** berisi koordinat dan empat aksi:

| Aksi | Hasil |
| --- | --- |
| **Rute** | Langsung menghitung rute ke titik tersebut |
| **Rumah** | Menyimpan titik sebagai Rumah |
| **Kantor** | Menyimpan titik sebagai Kantor |
| **Favorit** | Membuka lembar Simpan Tempat dengan lokasi & nama titik terisi |
| **✕** | Menutup pin |

Saat navigasi aktif, tekan lama hanya menampilkan pesan agar navigasi dihentikan lebih dulu.

## 4. Mencari Tempat & Memilih Rute

1. Ketuk bilah pencarian, ketik nama tempat (mis. `Monas`).
2. Pilih hasil → rute dihitung dan lembar **Pratinjau Rute** muncul.
3. Di Pratinjau Rute:
   - pilih **moda kendaraan** (Mobil, Motor, Sepeda, Jalan Kaki, Hiking, Bus);
   - untuk Mobil/Bus tersedia opsi **Hindari Tol**;
   - pilih salah satu **rute alternatif** bila ada;
   - lihat **cuaca tujuan** dan, untuk hiking/GPX, profil elevasi;
   - tambah **titik singgah** (multi-stop);
   - ketuk ikon **☆** untuk menyimpan tujuan ke Favorit;
   - ketuk **Ekspor Rute ke GPX** untuk membagikan rute;
   - ketuk **Mulai Navigasi**.

## 5. Saat Navigasi

- **Banner atas**: manuver berikutnya, jarak, nama jalan, dan detail tambahan.
- **Bilah bawah**: sisa jarak, ETA, kecepatan/pace, batas kecepatan, dan tombol **Kembali** (Heading Back untuk hiking/GPX) serta tombol berhenti.
- **Peta**: rute utama bergaris tebal, rute alternatif abu-abu, penanda tujuan dan titik singgah bernomor, posisi pengguna dengan panah arah hadap. Bila **Kunci Utara ke Atas** nonaktif, peta dan penanda berputar mengikuti arah hadap.
- **Suara**: perintah belokan Bahasa Indonesia (bisa dimatikan di Pengaturan).
- **Notifikasi jam**: setiap belokan dikirim sebagai notifikasi lokal iPhone yang diteruskan Huawei Health ke GT 5 (lihat bagian 6).
- **Keluar jalur**: rute biasa dihitung ulang otomatis; GPX memberi peringatan tanpa reroute.
- **Tiba di tujuan**: notifikasi `Tiba di Tujuan` dan navigasi selesai.

## 6. Notifikasi Jam

Format notifikasi dirancang sederhana dan mudah dibaca sekilas:

```text
200 m · Kiri
← Jl. Jend. Sudirman
```

- **Judul** = `jarak · arah` (Title Case: `Kiri`, `Kanan`, `Putar Balik`, `Bundaran`, `Agak Kiri`, `Agak Kanan`, `Lurus`, `Tiba`).
- **Isi** = satu glyph tipis (`←`, `→`, `↑`, `↖`, `↗`, `↩`, `↻`, `◎`) + nama jalan/detail, dipotong maks. 36 karakter.
- Satu ID notifikasi tetap: notifikasi baru menggantikan yang lama.
- Notifikasi hanya diperbarui saat arah/jalan berubah, melewati ambang **100 m / 50 m**, atau jeda anti-spam habis.
- Notifikasi lain memakai bahasa senada tanpa emoji: `Navigasi Dimulai`, `Rute Dihitung Ulang`, `Tiba di Tujuan`, `Kembali ke Titik Awal`, `Keluar Jalur`, `Melebihi Batas Kecepatan`, `Heading Back`.

Pengaturan di **Pengaturan → Notifikasi Jam**:
- **Teruskan Belokan ke Jam** (sakelar utama),
- **Pratinjau** notifikasi jam,
- **Auto-Hapus Notifikasi**: 3 / 5 / 8 dtk atau Tetap Tampil,
- **Anti-Spam (Jeda Notifikasi)**: Jeda 5 dtk / Jeda 10 dtk / Tanpa Jeda,
- **Kirim Notifikasi Uji ke Jam** dengan 5 sampel berputar: `200 m · Kiri`, `50 m · Putar Balik`, `300 m · Bundaran`, `150 m · Kanan`, `500 m · Lurus`,
- tautan **Panduan Huawei Health & GT 5**.

## 7. Pengaturan Lain

- **Peta**: **Peta Gelap** (tema gelap), **Kunci Utara ke Atas**.
- **Navigasi & Suara**: **Suara Bahasa Indonesia**, **Batas Kecepatan** (Otomatis, 40–100 km/j, atau Nonaktif).
- **Tentang**: versi, peta `Apple Maps (MapKit)`, mesin rute, pencarian, kanal notifikasi.

## 8. Fitur Lain

- **GPX**: chip **GPX** membuka pemilih berkas untuk mengimpor jalur `.gpx`; rute terpilih bisa diekspor ke GPX (`kmaps_route_…`).
- **POI**: chip **POI** mencari SPBU, masjid, kafe/rest area, bengkel, klinik/RS/ apotek di sekitar posisi Anda (Overpass).
- **Rekam**: merekam perjalanan; saat dihentikan muncul ringkasan dan opsi ekspor GPX (`kmaps_trip_…`).
- **Panduan**: dari Pengaturan → **Panduan Huawei Health & GT 5**.
