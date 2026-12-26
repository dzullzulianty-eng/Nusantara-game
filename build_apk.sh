#!/usr/bin/env bash
# Build dan validasi Nusantara: Zaman Kerajaan (Godot 4.4+, Android).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"
GODOT_BIN="${GODOT:-godot}"
MODE="${1:-build}"

command -v "$GODOT_BIN" >/dev/null 2>&1 || { echo "Godot tidak ditemukan: $GODOT_BIN" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "Python 3 tidak ditemukan." >&2; exit 2; }

python3 tools/check.py
python3 tools/audit.py
python3 tools/make_menu.py
python3 tools/make_audio.py

# Import seluruh resource sebelum tes agar error resource dan shader muncul lebih awal.
"$GODOT_BIN" --headless --editor --path "$ROOT" --import

for test_name in controls economy kingdom army ai simpan suasana; do
    log_file="$(mktemp)"
    echo "===== UJI: $test_name ====="
    if ! "$GODOT_BIN" --headless --path "$ROOT" --script "res://tests/test_${test_name}.gd" >"$log_file" 2>&1; then
        cat "$log_file"
        rm -f "$log_file"
        echo "TES $test_name GAGAL" >&2
        exit 1
    fi
    cat "$log_file"
    if grep -qE 'SCRIPT ERROR|SHADER ERROR|Parse Error|ERROR:|: GAGAL$|^GAGAL [^:]|^GAGAL:[[:space:]]*[1-9][0-9]*([[:space:]]|$)' "$log_file"; then
        rm -f "$log_file"
        echo "TES $test_name melaporkan error." >&2
        exit 1
    fi
    rm -f "$log_file"
done

if [[ "$MODE" == "--validate-only" ]]; then
    echo "VALIDASI SELESAI: pemeriksaan statis dan 7 pengujian lulus."
    exit 0
fi

mkdir -p build
rm -f build/nusantara.apk
"$GODOT_BIN" --headless --path "$ROOT" --export-debug "Android" build/nusantara.apk
test -s build/nusantara.apk
sha256sum build/nusantara.apk | tee build/nusantara.apk.sha256
echo "APK berhasil dibuat: $ROOT/build/nusantara.apk"
