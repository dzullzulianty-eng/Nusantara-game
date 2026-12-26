# Laporan Audit Tahap 10

## Status APK: BELUM DIBUAT
Lingkungan audit tidak punya Godot, export templates, Android SDK, atau internet. Lokasi APK: tidak ada.

## Yang benar-benar dijalankan
- tools/check.py (statis): 38 skrip; path res://, kurung, urutan extends, const F/S/G. Ini bukan kompilasi.
- tools/audit.py: keseimbangan bonus dasar faksi.

## Pengujian (semua BELUM DIUJI)
| Uji | Cara |
|---|---|
| Permainan baru, menu pengaturan | manual |
| Pembangunan | tests/test_kingdom.gd |
| Sumber daya | tests/test_economy.gd |
| Perekrutan, pertempuran | tests/test_army.gd + manual |
| AI | tests/test_ai.gd |
| Sentuh | tests/test_controls.gd + HP asli |
| Penyimpanan/pemuatan | manual: ubah pengaturan, tutup, buka lagi |
| Performa ramai | HP asli, profiler Godot |

## Diperbaiki
- Panel tujuan bertabrakan dengan tombol pemasangan bangunan.
- Data bangunan hancur tertinggal di eco.nodes.
- BoxMesh dan material penduduk kini dipakai ulang; benda kecil tidak membuat bayangan.
- Konfigurasi ekspor Android, ikon, versi, skrip build.

## Masalah yang masih ada
- Tidak ada simpan/muat pertandingan. Hanya pengaturan dan progres kampanye yang disimpan.
- Bangunan masih banyak draw call (satu mesh per balok, belum digabung).
- LOD hanya untuk tanaman kecil dan padi.
- Kampanye (kecuali Benteng Pakuan), pertempuran bebas, dan pembangunan tidak punya kondisi kalah.
- AI tidak meriset teknologi baru.
- Gelombang bertahan bisa macet bila musuh tidak menemukan jalur.
- Audio sintetis sederhana. Jembatan belum ada.
- APK skrip ini versi debug; rilis Play Store perlu keystore sendiri dan format AAB.
- Izin Android: tidak ada yang diaktifkan (permainan offline). Orientasi: sensor landscape. Verifikasi di perangkat.

## Cara membangun
1. Pasang Godot 4.4, export templates, JDK 17, Android SDK; atur path SDK dan debug keystore di Editor Settings.
2. Jalankan: GODOT=/path/godot ./build_apk.sh
3. Pasang: adb install build/nusantara.apk
