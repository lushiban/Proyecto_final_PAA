> **Ratificado por el responsable el 08/12/2026 para v1.0.** Este aviso prevalece sobre las menciones a «propuesta» contenidas en el texto original. La aprobación del profesor no consta.

# LocalDrop — Inventario de alcance retirado, simplificado y pospuesto

**Fecha:** 8 de diciembre de 2026 (Ecuador)  
**Estado:** propuesta de cambio de alcance para ratificación humana; no acredita aprobación del profesor ni cambios en Git.  
**Destino sugerido:** `docs/cambio_alcance.md`  
**Documento complementario:** `LocalDrop_02_MVP_funcional_y_plan_de_ejecucion.md`.

## 1. Motivo y decisión de producto

El proyecto original de LocalDrop contemplaba 89 tareas, 16 incrementos, 102 identificadores de especificación, 143 definiciones BDD, 19 endpoints y una arquitectura P2P simétrica con seguridad y recuperación avanzadas. Según los últimos informes disponibles, INC-00 e INC-01 se cerraron técnica y documentalmente (11/89 tareas); TASK-02-01 continúa abierto. El banco nativo OpenSSL 3.5.10 obtuvo PASS en N01–N09 e INCONCLUSIVE en N10. El producto Flutter todavía no tiene un flujo de transferencia funcional acreditado. No se presupone que los prompts posteriores hayan sido ejecutados.

Quedan tres ventanas de cuota de Codex de cinco horas antes de la defensa. No equivalen a 15 horas de cómputo continuo ni garantizan una cantidad de tokens. Se propone sustituir el backlog de entrega por un MVP acotado: intercambio de un archivo por operación, Windows como anfitrión HTTPS, Android como cliente, conexión manual, autenticación del servidor, autorización temporal, consentimiento del receptor, SHA-256, progreso e historial SQLite. Se prioriza el flujo Android → Windows y se conserva como objetivo Windows → Android mediante descarga iniciada por Android. Si este segundo sentido amenaza la entrega, su aplazamiento requiere una decisión humana explícita y debe declararse en la defensa.

La simplificación no elimina requisitos académicos. El documento del profesor (`Proyecto_Final.pdf`, pp. 2–6, §§2–8, 10–11) permite un MVP individual más acotado, pero exige el mismo núcleo de ingeniería, al menos un MCP utilizado o construido, una opción avanzada con evidencia, investigación aplicada, seguridad, calidad, release y defensa.

### Convenciones

- **Pospuesto (P):** fuera de la entrega actual; puede reincorporarse mediante una nueva decisión, especificación y pruebas.
- **Simplificado (S):** se mantiene el objetivo, con un contrato menor y verificable.
- **Retirado (R):** deja de formar parte del plan activo o no se construye en esta versión; los documentos históricos y las evidencias permanecen.
- **Conservado (C):** se mantiene en el nuevo MVP, con los detalles del documento complementario.
- **Opcional (O):** solo después de asegurar el núcleo, la calidad, las evidencias y la entrega. No constituye una promesa de implementación.

Los IDs originales se usan para trazabilidad histórica, no para declarar aprobados requisitos recortados. Las nuevas pruebas deberán corresponder a la nueva especificación. No se debe cambiar una prueba para ocultar un fallo de un requisito que sigue vigente.

## 2. Inventario funcional y arquitectónico de recortes

| Área original | Decisión para v1.0 acotada | Sustituto o efecto | Posible ampliación posterior |
|---|---|---|---|
| P2P simétrico: cada equipo escucha y conecta | S | Solo Windows escucha HTTPS; Android inicia solicitudes. No hay servidor central en Internet. | Adaptador servidor Android y roles dinámicos. |
| Descubrimiento broadcast UDP, puerto 45454, anuncios 3 s, TTL 15 s, objetivo 10 s | P/O | IP y puerto ingresados manualmente; mostrar IP local del anfitrión. | Descubrimiento como servicio separado, sin otorgar confianza. |
| Caché de peers, deduplicación, expiración, autoexclusión, interfaces receptoras | P | Un anfitrión seleccionado manualmente; no lista dinámica de peers. | Puerto de descubrimiento y caché en memoria. |
| QR `LD1:`, generación bilateral, escaneo cámara, importación de imagen, vigencia de 120 s validada por generador | P/O | Datos de conexión y credencial pública entregados fuera de banda. | QR versionado, validación estricta; no sustituir pin ni consentimiento. |
| Nombre visible, identidad estable y disponibilidad | S | Nombre e ID local persistentes; iniciar/detener anfitrión. Sin identidad criptográfica persistente de ambos pares. | Identidad por instalación, visibilidad distribuida. |
| Emparejamiento persistente y lista de dispositivos confiables | P | Sesión temporal explícita y certificado servidor verificado. | Repositorio de confianza y revocación. |
| Lotes de hasta 10 archivos y 1 GiB | P | Un solo archivo por operación. | Manifiesto de múltiples elementos. |
| Archivos de 0 a 500 MiB | S | 0 a 50 MiB inclusive (52 428 800 bytes), límite propuesto sujeto a medición. | Subir límite con ensayos de espacio, memoria y tiempo. |
| Cola FIFO de 10 pendientes, cabeza ocupada, posición, reintento sin adelantamiento | P | Una operación activa; ocupado se rechaza; reintento manual desde cero. | Coordinador FIFO independiente. |
| Transferencias simultáneas | R | Siguen fuera del MVP; no añadir paralelismo. | Revisión de concurrencia y recursos. |
| Bloques lógicos de 2 MiB con hashes, índices, offsets y ACK por bloque | P | Stream continuo con buffers acotados, tamaño y SHA-256 global. El tamaño de buffer no equivale a protocolo de bloques. | Adaptador de transferencia por bloques. |
| Pausa manual, suspensión y liberación de turno | P | Cancelación local o cierre; no botón de pausa. | Estados de suspensión con checkpoints. |
| Reanudar tras desconexión/cierre/reinicio | P | Marcar interrumpido, descartar parcial propio y reintentar desde cero con nuevo consentimiento. | Recuperación autenticada y durable. |
| Reconciliación de recibos perdidos y reintento idempotente distribuido | P | Éxito solo con evidencia local; resultado remoto no confirmado si se pierde el recibo. No reintento automático. | Recibos atribuibles, consulta de resultado, idempotencia durable. |
| Cancelación remota diferida, anticipados, barreras persistentes y control en oculto | P | Cancelación en sesión activa, cierre y limpieza local. No afirmar limpieza remota sin evidencia. | Control autenticado y marcadores persistentes. |
| Cuota de 10 contextos suspendidos/1 GiB, expiración 24 h, política D de reloj UTC | P | No se conservan contextos recuperables. Eliminar temporales propios obsoletos al arrancar. | Cuotas, reloj y política de vencimiento verificable. |
| Progreso por lote, archivos confirmados, bytes reenviados, tiempos de cola/suspensión | S | Bytes, porcentaje, duración y velocidad media por archivo. El 100 % de bytes no es éxito. | Métricas por lote y recuperación. |
| ETA y velocidad instantánea | O | Velocidad media real; ETA omitida si no es fiable. | Cálculo basado en muestras. |
| Ocho pantallas y flujos adaptativos completos | S | Conexión/anfitrión, transferencia/consentimiento, historial; configuración/diagnóstico integrados. | Pantallas de pares, cola, QR, recuperación y configuración avanzada. |
| Historial de lotes, archivos, checkpoints, estados reconciliados | S | Una fila por transferencia, resultado local, tamaño, hash, fecha, duración y error. | Esquema relacional de lotes y recibos. |
| Destinos arbitrarios, permisos persistibles, URI estable, reselección, seek, volúmenes externos | S | Selector autorizado y destino privado de la app; exportación explícita si se implementa. No permisos generales. | Adaptadores SAF y Windows avanzados. |
| Publicación nativa avanzada con journal, exclusión y reconciliación tras caída | S | Temporal privado, verificar antes de publicar, nombre local único sin sobrescritura, limpieza básica. No prometer atomicidad archivo–DB frente a caída. | Journal y pruebas de fallos por plataforma. |
| Conservación de fuente para recuperación y validación de prefijo | P | Preparar instantánea temporal acotada o detectar cambio; validar SHA-256 al final. | Referencias estables, hashes de bloques y recuperación. |
| Compatibilidad Android↔Android y Windows↔Windows | P | Android–Windows; Windows no necesita actuar como cliente en v1.0. | Roles simétricos y matriz de plataformas. |
| Carpetas, texto/enlaces, compresión adaptativa, sincronización, Internet, relay, Wi-Fi Direct, Bluetooth, iOS/Linux/macOS/web, segundo plano | R | Ya estaban fuera de SDD v1.3; no se incorporan. | Solo previa revisión de producto. |

## 3. Seguridad: qué se pospone y qué no se negocia

El cambio de mTLS a TLS unilateral con autorización temporal es un **cambio de modelo de amenaza y de garantías**, no una implementación equivalente de ADR-06. TLS autentica al servidor; la credencial de sesión autentica únicamente la posesión de ese secreto, no la identidad criptográfica del dispositivo cliente. No se afirmará que existe mTLS, autenticación mutua por certificados, confianza persistente ni resistencia al robo del token.

| Mecanismo anterior | Decisión | Tratamiento en la versión reducida |
|---|---|---|
| Certificados cliente obligatorios, TLS bilateral, pin DER y SAN lógico de ambas instalaciones | P | Verificación estricta del certificado Windows por Android antes de HTTP; sesión de alta entropía transferida fuera de banda. |
| Perfil X.509 bilateral cerrado (P-256, CA=false, KU/EKU bilateral, 365 días, UUID/SAN lógico) | S | Perfil servidor estándar, verificado por biblioteca y adecuado a la IP usada. No inventar perfil nuevo ni copiar el fixture sin comprobarlo. |
| Bootstrap bilateral OOB por UUID y huella, prueba de posesión, nonces, transcript JCS y commits I/R | P | Anfitrión proporciona certificado público y datos de sesión por canal independiente confiable. No handshake de pairing distribuido. |
| ALPN `localdrop-p/1`, `localdrop-t/1`, gate T `GET /v1/trust/confirm` y niveles P/T/S/S* | P | HTTPS HTTP/1.1 normal, autenticación y guardas por solicitud, operación y estado; ningún gate T heredado. |
| Verificación específica de ausencia de tickets TLS 1.3, PSK, reanudación, 0-RTT | P | No implementar control manual de tickets. No habilitar early data ni permitir operaciones por 0-RTT; documentar comportamiento del backend y límites observados. No prometer ausencia de tickets/PSK sin prueba. |
| TLS 1.3 exclusivo y políticas especiales del SDK | S | Preferir TLS 1.3; mínimo TLS 1.2 con biblioteca mantenida si es necesario para interoperar, sin protocolos obsoletos ni fallback HTTP. Declarar versión realmente negociada si se puede verificar. |
| OpenSSL nativo en Windows, FFI y compilación Android por ABI | P | Backend `dart:io` para HTTPS unilateral si supera la prueba de viabilidad. OpenSSL CLI local puede aprovisionar certificado de demostración, no es requisito de ejecución del producto ni se distribuye el banco. |
| Android Keystore/AES-GCM y DPAPI para identidad persistente bilateral | P | No guardar token ni clave cliente persistente. Clave del servidor fuera del repo, acceso restringido por usuario del SO; no incorporarla al APK o al build. No afirmar protección equivalente a Keystore/DPAPI. |
| Revocación distribuida durable, renovación y restauración de confianza | P | Cerrar sesión, invalidar token y permisos locales; nueva autorización al reiniciar o cambiar certificado. |
| Generaciones, expiración en socket activo, barreras de efectos y control reservado 8/4 | S | Estado de sesión/transferencia, vencimiento, límites básicos, cancelación, exclusión y timeout; sin protocolo distribuido de generaciones. |
| Modelo STRIDE de 15 amenazas, 40 ST, 38 CT y siete spikes de seguridad | S | Conservar el histórico; actualizar amenazas y pruebas para el nuevo protocolo. No declarar aprobadas las pruebas que dejaron de aplicar. |

### Controles imprescindibles que se mantienen

- Ninguna clave privada, token, `.env` real, credencial de prueba reutilizable o binario experimental en Git, logs, capturas, APK o release. Certificados públicos no son secretos, pero los fixtures no se confunden con credenciales del producto.
- HTTPS real con verificación de servidor, ancla de confianza explícita y referencia independiente. Nunca aceptar cualquier certificado, usar un callback permisivo, enviar el token antes de verificar el servidor o degradar a HTTP.
- Token aleatorio criptográficamente seguro, temporal, en memoria y revocable; autorización del receptor separada del token. No confiar solo en IP o nombre.
- Límite de tamaño, validación de entradas, estados y rutas; no escribir contenido fuera de destinos autorizados. No ejecutar ni abrir archivos automáticamente.
- Integridad final SHA-256 y tamaño; no publicar un parcial ni declarar éxito sin evidencia.
- Límites de conexiones/solicitudes, tiempos de espera y limpieza. No exponer fuera de la LAN autorizada. Pruebas con datos sintéticos, sin modificar firewall o permisos globales sin autorización.
- Revisar dependencias y permisos de agente/MCP; conservar main protegida, revisión humana y CI.

## 4. Contratos y datos: elementos que salen de la entrega

### API original v1.1

Los 19 endpoints originales se retiran como contrato de la versión acotada, no se implementan como rutas ficticias. En particular:

- Contacto público y `qr-check` se sustituyen por comprobación autenticada de sesión/conexión manual.
- Las tres operaciones de pairing (inicio, consulta, proof) se posponen.
- Diagnóstico de conectividad se reduce a información local y comprobación autenticada básica.
- `trust/confirm` y su gate T se posponen.
- Ofertas de lote, consultas de intento, `ready`, inicio por archivo, bloques, `finish`, recibos terminales, continuación, suspensión y cancelación atribuible se reemplazan por operaciones simples de oferta, decisión, carga/descarga y resultado. No hay compatibilidad con LocalDrop 1 original. Se utilizará un namespace explícito distinto (propuesta `/lite/v1`).

No se mantienen dos protocolos activos. La versión de release académico `v1.0` no implica compatibilidad con la API anterior.

### Persistencia original

Se posponen tablas de peers confiables, intentos de pairing, lotes y elementos múltiples, hashes de bloques, sesiones persistentes, checkpoints, journal, marcadores de cancelación, recibos reconciliables, reservas y evidencia temporal. Se conserva SQLite con configuración e historial de transferencias individuales. No guardar contenido ni secretos como BLOB. No exigir WAL+FULL como garantía de checkpoints que ya no existen; conservar transacciones e integridad normal de SQLite y verificar reinicio.

### Estructura interna

Se retira la creación anticipada de clases y puertos para funcionalidades inexistentes. Se conserva MVVM, dominio Dart y adaptadores mínimos; documentar futuras extensiones sin stubs engañosos, pantallas inertes o rutas sin implementación.

## 5. Trazabilidad completa del cambio sobre SDD v1.3

### Requisitos funcionales (RF-01 a RF-27)

| ID anterior | Disposición | Nuevo alcance |
|---|---|---|
| RF-01 | C | ID local persistente y nombre independiente de IP; no equivale a identidad criptográfica verificada. |
| RF-02 | S | Nombre y anfitrión disponible/inactivo; sin anuncios, QR ni control distribuido en oculto. |
| RF-03, RF-04 | P/O | Descubrimiento y expiración UDP. |
| RF-05 | C/S | IP/puerto y conexión HTTPS verificada; error claro si falla. |
| RF-06, RF-07 | S/P | Verificación servidor y sesión temporal; pairing, revocación y confianza persistente pospuestos. |
| RF-08 | S | Selector de un archivo, 0–50 MiB, nombre seguro y validado. |
| RF-09 | S | Solicitud inmediata; sin encolar; metadatos solo autenticados. |
| RF-10, RF-11 | S | Consentimiento de un archivo; rechazo, expiración y ocupado. |
| RF-12 | S | Stream único, temporal privado, sin bloques lógicos/checkpoints. |
| RF-13 | S | Progreso por archivo, bytes, duración y velocidad media; sin métricas de recuperación. |
| RF-14 | S | Cancelación activa/local y limpieza; sin cancelación diferida o de lotes suspendidos. |
| RF-15 | S | Tamaño y SHA-256 final; no hash por bloque. |
| RF-16 | S | Guardar sin reemplazo, resultado local/confirmado cuando proceda; sin journal o recibo distribuido durable. |
| RF-17 | S | Errores tipados, fallo/interrupción y reintento manual desde cero. |
| RF-18, RF-19 | S | Historial simple persistente; no acciones de recuperación ni detalle de lotes. |
| RF-20 | S | Nombre y configuración no sensible; sin dispositivos emparejados persistentes. |
| RF-21, RF-22 | S | IP/puerto, estado, error, tamaño, duración, velocidad e integridad por archivo. |
| RF-23 | P/O | QR. |
| RF-24 | P | FIFO. |
| RF-25, RF-26, RF-27 | P | Pausa, reanudación y checkpoints. |

### Historias, flujos y reglas

| IDs anteriores | Disposición |
|---|---|
| HU-01, HU-03, HU-04, HU-05, HU-06, HU-07, HU-08, HU-09, HU-10, HU-11, HU-12 | Reescribir para nombre local, IP manual, servidor verificado, archivo único, consentimiento, progreso/cancelación, integridad, errores, historial, sesión y diagnóstico. |
| HU-02, HU-13 | Posponer descubrimiento automático y recuperación tras cierre. |
| FL-01, FL-02, FL-03 | Reemplazar por conexión autorizada, transferencia individual y rechazo/expiración. |
| FL-04, FL-05, FL-06 | Simplificar a cancelación/interrupción, integridad/resultado no confirmado y ocupado sin FIFO. |
| FL-07, FL-08 | Posponer QR y recuperación. |
| RN-01, RN-02, RN-03 | Mantener separación conectividad/confianza/consentimiento; adaptar autorización a sesión y archivo inmutable. |
| RN-04 | Mantener exclusión de una operación; quitar FIFO. |
| RN-05, RN-06, RN-07, RN-08, RN-09, RN-10 | Conservar seguridad de nombres, no sobrescritura/ejecución, tamaño/hash/guardado, temporal privado, fuente coherente y resultado conocido; eliminar checkpoint. |
| RN-11 | Posponer anuncios UDP. No divulgar secretos sigue vigente. |
| RN-12, RN-13 | Conservar offline, limpieza local y preservación de archivos válidos; sin recuperación. |
| RN-14–RN-18 | Posponer QR, offsets, vigencia de recuperación, reanudación y reconciliación durable. Mantener el principio de no éxito falso ni repetición automática. |

### Requisitos no funcionales

| ID anterior | Disposición |
|---|---|
| RNF-01 | Conservar objetivo Android–Windows; asimetría de red. Aplazar segundo sentido solo por aprobación explícita. |
| RNF-02 | Conservar offline. |
| RNF-03 | Reducir límite y cantidad a 50 MiB/1 archivo. |
| RNF-04 | Conservar streams y verificar memoria. |
| RNF-05 | Posponer objetivo de descubrimiento automático. |
| RNF-06 | Simplificar timeouts; no plazos de continuación o recibos residuales. |
| RNF-07 | Sustituir identidad bilateral por autenticación TLS del servidor y posesión de token temporal; documentar riesgo residual. |
| RNF-08, RNF-09 | Conservar validación, mínimo privilegio y UI operable; adaptar estados. |
| RNF-10 | Conservar historial/configuración; quitar checkpoints y evidencia de vigencia de recuperación. |
| RNF-11, RNF-12, RNF-13 | Conservar mantenibilidad, verificabilidad y privacidad. |
| RNF-14 | Conservar hash incremental, temporal seguro y memoria; posponer bloques/checkpoints durables. |

### Criterios de aceptación originales

| IDs | Destino |
|---|---|
| AC-01, AC-08, AC-09, AC-10 | Conservar finalidad: persistencia, métricas reales y operación offline; ajustar detalles al alcance nuevo. |
| AC-02, AC-03 | Sustituir descubrimiento/QR/pairing por IP manual, servidor verificado y rechazo de sesión no autorizada. |
| AC-04, AC-05, AC-06, AC-07 | Reducir a archivo individual, aceptación/rechazo/expiración, cancelación/limpieza local, nombres/colisiones, tamaño/hash y fuente segura. |
| AC-11 | Reducir matriz a 0, 1, 10 y 50 MiB; rechazar 50 MiB + 1 byte. |
| AC-12 | Posponer conciliación; conservar prueba de confirmación perdida sin falso éxito. |
| AC-13, AC-14, AC-15 | Posponer FIFO, multiarchivo y QR; conservar exclusión y consentimiento completo de un archivo. |
| AC-16 | Sustituir recuperación al arrancar por historial, marcar interrupción y limpiar temporales propios, sin restaurar envíos. |
| AC-17–AC-19 | Posponer recuperación de 500 MiB, lotes y checkpoints tras cierre. |
| AC-20 | Conservar rechazo de hash/tamaño/manifiesto alterado e identidad/sesión no autorizada; posponer alteración de prefijo/offset/bloques. |
| AC-21, AC-22 | Posponer política temporal de 24 h y pausa/FIFO/reanudación. |

No se requiere ejecutar los 272 casos compilados del BDD original como criterio de la nueva versión. Se archivan íntegros y se redacta un conjunto más corto y trazable a los nuevos criterios. Las pruebas nuevas de seguridad y del flujo real siguen siendo obligatorias.

## 6. Disposición de los ADR originales

| ADR | Destino |
|---|---|
| ADR-01 | Sustituir P2P simétrico por anfitrión LAN Windows + cliente Android, sin servicios externos. |
| ADR-02, ADR-03 | Conservar MVVM, dominio, puertos mínimos, ChangeNotifier/Streams y DI explícita. |
| ADR-04 | Posponer UDP. |
| ADR-05 | Sustituir protocolo REST de bloques por oferta y stream de archivo único. |
| ADR-06 | Conservar como decisión histórica, técnicamente no cerrada para mTLS; marcar fuera del alcance de v1.0 reducida. Nuevo ADR de TLS servidor + token. No declarar que mTLS se resolvió. |
| ADR-07 | Conservar coordinador/exclusión; retirar FIFO, generaciones distribuidas y barreras de recuperación. |
| ADR-08 | Conservar streams; retirar bloque lógico de 2 MiB como contrato de red. |
| ADR-09 | Conservar SQLite/Drift si es viable y transacciones simples; posponer checkpoints/WAL FULL como requisito de durabilidad de transferencia. |
| ADR-10 | Sustituir journal por temporal y publicación segura básica; declarar límite ante caída. |
| ADR-11 | Conservar acceso mínimo autorizado; posponer fuentes persistentes y destinos complejos. |
| ADR-12 | Conservar Android 10/API 29+ y Windows 11 x64 como objetivo; declarar versiones realmente probadas. |
| ADR-13 | Conservar MCP y Skill fuera del runtime. |

## 7. Recortes del proceso y de la investigación

- **INC-00/01:** conservar decisiones históricas, PRs y CI. No repetir auditorías o recrear infraestructura.
- **INC-02:** suspender los spikes del alcance original que ya no son precondiciones. Conservar evidencia Dart/BoringSSL/OpenSSL, inventario vcpkg, fixtures corregidos, resultados N01–N10 y limitaciones. No completar N10, FFI, ALPN P/T, Android OpenSSL ni demás spikes solo para cerrar el backlog anterior. Probar únicamente viabilidad de HTTPS unilateral, archivos/SQLite y LAN para la nueva versión.
- **INC-03–10:** reemplazar 45 tareas originales de implementación (según agrupación 22 + 23) por paquetes funcionales simples. No crear clases futuras, 19 endpoints o tests de alcance retirado.
- **INC-11:** retirar catálogo obligatorio de cinco herramientas, catálogo de casos y batería MCPT-01–15 original; preferir un MCP propio de una sola función SHA-256 sobre fixtures autorizados. Si es inviable, usar un MCP existente confiable, con invocación real y permisos documentados. No eliminar MCP.
- **INC-12:** conservar Skill propio `localdrop-protocol-verification`, simplificar sus instrucciones, pruebas de activación y comparación controlada; no exigir toda la matriz SE-01–10 anterior. No eliminar la opción avanzada.
- **INC-13:** conservar INV-01 (streams frente a lectura completa) como investigación aplicada principal; archivar INV-04 (mTLS) como investigación complementaria real con resultados limitados. Posponer comparación de tamaños de bloques INV-02 y recuperación INV-03, porque el producto reducido no tiene tales mecanismos. No inventar datos ni sustituir aplicación real por investigación documental.
- **INC-14/15:** reducir la matriz de pruebas a requisitos activos; mantener revisión, flujo real, CI, seguridad, artefactos, licencia, documentación, release y defensa. No suprimir requisitos de evaluación.
- Retirar las puertas G2–G5 originales como condiciones del alcance nuevo; registrar su estado histórico (no satisfechas) y aprobar nuevos hitos de entrega. No tratar su sustitución como aprobación retroactiva.
- Sustituir la microfragmentación de prompts por bloques de trabajo autónomos con revisión al cierre. No saltar TDD, permisos, revisiones requeridas o aceptación humana.

## 8. Prioridad de ampliaciones si sobra tiempo

Solo iniciar después de un flujo real seguro, pruebas, CI y cumplimiento académico; reservar la última ventana para entrega. El orden es opcional, no compromiso.

| Prioridad | Ampliación | Condición |
|---|---|---|
| 1 | Completar el sentido Windows → Android si se tuvo que aplazar | Misma seguridad, consentimiento y verificación; prueba física. |
| 2 | ETA/velocidad instantánea o refinamiento de interfaz | Sin bloquear UI ni inventar mediciones. |
| 3 | Descubrimiento UDP | Solo descubrimiento, nunca confianza automática. |
| 4 | QR | Validar formato, vigencia y referencia de confianza por canal independiente; no exponer token en capturas. |
| 5 | Selección de varios archivos | Nuevo manifiesto y consentimiento por lote; no concatenar archivos sin especificación. |
| Futuro | Confianza persistente, mTLS, FFI, simetría de hosts, FIFO, checkpoints, journal, reanudación y reconciliación | ADR nuevo o reactivado, pruebas y revisión de seguridad. No iniciar como ampliación de última hora. |

## 9. Preservación y transición en Git

1. Verificar rama, HEAD, worktrees y cambios reales; último `main` reportado `fdf21f235bb96fcc402775c9a75813617f130828`. No asumir que continúa siendo HEAD.
2. Preservar el worktree `spike/mtls-identity` y evidencias no rastreadas. Revisar claves, tickets, rutas personales, binarios y datos sensibles antes de preparar un commit explícito. No publicar secretos ni usar `git add .` indiscriminadamente.
3. Conservar la línea base anterior mediante historial Git y una referencia/archivo de alcance antiguo; no borrar evidencia ni reescribir historial. Separar pruebas y bancos del runtime y del release.
4. Con autorización, actualizar `spec/spec.md`, `spec/escenarios.feature`, `spec/plan.md`, `spec/tasks.md`, `docs/arquitectura.md`, `docs/api.md`, `docs/seguridad.md`, `AGENTS.md`, `README.md`, `docs/propuesta.md`, `docs/mcp.md`, Skill, investigación y bitácora según corresponda. Priorizar un único cambio documental focalizado antes del código, con trazabilidad y sin repetir auditorías completas.
5. Registrar qué requisitos se pospusieron, razón, riesgos residuales y quién aprobó. Publicar por PR con CI y revisión; no push directo a main ni bypass.
6. Confirmar con el profesor si acepta el ajuste del alcance previamente presentado y cómo acredita revisión de PR en modalidad individual. La revisión de un agente no equivale a revisión formal externa.

## 10. Fuentes y límites

Base histórica inspeccionada: `Proyecto_Final.pdf` (pp. 2–7); SDD v1.3 (`spec(2).md`), arquitectura v1.2 (`arquitectura(3).md`), API v1.1 (`api(1).md`), `seguridad.md` v1.0, `plan(1).md`, `tasks(1).md`, `mcp(1).md`, `agent_skill(1).md`, `investigacion(1).md` y acta G0. Copias aportadas al proyecto, no checkout vivo. Estado experimental según informes de Codex pegados por el usuario; no se reejecutaron pruebas ni se inspeccionó el equipo local. Las decisiones nuevas son propuestas para reducir tiempo, no resultados de implementación. En caso de diferencias con el repo vigente, revisar la discrepancia antes de ratificar. El documento complementario define qué sí se construye; no se elimina un requisito académico ni se presume que el profesor haya aceptado el cambio.
