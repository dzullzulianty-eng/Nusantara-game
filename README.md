# Nusantara: Zaman Kerajaan

Repository proyek game strategi real-time Nusantara berbasis Godot 4.4.

## Memasukkan proyek Tahap 19

Repository ini masih kosong pada saat persiapan build dilakukan. Untuk mengirim seluruh aset proyek (scene, script, gambar, shader, audio, dan konfigurasi), unggah berkas **Nusantara_Tahap19_AndroidReady.zip** ke direktori utama repository melalui **Add file → Upload files**, lalu commit ke branch `main`.

Workflow Android akan:
1. Mengenali proyek Godot yang diunggah langsung atau mengekstrak arsip Tahap 19.
2. Menyiapkan Java 17, Android SDK/NDK, Godot 4.4.1, dan export templates.
3. Menjalankan pemeriksaan statis serta tujuh skrip pengujian.
4. Mengekspor APK Android mode debug dan menerbitkannya sebagai artifact GitHub Actions.

## Mengunduh APK

Setelah workflow selesai dengan status **success**, buka tab **Actions**, pilih run terbaru, lalu unduh artifact **Nusantara-Zaman-Kerajaan-Android-APK**. APK debug ditujukan untuk pengujian dan pemasangan manual; ini bukan paket rilis Play Store.

## Menjalankan proyek dari Godot

Buka folder yang memuat `project.godot` menggunakan Godot 4.4 atau lebih baru. Untuk pemeriksaan lokal, jalankan:

```bash
./build_apk.sh --validate-only
```

Untuk mengekspor APK, konfigurasi Android SDK, JDK, dan export templates Godot terlebih dahulu, kemudian jalankan:

```bash
./build_apk.sh
```

## Catatan

Jangan unggah ke repository ini file keystore pribadi, password signing, token, atau kredensial. Untuk rilis bertanda tangan milik sendiri, atur keystore secara privat di GitHub Actions Secrets dan konfigurasi export preset secara terpisah.
