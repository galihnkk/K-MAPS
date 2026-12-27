# Panduan Instalasi di iPhone

Dua jalur pemasangan:

- **Jalur A — Tanpa Mac (disarankan):** unduh IPA hasil build GitHub Actions, lalu pasang dari Windows memakai **Sideloadly** dengan Apple ID Anda.
- **Jalur B — Dari kode sumber:** buka `ios/KMaps.xcodeproj` di Xcode 16 pada Mac, lalu jalankan ke iPhone.

> **Status:** langkah kompilasi & pengemasan sudah diverifikasi di CI macOS. Langkah pemasangan di iPhone fisik serta perilaku aplikasi di perangkat **belum diuji**; catat hasil Anda di [CHECKLIST.md](CHECKLIST.md).

## Yang Dibutuhkan

- **iPhone** dengan iOS 17 atau lebih baru.
- **Apple ID** (gratis cukup; sertifikat berlaku 7 hari per pemasangan. Akun Apple Developer Program berbayar berlaku 1 tahun).
- **Koneksi internet** di iPhone (peta, pencarian, dan rute memakai layanan online).
- **Huawei Health** terpasang & login di iPhone yang sama, dan Huawei Watch GT 5 sudah dipasangkan — lihat [INSTALL-WATCH.md](INSTALL-WATCH.md).
- Untuk Jalur A: PC Windows + [Sideloadly](https://sideloadly.io/) + iTunes/Apple Devices (Microsoft Store) sebagai driver iPhone.
- Untuk Jalur B: Mac dengan Xcode 16.x.

---

## Jalur A — Pasang IPA di Windows (Sideloadly)

### A1. Dapatkan berkas IPA

Pilih salah satu:

1. **Halaman Releases (disarankan):** buka <https://github.com/galihnkk/K-MAPS/releases/latest>, unduh **`K-Maps-unsigned.ipa`**.
2. **Artifact CI:** buka tab **Actions** repositori → pilih run terbaru yang hijau → bagian **Artifacts** → unduh `KMaps-unsigned-ipa` (berupa zip) → ekstrak → `K-Maps-unsigned.ipa`.

IPA ini **belum ditandatangani** (unsigned). Sideloadly akan menandatanganinya dengan sertifikat pengembangan Apple ID Anda.

### A2. Pasang driver iPhone

1. Pasang **iTunes** (versi lama dari situs Apple) atau aplikasi **Apple Devices** dari Microsoft Store agar Windows mengenali iPhone.
2. Sambungkan iPhone via USB, buka kunci layar, lalu ketuk **Trust / Percayai** di iPhone.

### A3. Tanda tangani & pasang dengan Sideloadly

1. Buka [Sideloadly](https://sideloadly.io/) di Windows.
2. Seret `K-Maps-unsigned.ipa` ke kolom **IPA**.
3. Masukkan **Apple ID** Anda. Sideloadly memakai Apple ID ini untuk menandatangani aplikasi.
4. Klik **Start**, lalu masukkan kata sandi Apple ID dan kode 2FA bila diminta.
5. Tunggu hingga muncul **Done**.

> Jika Sideloadly mengeluh soal anisette/2FA, ikuti petunjuk di aplikasi Sideloadly (biasanya memasang komponen anisette yang diminta).

### A4. Percayai aplikasi di iPhone

1. Buka **Settings → General → VPN & Device Management → Developer App** → pilih Apple ID Anda → **Trust**.
2. Bila iOS meminta **Developer Mode**: **Settings → Privacy & Security → Developer Mode → On**, lalu restart iPhone dan konfirmasi.
3. Buka aplikasi **K-Maps** di layar utama.

### A5. Masa berlaku

- Apple ID **gratis**: aplikasi berhenti terbuka setelah **7 hari**. Pasang ulang langkah A3 setelah kedaluwarsa.
- Apple Developer Program **berbayar**: berlaku hingga **1 tahun**.

---

## Jalur B — Build dari Xcode di Mac

1. Pasang **Xcode 16.x** dari Mac App Store (butuh macOS 14.5+; disarankan macOS 15). Buka sekali dan setujui lisensi/komponen.
2. Salin repositori ini ke Mac. Buka `ios/KMaps.xcodeproj` di Xcode.
3. Pilih target **KMaps** → tab **Signing & Capabilities**:
   - centang **Automatically manage signing**;
   - pilih **Team** (Apple ID Anda);
   - **Bundle Identifier**: `id.kmaps.nav` (ganti dengan id unik lain bila bentrok, mis. `id.namaanda.kmaps`).
4. Pilih target **KMapsWidget**:
   - Team yang sama, otomatis signing;
   - Bundle Identifier **wajib** diawali bundle id aplikasi: `id.kmaps.nav.widget` (atau `<bundle id aplikasi>.widget`).
5. Tidak perlu menambah capability apa pun. Izin lokasi latar belakang & Live Activity sudah ada di `ios/Config/KMaps-Info.plist`.
6. Di iPhone: aktifkan **Developer Mode**, sambungkan kabel, pilih **Trust**.
7. Pilih iPhone Anda di bilah tujuan Xcode, lalu tekan **⌘R**.
8. Instalasi pertama dengan Apple ID gratis: **Settings → General → VPN & Device Management → Developer App** → percayai sertifikat Anda.

> Struktur target: `KMaps` (aplikasi) dan `KMapsWidget` (ekstensi Live Activity/Dynamic Island, tertanam lewat fase *Embed Foundation Extensions*). `Shared/NavActivityAttributes.swift` ikut di kedua target.

---

## Izin Saat Pertama Menjalankan K-Maps

1. **Lokasi** — pilih **Allow While Using App**. Saat meminta izin latar belakang, pilih **Change to Always Allow**. Bila belum muncul, aktifkan manual di **Settings → Privacy & Security → Location Services → K-Maps → Always** dan pastikan **Precise Location** aktif.
2. **Notifikasi** — pilih **Allow**. Ini kanal utama ke jam GT 5.
3. **Settings → K-Maps → Notifications** — pastikan **Allow Notifications**, **Lock Screen**, **Banners**, **Sounds** aktif.
4. **Settings → K-Maps → Live Activities** — aktifkan agar Live Activity/Dynamic Island tampil.
5. **Settings → General → Background App Refresh** — aktifkan untuk **K-Maps** dan **Huawei Health**.
6. **Settings → Privacy & Security → Location Services** — izinkan **Huawei Health** mengakses lokasi bila diminta.

---

## Pemeriksaan Pertama di iPhone

1. **Peta**: dalam beberapa detik peta Apple Maps tampil (bukan peta abu-abu). Bila kosong, periksa koneksi internet; peta tidak diunduh untuk mode offline.
2. **Lokasi**: setelah GPS terkunci (lebih cepat di luar ruangan), peta otomatis menuju posisi Anda dan penanda panah muncul.
3. **Rumah/Kantor**:
   - tekan lama sebuah titik di peta → muncul kartu **Titik Peta** → pilih **Rumah** atau **Kantor**; atau
   - buka **Tempat Tersimpan** (chip **Favorit** → ikon **+**, atau chip **Rumah/Kantor** saat belum diatur) → cari nama tempat/alamat → pilih hasilnya → **Simpan**.
4. **Rute**: cari tempat (mis. "Monas") → pilih hasil → lembar **Pratinjau Rute** muncul dengan rute, jarak, durasi, dan cuaca tujuan → **Mulai Navigasi**.
5. **Notifikasi jam**: buka **Pengaturan → Notifikasi Jam → Kirim Notifikasi Uji ke Jam**. Notifikasi pertama berjudul `200 m · Kiri` dengan isi `← Jl. Jend. Sudirman` harus muncul di iPhone. Setelah Huawei Health diatur, notifikasi yang sama muncul di GT 5. Setiap tekan tombol uji memakai sampel berikutnya: `50 m · Putar Balik`, `300 m · Bundaran`, `150 m · Kanan`, `500 m · Lurus`.
6. **Pengaturan jam**: di kartu **Notifikasi Jam**, coba **Auto-Hapus Notifikasi** (3/5/8 dtk atau Tetap Tampil) dan **Anti-Spam** (Jeda 5/10 dtk atau Tanpa Jeda). Pratinjau di layar berubah sesuai sampel.

## Kapan Notifikasi Jam Dikirim?

Saat navigasi aktif, notifikasi belokan hanya diperbarui jika salah satu terjadi:

- arah belokan berubah,
- nama jalan/detail berubah,
- jarak melewati ambang **100 m** atau **50 m**, atau
- **jeda anti-spam** habis (5/10 detik, atau langsung bila "Tanpa Jeda").

Notifikasi memakai satu ID tetap sehingga yang baru selalu menggantikan yang lama.

## Pemecahan Masalah Singkat

| Gejala | Yang perlu diperiksa |
| --- | --- |
| Peta kosong / abu-abu | Koneksi internet iPhone; buka-tutup aplikasi. Peta Apple Maps butuh internet. |
| Posisi tidak muncul | Izin Lokasi **While Using** atau **Always**, Precise Location aktif; coba di luar ruangan. |
| Rute gagal dimuat | Koneksi internet; coba moda kendaraan lain; ketuk **Coba Lagi**. Valhalla/OSRM publik bisa sesekali lambat. |
| Notifikasi uji tidak muncul di iPhone | Izin Notifikasi; **Settings → K-Maps → Notifications**; fokus/DND. |
| Notifikasi muncul di iPhone, tidak di jam | Lihat [INSTALL-WATCH.md](INSTALL-WATCH.md) bagian pemecahan masalah. |
| Aplikasi tidak mau terbuka setelah beberapa hari | Sertifikat Apple ID gratis 7 hari sudah kedaluwarsa — pasang ulang lewat Sideloadly. |
| Sideloadly gagal tanda tangan | Pastikan Apple ID & kata sandi benar, 2FA dimasukkan, driver iPhone terpasang. |

Catat hasil pengujian Anda di [CHECKLIST.md](CHECKLIST.md).
