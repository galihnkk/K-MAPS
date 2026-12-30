# Panduan Sisi Jam — Huawei Watch GT 5

Huawei Watch GT 5 dipakai sebagai **layar notifikasi**. Tidak ada aplikasi jam yang dipasang, tidak ada peta penuh, tombol, atau telemetri yang dikirim ke jam. Notifikasi belokan dari **K-Maps** di iPhone diteruskan oleh **Huawei Health** ke jam.

> Panduan ini belum diuji pada GT 5 fisik oleh pengembang. Nama menu Huawei Health dapat sedikit berbeda tergantung versi aplikasi dan wilayah.
>
> Ingin HUD peta penuh bergaya K-Maps di layar jam? Ada proyek terpisah **K-Maps Watch Lite** (`huawei/watch-lite/`) dengan mode demo dan dukungan companion Wear Engine — lihat [HUAWEI-WATCH.md](HUAWEI-WATCH.md). Proyek itu belum dibangun menjadi HAP/diuji di jam, dan pada GT 5 yang dipasangkan ke iPhone hanya bisa menjalankan mode demo. Notifikasi Huawei Health di panduan ini tetap menjadi cara navigasi live di GT 5 + iPhone.

## 1. Yang dibutuhkan

- Huawei Watch GT 5 (fitur notifikasi tersedia di semua varian).
- iPhone dengan **Huawei Health** dari App Store yang sudah login dengan akun Huawei.
- Aplikasi **K-Maps** terpasang di iPhone yang sama (lihat [INSTALL-IOS.md](INSTALL-IOS.md)).

## 2. Memasangkan GT 5 ke iPhone (lewati bila sudah)

1. Buka Huawei Health → tab **Perangkat** → **Tambah perangkat** → pilih **Huawei Watch GT 5**.
2. Ikuti pemindaian kode QR di layar jam / Bluetooth.
3. Selesaikan pairing dan izinkan Huawei Health memakai Bluetooth & notifikasi.
4. Di jam: pastikan jam tidak dalam mode pesawat dan terhubung (ikon Bluetooth di jam).

## 3. Mengaktifkan notifikasi aplikasi ke jam

1. **Di iPhone:** Settings → **Huawei Health** → Notifications → aktifkan **Allow Notifications**, termasuk Lock Screen, Banners, Sounds.
2. Buka **Huawei Health → Perangkat → Huawei Watch GT 5 → Notifikasi** (bisa bernama **Pesan & notifikasi** atau **Notifikasi aplikasi**):
   - Aktifkan **Notifikasi aplikasi** (terkadang di bawah "Notifikasi lainnya").
   - Pastikan **K-Maps** ada di daftar aplikasi dan **tidak** diblokir/dimatikan.
   - Bila **K-Maps** belum muncul di daftar: kunci iPhone, tunggu beberapa detik, buka lagi; atau kirim satu notifikasi uji dari aplikasi, lalu buka ulang Huawei Health.
3. **Di jam:** Pengaturan (tekan tombol atas / geser dari atas) → **Notifikasi** (atau **Pesan & notifikasi**):
   - Aktifkan **Notifikasi** / **Notifikasi aplikasi**.
   - Aktifkan **Tampilkan detail** agar judul dan isi notifikasi (jarak + arah + nama jalan) terbaca.
   - Matikan **Jangan Ganggu** saat menguji.
4. Kunci iPhone lalu buka kembali, dan biarkan layar iPhone mati beberapa detik, agar jam dan Huawei Health meneruskan notifikasi.

## 4. Menguji

1. Di iPhone buka **K-Maps → Pengaturan → Notifikasi Jam**. Pilih salah satu dari **5 gaya** (default **Ringkas**). Pratinjau dan baris contoh di Pengaturan langsung mengikuti gaya tersebut.
2. Ketuk **Kirim Notifikasi Uji ke Jam**. Untuk gaya **Ringkas**, notifikasi pertama berjudul **`200 m · Kiri`** dengan isi **`← Jl. Jend. Sudirman`** dan harus:
   - muncul sebagai banner di iPhone, dan
   - muncul di layar GT 5 (dengan getar) dalam beberapa detik, dan
   - tetap terlihat di jam saat iPhone terkunci (bila **Auto-Hapus** disetel `Tetap Tampil`; dengan auto-hapus 5 dtk, notifikasi hilang dari Pusat Notifikasi iPhone setelah ±5 dtk selama aplikasi aktif — di jam perilakunya mengikuti Huawei Health).
3. Tekan tombol uji lagi: sampel berputar (kiri 200 m, putar balik 50 m, bundaran 300 m, kanan 150 m, lurus 500 m) dengan gaya terpilih. Gaya **Panah Besar** misalnya menampilkan judul **`⬅️ Kiri`** dan isi **`200 m · Jl. Jend. Sudirman`**; lihat tabel gaya di [USAGE.md](USAGE.md). Di Pengaturan juga ada pilihan **Auto-Hapus** (3/5/8 dtk atau Tetap Tampil) serta **Anti-Spam** (Jeda 5/10 dtk atau Tanpa Jeda).
4. Uji berikutnya: jalankan navigasi rute nyata dan pastikan notifikasi belokan, tiba di tujuan, dan Heading Back muncul di jam. Notifikasi tidak dikirim setiap detik: hanya saat arah/jalan berubah, melewati ambang **100 m / 50 m**, atau jeda anti-spam habis. Catat hasilnya di [CHECKLIST.md](CHECKLIST.md).
5. Uji daur hidup: saat navigasi aktif, pindah ke aplikasi lain atau kunci iPhone lalu kembali — rute tidak boleh reset. Ketuk notifikasi K-Maps di iPhone untuk memastikan layar navigasi aktif terbuka. Lalu **tutup paksa** K-Maps dari app switcher: navigasi berhenti dan notifikasi K-Maps di Pusat Notifikasi iPhone hilang. Catat juga apakah notifikasi yang sudah tampil di jam ikut hilang atau tetap ada (K-Maps tidak bisa menarik notifikasi yang sudah diteruskan Huawei Health).

## 5. Bila notifikasi tidak muncul di jam

- Pastikan Bluetooth aktif dan jam terhubung di Huawei Health.
- Periksa **jangan ganggu** di iPhone (Focus) dan di jam.
- Buka Settings → Notifications → K-Maps: pastikan **Banners** dan **Lock Screen** aktif; notifikasi yang dimatikan di iPhone tidak akan diteruskan.
- Di Huawei Health, pastikan **Notifikasi aplikasi** aktif dan **K-Maps** tidak ada di daftar blokir. Beberapa versi Huawei Health hanya meneruskan aplikasi dari daftar yang diizinkan.
- Coba matikan lalu nyalakan lagi toggle notifikasi Huawei Health dan restart iPhone + jam.
- Lepas dan pasangkan ulang jam hanya sebagai upaya terakhir.
- Catat versi Huawei Health, versi firmware jam, tipe iPhone, dan versi iOS saat melaporkan masalah.

## 6. Batasan

- Jam tidak menampilkan peta, panah rute, atau sisa jarak yang diperbarui terus-menerus; informasi di jam hanya berupa notifikasi peristiwa (belokan, tiba, keluar jalur, Heading Back, melebihi batas kecepatan, rute dihitung ulang).
- K-Maps tidak bisa membaca notifikasi Google Maps atau aplikasi navigasi lain di iPhone (batasan iOS: tidak ada NotificationListener). Instruksi belokan dihitung sendiri oleh mesin navigasi K-Maps.
- Latensi notifikasi di jam bergantung pada Huawei Health (biasanya beberapa detik).
- Menutup paksa K-Maps menghapus notifikasi K-Maps di Pusat Notifikasi iPhone. Notifikasi yang sudah terlanjur diteruskan ke jam GT 5 tidak dapat ditarik kembali oleh aplikasi (batasan Huawei Health).
