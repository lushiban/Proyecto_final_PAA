# Artefactos candidatos y procedencia — LocalDrop v2 (Fase 7)

- **Rama / Commit actual**: `codex/v2-recovery-reconnect-fix` (`bb0e222`, apilada sobre `main @ 6802b63`, 105/105 pruebas automatizadas)
- **Toolchain**: Flutter `3.47.1` (`6655482ec0`), Dart `3.13.1`, Gradle APK Release/Debug, MSVC / CMake Windows x64 (`Windows 11 Home Single Language 10.0 Build 26200`)

## Artefactos Release (candidatos actuales desde `bb0e222`)

| Artefacto (ruta relativa a `Aplicacion/local_drop/`) | Plataforma | Tamaño (bytes) | SHA-256 | Estado de firma |
| --- | --- | ---: | --- | --- |
| `build/app/outputs/flutter-apk/app-release.apk` | Android 10+ (API 29+) | `76691611` | `020cf02755328b1ea586577efdd44b621db94eae4a5be4dd4d3a90dca59290f4` | Firma `debug` en `build.gradle.kts` (`T7.3.6` pendiente de keystore propio) |
| `build/windows/x64/runner/Release/local_drop.exe` | Windows 11 x64 (shell nativo) | `222720` | `31cbfd7b0639cdfe235c999f6fa6bef352ccf5bf47b5bfe87ed69d9db54370c5` | Binario `release` sin firma de código Authenticode |
| `build/windows/x64/runner/Release/data/app.so` | Windows 11 x64 (snapshot AOT Dart) | `7340936` | `d27d3776457d690de2310f2c9ad93a5f3264e1af4a132da4b34dfa6876484442` | Compilación AOT `release` |

## Artefactos Debug históricos (corte F7 previo `codex/localdrop-v2-f7-validation`)

| Artefacto (ruta relativa a `Aplicacion/local_drop/`) | Plataforma | Tamaño (bytes) | SHA-256 | Estado de firma |
| --- | --- | ---: | --- | --- |
| `build/app/outputs/flutter-apk/app-debug.apk` | Android 10+ (API 29+) | `217192748` | `317b1797d0e4698e5b54188d8581bd8fd4e7f6ebc4fd61b4ece936ee76c72056` | Firma académica `debug` |
| `build/windows/x64/runner/Debug/local_drop.exe` | Windows 11 x64 | `1614336` | `3e074d72799d1774330c30684173707ab543dfe0e6dd8aa12a35f57d87380731` | Binario `debug` sin firma de distribución |

## Procedencia y límites

- Los artefactos **Release** anteriores fueron compilados localmente desde `bb0e222` en `36,2 s` (Windows x64 Release) y `84,1 s` (Android Release APK, `73,1 MB` con tree-shaking de iconos) sin modificar dependencias.
- El ejecutable `build/windows/x64/runner/Release/local_drop.exe` requiere su carpeta completa `Release/` (`flutter_windows.dll`, `sqlite3.dll`, `data/app.so` y assets) para ejecutarse.
- Siguen pendientes de decisión/acción del titular: keystore de firma Release Android (`T7.3.6`), elección de licencia, pruebas físicas restantes del Bloque 2 (Compartir/arrastrar físicos `F6`, QR real con cámara `V04`, revocación física *Olvidar* `V16`), video demostrativo v2 (`T7.3.8`) y eventual publicación de GitHub Release.
