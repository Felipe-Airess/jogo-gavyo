#!/usr/bin/env bash
# Gera build/gaviao.apk (Android, arm64, depuração) para testar no celular.
# Requisitos: modelos de exportação Android do Godot 4.5.1, JDK 17+,
# apksigner/zipalign (pasta de SDK com build-tools/*/apksigner e
# platform-tools/adb) e chave de teste — configurados nas preferências do
# editor (export/android/*). Na nuvem, ver docs/APK-ANDROID.md.
set -euo pipefail
cd "$(dirname "$0")/../godot-3d"
: "${GODOT:?defina GODOT com o executável do Godot 4.5.1}"
mkdir -p ../build
"$GODOT" --headless --path . --export-debug "Android" ../build/gaviao.apk
ls -la ../build/gaviao.apk
