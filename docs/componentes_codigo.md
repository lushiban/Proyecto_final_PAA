# Componentes del código — explicación defendible

Rutas relativas a `Aplicacion/local_drop/` salvo aviso.

---

## 1. Dominio — `lib/domain/transfer.dart`

- **`maximumFileBytes = 50 * 1024 * 1024`**: límite único del producto.
- **`TransferMetadata`**: valida tamaño (0–máx) y nombre; el nombre no puede contener `\ / : * ? " < > |` ni caracteres de control, ni `..`/`.`, ni tener punto final, ni ser stem reservado tipo `CON`/`PRN`/`AUX`/`NUL`/`COM1-9`/`LPT1-9`, ni exceder 255 B UTF-8. **Por qué importa:** el nombre llega del otro lado y se usa como nombre de archivo local; la validación evita traversal y nombres que Windows no puede crear.
- **SHA-256** validado por `^[0-9a-f]{64}$` en el constructor: ningún valor llega al sistema con formato arbitrario.
- **`SingleTransferCoordinator`**: una sola transferencia a la vez. `offer()` rechaza si hay otra activa o el id se repite; `_move(from, to)` verifica el estado origen antes de cambiar; `busy` protege la UI. **Por qué importa:** los guards síncronos hacen atómica la admisión dentro de un isolate, sin locks.
- **Estados terminales** con transición explícita: `expire/cancel/fail/interrupt/unconfirmed`.

## 2. Almacenamiento — `lib/infrastructure/file_store.dart`

- **`prepareSource`**: abre el original, lo **copia a `temp/source-*/snapshot`** con escritura limitada (corta si supera 50 MiB), calcula SHA-256 del snapshot. **Por qué se copia:** el usuario puede borrar o modificar el original mientras se envía; el snapshot garantiza que lo que se envía coincide con el sha ofertado.
- **`receive`**: escribe en `temp/receive-*/content`; compara bytes escritos con el tamaño declarado, calcula sha, verifica contra el metadato y **solo si coincide y `canPublish()`** lo mueve con `rename` a `received/item-*` (directorio único → no sobrescribe). En fallo, limpia. **Por qué importa:** nunca se publica un archivo parcial o corrupto; el `canPublish` permite al servidor cancelar entre la recepción y la publicación.
- **`cleanIncompleteAtStartup`**: borra únicamente `temp/source-*` y `temp/receive-*` al arrancar; no toca `received/`. **Por qué:** recuperación de crashes sin error permanente.

## 3. Historial — `lib/infrastructure/history_store.dart`

- **`TransferRecord`**: guarda dirección, estado, tamaño, sha, fecha, duración y `averageBytesPerSecond = bytes * 1e6 / elapsedµs`. La tasa incluye consentimiento, transferencia, verificación y confirmación → es una **tasa real de punta a punta**, no de red.
- **`HistoryStore`**: cada operación SQLite se ejecuta dentro de `Isolate.run` para no bloquear la UI.
- **Esquema versionado**: `PRAGMA user_version`; si es mayor que 1, aborta; crea `settings` y `transfers`; `installation_id` son 16 bytes aleatorios. **Por qué importa:** un esquema futuro no es corrompido por un binario antiguo.

## 4. Host — `lib/infrastructure/lite_host.dart`

- `HttpServer.bindSecure` con `autoCompress = false`; certificado y clave importados desde PEM (generados por `windows_pairing` o provistos manualmente).
- Al `start`: token de 32 bytes y caducidad 10 min; `stop()` borra token, cierra, cancela transferencia y libera archivos. `suspendPairing`/`cancelPairing` atienden el cambio de perfil de red y el QR en curso.
- **`_authorized`**: token presente, no caducado, `_failedAuth < 20`, cabecera exacta `Bearer <token>`, comparación **XOR acumulado** (tiempo constante).
- **`_body`**: cuerpo ≤8 KiB (JSON de control), evita DoS por cuerpo grande.
- **Rutas:** `GET session`; `POST transfers` (exactamente 3 claves, 202/409); `GET current` (204 o el objeto); el id de ruta debe coincidir con el de la coordinadora; decisión, contenido (PUT valida `contentLength == size`, timeout 30 s, `canPublish`), descarga, recibo (solo `status:'saved'` y sha coherentes), cancelar. Errores → 400/409/500. `_reply` pone `Cache-Control: no-store`. `_expireOffer`: 60 s en `pending`, 30 s en `accepted`.

## 5. Cliente — `lib/infrastructure/lite_client.dart`

- Valida IP IPv4, puerto y formato del token antes de crear nada.
- `SecurityContext(withTrustedRoots: false)..setTrustedCertificatesBytes(pem)` → solo confía en el certificado importado (pinning); `connectionFactory` comprueba esquema `https`, host/puerto fijos, proxy `DIRECT`, DER exacto del extremo y vigencia antes de enviar cabeceras o token; timeouts 5 s de conexión, una conexión por host; `autoUncompress=false`. El mismo caminio sirve a la conexión manual y a la de QR.
- `_open` añade `Bearer` y `no-store`; `_readJson` cap 8 KiB.
- `send`: oferta → *polling* de `current` cada 400 ms hasta 60 s o `accepted` → PUT en streaming comprobando cancelación → valida recibo (id y sha) → historial `completed`; en error, historial `cancelled`/`unconfirmed` con el tipo de excepción.
- `download`: decisión → GET con comprobación de longitud → `receive` con `canPublish = !cancelled` → recibo → historial.
- `cancel`: POST best-effort.

## 6. Controlador — `lib/presentation/app_controller.dart`

- `ChangeNotifier`; construye `LocalFileStore` en `getApplicationSupportDirectory()/LocalDrop`, limpia temporales, abre SQLite, carga ajustes e historial.
- **En Windows** enumera IPv4 locales (excluye loopback y link-local) → el usuario elige la IP.
- **Huella** = SHA-256 del DER extraído del cuerpo PEM en base64 (no del texto PEM, que cambia con la codificación).
- **`confirmFingerprint`**: obliga a confirmar la huella antes de conectar.
Refleja la conexión de la misma forma: `showPairingQr()` (genera `PairingCode` desde identidad y token actuales, lo muestra 90 s, watcher de red), `connectWithQr(code)` (verifica código y conecta con la base URL/certificado del QR) y `connect(ip, port, token)` (requiere huella confirmada y `checkSession`).
- `pickSource` (≤ máx), `send`, `offerDownload`, `acceptUpload/rejectUpload`, `checkOffer`, `acceptDownload`, `rejectDownload`, `cancelCurrent`, `export`.

## 7. Emparejamiento — `lib/domain/pairing_code.dart`

- **`PairingCode`**: payload JSON `{"v":1,"ip","p","t","exp","c"}` (máximo 2000 caracteres); `c` es el certificado DER en Base64 URL sin relleno, `t` el token de 64 caracteres hex y `exp` su caducidad en ms.
- **`encode`** devuelve `StateError` con mensaje "El certificado no cabe en un QR. Usa la conexión manual." si el payload supera 2000 caracteres.
- **`parse`** exige exactamente six keys, `v == 1`; valida IPv4 canónica (no loopback, link-local ni multicast), puerto 1–65535, token `^[0-9a-f]{64}$`, caducidad futura ≤12 min; decodifica Base64 URL y comprueba con `SecurityContext(withTrustedRoots: false).setTrustedCertificatesBytes` que el DER es un PEM válido. **Por qué importa:** el QR es entrada no confiable y todo campo se valida antes de tocar la red; el match exacto con el servidor ocurre en el handshake.

## 8. Lector QR — `lib/presentation/pairing_scanner_page.dart`

- `MobileScanner` con `onDetect`; acepta solo `BarcodeFormat.qrCode` y ignora el resto; `PairingCode.parse(raw, now: DateTime.now())` y muestra `FormatException.message` ante payload inválido. Al detectar uno válido vuelve con el resultado; la pantalla de conexión muestra `HTTPS en ${ip}:${port}` y exige confirmación antes de conectar.

## 9. Identidad Windows — `lib/infrastructure/windows_pairing.dart` + `windows/runner/windows_pairing.cpp`

- MethodChannel `localdrop/windows_pairing` con `hostIdentity`, `certificateExpiry` y `connectedProfiles`.
- **C++/CNG:** clave P-256 persistente; certificado autofirmado `CN=LocalDrop` con SAN IPv4, EKU serverAuth, keyUsage digitalSignature crítica, vigencia 30 días. CERT y clave PKCS#8 se cifran con DPAPI (`CryptProtectData`/`CryptUnprotectData`) en `HKCU\Software\LocalDrop\Pairing` valor `IdentityV1` (≤8192 B). Buffers de clave privada se borran antes de liberarse; los errores devueltos son genéricos y no exponen la clave.
- **Perfil de red:** `INetworkListManager` detecta cambio de perfiles; al cambiar se reinicia el emparejamiento (el QR caduco deja de ser válido).
- En Dart, `LiteHost.suspendPairing` bloquea nuevas sesiones/ofertas durante el cambio y `cancelPairing` retira el QR en curso.

## 10. Vistas — `lib/main.dart`

- `IndexedStack` con tres pestañas: **Conexión**, **Transferencia**, **Historial**; `NavigationBar`.
- **Windows:** IP en desplegable, puerto, "Iniciar anfitrión"; identidad gestionada por `windows_pairing` (botón "Mostrar QR" con `PrettyQrView`, corrección M, oculto a los 90 s) con opción de certificado manual (toggle); token oculto con revelado de 90 s. **Android:** "Escanear QR" → página de lector → diálogo de confirmación `HTTPS en host:puerto` → conexión; alternativa manual con IP, puerto, PEM, huella + checkbox y token.
- **Transferencia:** botones por dirección; aviso explícito "el 100 % de bytes no confirma el guardado" (la confirmación real es el recibo).
- **Transferencia:** botones por dirección; aviso explícito "el 100 % de bytes no confirma el guardado" (la confirmación real es el recibo).

## 11. MCP mínimo del Paquete A — `tools/localdrop_diagnostics/server.py`

- `MCPServer("localdrop_diagnostics")`, una tool anotada `read_only_hint=True, open_world_hint=False`.
- `CASES = {"demo": "demo.txt"}`: allowlist de un caso, resuelto dentro de `evidencias/mcp/fixtures`.
- Devuelve `ERROR` para caso desconocido, sha inválido, symlink, fichero ausente o >50 MiB; `PASS`/`FAIL` comparando sha. Lectura por bloques de 1 MiB.
- `client_probe.py`: cliente stdio oficial; imprime initialize, tools/list, y llama a la tool en tres casos: PASS, mismatch (`"0"*64`) y caso inexistente (`../demo`).

## 12. Investigación — `tools/bench_stream.py`

- Para 1/10/50 MiB, 3 repeticiones, variantes `full` (`read()`) y `stream` (bloques de 64 KiB), con `tracemalloc` por medición y SHA-256 para verificar igualdad.
- Escribe `evidencias/investigacion/inv-l01-results.csv`; falla si algún sha no coincide.

## 13. MCP recomendado — `tools/localdrop_mcp/`

- 5 tools de solo lectura: `list_test_cases`, `validate_manifest`, `verify_file_integrity`, `inspect_recovery`, `summarize_metrics`.
- Sobre de respuesta uniforme `schema_version | tool | case_id | status | code | data | limitations`.
- Política de confinamiento: catálogo cerrado, IDs validados, rutas confinadas, enlaces rechazados y presupuesto por lectura.
- `tests/test_core.py` (19 pruebas) y `scripts/mcp_client_probe.py` (22 comprobaciones de protocolo).

## 14. Réplica de INV-L01

El [script](../evidencias/investigacion/claude/scripts/inv_l01.py) ejecuta 30 mediciones en subprocesos y agrega tiempo, `tracemalloc` y pico de Working Set. El buffer de 64 KiB define la variante medida. Flutter usa streams de Dart y verifica el SHA-256 final.