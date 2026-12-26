# Nusantara: Zaman Kerajaan — Tahap 19

Game strategi real-time bernuansa kerajaan Nusantara, dibuat dengan Godot 4.4 (renderer Mobile) dan disiapkan untuk Android.

## Fitur proyek
- Empat kerajaan: Majapahit, Sriwijaya, Mataram, dan Sunda.
- Ekonomi desa, pengumpulan sumber daya, penduduk, konstruksi, dan teknologi.
- Perekrutan pasukan, pertempuran, kapal, dan AI dengan beberapa tingkat kesulitan.
- Peta 3D, vegetasi, air, kabut, siklus waktu, HUD, mini-map, menu, dan kontrol sentuh.
- Pengaturan dan penyimpanan progres.

## Build dan validasi
Gunakan Godot 4.4.x, export templates Android yang cocok, JDK 17, Android SDK/NDK, Python 3.11, dan NumPy 1.26.4.

```bash
python3 -m pip install -r requirements-build.txt
./build_apk.sh --validate-only
./build_apk.sh
```

Build Android debug menghasilkan `build/nusantara.apk`. APK debug untuk pengujian manual; distribusi Play Store memerlukan penandatanganan rilis milik pengembang dan pengujian perangkat.

## Otomatisasi GitHub Actions
Workflow `.github/workflows/android-apk.yml` menjalankan pemeriksaan statis, audit keseimbangan, generator audio orisinal, tujuh pengujian Godot, lalu ekspor APK debug. Artifact bernama `Nusantara-Zaman-Kerajaan-Android-APK` tersedia pada halaman Actions setelah run sukses.

## Catatan
Audio dihasilkan dari `tools/make_audio.py` saat build agar repository lebih ringan. Jangan menaruh keystore pribadi, password, token, atau kredensial di repository.
