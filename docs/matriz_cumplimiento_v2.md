# Matriz final de cumplimiento — LocalDrop v2 (`A1`–`A4` y `F0`–`F7`)

Corte técnico final en rama `codex/localdrop-v2-f7-validation`. Distingue explícitamente verificación automatizada/local, CI remota, MCP sobre fixtures sintéticos y validación física/humana pendiente conforme a `AGENTS.md` y [plan-ejecucion-v2.md](plan-ejecucion-v2.md).

## 1. Regresiones del MVP (`A1`–`A4`)

| Código | Alcance MVP | Estado en v2 | Evidencia observada | Pendiente físico / humano |
| --- | --- | --- | --- | --- |
| **A1** | Base compartida, seguridad `/lite/v1`, nombres, destino privado sin sobrescritura, SQLite y UI | **Completo (local + CI)** | `flutter analyze` 0 incidencias; pruebas F0/F1/F4/F7 (`86/86`) y compatibilidad `/lite/v1` intacta | Inspección física en hardware del candidato final |
| **A2** | Emparejamiento QR / PEM manual, CNG/DPAPI en Windows y pinning TLS fuera de banda | **Completo (local + CI)** | `PairingCode`, `windows_pairing.cpp`, rechazo MITM sin fallback en `test/f7_integral_validation_test.dart` | Escaneo físico con cámara real (`mobile_scanner`) |
| **A3** (P0) | Android → Windows (0–50 MiB en `/lite/v1` y hasta 10 GiB en `/localdrop/v2`) | **Completo (loopback + CI)** | Flujos E2E verificados en `controllers_transfer_test.dart`, `f5_chunks_recovery_test.dart` y `f7_integral_validation_test.dart` | Transferencia física teléfono ↔ PC en LAN Wi-Fi |
| **A4** (P1) | Windows → Android (oferta, consentimiento, descarga verificada e historial SQLite) | **Completo (loopback + CI)** | Cobertura bidireccional en F1/F2/F5/F7 (`windowsToAndroid` + `POST /receipt` / `finalize`) | Observación presencial bidireccional en v2 |

## 2. Fases de evolución v2 (`F0`–`F7`)

| Fase | Objetivo principal | Estado técnico local / CI | Evidencia principal | Pendiente físico / titular |
| --- | --- | --- | --- | --- |
| **F0** | Línea base, contratos `spec/evolucion-v2.md` y `docs/api-v2.md` | **Cerrada** | PR #11 (`f4131ad`), CI PASS, 32/32 iniciales | Merge humano |
| **F1** | UI Material 3 adaptativa (360–1280 dp, texto 200 %) y controladores | **Cerrada** | PR #12 (`c49378b`), goldens Windows y `adaptive_layout_test.dart` | Comprobación interactiva en dispositivo |
| **F2** | Sesiones `/localdrop/v2`, WSS `/events`, idempotencia y recibos | **Cerrada** | PR #13 (`811fb08`), CI PASS, 53/53 en corte | Pruebas LAN físicas / suspensión |
| **F3** | Descubrimiento DNS-SD Windows / NSD Android no autorizante | **Cerrada** | PR #14 (`d2a54bf`), CI PASS (`49651592627`), 59/59 + contención SQLite | Descubrimiento Wi-Fi real Android ↔ Windows y target 37 |
| **F4** | Migración SQLite `user_version=2`, `DatabaseWorker`, presupuesto y Keystore/DPAPI | **Cerrada** | PR #15 (`6fb24aa`), CI PASS (`49655247907`), `storage_crypto_test.exe` PASS, 71/71 | Keystore real en teléfono físico |
| **F5** | Bloques secuenciales de 2 MiB hasta 10 GiB, manifiesto paginado y recuperación | **Cerrada** | PR #16 (`0a7cf26`), CI PASS (`49657820638`), oráculo SHA-256 Python, 79/79 | 10 GiB reales y corte/reinicio de dos equipos físicos |
| **F6** | Cola máx. 100, Compartir Android (`ContentResolver`) y Windows Drop/SendTo/Explorer | **Cerrada** | PR #17 (`24c3b45`), CI PASS (`49660955252`), `windows_shell_validation_test.exe` PASS, scripts SendTo, 83/83 | Compartir galería real y 2.ª instancia desktop |
| **F7** | Validación integral, benchmarks loopback, docs, MCP/Skill v2 y artefactos debug | **Parcial (pendiente físico y titular)** | `test/f7_integral_validation_test.dart`, `tool/f7_benchmark_test.dart`, 20/20 + 26/26 MCP stdio (`mcp-v2.json`), 86/86 suite completa | Hardware físico Wi-Fi LAN, instalación limpia/actualización física, clave de firma (`T7.3.6`), video (`T7.3.8`), CI final de F7 y aprobación humana |
