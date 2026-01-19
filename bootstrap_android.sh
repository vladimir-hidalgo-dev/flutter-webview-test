#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
TEMPLATE_DIR="$ROOT_DIR/template"
OUT_DIR="$ROOT_DIR/project"

if ! command -v flutter >/dev/null 2>&1; then
  echo "ERROR: 'flutter' no esta en PATH. Instala Flutter y vuelve a intentar." >&2
  exit 1
fi

rm -rf "$OUT_DIR"

# Generate a clean Android project scaffold
flutter create "$OUT_DIR" --platforms=android --org com.example --project-name meet_webview_stress

# Apply our template
cp -R "$TEMPLATE_DIR/lib" "$OUT_DIR/"
cp "$TEMPLATE_DIR/pubspec.yaml" "$OUT_DIR/pubspec.yaml"
cp "$TEMPLATE_DIR/android/AndroidManifest.xml" "$OUT_DIR/android/app/src/main/AndroidManifest.xml"

cd "$OUT_DIR"
flutter pub get

echo "OK. Proyecto generado en: $OUT_DIR"
echo "Ejecuta: cd project && flutter run"
