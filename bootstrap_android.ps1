$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Template = Join-Path $Root "template"
$Out = Join-Path $Root "project"

function Require-Command($name) {
  if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
    throw "ERROR: '$name' no esta disponible en PATH. Instala Flutter y vuelve a intentar."
  }
}

Require-Command flutter

if (Test-Path $Out) { Remove-Item -Recurse -Force $Out }

flutter create $Out --platforms=android --org com.example --project-name meet_webview_stress

Copy-Item -Recurse -Force (Join-Path $Template "lib") (Join-Path $Out "lib")
Copy-Item -Force (Join-Path $Template "pubspec.yaml") (Join-Path $Out "pubspec.yaml")
Copy-Item -Force (Join-Path $Template "android\AndroidManifest.xml") (Join-Path $Out "android\app\src\main\AndroidManifest.xml")

Push-Location $Out
flutter pub get
Pop-Location

Write-Host "OK. Proyecto generado en: $Out"
Write-Host "Ejecuta: cd project; flutter run"
