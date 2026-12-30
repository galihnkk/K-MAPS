# K-Maps untuk Huawei Watch (Lite Wearable)

Folder ini berisi proyek **aplikasi jam mandiri K-Maps** untuk jam Huawei kategori *lite wearable*: seri **Watch GT** (termasuk GT 5), **Watch Fit**, **Watch D / D2**, dan **Watch Ultimate**. Aplikasi ini menampilkan HUD navigasi penuh bergaya K-Maps langsung di layar jam — peta, panah belokan, jarak, nama jalan, batas kecepatan, elevasi, mode trail, dan **5 wajah jam** (Aurora, Senja, Hutan, Royal, Monokrom) — bukan sekadar notifikasi.

> **Ini bukan pengganti alur notifikasi Huawei Health.** Aplikasi iPhone K-Maps tetap mengirim notifikasi belokan ke GT 5 lewat Huawei Health (lihat [docs/INSTALL-WATCH.md](../docs/INSTALL-WATCH.md)). Proyek di folder ini adalah aplikasi jam terpisah yang membawa tampilan peta penuh K-Maps ke jam.

## Status jujur

| Tahap | Status |
| --- | --- |
| Kode halaman (HML/CSS/JS ES5), build minify, cek ukuran & ES5 | ✅ Selesai & lulus di lingkungan ini (`node tools/build.mjs`) |
| Uji logika otomatis (291 asersi Node) | ✅ Lulus — `node tools/test-logic.mjs` |
| Pratinjau visual di browser (466×466 bulat & 408×480 kotak) | ✅ Tersedia — `tools/preview/preview.html` |
| Kompilasi menjadi HAP + tanda tangan | ⛔ **Belum** — butuh DevEco Studio legacy 3.1 + HarmonyOS SDK API 6 dan akun Huawei Developer terverifikasi |
| Instalasi & uji di jam fisik | ⛔ **Belum** — belum pernah dijalankan di perangkat |
| Navigasi live dari HP (Wear Engine) | ⛔ **Belum** — butuh companion Android/Huawei; tidak mungkin dari iPhone (lihat batasan) |

Semua klaim "lulus" di atas hanya berlaku untuk lingkup lokal tersebut. Tidak ada klaim sudah diuji di jam.

## Isi folder

```text
huawei/
├── README.md                      # file ini
└── watch-lite/
    ├── build.gradle               # root Gradle (plugin ohos 3.1.5.0, compileSdkVersion 6)
    ├── settings.gradle            # rootProject.name = 'KMapsWatch', include ':entry'
    ├── gradle.properties
    ├── gradlew / gradlew.bat      # Gradle 7.3 wrapper
    ├── package.json
    ├── entry/
    │   ├── build.gradle           # com.huawei.ohos.hap, compatibleSdkVersion 3, proguard off
    │   ├── proguard-rules.pro
    │   └── src/main/
    │       ├── config.json        # manifest: id.kmaps.watch, liteWearable, VIBRATE
    │       ├── resources/base/media/icon.png   # 114×114
    │       └── js/default/
    │           ├── app.js
    │           ├── common/kmaps-config.js      # phonePkgName, phoneFingerprint, demoAfterMs
    │           ├── common/wearengine.js        # hasil build bridge Wear Engine
    │           └── pages/index/
    │               ├── index.hml               # layout HUD (stack/text/canvas/div/button/image)
    │               ├── index.css               # gaya tampilan
    │               └── index.js                # hasil build halaman (jangan diedit manual)
    └── tools/
        ├── index.source.js        # sumber halaman yang mudah dibaca (diedit di sini)
        ├── vendor/wearengine.source.js  # sumber bridge Wear Engine
        ├── build.mjs              # minifier + cek ES5 + cek ukuran
        ├── test-logic.mjs         # 291 asersi logika (stub os, canvas, jam, storage)
        ├── build-preview.mjs      # pembangun pratinjau HTML mandiri
        └── preview/               # preview.html + page-module.js (hasil generate)
```

## Mulai cepat (tanpa DevEco Studio)

Butuh Node.js 18+ (di lingkungan ini: Node v26).

```powershell
cd huawei\watch-lite
node tools\build.mjs            # minify sumber -> index.js & wearengine.js, cek ES5 + batas 48 KB
node tools\test-logic.mjs       # uji logika: demo, companion, geometri, hemat baterai, panah, 5 wajah jam
node tools\build-preview.mjs    # bangun ulang tools\preview\preview.html
```

Lalu buka `tools/preview/preview.html` di browser: dua jam (bulat 466×466 dan kotak 408×480) berjalan dengan **mode demo** — ketuk pil **K-MAPS** di atas untuk memilih 5 wajah jam (Aurora, Senja, Hutan, Royal, Monokrom; panel menutup sendiri dan layar tidur setelah ±12 detik tanpa sentuhan), ketuk badge untuk berganti profil Motor → Sepeda → Hiking, ketuk footer untuk beralih elevasi/metrik, ketuk **N** untuk kunci kompas, ketuk **+ / −** untuk zoom. Setelah ±12 detik tanpa sentuhan, layar meredup (tirai hemat baterai); ketuk untuk bangun.

## Membuat HAP lalu memasang ke jam

Panduan langkah demi langkah (setelah akun Huawei Developer Anda terverifikasi) ada di **[docs/HUAWEI-WATCH.md](../docs/HUAWEI-WATCH.md)**: menyiapkan DevEco Studio legacy 3.1 + SDK API 6, mendaftarkan aplikasi & UDID jam di AppGallery Connect, signing manual, build HAP, dan memasang lewat HUAWEI DevEco Assistant.

## Batasan penting

- **GT 5 yang dipasangkan ke iPhone tidak bisa menerima navigasi live dari iPhone.** Wear Engine tidak mendukung iOS dan `fetch` diblokir pada jam lite yang terhubung ke iPhone. Di kondisi itu aplikasi hanya menjalankan **mode demo** (peta vektor + HUD di dalam aplikasi). Navigasi live butuh companion Android/Huawei.
- **Lite wearable bukan jam penuh.** Hanya HML/CSS/JS ES5, tanpa layanan latar belakang, tanpa lokasi GPS berkelanjutan; halaman JS total ≤ 48 KB, HAP ≤ 10 MB.
- **Bands tidak didukung** oleh platform lite wearable pihak ketiga.
- **Melepas/memasangkan ulang jam** (misalnya pindah dari iPhone ke HP Android untuk memasang HAP) kemungkinan memicu reset pabrik dan menghapus aplikasi yang sudah terpasang.
- **Belum ada publikasi AppGallery.** Untuk jam layar kotak (Watch Fit), publikasi AppGallery memerlukan `distroFilter`; pemasangan HAP langsung via DevEco Assistant tidak memerlukannya.

## Kredit

Protokol Wear Engine dan struktur proyek lite wearable mengacu pada [Amazfit Nav v5.0](https://github.com/just-era/amazfit-balance2-nav) (`watch-huawei-lite`, MIT © 2026 just-era). Tampilan, 5 wajah jam, mode demo, dan seluruh HUD ditulis ulang dengan gaya K-Maps; bridge Wear Engine upstream diringkas (tanpa log konsol, `File`, `PeerDeviceClient`, `ping`) agar total JS tetap di bawah batas 48 KB.
