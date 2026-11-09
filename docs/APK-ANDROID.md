# APK Android (teste no celular)

**Baixar:** página **Releases** do repositório → "APK de teste (Android)" →
`gaviao-teste.apk`. Gerado automaticamente pelo GitHub Actions
(`.github/workflows/godot-apk.yml`) a cada push na branch do protótipo.
Chave de teste fixa em `tools/android/teste.keystore` (alias `gaviao`,
senha `123456`, escolhida por Felipe): toda versão atualiza por cima da
anterior. Não serve para loja.

- Gerar: `GODOT=/caminho/Godot_v4.5.1 bash scripts/exportar-apk.sh` →
  `build/gaviao.apk` (fora do Git; ~90 MB).
- Preset "Android" em `godot-3d/export_presets.cfg`: arm64, sem Gradle,
  paisagem (sensor), tela cheia imersiva, pacote `com.felipe.gaviao`.
- Assinatura de **depuração** (chave de teste): serve para instalar no próprio
  celular, não para loja.
- Controles de toque ligam sozinhos em tela de toque (`capitulo1/toque.gd`).

## Instalar no celular
1. Baixe o `gaviao.apk` no celular.
2. Abra o arquivo; o Android pede para permitir "instalar apps desconhecidos"
   para o app de onde você abriu (navegador/arquivos). Permita só para isso.
3. Instale e abra "Gavião".

## Como foi montado na nuvem (09/11/2026)
- Modelos Android do Godot 4.5.1 (pacote oficial `export_templates.tpz`).
- `apt install apksigner zipalign adb`; pasta mínima `~/android-sdk` com
  `build-tools/34.0.0/{apksigner,zipalign}` e `platform-tools/adb` (links).
- Chave de teste `~/android-sdk/debug.keystore` (androiddebugkey/android).
- Preferências do editor: `export/android/android_sdk_path`,
  `java_sdk_path`, `debug_keystore*`.
