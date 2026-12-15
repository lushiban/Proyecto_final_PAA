# Artefactos candidatos y procedencia — LocalDrop v2 (Fase 7)

- **Rama**: `codex/localdrop-v2-f7-validation` (apilada sobre `codex/localdrop-v2-f6-os-integration`, commit `24c3b45`)
- **Toolchain**: Flutter `3.47.1` (`6655482ec0`), Dart `3.13.1`, Gradle APK debug, MSVC / CMake Windows x64 (`Windows 11 Home Single Language 10.0 Build 26200`)
- **Perfil de compilación**: candidatos `debug` locales verificados tras el último cambio de código/tests.

| Artefacto (ruta relativa a `Aplicacion/local_drop/`) | Plataforma | Tamaño (bytes) | SHA-256 | Estado de firma |
| --- | --- | ---: | --- | --- |
| `build/app/outputs/flutter-apk/app-debug.apk` | Android 10+ (API 29+) | `217192748` | `317b1797d0e4698e5b54188d8581bd8fd4e7f6ebc4fd61b4ece936ee76c72056` | Firma académica `debug` |
| `build/windows/x64/runner/Debug/local_drop.exe` | Windows 11 x64 | `1614336` | `3e074d72799d1774330c30684173707ab543dfe0e6dd8aa12a35f57d87380731` | Binario `debug` sin firma de distribución |

## Procedencia y límites

- Los artefactos anteriores corresponden a compilaciones locales limpias posteriores a todas las correcciones de `F7` (`analysis-final.txt`, `green-final.txt`, `windows-final.txt`, `android-final.txt`).
- La configuración de firma de distribución (`T7.3.6`), instalación limpia / actualización física (`T7.3.7`), pruebas físicas con dispositivo real y aprobación humana de merge/release permanecen pendientes del titular.
