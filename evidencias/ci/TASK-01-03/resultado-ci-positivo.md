# TASK-01-03 — Resultado positivo de CI (PR #2)

**Estado:** ejecución positiva de CI verificada en GitHub Actions; **control negativo controlado pendiente** de autorización.

## Contexto y trazabilidad

- **PR:** [#2](https://github.com/lushiban/Proyecto_final_PAA/pull/2) (`chore/ci-infrastructure` → `planificacion_de_proyecto`, estado `OPEN`).
- **Commit evaluado (`headSha` / `HEAD`):** `77f8e51bd3de69be2dc729bb60cd0f58b16855ea`.
- **Ejecución:** [47960086752](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/47960086752) (`LocalDrop CI`, evento `pull_request`, estado `completed`, conclusión `success`).
- **Requisito relacionado:** RNF-12.

## Comprobación en logs de CI

Consultados mediante `gh run view 47960086752 --repo lushiban/Proyecto_final_PAA --log`:

| Concepto | Resultado acreditado en logs |
| --- | --- |
| Flutter y Dart (Ubuntu y Windows) | `Flutter 3.47.1 • channel stable` / `Tools • Dart 3.13.1 • DevTools 2.60.0` |
| JDK efectivo en Ubuntu | Temurin 17 (`/opt/hostedtoolcache/Java_Temurin-Hotspot_jdk/17.0.21-2/x64`); `flutter config --jdk-dir="$JAVA_HOME"` fijó `jdk-dir` a esa ruta y `java -version` registró `openjdk version "17.0.21.1" 2026-11-17` (`Temurin-17.0.21.1+2`). |
| Formato (`Check Dart formatting`) | `Formatted 2 files (0 changed) in 0.01 seconds.` |
| Análisis (`Analyze`) | `Analyzing local_drop...` / `No issues found! (ran in 5.3s)` |
| Pruebas (`Test with coverage`) | `✅ Counter increments smoke test` / `🎉 1 test passed.` |
| NDK y licencias (`Prepare Android toolchain on the runner`) | `sdkmanager` ejecutado con `</dev/null` para `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`; descompresión de `android-ndk-r28c` al 100 % sin fallo ni solicitud interactiva de licencias (el detalle textual de licencias preaceptadas no consta impreso aparte en el log). |

## Cobertura verificada (`localdrop-coverage-lcov`)

Descargado con `gh run download 47960086752 --repo lushiban/Proyecto_final_PAA` a directorio temporal fuera del repositorio:

- **Archivo:** `lcov.info` (`254` bytes descomprimido; artefacto ZIP reportado por la API con `262` bytes, `expired: false`).
- **Archivo Dart incluido:** `SF:lib/main.dart` (único archivo).
- **Métricas LCOV:** `LF:26` (líneas instrumentadas), `LH:24` (líneas cubiertas; `DA:3,0` y `DA:4,0` sin cubrir).
- **Porcentaje real de cobertura de líneas:** **92.31 %** (`24 / 26`).

## Limitaciones y pendientes

- La cobertura del 92.31 % corresponde **únicamente al esqueleto inicial de Flutter** (`lib/main.dart` con `Counter increments smoke test`) y no representa cobertura del futuro MVP ni de requisitos funcionales de LocalDrop.
- Queda pendiente el **control negativo controlado** exigido en TASK-01-03 (verificar fallo detectable en CI sin debilitar pruebas).
