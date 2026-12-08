# TASK-01-02 — Verificación del entorno local

**Fecha** 07/12/2026 (Ecuador)
**Rama** `chore/ci-infrastructure`
**Base** `7a3684a0dc7d22ecaea260b0f6454b8c537aaf60`

## Comandos y resultado

Todos los comandos se ejecutaron desde `Aplicacion/local_drop/`. La tabla corresponde a la ejecución cuya salida se conservó. La primera ejecución también devolvió 0 en los tres comandos, pero el capturador leyó una variable incorrecta y guardó líneas vacías. Se corrigió la captura y se repitieron los mismos comandos dentro del permiso otorgado.

| Comando exacto | Salida | Duración de proceso | Resultado, advertencias y errores |
| --- | ---: | ---: | --- |
| `flutter --no-version-check doctor -v` | 0 | 4,28 s | Flutter reportó `No issues found!`. El registro detallado indicó ausencia de `wmic` para una consulta de WMI. La detección de Windows y del toolchain finalizó correctamente. |
| `flutter analyze --no-pub` | 0 | 3,92 s | `No issues found! (ran in 1.1s)`. Cero incidencias de análisis y ninguna falta de dependencias resueltas. |
| `flutter test --no-pub` | 0 | 3,73 s | 1 ejecutada, 1 exitosa y 0 fallidas. `Counter increments smoke test` en `test/widget_test.dart`. La prueba corresponde al esqueleto. |

## Herramientas comprobadas

- **Flutter 3.47.1 stable**, revisión `6655482ec06e547f90abf8ae7590466f4415978d`, y **Dart 3.13.1**. Las tres ejecuciones iniciaron con la resolución local existente.
- **JDK efectivo:** el JBR de Android Studio, **OpenJDK 25.0.2** de 64 bits, build `25.0.2+-15348964-b329.117`. Flutter ejecutó su binario Java con salida 0.
- **Android:** el doctor validó el toolchain, reportó plataforma Android 37.0 y Build Tools **36.0.0** instalados y encontró todas las licencias aceptadas. La plataforma de compilación del esqueleto es API 36 según la configuración heredada del SDK Flutter. No se enumeró ningún Android conectado.
- **Windows:** se detectaron Windows 11 25H2 x64, Visual Studio Build Tools 2026 **18.7.1** y Windows SDK **10.0.26100.0**. Flutter localizó MSVC y CMake mediante `vswhere` y enumeró el destino Windows x64.
- **Integridad:** la revisión Git y los metadatos de versión del SDK se conservaron. Se comprobaron 114 hashes de entrada de archivos de aplicación, contratos y G1. Los comandos no generaron cambios rastreados en ese conjunto. Se reutilizaron los paquetes resueltos y las licencias existentes.

## Dictamen

**TASK-01-02 satisfactoria para la línea base local autorizada.** Se verificaron el entorno local, el análisis y la prueba del esqueleto. La compilación en un runner desde checkout fresco, los artefactos de Android y Windows y la comprobación con dispositivos requieren las tareas posteriores. El JDK 17 elegido para Ubuntu CI se evaluará en el runner, de forma separada del JBR 25 observado localmente. [Preparación previa](preparacion-entorno.md) · [Propuesta CI](../../../.github/workflows/ci.yml).
