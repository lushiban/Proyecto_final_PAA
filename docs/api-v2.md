# LocalDrop protocol `/localdrop/v2`

Contrato normativo autorizado, implementación por capacidades según [plan](plan-ejecucion-v2.md). V1 sigue en [api.md](api.md). JSON UTF-8, HTTPS únicamente, no redirecciones autenticadas, `Cache-Control: no-store`. Tanto peticiones JSON como respuestas ≤65 536 bytes; rechazar longitud declarada y real excedidas. Cabeceras de autorización nunca en URL/logs. Errores `{ "code": "stable_code", "message": "mensaje seguro" }`, sin rutas ni detalles de excepciones.

## Sesión y QR

QR v2 conserva el sobre JSON compacto de seis campos de v1: `{v:2,ip,p,t,exp,c}` (IPv4, puerto, token hexadecimal de 32 bytes, caducidad epoch-ms UTC y certificado público DER base64url); máximo de payload como lector v1. El lector acepta v1 conservando su contrato. Nunca inferir confianza de un anuncio mDNS. Validar tamaño, versión, fecha, SAN y certificado; pin DER exacto antes de emitir cualquier credencial. Modo manual exige huella comprobada fuera de banda.

`POST /sessions`: `Authorization: Bearer <pairToken>` y `{ "deviceName": "Android", "version": 2 }`. Canje atómico de un uso, un cliente por host. `201 {"version":2,"sessionId":"<128-bit hex>","token":"<256-bit hex>","capabilities":[...],"idleSeconds":1800,"absoluteSeconds":28800}`. El token nunca se persiste. Sesión inactiva a 30 min o absoluta a 8 h: 401. Ping, snapshot y polling no prorrogan la sesión; decisiones/transferencia válidas sí. Nuevo inicio del host invalida todas. 409 si ocupado, 401 si consumido/caducado, 426 si versión incompatible. Reiniciar/regenerar emparejamiento requiere no interrumpir silenciosamente una transferencia.

Resto de rutas: `Authorization: Bearer <sessionToken>`. La sesión solo ve sus operaciones. IDs no autorizados devuelven 404. Capabilities iniciales completas: `content50`, `events`, `receipts`; futuras `chunks2`, `recovery`, `queue100`. Nunca anunciar una capacidad solo porque exista una ruta. V1 explícito; ningún error TLS activa fallback.

`GET /state?offset=N`: páginas de hasta 50 operaciones con `nextOffset` o null; 200 `{version,sessionId,sequence,transfers:[Transfer]}` (paginación si excedería 64 KiB). `GET /events`: upgrade WSS tras autorización, misma identidad TLS y cliente fijado. Compresión desactivada. Eventos `{sequence,type,transferId,revision}`; tipos `offer`, `decision`, `state`, `completed`, `resync`. Secuencia creciente por sesión; revisión creciente por operación. Duplicados no ejecutan acciones. Reconectar siempre consulta snapshot. Cola máxima 100, cerrar 4008 al saturar (código privado, porque Dart 3.13.1 rechaza 1013); mensaje >64 KiB cierra 1009. Progreso ≤4/s, heartbeat 5 s, pérdida silenciosa a 15 s; reconexión exponencial 1/2/4/8 s con jitter ±20 %. Si el anfitrión devuelve 401 al reconectar WSS o `/state`, la sesión se marca caducada (`sessionExpired`). Ping no mantiene sesión autenticada indefinidamente.

## Ofertas, estados e idempotencia

`Transfer = {id,direction,name,size,sha256,state,revision,bytes,localSaved,remoteConfirmed,manifestDigest?}`. Direction `androidToWindows|windowsToAndroid`. Estado `pending|accepted|transferring|paused|interrupted|verifying|confirmationPending|completed|rejected|expired|cancelled|failed`. Preparación/cola son locales. Solo Windows asigna ID aleatorio de 128 bits; nombre 1–255 bytes UTF-8, sin traversal, separadores, controles, nombres reservados Windows ni punto/espacio final. No usar nombres como componentes de directorios externos. Resultado terminal consultable aunque otra transferencia ocupe el cupo.

Para mutaciones, `Idempotency-Key` ASCII aleatoria (16–128 caracteres). Alcance = sesión/operación/ruta, asociado al SHA-256 de JSON canónico; misma clave y contenido devuelve resultado previo, contenido distinto 409 `idempotency_conflict`. `decision`, `pause`, `cancel`, `finalize`, `receipt` son además idempotentes por estado/digest. Cancelar estado completado devuelve conflicto; ninguna cancelación borra un archivo publicado. Limitar registro por sesión y rechazar con 429 si lleno en lugar de olvidar claves activas.

| Método/ruta | Petición | Resultado |
|---|---|---|
| POST /transfers | `{name,size,sha256,manifestDigest?,blockSize?,blockCount?}` | 202 Transfer pending; 409 busy; 413 límite |
| POST /transfers/{id}/decision | `{accept:bool}` | 200 Transfer; aceptar genera credencial si recovery activo |
| GET /transfers/{id} | — | 200 Transfer con resultado vigente/terminal |
| PUT /transfers/{id}/content | octetos, Content-Length exacto | content50 únicamente; 200 resultado verificado, A→W |
| GET /transfers/{id}/content | — | content50 únicamente; octetos de instantánea consentida, W→A |
| GET /transfers/{id}/manifest?offset=N&limit=N | — | 200 metadatos+hashes; hasta 256 por página |
| PUT /transfers/{id}/chunks/{index} | octetos, Content-Length y X-Chunk-SHA256 | 204 solo tras cierre, verificación y registro durable |
| GET /transfers/{id}/chunks/{index} | — | 200 octetos y longitud/hash esperados, W→A |
| GET /transfers/{id}/chunks?offset=N&limit=N | — | 200 índices confirmados, cursor; máximo 256 |
| POST /transfers/{id}/pause | `{}` | 200 Transfer pausada; no borrar parciales |
| POST /transfers/{id}/resume | `{credential,manifestDigest,confirm:true}` | 200/202; exige sesión actual, credencial, manifiesto y consentimiento |
| POST /transfers/{id}/finalize | `{manifestDigest}` | 202 verificando o 200 resultado persistido |
| POST /transfers/{id}/receipt | `{status:"saved",sha256}` | 200 resultado; repetición igual no duplica historial |
| POST /transfers/{id}/cancel | `{}` | 200 cancelada, credencial invalidada |

Oferta pendiente 60 s, aceptada sin iniciar 30 s. Inactividad de contenido/bloque 30 s. Tras 60 s sin recibo, `confirmationPending`, se libera el cupo, se conserva estado consultable. Recibo tardío válido completa sin duplicados. El receptor persiste guardado antes de enviar recibo. Su archivo sigue disponible si este falla. Finalizar inválido nunca publica.

## Manifiesto y recuperación

Manifiesto completo inmutable `{version:2,name,size,blockSize,sha256,hashes:[hex64,...]}`. Size 0–10 737 418 240, blockSize inicial 2 097 152, `hashes.length=ceil(size/blockSize)`, último bloque exacto; archivo vacío tiene cero hashes y SHA-256 vacío. Registro inicial envía cabecera y páginas de hashes antes de poder aceptar/transferir: `PUT /transfers/{id}/manifest?offset=N` con `{hashes:[...]}`, máximo 256; páginas repetidas idénticas son idempotentes y diferencias 409. Hasta completar y verificar digest de todo el manifiesto, no hay consentimiento ni contenido. La oferta puede devolver `manifestPending:true`.

JSON canónico: UTF-8 de objeto con claves ordenadas por orden ASCII (`blockSize,hashes,name,sha256,size,version`), enteros decimales sin ceros iniciales, sin espacios, escape JSON estándar para comillas/controles; Unicode tal como recibido, sin normalización y sin escapar caracteres no ASCII. Hashes minúsculos. Digest SHA-256 de esos bytes, calculado incrementalmente; no enviar manifiesto completo de 5120 hashes en un JSON de 64 KiB. Vector vacío (`name=x`):

```json
{"blockSize":2097152,"hashes":[],"name":"x","sha256":"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","size":0,"version":2}
```

Conservar vector literal como oráculo de codificación; SHA independiente en evidencia al implementar F5. Índices enteros no negativos, fuera de rango 400. Bloque duplicado con bytes idénticos 204; hash/longitud diferentes 422. Confirmar solo archivo cerrado y DB registrada. Tras reinicio revalidar hashes, retransmitir ausentes/dañados. Credencial de 32 bytes aleatorios: anfitrión guarda solo hash; copia cliente protegida con Keystore/DPAPI. Resume requiere nuevo emparejamiento si perdió sesión y consentimiento visible; distinto certificado exige nuevo QR antes de credencial. Retención siete días; 410 expirada/cancelada/finalizada, sin reactivación.

## Errores y migraciones

400 `invalid_request`, 401 `unauthorized|session_expired`, 404 `not_found`, 409 `busy|invalid_state|idempotency_conflict|manifest_conflict`, 410 `operation_expired`, 413 `too_large`, 422 `integrity_mismatch`, 426 `version_unsupported`, 429 `capacity`, 503 `network_changed|unavailable`, 507 `insufficient_storage`. Desconexión/timeout no implican éxito ni pérdida de archivos publicados.

Migración transaccional aditiva desde user_version 1: tablas operations, chunks, queue y registro idempotente/recibos. Historial existente intacto, unicidad nueva por operación/dirección sin eliminar filas históricas. SQLite aislado con único escritor. Estados activos a interrupted al iniciar; verificar archivos antes de recuperarlos. Registrar destino previsto antes de publicar para reconciliar rename sin recibo/DB final. Binarios v1 rechazan versión mayor: no prometer rollback binario sobre DB migrada.


### Decisiones verificadas F2 (15/12/2026)

- El SDK Dart 3.13.1 instalado admite cliente HTTP personalizado, límites de payload y compresión desactivada. Su implementación de WebSocket.connect no desactiva redirecciones. El cliente v2 realiza el upgrade con el mismo HttpClient fijado y followRedirects=false, valida cabeceras/RFC6455 y usa [fromUpgradedSocket](https://api.dart.dev/dart-io/WebSocket/WebSocket.fromUpgradedSocket.html). Los tests HTTPS/WSS ejercitan el flujo real.
- [pingInterval](https://api.dart.dev/dart-io/WebSocket/pingInterval.html) usa el mismo plazo para ping y pong; se implementa heartbeat JSON de aplicación (ping/pong) inicialmente 20 s / 60 s en F2 y ajustado a 5 s / 15 s (backoff 1/2/4/8 s ±20 %) para detección rápida de disponibilidad. No renueva sesión. El upgrade manual establece `persistentConnection = false` para no reutilizar sockets cerrados tras respuestas no-101.
- Saturación: ventana de hasta 100 eventos sin ACK; Dart rechazó 1013 en prueba real. Se usa 4008, sin modificar el límite ni permitir crecimiento ilimitado. ACK confirma secuencia recibida, no recepción de un archivo.
- Conservación en memoria F2 acotada a 100 operaciones y 4096 claves idempotentes por sesión; al agotar devuelve 429. F4 añadirá persistencia. Estado paginado evita superar 64 KiB con nombres largos.

### Verificación interactiva de 6 dígitos (SAS) y dispositivos confiables (16/12/2026)

- `POST /pair-requests`: `{version:2, deviceName, clientNonce}` (32 hex) tras sondeo TLS inicial del certificado X.509 DER del anfitrión y fijación DER exacta previa al envío HTTP. Limitado a 10 solicitudes/minuto y 1 solicitud pendiente simultánea. Devuelve `202 {version:2, requestId, hostNonce, pollSecret, expiresInSeconds:60, hostName}`.
- Código visual SAS de 6 dígitos (`XXX XXX`): `SHA-256("localdrop-sas-v2:" || hostCertificateDer || ":" || clientNonce || ":" || hostNonce)` módulo `1 000 000`, calculado localmente en ambos extremos. Cualquier alteración del certificado DER (MITM) produce un código distinto.
- `GET /pair-requests/{id}` y `POST /pair-requests/{id}/cancel`: autenticados con `Authorization: Bearer <pollSecret>`. Al aprobar el anfitrión manualmente en pantalla, la respuesta entrega una sola vez la sesión (`sessionId`, `token`, `capabilities`) y opcionalmente la credencial revocable de dispositivo confiable (`deviceId`, `deviceToken` de 32 bytes), borrando el secreto temporal de RAM al entregarlo.
- `POST /sessions/trusted`: `Authorization: Bearer <deviceTokenHex>` y `{version:2, deviceId, deviceName}` únicamente sobre TLS con pinning DER exacto. Windows verifica `SHA-256(deviceToken)` en tiempo constante contra la tabla SQLite `trusted_devices` (migración aditiva `user_version=3`; nunca almacena el token en claro). Si existe una sesión huérfana previa del mismo `deviceId` sin transferencia activa, la sustituye limpiamente; si Windows revocó el equipo (*Olvidar*), responde `401 unauthorized`.
- `POST /sessions` (QR/manual v2): acepta campo opcional `"remember": true` para emitir y recordar `deviceId`/`deviceToken` tras autenticar el `pairToken` de un solo uso. Android persiste el token sellado mediante Android Keystore AES-256-GCM + AAD (`SecureRecoveryStore`) junto a la tabla `trusted_hosts` (certificado DER fijado).
