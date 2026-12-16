# Informe técnico — Corrección integral del sistema de conexión de LocalDrop

- **Fecha:** 2026-12-16
- **Rama de trabajo:** `codex/localdrop-v2-connection-fixes` (apilada sobre `codex/localdrop-v2-connection-liveness` @ `7de8ab6`)
- **Alcance ejecutado:** Alternativas autorizadas **A + D** (conservando Flutter/Dart, Windows anfitrión HTTPS, Android cliente, *pinning* DER exacto, upgrade manual RFC 6455, QR, SQLite, bloques 2 MiB, recuperación Keystore/DPAPI y compatibilidad `/lite/v1`), manteniendo la Alternativa B (UDP IPv4) como contingencia.

---

## 1. Resumen ejecutivo

Se completó la fase de depuración, implementación por cortes `RED → GREEN → refactor` y verificación local/compilación para resolver los defectos confirmados en el subsistema de conexión de LocalDrop, además de **tres defectos nuevos descubiertos durante la propia ejecución y pruebas** que ni Codex ni la auditoría previa habían detectado (en especial el **envenenamiento del pool HTTP de Dart tras un upgrade WSS rechazado sin `req.persistentConnection = false`**).

En verificación local y compilación:
- `dart format --output=none --set-exit-if-changed lib test`: **0 cambios** (`exit 0`).
- `flutter analyze --no-pub`: **0 incidencias** (`exit 0`).
- `flutter test --no-pub`: **98/98 pruebas aprobadas en 3 ejecuciones consecutivas** (0 fallos, 0 flakiness, +8 pruebas nuevas de regresión y 2/2 goldens visuales Windows intactos).
- Compilación C++ Windows (`MSBuild /t:ClCompile` sobre `windows_pairing.cpp`, `windows_discovery.cpp` y `flutter_window.cpp`): **0 errores** (`exit 0`) + pruebas nativas `storage_crypto_test.exe` y `windows_shell_validation_test.exe` en **PASS**.
- **Pendiente físico obligatorio:** Durante esta sesión `adb devices` no detectó ningún teléfono Android conectado y Windows mantenía en ejecución `PID 4188` (`Debug\local_drop.exe` anterior), por lo que **la validación física `V01`–`V22`, el enlace final de `local_drop.exe` y la instalación en el dispositivo Android requieren interacción y autorización del usuario** antes de declarar funcional el producto de extremo a extremo.

---

## 2. Estado inicial del repositorio

Verificado en Fase 0 al inicio de la intervención:
- **Rama base:** `codex/localdrop-v2-connection-liveness` en `HEAD = 7de8ab65852e8ce4d0c483d6ffa82a1e59f059d6` (sobre `3d6f296`).
- **Archivos preexistentes preservados:** `contexto_tecnico_conexion.md`, `auditoria_independiente_conexion_localdrop_neon.md`, `plan_correccion_conexion_para_codex.md`, `evidencias/v2/f3/pr-body.md`, `historial-claude-final.txt`, `.claude/` (intactos).
- **Entorno real observado:**
  - Flutter `3.47.1` (`stable`), Dart `3.13.1`.
  - Windows 11 x64 (`LAPTOP-CGRNL3MN`), interfaz `Wi-Fi` `192.168.100.34`, perfil `Public` (`NETLIFE-uioejtapiaj1`), con 3 direcciones IPv6 activas en la misma interfaz.
  - Ejecutable Windows en marcha: `PID 4188` (`build\windows\x64\runner\Debug\local_drop.exe`, iniciado `16/12/2026 01:39:23`), coexistiendo con `Release\local_drop.exe` obsoleto del `2026-12-08`.
  - `adb devices -l`: sin dispositivos conectados; `adb forward --list` vacío; `adb reverse --list` sin dispositivo (ninguna redirección activa).

---

## 3. Evaluación del trabajo de Codex

- **Aciertos conservados:**
  - Diseño de seguridad TLS con *pinning* DER exacto en `LiteClient.connectionFactory` antes de enviar `Authorization`.
  - Upgrade manual RFC 6455 con `followRedirects = false` y código privado `4008` (justificados en el código fuente del SDK Dart `3.13.1`).
  - Separación de controladores (`ConnectionController`, `TransferController`, `HistoryController`), persistencia aislada (`DatabaseWorker`) y credenciales selladas (DPAPI / Android Keystore AES-GCM).
  - Corrección `7de8ab6` de publicar `<ComputerNameDnsHostname>.local` en Windows `DnsServiceRegister`, lo que hizo reaparecer el registro `A 192.168.100.34`.
- **Deficiencias corregidas:**
  - Uso de `NsdManager.resolveService()` obsoleto en API 34+ y descarte silencioso sin limpiar `queued` ante respuestas dual-stack `AAAA`-primero.
  - Silenciamiento de errores de arranque en `EventClient.start()` y mensajes genéricos en `AppFailure.from`.
  - Sesiones huérfanas irrecuperables desde UI tras cerrar Android.
  - Supervisión global COM de perfiles de red en `windows_pairing.cpp`.
  - Regresión de inanición del pool HTTP en modo compatible `/lite/v1` introducida en `3d6f296`.

---

## 4. Evaluación crítica de la auditoría de Gemini

- **Hallazgos confirmados y validados por reproducción:** `E1` (dual-stack NSD + `queued` envenenado), `E2` (errores iniciales silenciados en `EventClient.start()`), `E3` (`AppFailure.from` ocultaba `ProtocolError`/`TlsException`), `E4` (sesiones huérfanas sin botón desvincular), `E5` (`ConnectedProfiles` global), `E6` (inanición del pool v1 — reproducida en RED en <1 s), `E7` (`selectDiscovered` tras `sessionExpired` — reproducida en RED), `E8` (rebote de `NetworkCallback`), `E9` (interfaz IPv4 oculta sin priorizar), `E10` (ausencia de `AppLifecycleState`), `E11` (carrera en `f7_integral_validation_test.dart`), `E12` (desalineación TXT/docs/`hostFingerprint`).
- **Matices y mejoras sobre las propuestas de Gemini:**
  1. En `E2`, propagar ciegamente una excepción desde `V2Client.checkSession()` ante un fallo transitorio de `/events` habría provocado que `ConnectionController._connect` cerrara el cliente y **destruyera el `sessionToken` válido** recién creado en Windows (agravando `H9`/`H10`). Se implementó una solución superior: propagar `401` inmediatamente si la sesión se invalida, pero ante fallos transitorios de `/events` **conservar la sesión válida**, exponer el `AppFailure` exacto en `V2Client.lastConnectionFailure` / `status` de UI, y ofrecer `Reintentar conexión ahora` (`EventClient.poke()`).
  2. En `E4`, en lugar de reemplazar la instancia de `SessionService` (lo que habría roto el closure `() => sessions.current != null` retenido por `EventHub`), se implementó `SessionService.rotatePairing()` sobre la **misma instancia**, coordinado con `V2Host.resetForNewPairing()` y `LiteHost.resetPairing()`.
  3. En `E6`, en lugar de desactivar el sondeo `/lite/v1/session` durante transferencias (lo que ocultaría caídas reales de red), se elevó `LiteClient._http.maxConnectionsPerHost = 2` para que el sondeo opere en paralelo y siga detectando desconexiones reales.
  4. En `E1`, se evitó declarar el campo `NsdManager.ServiceInfoCallback` directamente en `NsdBridge` para impedir fallos de verificación de clase en Android 10–13 (`API 29–33`), encapsulándolo en `@RequiresApi(34)` y usando `Any?` en la propiedad de clase.

---

## 5. Hallazgos confirmados

Todos los hallazgos `E1`–`E12` fueron confirmados mediante inspección de código, ejecución de pruebas RED y/o captura directa en Windows. Destacan como reproducidos en ejecución real de prueba RED antes del arreglo:
- `E3` (`AppFailure.from` devolvía `operation_failed` para `ProtocolError`/`TlsException`/`WebSocketException`).
- `E6` (`Compatibility mode (/lite/v1) probe does not false-offline during a slow transfer` falló con `Expected: false, Actual: <true>` con `maxConnectionsPerHost = 1`).
- `E7` (`selectDiscovered clears stale trust and expired client when sessionExpired is true` falló con `Expected: null, Actual: <Instance of 'V2Client'>`).
- `E11` (`f7_integral_validation_test.dart` falló `2/3` bajo carga paralela de la suite completa antes de fijar `ConnectionController.close()` y el manejador temprano de `sendFuture`).

---

## 6. Hallazgos descartados

- **Bloqueo del pool HTTP por WSS desacoplado en v2 (`H12` para v2):** Descartado mediante inspección de `dart-sdk/lib/_http/http_impl.dart:748-752, 3131-3132` (`detachSocket()` libera `_active` y detiene `_idleTimer`).
- **Incompatibilidad de BoringSSL con el certificado CNG ECDSA P-256 `CA=FALSE` (`H7`):** Descartado por prueba en vivo con Dart `3.13.1` contra `192.168.100.34:45455` (TLS 1.3 `Aes256` exitoso con verificación DER exacta).
- **Falta de `MulticastLock` para `NsdManager`:** Descartado por documentación AOSP/Android (`mdnsd`/`NsdService` opera en espacio de sistema sin requerir `MulticastLock` en la app).

---

## 7. Nuevos problemas identificados durante la implementación

1. **N1 (Crítico) — Envenenamiento del pool `_idle` de `HttpClient` tras upgrade WSS rechazado (`v2_client.dart:155`):**
   - **Cómo se descubrió:** Al ejecutar el nuevo test `EventClient exposes initial failure, prevents concurrent starts and recovers immediately on poke()`, el primer intento recibió `503`, y el segundo intento (5 ms después vía `poke()`) falló inesperadamente con `HttpException` (`code: http_failed`) revelado al instante por `ConnectionDiagnostics`.
   - **Causa:** `V2Client._connectEvents()` fijaba `Connection: Upgrade` sin asignar `req.persistentConnection = false`. El servidor cerraba el socket tras una respuesta no-101, pero Dart `HttpClient` devolvía el socket cerrado al pool `_idle`, rompiendo la siguiente petición HTTPS/WSS.
   - **Solución:** Asignar `req.persistentConnection = false;` antes de establecer `Connection: Upgrade` en `V2Client._connectEvents()`.
2. **N2 (Alto) — Carrera de doble arranque concurrente en `EventClient.start()` (`event_client.dart:38`):**
   - **Causa:** Si `poke()` (al reanudar app o pulsar reintentar) coincidía con un `start()` ya en curso, ambas invocaciones podían llamar `connect()` simultáneamente, abriendo dos WebSockets y dejando el primero huérfano.
   - **Solución:** Guarda single-flight `_starting` + cancelación limpia de `_retry` dentro de `start()`.
3. **N3 (Medio) — Fuga potencial de socket en cancelación de `LiteClient.connectionFactory` (`lite_client.dart:70-87`):**
   - **Causa:** Si `HttpClient.connectionTimeout` invocaba `task.cancel()` justo cuando `task.socket` ya se había resuelto en el microtask queue, el `.then(...)` no comprobaba cancelación antes de devolver el socket.
   - **Solución:** Bandera `var cancelled = false;` en el cierre de cancelación, destruyendo el socket si completa tarde.

---

## 8. Causa raíz del fallo observado

El fallo percibido al usar solo las aplicaciones se explica por un conjunto acoplado de defectos ya corregidos en código, **con confirmación final pendiente sobre el teléfono físico del usuario**:
1. En **Ruta A (descubrimiento):** emisión dual-stack de Windows (`A` + 3 `AAAA`) frente a `NsdBridge.kt` con `resolveService()` obsoleto, envenenamiento permanente de `queued` al descartar IPv6 y rebote de `NetworkCallback` a los 500 ms.
2. En **Ruta B (emparejamiento/WSS):** silenciamiento en `EventClient.start()`, envenenamiento del pool `_idle` tras rechazo de `/events` (`N1`), errores ocultados por `AppFailure.from`, sesiones huérfanas sin desvinculación al cerrar Android (`E4`), y posible invalidación espuria por `ConnectedProfiles()` global (`E5`) o binarios desincronizados (`H16`: `Release` del `2026-12-08` vs `Debug` del `2026-12-16`).

---

## 9. Pasos de reproducción

### Reproducidos localmente (RED → GREEN)
- **E3 (`AppFailure`):** pasar `ProtocolError(401/409/426/503/507)`, `TlsException`, `WebSocketException` a `AppFailure.from` → devolvían `operation_failed`.
- **N1 (`persistentConnection` en upgrade WSS):** rechazar el primer `GET /events` con `503` y reintentar inmediatamente → el segundo intento fallaba con `HttpException` (`http_failed`).
- **E6 (inanición v1):** iniciar descarga lenta `/lite/v1/transfers/slow/content` (> `v1ProbeTimeout`) con `maxConnectionsPerHost = 1` → `androidCtrl.connected` pasaba falsamente a `false`.
- **E7 (`selectDiscovered` post-`sessionExpired`):** marcar `v2.sessionExpired = true` y llamar `selectDiscovered(otherHost)` → `client` y `trustedCertificate` no se limpiaban.

### Pendientes de reproducción física (requieren teléfono Android conectado)
- **Ruta A (descubrimiento físico):** iniciar anfitrión en Windows (`Debug\local_drop.exe` recompilado) y comprobar `adb shell getprop ro.build.version.sdk`, `adb shell dumpsys servicediscovery` y `adb logcat -s LocalDropNsd flutter`.
- **Ruta B (QR físico):** escanear QR nuevo desde Android sin depender de mDNS y verificar `V04`–`V10`.

---

## 10. Evidencias observadas

- `dart format --output=none --set-exit-if-changed lib test` → `Formatted 66 files (0 changed) in 0.25 seconds.` (`exit 0`).
- `flutter analyze --no-pub` → `No issues found! (ran in 4.1s)` (`exit 0`).
- `flutter test --no-pub`:
  - Corrida 1: **`+98: All tests passed!`** (`exit 0`, 25 s).
  - Corrida 2: **`+98: All tests passed!`** (`exit 0`, 30 s).
  - Corrida 3 (post-limpieza de lints): **`+98: All tests passed!`** (`exit 0`, 23 s).
- `MSBuild.exe local_drop.vcxproj /t:ClCompile` sobre `windows_pairing.cpp`, `windows_discovery.cpp` y `flutter_window.cpp`: **`EXIT=0`** en las tres unidades.
- Pruebas nativas C++ Windows:
  - `storage_crypto_test.exe` → `PASS: DPAPI roundtrip, operation binding and tamper rejection` (`EXIT=0`).
  - `windows_shell_validation_test.exe` → `PASS: Windows shell pipe message serialization, bounds and control validation` (`EXIT=0`).
- Compilación Android APK (`flutter build apk --debug --no-pub`): **`√ Built build\app\outputs\flutter-apk\app-debug.apk`** en 65,6 s (`APK_EXIT=0`, verificando compilación limpia de `NsdBridge.kt` contra SDK 36).

---

## 11. Cambios realizados y 12. Justificación técnica

| Corte | Cambio implementado | Justificación técnica |
|---|---|---|
| **Corte 1 (`9e6076c`)** | `ConnectionDiagnostics` (anillo acotado 100 eventos, redacción estricta de secretos/rutas), mapeo completo de `ProtocolError`/`TlsException`/`WebSocketException`/`HttpException` en `AppFailure.from`, `EventClient` single-flight + `lastError`/`everConnected`/`poke()`, `V2Client` con `req.persistentConnection = false` y fallo explícito ante `401` inicial. | Elimina opacidad de fallos (`E2`/`E3`), evita envenenamiento de sockets cerrados en el pool HTTP (`N1`) y elimina carreras de doble WebSocket (`N2`) sin destruir sesiones válidas ante cortes transitorios. |
| **Corte 2 (`1fdd6d0`)** | `NsdBridge.kt` con `registerServiceInfoCallback` en API 34+ (encapsulado `@RequiresApi(34)`, espera IPv4 aunque llegue `AAAA` primero), limpieza obligatoria de `queued` al descartar servicios inválidos, supresión del `onAvailable` inicial en `NetworkCallback`, logs no sensibles `LocalDropNsd`, `_emptyTimer` 12 s cancelado en `found`, y arreglo de `ConnectionController.selectDiscovered()`. | Ataca la causa real de descubrimiento en redes dual-stack (`E1`/`E8`), evita bloqueos al pulsar *Buscar de nuevo* y limpia confianza residual tras `sessionExpired` (`E7`). |
| **Corte 3 (`eca9ce0`)** | `SessionService.rotatePairing()` sobre la misma instancia, `V2Host.resetForNewPairing()`, `LiteHost.resetPairing({interrupt})`, `hostFingerprint` pasado antes de `server.listen`, botón *Desvincular y generar nuevo QR* en Windows (con confirmación si hay transferencia activa), botón *Reintentar conexión ahora* en Android y guarda `cancelled` en `LiteClient.connectionFactory`. | Elimina bloqueos por sesiones huérfanas (`E4`) preservando el token de un solo uso, el certificado TLS (clave para `resume`) y los archivos persistidos, además de cerrar la fuga de cancelación TLS (`N3`). |
| **Corte 4 (`c5f3f87`)** | `WidgetsBindingObserver` en `app.dart` → `ConnectionController.onAppResumed()`, `prioritizeInterfaces()` (RFC 1918 + adaptadores físicos sobre virtuales/VPN), IPv4/interfaz visible en tarjeta principal Windows, `ConnectedProfiles(target_ipv4)` por adaptador en `windows_pairing.cpp` y `unique_ptr<MethodChannel>` en `FlutterWindow`. | Acelera recuperación tras segundo plano (`E10`), impide falsos `503 network_changed` por interfaces ajenas (`E5`) y evita enlazar por defecto un adaptador virtual oculto (`E9`). |
| **Corte 5 (`394f10f`)** | `LiteClient.maxConnectionsPerHost = 2`, `ConnectionController.close()` asíncrono esperado en `AppRuntime.close()`, aserción tipada temprana en `f7_integral_validation_test.dart`, lista blanca TXT mDNS en `windows_discovery.cpp` + `discovery_service.dart`, y sincronización documental (`api-v2.md`, `descubrimiento-v2.md`, `arquitectura.md`, `evolucion-v2.md`). | Corrige la regresión v1 sin sacrificar detección real de desconexiones (`E6`), elimina el no determinismo de F7 (`E11`) y alinea código con contratos (`E12`). |

---

## 13. Archivos modificados

- **Dart (producción):** `lib/domain/app_failure.dart`, `lib/infrastructure/connection_diagnostics.dart` (nuevo), `lib/infrastructure/event_client.dart`, `lib/infrastructure/event_hub.dart`, `lib/infrastructure/v2_client.dart`, `lib/infrastructure/v2_host.dart`, `lib/infrastructure/lite_client.dart`, `lib/infrastructure/lite_host.dart`, `lib/infrastructure/session_service.dart`, `lib/infrastructure/discovery_service.dart`, `lib/infrastructure/windows_pairing.dart`, `lib/presentation/controllers/connection_controller.dart`, `lib/presentation/pages/devices_page.dart`, `lib/app.dart`, `lib/app_runtime.dart`.
- **Android nativo:** `android/app/src/main/kotlin/com/example/local_drop/NsdBridge.kt`.
- **Windows nativo:** `windows/runner/windows_pairing.h`, `windows/runner/windows_pairing.cpp`, `windows/runner/windows_discovery.cpp`, `windows/runner/flutter_window.h`, `windows/runner/flutter_window.cpp`.
- **Pruebas:** `test/app_failure_test.dart`, `test/connection_liveness_test.dart`, `test/discovery_service_test.dart`, `test/f7_integral_validation_test.dart`.
- **Documentación:** `docs/api-v2.md`, `docs/descubrimiento-v2.md`, `docs/arquitectura.md`, `spec/evolucion-v2.md`, `docs/bitacora_ia.md`, `docs/informe_correccion_conexion_claude.md`, `docs/contexto_revision_post_claude.md`.

---

## 14. Diagramas relevantes

```mermaid
flowchart LR
  subgraph Android["Android (Cliente)"]
    LIFE["WidgetsBindingObserver\n(AppLifecycleState.resumed)"] --> ACC["ConnectionController\n(onAppResumed / retryConnection /\nselectDiscovered limpio)"]
    NSD["NsdBridge.kt\nAPI 34+: ServiceInfoCallback (espera IPv4)\nAPI 29-33: resolveService + queued.remove\nNetworkCallback sin rebote inicial"] --> DS["DiscoveryService\n(_emptyTimer 12s)"]
    DS --> ACC
    ACC --> VC["V2Client / LiteClient\n(pool=2, cancel-safe TLS,\npersistentConnection=false en upgrade)"]
    VC --> EC["EventClient\n(single-flight start, lastError, poke)"]
    EC --> DIAG["ConnectionDiagnostics\n(sin secretos)"]
  end

  subgraph Windows["Windows (Anfitrión)"]
    WUI["DevicesPage\n(IP/Interfaz visible +\nDesvincular y generar nuevo QR)"] --> WCC["ConnectionController\n(prioritizeInterfaces +\nresetPairing)"]
    WCC --> WP["windows_pairing.cpp\n(ConnectedProfiles por adaptador +\nunique_ptr MethodChannel)"]
    WCC --> LH["LiteHost + V2Host\n(resetForNewPairing +\nSessionService.rotatePairing)"]
    WCC --> WD["windows_discovery.cpp\n(lista blanca caps)"]
  end

  VC <-->|"HTTPS + WSS (pin DER + Bearer)"| LH
  NSD -. "mDNS UDP 5353 (sin confianza)" .- WD
```

---

## 15. Pruebas de regresión añadidas y 16. Resultados antes y después

| Escenario de regresión | Antes (`7de8ab6`) | Después (`codex/localdrop-v2-connection-fixes`) |
|---|---|---|
| Mapeo seguro `ProtocolError`/`TlsException`/`WebSocketException` (`app_failure_test.dart`) | Fallaban al genérico `operation_failed` | **PASS** (11 códigos diferenciados, 0 fugas de secretos) |
| Sanitización y redacción de `ConnectionDiagnostics` (`app_failure_test.dart`) | No existía | **PASS** (redacta 64-hex, PEM, QR y rutas) |
| Fallo inicial WSS + no envenenamiento de pool + `poke()` (`connection_liveness_test.dart`) | Silencioso + fallo `http_failed` en reintento (`N1`) | **PASS** |
| `selectDiscovered()` tras `sessionExpired` (`discovery_service_test.dart`) | **RED** (mantenía `client` y certificado previo) | **PASS** |
| `resetPairing()` en Windows revoca `sessionToken` (`401`) y `pairToken` viejo (`401`) sin `stopHost` (`connection_liveness_test.dart`) | No existía | **PASS** |
| Priorización de interfaces físicas LAN (`connection_liveness_test.dart`) | `firstOrNull` arbitrario | **PASS** |
| `onAppResumed()` reconecta sin esperar backoff 30 s (`connection_liveness_test.dart`) | No existía | **PASS** |
| Transferencia v1 lenta > `v1ProbeTimeout` + detección real de corte (`connection_liveness_test.dart`) | **RED** (falso offline por `maxConnectionsPerHost = 1`) | **PASS** |
| Suite completa `flutter test --no-pub` | `+88 -2` (fallo `f7_integral_validation_test.dart`) | **`+98 -0` en 3 corridas consecutivas** |

---

## 17. Commits realizados en `codex/localdrop-v2-connection-fixes`

1. `9e6076c` — `fix(connection): surface actionable errors, safe diagnostics and WSS pool safety`
2. `1fdd6d0` — `fix(discovery): handle dual-stack NSD, queued cleanup, network bounce and expired selection`
3. `eca9ce0` — `feat(connection): add safe Windows unlink/resetPairing, cancel-safe TLS factory and manual retry`
4. `c5f3f87` — `fix(lifecycle): add AppLifecycleState resume, per-adapter Windows watch and LAN interface priority`
5. `394f10f` — `fix(connection): eliminate v1 probe pool starvation, F7 teardown races and align mDNS/docs`
6. *(Siguiente commit)* — limpieza de 3 advertencias de `flutter analyze`, actualización de `docs/arquitectura.md`, `docs/bitacora_ia.md` e informes técnicos.

---

## 18. Matriz de validación física (`V01`–`V22`)

> **Estado honesto:** Sin dispositivo Android conectado durante la sesión (`adb devices` vacío) y con `PID 4188` ejecutando el binario Windows previo (sin autorización para cerrarlo), los escenarios físicos `V01`–`V22` permanecen **Pendientes de validación en hardware real** con los nuevos binarios.

| ID | Escenario | Estado actual | Motivo / acción requerida |
|---|---|---|---|
| **V01** | Inicio del anfitrión Windows | **Pendiente hardware nuevo binario** | Cerrar `PID 4188` con autorización y enlazar `Debug\local_drop.exe`. |
| **V02–V03** | Descubrimiento y búsqueda repetida en Android | **Pendiente hardware** | Instalar nuevo `app-debug.apk` en teléfono y medir en Wi-Fi real. |
| **V04–V07** | QR cámara, TLS, Sesión y WebSocket reales | **Pendiente hardware** | Escanear QR físico desde Android y capturar latencias. |
| **V08–V10** | Transferencias A→W y W→A + SHA-256 | **Pendiente hardware** | Enviar/recibir archivo real entre ambos dispositivos. |
| **V11–V14** | Pérdida/restauración Wi-Fi, segundo plano y retorno | **Pendiente hardware** | Probar corte Wi-Fi 25 s y retorno desde pantalla bloqueada. |
| **V15–V18** | Cierre Android, botón Desvincular, nuevo QR, reinicio Windows | **Pendiente hardware** | Verificar botón *Desvincular y generar nuevo QR* en vivo. |
| **V19–V21** | Certificado incorrecto, recuperación interrumpida, v1 lenta | **Pendiente hardware** | Validar negativos y transferencia v1 >5 s en LAN. |
| **V22** | Funcionamiento 100 % autónomo sin USB ni ADB | **Pendiente hardware** | Prueba definitiva desconectando USB y ejecutando `adb kill-server`. |

---

## 19. Riesgos restantes y 20. Limitaciones

1. **Android 10–13 (`API 29–33`) en redes IPv6+IPv4:** `NsdBridge.kt` ya evita bloqueos y limpia `queued`, pero `NsdServiceInfo.getHost()` en API <34 sigue devolviendo una única `InetAddress` elegida por `mdnsd`. Si el teléfono físico corre Android 10–13 y `mdnsd` devuelve IPv6 consistentemente, habrá que activar la contingencia **Alternativa B** (descubrimiento UDP IPv4 complementario) previa autorización explícita sobre `AGENTS.md`.
2. **Router con AP Isolation o filtrado multicast UDP 5353:** Si `NETLIFE-uioejtapiaj1` filtra multicast, el descubrimiento fallará por red (no por código), aunque QR y manual seguirán funcionando salvo que exista aislamiento de clientes.
3. **Firewall Windows en perfil `Public` vs `Private`:** El binario `Debug` actual solo tiene regla `Allow` en `Public`; al cambiar de perfil o usar `Release`, Windows Firewall requerirá autorización explícita mínima para el ejecutable.
4. **Cobertura de pruebas nativas Kotlin:** No se añadieron dependencias externas de Gradle (Robolectric/Mockito) para respetar `AGENTS.md`; `NsdBridge.kt` está verificado por compilación real contra SDK 36 y requiere validación física en el teléfono.
5. **Enlace final de `Debug\local_drop.exe`:** Bloqueado actualmente por `PID 4188` en ejecución propiedad del usuario (requiere autorización para cerrarlo antes de ejecutar `flutter build windows --debug --no-pub`).

---

## 21. Estado final del producto (actualizado 16/12/2026 tras validación física)

### Extensión autorizada: verificación interactiva de 6 dígitos (SAS) y dispositivos confiables
- **`4e1658b`**: verificación por código visual de 6 dígitos (SAS vinculado criptográficamente al certificado X.509 DER exacto + nonces) al tocar un equipo descubierto, persistencia de equipos confiables en SQLite `user_version=3` (`trusted_devices` con hash SHA-256 en Windows; `trusted_hosts` + token sellado con Keystore/DPAPI en cliente), reconexión directa en 1 toque sin repetir código ni QR, respaldo QR/manual intacto y revocación explícita (*Olvidar*) en ambas plataformas.
- **`28addb8`**: timeout explícito de handshake TLS en `SecureSocket.startConnect` (corrigiendo bloqueo indefinido cuando TCP conecta pero TLS no responde), botón **Cancelar conexión** con aborto inmediato (`cancelConnection()`), restablecimiento de `status` ante cualquier error, acotado de espera inicial de `EventClient.start()` a 6 s y diagnóstico sanitizado en `logcat` (`[LocalDropDiag]` / `[LocalDropError]`).
- **`bbd2fa4`**: corrección de `UnsupportedError` al limpiar en memoria el `Uint8List` inmutable devuelto por `MethodChannel('localdrop/storage')` en Android (`SecureRecoveryStore.read` ahora devuelve copia mutable segura y limpia el buffer original cuando es mutable), verificada con regresión `asUnmodifiableView()`.

### Evidencia física real observada (Windows 11 x64 `192.168.100.34:45455` ↔ Xiaomi Android 16 `6ae27ebd`, API 36, `192.168.100.6`)
- **Compilación y pruebas automatizadas:** `dart format` limpio, `flutter analyze --no-pub` 0 incidencias, **104/104 pruebas aprobadas** (incluidas las 6 nuevas de `trusted_pairing_test.dart` y los 2 goldens visuales Windows), compilaciones `windows --debug` y `apk --debug` exitosas.
- **Descubrimiento LAN físico (`V01`–`V03`):** `LocalDropNsd` (`sdk=36`, `ServiceInfoListener`) resolvió IPv4 puerto `45455` en **6–55 ms** en 5 búsquedas consecutivas y en **11–15 ms** en las reconexiones posteriores.
- **Verificación de 6 dígitos y persistencia (`V05`–`V07`):** emparejamiento inicial SAS completado (`08:36:24`) y persistido en SQLite (`trusted_devices` / `trusted_hosts`) + Keystore.
- **Transferencias bidireccionales reales por Wi-Fi (`V08`–`V10`):** verificadas en el historial SQLite del teléfono (`IMG_20261215_184342.jpg` Android → Windows y `Deber_15.tex` Windows → Android, ambas `completed` con SHA-256 verificado, además de envío adicional tras reconexión confiada).
- **Reconexión confiada en 1 toque tras cierre completo de Android (`V15`, `V22`):** medido en `logcat` en **150–310 ms totales** (`create_session=ok` 80–169 ms, `EventClient connect=ok` 72–154 ms) sin código ni QR y sin redirecciones ADB (`adb forward --list` y `adb reverse --list` vacíos); el usuario confirmó el funcionamiento tras `bbd2fa4` y autorizó `git push` y merge a `main`.
- **Escenarios físicos aún no ejecutados manualmente en hardware** (cubiertos por pruebas automatizadas loopback): `V11`/`V12` (corte/restauración de Wi-Fi a mitad de sesión), `V19` (MITM con certificado distinto en LAN real — cubierto en `trusted_pairing_test.dart` con 0 peticiones HTTP recibidas por servidor fraudulento), `V20`/`V21` (recuperación física de bloques interrumpidos y transferencia lenta `/lite/v1`).
