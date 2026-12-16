# F4 — persistencia de operaciones y credenciales, 15/12/2026

Base F3 `d2a54bf` (CI verde en run `49651592627`, ambos jobs PASS). Rama `codex/localdrop-v2-f4-persistence`. PR borrador apilado sobre F3; no merge ni publicación. La autorización remota F0–F7 sigue vigente.

## Implementación y evidencia

- `DatabaseWorker`: propietario único por ruta en isolate dedicado, cola serializada (`_tail`), cierre de conexión entre operaciones, `PRAGMA busy_timeout=0`, `PRAGMA foreign_keys=ON`, `PRAGMA synchronous=FULL`, y reintento asíncrono acotado (máx. 5 s) ante `SQLITE_BUSY`/`SQLITE_LOCKED`.
- Migración transaccional aditiva a `user_version=2`: tablas `operations`, `chunks`, `queue`, `receipts`, `managed_assets`; preservación de `settings` y filas históricas duplicadas de `transfers`.
- `HistoryStore` (v2) sobre `DatabaseWorker` con reconciliación única en `receipts`.
- `OperationStore`, `ManagedStorage` y `StorageBudget`: áreas separadas (`work-v2/<id>/{source,blocks,assembly}`), registro de temporales `temp/{source,receive}-*` en `LocalFileStore`, sustitución de `cleanIncompleteAtStartup()` en `AppRuntime.open` por `ManagedStorage.reconcile(now)` (activos → `interrupted` con `consent=0`, retención 7 días, limpieza por registros sin tocar publicados ni rutas desconocidas, rechazo de symlinks y tolerancia a archivos faltantes/registros repetidos).
- Presupuesto de espacio integrado en `V2Host` y `V2Client` antes de aceptar (`2×` tamaño pendiente en receptor + margen 512 MiB), mapeando `ENOSPC` y falta de espacio a códigos seguros (`insufficient_storage`, HTTP `507`) sin exponer rutas.
- Credenciales de recuperación de 256 bits por operación aceptada: el anfitrión guarda únicamente el hash SHA-256; el cliente sella la copia mediante `SecureRecoveryStore` (`LocalDrop.Recovery.AESGCM.v2` en Android Keystore con `allowBackup=false`, y `ProtectRecovery` DPAPI con entropía por operación en Windows). Invalidación al completar, cancelar, rechazar o expirar; en estado `interrupted` se conserva hasta reanudación o expiración.
- Interfaz en `TransfersPage`: tarjeta de espacio temporal ocupado, operaciones interrumpidas con aviso de nuevo emparejamiento/confirmación y descarte con diálogo de consentimiento. La capacidad `recovery` sigue sin anunciarse hasta F5.

## Verificación observada

- [db.txt](db.txt): 6/6 pruebas de migración, rollback y serialización concurrente.
- [storage.txt](storage.txt): 7/7 pruebas de retención, rutas seguras, presupuesto y fallo cerrado del almacén de claves.
- [analysis.txt](analysis.txt): `flutter analyze --no-pub` sin incidencias (0 errores, 0 avisos, 0 infos).
- [green.txt](green.txt): **71/71** pruebas completas (`flutter test --no-pub --reporter expanded`), incluyendo `f4_persistence_integration_test.dart` (migración interrumpida, reconciliación al arranque, presupuesto/credenciales/ENOSPC sobre HTTPS/WSS loopback, verificación de firma/huella/caducidad y flujo widget en `TransfersPage` a 360 px y texto 200 %).
- [dpapi-native.txt](dpapi-native.txt): `storage_crypto_test.exe` compilado y ejecutado (`PASS: DPAPI roundtrip, operation binding and tamper rejection`).
- [build-windows.txt](build-windows.txt): `local_drop.exe` debug compilado en 30,8 s.
- [build-android.txt](build-android.txt): `app-debug.apk` compilado en 45,1 s con `SecureRecoveryBridge.kt`.

## Pendientes y continuación

- La ejecución física de `SecureRecoveryBridge.kt` (Android Keystore AES-256-GCM y `StatFs`) en teléfono real permanece abierta para F7; el APK compiló y la lógica Dart del canal se verificó con respuestas simuladas y pruebas de fallo cerrado.
- Siguiente: **F5** — preparación por streaming con instantánea privada hasta 10 GiB, manifiesto canónico paginado, transferencia secuencial por bloques de 2 MiB, revalidación y reanudación completa (`chunks2` y `recovery` habilitados solo al verificar F5).
