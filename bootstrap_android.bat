@echo off
setlocal enabledelayedexpansion

where flutter >nul 2>nul
if errorlevel 1 (
  echo ERROR: flutter no esta en PATH. Instala Flutter y vuelve a intentar.
  exit /b 1
)

set ROOT=%~dp0
set OUT=%ROOT%project
set TEMPLATE=%ROOT%template

if exist "%OUT%" rmdir /s /q "%OUT%"

flutter create "%OUT%" --platforms=android --org com.example --project-name meet_webview_stress

xcopy /e /i /y "%TEMPLATE%\lib" "%OUT%\lib" >nul
copy /y "%TEMPLATE%\pubspec.yaml" "%OUT%\pubspec.yaml" >nul
copy /y "%TEMPLATE%\android\AndroidManifest.xml" "%OUT%\android\app\src\main\AndroidManifest.xml" >nul

pushd "%OUT%"
flutter pub get
popd

echo OK. Proyecto generado en: %OUT%
echo Ejecuta: cd project ^&^& flutter run
