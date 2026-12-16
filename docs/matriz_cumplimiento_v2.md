# Matriz final de cumplimiento — LocalDrop v2 (`A1`–`A4` y `F0`–`F7`)

Corte integrado en `main` (`c7e0b9e`, PR #19, CI verde `run 49910865986`). Distingue explícitamente verificación automatizada/local, CI remota, MCP sobre fixtures sintéticos y validación física real frente a escenarios aún pendientes conforme a `AGENTS.md` y [plan-ejecucion-v2.md](plan-ejecucion-v2.md).

## 1. Regresiones del MVP (`A1`–`A4`)

| Código | Alcance MVP | Estado en v2 | Evidencia observada | Pendiente físico / humano |
| --- | --- | --- | --- | --- |
| **A1** | Base compartida, seguridad `/lite/v1`, nombres, destino privado sin sobrescritura, SQLite y UI | **Completo (local + CI + físico parcial)** | `flutter analyze` 0 incidencias; 104/104 pruebas PASS; compatibilidad `/lite/v1` sin inanición del pool (`maxConnectionsPerHost = 2`) | Transferencia física lenta `/lite/v1` (`V21`) |
| **A2** | Emparejamiento QR / PEM manual, CNG/DPAPI en Windows, SAS 6 dígitos y pinning TLS fuera de banda | **Completo (local + CI + físico SAS)** | `PairingCode`, `windows_pairing.cpp`, verificación SAS 6 dígitos física (Windows 11 ↔ Android 16) y rechazo MITM sin fallback en `trusted_pairing_test.dart` / `f7_integral_validation_test.dart` | Escaneo físico QR con cámara real (`V04`) y MITM físico en LAN (`V19`) |
| **A3** (P0) | Android → Windows (0–50 MiB en `/lite/v1` y hasta 10 GiB en `/localdrop/v2`) | **Completo (local + CI + físico Wi-Fi > 50 MiB)** | E2E automatizado + transferencias físicas reales por Wi-Fi (`IMG_20261215_184342.jpg` y video de 70 MB `VID_20261215_144024.mp4`, `70 795 672 B`, reanudado tras 2 cortes de Wi-Fi, `completed` con SHA-256 verificado) | Prueba física de 10 GiB completos |
| **A4** (P1) | Windows → Android (oferta, consentimiento, descarga verificada e historial SQLite) | **Completo (local + CI + físico Wi-Fi)** | Cobertura bidireccional en F1/F2/F5/F7 + transferencia física real por Wi-Fi (`Deber_15.tex`, `completed`, SHA-256 verificado) | Archivo grande > 50 MiB / 10 GiB físico |

## 2. Fases de evolución v2 (`F0`–`F7`)

| Fase | Objetivo principal | Estado técnico local / CI | Evidencia principal | Pendiente físico / titular |
| --- | --- | --- | --- | --- |
| **F0** | Línea base, contratos `spec/evolucion-v2.md` y `docs/api-v2.md` | **Integrada en `main`** | PR #19 (`c7e0b9e`), CI PASS `49910865986` | — |
| **F1** | UI Material 3 adaptativa (360–1280 dp, texto 200 %) y controladores | **Integrada en `main`** | Goldens Windows PASS en CI, `adaptive_layout_test.dart`, validado en uso real Windows + Android 16 | Comprobación interactiva de escala 200 % en teléfono |
| **F2** | Sesiones `/localdrop/v2`, WSS `/events`, idempotencia, recibos, SAS 6 dígitos y equipos confiables | **Integrada en `main` + física parcial** | 104/104 PASS, `connection_liveness_test.dart`, `trusted_pairing_test.dart`; físico real: SAS 6 dígitos, WSS y reconexión confiada en 150–310 ms | Corte/restauración Wi-Fi en sesión activa (`V11`/`V12`) y revocación física *Olvidar* (`V16`) |
| **F3** | Descubrimiento DNS-SD Windows / NSD Android (`ServiceInfoCallback` API 34+) no autorizante | **Integrada en `main` + física verificada** | `NsdBridge.kt` + `windows_discovery.cpp`; físico real en Android 16 (`6ae27ebd`, API 36): 6–55 ms en 5 búsquedas consecutivas y 11–15 ms en reconexiones | Prueba en Android API 29–33 y target 37 si se migra |
| **F4** | Migración SQLite `user_version=3`, `DatabaseWorker`, presupuesto y Keystore/DPAPI | **Integrada en `main` + física Keystore verificada** | `storage_crypto_test.exe` PASS, `SecureRecoveryBridge.kt` sellado/apertura real verificado en Android 16 (`trusted_hosts` + `SecureRecoveryStore.read` copia mutable `bbd2fa4`) | Presupuesto `ENOSPC` físico |
| **F5** | Bloques secuenciales de 2 MiB hasta 10 GiB, manifiesto paginado y recuperación | **Integrada + física 70 MB verificada** | Oráculo SHA-256 Python, `f5_chunks_recovery_test.dart`, `trusted_pairing_test.dart` (105/105 PASS) + prueba física real de video `70 795 672 B` (`VID_20261215_144024.mp4`) con 2 cortes de Wi-Fi, reconexión y reanudación íntegra al 100 % | Prueba física de 10 GiB completos y recuperación W→A física |
| **F6** | Cola máx. 100, Compartir Android (`ContentResolver`) y Windows Drop/SendTo/Explorer | **Integrada en `main`** | `windows_shell_validation_test.exe` PASS, `f6_queue_os_integration_test.dart`, scripts SendTo | Prueba física Compartir galería Android y arrastre / 2.ª instancia Explorador Windows |
| **F7** | Validación integral, benchmarks loopback, docs, MCP/Skill v2 y artefactos Release/Debug | **Parcial (artefactos Release compilados; pendiente cierre físico/titular)** | `f7_integral_validation_test.dart`, `benchmark.md`, MCP `20/20` + `26/26`, CI PR #19 verde (`49910865986`), binarios Release compilados desde `c7e0b9e` (`evidencias/v2/f7/artefactos.md`) | Bloque 2 físico (`V04`, `V11`/`V12`, `V16`, `V20`, `F6`), firma distribución Android (`T7.3.6`), licencia, video v2 (`T7.3.8`) y decisión de GitHub Release |
