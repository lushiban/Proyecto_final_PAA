# Transferencia técnica para revisión independiente post-corrección

- **Fecha:** 2026-12-16
- **Rama:** `codex/localdrop-v2-connection-fixes` (base: `codex/localdrop-v2-connection-liveness` @ `7de8ab6`)
- **Propósito:** Documento objetivo para que un revisor independiente audite las correcciones aplicadas, cuestione decisiones técnicas y busque defectos o condiciones de carrera residuales.

---

## 1. Contexto original

Tras la implementación de Codex (`3d6f296` y `7de8ab6`) y la auditoría independiente previa (`auditoria_independiente_conexion_localdrop_neon.md`), la aplicación seguía sin conectar de forma confiable usando solo las apps instaladas. Se autorizó implementar las **Alternativas A + D** (correcciones localizadas en descubrimiento NSD, establecimiento de sesión/WSS, desvinculación segura, ciclo de vida, supervisión de red Windows y regresiones v1/F7), reservando la Alternativa B (descubrimiento UDP IPv4 en Dart) como contingencia.

---

## 2. Causas identificadas y correcciones realizadas

| Causa | Commit | Resumen exacto del cambio | Qué podría cuestionar un revisor |
|---|---|---|---|
| **N1 (nueva):** Pool HTTP envenenado tras upgrade WSS no-101 | `9e6076c` | `req.persistentConnection = false;` antes de `Connection: Upgrade` en `v2_client.dart`. | Verificar si algún proxy o versión futura de `dart:io` interpreta `persistentConnection = false` sobreescribiendo la cabecera `Connection: Upgrade` si el orden de asignación cambiara. |
| **N2 (nueva):** Carreras concurrentes en `EventClient.start()` | `9e6076c` | Guarda `_starting`, cancelación de `_retry` y método `poke()`. | Revisar si `poke()` estando conectado (`_socket != null`) puede disparar `_refresh()` concurrente con otro `_refresh()` en curso (está serializado por `_dirty`/`_drainRefresh`, pero conviene verificar el manejo de `catchError` → `_lost(socket)`). |
| **E2 + E3:** Errores silenciados en arranque WSS y `AppFailure.from` opaco | `9e6076c` | `ConnectionDiagnostics` (anillo 100 eventos con sanitización), mapeo de `ProtocolError`/`TlsException`/`WebSocketException`/`HttpException`, visibilidad de `initialChannelFailed` en `_v2Status` y lanzamiento de `ProtocolError(401, 'session_expired')` si `/events` devuelve `401` durante `checkSession()`. | Evaluar si ante un fallo transitorio de `/events` tras `POST /sessions 201`, conservar la sesión y mostrar `'Sesión creada, pero falló el canal de eventos (<code>). Reintentando...'` es mejor que abortar la sesión. (Decisión tomada para no desperdiciar el `pairToken` de 1 uso). |
| **E1 + E8 + E7:** Dual-stack NSD (`AAAA`-primero), `queued` envenenado, rebote `NetworkCallback` y `selectDiscovered` | `1fdd6d0` | `NsdBridge.kt` usa `registerServiceInfoCallback` en API 34+ (`@RequiresApi(34)`, espera `Inet4Address` hasta timeout 10 s), limpia `queued` en todo descarte, ignora `onAvailable` inicial para `activeNetwork`, y `ConnectionController.selectDiscovered` comprueba `paired` en vez de `client != null`. | **Punto crítico de revisión:** en API 29–33, `resolveService()` sigue limitado a `info.host` (una sola IP). También verificar si `NsdBridge.networkCallback` maneja correctamente transiciones rápidas Wi-Fi → datos móviles → Wi-Fi (donde `activeNetwork` pasa por `N_cell` y vuelve a `N_wifi`). |
| **E4 + N3:** Sesiones huérfanas sin desvinculación + cancelación TLS | `eca9ce0` | `SessionService.rotatePairing()` muta la misma instancia compartida por `V2Host` y `EventHub`; `V2Host.resetForNewPairing()` + `LiteHost.resetPairing()` + botón UI Windows con diálogo de confirmación si `hostBusy`; guarda `cancelled` en `LiteClient.connectionFactory`. | **Punto crítico de revisión:** comprobar qué sucede si un `PUT /transfers/{id}/chunks/{i}` está escribiendo a disco justo cuando el usuario confirma `resetPairing(interrupt: true)` (el chunk en curso debería fallar por `sessions.current == null` antes de confirmar en SQLite). |
| **E5 + E9 + E10:** `ConnectedProfiles` global, interfaz oculta, ausencia de `AppLifecycleState` | `c5f3f87` | `windows_pairing.cpp` filtra `INetworkListManager::GetNetworkConnections()` por `AdapterGuidForIpv4(target_ipv4)` y devuelve `unique_ptr<MethodChannel>`; `ConnectionController.prioritizeInterfaces()` ordena LAN físicas primero y las muestra en UI; `app.dart` implementa `WidgetsBindingObserver` → `onAppResumed()`. | Verificar `AdapterGuidForIpv4` en sistemas donde `IP_ADAPTER_ADDRESSES::AdapterName` tenga otro formato o cuando la interfaz pierde temporalmente su IPv4 (devuelve `{}` → distinto del perfil previo → dispara `_invalidateHostNetwork`, que es el comportamiento deseado). |
| **E6 + E11 + E12:** Regresión v1 `maxConnectionsPerHost = 1`, F7 flaky y desalineación TXT/docs | `394f10f` | `LiteClient.maxConnectionsPerHost = 2`, `ConnectionController.close()` esperado en `AppRuntime.close()`, manejador temprano de `sendFuture` en `f7_integral_validation_test.dart`, lista blanca TXT en `windows_discovery.cpp` y alineación documental. | Verificar si aumentar `maxConnectionsPerHost = 2` en `LiteClient` tiene algún efecto colateral en pruebas de concurrencia v1 (el servidor v1 sigue protegido por `SingleTransferCoordinator`). |

---

## 3. Alternativas descartadas en esta intervención

- **Reemplazar DNS-SD/NSD por UDP IPv4 en Dart (Alternativa B):** Descartada por ahora para respetar el alcance vigente de `AGENTS.md` (*descubrimiento DNS-SD/mDNS nativo*); reservada como contingencia solo si pruebas físicas en Android 10–13 demuestran bloqueo insalvable de `NsdManager.getHost()`.
- **Eliminar WebSockets en favor de SSE/polling (Alternativa C):** Descartada porque rompería `docs/api-v2.md` y el problema real estaba en el manejo de errores y `persistentConnection`, no en el protocolo WSS.
- **Reemplazar la instancia `SessionService` en `resetPairing()`:** Descartada porque `V2Host.events` (`EventHub`) captura `() => sessions.current != null` por referencia; mutar atómicamente la misma instancia vía `rotatePairing()` evita referencias colgadas.

---

## 4. Commits y archivos críticos para auditar

Rama `codex/localdrop-v2-connection-fixes`:
- `9e6076c` — `AppFailure`, `ConnectionDiagnostics`, `EventClient`, `EventHub`, `V2Client`, `DiscoveryService`.
- `1fdd6d0` — `NsdBridge.kt`, `DiscoveryService`, `ConnectionController.selectDiscovered`.
- `eca9ce0` — `SessionService`, `V2Host`, `LiteHost`, `LiteClient`, `ConnectionController`, `DevicesPage`.
- `c5f3f87` — `app.dart`, `windows_pairing.dart`, `windows_pairing.h/.cpp`, `flutter_window.h/.cpp`, `ConnectionController`, `DevicesPage`.
- `394f10f` — `LiteClient`, `ConnectionController.close()`, `AppRuntime.close()`, `windows_discovery.cpp`, `DiscoveryService`, `f7_integral_validation_test.dart`, docs.

**Archivos de mayor riesgo para revisión focal:**
1. `Aplicacion/local_drop/android/app/src/main/kotlin/com/example/local_drop/NsdBridge.kt` (hilos, `mainExecutor` vs `main.post`, `ServiceInfoCallback` API 34+, `activeNetwork`).
2. `Aplicacion/local_drop/windows/runner/windows_pairing.cpp` (`AdapterGuidForIpv4`, `CLSIDFromString`, `IEnumNetworkConnections`, COM `CoCreateInstance`).
3. `Aplicacion/local_drop/lib/infrastructure/v2_host.dart` + `lite_host.dart` + `session_service.dart` (`resetForNewPairing` con peticiones concurrentes).
4. `Aplicacion/local_drop/lib/infrastructure/event_client.dart` + `v2_client.dart` (`_starting`, `poke()`, `persistentConnection = false`, estado `initialChannelFailed`).

---

## 5. Pruebas añadidas y resultados reales observados

- **8 pruebas nuevas añadidas** (`90 → 98` pruebas totales):
  - `test/app_failure_test.dart` (+2): mapeo de 11 errores de protocolo/TLS/WS/HTTP + sanitización/anillo de `ConnectionDiagnostics`.
  - `test/discovery_service_test.dart` (+1): `selectDiscovered()` con `sessionExpired == true`.
  - `test/connection_liveness_test.dart` (+5): fallo inicial WSS + `poke()` + single-flight; `resetPairing()` con revocación `401` de `sessionToken` y `pairToken`; priorización de interfaces físicas LAN; `onAppResumed()` contra backoff de 30 s; transferencia lenta `/lite/v1` + detección real de corte.
- **Resultados verificados localmente:**
  - `dart format --output=none --set-exit-if-changed lib test`: `exit 0`.
  - `flutter analyze --no-pub`: `No issues found!` (`exit 0`).
  - `flutter test --no-pub`: **`+98: All tests passed!`** en **3 ejecuciones consecutivas** (incluidos `visual_reference_test.dart` 2/2 y `f7_integral_validation_test.dart` 3/3).
  - `MSBuild /t:ClCompile` (`windows_pairing.cpp`, `windows_discovery.cpp`, `flutter_window.cpp`): `exit 0`.
  - `storage_crypto_test.exe` y `windows_shell_validation_test.exe`: `PASS` (`exit 0`).
  - `flutter build apk --debug --no-pub`: `√ Built build\app\outputs\flutter-apk\app-debug.apk` en 65,6 s (`exit 0`).

---

## 6. Evidencias físicas e hipótesis todavía pendientes

- **Evidencia física observada previamente en Windows:** captura mDNS de `192.168.100.34:5353` (435 B con `A` + 3 `AAAA`) y handshake TLS 1.3 Dart `3.13.1` contra cert CNG vivo de `192.168.100.34:45455`.
- **Evidencia física AUSENTE (pendiente del usuario):**
  - Teléfono Android no conectado por ADB durante esta sesión (`adb devices` vacío).
  - Nivel API real del teléfono (`ro.build.version.sdk`) aún desconocido.
  - Enlace final de `Debug\local_drop.exe` pendiente porque `PID 4188` mantiene bloqueado el archivo en ejecución.
  - Escenarios `V01`–`V22` (incluyendo prueba 100 % autónoma sin USB ni ADB) pendientes de ejecución física.

---

## 7. Posibles condiciones de carrera y riesgos residuales a revisar

1. **`NsdBridge.kt` API 34+ (`onServiceUpdated` vs `cancelActiveResolution`):** `registerServiceInfoCallback` usa `activity.mainExecutor` (hilo principal), igual que `main.post`, evitando condiciones de carrera de memoria, pero el revisor debe comprobar que `unregisterServiceInfoCallback` nunca se invoque dos veces para el mismo callback (protegido hoy por `val activeModern = activeInfoCallback; activeInfoCallback = null`).
2. **`V2Host.resetForNewPairing()` durante escritura de bloque/contenido:** `V2Host._sweep()` corre `await sweep()`, pero si un `PUT /content` o `PUT /chunks/{i}` está en medio de `await for`, el revisor debe verificar que `canPublish` / `sessions.current` impide publicar o confirmar un archivo tras revocación.
3. **`windows_pairing.cpp` `AdapterGuidForIpv4`:** Si la red Wi-Fi cambia de DHCP (nueva IP) o si `INetworkConnection` devuelve múltiples conexiones para el mismo adaptador, `ConnectedProfiles` ordena y deduplica los GUIDs; revisar qué sucede si `GetNetworkConnections` tarda o devuelve `E_ACCESSDENIED` en entornos restringidos (en cuyo caso `WindowsPairing.connectedProfiles` devuelve `null`, lo que inhabilita `canShowHostQr`).
4. **Cobertura TLS ECDSA `CA=FALSE` en tests:** `test/support/tls_fixtures.dart` sigue generando RSA-2048 `CA=TRUE` para tests automatizados (el perfil CNG ECDSA `CA=FALSE` se validó en sonda directa contra Windows vivo, pero no en fixture unitario).

---

## 8. Invariantes de seguridad preservadas

- Verificación TLS estricta + *pinning* DER exacto antes de transmitir cabeceras `Authorization` (intacto).
- mDNS estrictamente no autorizante (`DiscoveredHost.trusted == false`, sin credenciales en TXT) (intacto).
- `pairToken` de un solo uso atómico (al desvincular siempre se rota a un nuevo token aleatorio de 256 bits) (intacto).
- Ningún secreto, token, PEM, QR ni ruta privada aparece en `AppFailure` ni en `ConnectionDiagnostics` (verificado por prueba unitaria).
- Sin degradación automática v2 → v1, sin modificación de firewall, sin ADB en transporte, sin nuevas dependencias externas.
