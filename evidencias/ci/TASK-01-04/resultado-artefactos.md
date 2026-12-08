# TASK-01-04 — Resultado de compilaciones e inspección de artefactos

**Estado:** compilaciones Android y Windows verificadas en CI e inspección estática de los artefactos descargados completada. El cierre definitivo de TASK-01-04 respeta su dependencia de TASK-01-03 (control negativo pendiente) y la aprobación humana correspondiente.

## Contexto y trazabilidad

- **PR:** [#2](https://github.com/lushiban/Proyecto_final_PAA/pull/2) (`chore/ci-infrastructure` → `planificacion_de_proyecto`).
- **Commit evaluado (`headSha` / `HEAD`):** `77f8e51bd3de69be2dc729bb60cd0f58b16855ea`.
- **Ejecución:** [47960086752](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/47960086752) (`LocalDrop CI`).
- **Requisitos relacionados:** RNF-01, RNF-12.

## Resultados de compilación en logs

- **Android (`Ubuntu analysis, tests and APK` → `Build debug APK`):**
  - `Running Gradle task 'assembleDebug'... 135.4s`
  - `✓ Built build/app/outputs/flutter-apk/app-debug.apk`
- **Windows (`Windows x64 build` → `Build Windows x64 debug`):**
  - `Building Windows application... 43.2s`
  - `√ Built build\windows\x64\runner\Debug\local_drop.exe`

## Inspección de artefactos descargados

Descargados mediante `gh run download 47960086752 --repo lushiban/Proyecto_final_PAA` a un directorio temporal fuera del repositorio, sin instalar ni ejecutar binarios:

| Artefacto (GitHub Actions) | Archivo inspeccionado | Tamaño real en disco | SHA-256 | Resultado de inspección estructural |
| --- | --- | --- | --- | --- |
| `localdrop-android-debug-apk` (`70,007,557` B comprimido, `expired: false`) | `app-debug.apk` | `150,418,640` bytes (~143.45 MiB) | `A389EB29EEF2E2095246E02D22EC8740698865B2344E32A2AD8FC0A5E452BE40` | ZIP/APK válido (`147` entradas). Contiene `AndroidManifest.xml` (`6,636` B), `resources.arsc` (`59,092` B), `classes.dex`–`classes5.dex`, librerías `lib/arm64-v8a/libflutter.so`, `lib/arm64-v8a/libVkLayer_khronos_validation.so`, `lib/armeabi-v7a/libflutter.so`, `lib/x86_64/libflutter.so` y `assets/flutter_assets/` (`kernel_blob.bin`, `isolate_snapshot_data`, `vm_snapshot_data`, manifiestos, `NOTICES.Z`, fuentes y shaders). |
| `localdrop-windows-x64-debug` (`33,014,439` B, `expired: false`) | `localdrop-windows-x64-debug.zip` | `33,014,439` bytes (~31.49 MiB) | `A4AF0F19CE6EC0A349E27D74CBE8D66E637F11553A7DF07406A5FAF7820703AA` | ZIP válido (`21` entradas). Contiene `./local_drop.exe` (`1,378,816` B), `./local_drop.pdb` (`8,974,336` B), `./flutter_windows.dll` (`46,622,208` B) y `./data/` con `icudtl.dat` (`864,880` B) y `./data/flutter_assets/` (`kernel_blob.bin`, manifiestos, `NOTICES.Z`, fuentes y shaders). |

## Limitaciones

- Los artefactos corresponden al esqueleto inicial en modo `debug` y no han sido instalados ni ejecutados en dispositivos físicos Android ni en host Windows destino.
- El cierre definitivo de TASK-01-04 queda supeditado al cierre completo de su dependencia `TASK-01-03` (control negativo pendiente).
