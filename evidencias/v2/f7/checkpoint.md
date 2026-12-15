# Checkpoint Fase 7 — Validación integral, rendimiento loopback y entrega técnica

- **Rama**: `codex/localdrop-v2-f7-validation` (base `24c3b45`, `codex/localdrop-v2-f6-os-integration`)
- **CI previos verificados**: F0 (`f4131ad`), F2 (`811fb08`), F3 (`d2a54bf`, run `49651592627`), F4 (`6fb24aa`, run `49655247907`), F5 (`0a7cf26`, run `49657820638`), F6 (`24c3b45`, run `49660955252`) — todos `completed / success`.

## Evidencia observada en F7

1. **Validación integral (`T7.1.1`–`T7.1.5`)**:
   - `Aplicacion/local_drop/test/f7_integral_validation_test.dart` ([integral-test.txt](integral-test.txt)): **3/3** `All tests passed!`:
     - Flujo completo loopback + canales simulados en ambos sentidos: descubrimiento no autorizante (`trusted == false`) → QR v2 (`PairingCode`) → sesión `/localdrop/v2/sessions` con capacidades (`content50`, `events`, `receipts`, `chunks2`, `recovery`, `queue100`) → importación a cola sin autoenvío → envío por bloques con pausa/reanudación → verificación SHA-256 e historial → `Mostrar en el Explorador`; y flujo inverso `windowsToAndroid` por eventos WSS y descarga verificada.
     - Fallo de almacenamiento insuficiente (`StorageBudget.margin`, código `insufficient_storage`) sin alterar archivos publicados existentes.
     - Compatibilidad `/lite/v1` operativa, rechazo explícito `426` ante versión incompatible (`version: 99`) y rechazo de certificado inesperado sin fallback silencioso.
   - Pendiente físico en `T7.1.4`: suspensión física del SO, pantalla bloqueada real y cambio de interfaz Wi-Fi en hardware.

2. **Benchmark loopback por tamaño de bloque (`T7.2.1`–`T7.2.5`)**:
   - `Aplicacion/local_drop/tool/f7_benchmark_test.dart` ([benchmark.md](benchmark.md), [benchmark.json](benchmark.json)): 5 repeticiones de 8 MiB sobre HTTPS loopback (`Windows 11 Home Single Language 10.0 Build 26200`), midiendo por separado preparación, red, verificación SHA-256 y confirmación:
     - `256 KiB` (32 bloques): total mediana `1850.55 ms` `[1820.66..2064.02]`, IQR `220.25 ms`.
     - `1 MiB` (8 bloques): total mediana `1546.02 ms` `[1381.4..1781.09]`, IQR `155.27 ms`.
     - `2 MiB` (4 bloques): total mediana `1417.42 ms` `[1369.74..1542.18]`, IQR `132.19 ms`.
     - Retransmisiones: `0 bytes`; pico `maxRss`: `260 153 344` bytes.
     - **Decisión (`T7.2.4`)**: se mantiene **2 MiB** como tamaño de bloque por defecto. Mediciones sobre LAN física Android ↔ Windows siguen pendientes.

3. **Documentación, MCP/Skill y compilación final (`T7.3.1`–`T7.3.5`, `T7.3.8`)**:
   - Documentos actualizados: `README.md`, `docs/arquitectura.md`, `docs/seguridad.md`, `docs/api.md`, `docs/guia-uso-v2.md`, `docs/matriz_cumplimiento_v2.md` (histórico MVP preservado aparte en `docs/history/mvp-2026-12-14/` e `INV-L01` separado de loopback F7).
   - MCP + Skill: `.agents/skills/localdrop-protocol-verification/SKILL.md` (v0.3) y `tools/localdrop_mcp/` ampliados con `v2_integridad_bloques`, `v2_recuperacion_pausa`, `v2_metricas_bloques`. Pruebas unitarias MCP **20/20** OK ([mcp-tests.txt](mcp-tests.txt)) y sesión stdio real `mcp_client_probe.py` **26/26** comprobaciones OK, 0 fallidas ([mcp-v2.txt](mcp-v2.txt), [mcp-v2.json](mcp-v2.json)).
   - Regresión final Flutter/Dart tras el último cambio: `dart format --output=none --set-exit-if-changed lib test` limpio (`64` archivos), `flutter analyze --no-pub` `No issues found!` ([analysis-final.txt](analysis-final.txt)), y `flutter test --no-pub --reporter expanded` **86/86 `All tests passed!`** ([green-final.txt](green-final.txt)) — incluye la corrección del margen de espera de carga en `f6_queue_os_integration_test.dart` (`40` → `300` ciclos).
   - Compilaciones finales + pruebas nativas C++: Windows debug (`12,2 s`), `storage_crypto_test.exe` PASS, `windows_shell_validation_test.exe` PASS ([windows-final.txt](windows-final.txt)), APK debug (`46,6 s`) ([android-final.txt](android-final.txt)) e inventario SHA-256 en [artefactos.md](artefactos.md).

## Pendientes físicos y humanos explícitos

- Validación física Android 10+ ↔ Windows 11 x64 sobre Wi-Fi LAN real (descubrimiento DNS-SD/NSD, QR cámara real, 10 GiB físicos, suspensión/cambio de red real, Compartir real y 2.ª instancia Windows live).
- Firma de distribución (`T7.3.6`), instalación limpia y actualización física (`T7.3.7`), video nuevo (`T7.3.8`), verificación de CI sobre este commit F7 y aprobación humana para merge/publicación.
