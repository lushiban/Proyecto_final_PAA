# TASK-01-04 — Artefactos previstos de CI

**Estado:** pasos de compilación y empaquetado redactados. Compilaciones, archivos de salida y ejecución de GitHub Actions pendientes. [Workflow propuesto](../../../.github/workflows/ci.yml) · [Propuesta y revisión](../TASK-01-03/propuesta-ci.md).

| Destino | Compilación propuesta | Artefacto esperado |
| --- | --- | --- |
| Android, Ubuntu x64 | `flutter --no-version-check build apk --debug --no-pub`. JDK 17, API de compilación 36, Build Tools 36.0.0 y NDK 28.2.13676358 en la máquina efímera. | `localdrop-android-debug-apk`, con `app-debug.apk`. El job debe fallar si no se encuentra el APK. |
| Windows, Windows x64 | `flutter --no-version-check build windows --debug --no-pub` en un runner comprobado como x64. Flutter 3.47.1 deduce la arquitectura del host. | `localdrop-windows-x64-debug`, ZIP de la carpeta `build/windows/x64/runner/Debug` completa. Antes de empaquetar se exige el ejecutable, `flutter_windows.dll` y el directorio `data`. |

Se proponen artefactos de depuración con retención de siete días. La descarga se deberá cotejar con el commit y el log de cada job, con verificación de estructura, hashes y contenido antes de aprobar TASK-01-04. Las credenciales de firma de distribución y la publicación de releases quedan fuera de este workflow. El APK inicial se compila con la configuración del esqueleto. El requisito Android API 29 del MVP sigue trazado en ARQ-14. [Flutter Android](https://docs.flutter.dev/deployment/android) · [Flutter Windows](https://docs.flutter.dev/platform-integration/windows/setup) · [GitHub upload-artifact](https://github.com/actions/upload-artifact/releases/tag/v7.0.2).
