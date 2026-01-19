# Meet WebView Stress (Flutter)

Esta carpeta contiene un **bundle** (plantilla) para generar un proyecto Flutter que:

- Muestra un botón para abrir un **WebView**.
- Dentro del WebView se carga una página HTML local con un enlace a:
  - `https://meet.google.com/uqm-gtge-tcr`
- Al hacer clic en el enlace, la app intenta abrir Google Meet (o el navegador) usando un **intent externo**.
- Opcionalmente simula:
  - **Carga CPU** (isolate con loops)
  - **Presión de memoria** (reservando MB en RAM)

El objetivo es observar qué ocurre en un teléfono con poca RAM (por ejemplo **Redmi 9A**) cuando el sistema se queda sin memoria al abrir el WebView o al lanzar Meet.

## Requisitos

- Flutter SDK instalado (estable) y Android toolchain.
- Un dispositivo Android (idealmente el Redmi 9A) con depuración USB.

## Generar el proyecto (Android)

### macOS/Linux

1. Abre una terminal en esta carpeta.
2. Ejecuta:

```bash
chmod +x bootstrap_android.sh
./bootstrap_android.sh
```

El proyecto real se generará en `./project/`.

### Windows (PowerShell)

En PowerShell dentro de esta carpeta:

```powershell
./bootstrap_android.ps1
```

## Ejecutar

```bash
cd project
flutter run
```

## Cómo usar la app

1. Ajusta:
   - Segundos de carga CPU antes de abrir.
   - Si quieres mantener la carga CPU mientras el WebView está abierto.
   - Cuánta memoria reservar (MB) y si mantenerla durante el WebView.
2. Presiona **Abrir WebView**.
3. Dentro del WebView, presiona el enlace a Meet.

## Observabilidad recomendada

En una terminal con ADB:

```bash
adb logcat
```

Para ver memoria (aprox.):

```bash
adb shell dumpsys meminfo com.example.meet_webview_stress
```

Notas:
- Si reservas demasiada memoria, Android puede cerrar la app por OOM (Out Of Memory) o matar el proceso en background.
- El comportamiento también puede variar si el Redmi 9A tiene MIUI agresivo con procesos.
