# F5 — archivos grandes, bloques de 2 MiB y recuperación, 15/12/2026

Base F4 `6fb24aa`. Rama `codex/localdrop-v2-f5-chunks`. PR borrador apilado sobre F4; no merge ni publicación.

## Implementación y evidencia

- `TransferManifest`: manifiesto v2 inmutable hasta 10 GiB (`10 737 418 240` bytes), bloques de 2 MiB (`2 097 152` bytes por defecto), cálculo incremental del digest SHA-256 sobre JSON canónico (claves ASCII ordenadas, UTF-8 sin escapar no ASCII, vector vacío oráculo).
- `ChunkStore`: preparación streaming con `RandomAccessFile` (contrapresión directa, buffer acotado $\le 16$ MiB), cálculo simultáneo de SHA-256 global y por bloque, rechazo estricto por bytes reales sobre 10 GiB, `rebindOperationId`, escritura temporal individual (`.tmp` $\to$ `.chunk`) tras cierre + verificación + commit SQLite antes de `204`, idempotencia ante duplicado exacto, rechazo `422` ante duplicado distinto, revalidación tras reinicio, ensamblado streaming y publicación por rename en `received/item-<id>/`.
- `RecoveryService`: reconciliación al arranque para caídas entre `rename` y registro SQLite (`T5.4.6`), y autorización de `POST /transfers/{id}/resume` validando sesión nueva, credencial (SHA-256 en tiempo constante), huella TLS, manifiesto y revalidación de bloques/instantánea.
- `ChunkTransferEngine`: transferencia secuencial de un bloque a la vez, timeout de 30 s por bloque, hasta 3 reintentos transitorios antes de pausar automáticamente (`paused`), y reanudación omitiendo bloques confirmados válidos.
- Rutas v2 en `V2Host` y `V2Client`: `POST /transfers` (manifiesto), `PUT/GET /transfers/{id}/manifest` paginado (256 hashes), `PUT/GET /transfers/{id}/chunks/{index}`, `GET /transfers/{id}/chunks` paginado, `POST /transfers/{id}/pause`, `POST /transfers/{id}/resume`, `POST /transfers/{id}/finalize`. Capacidades `chunks2` y `recovery` anunciadas junto con `content50`, `events` y `receipts`.
- Integración en `AppRuntime`, `TransferController` y `TransfersPage` (selección hasta 10 GiB en v2, 0–50 MiB en modo compatible, progreso de preparación, pausa y reanudación explícita).

## Verificación observada

- [manifest-oracle.txt](manifest-oracle.txt): oráculo independiente en Python 3.14 coincide exactamente con `TransferManifest.digest` (`19541b4aceb3fab6de5b9cd3d601ce97c39075f5ade75f3671707129fe796c2c`).
- [analysis.txt](analysis.txt): `flutter analyze --no-pub` sin incidencias (0 errores, 0 avisos, 0 infos).
- [green.txt](green.txt): **79/79** pruebas completas, incluyendo `f5_chunks_recovery_test.dart`: escala 10 GiB (5120 hashes), rechazo de exceso de tamaño real, transferencias reales loopback bidireccionales de `0` B, bordes de bloque (`262144+1`) y `52 MiB` (>50 MiB), duplicados/corrupción (`422`/`400`), 3 reintentos transitorios + pausa, recuperación en ambos sentidos (`androidToWindows` y `windowsToAndroid`) tras caducidad absoluta de 8 h (`T2.1.6`) y reinicio del anfitrión omitiendo bloques válidos, rechazo por cambio de certificado (`T5.3.6`) y reconciliación de caída entre rename y SQLite (`@V2-F5-03`).
- [build-windows.txt](build-windows.txt): `local_drop.exe` debug compilado en 18,8 s.
- [build-android.txt](build-android.txt): `app-debug.apk` debug compilado en 41,6 s.

## Pendientes y continuación

- La transferencia física de **10 GiB completos** en ambos sentidos y la recuperación tras reiniciar dos equipos físicos Android $\leftrightarrow$ Windows quedan abiertas para la validación física de F7.
- Siguiente: **F6** — bandeja común `IncomingSelection`, cola persistente de hasta 100 elementos con consentimiento individual, Android `ACTION_SEND` / `ACTION_SEND_MULTIPLE` por `ContentResolver` y Windows arrastre / **Enviar a** / instancia única.
