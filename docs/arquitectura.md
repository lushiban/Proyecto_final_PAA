# LocalDrop — Arquitectura activa v2

La arquitectura v2 evoluciona el núcleo del MVP ([mvp_entrega.md](mvp_entrega.md), histórico v2.1 en `docs/history/mvp-2026-12-14/`) preservando `/lite/v1` e incorporando `/localdrop/v2` sin mTLS, sin servidor en Android, sin transferencia de carpetas y sin servicio permanente en segundo plano.

```mermaid
flowchart LR
  subgraph Android["Android 10+ — cliente"]
    direction TB
    AUI["UI Material 3 (Dispositivos / Transferencias / Historial)"] --> ACTRL["Connection / Transfer / History Controllers"]
    ACTRL --> AQUEUE["SelectionInbox + TransferQueue (SQLite)"]
    ACTRL --> ADISC["DiscoveryService (NSD Android, no autorizante)"]
    ACTRL --> ACL["V2Client / LiteClient · TLS pinning"]
    ACTRL --> AWORK["ChunkStore + ChunkTransferEngine + ManagedStorage"]
    AWORK --> ASEC["SecureRecoveryStore -> Share/Keystore Bridge"]
    AUI -. "Share ACTION_SEND*" .-> ACTRL
    ACTRL --> ADB["DatabaseWorker (SQLite v2)"]
  end

  subgraph Windows["Windows 11 x64 — anfitrión HTTPS/WSS"]
    direction TB
    WUI["UI Material 3 adaptativa"] --> WCTRL["Connection / Transfer / History Controllers"]
    WCTRL --> WHOST["LiteHost (/lite/v1) + V2Host (/localdrop/v2 + WSS)"]
    WCTRL --> WDISC["DiscoveryService (DNS-SD Windows)"]
    WCTRL --> WPAIR["windows_pairing (CNG P-256 + DPAPI)"]
    WCTRL --> WWIN["windows_shell_integration (Drop / SendTo / Explorer)"]
    WHOST --> WWORK["ChunkStore + RecoveryService + ManagedStorage"]
    WWORK --> WSEC["SecureRecoveryStore -> DPAPI binding"]
    WCTRL --> WDB["DatabaseWorker (SQLite v2)"]
  end

  ACL <-->|"HTTPS + WSS · pinning certificado · Bearer token"| WHOST
  ADISC -. "Anuncio LAN no confiable (requiere QR/manual)" .- WDISC
```

## Capas y módulos principales

1. **Presentación y ciclo de vida (`Aplicacion/local_drop/lib/`)**:
   - `app.dart`, `app_runtime.dart`: inicializan dependencias concretas, observan `AppLifecycleState.resumed` (`WidgetsBindingObserver` → `ConnectionController.onAppResumed()`), ejecutan reconciliación al arranque (`RecoveryService.reconcileAtStartup`) y cierre determinista (`AppRuntime.close()` → `TransferController.close()` → `ConnectionController.close()` → `DatabaseWorker.closePath()`).
   - `presentation/controllers/`: `ConnectionController` (priorización de adaptadores LAN físicos, supervisión Windows por adaptador, `resetPairing`, `retryConnection`), `TransferController`, `HistoryController`.
   - `presentation/pages/`: `DevicesPage`, `TransfersPage`, `HistoryPage` con `LayoutBuilder` adaptativo (navegación inferior vs `NavigationRail` >= 840 dp) y escala de texto hasta 200 %.

2. **Protocolo y sesiones (`lib/protocol/v2/`, `lib/infrastructure/`)**:
   - `V2Host` + `SessionService` + `EventHub`: un cliente por sesión, token de 256 bits en memoria, `idleSeconds=1800`, `absoluteSeconds=28800`, canal `/localdrop/v2/events` por WebSocket con pinning, heartbeat cada 5 s (timeout 15 s), notificación inmediata de disponibilidad real (`peerConnected`, `Conectado en línea` vs `Vinculado (sin conexión)`) y desvinculación segura (`resetPairing`) que revoca sesiones huérfanas y rota `pairToken` sin detener el servidor.
   - `V2Client` + `EventClient` + `LiteClient`: verificación TLS estricta en `connectionFactory` (cancelación segura sin fugas, esquema, host, puerto, sin proxy ni redirecciones, igualdad exacta DER), `maxConnectionsPerHost = 2` (en v1 y v2), upgrade RFC 6455 con `persistentConnection = false`, capacidades declaradas (`content50`, `events`, `receipts`, `chunks2`, `recovery`, `queue100`), registro diagnóstico estructurado sin secretos (`ConnectionDiagnostics`) y diferenciación entre sesión vinculada (`paired`), conexión activa en línea (`connected`), fallo inicial del canal de eventos e invalidación `401`.

3. **Persistencia, bloques y recuperación**:
   - `DatabaseWorker`: un único `Isolate` propietario por ruta canónica de SQLite; cola serializada ejecutada en `Zone.root` para no quedar atrapada en zonas efímeras de tests; `PRAGMA busy_timeout=0`, `PRAGMA foreign_keys=ON`, `PRAGMA synchronous=FULL`, migración aditiva `user_version` 1 → 2 (`operations`, `chunks`, `queue`, `receipts`, `managed_assets`).
   - `TransferManifest` (`transfer_manifest.dart`): JSON canónico ordenado por clave, `digest` SHA-256 independiente y paginación en páginas de hasta 256 hashes (<= 64 KiB JSON) para soportar hasta 10 GiB (5120 bloques de 2 MiB).
   - `ChunkStore`, `ChunkTransferEngine`, `RecoveryService`, `ManagedStorage`, `StorageBudget`: snapshot privado, validación de cada chunk de 2 MiB, reintentos transitorios acotados (3), pausa y reanudación con credencial sellada por `SecureRecoveryStore` (`SecureRecoveryBridge.kt` en Android, `ProtectRecovery` DPAPI en Windows), reserva `2× + 512 MiB` en receptor y reconciliación tras reinicio sin duplicar archivos ni historial.

4. **Cola e integración del SO**:
   - `IncomingSelection`, `SelectionInbox`, `TransferQueue`: deduplicación por `importId`, tope de 100 elementos, rechazo individual de entradas inválidas/carpetas/enlaces, reordenamiento y confirmación obligatoria tras reinicio.
   - Android (`ShareIntentBridge.kt`): `ACTION_SEND` / `ACTION_SEND_MULTIPLE` en frío y `onNewIntent`, lectura streaming vía `ContentResolver` sin inventar rutas físicas, limpieza de `.tmp` interrumpidos con aviso visible.
   - Windows (`windows_shell_integration.cpp/.h`, `tools/windows/*sendto.ps1`): `WM_DROPFILES`, instancia única por mutex de SID, named pipe con DACL restringida al SID actual + `PIPE_REJECT_REMOTE_CLIENTS`, validación de longitud/caracteres de control/atributos y "Mostrar en el Explorador".
