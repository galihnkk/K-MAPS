# Checklist Uji Perangkat Nyata — K-Maps v1.0.1

> **Status keseluruhan: SEBAGIAN — A1–A6 LULUS (2026-12-29), butir lain BELUM DIJALANKAN.** Kode ditulis dan dikompilasi di lingkungan tanpa perangkat (GitHub Actions macOS). Butir A1–A6 dilaporkan lulus oleh pemilik perangkat setelah diuji di iPhone fisik; butir B–E belum dijalankan dan tidak boleh dianggap lulus sampai diuji. Isi kolom **Hasil** dengan `LULUS` / `GAGAL` + catatan singkat.
>
> **Aplikasi jam K-Maps Watch (bagian W) belum pernah dibangun menjadi HAP, belum ditandatangani, dan belum diuji.** Yang sudah lulus hanya pengujian lokal berbasis Node/browser: build minify + cek ES5/ukuran (46.748 / 49.152 byte), 291 asersi logika (`node tools/test-logic.mjs`), dan pratinjau visual di browser (termasuk 5 wajah jam). Itu bukan pengganti uji di jam fisik. Lihat [HUAWEI-WATCH.md](HUAWEI-WATCH.md).

Identitas build yang diuji:

| Item | Nilai |
| --- | --- |
| Versi / build | `1.0.1 (2)` |
| Bundle id | `id.kmaps.nav` (`id.kmaps.nav.widget`) |
| iPhone / iOS | iPhone 14 Pro / iOS 27.4 beta |
| Huawei Health / firmware GT 5 | Huawei Health 17.0.10.3308 / HarmonyOS 6.0.0.32 (Watch GT 5) |
| Tanggal uji | 2026-12-29 (A1–A6); B–E: ______________________ |

## A. Instalasi & Izin

| # | Uji | Hasil |
| --- | --- | --- |
| A1 | IPA terpasang lewat Sideloadly (Windows) tanpa error dan ikon **K-Maps** tampil di layar utama | LULUS |
| A2 | Aplikasi terbuka; nama di Settings iOS = **K-Maps**; versi di Pengaturan = `1.0.1 (2)` | LULUS |
| A3 | Izin Lokasi (While Using → Always), Notifikasi, Live Activities muncul dan bisa diberikan | LULUS |
| A4 | **Peta Apple Maps** tampil penuh (bukan kosong/abu-abu) dan bisa digeser, di-pinch, di-zoom dengan tombol + / − | LULUS |
| A5 | Peta merespons cepat, tidak membeku saat digeser/zoom/rotasi, baik mode gelap maupun terang | LULUS |
| A6 | Aplikasi tidak crash saat dibuka pertama kali, saat masuk latar belakang, maupun saat ditutup paksa | LULUS |

> A1–A6 dilaporkan **LULUS** oleh pemilik perangkat pada 2026-12-29 (diuji pada iPhone fisik dengan build `1.0.1 (2)`).

## B. Pencarian, Rumah/Kantor & Pemilih Titik Peta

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
| B10 | **Simpan → Pilih titik di peta**: peta terbuka dengan pin di tengah; geser peta → alamat/nama tempat di kartu bawah ikut berubah; tombol **Pilih Titik Ini** mengisi lokasi & nama di lembar Simpan Tempat | BELUM DIJALANKAN |
| B11 | Di pemilih titik peta, tombol **lokasi saya** (kanan atas) menggeser peta ke posisi GPS saat ini; tombol **Batal** menutup tanpa mengubah lokasi terpilih | BELUM DIJALANKAN |
| B12 | Rumah/Kantor/Favorit yang disimpan lewat pemilih titik peta tersimpan di koordinat yang benar dan bisa langsung dijadikan rute | BELUM DIJALANKAN |
| B13 | Peta pemilih titik tidak membeku saat digeser/zoom dan menghormati mode peta gelap/terang | BELUM DIJALANKAN |

## C. Rute, Navigasi & Daur Hidup Aplikasi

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
| C9 | **Pindah aplikasi / kunci layar**: saat navigasi aktif, buka aplikasi lain (mis. Instagram) atau kunci iPhone selama >1 menit lalu kembali — rute, tujuan, HUD, dan notifikasi tidak reset; GPS, suara, dan notifikasi tetap berjalan (di luar Low Power Mode) | BELUM DIJALANKAN |
| C10 | Kembali dari aplikasi lain/lock screen: layar tetap menampilkan navigasi yang sedang berjalan (bukan layar awal/kosong) | BELUM DIJALANKAN |
| C11 | **Ketuk notifikasi K-Maps** (belokan/uji) saat aplikasi di latar belakang atau terkunci: aplikasi terbuka ke layar navigasi aktif, bukan layar kosong | BELUM DIJALANKAN |
| C12 | **Tutup paksa** K-Maps dari app switcher (geser ke atas) saat navigasi aktif: navigasi berhenti, notifikasi K-Maps di Pusat Notifikasi iPhone hilang (delivered & pending), Live Activity berakhir | BELUM DIJALANKAN |
| C13 | Buka kembali K-Maps setelah tutup paksa: aplikasi mulai dari layar awal/bersih; tidak ada sesi navigasi lama yang otomatis dilanjutkan | BELUM DIJALANKAN |
| C14 | Bila proses iOS dihentikan sistem di latar belakang (bukan tutup paksa), membuka K-Maps kembali memulihkan rute & tujuan terakhir (snapshot hingga 12 jam) dan menampilkan pesan "Navigasi dilanjutkan…" | BELUM DIJALANKAN |
| C15 | Snapshot sesi tidak membuat aplikasi melanjutkan sesi yang sudah selesai/dihentikan biasa, atau sesi yang lebih tua dari 12 jam | BELUM DIJALANKAN |

## D. Notifikasi Jam (iPhone → Huawei Health → GT 5)

| # | Uji | Hasil |
| --- | --- | --- |
| D1 | Gaya default **Ringkas**: **Kirim Notifikasi Uji ke Jam** #1 menampilkan judul `200 m · Kiri` / isi `← Jl. Jend. Sudirman` di iPhone | BELUM DIJALANKAN |
| D2 | Notifikasi yang sama muncul di layar GT 5 (dengan getar) dalam beberapa detik | BELUM DIJALANKAN |
| D3 | Uji berulang memutar 5 sampel: kiri 200 m, putar balik 50 m, bundaran 300 m, kanan 150 m, lurus 500 m (format sesuai gaya terpilih) | BELUM DIJALANKAN |
| D4 | Notifikasi baru menggantikan yang lama (tidak menumpuk di Pusat Notifikasi) | BELUM DIJALANKAN |
| D5 | **Auto-Hapus** 3 / 5 / 8 dtk menghapus notifikasi dari iPhone; `Tetap Tampil` mempertahankannya | BELUM DIJALANKAN |
| D6 | **Anti-Spam** Jeda 5 dtk / 10 dtk / Tanpa Jeda membatasi frekuensi notifikasi saat navigasi nyata | BELUM DIJALANKAN |
| D7 | Sakelar **Teruskan Belokan ke Jam** dimatikan → tidak ada notifikasi belokan; dinyalakan → kembali normal | BELUM DIJALANKAN |
| D8 | Navigasi nyata: notifikasi belokan, `Rute Dihitung Ulang`, `Tiba di Tujuan`, `Heading Back` muncul di jam sesuai gaya terpilih | BELUM DIJALANKAN |
| D9 | Pratinjau di Pengaturan berubah sesuai gaya, sampel, dan pilihan auto-hapus | BELUM DIJALANKAN |
| D10 | 5 pilihan gaya tampil di Pengaturan (Ringkas, Panah Besar, Jarak Besar, Lengkap, Klasik); memilih salah satu mengubah pratinjau dan contoh judul/isi di barisnya | BELUM DIJALANKAN |
| D11 | **Panah Besar**: judul `⬅️ Kiri`, isi `200 m · Jl. Jend. Sudirman`; **Jarak Besar**: judul `200 m`, isi `⬅️ Kiri · Jl. Jend. Sudirman`; **Lengkap**: judul `200 m · Belok kiri`, isi `⬅️ Kiri di Jl. Jend. Sudirman`; **Klasik**: judul `Kiri dalam 200 m`, isi `Belok kiri ke Jl. Jend. Sudirman` — terlihat di iPhone & jam | BELUM DIJALANKAN |
| D12 | Gaya terpilih tetap tersimpan setelah aplikasi ditutup/dibuka ulang (default kembali ke **Ringkas** hanya bila belum pernah memilih) | BELUM DIJALANKAN |
| D13 | Ketuk notifikasi di iPhone (bukan di jam) membuka K-Maps ke layar navigasi yang sedang berjalan | BELUM DIJALANKAN |
| D14 | Setelah tutup paksa, notifikasi K-Maps di Pusat Notifikasi iPhone bersih; notifikasi yang sudah terlanjur tampil di GT 5 mungkin tetap ada (catat perilaku aktual) | BELUM DIJALANKAN |

## E. Fitur Lain

| # | Uji | Hasil |
| --- | --- | --- |
| E1 | Impor berkas GPX berhasil; rute tampil; Heading Back otomatis bekerja saat berbalik arah | BELUM DIJALANKAN |
| E2 | Ekspor rute ke GPX dan berbagi berkas `kmaps_route_…` berhasil | BELUM DIJALANKAN |
| E3 | POI terdekat menampilkan hasil sesuai kategori | BELUM DIJALANKAN |
| E4 | Perekam perjalanan: mulai, stop, ringkasan, ekspor `kmaps_trip_…` | BELUM DIJALANKAN |
| E5 | Live Activity / Dynamic Island menampilkan informasi belokan, jarak, ETA, dan batas kecepatan | BELUM DIJALANKAN |
| E6 | Layar terkunci: izin Lokasi **Always** dan **Precise Location** tetap aktif setelah beberapa jam | BELUM DIJALANKAN |

## W. Aplikasi Jam K-Maps Watch (Lite Wearable, eksperimental)

> **Status: BELUM DIJALANKAN — HAP belum dikompilasi/ditandatangani dan belum ada pemasangan di jam.** Butir W1–W2 hanya bisa dijalankan setelah akun Huawei Developer terverifikasi (lihat [HUAWEI-WATCH.md](HUAWEI-WATCH.md)). Identitas yang diuji nanti: bundle `id.kmaps.watch`, versi `1.0.0` (code `10000`), HAP debug bertanda tangan, Huawei Watch GT 5 (HarmonyOS 6.0.0.32 sesuai data sebelumnya), lewat HUAWEI DevEco Assistant di HP Android.

| # | Uji | Hasil |
| --- | --- | --- |
| W1 | Build HAP debug bertanda tangan di DevEco Studio legacy 3.1 + HarmonyOS SDK API 6 (`Build → Build Hap(s)`), ukuran HAP ≤ 10 MB | BELUM DIJALANKAN |
| W2 | HAP disalin ke `/sdcard/haps/` lalu terpasang lewat HUAWEI DevEco Assistant tanpa error (31/34/15/47) | BELUM DIJALANKAN |
| W3 | Ikon dan nama **K-Maps** muncul di daftar aplikasi jam; aplikasi terbuka tanpa crash | BELUM DIJALANKAN |
| W4 | Tanpa companion, mode demo mulai otomatis setelah ±3,2 dtk: `DEMO MOTOR`, peta vektor, panah belokan, jarak, `Jl. Jend. Sudirman`, rambu `40`, footer elevasi `Naik 14 m` | BELUM DIJALANKAN |
| W5 | Panah, jarak, nama jalan, dan bilah progres berganti sesuai ruas (5 ruas) selama demo | BELUM DIJALANKAN |
| W6 | Saat kecepatan demo melewati 40 km/j: rambu berubah merah dan jam bergetar (dua getar) | BELUM DIJALANKAN |
| W7 | Ketuk badge: `DEMO MOTOR → DEMO SEPEDA → DEMO HIKING → DEMO MOTOR`; profil trail menampilkan panel pace/waypoint/total jarak/jam tiba | BELUM DIJALANKAN |
| W8 | Ketuk footer: bergantian antara grafik elevasi (`Naik … m`) dan metrik ETA/SISA/LAJU + baris status | BELUM DIJALANKAN |
| W9 | Tombol `N` mengunci/membuka kompas (warna amber saat terkunci); tombol `+ / −` mengubah zoom peta demo | BELUM DIJALANKAN |
| W10 | Diamkan ±12 dtk tanpa sentuhan: tirai `K-MAPS / Hemat baterai / Ketuk untuk bangun` muncul; ketuk untuk bangun; getar saat `wakeAlert` (bila live) | BELUM DIJALANKAN |
| W11 | Demo mencapai tujuan: tampil `Tiba`, lalu mengulang dari awal setelah 5 dtk, berulang beberapa siklus tanpa crash | BELUM DIJALANKAN |
| W12 | Keluar dengan tombol atas lalu buka lagi: halaman termuat ulang normal; tidak ada kebocoran memori/kelas callbacks yang terlihat | BELUM DIJALANKAN |
| W13 | (Live, butuh companion Android) Companion mengirim telemetri → HUD keluar dari mode demo dan menampilkan data; peta PNG companion tampil penuh di belakang HUD | BELUM DIJALANKAN |
| W14 | (Live) Tombol zoom & kompas di jam mengubah peta companion; payload `active:false` menampilkan badge amber `COBA DEMO` yang bisa diketuk untuk demo | BELUM DIJALANKAN |
| W15 | (Bila ada Watch Fit / layar kotak) Tata letak 408×480 tampil utuh tanpa tumpang tindih | BELUM DIJALANKAN |
| W16 | Ketuk pil `K-MAPS` → panel `WAJAH JAM` dengan 5 baris (Aurora, Senja, Hutan, Royal, Monokrom), baris aktif `AKTIF`; ketuk tiap wajah → HUD, peta demo, dan elevasi berganti warna, status `Wajah <Nama>`, getar pendek; tutup lalu buka ulang aplikasi → wajah terakhir tetap terpakai; nilai storage rusak kembali ke Aurora | BELUM DIJALANKAN |
| W17 | Panel `WAJAH JAM` dibiarkan terbuka: tetap terbuka < 12 dtk, lalu menutup sendiri dan layar masuk tirai hemat baterai setelah ±12 dtk; ketuk latar menutup panel dan mereset hitungan tidur; demo tetap berjalan di belakang panel | BELUM DIJALANKAN |
