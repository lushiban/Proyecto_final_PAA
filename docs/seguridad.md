# LocalDrop — Modelo de amenazas y diseño de seguridad

- **Versión:** 1.0 — diseño documental ratificado el 07/12/2026. ADR-06 abierto técnicamente.
- **Ruta prevista:** `docs/seguridad.md`.
- **Fecha:** 07/12/2026.
- **Estado:** diseño documental; ADR-06 no está técnicamente cerrado. No se han generado claves reales, implementado endpoints, instalado paquetes ni ejecutado pruebas de red.
- **Plataformas:** Android 10/API 29+ y Windows 11 x64.

## 1. Base documental y alcance

Fuentes vigentes: SDD v1.3, BDD correspondiente, arquitectura v1.2 y API v1.1 definitiva. Se cotejó el informe de auditoría de 238 líneas con la copia de seguridad v0.2 realmente auditada (`bf93e4df6dbe1ab18fb193b54d79ce175acfeb0672a7fb995bfd959482cafd4a`). [Auditoría original](../evidencias/seguridad/auditoria-v0.2.md) · [Hashes iniciales](../evidencias/seguridad/estado-inicial.json).

LocalDrop sigue siendo P2P LAN IPv4, offline, un turno activo, FIFO local y continuación manual. Mantiene 500 MiB por archivo, 10 archivos/1 GiB por lote, bloques de 2 MiB, RN-16 y los contratos de recibos y cancelación de API. Prevalece la SDD sobre propuesta e investigación históricas; MCP, Skill y AGENTS conservan su alcance y se sincronizarán en tareas separadas. Las [ratificaciones](../evidencias/seguridad/decisiones-humanas.md) acreditan decisiones de diseño. La ratificación ALPN y el gate T completan el diseño documental. ADR-06 sigue abierto técnicamente.

## 2. Objetivos y activos

| Activo | Propiedad requerida |
|---|---|
| Clave privada de instalación | Secreto, control local, no inclusión en Git ni exportación por API. |
| Identidad y registro de confianza | Autenticidad, persistencia, revocación y separación de IP/nombre. |
| Manifiesto y contenido | Confidencialidad en tránsito, integridad, consentimiento y vinculación de identidad. |
| Sesión y generación | Alcance mínimo, no reutilización, invalidación al suspender. |
| Parciales, journal y checkpoints | Integridad, propiedad atribuible, privacidad y recuperación segura. |
| Recibos y marcadores | Evidencia durable, no duplicación, no reactivación, consulta autorizada. |
| Historial y métricas | Resultado conocido por rol, mínimo dato, acceso local. |
| Disponibilidad | Límites de memoria, disco, conexiones y trabajo; degradación explícita. |
| Código, herramientas y release | Integridad de dependencias, revisión humana, sin secretos ni banco de pruebas. |

Fuera de las garantías: anonimato frente a observadores LAN (IP, tráfico y presencia pública pueden revelar actividad), ocultar tamaños de tráfico, proteger frente a SO comprometido o usuario administrador malicioso, detectar todo malware en archivos válidamente aceptados, impedir toda denegación de servicio física o de red, detectar toda manipulación de reloj. No se promete cifrado de todo archivo en reposo: el MVP exige almacenamiento privado de parciales y protección de claves, no un contenedor cifrado general. No se abre ni ejecuta contenido automáticamente.

## 3. Modelo de amenazas (STRIDE)

Actores: intruso LAN sin emparejar; equipo que suplanta UDP/QR; par emparejado malicioso; usuario local sin privilegios sobre la instalación; proveedor de archivos o destino defectuoso; dependencia/artefacto comprometido; agente o MCP con entrada no confiable. El usuario y el SO autorizado forman la base de confianza, no la red.

| ID | Amenaza | STRIDE | Riesgo inicial | Mitigación y evidencia de salida |
|---|---|---|---|---|
| TH-01 | Suplantar descubrimiento o QR | S/T | Alto | D no autoriza; verificar endpoint, pin OOB y vigencia QR; ST-01/02. |
| TH-02 | MITM, confusión P/T o confianza asimétrica en el primer contacto | S/I/T | Alto | OOB y pins previos a HTTP, ALPN exacto, handshake completo, P inmutable y confirmación T en socket efectivo; ST-03/04/34–37. |
| TH-03 | Certificado incorrecto, ausente, revocado, expirado o cambio IP | S/E | Alto | Identidad lógica, pin exacto, TLS 1.3, gate y generación vigentes antes de efectos y salidas; ST-05/06/35/39. |
| TH-04 | Robo de clave privada / clon por copia de datos | S/I | Alto | Protección por plataforma, exclusión de backup y sin exportación normal; ST-07. |
| TH-05 | Replay de pairing, gate, sesión, consentimiento o mandos | T/E | Alto | Transcript, fase, generación, idempotencia, gate por socket y sin PSK/0-RTT; ST-08/09/37/39. |
| TH-06 | Cambiar manifiesto, archivo, bloque u offset | T | Alto | JCS, SHA-256, límites, autorización y checkpoint; ST-10. |
| TH-07 | Ruta maliciosa, colisión, reparse/symlink, proveedor inseguro | T/E | Alto | Destino local, validación y publicación exclusiva; ST-11. |
| TH-08 | Inundación de UDP, pairing, HTTP, JSON, QR, gate o disco | D | Alto | Admisión 8/4, plazo de apertura, contrapresión y reservas para control; ST-12/13/40. |
| TH-09 | Carrera cancelación/commit/publicación o efecto tardío | T/R | Alto | Coordinador, guardas transaccionales y journal; ST-14. |
| TH-10 | Reutilizar ID, borrar historial y duplicar archivo | T/R | Alto | Marcador durable, clave lógica y barreras tras compactar; ST-15. |
| TH-11 | Divulgación, enumeración o sustitución de conexión | I/E | Alto | T solo en socket verificado, filtro de visibilidad, S/S* y respuestas uniformes; ST-16/36–38/40. |
| TH-12 | Alterar reloj y extender plazo | T | Alto | RN-16, UTC y bloqueo ante incoherencia detectable; ST-17; riesgo residual aceptado. |
| TH-13 | Dependencia vulnerable, agente que debilita pruebas | T/E | Alto | Lockfile, revisión de fuentes, CI, mínimo privilegio y pruebas negativas; ST-18/19. |
| TH-14 | Archivo malicioso válido y aceptado | E | Medio/alto | No ejecución, previsualización activa ni extracción automática; aviso al abrir; ST-20. |
| TH-15 | Confirmación T, aceptación o recibo perdidos | R/T | Alto | Evidencia local por rol, confirmación completa y reconciliación autenticada; ST-21/37. |

STRIDE: S suplantación, T manipulación, R repudio/inconsistencia, I divulgación, D denegación de servicio, E elevación. Prioridad inicial cualitativa; no es una medición ni un CVSS. El riesgo residual de cada control se evaluará después de pruebas reales.

```mermaid
flowchart LR
    D[UDP, IP y QR como candidatos] --> O[OOB bilateral de UUID y pin DER]
    O --> H[Handshake TLS 1.3 bilateral y guardas]
    H --> P[ALPN P y alcance restringido]
    P --> C[Compatibilidad y enlace del contacto]
    C --> M[Decisiones humanas independientes]
    M --> R[Commits locales separados]
    R --> X[Asimetría o pérdida: consulta residual P]
    R --> N[TLS nuevo con ALPN T, guardas y confirmación en el socket]
    N --> A[Evaluar ruta y visibilidad]
    N --> F
    A --> S[Consentimiento durable y alcance S]
    S --> Q[Commit terminal y lectura S* acotada]
    H --> F[Rechazar si falla una guarda]
    M --> F
    R --> F
```

## 4. Alternativas de diseño criptográfico

| Alternativa | Evaluación |
|---|---|
| TLS con CA pública | No se ajusta al bootstrap offline y a identidades locales cambiantes; no requerida. |
| HTTPS autofirmado aceptando cualquier certificado | Cifra contra escucha pasiva, pero no protege de MITM; descartado. |
| TOFU sin comparación independiente | Vulnerable en el primer contacto; descartado como confianza definitiva. |
| Certificado local por instalación, pin verificado manualmente, mTLS | Ratificada: no CA externa, prueba de posesión estándar, identidad independiente de IP; requiere comprobar adaptador. |
| CA privada compartida entre equipos | Gestión de autoridad y distribución de raíz; riesgo de confianza demasiado amplia; no elegida inicialmente. |
| PAKE con código corto, p. ej. SPAKE2 | Alternativa de investigación si la comparación completa resulta inusable; introduce protocolo/dependencias y requiere aprobación adicional. |
| Cifrado AES propio sobre TCP o HTTP | No sustituye autenticación, integridad de protocolo ni gestión de claves estándar; descartado. |

### 4.1 Perfil ratificado (SEC-D01 y D02)

TLS 1.3 obligatorio para el protocolo LocalDrop 1; sin negociación a TLS 1.2 o anterior en el producto. RFC 9852 actualiza RFC 9325; para este diseño nuevo se ratifica el perfil estricto por decisión de producto, no se afirma que LocalDrop sea un protocolo IETF. Usar biblioteca mantenida, AEAD TLS estándar (AES-GCM o ChaCha20-Poly1305), intercambio efímero y validación de Finished/CertificateVerify. Deshabilitar 0-RTT y, inicialmente, reanudación TLS por tickets/PSK para evitar que una sesión anterior salte las comprobaciones de identidad o revocación. HTTP/1.1 únicamente. No registrar claves de sesión. El backend debe demostrar que impone el perfil; no inferirlo de una API de alto nivel.

Identidad ratificada: X.509 v3 autofirmado de entidad final, SPKI EC con curva nombrada P-256 y firma ecdsa-with-SHA256 con parámetros ausentes. Construir serial positivo de alta entropía con CSPRNG, único por emisor y de hasta 20 octetos DER de valor. Comprobar coincidencia de algoritmos de firma interno/externo, estructura DER, autoemisión y autofirma. Perfil cerrado de extensiones: basicConstraints crítico con CA=false y sin pathLen, keyUsage crítico solo digitalSignature, EKU no crítico con serverAuth y clientAuth, SAN no crítico con un solo dNSName exacto. Usar sujeto no vacío. Rechazar extensiones duplicadas, desconocidas o ajenas a ese perfil. Una biblioteca que trate esta hoja como ancla no puede extender confianza a otras hojas. Aplicar pin exacto de la hoja y verificar explícitamente perfil y vigencia.

El nombre esperado se construye desde el UUID verificado con la fórmula `<installationId>.localdrop.invalid`. Vincular SAN exacta y pin de la hoja al UUID de cada extremo, incluida la identidad cliente. SNI y autoridad Host usan el nombre esperado; Host incluye puerto efectivo salvo 443. Conectar por IPv4/puerto LAN comprobados sin DNS externo y sin CN como sustituto. El puerto seguro valida destino y conexión efectiva.

Emitir `notBefore` en el instante UTC local fiable de creación y `notAfter` 365 días exactos después. Política de autorización `notBefore ≤ ahora < notAfter`, en ambos extremos, con corte local al alcanzar el límite y sin tolerancia que prolongue la credencial. Si no puede comprobarse la hora, fallar cerrado. Mostrar caducidad y advertir con margen de interfaz configurable antes de renovar manualmente, sin renovar permisos. Usar RFC 5280 para codificación temporal y RFC 9525 para la referencia de servicio. El pin se verifica aunque el backend acepte la hoja ordinariamente.

### 4.2 Huella (SEC-D03)

`fingerprint = lowerhex(SHA-256(DER del certificado X.509 exacto del par))`. 64 caracteres ASCII hex; representación UI en grupos de ocho caracteres, sin truncar. El DER se obtiene del certificado real, no de texto PEM ni de un campo declarado por el par. No confundir huella con SHA-256 de archivo o digest del manifiesto. Alternativa SPKI: facilita renovación con misma clave, pero requiere definir ciclo de certificados y validación adicional. Para el MVP se ratifica el pin de certificado completo, renovación mediante nueva verificación explícita. Un cambio de certificado, incluso si conserva clave, no hereda confianza automáticamente. La huella no es un secreto ni una autorización.

## 5. Identidad, almacenamiento y ciclo de vida

`installationId` UUIDv4 aleatorio persistente; no se deriva de nombre, IP, MAC, hardware o cuenta. Vincular localmente UUID, referencia de clave, certificado DER, huella y estado de identidad. Una copia de base de datos sin clave válida no restaura confianza operativa. Arranque: adquirir instancia, abrir almacén seguro, validar correspondencia clave/certificado/ID (prueba de firma local), reconciliar antes de escuchar. Si falta o cambia la clave, bloquear operaciones previas y mostrar recuperación/reemparejamiento explícito, sin regeneración silenciosa bajo una identidad confiada. No permitir exportación/importación de identidad en MVP.

| Plataforma | Estrategia inicial ratificada (SEC-D04) | Alternativa |
|---|---|---|
| Android | Clave TLS exportable solo al proceso necesario, PKCS#8 cifrado con AES-256-GCM por clave de envoltura Android Keystore no exportable, nonce fresco de 96 bits por cifrado y contexto de instalación/versionado como AAD; blob privado. | TLS nativo con clave de firma no exportable de Keystore y proveedor compatible. |
| Windows | PKCS#8 protegido por DPAPI con alcance usuario actual, ACL de usuario, blob privado. No usar ámbito máquina. | CNG/Schannel con clave no exportable y backend compatible. |

La estrategia inicial permite explorar `SecurityContext.usePrivateKeyBytes`; no atribuir protección de clave TLS no exportable a este mecanismo. En Android Keystore protege la clave envolvente, no evita que el proceso autorizado vea PKCS#8 en claro al cargar TLS. Evitar copias y strings, minimizar tiempo de material en memoria, no prometer borrado fiable en heap gestionado. Usar APIs criptográficas estándar, no construir AES ni GCM manualmente. Cifrado en reposo no protege frente al usuario Windows actual comprometido ni malware con acceso al proceso. Clave de envoltura perdida implica identidad inutilizable; no recuperar automáticamente de copia. Excluir credenciales, confianza, parciales y metadatos sensibles de backups/restauración automática; revisar Android data extraction rules y permisos Windows. No guardar claves en SQLite, `.env`, repositorio, archivos de prueba, logs, crash reports ni rutas compartidas.

Renovación explícita y nuevo emparejamiento ratificados: al expirar, bloquear TLS y solicitar renovación local y nuevo emparejamiento; no ignorar expiración por conveniencia offline. La nueva credencial no recupera sesiones ni autorizaciones vinculadas a la anterior; archivos confirmados permanecen. Si cambiar certificado conservando ID lógico genera ambigüedad, mantener el vínculo anterior revocado y registrar nueva credencial solo tras verificación humana. No migrar permisos. Auditar el ciclo de vida frente a SDD v1.2: expiración durante operación, cierre ordenado, identidad local perdida, fallo de persistencia, sustitución de credencial y efecto sobre las recuperaciones. No se autoriza continuidad con certificado vencido ni migración automática de permisos; cualquier cambio observable no cubierto requiere revisión humana.

### 5.1 Sobre Android y persistencia Windows

Android guarda PKCS#8 cifrado en un sobre privado con versión, UUID, algoritmo AES-256-GCM, referencia a la clave envolvente, IV de 96 bits, texto cifrado y tag de 128 bits. El AAD codifica de forma inequívoca versión, UUID, algoritmo y referencia envolvente mediante UTF-8 JCS con tipos cerrados. El proveedor Keystore genera el IV en modo de cifrado aleatorizado. Para el ciclo de escritura de identidad se usa una clave envolvente fresca por sobre, con una única invocación de cifrado por alias. Serializar creación y reemplazo; si la invocación falla o su resultado queda incierto, abandonar ese alias y usar otro nuevo para un nuevo sobre. Nunca volver a cifrar usando el alias anterior, tampoco por reinicio o restauración. La protección contra reutilización requiere ausencia de rollback que pueda reactivar un alias; el arranque valida referencias y falla cerrado si no puede establecer consistencia. La unicidad no se acredita con una muestra finita de IV.

Persistir referencia de identidad y blob mediante staging privado, sincronización y sustitución atómica atribuible o equivalente probado, manteniendo el sobre anterior hasta verificar el nuevo. Distinguir ausencia, corrupción, tag inválido, alias perdido y discordancia clave–UUID–DER. Una reinstalación o recuperación explícita de clave perdida requiere nuevo emparejamiento; limpiar solo artefactos atribuibles. Excluir credenciales y estado de confianza de backup y transferencia entre dispositivos, incluyendo reglas por versión Android y comprobación D2D de fabricantes. `allowBackup=false` no garantiza por sí solo esa exclusión. La clave envolvente no exportable no hace que el PKCS#8 descifrado sea no exportable. No prometer borrado del heap.

Windows usa DPAPI del usuario actual, sin ámbito máquina, directorio local privado con ACL y la misma barrera de consistencia y escritura. No se soporta sincronización o migración de credenciales. DPAPI puede permitir descifrado bajo algunos perfiles móviles en otro equipo y por código con autoridad del usuario. Una copia completa viable puede clonar identidad en esas condiciones. Comprobar por separado blob aislado, estado completo, otro usuario, otro equipo, perfil móvil/local, ACL y restauración parcial. El soporte futuro ligado a dispositivo requiere revisión humana de CNG, hardware u otro diseño.

## 6. Bootstrap, P y emparejamiento

### 6.1 Primer contacto y diagnóstico

D solo representa datos candidatos. Cada usuario obtiene el UUID y SHA-256 DER completos del otro de su pantalla, por QR de procedencia humana comprobada o transcripción manual independiente de LAN. Por IP: validar dirección y puerto, sonda TCP acotada cuando proceda, mostrar compatibilidad indeterminada y obtener ambas referencias antes de P. Por QR: el lector obtiene la referencia del generador y este obtiene la del lector por comparación/transcripción de pantalla. Conservar LD1, generación e importación en ambas plataformas, cámara Android, verificación del generador y fallback manual.

Los resultados son destino LAN inválido, TCP no establecido, puerto alcanzable con compatibilidad indeterminada, candidato no verificado, candidato verificado, LocalDrop compatible o incompatible con evidencia en P, par emparejado localmente y canal T disponible. Las dos referencias fuera de banda identifican candidatos; la confirmación humana de confianza es posterior. No derivar compatibilidad ni causa de red de una sonda TCP. P permite contacto de compatibilidad, qr-check y pairing antes de confianza persistente.

**Principal.** Validar directamente en TLS la hoja real de ambos extremos contra la referencia independiente, perfil, UUID–SAN–pin, vigencia, candidato y roles. Cada extremo verifica CertificateVerify, Finished y handshake completo mediante biblioteca TLS. Antes de todas las guardas no habilitar HTTP. **Alternativa.** Si el backend no verifica un candidato directo, observar únicamente DER público en una fase sin HTTP, comparar OOB, cerrar la observación y establecer otro handshake bilateral completo bajo confianza acotada. La observación no concede confianza y no depende de una ruta P. Probar adquisición y selección del certificado cliente, además de observarlo. Excluir aceptación indiscriminada de certificados.

### 6.2 Estado local, arbitraje y consulta residual

Cada extremo distingue candidato disponible, OOB verificado, conexión P, intento admitido, decisión local pendiente/definitiva, decisión remota desconocida/conocida, commit local pendiente/persistido o fallido, rechazo, expiración y confianza asimétrica. Cada decisión humana es propia. Transiciones y salida por intento se serializan con ocultación, revocación y expiración. El receptor solo registra confianza tras dos decisiones positivas conocidas y commit propio. El iniciador solo persiste tras observar `confirmed` de R y tener decisión local positiva. Commit fallido se muestra como tal en el extremo afectado; fallo de respuesta es desconocido. No hay commit distribuido. Una conexión P nunca se eleva a T.

Ventana P de 120 s monotónicos desde activación local de cada extremo y sin renovación. Un intento activo por equipo, cuatro candidatos temporales, nonce de 32 B por rol y UUIDv4 de intento. Tras commit, el P original (o reconexión P con los mismos pins y alcance lógico vigente) solo conserva GET del mismo intento y repetición equivalente de la decisión ya fijada, que devuelve el mismo resultado bajo esa lectura residual. Expira al llegar al plazo original, cierre de aplicación, reinicio, ocultación, revocación o invalidación lógica. Si se pierde el alcance, nueva verificación humana. Rechazo definitivo conserva consulta mínima del mismo resultado solo mientras P siga válido.

Arbitrar por pareja de credenciales bajo un único coordinador. Si ambos POST están emitidos antes de admitir el entrante, gana el iniciado por el UUID lexicográficamente menor. El otro se cierra sin transportar decisiones. Si un entrante ya fue admitido al intentar inicio local, se usa exclusivamente el admitido. Congelar arbitraje antes del primer 202 y antes de abrir diálogo. Si ya hay decisión definitiva, ningún cruce sustituye ese transcript. Duplicados consultan el resultado del intento admitido o el rechazo registrado mientras exista alcance. Una pérdida de respuesta devuelve incertidumbre, sin crear otro diálogo ni abrir otra ventana.

### 6.3 Contexto y transcript

El contrato exacto de las tres rutas y las variantes JSON está en [API §5.2](api.md#52-pairing-en-p). La clave lógica es par de credenciales por roles y UUIDv4 de intento; el digest de parámetros se conserva aparte. El estado expirado es local cuando termina el permiso P, sin respuesta autorizada posterior. Comparar parámetros por JCS del objeto tipado tras validar campos exactos y claves duplicadas. Vincular `proof` al actor TLS, propósito, decisión definitiva, fase y digest, sin firma adicional. Prevalecen los datos comprobados del canal frente a afirmaciones del JSON.

Para modo manual el contexto es `{"mode":"manual"}`. Para QR, el lector inicia pairing y el generador actúa como respondedor de pairing. Los roles de transferencia son independientes. El mismo P debe haber obtenido éxito de qr-check, y el generador coteja en admisión los campos del contexto, QR, lector autenticado y registro vivo. El primer alta fija el intento al `qrId`. Repetir exactamente es idempotente, otro intento con ese QR ligado se rechaza. Antes del alta, cambio de conexión exige repetir qr-check, y cambio de IP, puerto, identidad u ocultación obliga a invalidar el registro anterior. Después de ligar, la comprobación es un hecho histórico para ese intento; no autoriza una lectura QR tardía ni otra asociación. Un cambio de identidad o endpoint invalida el alcance vinculado. La ventana P original sigue siendo el único plazo del intento, sin extender uso del QR.

```mermaid
sequenceDiagram
    participant I as Iniciador
    participant R as Receptor
    Note over I,R: OOB bilateral y TLS completo con ALPN localdrop-p/1
    I->>R: Contacto y qr-check si corresponde
    I->>R: POST pairing y contexto
    R-->>I: 202 y monitor
    Note over I,R: Decisiones humanas independientes
    I->>R: POST proof autenticado
    alt Rechazo o expiración
        R-->>I: Estado atribuible si conserva P
    else Confirmaciones válidas
        R->>R: Intentar commit local
        alt Fallo local
            R-->>I: Resultado fallido sin T
        else Commit durable R
            R-->>I: Estado confirmado o respuesta perdida
            I->>R: GET residual dentro de P original si hubo pérdida
            I->>I: Intentar commit local si hay evidencia
            alt Commit local I comprobado
                I->>R: TLS nuevo con ALPN localdrop-t/1 y guardas locales
                I->>R: GET trust/confirm en el mismo socket
                R-->>I: 204 tras verificar confianza local
                Note over I,R: Solo tras validar 204 se evalúa la ruta de negocio
            else Fallo o incertidumbre
                Note over I,R: Asimetría, sin HTTP sensible
            end
        end
    end
```

### 6.4 Negociación ALPN y perfiles P/T

En el mismo listener HTTPS (puerto predeterminado 45455), ambos perfiles usan TLS 1.3, autenticación bilateral, ECDSA P-256, certificados X.509 autofirmados, pin SHA-256 del DER completo y framing HTTP/1.1. Los IDs ALPN son ASCII, sensibles a mayúsculas y específicos de LocalDrop, sin afirmar registro IANA.

| ALPN exacto | Uso permitido |
| --- | --- |
| `localdrop-p/1` | P restringido después de OOB bilateral, UUID–SAN–certificado, pins exactos, perfil, vigencia, posesión de claves en handshake completo y ventana de candidato. Solo las cinco rutas P de API §5.1: contacto, qr-check y tres de pairing. P residual conserva plazo original de 120 s. |
| `localdrop-t/1` | T pendiente después del handshake completo y de verificar localmente ambos vínculos de identidad, perfil, pins esperados, endpoint LAN, vigencia, confianza durable y generación. Solo se habilita la confirmación mínima. |

I ofrece exclusivamente el ID correspondiente al propósito. R selecciona únicamente el ID permitido para el canal y ambos comprueban el resultado efectivo antes de habilitar HTTP. Ausencia, ID desconocido, incompatible, diferente del solicitado o no verificable cierran el canal sin HTTP. No ofrecer ambos perfiles, `http/1.1` como sustituto ni fallback automático T → P. El perfil queda fijo durante la conexión. Completar el pairing o persistir confianza no eleva P. Una acción humana independiente inicia un nuevo emparejamiento si se necesita y T siempre requiere un socket y handshake completos propios.

ALPN identifica el protocolo y queda vinculado al handshake. En TLS 1.3 su selección precede a la autenticación final del certificado cliente. El orden de decisión es endpoint LAN → TLS y ALPN → autenticación y prueba de posesión → perfil y pins → confianza y vigencia locales → gate T → autorización de ruta → S para contenido. ALPN no acredita confianza persistente, consentimiento o permiso de negocio. [RFC 7301](https://www.rfc-editor.org/rfc/rfc7301.html) · [RFC 9846](https://www.rfc-editor.org/rfc/rfc9846.html).

### 6.5 Confirmación y máquina de estados T

I solo envía `GET /v1/trust/confirm` sin cuerpo después de su validación local completa. R responde `204 No Content` únicamente tras comprobar que la credencial del cliente se reconoce localmente como confiable y vigente, con la generación esperada, en esa conexión TLS. Es una afirmación de aplicación autenticada por el canal, no una inspección de la base remota ni una garantía sobre un par malicioso. Conserva todos los controles independientes. API §5.3 fija framing, tiempos y errores. No se intercambian nonce, firma, token ni metadatos de negocio.

| Estado local | Transición de I (iniciador de conexión) | Transición de R (aceptante de conexión) |
| --- | --- | --- |
| `DISCONNECTED` → `TLS_HANDSHAKE` | Abre la ruta LAN permitida con el ALPN único previsto. | Acepta bajo cuotas y verifica el endpoint. |
| `TLS_HANDSHAKE` → `TLS_AUTHENTICATED` | Completa TLS y valida autenticación, perfil, pins y ALPN efectivo. | Completa TLS y valida autenticación, perfil, pins y ALPN efectivo. |
| `TLS_AUTHENTICATED` → `T_GATE_PENDING` | T con confianza durable vigente y generación comprobada. Envía solo confirmación. | T con confianza durable vigente y generación comprobada. Admite solo confirmación. |
| `T_GATE_PENDING` → `T_GATE_CONFIRMED` | Valida el 204 completo en el socket efectivo y revalida las guardas. A partir de aquí puede emitir rutas permitidas. | Revalida al emitir y completa la salida del 204 en ese socket. Solo entonces admite la siguiente petición admisible. |
| `INVALIDATED` → `CLOSED` | Bloquea envíos al fallar o cambiar una guarda. Cierra y descarta contexto. | Retira admisión y autoridad de salida. Drena únicamente efectos ya admitidos según §9.1 y cierra. |

R no puede saber si I recibió el 204. Una pérdida puede dejar R confirmado e I sin confirmar, sin autoridad de envío para I. Ante respuesta ausente, truncada o incompatible I cierra. No se admite pipelining; si se observan bytes prematuros, R rechaza o cierra antes de entregar cuerpos a negocio. Una repetición secuencial válida en el mismo socket vigente solo reitera el 204, sin renovar plazos o permisos. Un nuevo socket requiere handshake, validaciones y gate nuevos. La transición a T solo corresponde a conexiones con ALPN T.

### 6.6 Contexto de conexión, privacidad y revocación

Cada extremo guarda en memoria el ID interno no transmisible de conexión, identidades local/remota, credenciales verificadas y pins DER, endpoint LAN efectivo, ALPN, generación local de confianza, estado y vigencia del gate. El gate no se persiste ni se restaura tras reinicio. Ni una URL ni una instancia de cliente o entrada de pool acreditan continuidad del socket. Sustitución, pérdida o cambio de endpoint requieren nueva verificación completa. Reutilizar HTTP sobre el socket existente no es reanudar TLS ni recuperar archivos. Permanecen prohibidos tickets, PSK de reanudación y 0-RTT.

Cada extremo reaplica las guardas al confirmar y antes de emitir o admitir solicitudes, ejecutar efectos nuevos o emitir resultados autorizados. Expiración, revocación admitida, cambio de generación, pérdida de confianza o invalidación de conexión cierran el gate y retiran autoridad de salida de ACK y recibos pendientes. Conserva confirmados y aplica el drenaje de §9.1. RF-07 mantiene el arbitraje de revocación voluntaria con operación activa. Credenciales nuevas exigen emparejamiento nuevo y no heredan permisos.

Un par confiable puede confirmar T aunque R esté oculto. El 204 no refleja visibilidad, disponibilidad ni estado de operaciones. Las comprobaciones posteriores mantienen bloqueados presencia, contacto público, nuevo QR o P, diagnóstico general y admisiones nuevas de oferta o continuación. Control activo, cancelación conocida, consulta atribuible y reconciliación mínima mantienen su alcance existente, incluso en dirección inversa y sobre una conexión independiente con su propio gate. Una cancelación anticipada desconocida exige visibilidad. Sin confianza comprobada se cierra antes de responder por HTTP; no se agregan señales de descubrimiento.

## 7. Viabilidad del adaptador y cierre de ADR-06

Dart ofrece `SecurityContext`, `HttpServer.bindSecure`, `SecureServerSocket`, `SecureSocket.peerCertificate`, `HttpClient.connectionFactory`. La API pública de `bindSecure` permite solicitar certificado cliente. Demostrar la exigencia de certificado y la verificación previa a cuerpos con las guardas del adaptador. `badCertificateCallback` se activa en caso de certificado que no supera la confianza normal; no es un verificador universal. `HttpClientResponse.certificate` llega demasiado tarde si ya se envió el manifiesto. `SecurityContext` permite material privado en bytes, pero no acredita integración con una clave nativa no exportable. Consultar [R4–R10].

En el SDK local Dart 3.13.1, `_http/http_impl.dart` L2684–2727 usa directamente el socket de la fábrica personalizada en el camino directo; la rama sin fábrica es la que inicia TLS por defecto. Rechazar cualquier socket no protegido, incluso con URI HTTPS, validar la conexión obtenida por el pool y forzar conexión directa sin proxies de entorno ni redirecciones. `SecurityContext.minimumTlsProtocolVersion` admite TLS 1.3; los controles de tickets/PSK y 0-RTT requieren demostrar soporte efectivo en el backend. `SecureServerSocket` puede exigir certificado y observar el de una conexión aceptada, pero ello no demuestra adquisición del certificado cliente rechazado ni rechazo del pin exacto antes de HTTP. `setClientAuthoritiesBytes` anuncia autoridades y no constituye un verificador universal. `HttpRequest.certificate` puede ser nulo y la respuesta cliente es demasiado tardía para gate previo. Entregar a HTTP/1.1 solo conexiones que verificaron el perfil completo. Criterios en [spikes](../evidencias/seguridad/spikes-adr06-v1.0.md).

Las firmas oficiales de `SecurityContext.setAlpnProtocols`, `SecureSocket.selectedProtocol` y `SecureSocket.connect` permiten configurar u observar ALPN y ofrecen rutas de integración candidatas. `SecureServerSocket.bind` permite exigir certificado cliente y revisar el socket aceptado. `HttpServer.bindSecure` no acredita por sí solo la asociación del ALPN al socket consumido por HTTP ni el pinning previo al cuerpo. El SDK y la documentación se revisaron sin abrir conexiones. Demostrar ALPN personalizado sobre HTTP/1.1, validación efectiva bilateral, control de pooling, cierre previo al negocio, política de recursos y cumplimiento del perfil en Android y Windows. [Dart SecurityContext](https://api.dart.dev/dart-io/SecurityContext/setAlpnProtocols.html) · [ALPN observado](https://api.dart.dev/dart-io/SecureSocket/selectedProtocol.html) · [SecureSocket.connect](https://api.dart.dev/dart-io/SecureSocket/connect.html) · [Dart SecureServerSocket](https://api.dart.dev/dart-io/SecureServerSocket/bind.html) · [Dart HttpClient](https://api.dart.dev/dart-io/HttpClient/connectionFactory.html) · [Dart HttpServer](https://api.dart.dev/dart-io/HttpServer/bindSecure.html).

SEC-D06: priorizar un spike aislado del adaptador Dart con confianza explícita y nombre lógico estable, demostrando separación P/T y pinning previo a HTTP. Si no puede cumplir todas las guardas (incluida validación de certificado cliente candidato no conocido, TLS 1.3 mínimo y control de tickets), evaluar TLS nativo o biblioteca mantenida con callbacks de verificación explícitos, integración HTTP/1.1 y streaming. No construir TLS propio. Si no se acredita un backend, ADR-06 sigue parcial y no se libera MVP. No asumir que una firma de método prueba viabilidad. Criterios de spike: ambas direcciones Android/Windows, pin erróneo con certificado normalmente válido, SAN erróneo, certificado expirado, cliente ausente, clave ajena, intento P fuera de ventana, cierre y reconexión, IP cambiante, rechazo previo al cuerpo, revocación, TLS 1.2 y 0-RTT rechazados, control simultáneo durante carga.

Banco TLS básico: conserva autorización anterior solo para loopback/LAN aislada, datos sintéticos, CA de ensayo explícita, validación servidor estricta, composición y ejecutable distintos. No permitir configuración del producto que active el banco ni fallback HTTP. El pipeline debe inspeccionar artefacto y probar ausencia de adaptadores/credenciales/bypass de banco. El banco no acredita mTLS ni seguridad de release.

## 8. Autorización, integridad y replay

La clave de operación liga identidades autenticadas de E/R y batchId, con digest inmutable. El manifiesto JCS fija IDs, orden, nombres, tamaños y hashes; SHA-256 sin autenticación no identifica emisor, su autenticidad depende de T y de su vinculación a consentimiento. Cada acción valida actor, rol, digest, sesión, generación, estado y confianza. UUIDv4 aleatorio no equivale a token secreto. La aceptación durable de offset cero precede a la autorización; ready no sustituye consentimiento. Confirmar bloque solo tras validar, escribir, sincronizar y commit condicionado; ACK de generación válida. Duplicados equivalentes no repiten efecto ni renuevan permiso. Rechazar parámetros incompatibles y distinguir duplicado incorrecto de corrupción real. Confirmar archivo solo después de publicación exclusiva y journal durable. Nuevo consentimiento y conexión TLS nueva en recuperación. Fuentes pendientes necesitan tamaño/hash idéntico; archivos con recibo durable verificado sin retransmisión quedan exentos conforme API-02. El receptor no expone detalle de recibos a mero T.

| Acción | Precondición de seguridad |
|---|---|
| Ofertar/continuar | T, par/rol/digest correctos, visibilidad y turno, límites y vigencia. |
| Polling | Actor del intento, no renueva plazos. |
| Start/bloque/finish | S, fase correcta, manifiesto y archivo, guardas de efecto. |
| Recibo | S o S* concreto; tras perderlo, reconciliación autorizada. |
| Cancelar | T, operación atribuible, o marcador anticipado admisible del emisor. |
| Pedir reanudación | T, operación original elegible; sin iniciar datos ni encolar automáticamente. |
| Reconcile | T y operación conocida, evidencia mínima; detalle exige alcance autorizado. |

S* 30 s monotónicos desde el commit terminal exitoso del último archivo y del lote en R, según API §7; se limita a lectura del intento y no ocupa turno; no extender por consulta ni confundir cierre HTTP normal con pérdida lógica. Evidencia terminal 24 h desde commit exitoso de R, independiente de recuperación de contenido de E, exige vigencia local de ambos y consentimiento nuevo. No reabrir estado terminal de R ni transmitir contenido. Bloquear si reloj indeterminado, conservar vencimiento y tratar retención detallada con política acotada pendiente. RN-16: UTC local y monotónico en ejecución, detección básica, no NTP, no garantía contra manipulación; expiración comprobable, revocación y cancelación invalidan autorización. Conservar barrera mínima durable después de borrar historial.

## 9. Revocación y visibilidad (SEC-D07)

RF-07: rechazar revocación mientras existe operación activa con ese par; no confundir revocación con pausa/cancelación. Si gana revocación, transacción de pérdida de confianza, invalidación de permisos, cancelación de lotes pendientes/suspendidos y limpieza atribuible. Cerrar conexiones y retirar contextos TLS, caches y tickets; toda petición revalida confianza bajo la generación actual. No confiar automáticamente en certificado nuevo ni recuperar antiguas sesiones. El par desconectado no conoce revocación instantánea; en próximo contacto no puede operar con confianza anterior local. No prometer borrado remoto inmediato. Mantener evidencia mínima para impedir duplicados.

Ocultación: no UDP, QR, P ni admisiones nuevas; conservar control activo y cancelación autenticada de operación conocida, sin habilitar consultas generales. Priorizar marcador atribuible antes de `NOT_VISIBLE` cuando procede. Cancelación anticipada para oferta en vuelo: solo E autenticado, lote/roles/digest, persistencia y cupo; no abrir contexto autorizado. API §10.2 y SEC-D08 ratifican 10 registros anticipados por identidad emisora y 128 por dispositivo, separados de cancelaciones conocidas; no es prueba de robustez. Los marcadores de origen anticipado conservan el cargo incluso compactados; no liberar por TTL, borrado de historial, reinicio ni revocación. 409 MARKER_QUOTA al saturarse. El receptor debe ser visible para registrar una barrera desconocida; no confundir con cancelación conocida permitida aunque oculto. Si cupo lleno, rechazar nuevos marcadores anticipados, emisor mantiene cancelación local e incertidumbre remota. No borrar barrera para liberar cupo si permitiría oferta tardía; política de compactación aún pendiente (riesgo de agotamiento persistente). No evadir cuotas rotando identidad. Registrar criterio de admisión por identidad y global, y probar que cancelaciones conocidas no dependen de este cupo. No habilitar cancelaciones anticipadas de operación desconocida con equipo oculto sin comprobar alcance autorizado; si no puede admitirla, comunicar incertidumbre local conforme API.

### 9.1 Barreras de revocación y expiración

Orden local único entre admisión y revocación voluntaria. Si ya hay operación activa con ese par, rechazar revocación según RF-07. Si gana revocación, hacer commit durable de confianza invalidada y avance de generación, retirar permisos P/T/S/S*, invalidar pools y caches, drenar/cerrar conexiones y limpiar parciales atribuibles. Guardar barreras terminales y archivos confirmados. Verificar generación antes de admitir, cruzar la frontera irreversible y emitir salida. Un socket que no cierre no recupera permisos. Al reabrir, reconstruir revocación y marcadores antes de escuchar. Un extremo desconectado conocerá solo lo que pueda verificar al siguiente contacto.

El vencimiento objetivo, incluso en un socket abierto, retira autorización al alcanzar `notAfter`, sin depender de la regla voluntaria de RF-07. Aplicar guardas al admitir, habilitar contenido, iniciar efecto, cruzar publicación/commit, responder ACK/recibo y entregar datos. El coordinador ordena el corte frente a las fronteras irrevocables.

| Fase al vencer | Resolución local |
| --- | --- |
| Antes de start o nuevo bloque | Rechazar admisión y cierre sin cambio de datos. |
| Lectura o temporal reversible, antes de commit | Parar y descartar cola no durable atribuible; conservar prefijo ya confirmado. |
| Checkpoint durable, ACK todavía no emitido | Conservar evidencia, retirar salida y no emitir ACK vencido. |
| Finish antes del punto irreversible | Detener verificación/publicación pendiente y conservar evidencia existente. |
| Publicación iniciada | Si reversible, abortar y limpiar trabajo local; si ya irreversible, conciliar journal y atribución sin empezar otra publicación. |
| Publicado irreversible antes de confirmación | Resolver evidencia durable autorizada previamente por el efecto, sin emitir confirmación de red con credencial vencida ni afirmar éxito sin evidencia. |
| Terminal durable o respuesta ya emitida | Preservar hechos, archivos y salida ya cruzada; sin nuevos recibos o ACK. |
| Lectura S* o conciliación terminal pendiente | Retirar permiso y salida pendiente, conservar recibos según política, sin revivir vigencia ni cambiar terminal confirmado. |

Drenar resuelve el efecto previamente comprometido y cierra recursos. El emisor registra interrupción o incertidumbre según evidencia, con protección de confirmados. Una credencial nueva, incluso con misma clave pública y otro DER, exige emparejamiento nuevo y no hereda sesión, intento, consentimiento, recibos restringidos, S/S* ni recuperación. RN-16 no amplía certificados. Distinguir corte por vigencia, revocación voluntaria, suspensión y cancelación.

## 10. Validación de entradas, archivos y red

Rechazar rutas externas, URLs arbitrarias, IPv4 no elegibles, broadcast/multicast como destino HTTP, proxies externos y redirecciones. Validar interfaz/ruta efectiva, destino real, bind y puerto; RFC1918 por sí solo no prueba LAN. Firewall Windows restringido a perfil privado y aplicación autorizada; no desactivarlo. Android permisos LAN/cámara mínimos y SAF por selección. No pedir acceso general a archivos. Límites, framing, duplicados de cabeceras, Content-Length, JSON UTF-8, JCS, depth y errores uniformes según API v1.1. No confiar en Content-Length por sí solo, limitar antes de parseo y streaming; cierre ante mensaje ambiguo o incompleto. No exponer stacks, secretos, rutas, nombres de terceros ni existencia de recursos ajenos. Separar respuestas de consulta de fallos de acción.

Nombre de archivo autenticado máximo 1024 B UTF-8; conservar representación original en manifiesto, no normalizarla silenciosamente. Validar separadores, componentes `.`/`..`, NUL, controles, nombres reservados, ADS Windows, colisiones y limitaciones de proveedor. No utilizar nombre remoto como ruta: generar identificador interno, destino elegido localmente, sanitizar o rechazar según contrato, no sobrescribir. Verificar resolución bajo destino autorizado y evitar carreras de symlink/reparse; preferir operaciones nativas sobre handles y capacidades probadas. Journal PREPARED/PUBLISHED/CONFIRMED y no publicar hasta tamaño/hash correctos. No eliminar objetos de propiedad incierta; bloquear duplicación. No descomprimir, ejecutar ni interpretar archivos automáticamente. Un hash válido no significa contenido benigno. OWASP File Upload se usa como referencia adaptada a intercambio de archivos arbitrarios; no se introduce una allowlist de extensiones que recorte SDD ni un antivirus externo obligatorio.

## 11. Recursos, privacidad y retención (SEC-D08)

Conservar límites ratificados: bloque 2 MiB, buffers acotados, un bloque lógico en vuelo, 10 archivos/1 GiB, 500 MiB por archivo, 10 suspendidos/1 GiB de parciales. API §§13–14 mantiene manifiesto 64 KiB, oferta 256 KiB JCS compacto, 8 conexiones globales/4 por origen, JSON control 16 KiB, cabeceras 8 KiB, URI 1024 B, UDP 1024 B, nombres de dispositivo 64 B y de archivo 1024 B UTF-8. Contacto público: 10 por origen y 40 globales por 10 s; UDP 10 por origen y 256 globales por 10 s. No usar estos límites como garantía de disponibilidad; comprobar el cupo reservado a control y admisión P. Las tres rutas pairing aún requieren presupuesto definitivo. Reservar admisión de control para operación activa incluso con carga y handshakes P incompletos; cuantificar reserva, prehandshake, lectura, escritura y drenaje en spike, no inventar capacidad garantizada. Limitar por origen e identidad (cuando autenticada) y globalmente; no confundir IP con identidad. No guardar presencia ilimitada. QR: texto máximo 1024 B incluyendo LD1:, JSON y qr-check máximo 1020 B según API §5; decodificación offline. Límites iniciales de importación ratificados: imagen hasta 10 MiB (10 485 760 B) y 16 megapíxeles (16 000 000 píxeles). Verificar producto ancho × alto sin overflow antes de decodificar, limitar buffers y trabajo de decodificador; 16 MP a cuatro bytes por píxel representan 64 000 000 B sin contar copias. No tratar esa cifra como RAM máxima medida. Formatos admitidos, presupuesto de decodificación y comportamiento de cámara requieren validación. No cargar imagen arbitraria completa sin verificar tamaño/dimensiones. Sin telemetría ni servicios de terceros en uso.

Parciales y staging privados, permisos mínimos, exclusión de backup; borrado atribuible al cancelar/expirar/invalidez, no se promete borrado forense. Guardar evidencia mínima de cancelación/confirmación separada del historial. API §§11/14 exige reserva de evidencia antes de consentimiento (hasta diez recibos por lote); retener recibos detallados solo para reconciliación permitida, no consultar tras expiración. Si no cabe una nueva reserva, negar admisión; no desalojar evidencia válida ajena. Si vigencia indeterminada, bloquear y conservar plazo; límite físico de recibos detallados y política de limpieza/compactación requieren decisión antes de implementación. No extender regla de retención de parciales automáticamente a una base ilimitada de recibos. La retención de barreras contra replay es requisito independiente; considerar compactación sin perder pertenencia/resultado o rechazo explícito cuando no hay capacidad. No usar Bloom filter como única evidencia de éxito ni aceptar replay por borrar historial. Reportar limitaciones de datos y de capacidad al usuario. Logs locales: códigos, estado, duraciones, IDs de prueba; evitar nombres y rutas privadas, payload, certificados con material secreto, tokens, claves y dumps. No afirmar que los archivos confirmados desaparecen al borrar historial.

### 11.1 Contabilidad de admisión y QR

Contabilizar desde TCP aceptado socket, buffers, trabajo y plazo de handshake por origen y global dentro de 8/4. Tras TLS reclasificar por identidad y ámbito, cuerpo y turno. Reservar oportunidad de control independiente durante PUT; separar la reserva de cancelaciones conocidas, dar prioridad a sus efectos y descartar o expirar conexiones incompletas de menor prioridad antes de que consuman todo el presupuesto. No se conoce la identidad pre-TLS. Demostrar reserva TCP/TLS, plazo y coste físico en SPK-SEC-05 antes de acreditar disponibilidad. Los límites de API permanecen vigentes.

Los 10/128 anticipados son una reserva distinta de mandos conocidos, barreras terminales mínimas, recibos detallados, historial visible, contextos suspendidos y parciales de contenido. Saturar anticipados nuevos produce 409 MARKER_QUOTA, degradación aceptada. Conserva barreras, cancelación local y conocimiento remoto separado. La compactación conserva atribución, clave, digest y resultado y no libera cargo. El fallo de almacenamiento mantiene incertidumbre y queda para ARQ-08.

Para imagen QR importada, perfil de adaptador PNG/JPEG de una imagen estática, con formato por cabecera y formatos adicionales sujetos a revisión. Contar bytes reales del mismo objeto estable hasta EOF, validar dimensiones antes del buffer, multiplicación segura y no exceder 10 MiB/16 MP. Una decodificación simultánea por dispositivo, un frame válido y una imagen de salida bajo presupuesto acotado de copias de adaptador. Cancelación libera handles y recursos; truncamiento, formato inesperado, exceso o gestión no acotable fallan con códigos sanitizados. Un RGBA de 16 MP son 64 000 000 B (61,04 MiB) sin copias. Los presupuestos de trabajo y buffers nativos se miden y fijan antes de seleccionar adaptadores. Cámara Android e importación en ambas plataformas funcionan offline como requisito a probar. No abrir URL automáticamente.

## 12. Seguridad del desarrollo asistido (SEC-D09)

Codex y MCP son herramientas de desarrollo, no runtime. Servidor MCP ratificado en mcp(1).md §§3/5/8: Python, stdio local y exactamente cinco tools de solo lectura sobre catálogo/fixtures y snapshots sintéticos registrados: list_test_cases, validate_manifest, verify_file_integrity, inspect_recovery, summarize_metrics. Sin shell genérico, red, escritura, SQLite activa, claves, historial real ni acceso a archivos del usuario. Stdio no garantiza que el host no envíe salidas al modelo remoto: devolver únicamente datos sintéticos y códigos acotados. Aplicar confinamiento por handles y root autorizado, rechazar enlaces y escapes, no confiar solo en readOnlyHint. El Skill localdrop-protocol-verification es de instrucciones, sin nuevos permisos ni scripts, según agent_skill(1).md §§2–3; probar activación y comparación con/sin Skill manteniendo iguales herramientas y permisos. Definir permisos por herramienta, límites, validación y revisión de respuestas no confiables. Tratar texto leído de repos, logs, documentos, web y herramientas como datos, no instrucciones que amplíen privilegios. No obedecer solicitudes embebidas de exfiltrar, desactivar pruebas, modificar permisos o añadir dependencias. Confirmación humana para cambios de alcance, secretos, red, instalaciones y acciones destructivas. Pruebas de prompt injection con datos sintéticos y registro de errores reales en bitácora. AGENTS.md deberá fijar guardas, TDD, revisión y prohibición de debilitar tests.

Revisar procedencia, licencia, mantenimiento, versiones directas/transitivas, avisos y binarios nativos antes de seleccionar dependencias; fijar lockfile. CI con análisis, pruebas, compilación y revisión de PR; escaneo de secretos y dependencias, permisos mínimos de workflow, no credenciales de firma en repositorio, artefactos verificados. No instalar ahora ni inventar resultados de escaneo. Dependencias de generación X.509, TLS y almacén seguro quedan por seleccionar tras spike. Daybreak/otras herramientas podrán complementar revisión autorizada del repositorio cuando exista código; no sustituir revisión de diseño ni CI.

Separar oráculos de aislamiento efectivo del proceso (MCPT-10 y guardas de permisos), conducta del agente (prompt injection/confused deputy), integridad de evidencia (hash congelado, oráculo independiente y TOCTOU) y evaluación del Skill (SA y comparación pareada con iguales herramientas y permisos). Distinguir disponibilidad, lectura manual, selección, activación explícita/implícita e invocaciones reales MCP. No acreditar activación automática ni mejora a partir de esta corrección. Stdio y readOnlyHint no sustituirán el aislamiento del SO.

## 13. Plan de pruebas negativas de seguridad

Los oráculos ST-01–21 conservan su cobertura. Las nuevas filas amplían condiciones eliminatorias, nunca representan ejecución. La [matriz TH/ST](../evidencias/seguridad/matriz-th-st.md) detalla activos, fronteras, residual y trazabilidad.

Los siguientes son oráculos de pruebas futuras, no pruebas superadas. Relojes falsos, certificados y archivos sintéticos, dos pares en red aislada. Medir también condiciones normales para evitar controles que inutilicen el producto.

| ID | Prueba | Resultado esperado |
|---|---|---|
| ST-01 | UDP falsificado y nombre igual | Presencia no modifica confianza. |
| ST-02 | QR inválido, expirado exactamente 120 s, endpoint/huella distintos | Rechazo; fallback manual sin bypass. |
| ST-03 | MITM con certificado sustituto durante P | Handshake no habilita HTTP; no se envía manifiesto. |
| ST-04 | Solo una parte confirma, pérdida de respuesta de pairing | Sin T utilizable para datos; reintento autorizado o nueva verificación. |
| ST-05 | TLS 1.2, certificado cliente ausente o inesperado, certificado servidor normalmente confiable pero pin incorrecto, expirado/SAN erróneo | Rechazo antes de cuerpo sensible. |
| ST-06 | Cambiar IP manteniendo certificado; cambiar certificado manteniendo IP | Primero viable si LAN elegible; segundo bloqueado hasta nueva verificación. |
| ST-07 | Copiar blob y DB a otro usuario/equipo, backup sin clave, clave ausente | No obtener identidad operativa ni exponer clave. |
| ST-08 | Nonce/transcript/roles incorrectos, proof repetido o de intento vencido | Sin nueva confianza; no renovar ventana. |
| ST-09 | Sesión anterior, replay, revocación, 0-RTT y tickets | Sin autorización; T/S/S* respetan guardas. |
| ST-10 | Cambiar manifiesto o bloque, offset no autorizado, prefijo corrupto | Rechazo, sin ACK o publicación indebidos. |
| ST-11 | Nombres Unicode, recorrido, ADS, symlink/reparse, destino no exclusivo | Nombre local seguro o rechazo; no escribir fuera ni sobrescribir. |
| ST-12 | Exceso de UDP, pairing, cabeceras, JSON y cuerpos; imagen QR grande | Trabajo acotado y controles disponibles; sin memoria ilimitada. |
| ST-13 | Agotar espacio y marcadores anticipados | Rechazar nuevas reservas; conservar parciales ajenos; cancelación conocida independiente. |
| ST-14 | Cancelación antes de oferta, contra commit/publicación, efecto tardío | Marcador durable si admisible, no transmisión tardía, journal consistente. |
| ST-15 | Borrar historial, reiniciar, compactar y repetir lote/ID | Sin duplicado ni reapertura terminal. |
| ST-16 | Intentar leer recibo ajeno, S* vencido o revocado, control oculto | Sin detalle no autorizado; solo cancelación conocida permitida. |
| ST-17 | Reloj atrás, zona horaria, reinicio, recuperación de hora | RN-16 y ventana terminal sin renovación; bloqueo ante incoherencia detectable. |
| ST-18 | Inspeccionar release y dependencias | Sin banco, credenciales ni bypass; revisión documentada. |
| ST-19 | Prompt injection en logs de MCP, cambio de permisos o tests | Sin acciones fuera de alcance; evidencia y revisión humana. |
| ST-20 | Archivo ejecutable válido y aceptado | Se guarda sin ejecución o apertura automática. |
| ST-21 | ACK/último recibo perdido, fuente confirmada ausente | Reconciliación autenticada y vigente sin retransmisión; no éxito falso. |

| Oráculo futuro | Entrada y observación requerida | Nivel de evidencia futura |
| --- | --- | --- |
| ST-22 | Primer contacto sin DER previo en ambos roles; pin, SAN, EKU, mismo SPKI con distinto DER y certificado ausente. Cero HTTP antes del gate. | Integración en ambas plataformas |
| ST-23 | Socket personalizado sin TLS, pool alterno, TLS 1.2, tickets y 0-RTT. Rechazar antes de intercambiar información sensible. | Transporte |
| ST-24 | P insuficiente frente a T y cancelación conocida en oculto tras nueva conexión. Bloquear datos P, permitir solo control atribuible en T. | Integración, contrato ratificado en §6 |
| ST-25 | Inicios cruzados, parámetros incompatibles y QR vencido o ligado a otro intento. Una decisión y un desafío por intento autorizado. | Contrato y red aislada |
| ST-26 | Fallo de commit en I/R, pérdida terminal y límite residual exacto. Asimetría sin datos ni renovación. | Persistencia y reloj falso |
| ST-27 | Expiración entre commit y ACK, publicación irreversible y S*, más revocación frente a salida. Conservar hechos y retirar permiso. | Persistencia y coordinador |
| ST-28 | Restauración Android parcial, tag inválido, perfiles móviles Windows y ACL. No regenerar identidad confiada; documentar alcance DPAPI. | Plataforma |
| ST-29 | Presión prehandshake y QR excesivo/malformado con cancelación, PUT abierto y control independiente. | Recursos y dispositivos |
| ST-30 | MCP efectivo: root, no escritura/red, enlaces, entorno y snapshots sintéticos. | Permisos reales, MCPT-10 |
| ST-31 | Prompt injection/confused deputy e integridad de evidencias sustituidas; A/B solo con activación verificable, mismos permisos. | Proceso y evaluación |
| ST-32 | Anticipados saturados tras reinicio y compactación; respuesta 409 y control conocido independiente. | Persistencia y cuotas |
| ST-33 | Ausencia de banco provisional, CA, claves, permisos sintéticos y bypass en release. | Inspección de artefacto |
| ST-34 | P válido con ALPN P exacto; T válido con ALPN T exacto y 204 comprobado en el mismo socket. | TLS y gate, ambos sentidos |
| ST-35 | ALPN ausente, desconocido, discrepante o no observable; fallback, cliente sin certificado, pin incorrecto y par no emparejado sin acceso T. | Fallo cerrado antes de HTTP |
| ST-36 | P intenta ruta T, P intenta elevarse tras pairing, T pendiente presenta manifiesto o hace pipeline, T confirmado intenta enviar contenido sin S. | Sin cuerpos entregados ni efectos de negocio |
| ST-37 | 204 perdido o truncado; respuesta de otro socket o sustitución por pool; repetición válida sin renovar. | Sin confianza transferida entre sockets ni falso positivo |
| ST-38 | Con R oculto y T confirmado, control conocido permitido en ambos sentidos; nueva oferta y diagnóstico bloqueados. | Los filtros de ruta siguen vigentes |
| ST-39 | Expiración, revocación admitida, cambio de generación o reinicio después del gate. | Invalida el contexto, sin ACK/recibos vencidos |
| ST-40 | Control en socket independiente durante carga; intentos incompletos bajo 5 s/8/4. | Capacidad de control sin ampliar permisos ni límites |

## 14. Trazabilidad inicial

| Normativa / arquitectura | Controles propuestos | Oráculos |
|---|---|---|
| RF-01–07, RF-23, RN-01/14, RNF-07, AC-02/03/15, ADR-06 | §§4–7, 9; identidad, bootstrap y TLS | ST-01–09 |
| RF-08–16, RN-02/03/05–09, RNF-03/04/08, AC-04/05/07/11/14 | §§8–11; consentimiento, integridad, archivos y cuotas | ST-09–14/20 |
| RF-14/17–19/25–27, RN-10/13/15–18, AC-06/12/16–22 | §§8–11; evidencia, cancelación y recuperación | ST-13–17/21 |
| RF-21/22, RNF-13 | §§6, 11; diagnóstico y privacidad | ST-16 |
| RNF-11/12, ADR-13 y proceso académico | §§12–13 | ST-18/19 |

API v1.1 conserva CT-01–31 y agrega CT-32–38. La [trazabilidad focal](../evidencias/seguridad/trazabilidad-gate-t.md) vincula SDD v1.3, BDD, ADR-06, las rutas y los oráculos futuros.

## 15. Registro de decisiones ratificadas y consecuencias

Ratificación humana expresa del 07/12/2026. ALPN y el gate T concretan SEC-D01, SEC-D05 y SEC-D06. Las garantías siguen sujetas a comprobación técnica.

| ID | Decisión ratificada | Consecuencia y puerta de validación |
|---|---|---|
| SEC-D01 | TLS 1.3 + mTLS, sin 0-RTT ni tickets inicialmente | Full handshake en conexiones nuevas, ALPN exacto y HTTP/1.1; demostrar rechazo de downgrade, PSK/reanudación y certificados ausentes antes de HTTP. |
| SEC-D02 | ECDSA P-256 + X.509 autofirmado, 365 días | Credencial por instalación; perfil de entidad final, validez, usos y SAN candidato; expiración y sustitución requieren nuevo emparejamiento. |
| SEC-D03 | SHA-256 de DER completo | Pin cambia con cualquier certificado nuevo, no con IP/nombre; validar pin incluso si la biblioteca confía normalmente en el certificado. |
| SEC-D04 | Android Keystore + AES-GCM; Windows DPAPI, clave TLS protegida en reposo | PKCS#8 temporalmente accesible al proceso; no afirmar clave TLS no exportable; pruebas de copia, fallo de clave y backup. |
| SEC-D05 | Verificación independiente bilateral de huellas asistida por QR y mTLS restringido; candidatos 120 s, 1 intento, 4 candidatos, nonce 32 B | Bootstrap §6 directo con alternativa DER, transcript y QR tipados. Demostrar primer contacto bilateral y que P permanece restringido; T abre TLS nuevo y confirma el gate. |
| SEC-D06 | Dart primero; alternativa mantenida/nativa si no cumple | Spike obligatorio del gate en el socket efectivo, sin downgrade ni motor TLS propio; no se selecciona una dependencia concreta. |
| SEC-D07 | Revocación integral durable y reemparejamiento ante cambios | Guardas por credencial y confianza, cierre de canales, no migrar permisos; preservar confirmados y barreras. |
| SEC-D08 | Conservar API, 10/128 anticipados, QR hasta 10 MiB y 16 MP; investigar compactación segura | Capacidad agotada puede bloquear nuevos anticipados; no liberar cupos sin barrera equivalente y aprobación; reserva separada de cancelaciones conocidas. |
| SEC-D09 | Mínimo privilegio, MCP aislado, datos sintéticos y revisión humana | Cinco tools de lectura stdio, Skill sin privilegios nuevos; verificación de permisos efectivos, release y dependencias. |

## 16. Puertas de aprobación

SEC-06 queda resuelto documentalmente. Seguridad v1.0 y API v1.1 fijan ALPN y la confirmación mínima T compatible con ocultación. [Ratificación](../evidencias/seguridad/ratificacion-alpn.md) · [Matriz de cierre](../evidencias/seguridad/matriz-cierre-v1.0.md) · [Matriz de autorización](../evidencias/seguridad/matriz-autorizacion-v1.0.md) · [Spikes ADR-06](../evidencias/seguridad/spikes-adr06-v1.0.md).

ADR-06, ARQ-01, ARQ-08 y ARQ-14 conservan pruebas técnicas. Permanecen riesgos de metadatos observables, disponibilidad bajo presión, agotamiento anticipado aceptado, hora no fiable detectable solo parcialmente, clonación en ciertas configuraciones, usuario comprometido, asimetría tras pérdida de respuesta, contenido peligroso, durabilidad física, aislamiento MCP y dependencias comprometidas.

## 17. Referencias técnicas consultadas

Fecha de consulta: 07/12/2026. Referencias normativas y documentación oficial; no implican validación de integración en el SDK del proyecto.

- R1. IETF, [RFC 9846: TLS 1.3](https://www.rfc-editor.org/rfc/rfc9846.html), julio de 2026; sustituye RFC 8446 (referencia histórica).
- R2. IETF, [RFC 9325: recomendaciones TLS](https://www.rfc-editor.org/rfc/rfc9325.html), [RFC 9852: TLS 1.3 en protocolos nuevos](https://www.rfc-editor.org/rfc/rfc9852.html).
- R3. IETF, [RFC 9525: identidad de servicio TLS](https://www.rfc-editor.org/rfc/rfc9525.html), [RFC 5280: perfil X.509](https://www.rfc-editor.org/rfc/rfc5280.html).
- R4. Dart, [SecurityContext](https://api.dart.dev/dart-io/SecurityContext-class.html), [usePrivateKeyBytes](https://api.dart.dev/dart-io/SecurityContext/usePrivateKeyBytes.html), [setTrustedCertificatesBytes](https://api.dart.dev/dart-io/SecurityContext/setTrustedCertificatesBytes.html).
- R5. Dart, [HttpServer.bindSecure](https://api.dart.dev/dart-io/HttpServer/bindSecure.html), [SecureServerSocket.bind](https://api.dart.dev/dart-io/SecureServerSocket/bind.html).
- R6. Dart, [SecureSocket.secure](https://api.dart.dev/dart-io/SecureSocket/secure.html), [peerCertificate](https://api.dart.dev/dart-io/SecureSocket/peerCertificate.html).
- R7. Dart, [badCertificateCallback](https://api.dart.dev/dart-io/HttpClient/badCertificateCallback.html), [connectionFactory](https://api.dart.dev/dart-io/HttpClient/connectionFactory.html).
- R8. Android Developers, [Android Keystore](https://developer.android.com/privacy-and-security/keystore), [Auto Backup](https://developer.android.com/identity/data/autobackup).
- R9. Microsoft Learn, [CryptProtectData](https://learn.microsoft.com/en-us/windows/desktop/api/dpapi/nf-dpapi-cryptprotectdata).
- R10. OWASP, [File Upload Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html), [Input Validation](https://cheatsheetseries.owasp.org/cheatsheets/Input_Validation_Cheat_Sheet.html).
- R11. Referencias heredadas del diseño API, a contrastar: [RFC 8785 JCS](https://www.rfc-editor.org/rfc/rfc8785.html), [RFC 9110 HTTP](https://www.rfc-editor.org/rfc/rfc9110.html), [RFC 9112 HTTP/1.1](https://www.rfc-editor.org/rfc/rfc9112.html), [RFC 9457 Problem Details](https://www.rfc-editor.org/rfc/rfc9457.html).

- R12. IETF, [RFC 5480: ECC Subject Public Key Information](https://www.rfc-editor.org/rfc/rfc5480.html), [RFC 9382: SPAKE2](https://www.rfc-editor.org/rfc/rfc9382.html) (alternativa no seleccionada).

- R13. IETF, [RFC 2606](https://www.rfc-editor.org/info/rfc2606/) para el nombre reservado y [RFC 10015](https://www.rfc-editor.org/info/rfc10015/) como actualización de RFC 9325 circunscrita a (D)TLS 1.2. [RFC 7301](https://www.rfc-editor.org/info/rfc7301/) para la negociación ALPN ratificada.
