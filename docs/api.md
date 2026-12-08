# LocalDrop — Contrato de comunicación y API

- **Versión:** 1.1 definitiva — contrato documental sincronizado con seguridad v1.0, 07/12/2026. El protocolo de red permanece LocalDrop 1.
- **Ruta prevista:** `docs/api.md`.
- **Fuentes normativas:** `spec/spec.md` v1.3, `spec/escenarios.feature` y `docs/arquitectura.md` v1.2.
- **Protocolo de red seleccionado:** LocalDrop 1; distinto de la versión de este documento y del release de la aplicación.
- **Estado:** diseño exclusivamente documental; no hay implementación, pruebas funcionales ni compatibilidad TLS demostrada.

## 1. Alcance y reglas de lectura

El protocolo opera entre instalaciones Android 10/API 29+ y Windows 11 x64, en LAN IPv4 con comunicación directa y sin Internet. Cada instalación escucha HTTPS y puede iniciar solicitudes. El receptor del archivo es el servidor de los datos; ambos son servidores de control. No existen cuenta, relay, servidor central, transferencia paralela ni ejecución de transferencia en segundo plano.

La SDD prevalece sobre este contrato y los ejemplos. La arquitectura ratifica bloques de 2 MiB por la delegación expresa de SDD §16; no se reinterpreta el valor candidato de 1 MiB como un segundo formato compatible. Los límites de producto son obligatorios. Las decisiones D01–D09 y los valores numéricos de API v0.2 se ratifican como línea base de diseño del MVP, sujetos a validación técnica. No se ratifica por ello una excepción adicional al comportamiento normativo de la SDD; cualquier incompatibilidad observable se presenta al usuario antes de modificar requisitos o contratos ratificados. Las operaciones de bootstrap de ADR-06 quedan especificadas por interfaz y precondiciones, no como una implementación criptográfica ya elegida. El banco TLS provisional es independiente del producto y no puede usar estas rutas sensibles de producción para eludir mTLS.

## 2. Investigación y decisiones ratificadas

| Ref. | Referencia | Uso y alcance |
| --- | --- | --- |
| R01 | [RFC 9110, HTTP Semantics](https://www.rfc-editor.org/rfc/rfc9110.html) | Semántica de métodos, códigos y reintentos. HTTP exitoso por sí solo no prueba durabilidad. |
| R02 | [RFC 8785, JCS](https://www.rfc-editor.org/rfc/rfc8785.html) | Canonización UTF-8 determinista; rechazar claves repetidas y valores fuera del dominio admitido. |
| R03 | [tus 1.0.x](https://tus.io/protocols/resumable-upload) | Referencia de offset receptor y cargas recuperables. LocalDrop no implementa ni anuncia tus. |
| R04 | [RFC 9457, Problem Details](https://www.rfc-editor.org/rfc/rfc9457.html) | Formato de errores HTTP extensible y legible por máquina. |
| R05 | [Dart: followRedirects](https://api.dart.dev/dart-io/HttpClientRequest/followRedirects.html) | Deshabilitar redirecciones automáticas. |
| R07 | [RFC 9112, HTTP/1.1](https://www.rfc-editor.org/rfc/rfc9112.html) | Framing, delimitación de mensajes y cierre ante errores de framing. |
| R06 | Arquitectura v1.0 §6 y §9, referencias R03–R07, R35–R36 | Sockets, autenticación previa, cliente directo, identidad independiente de IP; viabilidad pendiente. |

Referencias R01–R05 y R07 consultadas el 07/12/2026; en v0.2 se revisaron las RFC 9110, 9112, 8785 y 9457. No se ha comprobado una implementación de estas normas en Flutter.

| ID | Decisión ratificada | Motivo / alternativa |
| --- | --- | --- |
| API-D01 | HTTP/1.1 HTTPS, `/v1`, JSON estricto y binario | Compatible con APIs candidatas; HTTP/2 o WebSockets no requeridos. |
| API-D02 | UDP 45454, HTTPS 45455 por defecto; broadcast 3 s, objetivo 10 s, TTL 15 s | Valores iniciales ratificados; puerto HTTPS alternativo explícito si bind falla. |
| API-D03 | QR texto `LD1:` + JSON estricto, registro opaco temporal por generador | No es URL ni credencial; comprobación local del generador. |
| API-D04 | Decisión humana asíncrona: POST 202 y GET acotado cada 1 s | Evita mantener petición abierta durante 60 s; no requiere canal WebSocket. |
| API-D05 | Manifiesto JCS + SHA-256 hexadecimal, IDs UUIDv4 canónicos | Digest reproducible; JCS compacto al emitir oferta completa. Los IDs no son credenciales. |
| API-D06 | PUT por bloque con índice y offset derivado; start/finish explícitos | Un archivo vacío sigue el flujo; idempotencia por operación, fase y generación. |
| API-D07 | Plazos y límites de §§13–14, con nombres de archivo de hasta 1024 bytes UTF-8 y ventana terminal ratificada | Conserva los presupuestos de manifiesto y oferta y la transferencia que progresa. |
| API-D08 | Control bidireccional por HTTPS, consulta de resultado de intento y marcadores persistentes | Sin reanudación automática; reconciliar estado sin repetir archivos. |
| API-D09 | Métricas locales de payload, separado útil/repetido y tiempo activo | Evitar confundir bytes transmitidos con guardados. |

**Registro de ratificación humana (07/12/2026):** D01–D09 ratificadas según las elecciones explícitas del usuario. La ratificación D07 conserva los valores de la v0.2, incluidos los complementarios de lectura de recibo terminal (30 s), vigilancia de sondeos (5 s), validación receptora (30 s sin avance) y profundidad JSON (8). No fija parámetros todavía no cuantificados ni resuelve la compatibilidad normativa de límites nuevos. El heartbeat local de 30 s conserva su carácter experimental conforme a arquitectura §9.7; no es un timeout de API. ADR-01–13 no cambian de estado: ADR-06 sigue parcial.

### 2.1. Consecuencias y condiciones de validación

| Decisión | Consecuencia concreta | Condición de validación posterior |
| --- | --- | --- |
| D01 | HTTP/1.1 directo y versionado; control y datos pueden usar conexiones independientes, sin multiplexación HTTP/2. | Demostrar framing seguro, TLS bilateral antes de datos, reutilización válida y control durante carga. |
| D02 | 45454 UDP común, 45455 HTTPS por defecto y anuncio cada 3 s; 15 s de caducidad por endpoint. | Probar firewall, permisos, interfaces, colisión de puerto y descubrimiento objetivo de 10 s; no es SLA. |
| D03 | QR de texto con prefijo LD1: y objeto JSON, comprobado por el generador. | Verificar 120 s, vínculo con identidad, cambio de IP, ocultación y lectura offline. |
| D04 | Una consulta de decisión en vuelo cada 1 s; no mantiene abierta una petición durante toda la espera humana. | Probar jitter, demora, pérdida de respuesta y vigilancia 5 s; polling no renueva plazos. |
| D05 | JCS hace reproducible el digest SHA-256; UUIDv4 identifica operaciones sin otorgar permisos. | Vectores cruzados Unicode, escape, claves duplicadas y enteros; biblioteca JCS compatible y no comparación basada solo en ID. |
| D06 | PUT por bloque, start/finish explícitos, incluso archivos vacíos; hasta 250 cargas de bloque por archivo máximo. | Probar idempotencia real, último bloque corto, prefijo durable, orden de archivo y publicación única. |
| D07 | Valores iniciales delimitan fases, mensajes y admisión; no timeout global mientras progresa. | Revisar impacto en fuentes grandes, nombres Unicode, capacidad de control, recibos y extremos de los timers; cambiar valores ratificados solo con revisión explícita. |
| D08 | Ambos pares reciben control HTTPS; reconciliación separada de contenido, sin envío automático. | Probar cancelación offline, pausa, pérdida de aceptación/ACK, carreras y retención de evidencia. |
| D09 | Separar bytes útiles y retransmitidos, tiempo activo y demás fases; 100 % de bytes no significa archivo confirmado. | Definir y probar contadores por rol, denominador y reconciliación sin doble conteo; no atribuir velocidades medidas todavía. |

**Correcciones autorizadas.** API-01 amplía los nombres a 1024 B UTF-8. API-02 exime comprobar la fuente de archivos con recibo durable verificado. API-03 autoriza 30 s de lectura inmediata y 24 h de solo conciliación desde el commit terminal del receptor. API-04 permite cancelar operaciones conocidas aunque un equipo esté oculto. API-05 admite una barrera anticipada durable y acotada. [Decisiones humanas](../evidencias/api/decisiones-humanas.md).

## 3. Convenciones de transporte, identidad y mensajes

- HTTPS directo a un endpoint LAN validado. Sin proxies del entorno, redirecciones automáticas, resolución de destinos arbitrarios, cookies, CORS abierto, compresión de cuerpos o downgrade a HTTP. No usar IP como identidad; validar destino efectivo e interfaz/ruta al abrir o cambiar conexiones. Revalidar confianza, identidad y ámbito al reutilizar conexiones.
- IPv4 unicast decimal en cuatro octetos, 0–255, sin formas alternativas ni ceros iniciales ambiguos. Puerto entero 1–65535. Rechazar multicast, broadcast, dirección de red, no especificada, loopback (excepto banco aislado), direcciones propias y destinos no pertenecientes al alcance LAN permitido por interfaz/ruta. No basta con comprobar RFC1918. No intentar superar aislamiento de clientes ni abrir firewall globalmente.
- Ruta exacta `/v1/...`; `LocalDrop-Version: 1` en peticiones/respuestas de protocolo. Versión desconocida → 400 `UNSUPPORTED_VERSION`, sin negociar una inferior de manera automática. Sin rutas de archivos locales ni URLs de callback proporcionadas por el par.
- JSON UTF-8 (`application/json`), objeto raíz, sin BOM, claves duplicadas, campos desconocidos en v1, valores no finitos, enteros fuera de rango o Unicode inválido. Validación de esquema antes de decidir. JSON no transporta contenido de archivo. Peticiones con cuerpo requieren Content-Length exacto y limitado; `Content-Encoding` ausente o identity. Rechazar framing ambiguo, Transfer-Encoding de petición y cabeceras duplicadas incompatibles; si la API HTTP subyacente no permite demostrar el control, revisar adaptador. Las respuestas cumplen el framing explícito y los límites del perfil HTTP de esta sección.
- Respuestas sensibles `Cache-Control: no-store`; no registrar URL con IDs, cuerpos, credenciales ni datos de archivos. Los endpoints no son navegables por navegador como interfaz web.
- UUIDv4 minúsculo con guiones (36 ASCII): `installationId`, `batchId`, `fileId`, `attemptId`, `sessionId`, `commandId`, `qrId`; aleatoriedad segura por plataforma. `sessionId` opaco, efímero, nunca suficiente para autorizar. `generation` entero positivo local; no se compara globalmente entre pares. El receptor asigna `sessionId`, el emisor y receptor vinculan a sus propias generaciones. `fingerprint` y `sha256` son 64 hex minúsculos. La huella de la credencial es SHA-256 del certificado DER completo según seguridad v1.0.
- Clave de operación: identidades autenticadas de emisor y receptor + `batchId`; digest fijo, `fileId` y orden únicos por operación. La sesión se vincula también a intento, propósito y manifiesto. El ID lógico de instalación anunciado se coteja con el vínculo criptográfico local; ningún campo remoto crea confianza.
- Tiempos de red relativos se expresan en segundos enteros; tamaños y offsets en bytes; fechas informativas UTC ISO 8601 si se exponen. No usar fechas remotas para extender vigencia local. Toda decisión temporal usa reloj local según RN-16. En JSON no hay números en coma flotante para tamaños, índices, versiones, tiempos de protocolo ni hashes.

### Perfil HTTP/1.1

Usar `origin-form`, ruta ASCII exacta del catálogo, sin query, fragmento, codificación porcentual, segmentos vacíos o punto, ni barra final. Validar segmentos antes de buscar recursos. Exigir un único `Host` con la autoridad HTTPS seleccionada, incluido el puerto efectivo si difiere de 443. Si seguridad fija un nombre TLS estable, ligarlo al endpoint LAN sin resolución externa. Aplicar GET, POST o PUT según catálogo. Ruta válida con método no admitido devuelve 405 con `Allow`.

Son singulares en peticiones `Host`, `Content-Length`, `Content-Type`, `Transfer-Encoding`, `Content-Encoding`, `Expect` y las cabeceras propias. Rechazar duplicados, listas de longitudes, longitudes no decimales, folding y framing ambiguo con 400 y cierre. GET va sin cuerpo. Un cuerpo obligatorio exige `Content-Length` y el tipo de la ruta. Longitud ausente devuelve 411 y cierra. La presencia de `Transfer-Encoding` en peticiones se rechaza con 400. Una codificación de contenido distinta de identity devuelve 415. El cliente omite `Expect`; el servidor que la recibe devuelve 417 y cierra. Los 8 KiB de cabeceras cuentan las líneas de campos y sus delimitadores antes de normalizar, incluido el delimitador final. El límite de 1024 B cubre el request target.

Reutilizar HTTPS con una petición en vuelo por conexión y sin pipelining. El adaptador conserva conexiones con par, autoridad LAN, credencial, confianza y alcance aún aplicables. El control progresa por otra conexión. EOF o timeout antes de la longitud declarada es mensaje incompleto y cierra sin ACK durable. Los bytes después de la frontera del mensaje quedan fuera del cuerpo y el hash. Cerrar ante framing inválido, pipelining observado o rechazo antes de consumir el cuerpo. Las respuestas con cuerpo usan longitud explícita o chunked completo y verificado, dentro de sus límites. Una respuesta truncada carece de autoridad para acreditar un efecto.

Los PUT cambian estados o posiciones lógicas ya existentes en el manifiesto autorizado; usan 200 o 202 y no crean un recurso HTTP nuevo. Cada 202 incluye `Location` con la ruta relativa de origen exacta del monitor descrito en §B.2. El cliente valida ruta y operación sin seguir redirecciones. Pairing conserva su monitor reservado. [RFC 9110](https://www.rfc-editor.org/rfc/rfc9110.html) · [RFC 9112](https://www.rfc-editor.org/rfc/rfc9112.html) · [RFC 9457](https://www.rfc-editor.org/rfc/rfc9457.html).

### 3.1. Superficies y permisos

| Nivel | Precondición | Operaciones |
| --- | --- | --- |
| D | UDP no confiable | Presencia pública únicamente. |
| P | `localdrop-p/1`, TLS bilateral con referencias OOB, perfil y pins comprobados previo a HTTP | Contacto, qr-check y pairing bajo su ventana. |
| T pendiente | `localdrop-t/1`, handshake completo, pins, confianza persistente local y generación vigentes | Solo la confirmación mínima del socket. |
| T confirmado | T pendiente más confirmación autenticada §5.3 en la conexión efectiva | Evaluación de rutas T, controles y reconciliación según actor, alcance y visibilidad. |
| S | T, consentimiento durable, sesión y generación vigentes, turno y fase autorizada | Ready, inicio, datos, finalización y lectura activa según fase. |

**S\*** conserva lectura del intento terminado sin turno de datos. §7 define su alcance y vencimiento. La evidencia durable almacenada se rige por §11. La revocación admitida, cierre de aplicación o invalidación lógica retiran los permisos correspondientes.

La negociación y verificación de [seguridad §§6.4–6.6](seguridad.md#64-negociación-alpn-y-perfiles-pt) preceden a HTTP. El cliente ofrece un único ALPN y ambos extremos validan el resultado efectivo; sin fallback. En todo el catálogo, T, S y S* requieren T confirmado en ese socket. Cada nueva conexión, incluidas las de control y las sustituidas por el pool, repite el handshake completo y §5.3. La confirmación queda en memoria, sin restauración al reiniciar.

## 4. Descubrimiento UDP

Broadcast IPv4 dirigido por interfaz elegible, puerto común UDP 45454 (ratificado). Enviar al activar disponibilidad y cada 3 s mientras el listener HTTPS esté operativo y el equipo visible. Datagramas sin fragmentación intencional, máximo 1024 bytes UTF-8, sin respuesta automática a datagramas. Tipo exacto `presence`; no se requiere anuncio de salida. Ejemplo sintético:

```json
{"type":"presence","version":1,"installationId":"11111111-1111-4111-8111-111111111111","name":"Equipo A","platform":"android","httpsPort":45455}
```

Campos obligatorios: `type` constante, `version` entero 1, `installationId` UUID, `name` 1–64 bytes UTF-8 (sin controles), `platform` enum `android|windows`, `httpsPort` entero. IP de origen del datagrama y la interfaz receptora forman el candidato, no se acepta una dirección incluida en el JSON. Ignorar anuncio propio, inválido, sobredimensionado o incompatible. Nunca incorporar confianza o disponibilidad verificada únicamente por anuncio. Deduplicar por instalación conservando endpoints por interfaz/dirección/puerto y vigencia individual; nombres iguales no fusionan dispositivos. La UI distingue presencia de confianza. Expirar al alcanzar 15 s desde última recepción válida por reloj monotónico; objetivo medido 10 s desde disponibilidad en LAN compatible, no garantía para toda red.

Validar interfaz receptora y ruta LAN efectiva; excluir destinos fuera del alcance autorizado, direcciones propias y especiales y los extremos no unicast del prefijo aplicable. Para un enlace /31 punto a punto, evaluar contacto manual sin broadcast. Retirar una interfaz perdida de inmediato y tratar una IP nueva como otro endpoint con TTL propio. Anunciar solo si HTTPS opera en el endpoint. Colisión HTTPS exige bind alternativo válido; si falla solo UDP, conservar IP/QR. La IP observada no demuestra identidad.

Aplicar ventanas móviles `(ahora−10 s, ahora]` por IPv4 origen y global a datagramas válidos. Cuando se agota un cupo, descartar sin renovar TTL. Entre entradas admitidas, actualizar endpoints conocidos y desalojar la entrada más antigua al alcanzar la capacidad correspondiente, sin modificar confianza. El cupo por origen evita que uno monopolice el global. 256 por 10 s sostienen en promedio 76,8 emisores de una interfaz a 3 s, sin garantía de cobertura de las 128 instalaciones de caché bajo ráfagas. No establecer conexiones por anuncio. `Datagram` expone IP/puerto de origen y bytes, sin interfaz receptora. Probar inferencia no ambigua mediante socket ligado o adaptador nativo. [Dart Datagram](https://api.dart.dev/dart-io/Datagram-class.html).

Al ocultarse, cesa la presencia y la admisión nueva. La expiración de presencia por sí sola no corta la sesión. El listener para operaciones activas y cancelación autenticada conocida se rige por §10.

## 5. Conexión manual, QR y emparejamiento

Manual: validar IPv4/puerto, contactar la superficie P o T apropiada, verificar compatibilidad y la identidad esperada si existe; si no, exigir emparejamiento humano bilateral. No se trata un cambio de IP como cambio de identidad ni se confía en un ID autodeclarado.

QR: texto UTF-8 con prefijo literal `LD1:` seguido de objeto JSON, máximo 1024 bytes incluyendo prefijo. No abrir URL ni aceptar URI externa. Campos exactos: `version`, `ipv4`, `port`, `installationId`, `fingerprint`, `qrId`. Ejemplo de contenido (huella ilustrativa, no certificado real):

```text
LD1:{"version":1,"ipv4":"192.168.1.10","port":45455,"installationId":"11111111-1111-4111-8111-111111111111","fingerprint":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","qrId":"55555555-5555-4555-8555-555555555555"}
```

El texto completo admite 1024 B UTF-8 y el objeto sin prefijo hasta 1020 B. El cuerpo de `qr-check` admite 1020 B. El generador guarda en memoria campos exactos, endpoint e instante monotónico. Compara valores tipados independientemente del orden, blancos o escapes. Responde éxito solo si edad <120 s, visible y registro e identidad coinciden. A los 120 s exactos, al ocultar, cerrar, reiniciar o cambiar endpoint o identidad, el registro deja de ser válido.

El lector coteja endpoint, identidad y huella presentada. Un éxito se utiliza dentro del mismo contacto con ese endpoint. Repetir la comprobación si cambia el contacto y validar de nuevo al ligar el intercambio si pudo vencer o cambiar el registro. El resultado no extiende los 120 s ni concede confianza o permiso. Seguridad define vinculación criptográfica y anti-replay. Si falla, ofrecer IP manual. Cámara Android offline e importación de imagen en ambos sistemas quedan sujetas a prueba.

### 5.1. Interfaz de contacto (condicionada a ADR-06)

| Método y ruta | Nivel | Petición / resultado |
| --- | --- | --- |
| GET `/v1/contact` | P/T | Sin cuerpo; 200 `{version,installationId,name,platform,fingerprint}` públicos. No constituye prueba de identidad. |
| POST `/v1/contact/qr-check` | P/T | Objeto QR sin prefijo; 200 `{valid:true,installationId,fingerprint}` solo al verificar registro local; 410 `QR_INVALID_OR_EXPIRED` si falla vigencia. |
| POST `/v1/pairings` | P | Crear intento ligado a actor y contacto manual/QR. 202 con desafío y monitor. §5.2. |
| GET `/v1/pairings/{pairingId}` | P | Consultar intento propio, incluida consulta residual. §5.2. |
| POST `/v1/pairings/{pairingId}/proof` | P | Decisión humana del iniciador, atribuida al digest. §5.2. |
| GET `/v1/diagnostics/connectivity` | T confirmado | Sin cuerpo; 200 `{version,installationId,available}`; diagnóstico general visible. |
| GET `/v1/trust/confirm` | T pendiente o confirmado vigente | Sin cuerpo; 204 vacío sin metadatos. §5.3. |

El diagnóstico TCP antes de P solo informa alcance con compatibilidad indeterminada. Contacto P verifica versión e identidad candidata. El diagnóstico general T exige visibilidad y el gate ya confirmado. Con esta revisión, el inventario pasa de 18 a 19 endpoints: siete rutas de conexión/emparejamiento en §5 y doce rutas de operación en §7. Las 18 anteriores conservan sus efectos de negocio.

### 5.2 Pairing en P

Las tres rutas comparten TLS bilateral con pins OOB, asociación con roles, ventana P de 120 s monotónicos por instalación y un intento activo. Para JSON, UTF-8 estricto, claves exactas, sin repetidas, sin Unicode inválido, UUIDv4 minúsculos y hex minúsculo de 64 caracteres (huella, digest y nonces de 32 B). Requieren LocalDrop-Version, Content-Length y Content-Type según §3. GET no tiene cuerpo. Límite crudo de cuerpo y respuesta 16 KiB; las formas compactas están muy por debajo. Valores son ASCII y el emisor usa JSON JCS compacto. Comparar datos tipados; excluir fechas o textos libres del peer.

El objeto de contexto es exactamente `{mode:"manual"}` o `{mode:"qr",qrId,ipv4,port,generatorId,readerId,generatorFingerprint}`. En QR todos los campos son obligatorios. UUIDv4 en qrId y los dos IDs, IPv4 y puerto exactos del registro, huella como arriba. El lector inicia y el generador responde para pairing. Antes de admitir, R reconstruye el contexto comprobado con qr-check exitoso en el mismo P, identidad del lector y su QR todavía vigente. Resultado positivo implica vínculo atribuible, no un booleano declarado por E. Fijar ese qrId al intento y no permitir reasociación. El modo manual se decide como contacto manual y carece de un resultado QR. Cambios relevantes e idempotencia se rigen por seguridad §6.

El transcript tipado es `{domain,version,pairingId,initiatorId,responderId,initiatorFingerprint,responderFingerprint,initiatorNonce,responderNonce,contact}`. Fijar `domain="LocalDrop/pairing/v1"`, `version=1` y calcular SHA-256 de bytes UTF-8 JCS. Ambos roles cotejan los campos con el canal y su contexto local. `proof` queda vinculado al digest, actor autenticado, fase y propósito de la ruta, con la decisión definitiva en su cuerpo. Un hash no es una firma ni un nonce es una credencial.

| Ruta | Petición completa y actor | Respuesta, fase y efecto |
| --- | --- | --- |
| POST /v1/pairings | Iniciador P. `{pairingId,initiatorId,responderId,initiatorFingerprint,responderFingerprint,initiatorNonce,contact}`. Contexto admisible y R visible. | 202 con Location exacta a GET del intento y `{pairingId,responderNonce,transcriptDigest,state:"pending"}`. Admitir intento y congelar desafío sin conceder confianza. Un duplicado equivalente mientras aún pueda invocarse POST devuelve el 202 original con Location y mismos nonce/digest. Para resultado terminal bajo permiso residual usar GET, sin abrir otro intento. |
| GET /v1/pairings/{pairingId} | Iniciador P del mismo par, también bajo alcance residual vigente. | 200 `{pairingId,transcriptDigest,state,reasonCode}`. Estados `pending`, `confirmed`, `rejected`, `failed`. Confirmed acredita el commit local R y ambas decisiones conocidas por R. ReasonCode null para pending/confirmed, USER_REJECTED para rejected y PERSISTENCE_FAILED para failed. Expired es estado local al perder la ventana; el servidor deja de emitir consultas cuando perdió P. Distinguir expiración local comprobada de falta de respuesta remota. |
| POST /v1/pairings/{pairingId}/proof | Iniciador P. `{transcriptDigest,decision}`, decision `confirm` o `reject`, con decisión humana local y coincidencia de digest. | 200 mismo esquema de GET. R registra decisión definitiva del actor y efectúa su commit solo tras su propia decisión positiva y la confirmación autenticada. Un duplicado equivalente conserva el resultado atribuible sin nuevo efecto. |

Un intento ajeno o desconocido devuelve 404 indistinguible. Rechazos de acción usan Problem Details, 409 PAIRING_CONFLICT para parámetros incompatibles o cruce suprimido, 409 PAIRING_BUSY para otro intento activo, 410 PAIRING_EXPIRED si la acción no es admisible y aún puede emitirse la respuesta, y 410 QR_INVALID_OR_EXPIRED si el QR no puede ligarse. Errores de TLS pueden cerrar antes de HTTP. Si falla el commit conocido, usar consulta failed con PERSISTENCE_FAILED; una respuesta perdida deja resultado desconocido localmente. No restaurar intentos tras reinicio ni renovar ventanas. Clave lógica por par ordenado, actor y pairingId; propósito y huella de parámetros separados. Ningún 202 o resultado P habilita T. [Matriz de pairing](../evidencias/seguridad/matriz-pairing.md).

### 5.3 Confirmación mínima T

| Elemento | Contrato |
| --- | --- |
| Actor y método | Cualquiera de los dos pares confiables, como iniciador de esta conexión, hace `GET /v1/trust/confirm`. Ruta literal origin-form, sin query ni parámetros. Puede abrirse en ambos sentidos. |
| Precondición | Mismo socket LAN con TLS 1.3 completo, `localdrop-t/1` efectivo y perfil, certificados, pins, confianza durable, vigencia y generación local verificados en cada extremo. La verificación ALPN no basta. Para un T pendiente, esta es la única ruta admisible. |
| Petición | HTTP/1.1, un `Host` con la autoridad efectiva, un `LocalDrop-Version: 1`, límites §14 (1024 B URI, 8 KiB cabeceras). Sin cuerpo, `Content-Length`, `Transfer-Encoding`, `Content-Type`, `Content-Encoding` ni `Expect`. |
| Éxito | `204 No Content` HTTP/1.1 con `LocalDrop-Version: 1` y `Cache-Control: no-store`. Termina en la línea vacía tras las cabeceras, sin `Content-Length`, `Transfer-Encoding`, cuerpo ni trailers. No comunica visibilidad, disponibilidad, recursos ni estado. |
| Presupuesto | I mide el plazo existente de conexión de 5 s desde apertura hasta validar 204 completo. R limita una apertura T pendiente a 5 s desde aceptar TCP hasta completar su salida válida; al alcanzar el límite sin completar, cierra. Guardas y presupuesto son locales, monotónicos y sin renovación. Mantener 8/4 y capacidad de control §14. |
| Rechazo | Falla TLS, ALPN, pin o confianza: cierre antes de HTTP. Si persiste autoridad y el framing permite responder: 400 `INVALID_MESSAGE` (400 `UNSUPPORTED_VERSION` para versión ajena), 405 `METHOD_NOT_ALLOWED` con `Allow: GET` para método incorrecto en la ruta reconocida, 417 `EXPECTATION_FAILED` para `Expect`, 414/431 según §14. Una ruta fuera del perfil P devuelve 404 `NOT_FOUND` si es seguro responder. Otra ruta recibida en T pendiente o pipelining observado: cierre sin entregar cuerpos a negocio. Los errores emitidos usan §14.1 y cierran el intento de gate, sin detalles de confianza ni visibilidad. |
| Efecto y repetición | R confirma tras completar la salida del 204 con guardas vigentes; I confirma tras validar el 204 completo en el mismo socket y revalidar. Una repetición secuencial válida en un socket T confirmado vigente puede devolver otro 204 sin prolongar plazos. Sin turno, S/S*, cambios de confianza ni efecto persistente. |
| Pérdida y cierre | I cierra ante 204 ausente, incompleto o incompatible. R puede haber completado la salida sin que I obtenga confirmación. El transporte no transmite esta evidencia a otro socket. Cualquier apertura posterior autorizada empieza con TLS, ALPN y gate nuevos. |

La primera petición posterior solo se envía tras validar el 204 completo. R no admite una solicitud sensible previa ni acepta pipelining; cierra al observar una petición anticipada y no entrega su cuerpo a casos de uso. Para un par confiable oculto se permite el gate y luego únicamente las rutas que pasan el filtro de §10.1. Se usa una ruta propia porque diagnóstico responde con campos de conectividad y exige visibilidad, y contacto/pairing operan con información y alcances distintos. El 204 autenticado en la conexión efectiva es suficiente para el contrato de aplicación, sin credencial adicional.

Ejemplo de intercambio ilustrativo. En el cable cada línea termina en CRLF y una línea vacía cierra las cabeceras. La autoridad es ficticia.

```http
GET /v1/trust/confirm HTTP/1.1
Host: 22222222-2222-4222-8222-222222222222.localdrop.invalid:45455
LocalDrop-Version: 1

```

```http
HTTP/1.1 204 No Content
LocalDrop-Version: 1
Cache-Control: no-store

```

## 6. Manifiesto inmutable

El emisor obtiene turno, revisa estabilidad de fuentes, calcula SHA-256 del archivo y bloques incrementalmente y persiste referencia antes de solicitar. El receptor recibe el manifiesto autenticado **antes** del consentimiento, valida y muestra el lote completo. Cualquier modificación exige revisión y nueva solicitud con nuevo lote si ya existe manifiesto fijado.

| Campo | Tipo y restricción |
| --- | --- |
| `version` | 1 |
| `batchId`, `senderId`, `recipientId` | UUID de lote e instalaciones vinculadas a identidades autenticadas |
| `blockSize` | 2097152, fijo |
| `totalBytes` | 0–1073741824, exactamente suma de tamaños |
| `files` | Lista ordenada de 1–10 elementos |
| `files[].fileId` | UUID único dentro del lote |
| `files[].ordinal` | 0..cantidad−1, igual a posición en lista |
| `files[].name` | Nombre original autenticado, 1–1024 bytes UTF-8, sin rutas ni controles Unicode C0/C1. Preservar su representación Unicode original. |
| `files[].sizeBytes` | 0–524288000 inclusive |
| `files[].sha256` | SHA-256 de archivo completo, hex 64 |
| `files[].blockHashes` | Lista en orden de índice, exactamente ceil(sizeBytes/2097152) hashes hex 64 |

Rechazar separadores `/`, `\`, NUL, controles C0/C1, `.` y `..`, rutas absolutas y prefijos de unidad. El nombre lógico mostrado queda ligado al `fileId` y nombre original autenticado. El adaptador asigna nombre de destino seguro según restricciones Windows/Android, reservados, Unicode, mayúsculas y colisiones. Si hace falta, solicita otra ubicación autorizada. La referencia privada se conserva aparte. El nombre seguro no cambia JCS. Publicar sin reemplazo y comprobar SAF por proveedor.

`manifestDigest = hex_lower(SHA256(JCS(manifest)))`. JCS según RFC 8785: UTF-8, orden determinista de propiedades, listas conservan orden, sin normalización Unicode; validar duplicados antes de parseo que los descarte. No incluir digest en el propio manifiesto. El wrapper de solicitud contiene ambos. La identidad autenticada y sesión vinculan el digest, que no es por sí mismo firma ni autorización. El receptor recalcula y compara antes de mostrar solicitud. No cambiar orden ni campos durante reanudación.

Ejemplo verificable: archivo de 3 bytes ASCII `abc` y archivo vacío, sin rutas ni datos reales.

```json
{"version":1,"batchId":"33333333-3333-4333-8333-333333333333","senderId":"11111111-1111-4111-8111-111111111111","recipientId":"22222222-2222-4222-8222-222222222222","blockSize":2097152,"totalBytes":3,"files":[{"fileId":"44444444-4444-4444-8444-444444444444","ordinal":0,"name":"abc.txt","sizeBytes":3,"sha256":"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","blockHashes":["ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"]},{"fileId":"66666666-6666-4666-8666-666666666666","ordinal":1,"name":"vacio.txt","sizeBytes":0,"sha256":"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","blockHashes":[]}]}
```

Digest del ejemplo: `a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9`. El fichero `abc` tiene un único bloque corto; el vacío no tiene bloques pero sí inicio, verificación, publicación y confirmación.

Con 521 hashes de bloque, 10 completos y diez nombres de 1024 B, la cota JCS es 61 531 B (§A). El cliente conforme emite la oferta entera en JSON compacto JCS. El receptor puede aceptar otra representación válida dentro de los límites crudo y canónico. Un JSON espaciado o sobreescapado puede superar 256 KiB aun si la forma de emisión conforme cabe. Medir antes de leer y después de canonizar.

## 7. Catálogo de endpoints autenticados

Prefijo `/v1`. `{b}` es batchId, `{a}` attemptId, `{s}` sessionId, `{f}` fileId y `{i}` índice decimal sin signo y sin ceros iniciales. El orden emisor–receptor del manifiesto se mantiene aun si la conexión se inicia en sentido inverso. La resolución de lotes cruzados, digest y actor se fija en §12. Un digest es vinculación al manifiesto, no credencial.

| Método y ruta | Destino / nivel | Propósito / resultado normal |
| --- | --- | --- |
| POST `/batches/{b}/offers` | receptor T | Oferta inicial con manifiesto; 202 pendiente, 200 intento conocido, 409 ocupado. |
| POST `/batches/{b}/resumptions` | receptor T | Continuación manual del mismo manifiesto; 202 validando/pendiente; 409 ocupado o bloqueado. |
| GET `/batches/{b}/attempts/{a}` | receptor T | Consultar decisión y preparación de un intento; 200 estado. |
| POST `/batches/{b}/attempts/{a}/ready` | receptor S | Emisor acredita aceptación conocida y fuente validada; 200 habilitado/resultado reconciliado. |
| PUT `/batches/{b}/sessions/{s}/files/{f}/start` | receptor S | Iniciar archivo actual, incluso vacío; 200 `ready` y offset. |
| PUT `/batches/{b}/sessions/{s}/files/{f}/blocks/{i}` | receptor S | Bloque binario; 200 ACK durable. |
| PUT `/batches/{b}/sessions/{s}/files/{f}/finish` | receptor S | Solicitar verificar/publicar archivo; 202 verificando o 200 confirmado. |
| GET `/batches/{b}/sessions/{s}/files/{f}/receipt` | receptor S / S* | Estado del archivo bajo alcance activo o evidencia de confirmación terminal dentro del mismo intento. |
| POST `/batches/{b}/controls` | cualquiera T/S | Pausa o cancelación vinculada al lote, sesión cuando corresponda; 200 resultado durable o 202 drenando. |
| GET `/batches/{b}/controls/{commandId}` | cualquiera T | Consultar resultado del control conocido; 200 estado. |
| POST `/batches/{b}/resume-requests` | emisor T | Receptor solicita acción humana al emisor; 200 recibido, nunca encola. |
| POST `/batches/{b}/reconcile` | cualquiera T | Consulta mínima autenticada del lote conocido, aceptación previa o marcador terminal; no concede permiso ni entrega lista de recibos. |

**S activo.** Nace del consentimiento durable y se liga a identidades autenticadas, roles, lote y digest, intento, sesión y generación local. Solo habilita el efecto autorizado en la fase vigente y con turno. `accepted` permite lectura delimitada de ese intento y `ready`; el contenido exige `ready` aplicado y archivo iniciado. Termina por suspensión, cancelación, pérdida lógica, revocación, cierre de aplicación o resultado terminal.

**S\* inmediato.** En el commit local exitoso que confirma el último archivo y registra el terminal del lote se retira S de datos y se fija S* de solo lectura para E, mismo par, roles, lote, digest, intento original, sesión y generación. Permite consultar los recibos confirmados de ese intento mediante `GET receipt`, incluidos los del prefijo reconciliado que le corresponde. No ocupa turno. Vence al alcanzar 30 s monotónicos desde el commit; no se reinicia por contacto. Se invalida por reinicio/cierre de la aplicación, pérdida lógica del intento, cambio de generación de autorización, revocación o cancelación incompatible. Una conexión HTTP cerrada normalmente puede sustituirse por otra autenticada T para consultar S* si la sesión lógica exacta sigue vigente, el ámbito se verifica de nuevo y el plazo no venció. Un fallo que suspenda o invalide la sesión lógica retira S* aun antes del plazo.

**Evidencia terminal.** Los recibos y el commit terminal sobreviven al permiso de lectura. Si S* se pierde o vence, se usa §11 con vigencias locales, nueva conexión TLS, consentimiento y sesión. Una continuación de solo recibos concluye por `ready completed` sin crear un S* nuevo ni renovar los 30 s originales. Su resultado detallado se entrega únicamente como respuesta del efecto admitido en el alcance de ese consentimiento. Si se pierde esa respuesta, una prueba duradera ya verificada de todos los recibos y del resultado terminal receptor permite concluir localmente. Si falta evidencia suficiente, se requiere nueva conciliación manual dentro de la ventana original o se conserva el resultado no confirmado. Las rutas existentes no listan archivos ni historial, no exponen rutas locales y no habilitan cola remota.

### 7.1. Esquemas comunes y estados

Todos los POST/PUT JSON tienen campos exactos descritos a continuación; `{}` únicamente si se indica. Respuestas exitosas no contienen textos libres del sistema operativo. Estados de red se distinguen de estados de dominio: `pending`, `validating`, `accepted`, `ready`, `verifying`, `confirmed`, `rejected`, `expired`, `cancelled`, `interrupted`, `failed`, `indeterminate`, `completed`. `accepted` significa consentimiento durable, no recepción completa. `ready` habilita fase de datos; `confirmed` se refiere a archivo; `completed` exige todos los recibos. `busy` es código de conflicto, no una operación remota en cola. Estado `indeterminate` en respuesta debe distinguir `TIME_UNCERTAIN` (vigencia) de `PUBLICATION_UNCERTAIN` (resultado). No confundirlos con terminal `no confirmada` del emisor.

`attemptId` lo genera el solicitante. Un intento nuevo requiere acción explícita y un UUID nuevo; tras ocupado conserva lote y digest. Repetir la misma clave y huella consulta el mismo intento con su alcance vigente; una variante incompatible da 409. Consultar primero las barreras terminales. No se restaura una sesión al reiniciar.

## 8. Oferta inicial, consentimiento y preparación

### 8.1. Solicitud inicial

`POST /v1/batches/{b}/offers`, cuerpo exacto `{attemptId,manifestDigest,manifest}`. Validar el envelope acotado, vincular roles, lote y digest y consultar primero las barreras de §10–12. Arbitrar turno y registrar intento indivisiblemente o responder `409 PEER_BUSY`. Con el turno adquirido, comprobar manifiesto, destino, contexto, reserva y espacio antes de presentar un único diálogo del lote completo. `202 validating` puede preceder a esas comprobaciones. Resultado de destino/capacidad insuficiente rechaza sin diálogo ni permiso. El consentimiento pendiente no es recuperable.

Respuesta 202:

```json
{"attemptId":"77777777-7777-4777-8777-777777777777","state":"pending","decisionRemainingSec":60}
```

Consultar GET del intento cada 1 s con una sola petición en vuelo. `Location` del 202 señala ese GET. Una consulta o un contacto válido no prorroga vencimientos. Un intento repetido no duplica el diálogo. Sin respuesta de aceptación, E no envía contenido y aplica §11 cuando corresponda.

Aceptación: en una transacción persistir consentimiento, identidades, manifiesto, destino, reserva, contexto offset cero y evidencia inicial local antes de exponer respuesta. GET devuelve:

```json
{"attemptId":"77777777-7777-4777-8777-777777777777","state":"accepted","sessionId":"88888888-8888-4888-8888-888888888888","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","confirmedFiles":[],"currentFileId":"44444444-4444-4444-8444-444444444444","durableOffset":0}
```

Rechazo humano y expiración del diálogo se consultan con 200 y su variante de §B.3. La vigilancia de §13 cubre `validating` y `pending` y cesa al commit de aceptación. Si se pierde la negociación antes del consentimiento, cerrar y liberar sin permiso. Si se perdió una aceptación durable, la sesión lógica puede resultar invalidada y solo se recupera por §11; una conexión HTTP individual que se cierra normalmente no prueba esa pérdida.

### 8.2. Ready y sesión

`POST .../attempts/{a}/ready` recibe `{sessionId,manifestDigest}`. E persiste aceptación conocida, verifica recibos autorizados y valida tamaño, SHA-256 y estabilidad de toda fuente pendiente. R revalida fase, identidad, turno, capacidad, sesión, vigencias y cancelación. `200 {state:"ready",sessionId,manifestDigest}` habilita `start`. Si todos los recibos están probados y no se carga contenido, R resuelve la conciliación con `200 {state:"completed",manifestDigest,receipts:[...]}` dentro del alcance admitido. El efecto no concede otra ventana. Aplicar §7 si se pierde esa respuesta y §12 al repetir.

```mermaid
sequenceDiagram
  participant E as Emisor
  participant R as Receptor
  participant U as Usuario receptor
  Note over E,R: TLS bilateral, pins, confianza y ALPN T en socket efectivo
  E->>R: GET trust/confirm
  R-->>E: 204 completo en el mismo socket
  E->>R: POST offers tras validar 204
  alt Receptor ocupado
    R-->>E: 409 busy, esperar acción explícita
  else Admisión del intento
    R-->>E: 202 validating o pending y monitor
    R->>R: Validar manifiesto, espacio y reserva
    Note over E,R: Solo una validación exitosa permite presentar el diálogo
    R->>U: Mostrar manifiesto completo
    E->>R: GET attempts, sondeo representativo
    R-->>E: 200 pending
    alt Rechazo o expiración
      R->>R: Resolver decisión sin permiso
      E->>R: GET attempts
      R-->>E: 200 rejected o expired
    else Aceptación
      U-->>R: Aceptar
      R->>R: Commit del consentimiento y offset cero
      E->>R: GET attempts
      R-->>E: 200 accepted y sesión nueva
      E->>R: POST ready tras registrar aceptación
      R-->>E: 200 ready, puede solicitar start
    end
  end
```

## 9. Contrato de archivos y bloques

### 9.1. Start

`PUT .../files/{f}/start` JSON `{manifestDigest}`. Resolver primero si ya se inició o confirmó con esta autorización. Un inicio nuevo exige S, `ready`, archivo actual, orden, capacidad y destino; crea o reabre su temporal atribuible y registra `started` incluso para un archivo vacío. Responde `200 {fileId,state:"ready",durableOffset}`. La repetición antes de confirmar devuelve el offset durable actual sin truncar, recrear referencias ni reiniciar plazos. Un efecto previamente confirmado se consulta por `GET receipt`; un PUT repetido puede devolver su `Receipt` si conserva S vigente y derecho de lectura, o `409 INVALID_PHASE` si conserva S pero el efecto no es elegible. Sin S, `409 SESSION_INVALID` para el actor que conoce el lote.

Para ordinal superior a cero, exigir `LocalDrop-Previous-Receipt` con el `fileId` del elemento anterior, también al continuar. E verifica realmente el recibo durable previo antes de enviar la petición. La cabecera declara esa comprobación; R exige orden y su propia evidencia durable. El ID de archivo se conoce desde el manifiesto y carece de valor como prueba criptográfica de recepción. Para ordinal cero se omite.

### 9.2. Segmentación

B = 2097152; N = tamaño autorizado; k = ceil(N/B), k=0 si N=0. Índice i válido si 0≤i<k. Offset=i×B; longitud=min(B,N−offset). El offset durable es múltiplo de B o N exacto. No enviar bloques para N=0. Un bloque lógico en vuelo; fragmentos I/O candidatos 64 KiB, espera de productor y límites también en buffers nativos/HTTP. No cargar archivo completo ni usar base64.

`PUT .../blocks/{i}`:

| Cabecera | Valor |
| --- | --- |
| Content-Type | application/octet-stream |
| Content-Length | longitud exacta calculada, 1..2097152 |
| LocalDrop-Version | 1 |
| LocalDrop-Manifest-Digest | digest esperado |
| LocalDrop-Offset | offset decimal canónico |
| LocalDrop-Block-SHA256 | hash hex esperado de ese índice |

Cuerpo: bytes originales del bloque. Para `abc`, i=0, N=3, longitud 3, offset 0 y SHA-256 de §6. El manifiesto autenticado es la autoridad. Validar fase, generación, encabezados y correspondencia antes de leer; consumir con backpressure y validar bytes completos. Los fragmentos de lectura de 64 KiB son candidatos, no unidades de protocolo. Fallos de framing se cierran según §3; un bloque nuevo con fallo de integridad aplica RF-15.

ACK 200:

```json
{"fileId":"44444444-4444-4444-8444-444444444444","blockIndex":0,"durableOffset":3,"blockSha256":"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","result":"committed"}
```

`result` es `committed` o `already_committed`; `durableOffset` del ACK es el fin de ese bloque, incluso al repetir uno anterior. E comprueba identidad de archivo, digest, índice, hash y offset; no rebaja ni salta progreso por un ACK repetido. La recuperación manual obtiene el checkpoint vigente de R. Un ACK ausente con resultado incierto suspende; el cliente no reenvía automáticamente ni se apoya en que PUT es idempotente a nivel HTTP.

| Caso | Resultado y efecto |
| --- | --- |
| Bloque nuevo correcto del archivo iniciado | Validar → escritura atribuible → sincronizar bytes → commit durable condicionado al checkpoint y generación → comprobar permiso vigente de salida → ACK. Staging privado acotado puede preceder a la verificación final del bloque sin adelantar checkpoint. |
| Bloque nuevo corrupto comprobado | 422 `HASH_MISMATCH`. Aplicar RF-15, invalidar parcial, preservar archivos confirmados y detener el resto. |
| Duplicado de bloque durable equivalente en sesión vigente | Leer y verificar longitud y hash del cuerpo, comprobar referencia durable y devolver `already_committed` sin reescritura. |
| Duplicado incompatible | 409 `IDEMPOTENCY_CONFLICT`. Preservar el prefijo mientras no haya evidencia de corrupción real. Una discrepancia en la petición no demuestra corrupción del temporal. |
| Prefijo durable realmente corrupto | 422 `PREFIX_CORRUPT`, invalidar recuperación, limpiar parcial atribuible y detener según RF-15/RN-15. |
| Otro bloque lógico en vuelo o índice futuro | 409 `INVALID_PHASE` o `OFFSET_MISMATCH` respectivamente, sin segundo efecto. |
| Generación o sesión anterior | 409 `SESSION_INVALID` si el actor puede conocer el lote; en otro caso 404. Sin I/O, checkpoint ni ACK. |

Un `Content-Length` que no coincide con el bloque pero no excede el máximo da 422 `INVALID_LENGTH`; mayor que el máximo da 413. Offset declarado inválido y hash declarado distinto para bloque nuevo se rechazan con 422 antes de escribir. Ante desconexión, si el commit ya ocurrió, retenerlo y conciliar manualmente. Cancelación y pausa bloquean efectos nuevos y drenan bajo la barrera del coordinador.

### 9.3. Finish y confirmación

`PUT .../files/{f}/finish` recibe `{manifestDigest}`. Bajo S, resolver primero la finalización registrada del archivo solicitado. Si verificando, 202 con `Location` al recibo. Si confirmado, devolver el recibo durable mientras el alcance S autoriza el PUT. Para empezar un efecto nuevo, exigir archivo actual en `started` y offset N, incluso N=0. Iniciar verificación por stream, impedir un segundo journal o publicación y resolver PREPARED/PUBLISHED/CONFIRMED. Solo tamaño/hash correctos, publicación sin reemplazo y commit atribuible permiten 200 confirmado. Los fallos o cancelación devuelven Problem Details en acciones y se consultan con las variantes de §B.2. Al resolver un terminal durable, actualizar también el resultado atribuible del intento para permitir una consulta mínima después de retirar S.

```json
{"fileId":"44444444-4444-4444-8444-444444444444","state":"confirmed","sizeBytes":3,"sha256":"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","batchComplete":false}
```

`GET receipt` devuelve estado de §B.2 bajo S o S* de §7. `verifying`, `failed`, `cancelled` e `indeterminate` requieren que todavía exista el alcance activo de consulta; S* solo devuelve recibos confirmados. Si un fallo o cancelación ya retiró S, el actor original consulta `GET attempts` con T para conocer el terminal mínimo, o `reconcile` para comunicar cancelación. La mutación con sesión invalidada recibe Problem Details. Un archivo anterior permanece consultable con alcance vigente aunque haya avanzado el ordinal. `batchComplete` es un hecho inmutable del momento del commit de ese recibo; solo el recibo que completa el lote lo lleva a `true`. No se reescribe en respuestas repetidas. E declara éxito tras verificar todos los recibos. Un 202, un ACK, 100 % de bytes o cierre TCP carecen de valor como confirmación final. Resolver cancelación contra publicación por journal; conservar archivos ya confirmados y no iniciar otros tras un terminal incompatible.

```mermaid
sequenceDiagram
  participant E as Emisor
  participant R as Receptor
  participant P as Archivos y SQLite
  Note over E,R: Gate confirmado en socket efectivo y S vigente
  E->>R: PUT start del archivo actual
  R-->>E: 200 ready y offset
  loop Bloques pendientes, ninguno si vacío
    E->>R: PUT bloque
    R->>P: Verificar, escribir, sincronizar y hacer commit
    P-->>R: Checkpoint durable
    R-->>E: ACK tras comprobar alcance de salida
  end
  E->>R: PUT finish, exige archivo iniciado
  opt Verificación en curso
    R-->>E: 202 verifying y monitor
    E->>R: GET receipt, sondeo representativo
  end
  R->>P: Verificar, publicar y confirmar si procede
  alt Éxito durable
    P-->>R: Recibo registrado
    alt Confirmación recibida
      R-->>E: 200 confirmed
      E->>E: Verificar antes de avanzar o concluir
    else Pérdida de confirmación
      E->>E: Retener incertidumbre y aplicar alcance S o S* y continuación
    end
  else Fallo, cancelación o publicación indeterminada
    R-->>E: Problem Details para mutación o estado de consulta
    E->>E: No iniciar el siguiente archivo
  end
```

## 10. Control, cancelación, pausa y petición desde receptor

### 10.1. Mandos y visibilidad

`POST /v1/batches/{b}/controls` recibe `{commandId,manifestDigest,action,sessionId}`. `pause` exige sesión activa y alcance S del lote. Para `cancel`, enviar la sesión activa si se conoce. `null` identifica cancelación del lote sin sesión conocida, incluyendo suspendido, pendiente y oferta en tránsito. La cancelación es definitiva para el lote y un permiso tardío no prevalece. Los controles usan conexión autenticada independiente del cuerpo de datos.

Resolver identidad, roles, lote, digest, actor y marcador antes de aplicar visibilidad. Mientras está oculto, el equipo bloquea P, anuncio, QR, emparejamiento, ofertas, continuaciones nuevas y diagnósticos/consultas generales. Conserva las operaciones activas y, sin adquirir otro turno, admite `POST controls` de cancelación atribuible, `GET controls` de ese mando y `POST reconcile` limitado a comunicar cancelación de una operación conocida. Esta excepción funciona en ambos sentidos. El par conoce un marcador solo si su identidad y roles coinciden. No se crean marcadores anticipados de operaciones desconocidas mientras el receptor está oculto. Una continuación nueva que encuentra cancelación recibe su rechazo terminal atribuible antes del filtro de visibilidad, sin diálogo, datos ni recibos detallados. La misma precedencia aplica a `resume-requests` si encuentra cancelación.

`202 {commandId,state:"draining"}` indica admisión, con `Location` hacia GET del mando. Cerrar admisión de datos, drenar los efectos ya admitidos y resolver el journal antes de liberar el turno. GET exige `LocalDrop-Manifest-Digest` y actor original. El resultado exitoso es `200 {commandId,state,cleanup}`, con `state` en `paused|cancelled|completed` y `cleanup` en `local_done|local_pending`. `completed` conserva un éxito previo y usa `local_done`. En pausa, `local_done` solo indica cierre/drenaje y conservación del prefijo. En cancelación, `local_pending` exige marcador durable y limpieza atribuible pendiente. Un fallo persistente al drenar es consulta `200 {commandId,state:"failed",reasonCode}` si existe resultado registrable. Si la mutación falla, responder Problem Details o cerrar si el estado sigue incierto. El fallo de persistencia no acredita cancelación remota.

Al cancelar offline, persistir marcador e invalidar permisos localmente antes de limpiar. Al siguiente contacto autenticado admisible, `reconcile` devuelve `200 cancelled` con `BATCH_CANCELLED` como razón; una acción de nueva oferta, continuación o solicitud de reanudación contra ese marcador recibe 410. Tras recibir evidencia atribuible, el otro extremo invalida y limpia su parcial. Confirmados se conservan. Si se pierde notificación, aplicar reconciliación o limpieza local al comprobar expiración; RF-07 y RN-16 siguen vigentes. La cancelación local, el conocimiento remoto y la limpieza remota son hechos separados.

### 10.2. Barrera anticipada para oferta en tránsito

Para una operación de entrada sin registro, `POST controls` puede admitir `cancel` con `sessionId:null` solo desde T, con R visible, el par autenticado actuando como E y lote y digest bien formados. Los roles se derivan de esa dirección, después de resolver los registros existentes según §12. Cada marcador guarda clave lógica ordenada, digest fijo, actor, commandId, huella canónica de parámetros, razón terminal y resultado durable mínimo. No reserva contenidos, consentimiento, contexto de recuperación ni turno. No contiene nombres, manifiesto completo, rutas o tokens.

El presupuesto dedicado inicial del marcador anticipado es **10 por identidad emisora y 128 por dispositivo**. Contar registros anticipados y barreras de origen anticipado aunque se compacten; el rechazo de nuevas reservas con `409 MARKER_QUOTA` preserva barreras existentes. Las cancelaciones de operaciones ya admitidas usan su reserva de resultados, separada de ese presupuesto. Compactar exige una barrera durable equivalente y conserva el cargo de cupo en el MVP. El registro nunca se libera por TTL, borrado del historial, reinicio o revocación. Una política futura de liberación requiere demostrar que la clave ya no puede reutilizarse y obtener revisión humana. Si se alcanza el cupo sin nueva capacidad, se mantiene cancelación local y se informa incertidumbre remota. Un fallo del commit devuelve 500 o resultado desconocido si se perdió la respuesta; E conserva su propio terminal y jamás envía contenido por una aceptación tardía.

La oferta y el marcado se serializan con la admisión y el commit de consentimiento. Si la barrera confirma primero, una oferta coincidente devuelve `410 BATCH_CANCELLED` sin mostrar diálogo; digest distinto en la misma clave devuelve `409 IDEMPOTENCY_CONFLICT`. Si la oferta ya se registró, el mando cierra el diálogo y bloquea una aceptación aún no confirmada, o invalida el permiso previamente confirmado y drena. Tras reinicio se reconstruye la barrera antes de abrir admisiones. Si el receptor todavía desconoce la cancelación, puede haber visto un diálogo; la aplicación solo comunica la evidencia que posee.

### 10.3. Petición de reanudación

`POST /v1/batches/{b}/resume-requests` es R → E con T, `{commandId,manifestDigest}`. Requiere operación suspendida original, vigencia comprobable y admisión visible, salvo devolver el marcador de cancelación conocido. `200 {commandId,state:"received"}` acredita que se registró y presentó la petición, sin adquirir turno, encolar ni enviar. Un duplicado equivalente devuelve el mismo resultado dentro del alcance vigente, sin otra notificación. Si el emisor decide continuar, encola manualmente al final. Sin reintentos automáticos.

## 11. Continuación manual y reconciliación

### 11.1. Evidencia mínima y autorización

**Consulta mínima.** `POST /v1/batches/{b}/reconcile` recibe `{manifestDigest,commandId}`. T sobre operación propia conocida. Devuelve `200 {state,priorAcceptance,reasonCode}`, con `state` en `known|cancelled|expired|rejected|indeterminate`, aceptación conocida booleana o null y código estable o null. `known` usa razón null; `cancelled`, `BATCH_CANCELLED`; `expired`, `RECOVERY_EXPIRED` o `TERMINAL_RECEIPT_EXPIRED` según alcance; `rejected`, `USER_REJECTED`; `indeterminate`, `TIME_UNCERTAIN` o `PUBLICATION_UNCERTAIN`. No devuelve recibos, offsets, manifiesto ni sesión. El actor ajeno o recurso desconocido obtiene 404 indistinguible. Si nunca se autorizó y no hay terminal, solo cabe una oferta inicial nueva; si hay marcador terminal, aplicar las barreras de §12. Distinguir aceptación previa de evidencia temporal local suficiente.

**Continuación.** `POST .../resumptions` recibe `{attemptId,manifestDigest}` con mismo lote, mismo manifiesto y E manualmente al final de FIFO. Nueva conexión TLS bilateral. E verifica vínculo original y vigencia local; R adquiere turno, valida sus plazos, marcadores y capacidad. Si va a quedar contenido, R verifica el prefijo y trunca cola no durable antes de presentar nuevo consentimiento. Si R ya completó satisfactoriamente, solo puede adquirir turno de conciliación de evidencia bajo §11.3, conservando su estado terminal. Rechazo definitivo o corrupción invalida recuperación aplicable; una desconexión de negociación conserva contexto válido sin renovar.

**Orden y fuentes.** Tras validar evidencia receptora y persistir nuevo consentimiento, el GET autorizado de intento devuelve `accepted`, sesión nueva, digest, `confirmedFiles` como prefijo ordenado de recibos, `currentFileId` y `durableOffset`. Ambos últimos son null solo si todos están confirmados. E verifica atribución al par, lote, digest, ID, orden, tamaño, SHA-256 y evidencia de guardado de cada recibo. Para un archivo así confirmado se prescinde del original, aunque se haya borrado, modificado o perdido acceso. No se requiere releer, reseleccionar ni retransmitirlo. Las afirmaciones sin evidencia autorizada no eximen nada. Para toda fuente pendiente o parcial, demostrar acceso, estabilidad, tamaño y SHA-256, con reselección idéntica si procede. Se pueden preparar de antemano fuentes ya inequívocamente pendientes. Después de leer recibos autorizados se determina la lista definitiva, se comprueba estabilidad de lo prevalidado y se verifica cualquier fuente pendiente aún necesaria. Ante cambios o inaccesibilidad sin alternativa idéntica, bloquear `ready` y no transmitir. No exigir acceso para decidir si existe un recibo. Si todo está confirmado, `ready` concilia y E persiste el resultado con cero contenido y cero reaperturas de fuente.

Ambos extremos revalidan vigencia en turno y antes del primer efecto, incluidos `ready` y la conciliación sin carga; no se transmite antes de que `ready` habilite datos. El offset validado pertenece al primer archivo aún no confirmado, puede ser 0 y nunca salta bloques. Un resultado final sin prueba suficiente y sin recuperación elegible queda no confirmado.

### 11.2. Política temporal RN-16

Cada extremo comprueba su contexto con reloj civil local UTC, monotónico para intervalos en ejecución. Suspensión fiable → vencimiento exacto +24h; abrupta sin instante → última actividad durable válida +24h, mostrar estimado y posible reducción. Inconsistencia detectable o ausencia de evidencia → `TIME_UNCERTAIN`, no autorizar continuación, conservar parcial privado dentro de 10 contextos y 1 GiB, ofrecer cancelación. Retención puede superar 24h, incluso indefinidamente; no equivale a permiso. Al comprobar vigencia usar mismo vencimiento; si expiró, limpiar. Sin NTP, reloj remoto ni reconstrucción avanzada. El heartbeat es local (30 s candidato), no endpoint ni anuncio de red. Checkpoint/avance válido puede sustituir muestra. Fallos de commit no renuevan evidencia. No renovar por reinicios, cola, sondeos, negociación, intento fallido ni consentimiento nuevo aislado. Solo reanudación efectiva durable seguida de suspensión crea otro plazo. El primer avance durable puede ser checkpoint, progreso receptor conocido o verificación registrada de archivo vacío; reconciliar solo recibos no crea ventana.

### 11.3. Evidencia terminal del receptor

En la transición durable que confirma el último archivo, R registra atómicamente éxito local, vínculo del lote y sus recibos, instante UTC local del commit terminal y vencimiento fijo igual a ese instante +24 h. El mismo commit arma los 30 s monotónicos de S* mientras sigue el proceso. La ventana UTC autoriza solo conciliación de evidencia. Finaliza en `ahora ≥ vencimiento`; se aplica comprobación local simplificada y se bloquea si es indeterminada. Si falta un reloj fiable al confirmar, conservar resultado y evidencia, bloquear conciliación detallada y preservar la referencia original. Solo una referencia durable fiable del mismo commit permite comprobar el plazo, nunca hora del par ni fecha de reapertura. No crear otra ventana por negociar, aceptar, consultar, cancelar tarde o resolver `ready completed`.

E debe disponer de su propia vigencia local de recuperación conforme a RN-16. R terminal verifica su ventana de evidencia. Si un vencimiento previo aplicable ya expiró, la ventana terminal no lo sustituye. Si se admite, el turno efímero de conciliación no reabre la operación receptora y no permite inicio ni PUT de contenido. Un terminal confirmado se conserva incluso si el recibo desaparece del historial visible.

Reservar espacio para evidencia detallada antes del consentimiento según §14. Retener solo recibos y datos atribuibles necesarios mientras pueda conciliarse. Ante vigencia indeterminada, mantener privados los registros ya reservados, agotar admisión adicional antes que sobrepasar la reserva y permitir cancelación donde corresponda sin transformar el éxito ya guardado. Al comprobar expiración o invalidez, retirar elegibilidad y compactar recibos detallados que ya no se necesiten para otros efectos atribuibles, sin tocar archivos ni resultados. Preservar marcador mínimo durable de la clave, digest y resultado para impedir reactivación aunque se borre el historial. Su eliminación exige una barrera equivalente comprobada; dimensionamiento físico, compactación y prueba de agotamiento quedan para persistencia y seguridad.

```mermaid
sequenceDiagram
  participant E as Emisor
  participant R as Receptor
  participant U as Usuario receptor
  E->>E: Acción manual, FIFO, turno y vigencia local
  Note over E,R: Nueva conexión TLS bilateral con ALPN T y guardas locales
  E->>R: GET trust/confirm
  R-->>E: 204 completo en el mismo socket
  E->>R: POST resumptions tras validar 204
  alt Receptor ocupado o solicitud inelegible
    R-->>E: Rechazo de acción, sin diálogo
  else Admisión
    R-->>E: 202 y monitor del intento
    R->>R: Validar prefijo o evidencia terminal y plazo local
    R->>U: Nuevo consentimiento
    alt Rechazo o expiración
      E->>R: GET attempts
      R-->>E: 200 rejected o expired
    else Aceptación
      U-->>R: Autorizar
      R->>R: Commit del consentimiento y vincular nueva sesión
      E->>R: GET attempts, sondeo representativo
      R-->>E: 200 accepted con evidencia autorizada
      E->>E: Verificar recibos y solo fuentes pendientes
      E->>R: POST ready
      alt Queda contenido y vigencias comprobadas
        R-->>E: 200 ready
        E->>R: Start y bloques pendientes desde offset
      else Todos los recibos verificados
        R-->>E: 200 completed bajo alcance autorizado
        E->>E: Registrar sin carga ni renovar plazo
      end
    end
  end
```

## 12. Idempotencia y carreras

**Clave de lote.** (identidad autenticada de E, identidad autenticada de R, batchId). El digest queda fijado al registrar un intento, oferta validada o barrera. En rutas de dirección fija los roles se deducen de la ruta. En control/reconciliación bilateral, buscar entre las dos claves ordenadas del par autenticado y seleccionar solo la coincidencia exacta de digest. Un `sessionId` no nulo debe corresponder a la misma operación y fase. Si no hay coincidencia y ambas direcciones existen, responder conflicto genérico al actor propietario sin elegir una. Si existe la dirección E remoto → R local con digest diferente, el `cancel` anticipado no crea otro lote. Si solo existe la dirección inversa y su digest difiere, el caso autorizado de cancelación anticipada puede reservar únicamente E remoto → R local. Las demás acciones sin coincidencia se rechazan, con 409 solo si la dirección y pertenencia son demostrables, o 404 indistinguible. Una ambigüedad de coincidencia múltiple se rechaza antes de ejecutar efectos.

**Repetición.** Separar clave de búsqueda, tipo y huella de parámetros, y resultado registrado, estado actual y permiso de lectura. Comparar SHA-256 del JCS del objeto validado más tipo, identificadores de ruta y cabeceras semánticas aplicables en una estructura tipada. El digest no es parte variable de la clave de lote. Igual clave con distinta huella o propósito da 409; la repetición equivalente se atiende únicamente dentro de la autorización actual. Los scopes S y S* deciden qué evidencia puede salir y deben revalidarse antes de enviarla.

| Efecto | Clave sin parámetros | Repetición y persistencia |
| --- | --- | --- |
| Oferta / continuación | Operación + actor solicitante + attemptId | Igual huella devuelve variante del intento. El propósito pertenece a la huella. Ocupado persiste solo la barrera de ese intento, sin permiso ni cola. UUID nuevo tras acción explícita. |
| Ready | Operación + attemptId | sessionId y digest forman parámetros. Consultar efecto ya admitido sin reiniciar reloj. Tras terminal, no restaurar S ni repetir un resultado detallado fuera de alcance. |
| Start | Operación + sesión + archivo | Consultar el inicio previo y la evidencia permitida. Sin truncado, reutilización de plazo o nueva referencia. |
| Bloque | Operación + sesión + archivo + índice | Offset, longitud, hash y cuerpo verificado son parámetros. Duplicado sin reescritura; §9.2. |
| Finish | Operación + archivo | Evidencia del journal y manifiesto fijo, guardas de sesión y generación para una solicitud nueva. Tras otra generación solo consultar evidencia de la operación dentro de su permiso. |
| Mando / petición de reanudación / reconcile | Operación + actor autenticado + commandId | El tipo y parámetros pertenecen a la huella. Mando repite resultado vigente; petición evita otra notificación; reconcile devuelve estado mínimo actual y no repite ningún efecto remoto. |

Conservar barreras de intentos y comandos mientras puedan recrear diálogo, notificación, efecto o permiso. Un registro de ocupado puede compactarse a la huella y resultado mínimo. El historial borrable es una proyección. Marcadores terminales y cancelación prevalecen sobre el alta de efectos tardíos. Ninguna compactación permite reabrir una clave terminal. Si falta capacidad para asegurar la barrera, negar nueva admisión. Reinicio reconstruye marcadores, recibos y checkpoints, y retira S/S*. Los resultados tardíos carecen de autoridad sobre la generación nueva. Serializar salida y efectos durables sin bloquear el coordinador durante I/O.

### 12.1 Corte de credencial

Las guardas de certificado y versión de confianza aplican incluso a una conexión abierta o reutilizada. El vencimiento bloquea nuevas admisiones, revoca P/T/S/S* aplicables y cierra el canal. Drenar según [seguridad §9.1](seguridad.md#91-barreras-de-revocación-y-expiración), conservar checkpoints y confirmados, resolver publicación irreversible con journal y suprimir ACK y recibos aún no emitidos. La revocación voluntaria se arbitra antes de admisión y se rechaza con operación activa del mismo par. Ninguna credencial nueva hereda alcance, recibos restringidos o recuperación. El gate T se invalida junto con el contexto correspondiente. Los mandos conocidos conservan su excepción de visibilidad, con gate T propio en cada conexión.

## 13. Tiempos de espera ratificados como línea base y eventos de referencia

La autoridad local compara límites antes de admitir decisiones. En empate exacto vence el plazo duro; un efecto ya admitido con vigencia se resuelve bajo §12 y nunca da permiso a una nueva fase por sí solo. Medir intervalos de ejecución con reloj monotónico de cada extremo. Las fechas UTC persistidas se verifican con la política de §11.

| Temporizador / valor | Autoridad, fase e inicio | Reinicio permitido y desactivación | Reloj, expiración y efecto |
| --- | --- | --- | --- |
| Conexión / 5 s | I desde apertura hasta canal P utilizable o confirmación T completa; R desde aceptar TCP hasta completar el 204 si T | Solo nueva apertura legítima; termina con canal válido o cierre | Monotónico; ≥5 s aborta apertura incompleta. |
| Decisión / 60 s | R; desde presentación válida del diálogo | Ninguno; termina con resolución durable o cancelación | Monotónico; a ≥60 s vence el consentimiento no confirmado. |
| Primer/siguiente start / 30 s | R; desde aceptación durable, incluida continuación, o confirmación durable anterior | Cada nuevo archivo arma su propio valor; termina con admisión de start, conciliación sin carga completada o salida de fase | Monotónico; ≥30 s impide iniciar. Reconciliar contexto si el resultado es recuperable. |
| Inactividad de transmisión / 30 s | Cada rol, fase activa; desde inicio o último avance real observable | Solo bytes de cuerpo procesados u otro avance verificable de I/O, verificación o checkpoint de esa fase; cesa al salir | Monotónico; ≥30 s sin avance suspende si el contexto es válido. Sondeo y keepalive no cuentan. |
| Poll / 1 s | Solicitante, mientras espera intento/finish/control; intervalo entre inicios representativos | No solapar. Si la consulta previa dura más, esperar su resolución; termina con resultado conocido o salida del alcance | Monotónico; siguiente consulta no antes de 1 s. No prorroga otro plazo. |
| Vigilancia / 5 s | R durante validating/pending; desde admisión o último contacto con petición válida de ese intento | Contacto válido reinicia durante la fase. Una consulta válida ya admitida aún en vuelo impide declarar ausencia; al resolverla, evaluar el intervalo desde el último evento de contacto válido. Desarmar al commit de aceptación o al terminar la negociación | Monotónico; ≥5 s sin contacto ni sondeo válido admitido en vuelo produce pérdida de negociación. Un GET incompleto o no autorizado no cuenta. |
| Validación receptora / 30 s sin avance | R desde inicio de validación previa al diálogo | Solo avance verificable; termina al presentar, fallar, cancelar o cerrar | Monotónico; ≥30 s sin avance termina esa validación. El diálogo conserva su propio plazo. |
| Lectura S* / 30 s | R desde commit terminal exitoso del intento original | Ninguno; cesa igualmente al invalidar el permiso | Monotónico; ≥30 s retira lectura inmediata. |
| QR / 120 s | Generador desde creación | Ninguno; invalidación conforme §5 | Monotónico; ≥120 s rechaza. |
| UDP / 3, 10 y 15 s | Anunciante y observador; desde disponibilidad, recepción o anuncio | Recepción válida renueva solo TTL del endpoint; ocultación o pérdida de interfaz retiran disponibilidad propia | Monotónico; 3 s cadencia, 10 s objetivo de ensayo, ≥15 s expira presencia. |
| Recuperación RN-16 / 24 h | Cada extremo, desde suspensión fiable o evidencia durable para estimación | Solo otra suspensión tras reanudación efectiva; §11.2 | UTC local; ≥vencimiento invalida. Indeterminación bloquea. |
| Evidencia terminal / 24 h | R, desde commit terminal exitoso | Ninguno; revocación o invalidez bloquean la lectura | UTC local; ≥vencimiento cierra conciliación detallada. Indeterminación bloquea con reserva privada. |

Preparar antes de solicitar las fuentes inequívocamente pendientes y conservar referencia estable. Tras leer recibos autorizados se valida lo que quede pendiente y la estabilidad de lo prevalidado. Releer 500 MiB en 30 s exige aproximadamente 16,67 MiB/s solo de lectura, antes de hash y demás operaciones; es cálculo, no medición. Ninguna comprobación tardía amplía los 30 s. Definir en el adaptador presupuestos propios aún no cuantificados de I/O, lectura de cabeceras, escritura, socket y cierre. La admisión reservada de control debe seguir progresando si una consulta espera I/O. Los 30 s del heartbeat local son investigación, sin efecto en estos plazos. La transferencia que progresa carece de timeout total.

## 14. Límites, validación y errores

| Límite | Valor | Estado |
| --- | --- | --- |
| Archivo, lote, cantidad | 524288000 B, 1073741824 B, 10 | SDD obligatorio |
| Cola local, activa | 10 pendientes, 1 operación | SDD obligatorio |
| Contextos suspendidos, parciales | 10, 1073741824 B | SDD obligatorio; reservas de activa y retención cuentan |
| Bloque / en vuelo | 2097152 B / 1 | Arquitectura ratificada |
| UDP / QR | 1024 B cada uno | Ratificado como línea base |
| Manifiesto canónico / wrapper oferta | 64 KiB / 256 KiB | Ratificado como línea base |
| JSON control, respuesta (incluye hasta 10 recibos) | 16 KiB | Ratificado como línea base; pairing y gate según §5 |
| Cabeceras / URI | 8 KiB agregados / 1024 B | Ratificado como línea base; comprobar adaptador |
| Nombre dispositivo / archivo | 64 / 1024 bytes UTF-8 | Nombre de archivo ampliado por decisión API-01 |
| Caché presencia | 128 instalaciones, 4 endpoints cada una | Ratificado como línea base; eliminar entradas de presencia no confiable por antigüedad, no confianza |
| QR en memoria | 4 registros vigentes | Ratificado como línea base; al superar límite rechazar generación nueva hasta liberar, no invalidar silenciosamente QR aún vigente |
| Conexiones HTTPS / por origen | 8 / 4 | Ratificado como línea base; reservar capacidad para control autenticado durante carga, no segundo turno |
| Contacto público / origen | 10 peticiones por 10 s; 40 globales por 10 s | Ratificado como línea base; no bloquear control crítico por abuso de P |
| UDP admitido / origen | 10 datagramas por 10 s; 256 globales por 10 s | Ratificado como línea base; ajustar tras ensayos multiinterfaz |
| Barreras anticipadas | 10 por identidad emisora y 128 globales | Presupuesto inicial dedicado de §10.2. Al agotarlo se rechaza el registro anticipado nuevo. |
| Evidencia detallada terminal | Hasta 10 recibos por lote y reserva de metadatos acotada por dispositivo | Reservar antes de consentir, preservar barreras mínimas y fallar admisión si no cabe. El dimensionamiento físico queda para ARQ-08 y seguridad. |

Aplicar límites antes de asignar buffers, con parsing acotado (profundidad inicial ≤8 en JSON ordinario, arrays según esquema). No acumular cuerpos concurrentes; control debe poder progresar, limitar conexiones incompletas y rate por origen/identidad. Seguridad definirá estrategia de DoS, QR de imagen y límites definitivos de bootstrap. No evadir firewall. Reservas de almacenamiento: ambos roles contexto antes de autorizar, receptor espacio total del lote y crecimiento de parcial activo, staging y margen de persistencia; revalidar al admitir, continuar y durante recepción. No reservar contenido en RAM ni borrar parciales válidos ajenos. Disco lleno no autoriza ACK sin commit. ARQ-08 requiere prueba.

### 14.1. Formato de error

`application/problem+json` compatible con RFC 9457; `type` URN local, no se dereferencia; `title` texto breve estable; `status` igual HTTP; `code` código máquina; `action` enum `fix_input|manual_retry|new_batch|pair_again|cancel_or_wait|none`; `detail` opcional sanitizado. Sin stack, ruta, clave, nombre de archivo o datos sensibles. El cliente localiza el mensaje por código. No permitir que `action` provoque reintento o envío automático. Si TLS falla no existe respuesta HTTP confiable; clasificar localmente.

```json
{"type":"urn:localdrop:error:peer_busy","title":"Peer busy","status":409,"code":"PEER_BUSY","action":"manual_retry"}
```

| HTTP | Código | Semántica y efecto |
| --- | --- | --- |
| 400 | INVALID_MESSAGE, UNSUPPORTED_VERSION | Rechazo sin efecto sensible. |
| 404 | NOT_FOUND | Representación uniforme para ruta o recurso desconocido o ajeno. |
| 405 | METHOD_NOT_ALLOWED | Incluir `Allow` para ruta reconocida. |
| 411 | LENGTH_REQUIRED | Falta longitud de un cuerpo obligatorio; cerrar. |
| 414 | URI_TOO_LONG | Request target excede 1024 B. |
| 417 | EXPECTATION_FAILED | Cabecera Expect fuera del perfil; cerrar. |
| 431 | HEADERS_TOO_LARGE | Se supera el límite agregado de 8 KiB; cerrar. |
| 403 | NOT_AUTHORIZED, IDENTITY_MISMATCH, TRUST_REVOKED | Fallos de confianza o autoridad general sin revelar recursos. TLS inválido puede fallar antes de HTTP. |
| 409 | PEER_BUSY | Sin cola remota; cabeza espera acción manual. |
| 409 | INVALID_PHASE, SESSION_INVALID, IDEMPOTENCY_CONFLICT | Sin nuevo efecto; reconciliar manualmente si pérdida de sesión. |
| 409 | OFFSET_MISMATCH | Sin escritura; cotejar prefijo y manifiesto. Si inválido, terminar recuperación. |
| 409 | TIME_UNCERTAIN | Bloqueo y retención bajo cuotas, cancelación disponible. |
| 409 | RECOVERY_QUOTA, DESTINATION_UNAVAILABLE, MARKER_QUOTA | Capacidad o destino insuficiente. Preservar evidencia y contextos válidos; ofrecer alternativa cuando proceda. |
| 409 | PUBLICATION_UNCERTAIN | No confirmar ni duplicar; reconciliar journal. |
| 410 | QR_INVALID_OR_EXPIRED, ATTEMPT_EXPIRED, RECOVERY_EXPIRED, TERMINAL_RECEIPT_EXPIRED, BATCH_CANCELLED, BATCH_TERMINAL | Acción sobre estado conocido caducado o terminal. |
| 413 | LIMIT_EXCEEDED | Cuerpo/archivo/lote supera límite. |
| 415 | UNSUPPORTED_MEDIA_TYPE | Rechazo de formato de cuerpo/codificación. |
| 422 | INVALID_MANIFEST, INVALID_NAME, INVALID_LENGTH, INVALID_BLOCK, HASH_MISMATCH, SOURCE_CHANGED, PREFIX_CORRUPT | Validación; hash/corrupción real invalida parcial y detiene lote según RF-15. |
| 429 | RATE_LIMITED | Sin admisión adicional; no reintentar automáticamente. |
| 500 | PERSISTENCE_FAILED, INTERNAL_ERROR | Sin afirmar éxito; evaluar evidencia durable y limpiar/reconciliar. |
| 503 | SERVICE_UNAVAILABLE, NOT_VISIBLE | No admitir nueva operación; control activo permitido según alcance. |
| 507 | INSUFFICIENT_STORAGE | No autorizar/continuar si falta capacidad; ante fallo activo evaluar checkpoint y resultado terminal según SDD. |

En las tres rutas de pairing, §5.2 especifica además los códigos PAIRING_BUSY y PAIRING_CONFLICT (409), PAIRING_EXPIRED (410 cuando siga siendo posible responder desde un alcance válido) y PERSISTENCE_FAILED para consulta fallida. No responder después de expirar la autoridad del canal.

Los códigos de razón `USER_REJECTED`, `INTERRUPTED` y `TERMINAL_RECEIPT_EXPIRED` pueden aparecer en variantes de consulta. La tabla §B.3 identifica la razón de cada estado. Recursos ajenos o desconocidos usan 404 con cuerpo indistinguible. Para conservar el ámbito de T, devolver datos terminales mínimos solo al actor autorizado. La consulta `reconcile` conocida devuelve `200 cancelled`; la acción que pretende reactivar ese lote devuelve `410 BATCH_CANCELLED`. Los errores de acciones y estados de consulta utilizan esquemas distintos.

Rechazo humano, expiración y aceptación son estados de consulta 200 si intento existente (no confundir con éxito de transferencia); 410 para acción posterior no permitida. `408` del servidor, timeout local, desconexión y falta de respuesta se clasifican por fase y evidencia, no como rechazo humano. `3xx` se considera error de protocolo, nunca seguir redirección. Un código no sustituye reglas de dominio: error previo a consentimiento no crea recuperación, fallo terminal no recuperable limpia propio y conserva confirmados, desconexión después de aceptación puede suspender. Los códigos específicos no se emiten a identidades sin permiso de conocer la operación.

## 15. Métricas y diagnóstico

Diagnóstico local muestra IP/puerto efectivo, listener, último error y sonda sin iniciar transferencia. Distinguir hipótesis de firewall, aislamiento y evidencia disponible. Mantener métricas locales por rol, archivo, lote y generación, sin contenido, credenciales ni rutas privadas.

| Contador | Emisor | Receptor |
| --- | --- | --- |
| Payload procesado | Bytes leídos o preparados para un cuerpo de datos | Bytes consumidos del cuerpo para validar, incluso si luego se rechaza. |
| Payload en el límite medido | Bytes aceptados por el escritor de transporte local durante un intento; pueden quedar en buffer | Bytes observados en el stream HTTP del cuerpo, incluso prefijos incompletos. |
| Escritos / durables | No aplica a bytes de destino; el envío no acredita escritura remota | Escritos atribuibles al temporal; durables solo al sincronizar y hacer commit del checkpoint. |
| Únicos confirmados | Unión de rangos conocidos por ACK y recibos validados, o por evidencia autorizada al conciliar | Unión de rangos durables válidos por archivo, incluido el tamaño del archivo confirmado. |
| Retransmitidos | Intersección de cada rango de payload medido con rangos ya medidos por E en intentos anteriores | Intersección equivalente sobre rangos previamente observados por R. |

Medir por rangos `(fileId, offset, longitud)`: si antes se midieron x bytes de un bloque parcial y más tarde el bloque completo, solo la intersección de x bytes cuenta como repetida para ese rol. Cada reenvío real cuenta otra vez en payload, mientras la cobertura única se calcula por unión. La entrega al escritor local no demuestra recepción remota. Tras perder ACK, la conciliación actualiza cobertura por unión, sin atribuir payload nuevo. Progreso provisional puede incluir cuerpo en curso; el durable vuelve al prefijo validado al suspender o recuperar. Porcentaje ponderado por bytes, acotado 0–100; si todo es vacío, usar archivos confirmados/total. 100 % de bytes sigue separado del éxito de publicación.

Medir preparación, cola, negociación/autorización, transmisión activa, persistencia, verificación y suspensión por separado. Duración activa suma intervalos monotónicos de servicio de bloques durante transmisión, incluidos esperas normales de contrapresión y checkpoint en ese intervalo, excluyendo preparación, cola, decisión humana, verificación final y suspensión. Si se informan subintervalos de persistencia, no sumarlos otra vez al total activo. Velocidad de payload = bytes medidos incluidos reenvíos / segundos activos; velocidad útil = bytes únicos cuyo avance se acredita durante esos intervalos / segundos activos medidos, sin sumar recuperaciones de evidencia a una fase sin payload. ETA = bytes pendientes / ritmo útil reciente con muestras suficientes. Con denominador cero, archivo vacío o intervalos faltantes, usar no disponible donde corresponda. No mostrar velocidad vigente ni ETA en cola, pausa o suspensión. Tras reiniciar solo agregar medidas durables atribuibles y marcar desconocido lo no reconstruible. 1 MiB en 4 s son 262 144 B/s, fixture y no medición.

## 16. Trazabilidad y pruebas de contrato

| SDD / arquitectura | Superficie | Escenarios / comprobaciones previstos |
| --- | --- | --- |
| RF-01–05, 20–21, RN-01/11/12, AC-01/02/09/10 | §§3–5, 15 | Identidad, mismo nombre, IP cambiante, presencia repetida, TTL, UDP bloqueado, diagnóstico sin transferir. |
| RF-06/07/23, RN-14, RNF-07/08, AC-03/15, ADR-06 | §§3–5 | QR 119.999/120 s, huella distinta, revocación y ausencia de certificado, sin carga antes de confianza. |
| RF-08–11/24, RN-02/03/04/09, AC-05/07/11/13/14 | §§6–8, 12–14 | Límites inclusivos, archivo cambiado, consentimiento total, duplicado, ocupado, FIFO manual, expiración antes de datos. |
| RF-12/13/15/16, RN-05–08/18, AC-04/07/09/11/12/14 | §§9/12/14/15 | Vacío, B−1/B/B+1, 500 MiB, 521 bloques, hash erróneo, nombre inválido, ACK durable y pérdida de primer/último recibo. |
| RF-14/17/18/19/25–27, RN-10/13/15–18, AC-06/16–22 | §§10–14 | Offset cero, pérdida de aceptación, crash entre flush/commit/ACK, pausa ambos roles, cancelación offline, reconciliación sin carga, vigencia indeterminada y cuotas. |
| RNF-01/02/03/04/05/06/09/10/11/12/13/14 | Todo + arquitectura | Interoperabilidad física, backpressure, límites, timers falsos, UI reactiva, privacidad, persistencia, revisión y pruebas de flujo. |

No se pretende que esta tabla reemplace la matriz completa de 102 IDs de arquitectura. Tareas focalizadas: asociar endpoints/códigos a escenarios concretos, prueba de contratos de tipos y límites, pruebas de estado con reloj falso, errores de framing, duplicados y carreras con I/O detenido, control concurrente, offset y hash reproducibles, cancelación offline y pérdida de confirmación, mTLS real y pruebas de release. No ejecutar aún Flutter. El BDD compilado es especificación, no prueba ejecutada.

## 17. Cierre y dependencias de validación

Las decisiones de negocio y el cierre de hallazgos se trazan en [la matriz de cierre](../evidencias/api/matriz-cierre.md), con el inventario de [19 endpoints](../evidencias/api/matriz-endpoints-v1.1.md), [trazabilidad CT histórica](../evidencias/api/trazabilidad-ct.md) y [trazabilidad del gate](../evidencias/seguridad/trazabilidad-gate-t.md). Los [spikes ADR-06](../evidencias/seguridad/spikes-adr06-v1.0.md) cubren el perfil de seguridad ratificado. El [inventario técnico histórico](../evidencias/api/decisiones-pendientes.md) documenta ARQ-01, ARQ-08, ARQ-14 y los ensayos de transporte, tiempo, recursos, persistencia y plataformas.

Seguridad conserva el bootstrap P, mTLS definitivo, identidad con IP variable, certificados, claves, huella, transcript y prueba de posesión, anti-replay, pairing, revocación de canales, vínculo QR, privacidad y exclusión del banco TLS del release. La API fija los contratos de negocio condicionados a esas garantías. La validación documental no acredita implementación ni viabilidad física.

## Apéndice A. Cálculos y procedencia

- Archivo 500 MiB / 2 MiB = 250 bloques. Lote 1 GiB / 2 MiB = 512 y techo por archivo añade como máximo 9: 521. SHA-256 de bloque: 32 bytes binarios, 64 hex ASCII; 16672 bytes de hashes de bloque binarios por lote máximo.
- Presupuesto conservador: 521×67 = 34 907 B de hashes de bloque; 10×1024×2 = 20 480 B de nombres JCS (controles y `\` excluidos, las comillas pueden duplicar su ancho); 10×512 = 5120 B incluyen IDs, campos, puntuación y diez hashes completos; 1024 B cubren la cabecera. Cota 61 531 B, menor que 65 536. Wrapper JCS agrega como máximo 148 B con intento y digest válidos. Permanece el tope de 262 144 B antes del parseo. [Cálculo y fixtures](../evidencias/api/calculos-limites.md).
- Procedencia original de v0.3 y sus hashes en [auditoría original](../evidencias/api/auditoria-v0.3.md). Los hashes de esta revisión se registran en el [resultado de validación](../evidencias/api/resultado-validacion-v0.4.json).

## Apéndice B. Contratos detallados de implementación (contrato corregido)

Este apéndice concreta los contratos de las secciones anteriores. No modifica la SDD ni los ADR; las elecciones D01–D09 están ratificadas como diseño inicial y sus contratos deben auditarse. P sigue condicionado a seguridad. Las notaciones de tipo de las tablas no son JSON literal.

### B.1. Tipos y validación de mensajes

| Tipo | Dominio de valores y reglas |
| --- | --- |
| UUID | 36 ASCII, UUIDv4 canónico, versión y variante válidas, sin espacios. |
| Digest | 64 hex minúsculos, SHA-256; no acepta prefijos, base64 ni espacios. |
| Bytes | Entero JSON 0..1073741824 y límite más estrecho según campo; sin decimal/exponente en la entrada para valores de protocolo. |
| Index | Entero 0..249, además menor que k del archivo actual. |
| Offset | Entero 0..N, múltiplo de B o N exacto; bloque existente requiere offset=i×B. |
| Seconds | Entero no negativo; remainingSec redondeado hacia abajo, nunca autoridad remota. |
| Code | Código de §14.1 o razón de consulta allí tipada. Null solo donde el esquema lo exige. |
| Receipt | fileId, state=confirmed, sizeBytes, sha256, manifestDigest, batchComplete. |
| Manifest | Objeto de §6. Validar restricciones cruzadas además de tipos. |

Regla general: todos los campos indicados son obligatorios salvo que se marque opcional; null es distinto de ausencia. Campos no previstos se rechazan. En variantes de estado no se envían los campos de otra variante. No aceptar claves repetidas incluso en objetos anidados. Las restricciones sobre nombres, límites de cuerpo y framing son la línea base ratificada; su compatibilidad normativa y viabilidad requieren comprobación. Validar contenido lógico de cada solicitud después de autenticar cuando corresponda y antes de reservar recursos de transferencia. No confiar en Content-Length como único límite del lector. HTTP/1.1 delimita el cuerpo según su framing; bytes después de esa frontera no se consideran parte del bloque. Ante framing ambiguo, incompleto o inválido, cerrar la conexión; no intentar reinterpretar bytes ni pasar al siguiente mensaje. La viabilidad de observar y limitar cabeceras desde Dart requiere spike (R07).

### B.2. Registro de mensajes de control

| Operación (prefijo /v1) | Cuerpo de petición exacto | Respuesta normal / variante |
| --- | --- | --- |
| GET /contact | Sin cuerpo | 200: version, installationId, name, platform, fingerprint |
| POST /contact/qr-check | version, ipv4, port, installationId, fingerprint, qrId | 200: valid=true, installationId, fingerprint |
| GET /trust/confirm | Sin cuerpo, cabeceras §5.3 | 204 vacío, solo en el mismo socket T verificado. No crea autorización de operación. |
| GET /diagnostics/connectivity | Sin cuerpo | 200: version, installationId, available (booleano) |
| POST /batches/{b}/offers | attemptId, manifestDigest, manifest | 202: attemptId, state=validating/pending, decisionRemainingSec=null/entero. Location: GET attempts. 200: variante del intento existente en alcance. |
| POST /batches/{b}/resumptions | attemptId, manifestDigest | Igual a oferta para 202 y 200. No crea una operación de contenido desde un resultado exitoso terminal. |
| GET /batches/{b}/attempts/{a} | Sin cuerpo | 200: variante de intento (§B.3) |
| POST /batches/{b}/attempts/{a}/ready | sessionId, manifestDigest | 200: state=ready, sessionId, manifestDigest; o state=completed, manifestDigest, receipts |
| PUT /batches/{b}/sessions/{s}/files/{f}/start | manifestDigest; cabecera previa para ordinal >0 | 200: fileId, state=ready, durableOffset o Receipt bajo S vigente. |
| PUT /batches/{b}/sessions/{s}/files/{f}/blocks/{i} | Binario, cabeceras §9.2 | 200: ACK §9.2 |
| PUT /batches/{b}/sessions/{s}/files/{f}/finish | manifestDigest | 202: fileId, state=verifying, Location a GET receipt. 200: Receipt bajo S vigente. |
| GET /batches/{b}/sessions/{s}/files/{f}/receipt | Sin cuerpo | 200: {fileId,state=verifying}; Receipt; o {fileId,state=failed/cancelled/indeterminate,reasonCode}, según alcance y efecto. |
| POST /batches/{b}/controls | commandId, manifestDigest, action, sessionId (UUID o null) | 202: commandId, state=draining y Location a GET controls. 200: commandId, state=paused/cancelled/completed y cleanup. |
| GET /batches/{b}/controls/{commandId} | Sin cuerpo; cabecera de digest | 200: draining, resultado de control con cleanup o {commandId,state=failed,reasonCode}. |
| POST /batches/{b}/resume-requests | commandId, manifestDigest | 200: commandId, state=received |
| POST /batches/{b}/reconcile | manifestDigest, commandId | 200: state, priorAcceptance, reasonCode (§11.1) |

Las tres rutas de pairing se especifican en §5.2. Los estados de consulta no sustituyen Problem Details para rechazos de acción. Los resultados ajenos y desconocidos son 404 indistinguibles.

### B.3. Estado del intento y barreras de efectos

| Estado en GET intento | Campos además de attemptId/state | Condición |
| --- | --- | --- |
| validating | decisionRemainingSec=null | Receptor con turno, comprueba destino, manifiesto o prefijo; aún sin diálogo. |
| pending | decisionRemainingSec entero 0..60 | Diálogo presentado; aún no autoriza contenido. |
| accepted | sessionId, manifestDigest, confirmedFiles, currentFileId, durableOffset | Consentimiento y contexto inicial o de continuación persistidos; sesión efímera vigente. |
| ready | sessionId, manifestDigest | Ready ya aplicado; no crea nuevo permiso. |
| completed | manifestDigest, receipts | Solo conciliación sin carga mientras se admite y resuelve bajo el alcance de consentimiento nuevo. Al cerrarlo, no reexponer recibos mediante GET ni crear S*. |
| rejected, expired, cancelled, interrupted, failed, indeterminate | reasonCode | Rejected = USER_REJECTED; expired = ATTEMPT_EXPIRED, RECOVERY_EXPIRED o TERMINAL_RECEIPT_EXPIRED; cancelled = BATCH_CANCELLED; interrupted = INTERRUPTED; failed = código estable de causa; indeterminate = TIME_UNCERTAIN o PUBLICATION_UNCERTAIN. Sin sessionId. |

El resultado terminal local no equivale automáticamente al del otro extremo. Un intento anterior que llegó a accepted pero cuya sesión se perdió no vuelve a entregar autorización utilizable; consultar estado interrupted y reconciliar manualmente. El resultado previo del consentimiento se conserva en evidencia durable, no en una sesión restaurada. Cualquier consulta posterior fuera del alcance autorizado recibe respuesta mínima o error, nunca recibos detallados sin consentimiento aplicable.

| Fase receptora | Acción autorizada que produce efecto | Barrera para avanzar |
| --- | --- | --- |
| Sin lote activo | offer / resumption | Turno indivisible, identidad, visibilidad, capacidad. |
| Validación y decisión | acción humana local | Consentimiento completo durable o rechazo/expiración; sin contenido. |
| Autorizada | ready | Sesión, digest, vigencia y capacidad; aceptación local del emisor conocida. |
| Ready | start | Orden de elementos y referencia temporal propia. |
| Archivo en curso | block | Índice/offset exactos, hash, commit condicionado a generación; solo un bloque nuevo en vuelo. |
| Started y offset=N | finish | Verificación final y journal. Un archivo vacío solo llega aquí tras start. |
| Verificando | receipt (consulta), control | Publicación atribuible y confirmación durable; nunca interpretar 202 como éxito. |
| Archivo confirmado | start siguiente o cierre de lote | El anterior tiene recibo verificado por emisor. |
| Suspendida | resumption manual, resume-request, cancel, reconcile | Turno libre; no carga ni sesión anterior; vigencia por extremo y consentimiento nuevo. |
| Terminal | Consulta T mínima, mando previo autorizado, S* original vigente o conciliación nueva de solo evidencia elegible | No reabrir contenido, emitir permisos antiguos ni republicar. |

Los controles pueden llegar durante una escritura o publicación; el coordinador ordena sus fronteras conforme a arquitectura §8.1 y §9.4. No mantener bloqueo global mientras espera red, disco o decisión humana. Una operación de red aceptada no prueba que el efecto de negocio fue durable. Un fallo de conexión durante una solicitud de mutación puede tener resultado desconocido; conservar evidencia y aplicar continuación manual, no generar un nuevo lote para ocultar el resultado.

### B.4. Ejemplos concretos de control y recuperación

Los siguientes JSON son sintéticos y usan el mismo manifiesto de §6. No representan tráfico capturado. Para los ejemplos, b=33333333-3333-4333-8333-333333333333 y a=77777777-7777-4777-8777-777777777777.

Ready inicial, POST /v1/batches/{b}/attempts/{a}/ready:

```json
{"sessionId":"88888888-8888-4888-8888-888888888888","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9"}
```

Start del primer archivo, 200 (offset cero):

```json
{"fileId":"44444444-4444-4444-8444-444444444444","state":"ready","durableOffset":0}
```

Cancelar definitivamente un contexto suspendido, POST /v1/batches/{b}/controls:

```json
{"commandId":"99999999-9999-4999-8999-999999999999","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","action":"cancel","sessionId":null}
```

Resultado local durable de ese control (limpieza ya efectuada):

```json
{"commandId":"99999999-9999-4999-8999-999999999999","state":"cancelled","cleanup":"local_done"}
```

Ejemplo alternativo (no posterior a esa cancelación): continuación manual del mismo lote con primer archivo ya confirmado y segundo vacío pendiente. Nueva solicitud usa un attemptId distinto:

```json
{"attemptId":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9"}
```

GET intento después de nuevo consentimiento válido:

```json
{"attemptId":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa","state":"accepted","sessionId":"bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","confirmedFiles":[{"fileId":"44444444-4444-4444-8444-444444444444","state":"confirmed","sizeBytes":3,"sha256":"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","batchComplete":false}],"currentFileId":"66666666-6666-4666-8666-666666666666","durableOffset":0}
```

El segundo archivo inicia y finaliza sin PUT de bloque; el emisor no reenvía `abc`. Si la continuación es indeterminada, en cambio, responde error 409:

```json
{"type":"urn:localdrop:error:time_uncertain","title":"Recovery validity uncertain","status":409,"code":"TIME_UNCERTAIN","action":"cancel_or_wait"}
```

Consulta mínima del lote cancelado (200):

```json
{"state":"cancelled","priorAcceptance":true,"reasonCode":"BATCH_CANCELLED"}
```

Consulta del archivo mientras continúa la verificación (200):

```json
{"fileId":"44444444-4444-4444-8444-444444444444","state":"verifying"}
```

Conciliación alternativa del mismo lote sin carga, después de nuevo consentimiento y verificación de evidencia (200):

```json
{"state":"completed","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","receipts":[{"fileId":"44444444-4444-4444-8444-444444444444","state":"confirmed","sizeBytes":3,"sha256":"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","batchComplete":false},{"fileId":"66666666-6666-4666-8666-666666666666","state":"confirmed","sizeBytes":0,"sha256":"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","manifestDigest":"a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9","batchComplete":true}]}
```

### B.5. Casos de contrato prioritarios antes de implementar

| ID | Entrada / fallo simulado | Oráculo esperado | Referencia |
| --- | --- | --- | --- |
| CT-01 | Oferta autenticada, receptor ocupado | 409 PEER_BUSY; sin turno remoto, diálogo, datos ni salto FIFO | RF-24, AC-13 |
| CT-02 | Misma oferta/attemptId, cuerpo igual o cambiado | Un solo consentimiento; cuerpo distinto 409 | RF-11, RN-03 |
| CT-03 | Datos antes de ready o sin identidad bilateral | Rechazo antes de consumir contenido sensible | RF-06/11, AC-03/05 |
| CT-04 | Aceptación persistida, respuesta perdida | Sin carga; contacto manual, evidencia mínima y nuevo consentimiento si vigencia comprobable | RF-26/27, AC-19 |
| CT-05 | Archivo vacío, B−1, B, B+1 y máximo | 0/1/1/2/250 bloques; último tamaño real; finish obligatorio | AC-11/14, ADR-08 |
| CT-06 | Bloque futuro, offset incorrecto, hash distinto | No escribir fuera de prefijo; conflicto o error de integridad; invalidar cuando corresponda | RF-15/27, AC-20 |
| CT-07 | Bloque válido, commit fallido | No ACK durable; resolver evidencia previa, nunca declarar bytes confirmados | RF-27, ARQ-08 |
| CT-08 | Commit exitoso, ACK perdido | Continuación manual; offset receptor validado sin reenvío del bloque | AC-17/19 |
| CT-09 | Finish repetido o recibo perdido del primer archivo | Un objeto publicado; no comenzar siguiente hasta reconciliar | AC-12/14/18, ARQ-01 |
| CT-10 | Último recibo perdido tras cierre local | Reconciliar evidencia con nuevo consentimiento, sin carga ni nueva ventana | RN-18, AC-12 |
| CT-11 | Pausa durante PUT y control independiente | Cerrar admisión y resolver efectos; turno libre después de drenaje | RF-25, AC-17 |
| CT-12 | Cancelar offline, luego contactar | Marcador durable; ninguna reactivación; limpieza propia y remota al conocerlo | RF-14, AC-06 |
| CT-13 | Vigencia indeterminada, reloj vuelve coherente | Bloqueo y retención bajo cuotas; mismo vencimiento, cancelación disponible | RN-16, AC-21/22 |
| CT-14 | QR a 120 s con lector atrasado | Generador rechaza; no autoriza por sí solo | RF-23, AC-15 |
| CT-15 | Content-Length incompatible, framing ambiguo o cuerpo corto | Rechazar/cerrar sin ACK durable; distinguir transporte de integridad comprobada | RNF-08, RF-27 |
| CT-16 | Segunda petición de datos en vuelo | Rechazar sin segundo efecto; control autorizado sigue disponible | RN-04, ADR-07/08 |
| CT-17 | Reutilizar sesión tras reinicio o revocación | Sin carga ni acceso a recibos detallados por permiso antiguo | RF-07/26, AC-20 |
| CT-18 | Retención de evidencia tras borrar historial | No duplicar lote ni eliminar marcador necesario | RF-19, RN-18 |
| CT-19 | Dos lotes de direcciones opuestas con mismo ID lógico | Aislar por identidad/rol/digest; ningún control afecta al otro | RN-03, arquitectura §9.2 |
| CT-20 | Fuente grande pendiente, o fuente de archivo confirmado ausente/cambiada | Preparar fuentes inequívocamente pendientes antes del consentimiento, verificar/confirmar estabilidad tras recibos, nunca reabrir fuente confirmada; si fuente pendiente inválida, bloquear ready. | RF-26, RNF-06 |
| CT-21 | Nombres 264/1024/1025 B, NFC/NFD, CJK, emoji y manifiesto extremo | Admitir nombres válidos hasta límite, conservar Unicode, destino seguro y oferta compacta bajo topes. | RF-08/16, RN-05, AC-07 |
| CT-22 | Barrera antes de oferta; oferta antes; consentimiento en carrera | Si commit de barrera primero, 410 sin diálogo. Si admisión primero, cerrar o invalidar conforme al orden durable. Emisor cancelado no carga. | RF-14, AC-06 |
| CT-23 | Fallo de persistencia o cupo anticipado; reinicio y borrado de historia | 500/resultado desconocido o 409 MARKER_QUOTA, cancelación local intacta, barreras durables sobreviven. | RF-14/19, RNF-10 |
| CT-24 | Operación conocida con equipo oculto en ambos sentidos | Resolver cancelación mínima antes de NOT_VISIBLE. Bloquear solicitudes nuevas y alcance público. | RF-02/14, AC-06 |
| CT-25 | S*: cierre HTTP normal, invalidación lógica, revocación y límite 30 s | Otra conexión con su propio gate T conserva solo el alcance lógico vigente. Invalidación o expiración retiran acceso detallado. | RF-07/16, RN-18 |
| CT-26 | Último recibo perdido, R terminal a 24 h − ε, exacto e indeterminado; E vencido | Solo lectura manual autorizada en vigencia de ambos. El terminal R no se reabre ni se carga; no extender RN-16. | RF-26, RN-16/18, AC-12 |
| CT-27 | Segundo bloque en vuelo y duplicado equivalente/incompatible; pausa antes/después de commit | A lo sumo un efecto nuevo, sin modificar prefijo por duplicado ni emitir ACK no autorizado. | RF-15/25/27 |
| CT-28 | Publicación antes/después de la barrera de cancelación | Resolver journal y confirmar solo el efecto ya admitido y durable. Preservar los archivos confirmados. | RF-14/16, AC-06/14 |
| CT-29 | Sondeo admitido en vuelo al cruzar 5 s; expiración de diálogo/ready | El sondeo en vuelo no es ausencia; desarmar al aceptar. El plazo duro cae al alcanzarlo. Sondeos no prolongan vigencia. | RF-11/17, RNF-06 |
| CT-30 | Consulta de estados terminales, batchComplete estable, actor ajeno y pérdida de respuesta | Estado conocido en 200, mutación inelegible Problem Details, 404 uniforme y recibo inmutable. | RF-11/16/17, RN-10/18 |
| CT-31 | Métricas con bloque parcial, retransmisión y ACK perdido | Rangos repetidos por rol, cobertura única por unión, ajuste al durable y reinicio con medición desconocida si falta evidencia. | RF-13/18/22 |
| CT-32 | ALPN P/T exactos, ausente, desconocido, discrepante, fallback; certificado ausente o pin erróneo | Dos perfiles en el mismo listener; cierre sin HTTP ante fallos y sin promoción P. | RF-06/07, RNF-07 |
| CT-33 | Formato del gate, petición prematura y pipeline | Solo GET mínimo en T pendiente; 204 sin cuerpo ni framing de cuerpo; sin efectos prematuros. | RF-06/08/09, RNF-07 |
| CT-34 | Pérdida, respuesta truncada, socket distinto o reemplazado | I no confirma; ningún manifiesto; revalidación completa en nueva conexión. Repetición válida sin renovar. | RF-06/08/26, RNF-07 |
| CT-35 | T con equipo oculto, par no emparejado y operación conocida | El confiable confirma y controla según alcance en ambos sentidos; no hay ruta de descubrimiento, diagnóstico general ni ofertas nuevas. | RF-02/06/14, AC-06 |
| CT-36 | Vence o se revoca confianza, cambia generación o reinicia | Invalida gate y salidas pendientes; conserva confirmados y revocación voluntaria conforme RF-07. | RF-07/16/26, RNF-07 |
| CT-37 | Gate confirmado con intento sin S, o P ya emparejado intenta T | No hay contenido sin S, ni elevación de P; S y S* conservan alcance y plazos. | RF-06/08/09/26, RNF-07 |
| CT-38 | Carga abierta y conexión de control; 5 s y 8/4 | El control usa conexión independiente con gate propio. Aperturas T incompletas liberan recursos, sin saltar límites. | RF-12/14, RNF-03/07 |

Estos son oráculos de diseño. La trazabilidad del gate a BDD se registra en [el suplemento focal](../evidencias/seguridad/trazabilidad-gate-t.md). Su ejecución pertenece a las fases técnicas autorizadas.

### B.6. Seguimiento

Consultar los [spikes ADR-06](../evidencias/seguridad/spikes-adr06-v1.0.md) para validar el adaptador y el perfil ratificado en las etapas autorizadas.

### B.7. Historial de revisión

- v0.1: primer diseño de las superficies, rutas, ejemplos y parámetros.
- v0.2: contratos de mensajes, fases y variantes, delimitación HTTP, identificación bidireccional, recibo terminal acotado, ACK de duplicado, ejemplos de cancelación/continuación y 20 oráculos de contrato. No se modifican SDD v1.1, BDD ni arquitectura v1.0. No se ha ejecutado Flutter, Mermaid, Cucumber ni una implementación HTTP. La validación local de ejemplos y aritmética se registra en el apéndice C.
- v0.3: ratificación humana D01–D09, sincronización de estados y valores iniciales de los límites, tabla de consecuencias y puntos de auditoría. No altera rutas, formatos JSON, algoritmos de transferencia ni fuentes normativas. Se conservan los bloqueos técnicos y de seguridad.


- v0.4: corrección focalizada de API-01 a API-14 y sincronización con SDD v1.2, BDD y arquitectura v1.1. Incorporación de las cinco decisiones humanas del 07/12/2026.

- v1.0: cierre documental tras comprobar Gherkin, Mermaid, fixtures JSON/JCS, tamaños, conservación de cobertura y trazabilidad. [Informe de cierre](../evidencias/api/cierre-v1.0.md). ADR-06 y las validaciones técnicas siguen pendientes.

- v1.1 definitiva: ALPN P/T y confirmación autenticada en la misma conexión, 19 endpoints y compatibilidad con ocultación. ADR-06 pendiente de pruebas técnicas.

## Apéndice C. Comprobaciones históricas de v0.2–v0.3

- 14 ejemplos con bloque JSON parseados correctamente con Python. No equivale a validación de esquemas ni de red.
- Digest del manifiesto de ejemplo reproducido: `a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9`. La serialización Python ordenada es suficiente para este fixture de claves ASCII, enteros y nombres simples; no constituye un validador general RFC 8785.
- SHA-256 de `abc` y contenido vacío, cantidades de bloques, suma de tamaños y digest de ejemplos comprobados.
- Cotas verificadas: 250 bloques por archivo; 521 alcanzables con tamaños [524287991, 522190849, 27262977, 1, 1, 1, 1, 1, 1, 1] bytes, suma 1 GiB.
- Delimitadores Markdown balanceados; no se ejecutó el parser Mermaid.
- SHA-256 de las tres fuentes coincide con apéndice A antes y después; no se modificaron.
- Pendiente auditoría focalizada, pruebas de esquemas, revisión de seguridad y validación experimental; la ratificación D01–D09 ya consta en §2, no equivale a aprobación de API v1.0.
- v0.3: revisión local de los mismos 14 ejemplos JSON, digest del fixture, conservación de los bloques Mermaid y hashes de fuentes. No se ejecutó el parser oficial ni pruebas de red.
