# Artefactos candidatos y procedencia — LocalDrop v2 (Fase 7)

- **Commit base en `main`**: `c7e0b9e` (PR #19, CI verde `run 49910865986`, 104/104 pruebas automatizadas)
- **Toolchain**: Flutter `3.47.1` (`6655482ec0`), Dart `3.13.1`, Gradle APK Release/Debug, MSVC / CMake Windows x64 (`Windows 11 Home Single Language 10.0 Build 26200`)

## Artefactos Release (candidatos actuales desde `main @ c7e0b9e`)

| Artefacto (ruta relativa a `Aplicacion/local_drop/`) | Plataforma | Tamaño (bytes) | SHA-256 | Estado de firma |
| --- | --- | ---: | --- | --- |
| `build/app/outputs/flutter-apk/app-release.apk` | Android 10+ (API 29+) | `76626075` | `a6da376daaa6595d5357698843a25d6653e8c0573d85da5a727dd3ea6213463b` | Firma `debug` en `build.gradle.kts` (`T7.3.6` pendiente de keystore propio) |
| `build/windows/x64/runner/Release/local_drop.exe` | Windows 11 x64 (bundle `Release/`) | `222720` | `31cbfd7b0639cdfe235c999f6fa6bef352ccf5bf47b5bfe87ed69d9db54370c5` | Binario `release` sin firma de código Authenticode |

## Artefactos Debug históricos (corte F7 previo `codex/localdrop-v2-f7-validation`)

| Artefacto (ruta relativa a `Aplicacion/local_drop/`) | Plataforma | Tamaño (bytes) | SHA-256 | Estado de firma |
| --- | --- | ---: | --- | --- |
| `build/app/outputs/flutter-apk/app-debug.apk` | Android 10+ (API 29+) | `217192748` | `317b1797d0e4698e5b54188d8581bd8fd4e7f6ebc4fd61b4ece936ee76c72056` | Firma académica `debug` |
| `build/windows/x64/runner/Debug/local_drop.exe` | Windows 11 x64 | `1614336` | `3e074d72799d1774330c30684173707ab543dfe0e6dd8aa12a35f57d87380731` | Binario `debug` sin firma de distribución |

## Procedencia y límites

- Los artefactos **Release** anteriores fueron compilados localmente desde `main` (`c7e0b9e`) en `49,9 s` (Windows x64 Release) y `168,0 s` (Android Release APK, `73,1 MB` con tree-shaking de iconos) sin modificar dependencias ni código fuente.
- El ejecutable `build/windows/x64/runner/Release/local_drop.exe` requiere su carpeta completa `Release/` (`flutter_windows.dll`, DLLs de plugins y `data/`) para ejecutarse.
- Siguen pendientes de decisión/acción del titular: keystore de firma Release Android (`T7.3.6`), elección de licencia, pruebas físicas del bloque 2 (archivos grandes por bloques + recuperación, Compartir/arrastrar físicos, QR real con cámara y cortes de Wi-Fi), video demostrativo v2 (`T7.3.8`) y eventual publicación de GitHub Release.
