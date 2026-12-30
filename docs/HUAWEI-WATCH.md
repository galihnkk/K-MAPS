# Panduan K-Maps Watch — Aplikasi Jam Huawei (Lite Wearable)

Dokumen ini menjelaskan **aplikasi jam K-Maps** di folder [`huawei/watch-lite/`](../huawei/watch-lite): apa fungsinya, apa bedanya dengan notifikasi Huawei Health, apa yang sudah dan belum diuji, serta langkah yang perlu Anda lakukan **setelah akun Huawei Developer terverifikasi** untuk mengompilasi, menandatangani, dan memasangnya ke Huawei Watch GT 5.

> **Status singkat:** kode, build JS, 291 uji logika, dan pratinjau visual (termasuk 5 wajah jam) sudah selesai dan lulus di lingkungan pengembang. **HAP belum pernah dikompilasi, belum ditandatangani, dan belum pernah diuji di jam fisik.** Panduan di bawah adalah langkah yang harus dijalankan di PC yang memiliki DevEco Studio legacy + SDK API 6, dengan akun Huawei Developer terverifikasi.

---

## 1. Dua jalur K-Maps ke jam Anda

| | **Notifikasi Huawei Health** (sudah ada di K-Maps iPhone v1.0.1) | **Aplikasi jam K-Maps Watch** (proyek ini) |
| --- | --- | --- |
| Cara kerja | K-Maps iPhone mengirim notifikasi belokan → diteruskan Huawei Health ke jam | Aplikasi terpasang di jam, menampilkan HUD peta penuh K-Maps |
| Di GT 5 yang dipasangkan ke **iPhone** | ✅ Berjalan (lihat [INSTALL-WATCH.md](INSTALL-WATCH.md)) | 🟡 Hanya **mode demo** — tidak bisa menerima data live dari iPhone |
| Di GT 5 yang dipasangkan ke **HP Android/Huawei** + companion Wear Engine | Notifikasi tetap bisa | ✅ Kandidat navigasi live (belum diuji) |
| Yang perlu dipasang | IPA K-Maps (Sideloadly) | HAP bertanda tangan (DevEco Studio + DevEco Assistant) + companion Android |

Aplikasi jam ini **tidak menggantikan** alur notifikasi K-Maps iPhone. Keduanya bisa hidup berdampingan, tetapi keduanya membutuhkan pemasangan jam dengan HP yang berbeda: iPhone untuk notifikasi, HP Android/Huawei untuk aplikasi jam dan navigasi live.

---

## 2. Apa yang sudah dan belum diverifikasi

| Pemeriksaan | Status | Bukti / catatan |
| --- | --- | --- |
| Kode halaman HML/CSS/JS ES5 + manifest | ✅ Selesai | `huawei/watch-lite/entry/src/main/` |
| Build minify + cek ES5 + batas ukuran JS | ✅ Lulus lokal | `node tools/build.mjs` → total JS **46.748 byte / 49.152 (95,1%)** |
| Uji logika otomatis | ✅ **291 lulus, 0 gagal** | `node tools/test-logic.mjs` (stub OS, canvas, jam, storage) |
| Pratinjau visual 466×466 bulat & 408×480 kotak + 5 wajah jam | ✅ Ada | `huawei/watch-lite/tools/preview/preview.html` (emulasi browser, **bukan** rekaman jam) |
| Kompilasi menjadi HAP di DevEco Studio | ⛔ **Belum** | Lingkungan ini tidak punya DevEco Studio/Java/SDK API 6 |
| Signing manual (`.p12` + `.cer` + `.p7b`) | ⛔ **Belum** | Butuh akun Huawei Developer terverifikasi + akses AppGallery Connect |
| Instalasi ke Watch GT 5 via DevEco Assistant | ⛔ **Belum** | Butuh HP Android/Huawei + jam yang dipasangkan ke HP tersebut |
| Uji di jam fisik (layar, sentuh, getar, hemat baterai) | ⛔ **Belum** | Belum ada perangkat yang terpasang |
| Navigasi live via companion Wear Engine | ⛔ **Belum** | Belum ada aplikasi companion Android K-Maps |

Status per butir uji jam dicatat di bagian **W** pada [CHECKLIST.md](CHECKLIST.md).

---

## 3. Yang perlu Anda siapkan setelah akun Huawei Developer disetujui

Akun trial yang belum terverifikasi **tidak cukup**: lite wearable tidak punya jalur "debug bebas", sehingga verifikasi akun (real-name verification) diperlukan untuk mendaftarkan aplikasi, perangkat, dan membuat profil penandatanganan. Setelah akun terverifikasi, siapkan:

1. **PC Windows 10/11** (disarankan) dengan ruang disk memadai dan koneksi internet stabil.
2. **DevEco Studio legacy 3.1.x** + **HarmonyOS SDK API 6 (Lite Wearable)**.
   - Versi DevEco Studio terbaru tidak lagi mendukung SDK di bawah API 10, sedangkan proyek ini memakai model Gradle legacy API 6 (`com.huawei.ohos:hap:3.1.5.0`).
   - Unduh dari arsip resmi Huawei: <https://developer.huawei.com/consumer/cn/deveco-studio/archive/> (halaman berbahasa Mandarin; cari **DevEco Studio 3.1** untuk Windows). Panduan komunitas 2026 [Guide-to-develop-Litewearables-2026](https://github.com/justvladcreate/Guide-to-develop-Litewearables-2026) juga merangkum langkah ini dan menyediakan salinan SDK API 6 bila tautan arsip berubah.
   - Di DevEco: **Tools → SDK Manager**, arahkan ke folder SDK yang memuat API 6 (Lite Wearable) sampai semua centang hijau.
3. **Node.js 18+** (opsional) — hanya jika Anda ingin membangun ulang JS halaman di PC tersebut (`node tools/build.mjs`). Build HAP di DevEco tidak memerlukan Node dari luar.
4. **HP Android/Huawei** dengan:
   - **Huawei Health** (pasang dari AppGallery) untuk memasangkan GT 5 ke HP Android;
   - **HUAWEI DevEco Assistant (HDEA)** v1.2.1.x — APK-nya dibagikan di panduan komunitas di atas. HDEA adalah satu-satunya cara memasang HAP ke jam lite wearable.
5. **Huawei Watch GT 5 yang dipasangkan ke HP Android tersebut**, bukan ke iPhone.
   - ⚠️ **Peringatan:** melepas jam dari iPhone lalu memasangkannya ke HP Android (atau sebaliknya) kemungkinan besar memicu **reset pabrik** dan menghapus aplikasi yang sudah terpasang di jam. Siapkan cadangan data jam dan lakukan di waktu luang.
6. **Aplikasi companion Android (opsional, hanya untuk mode live)** — lihat bagian 10. Untuk mode demo saja, companion belum diperlukan.

> Perlu diketahui: dokumen ini ditulis dari riset dokumentasi resmi Huawei dan panduan komunitas 2026; nama menu di AppGallery Connect/DevEco dapat sedikit berbeda tergantung versi konsol dan wilayah akun.

---

## 4. Langkah 1 — Buka proyek di DevEco Studio

1. Salin folder `huawei/watch-lite` dari repo ini ke PC, ke path **tanpa spasi**, misalnya `C:\KMapsWatch`.
2. Buka DevEco Studio 3.1 → **File → Open** → pilih folder `KMapsWatch` → tunggu Gradle sync selesai (mengunduh dependensi dari `repo.huaweicloud.com` dan `developer.huawei.com`).
3. Periksa **File → Project Structure → Project**:
   - Compile SDK Version: **6**
   - Compatible SDK Version: **3**
   - (Nilai ini sudah tertulis di `entry/build.gradle`; `compatibleSdkVersion 3` mencegah error 47 saat instalasi.)
4. Buka `entry/src/main/js/default/pages/index/index.hml` untuk memastikan proyek terbaca.
5. Bila Gradle sync gagal dengan pesan `Cannot find module 'webpack.js'`, buka terminal di folder proyek dan jalankan `npm install --ignore-scripts`, lalu sync ulang (saran dari panduan komunitas 2026).

Struktur penting proyek:

```text
watch-lite/
├── build.gradle, settings.gradle, gradle.properties, gradlew(.bat)
├── entry/build.gradle                      # compileSdkVersion 6, compatibleSdkVersion 3
├── entry/src/main/config.json              # id.kmaps.watch · liteWearable · VIBRATE
├── entry/src/main/js/default/
│   ├── pages/index/index.hml|css|js        # HUD (index.js hasil build tool)
│   └── common/kmaps-config.js, wearengine.js
└── tools/                                  # build, tes, pratinjau
```

---

## 5. Langkah 2 — Daftarkan aplikasi dan jam di AppGallery Connect

Menu di AppGallery Connect dapat sedikit berbeda antarversi; alurnya sama:

1. Masuk ke [AppGallery Connect](https://developer.huawei.com/consumer/en/console) dengan akun yang sudah terverifikasi → **My projects → Add project** (atau buka proyek yang ada).
2. **Add app** untuk aplikasi jam:
   - Nama: **K-Maps**
   - Platform: pilih opsi HarmonyOS / perangkat yang sesuai untuk jam lite wearable
   - **Package name / bundle name: `id.kmaps.watch`** — harus sama persis dengan `entry/src/main/config.json`. Bila berbeda, HAP tidak akan mau dipasang.
3. **Buat kunci & sertifikat**:
   - Di DevEco Studio: **Build → Generate Key and CSR**. Simpan berkas keystore **`.p12`**, catat **key alias** dan **password**-nya.
   - Di AGC → bagian **Certificates** (atau *Certificates, App ID and profile*): buat sertifikat baru untuk aplikasi tadi, unggah berkas **CSR** tadi, pilih tipe **Debug** (untuk pemasangan langsung) atau **Release** (untuk publikasi), lalu unduh berkas **`.cer`**.
4. **Daftarkan UDID jam**:
   - Di HP Android, pasangkan GT 5 lewat Huawei Health, lalu buka **HUAWEI DevEco Assistant**. UDID jam ditampilkan di HDEA pada tab perangkat **Lite Wearable**.
   - Di AGC → **Devices** (atau *Users and permissions → Device management*): tambahkan UDID tersebut dengan tipe perangkat Wearable/Watch.
   - Profil debug mengikat daftar UDID (batasnya diatur Huawei; dokumentasi lite wearable menyebut sekitar 10 perangkat per profil). Anda bisa menambahkan UDID lebih dari satu jam bila perlu.
5. **Buat profil penandatanganan (`.p7b`)**:
   - Di AGC → **Profiles** (atau *HAP Provision Profile*): tambahkan profil baru, pilih aplikasi `K-Maps`, sertifikat `.cer` tadi, dan UDID jam yang sudah didaftarkan, lalu unduh berkas **`.p7b`**.
   - Bila nanti menambah UDID jam lain, Anda harus membuat/mengunduh ulang `.p7b` — profil lama tidak memuat UDID baru (penyebab umum error 31).

> ⚠️ Jangan pernah mengunggah atau meng-commit berkas `.p12`, `.cer`, `.p7b`, password, atau kunci keystore ke repo publik.

---

## 6. Langkah 3 — Signing manual di DevEco Studio

Lite wearable **tidak mendukung "Automatically generate signature"**; semua berkas signing diisi manual.

1. Buka DevEco Studio → **File → Project Structure → Project → Signing Configs**.
2. Bila ada pilihan/centang **Automatically generate signature**, **hilangkan centangnya**.
3. Isi kolom berikut dari berkas yang Anda buat di Langkah 2:
   - **Store file**: berkas `.p12`
   - **Store password**: password keystore
   - **Key alias**: alias kunci
   - **Key password**: password kunci
   - **Profile file**: berkas `.p7b`
   - **Certpath**: berkas `.cer`
4. Klik **Apply → OK**.
5. Bila muncul pilihan build variant/konfigurasi, pastikan konfigurasi tersebut terpakai untuk modul **entry**.

---

## 7. Langkah 4 — Build HAP

1. Di DevEco Studio: **Build → Build Hap(s)/APP(s) → Build Hap(s)**.
2. Berkas hasil build biasanya berada di:
   ```text
   <folder proyek>\build\outputs\hap\debug\liteWearable\entry-bin-debug-lite-signed.hap
   ```
   (path dapat sedikit berbeda; cari `*.hap` di bawah folder `build\outputs`).
3. Periksa ukuran HAP: harus **≤ 10 MB** (seharusnya jauh di bawahnya — total JS halaman 46,7 KB, ikon 12 KB).
4. Bila build gagal:
   - **Signing gagal / "Missing signingConfigs"** → periksa kembali Langkah 3; pastikan `.p7b`, `.cer`, dan `.p12` berasal dari aplikasi & akun yang sama.
   - **Bundle name tidak cocok** → `id.kmaps.watch` di `config.json` harus sama dengan aplikasi di AGC.
   - **SDK tidak ditemukan** → arahkan SDK Manager ke folder HarmonyOS SDK API 6 (Langkah 1).
   - **`Cannot find module 'webpack.js'`** → `npm install --ignore-scripts` di folder proyek, lalu sync ulang.

---

## 8. Langkah 5 — Pasang ke Huawei Watch GT 5 via HDEA

1. Pastikan GT 5 sudah dipasangkan ke HP Android lewat **Huawei Health**, Bluetooth aktif, dan jam terhubung.
2. Buka **HUAWEI DevEco Assistant (HDEA)** di HP, izinkan semua permintaan akses (penyimpanan, Bluetooth/lokasi), lalu pastikan jam Anda muncul di daftar perangkat. (HDEA memerlukan koneksi ke akun Huawei Developer yang sama dengan yang dipakai saat signing.)
3. Salin berkas `.hap` hasil build ke HP, lalu pindahkan ke folder **`haps`** di penyimpanan internal HP: `/sdcard/haps/`. Cara termudah: sambungkan HP ke PC dengan kabel USB (mode transfer berkas), lalu salin ke `Internal storage\haps\` (buat foldernya bila belum ada).
4. Di HP, buka **HDEA → Apps**, pilih `entry-bin-debug-lite-signed.hap`, lalu tekan **Install** dan tunggu konfirmasi.
5. Di jam: buka daftar aplikasi → **K-Maps** → buka. Karena belum ada companion, setelah **3,2 detik** mode demo berjalan otomatis.
6. Bila perlu melepas: hapus aplikasi dari daftar aplikasi di jam atau lewat HDEA.

### Mengatasi masalah instalasi

| Gejala | Kemungkinan penyebab & solusi |
| --- | --- |
| **Error 31** (signature/authorization) | UDID jam belum terdaftar di AGC, atau `.p7b` belum dibuat ulang setelah UDID ditambahkan. Daftarkan UDID, buat ulang profil debug, unduh `.p7b` baru, pasang lagi di Signing Configs, **Build → Clean Project**, build ulang. Bisa juga sertifikat/profil kedaluwarsa. |
| **Error 34** (ukuran JS halaman) | Total JS halaman melebihi 48 KB. Jalankan `node tools/build.mjs` dan pastikan baris "total JS" di bawah batas; jangan menambah berkas JS baru tanpa menghitung. |
| **Error 15** (batas aplikasi) | Jumlah aplikasi pihak ketiga di jam sudah mencapai batas; hapus aplikasi lain yang tidak terpakai. |
| **Error 47** (kompatibilitas SDK) | `compatibleSdkVersion` terlalu tinggi; proyek sudah memakai `3` di `entry/build.gradle`. Pastikan Project Structure juga menampilkan Compatible SDK 3. |
| Teks di HDEA tidak terbaca | Ganti tema HP (terang ↔ gelap) lalu buka ulang HDEA. |
| Jam tidak muncul di HDEA | Pastikan GT 5 terpasang di Huawei Health (bukan hanya Bluetooth), dan UDID sudah didaftarkan di AGC. Coba pasang ulang HDEA. |
| Jam tidak bisa memasang karena terpasang ke iPhone | HDEA hanya bekerja dengan jam yang dipasangkan ke HP Android/Huawei. Memindahkan pasangan kemungkinan mereset jam. |

---

## 9. Menguji di jam (mode demo, tanpa companion)

Daftar di bawah adalah butir **W** di [CHECKLIST.md](CHECKLIST.md). Catat hasilnya apa adanya.

1. **Buka aplikasi** — ikon **K-Maps** muncul di daftar aplikasi jam; aplikasi terbuka tanpa crash.
2. **Auto-demo** — tanpa companion, setelah ±3,2 detik muncul `DEMO MOTOR` dengan peta, panah belokan, jarak, nama jalan, rambu `40`, dan footer elevasi (`Naik 14 m`).
3. **Belokan & overspeed** — panah/jarak/nama jalan berganti saat mendekati tiap ruas; saat kecepatan melewati 40 km/j, rambu berubah merah dan jam bergetar (dua kali).
4. **Badge** — ketuk badge: `DEMO MOTOR → DEMO SEPEDA → DEMO HIKING → DEMO MOTOR`. Profil trail menampilkan panel pace/waypoint/total jarak.
5. **Footer** — ketuk footer: beralih grafik elevasi ↔ metrik (ETA, SISA, LAJU) + baris status.
6. **Kompas & zoom** — tombol `N` mengubah warna (amber = kunci utara); `+ / −` memperbesar/memperkecil peta demo.
7. **Hemat baterai** — diamkan ±12 detik tanpa sentuhan: layar menampilkan tirai `K-MAPS / Hemat baterai / Ketuk untuk bangun`; ketuk untuk bangun.
8. **5 wajah jam** — ketuk pil `K-MAPS` di pita atas: panel `WAJAH JAM` muncul berisi **Aurora, Senja, Hutan, Royal, Monokrom** dengan baris aktif bertanda `AKTIF`. Ketuk salah satu: seluruh HUD, peta demo, dan grafik elevasi berganti warna, baris status menampilkan `Wajah <Nama>`, jam bergetar pendek, dan pilihan tersimpan. Ketuk latar gelap untuk menutup; bila panel dibiarkan terbuka lebih dari 12 detik, panel menutup sendiri lalu layar masuk mode hemat baterai.
9. **Tiba & ulang** — setelah mencapai tujuan muncul `Tiba` lalu demo mengulang dari awal setelah 5 detik.
10. **Kembali ke jam** — tekan tombol atas untuk keluar, buka lagi; halaman termuat ulang dengan normal dan wajah jam terakhir tetap terpakai.
11. **Layar kotak** (bila ada Watch Fit) — tata letak 408×480 tampil tanpa terpotong, termasuk panel pemilih wajah.

### 5 wajah jam

| Wajah | Nuansa | Latar | Aksen utama |
| --- | --- | --- | --- |
| **Aurora** (default) | Malam biru • mint | `#070D18` / `#0B1424` | `#2EE6C5` · cyan `#22D3EE` · biru `#38BDF8` |
| **Senja** | Jingga • magenta | `#150B12` / `#1B0F18` | `#FF8A5B` · magenta `#FF5D8F` · amber `#FFB86B` |
| **Hutan** | Zamrud • limau | `#05130E` / `#081A13` | `#34D399` · limau `#A3E635` · teal `#5EEAD4` |
| **Royal** | Indigo • violet | `#0A091D` / `#0F0D28` | `#8B7CFF` · biru `#60A5FA` · lavender `#C4B5FD` |
| **Monokrom** | Hitam putih • grafit | `#05080C` / `#0B0F14` | `#F4F6F8` · perak `#C9CFD6` · grafit `#AEB7C2` |

Setiap wajah memakai palet 35 warna sendiri untuk HUD, peta demo (sungai, taman, jalan, rute, puck), serta grafik elevasi. Warna rambu kecepatan, badge, panah/status, dan baris pemilih dihitung ulang dari palet aktif. Pilihan disimpan di penyimpanan lokal jam dengan kunci `kmaps.face` (`@system.storage`) dan dipulihkan saat aplikasi dibuka lagi; nilai yang tidak valid kembali ke Aurora. Panel pemilih memakai latar gelap transparan yang sama untuk semua tema, tidak menghentikan mode demo, dan menunda tidur layar selama terbuka (maksimal 12 detik).

---

## 10. Menghubungkan navigasi live (opsional — butuh companion Android/Huawei)

> Bagian ini **belum bisa dijalankan** dari lingkungan pengembang. Jangan mengharapkan navigasi live sebelum ada companion Android yang memakai Wear Engine.

Cara kerjanya: companion di HP menghitung rute, menggambar peta PNG, lalu mengirim **telemetri JSON** dan **berkas PNG** ke jam lewat Wear Engine P2P. Jam mengirim balik perintah `{"cmd":"zoom","zoom":N}` dan `{"cmd":"toggleCompass"}`. Protokol ini sama dengan companion [Amazfit Nav v5.0](https://github.com/just-era/amazfit-balance2-nav) (`HuaweiWearBridge.kt`).

Langkah yang diperlukan:

1. **Aplikasi companion Android** — repo ini belum menyertakan companion Android K-Maps. Pilihannya:
   - build companion upstream (v3.0) dengan package `id.kmaps.companion` dan keystore Anda sendiri; atau
   - tunggu/kerjakan companion Android K-Maps terpisah.
2. **Aktifkan Wear Engine di AppGallery Connect** (gratis): buka *Huawei Developer Console → Ecosystem Services → Wear Engine → Apply for Wear Engine*, pilih aplikasi companion, centang izin manajemen perangkat & komunikasi P2P, lalu kirim (biasanya disetujui Huawei dalam 1–2 hari kerja). Di AppGallery Connect tambahkan juga **SHA-256 sertifikat Android** companion.
3. **Isi konfigurasi di sisi jam** — `entry/src/main/js/default/common/kmaps-config.js`:
   ```js
   var CONFIG = {
     phonePkgName: 'id.kmaps.companion', // samakan dengan package name companion Anda
     phoneFingerprint: 'SHA256_SERTIFIKAT_ANDROID_TANPA_TITIK_DUA', // wajib diisi
     demoAfterMs: 3200
   };
   ```
   Bila memakai companion upstream yang belum diganti package-nya (`id.amazfit.navcompanion`), isi `phonePkgName` dengan package companion tersebut.
4. **Build ulang JS lalu HAP**: `node tools/build.mjs` → `node tools/test-logic.mjs` → build HAP di DevEco → pasang ulang lewat HDEA.
5. **Daftarkan jam di companion**: di pengaturan companion (pada companion upstream: *Pengaturan → Huawei Watch → Konfigurasi Fingerprint & Package*), isi:
   - **Watch package**: `id.kmaps.watch`
   - **Watch SHA-256 fingerprint**: sidik jari sertifikat *watch* Anda (dari `.cer` / DevEco Studio, tanpa titik dua).
6. **Izin Wear Engine**: saat pertama kali diaktifkan, Huawei Health akan meminta otorisasi Wear Engine — pilih **Izinkan**.
7. Mulai navigasi di companion dan buka K-Maps di jam. Halaman akan keluar dari mode demo begitu menerima telemetri atau peta pertama.

---

## 11. Batasan penting

- **GT 5 + iPhone = mode demo saja.** Wear Engine tidak mendukung iOS, dan pada jam lite yang terpasang ke iPhone `fetch` diblokir. Tidak ada jalur untuk mengirim data navigasi dari iPhone ke aplikasi jam ini; gunakan notifikasi Huawei Health (K-Maps iPhone) untuk informasi belokan di GT 5.
- **GT 5 tetap jam lite wearable** meski firmware-nya HarmonyOS 6.0.0.32: hanya HML/CSS/JS ES5, tanpa layanan latar belakang, tanpa lokasi GPS berkelanjutan, JS halaman ≤ 48 KB (saat ini 46,7 KB), HAP ≤ 10 MB.
- **5 wajah jam hanya mengganti warna**, bukan tata letak atau data; pilihan tersimpan lokal di jam, bukan disinkronkan ke iPhone/companion.
- **Tanpa AppGallery di iPhone.** Jam yang dipasangkan ke iPhone tidak bisa memasang aplikasi jam pihak ketiga lewat AppGallery/HDEA.
- **Pindah pasangan = kemungkinan reset.** Memasangkan jam ke HP Android untuk memasang aplikasi akan melepasnya dari iPhone dan bisa menghapus data jam.
- **Band tidak didukung** oleh platform lite wearable pihak ketiga; daftar resmi lite wearable mencakup seri Watch GT, Watch D/D2, dan FIT. Watch 3/4/5/6 dengan HarmonyOS penuh membutuhkan proyek ArkTS terpisah (tidak termasuk di sini).
- **Publikasi AppGallery** memerlukan paket `.app` bertanda tangan release, peninjauan Huawei, dan `distroFilter` untuk jam layar kotak (Watch Fit). Proyek ini belum menambahkan `distroFilter`; pemasangan HAP langsung via HDEA tidak memerlukannya.
- **Signing otomatis tidak tersedia** untuk lite wearable; setiap pembaruan HAP memerlukan profil `.p7b` yang masih berlaku.
- Aplikasi iPhone K-Maps v1.0.1 dan rilisnya tidak berubah karena proyek ini.

---

## 12. Referensi

- Proyek upstream & protokol Wear Engine: <https://github.com/just-era/amazfit-balance2-nav> (`watch-huawei-lite/`, `android-companion/.../HuaweiWearBridge.kt`, `docs/HUAWEI_SETUP.md`).
- Panduan komunitas 2026 untuk menyiapkan DevEco legacy 3.1, SDK API 6, HDEA, dan signing: <https://github.com/justvladcreate/Guide-to-develop-Litewearables-2026>.
- Arsip DevEco Studio (termasuk 3.1.x): <https://developer.huawei.com/consumer/cn/deveco-studio/archive/>.
- Dokumen resmi Huawei: *Lite Wearables Applications*, *Registering a Debugging Device*, *Configuring App Signing Information / Signing Your App Manually* (developer.huawei.com).
- Catatan pengembang proyek jam: [huawei/watch-lite/README.md](../huawei/watch-lite/README.md) · ringkasan folder: [huawei/README.md](../huawei/README.md).
