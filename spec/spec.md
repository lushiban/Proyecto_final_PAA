# LocalDrop — Especificación del producto (SDD)

**Versión:** 1.3
**Estado:** Aprobado
**Documento:** `spec/spec.md`
**Fuente:** `docs/propuesta.md`
**Plataformas objetivo:** Android y Windows

## 1. Contexto y propósito

LocalDrop permitirá descubrir dispositivos compatibles e intercambiar archivos directamente a través de una red de área local (LAN), sin conexión a Internet, cuentas, almacenamiento en la nube ni servidores centrales. Cada instalación podrá actuar como emisor y receptor.

La aplicación busca reducir la dependencia de servicios intermediarios al compartir archivos entre dispositivos cercanos, conservar el contenido original y proporcionar información verificable sobre el estado, rendimiento e integridad de la transferencia.

Esta especificación define el comportamiento esperado del producto antes de implementar sus funcionalidades. Las decisiones de implementación se detallarán posteriormente en `docs/arquitectura.md`, `docs/api.md` y `docs/seguridad.md`. Los escenarios BDD se desarrollarán en `spec/escenarios.feature`.

## 2. Objetivos del producto

- Permitir transferencias locales bidireccionales entre Android y Windows.
- Facilitar el descubrimiento y selección del destinatario, con alternativas manual y mediante QR.
- Garantizar que el usuario receptor controle qué archivos acepta.
- Proteger el contenido en tránsito y comprobar su integridad antes de dar por terminada una transferencia.
- Presentar información comprensible sobre el progreso, velocidad, errores y resultado de cada operación.
- Conservar localmente el historial, los dispositivos emparejados y las preferencias.
- Recuperar manualmente transferencias autorizadas interrumpidas sin reenviar los bloques confirmados, incluso tras cerrar y abrir la aplicación.

## 3. Usuarios y actores

| Actor | Necesidad o responsabilidad |
| --- | --- |
| Estudiante | Compartir documentos y materiales entre sus equipos sin recurrir a la nube. |
| Desarrollador | Intercambiar archivos y consultar información técnica de la conexión. |
| Usuario general | Transferir archivos de forma directa y con control sobre su recepción. |
| Emisor | Selecciona uno o varios archivos y un destinatario, solicita autorización y transmite el contenido. |
| Receptor | Verifica la identidad del emisor, acepta o rechaza solicitudes y recibe archivos autorizados. |

Emisor y receptor son roles de una operación, no tipos de cuenta. Un mismo dispositivo puede desempeñar cualquiera de los dos en diferentes operaciones.

## 4. Alcance

### 4.1. MVP obligatorio

- Identidad local y configuración del nombre visible.
- Descubrimiento automático mediante UDP, conexión manual por IPv4 y puerto y descubrimiento asistido mediante QR.
- Selección y transferencia de uno o varios archivos regulares por operación (lote), hasta 500 MiB por archivo; cola FIFO local con una sola operación activa por dispositivo.
- Comunicación bidireccional Android ↔ Windows. Android ↔ Android y Windows ↔ Windows utilizarán el mismo protocolo; su compatibilidad se comprobará cuando se disponga de los dispositivos necesarios.
- Emparejamiento con verificación de identidad, comunicación cifrada mediante TLS y autorización explícita de cada transferencia.
- Progreso, velocidad, tiempo restante estimado, pausa manual, reanudación manual, cancelación definitiva y gestión de errores.
- Recuperación manual después de perder la conexión o cerrar la aplicación, con verificación de bloques y SHA-256 final. La vigencia para continuar y la retención privada de parciales se rigen por RN-16.
- Verificación de tamaño e integridad SHA-256, almacenamiento del archivo recibido y prevención de sobrescrituras involuntarias.
- Historial y configuración persistentes mediante SQLite.
- Diagnóstico básico de conectividad y rendimiento.

### 4.2. Fuera del MVP

Carpetas completas, reconexión y reanudación automáticas, recuperación selectiva de bloques corruptos, transferencias paralelas, cola remota de solicitudes entrantes, recuperación automática de la cola tras reiniciar, compresión adaptativa, compartir texto o enlaces, sincronización automática, clientes web, iOS, Linux, macOS, Wi-Fi Direct, Bluetooth, transferencias por Internet y ejecución en segundo plano. Los prototipos de estas funciones no sustituirán los requisitos obligatorios.

### 4.3. Supuestos y restricciones

- Ambos dispositivos ejecutan LocalDrop en primer plano durante la transmisión y tienen acceso mutuo a una LAN que permite la comunicación entre clientes. No se exige transferir en segundo plano: al cerrar una aplicación se conserva el último checkpoint válido de una operación autorizada y se ofrece reanudación manual al volver.
- El usuario dispone de permisos para seleccionar y guardar los archivos correspondientes. No se requieren permisos generales sobre todo el sistema de archivos.
- El MVP admite una operación entrante o saliente activa por dispositivo, incluyendo preparación, autorización, transmisión y verificación. El usuario puede encolar lotes salientes adicionales sin transmitirlos hasta disponer de turno. Las solicitudes entrantes cuando el equipo está ocupado reciben ese estado, sin formar una cola remota. Una pausa o interrupción libera el turno local una vez cerrados los recursos; las operaciones suspendidas no consumen el turno activo. La reanudación solicitada por el emisor se incorpora al final de la cola FIFO local; no adelanta operaciones pendientes.
- El descubrimiento automático puede fallar por aislamiento de clientes, firewall o bloqueo de UDP; las alternativas manual y QR no permiten superar el aislamiento de red. El QR contiene información de conexión, no transporta archivos.
- El límite aprobado de 500 MiB se aplica a cada archivo (524 288 000 bytes). Se aprueban hasta 10 archivos y 1 GiB por lote, hasta 10 lotes salientes pendientes además de uno activo y una vigencia QR de 120 s. Se aprueban también hasta 10 contextos suspendidos y 1 GiB de parciales por dispositivo. El tamaño de bloque de referencia será 1 MiB, sujeto a ratificación técnica en arquitectura/API. Los tiempos de espera restantes de §10 siguen sujetos a revisión. Ninguno de estos valores constituye una medición realizada. El plazo para continuar se rige por RN-16. Los parciales retenidos con vigencia indeterminada cuentan en los límites de contextos suspendidos y de almacenamiento.
- Las pruebas y demostraciones emplearán datos sintéticos, recursos locales o gratuitos, sin datos personales reales.

## 5. Historias de usuario

| ID | Historia | Requisitos relacionados |
| --- | --- | --- |
| HU-01 | Como usuario, quiero identificar mi dispositivo y cambiar su nombre para reconocerlo desde otro equipo. | RF-01, RF-02 |
| HU-02 | Como emisor, quiero encontrar dispositivos cercanos sin escribir sus direcciones. | RF-03, RF-04 |
| HU-03 | Como emisor, quiero conectar por IP o QR con un equipo conocido si no aparece automáticamente. | RF-05, RF-23 |
| HU-04 | Como usuario, quiero comprobar la identidad de otro equipo antes de intercambiar información. | RF-06, RF-07 |
| HU-05 | Como emisor, quiero elegir varios archivos y un receptor, y gestionar envíos pendientes sin transferirlos en paralelo. | RF-08, RF-09, RF-24 |
| HU-06 | Como receptor, quiero saber quién solicita el envío y qué archivos recibiré para aceptar o rechazar el lote. | RF-10, RF-11 |
| HU-07 | Como participante, quiero conocer el progreso y poder pausar, reanudar o cancelar definitivamente la operación. | RF-12, RF-13, RF-14, RF-25, RF-26 |
| HU-08 | Como receptor, quiero que solo se publiquen archivos completos e íntegros, sin sobrescribir otros. | RF-15, RF-16 |
| HU-09 | Como usuario, quiero entender por qué falló o se interrumpió una operación, recuperar el progreso válido si es posible o iniciar un lote nuevo si no lo es. | RF-17, RF-26, RF-27 |
| HU-10 | Como usuario, quiero consultar el historial después de cerrar la aplicación. | RF-18, RF-19 |
| HU-11 | Como usuario, quiero gestionar la visibilidad y los dispositivos emparejados. | RF-02, RF-07, RF-20 |
| HU-12 | Como desarrollador, quiero consultar información de diagnóstico de la conexión y sus métricas. | RF-21, RF-22 |
| HU-13 | Como usuario, quiero recuperar una transferencia autorizada después de cerrar y volver a abrir LocalDrop, sin perder los bloques confirmados. | RF-25–RF-27, RF-18, RF-19 |

## 6. Requisitos funcionales

Todos los requisitos RF son obligatorios para el MVP. Los criterios de aceptación describen resultados observables; su implementación y pruebas aún están pendientes.

| ID | Requisito | Criterios de aceptación |
| --- | --- | --- |
| RF-01 | Identidad local | En el primer inicio se genera un identificador de instalación; se conserva después de reiniciar y no cambia al modificar el nombre o la IP. |
| RF-02 | Nombre y visibilidad | El usuario modifica nombre y disponibilidad. Ocultar suprime anuncios y QR, invalida QR previos y bloquea contacto público, emparejamientos, ofertas y continuaciones nuevas. Una operación activa continúa y conserva su control necesario. Los pares con identidad bilateral vigente pueden comunicar o procesar cancelaciones atribuibles de operaciones conocidas, incluso suspendidas, conforme a RF-14. Se conserva la configuración. |
| RF-03 | Descubrimiento automático | En una LAN de prueba compatible, otro equipo visible aparece sin introducir su IP. Se muestran nombre, plataforma, dirección y estado de confianza sin duplicar anuncios del mismo equipo. No se muestra el propio dispositivo. |
| RF-04 | Disponibilidad | Los dispositivos que dejan de anunciarse se marcan no disponibles o se retiran tras el tiempo definido. Una dirección obsoleta no se presenta como conexión verificada. |
| RF-05 | Conexión manual | Admitir IPv4 unicast y puerto LAN válidos. Informar destino inválido, falta de respuesta observable o incompatibilidad cuando se compruebe. Un TCP alcanzable deja compatibilidad indeterminada hasta el contacto restringido con referencias independientes. Conectar no sustituye el emparejamiento. |
| RF-06 | Emparejamiento | Ambos usuarios comprueban de modo independiente UUID y huella del otro antes del contacto restringido y confirman localmente. TLS verifica posesión bilateral. La confianza persistente se registra por extremo, y un fallo o resultado remoto desconocido no autoriza datos sensibles. Previo al primer intercambio sensible comprobar confianza efectiva bilateral, incluso al conectar por QR. |
| RF-07 | Gestión de confianza | Conservar identidad comprobada. La revocación voluntaria solo procede sin operación activa con ese par e invalida de forma durable confianza, lotes pendientes/suspendidos, permisos y parciales atribuibles. La expiración objetiva corta nuevas autorizaciones aun en una conexión abierta, drena efectos admitidos y preserva confirmados. Un cambio de credencial requiere nuevo emparejamiento y no hereda permisos ni recuperación. |
| RF-08 | Selección de archivos | El emisor puede elegir archivos regulares legibles, incluidos vacíos, dentro de §10. El nombre original se admite en el protocolo hasta 1024 bytes UTF-8 y se conserva en el manifiesto. Se muestran nombre, tamaño individual, cantidad y total; pueden retirarse elementos antes de encolar. Cancelar el selector no inicia una operación. Rechazar fuentes inaccesibles, directorios o entradas fuera de límites con explicación. |
| RF-09 | Solicitud de envío | Tras seleccionar un lote y destinatario emparejado, el emisor puede añadirlo a la cola. Al llegar su turno se revalidan archivos, identidad y disponibilidad; solo se envía el manifiesto necesario por el canal autenticado. No se transmite contenido sin autorización explícita del lote. |
| RF-10 | Solicitud entrante | El receptor visualiza identidad del emisor, lista de archivos, tamaños individuales, cantidad y tamaño total y opciones de aceptar/rechazar todo el lote. Si no puede guardar el lote o está ocupado, no lo autoriza; ocupado es una respuesta diferenciada. |
| RF-11 | Decisión del receptor | Aceptar habilita exclusivamente el lote completo y manifiesto solicitados; rechazar o expirar impide su envío. No existe aceptación parcial previa de archivos. Cada elemento autorizado tiene una única identidad lógica; solo se permiten continuaciones autenticadas conforme a RF-26, no inicios duplicados ni reutilización de permisos antiguos. No se permite añadir o sustituir archivos tras la aceptación; cualquier nuevo lote requiere consentimiento nuevo. El emisor recibe el resultado o una indicación clara de pérdida de conexión. |
| RF-12 | Transferencia | Tras la aceptación, los archivos del lote se transmiten cifrados en secuencia, mediante lectura y escritura progresivas, sin solapar archivos. El receptor almacena cada archivo en un temporal y no lo publica antes de verificarlo. Se confirma cada archivo antes de pasar al siguiente. Durante el envío se verifican bloques y se registran checkpoints duraderos conforme a RF-27. |
| RF-13 | Progreso y métricas | Se muestran estado del lote y del archivo actual, archivos confirmados sobre el total, bytes procesados, porcentaje global ponderado por bytes, velocidad y tiempo restante estimado cuando existen datos suficientes. Para un lote de 0 bytes se utiliza el número de archivos confirmados. El progreso está entre 0–100 %; el 100 % de bytes no equivale por sí solo a éxito. Al recuperar, el progreso se ajusta al último checkpoint válido; los bytes no confirmados pueden perderse. En pausa, interrupción o cola no se muestra velocidad ni tiempo restante ficticios. |
| RF-14 | Cancelación definitiva | El emisor puede retirar un lote en cola sin contacto si no ha enviado oferta. Si la oferta está en tránsito, conserva un terminal local y el receptor puede admitir una barrera anticipada durable, autenticada y acotada, ligada a roles, lote y digest. Cualquiera puede cancelar un lote activo o suspendido. Invalidar autorización y recuperación, limpiar el parcial local y conservar archivos confirmados. Con el otro extremo desconectado o sin evidencia, persistir la cancelación y comunicarla cuando se restablezca contacto autenticado, incluso si una operación conocida involucra un equipo oculto. El otro extremo limpia el parcial al conocerla o al comprobar expiración. No se admite reanudar un lote cancelado ni se afirma limpieza remota sin evidencia. |
| RF-15 | Integridad | Se compara individualmente tamaño y SHA-256 esperado con cada archivo recibido. Se verifican además los bloques según RF-27; si falla un bloque, el prefijo conservado no es válido o el hash final difiere, no se publica el archivo como válido, se informa del fallo, se elimina el temporal inválido y se detiene el resto del lote. Los archivos previamente confirmados se conservan. Un archivo vacío válido debe poder verificarse. No se recuperan selectivamente bloques corruptos en el MVP. |
| RF-16 | Guardado y confirmación | Solo tras verificar y guardar cada archivo se confirma su éxito. El adaptador asigna nombre local seguro cuando proceda y resuelve colisiones sin sobrescribir, conservando el vínculo con el nombre original autenticado. El receptor ve la ubicación final y puede acceder mediante el sistema operativo. Cada extremo declara lote completado con evidencia durable de todos sus archivos, según el resultado conocido localmente. El receptor registra su commit terminal exitoso conforme a RN-18. |
| RF-17 | Recuperación de errores | Se distinguen rechazo, expiración, desconexión, cancelación, falta de permisos/espacio, fallo de integridad, identidad no válida y dispositivo ocupado. Si el receptor está ocupado antes de aceptar, el lote queda en espera de reintento explícito. Una pérdida de conexión, timeout de inactividad o cierre durante un lote autorizado da lugar a interrupción recuperable si existe contexto válido; antes de autorizar, no hay permiso de recuperación. Los fallos no recuperables detienen el lote, invalidan su permiso y limpian parciales. Se ofrece un nuevo lote para archivos pendientes cuando la recuperación no sea posible; no se reenvía contenido automáticamente. Una confirmación final perdida se trata conforme a RF-16 y FL-05. |
| RF-18 | Registro de historial | Se registra cada lote encolado o recibido, dirección, fecha, dispositivo, manifiesto, estado global y estado y métricas de cada archivo. Los lotes autorizados suspendidos conservan el checkpoint y el vencimiento cuando pueda fijarse; los cierres inesperados se reconcilian sin declarar éxito sin evidencia persistida. Se distinguen bytes únicos confirmados, bytes reenviados y tiempos activos y de suspensión cuando se pueden medir. |
| RF-19 | Consulta de historial | El usuario puede consultar lotes y sus archivos después de reiniciar, distinguir resultados completos, parciales, no confirmados y recuperables, y acceder a detalles. Los lotes recuperables ofrecen reanudar (emisor), solicitar reanudación al emisor (receptor) o cancelar. El historial no almacena contenido ni secretos. Eliminar registros terminales no implica borrar archivos recibidos; para eliminar un registro recuperable primero se exige cancelarlo. |
| RF-20 | Configuración persistente | Se conservan nombre, disponibilidad, preferencias de almacenamiento y dispositivos emparejados. Si la ubicación ya no está disponible, se solicita una alternativa antes de recibir. |
| RF-21 | Diagnóstico de conexión | Mostrar dirección, puerto de escucha, disponibilidad y último error observado cuando se conocen. Una comprobación TCP aislada informa conectividad parcial y compatibilidad indeterminada. Distinguir candidato, contacto compatible y canal confiable disponible, sin iniciar transferencia ni inventar causas de error. |
| RF-22 | Diagnóstico de transferencia | Se muestran tamaño, duración de transmisión, velocidad promedio y resultado de integridad por archivo y para el lote cuando corresponda; se distingue el tiempo en cola del tiempo de transmisión. Las mediciones no disponibles se indican como tales; no se inventan valores. |
| RF-23 | Conexión mediante QR | Ambos sistemas generan y muestran un QR local con versión, dirección, puerto, identificador y huella de identidad pública, con vigencia de 120 s desde su generación. Android puede escanear con cámara; ambos sistemas admiten lectura desde imagen seleccionada (sin exigir cámara en Windows). Se valida formato, vigencia y alcance local; el dispositivo que generó el QR debe comprobar su vigencia, sin confiar exclusivamente en el reloj o los datos del lector. Se comprueba que el equipo responde y coincide con la identidad anunciada. El formato, el mecanismo de comprobación de vigencia por el emisor del QR, la verificación bilateral, la protección de claves y el manejo de certificados se definirán en `docs/api.md` y `docs/seguridad.md`. El QR no abre enlaces arbitrarios ni sustituye el emparejamiento bilateral o consentimiento de archivos. Si falla, se ofrece conexión manual. |
| RF-24 | Cola de transferencias | El emisor puede encolar lotes para uno o varios destinatarios emparejados, consultar su posición y cancelar elementos pendientes. Se admiten hasta 10 lotes salientes pendientes además de una operación activa. Se procesan FIFO estricto, uno a la vez, sin mantener conexiones ni permisos de sesión activos mientras esperan. Al liberarse el equipo, el lote situado en la cabeza de la cola (sin adelantar los siguientes) inicia una solicitud nueva o, si es una recuperación solicitada manualmente, una solicitud de continuación autenticada. Si el destinatario responde ocupado, la cabeza espera reintento manual o cancelación; no se adelantan lotes. La pausa o interrupción libera el turno y la recuperación se añade al final de la cola. Los lotes ordinarios pendientes no se restauran automáticamente tras reiniciar; los autorizados recuperables aparecen separados y no se encolan solos. |
| RF-25 | Pausa manual | Emisor o receptor pueden pausar un lote autorizado durante la transmisión. Se detiene el envío, se conserva únicamente el prefijo de bloques confirmados y el estado de archivos ya guardados, se cierran recursos y se libera el turno. Los bytes posteriores al checkpoint se descartan o truncan de forma segura. Se informa del estado y vencimiento; pausar no equivale a cancelar. Si se pierde la notificación de pausa, el otro extremo detecta interrupción y reconcilia al reconectar. |
| RF-26 | Reanudación manual segura | Tras pausa, desconexión o cierre, E puede continuar el mismo lote dentro de su vigencia, incluso después de reiniciar. R puede pedirlo sin iniciar contenido. Al tomar turno, se requiere nueva conexión TLS con la misma identidad emparejada, manifiesto original, consentimiento explícito nuevo, sesión nueva, espacio y checkpoint válido cuando quede contenido. Cada extremo comprueba su vigencia local y bloquea si es indeterminada. E valida tamaño, SHA-256 y estabilidad de fuentes pendientes o parciales, con reselección idéntica si hace falta. Un recibo durable atribuible obtenido y verificado bajo autorización exime reabrir la fuente de ese archivo, aunque se borre, cambie o se pierda acceso. Continuar desde el offset validado sin reenviar confirmados. Si ya existen todos los recibos, conciliar según RN-18 sin carga ni acceso a originales. Falta de contexto, expiración, fuente pendiente distinta, pérdida de confianza o corrupción bloquean la recuperación. |
| RF-27 | Checkpoints y conservación temporal | Cada bloque tiene posición, longitud y hash verificable conforme al manifiesto autenticado. El receptor confirma un bloque solo después de comprobarlo y persistir bytes y checkpoint coherentes; al recuperar se valida el prefijo contra hashes esperados autenticados, se reconcilia longitud y se descarta cualquier cola de bytes no confirmada. El offset receptor validado es la autoridad; no se confía en un offset remoto sin verificar sus límites y correspondencia con el original. La aplicación persiste evidencia temporal válida y los vencimientos fijados conforme a RN-16. Los parciales permanecen privados. Al verificar la expiración o invalidez del contexto, o al cancelar o revocar la confianza, se invalidan permisos y se limpian parciales locales; si la app está cerrada, se limpia en el próximo inicio antes de admitir reanudación. Los archivos confirmados nunca se borran por esa limpieza. |

## 7. Interfaz y navegación

La siguiente organización describe contenido y acciones, no el diseño gráfico definitivo. Puede adaptarse a pantallas móviles y de escritorio.

| Vista | Contenido | Acciones |
| --- | --- | --- |
| Inicio | Nombre local, disponibilidad, estado de red y acceso a dispositivos cercanos. | Cambiar disponibilidad, actualizar descubrimiento, conectar por IP o QR. |
| Dispositivos | Nombre, plataforma, IP, disponibilidad y estado de confianza de cada equipo. | Seleccionar, emparejar, comprobar conexión, mostrar QR, escanear o importar imagen QR. |
| Enviar | Lista de archivos, tamaños, total, destinatario y estado de solicitud. | Elegir o retirar archivos, elegir destinatario, encolar, cancelar. |
| Recepción entrante | Identidad del emisor, manifiesto y tamaño total, advertencias pertinentes. | Aceptar o rechazar el lote completo. |
| Transferencias y cola | Estado, archivo actual, progreso por archivo y lote, velocidad, tiempo restante, lista FIFO, posición, operaciones suspendidas, bytes recuperables y vencimiento. | Pausar, solicitar reanudación, cancelar definitivamente activo/suspendido/pendiente, reintentar cabeza ocupada y consultar resultados. |
| Historial y detalle | Lotes y archivos, fecha, dispositivo, resultado, duración, verificación y disponibilidad de recuperación. | Consultar, reanudar o solicitar reanudación cuando proceda, cancelar recuperación, eliminar registros terminales y acceder a archivos recibidos si existen. |
| Diagnóstico | Dirección local, puerto, servicio, conectividad y errores. | Comprobar conexión de un dispositivo elegido. |
| Configuración | Nombre, visibilidad, ubicación de recepción y dispositivos emparejados. | Editar preferencias y revocar confianza. |

Las solicitudes entrantes deben poder presentarse durante la navegación mientras la aplicación esté en primer plano. Ninguna interfaz debe confundir un dispositivo descubierto con uno autenticado. Las funciones no disponibles deben aparecer deshabilitadas o acompañadas de una explicación.

## 8. Flujos de usuario

### FL-01 — Primera configuración y emparejamiento

1. El usuario abre LocalDrop y configura o conserva el nombre sugerido.
2. Habilita la disponibilidad y consulta los dispositivos encontrados.
3. Selecciona un dispositivo, introduce su dirección manualmente o lee un QR mostrado por el otro equipo.
4. Ambos usuarios obtienen y comprueban independientemente UUID y huella del otro. Tras el contacto autenticado, confirman localmente y cada extremo registra su propio resultado.
5. Con ambas confirmaciones y commits válidos se puede comprobar el canal bilateral de confianza. Una respuesta perdida o commit fallido puede dejar estado asimétrico. Consultar solo el intento atribuible dentro de su ventana original; al perder ese alcance, nueva verificación manual sin intercambio sensible.

### FL-02 — Envío y recepción exitosos (flujo principal)

1. El emisor selecciona uno o varios archivos válidos y un receptor emparejado; puede hacerlo en cualquier orden.
2. Revisa el manifiesto y añade el lote a la cola. Al llegar su turno, la aplicación revalida el destino y prepara tamaños y hashes mediante streams.
3. El emisor solicita la transferencia del manifiesto mediante una conexión autenticada. Si el receptor está ocupado, se aplica FL-06.
4. El receptor comprueba identidad, lista y espacio total disponible; acepta el lote completo.
5. El emisor transmite cada archivo en secuencia; ambos consultan el progreso individual y global.
6. El receptor verifica, guarda y confirma cada archivo antes de iniciar el siguiente. Una vez confirmados todos, el lote queda completado.
7. Los equipos actualizan su historial y el receptor muestra cómo acceder a los archivos. Se libera el turno para el siguiente lote.

### FL-03 — Rechazo o expiración

1. El receptor rechaza la solicitud o no responde dentro del plazo definido.
2. La solicitud pasa a rechazada o expirada según corresponda.
3. No se inicia el envío de contenido. Se registra el resultado y se libera la operación.

### FL-04 — Pausa, interrupción o cancelación definitiva

1. Durante un lote autorizado, cualquiera de las partes puede pausar; una pérdida de conexión, inactividad o cierre se registra como interrupción recuperable si existe contexto válido.
2. En pausa o interrupción se cierran conexiones y archivos, se conserva el último checkpoint verificado y persistido, se descartan bytes posteriores no confirmados y se libera el turno. No se inicia otro archivo del lote suspendido.
3. Ambos extremos muestran el estado conocido y la vigencia de recuperación. Si no pueden comunicarse, sus estados pueden diferir temporalmente; se reconcilian al volver a contactar.
4. Si el usuario cancela definitivamente o se produce un fallo no recuperable, se invalida la recuperación, se limpia el parcial local y se conservan únicamente los archivos ya confirmados. La limpieza remota se ejecuta al recibir la cancelación o al vencer el plazo.
5. Una operación suspendida puede continuar mediante FL-08; un terminal no recuperable requiere un lote nuevo y consentimiento nuevo para otro envío. Si se canceló una oferta en tránsito, arbitrar la barrera y la admisión/aceptación. Con barrera durable previa, rechazar la oferta tardía sin diálogo. Si no se pudo confirmar el registro remoto, conservar la cancelación local e informar el resultado remoto desconocido.

### FL-05 — Integridad incorrecta o confirmación perdida

1. Si el tamaño o hash de un archivo no coincide, el receptor rechaza el temporal, comunica el fallo y detiene el lote; conserva los archivos ya confirmados.
2. Si el archivo se verifica y guarda, pero se pierde la confirmación, el receptor conserva su resultado exitoso local y el emisor muestra un resultado no confirmado. El emisor no declara éxito sin confirmación.
3. No se reenvía automáticamente ni se inicia el siguiente archivo sin verificar el recibo anterior. Consultar evidencia con alcance inmediato cuando siga vigente. Si se pierde, continuar manualmente conforme a FL-08 y RN-18 dentro de los plazos aplicables. Si la evidencia y la recuperación válidas faltan, mantener no confirmada terminal. Una transferencia nueva requiere autorización nueva.

### FL-06 — Cola y receptor ocupado

1. Mientras una operación está activa, el emisor añade otros lotes a su cola local; no se envían solicitudes para estos todavía.
2. Al liberar el turno, el primer lote FIFO se prepara y solicita autorización. Si el receptor está ocupado, la cabeza queda en espera; el usuario puede reintentar o cancelar. Los lotes siguientes no la adelantan.
3. Tras un resultado terminal, pausa o interrupción, se libera el turno y se procesa el siguiente lote. Al cerrar inesperadamente la aplicación, los lotes ordinarios pendientes se registran como fallidos por cierre antes de autorizar y no se reenvían automáticamente; los autorizados recuperables aparecen aparte. Si el usuario solicita reanudar, el emisor lo añade al final de la cola.

### FL-07 — Descubrimiento mediante QR

1. Un equipo visible muestra su QR temporal; el otro lo escanea en Android o importa una imagen QR seleccionada en Android o Windows.
2. LocalDrop valida formato y destino LAN. Ambos extremos verifican independientemente UUID y huella antes del contacto restringido. El generador comprueba la vigencia del QR y su vínculo con la identidad y el contacto. Si falla, informar y ofrecer IP manual.
3. Si no existe confianza vigente, ambos usuarios confirman localmente el emparejamiento tras comprobar las identidades. La lectura QR no autoriza recibir archivos.


### FL-08 — Recuperación manual de un lote autorizado

1. Tras una pausa o interrupción, incluido el cierre de una o ambas aplicaciones, el usuario consulta el lote, sus archivos confirmados, el checkpoint disponible y el vencimiento exacto o estimado. Si la vigencia es indeterminada, se informa el motivo del bloqueo y se ofrece cancelar definitivamente.
2. El emisor solicita reanudar y encola la continuación al final de la FIFO; si el receptor lo solicita, se requiere acción del emisor. No se inicia una transmisión en segundo plano ni automáticamente al reconectar.
3. Al disponer ambos equipos de turno y conexión, se verifica que las identidades emparejadas y el manifiesto original coincidan; el receptor confirma explícitamente la continuación. Se establece una nueva sesión de transferencia autenticada, sin reutilizar permisos de sesión anteriores.
4. Tras el consentimiento, E obtiene y verifica los recibos autorizados y determina los archivos pendientes. Para cada fuente pendiente o parcial comprueba acceso, tamaño, SHA-256 y estabilidad; puede reseleccionar contenido idéntico. Para un archivo con recibo durable verificado no abre la fuente. R verifica capacidad y prefijo si queda contenido. Ambos comprueban vigencia local antes del primer efecto.
5. Si queda contenido, se continúa desde el offset validado sin reenviar archivos confirmados ni bloques durables validados. Se verifica y publica cada archivo antes de avanzar. Si solo faltaban recibos, se concilian sin reabrir originales, transmitir contenido ni renovar el plazo de RN-16. R conserva su resultado terminal.
6. Si el receptor está ocupado o no disponible, se espera una acción manual dentro de la vigencia. Si la vigencia es indeterminada, se bloquea la continuación y se aplica la retención de RN-16. Si rechaza la continuación, el contexto es inválido, se detecta corrupción o vence el plazo, no se transmite contenido; se termina la recuperación y se limpian parciales según corresponda. Si solo se pierde conectividad durante la negociación, el lote sigue recuperable mientras sea válido.

## 9. Estados y reglas de negocio

### 9.1. Estados de lote y archivo

El lote representa una selección y autorización de uno o varios archivos para un destinatario. Cada archivo mantiene además su estado individual. La cola es local al emisor; las solicitudes entrantes no se encolan.

| Estado | Significado | Transiciones válidas |
| --- | --- | --- |
| En cola | Lote saliente esperando su turno, nuevo o continuación solicitada manualmente; sin permiso de sesión activo. | Preparando, cancelada, fallida, expirada (continuación vencida) |
| Preparando | Turno activo: revalidación y cálculo de manifiesto o comprobación de recuperación. | Pendiente, validando reanudación, cancelada, fallida, interrumpida (si ya autorizado) |
| Espera por ocupado | La cabeza recibió una respuesta de ocupado. No ocupa el canal activo. | Preparando (reintento explícito), cancelada, fallida, expirada (continuación vencida) |
| Pendiente | Solicitud creada, esperando decisión. | Autorizada, rechazada, expirada, cancelada, fallida, espera por ocupado (emisor) |
| Autorizada | El receptor concedió permiso temporal. | Transfiriendo, expirada, cancelada, fallida, interrumpida |
| Transfiriendo | Se está enviando o recibiendo contenido. | Verificando, pausada, interrumpida, cancelada, fallida |
| Pausada | Suspensión voluntaria; checkpoint conservado y turno libre. | En cola (emisor), validando reanudación (receptor), cancelada, expirada, fallida |
| Interrumpida | Suspensión por desconexión, inactividad o cierre de lote autorizado; recuperable dentro del plazo. | En cola (emisor), validando reanudación (receptor), cancelada, expirada, fallida |
| Validando reanudación | Turno activo: se verifica identidad, consentimiento, manifiesto, fuente y checkpoint; no se transmite contenido todavía. | Transfiriendo, verificando (si procede reconciliar último archivo), completada (solo con confirmaciones persistidas de todos), espera por ocupado (emisor), interrumpida, rechazada, cancelada, expirada, fallida, no confirmada (emisor) |
| Verificando | Se comprueban tamaño/hash y se prepara el guardado o espera confirmación del archivo actual. | Transfiriendo (siguiente archivo confirmado el anterior), completada, cancelada, fallida, interrumpida (si hay checkpoint y resultado reconciliable), no confirmada (emisor, si resultado final indeterminado) |
| Completada | Todos los archivos se verificaron y guardaron; el emisor recibió sus confirmaciones. | Ninguna |
| Rechazada | El receptor denegó el envío. | Ninguna |
| Expirada | El plazo de autorización, decisión o recuperación terminó. | Ninguna |
| Cancelada | Una parte canceló antes de la confirmación definitiva. | Ninguna |
| Fallida | Error comprobado durante la operación. | Ninguna |
| No confirmada | El emisor no puede determinar el resultado final tras perder la confirmación y no dispone de una recuperación válida que lo aclare. | Ninguna en el MVP |

Cada archivo puede estar pendiente, transfiriendo, pausado, interrumpido, verificando, confirmado, fallido, cancelado, expirado, no confirmado o no iniciado. Un lote cancelado o fallido con archivos confirmados muestra un resultado parcial y el motivo terminal, no éxito global. Si falta confirmación, el resultado del emisor sigue siendo no confirmado y muestra los archivos confirmados conocidos; el receptor conserva su resultado local. Los estados terminales no se reutilizan. Reintentar un resultado terminal crea una nueva operación; reanudar una suspensión válida conserva el mismo identificador de lote y archivo. Durante una continuación en cola se conserva su contexto y vencimiento; el receptor puede seguir mostrándola suspendida hasta el contacto. Una pausa libera el turno después de cerrar recursos; no permite dos transmisiones activas. La expiración se comprueba antes de cada recuperación, incluso si espera en cola. Si la cancelación y la finalización compiten, el receptor resuelve de manera consistente cuál se confirmó primero; un archivo ya confirmado no se elimina automáticamente por una cancelación tardía.

### 9.2. Reglas de negocio

| ID | Regla |
| --- | --- |
| RN-01 | Descubrir un equipo, conocer su IP o compartir una red no implica confiar en él. |
| RN-02 | El emparejamiento no concede autorización permanente de recepción; cada envío requiere consentimiento explícito. |
| RN-03 | Cada autorización está ligada al emisor autenticado, destinatario, identificador de lote y manifiesto inmutable (identificadores, tamaños y hashes por archivo y bloque). Es temporal; no se reutilizan permisos de sesión. Una continuación usa autorización explícita nueva y el mismo manifiesto, sin duplicar elementos ya confirmados. |
| RN-04 | No se autoriza otra operación activa mientras el dispositivo está ocupado. Los lotes salientes adicionales se encolan FIFO localmente; no hay transmisión paralela ni cola remota. Una suspensión libera el turno; su reanudación manual se añade al final de la cola. |
| RN-05 | El nombre original autenticado se conserva sin normalizarlo para su digest y no autoriza rutas de escritura. El adaptador valida y, cuando procede, asigna un nombre local seguro ligado al elemento. La ruta o referencia privada se mantiene separada y bajo control local. |
| RN-06 | Nunca se sobrescribe silenciosamente un archivo existente ni se ejecutan automáticamente archivos recibidos. |
| RN-07 | Un archivo exitoso requiere recepción completa, tamaño correcto, hash coincidente y guardado satisfactorio. El lote solo es exitoso si todos sus archivos se confirman. |
| RN-08 | Los datos incompletos permanecen temporales y privados; no aparecen como archivos recibidos válidos. Solo se conserva el prefijo verificado y durable para recuperar. |
| RN-09 | Si un archivo original cambia mientras espera, se prepara o transmite, no se confirma una copia que no coincida con los metadatos autorizados. Si cambia antes de solicitar, se exige revisión del lote por el emisor o una nueva selección. |
| RN-10 | El historial refleja el resultado conocido por cada equipo; no se garantiza una transacción distribuida entre ambos historiales. |
| RN-11 | Los anuncios de descubrimiento no contienen archivos, nombres de archivos, tokens ni secretos. |
| RN-12 | No se requiere Internet para el flujo principal una vez instalada la aplicación y configurados sus permisos. |
| RN-13 | La cancelación definitiva o fallo no recuperable detiene el resto del lote y elimina el parcial inválido o cancelado; no elimina archivos previamente confirmados. Una pausa o interrupción recuperable suspende los archivos restantes sin marcarlos como fallidos. |
| RN-14 | Leer un QR no concede confianza ni autorización; se valida su vigencia de 120 s (también por el dispositivo que lo generó), destino e identidad mediante el mecanismo de emparejamiento bilateral. Los contratos concretos se definirán en API y seguridad. |
| RN-15 | El offset de reanudación es el último límite de bloque validado y persistido por el receptor; no puede ser negativo, superar el tamaño autorizado ni saltar bloques. Los hashes esperados se vinculan al manifiesto original autenticado. Si el prefijo confirmado no pasa validación, se invalida la recuperación completa del archivo parcial; no se seleccionan bloques corruptos para reparar. |
| RN-16 | Con un instante fiable de suspensión efectiva, el vencimiento se fija exactamente 24 h después. Tras un cierre inesperado sin ese instante, el vencimiento estimado se fija 24 h después de la última evidencia durable válida de actividad. Se informa que el tiempo disponible puede ser menor a 24 h desde el cierre real. El vencimiento fijado se conserva durante reinicios, espera en cola, negociaciones e intentos fallidos. Solo una reanudación efectiva seguida de otra suspensión permite otro plazo. Las reglas de comprobación local y limpieza se detallan debajo. |
| RN-17 | Solo se reanuda con el mismo par confiable, lote, manifiesto y consentimiento explícito nuevo. Para datos pendientes se exigen fuente íntegra y checkpoint válido; para archivos con evidencia durable verificada se aplica la exención de RF-26. Cancelación, revocación, expiración o rechazo definitivo invalidan el contexto aplicable. |
| RN-18 | La confirmación durable se reconcilia de forma idempotente, sin duplicar archivos ni reenviar bloques confirmados y validados. Tras su commit terminal exitoso, R permite lectura inmediata autorizada hasta 30 s y fija localmente una ventana de solo recibos de 24 h desde el mismo commit. R conserva su éxito y, a falta de evidencia suficiente y recuperación elegible, E queda no confirmado. La reconciliación detallada nueva exige nueva conexión bilateral, sesión, vigencia local en ambos extremos y consentimiento explícito. Cualquiera de los vencimientos aplicables bloquea el efecto; esta ventana no amplía RN-16 ni constituye reanudación efectiva. |

**Comprobación temporal local (RN-16).** Cada extremo usa su propio reloj civil del sistema y conserva los instantes en UTC. Se aplican comprobaciones básicas, como detectar una hora actual anterior a una evidencia durable que deba precederla. Un cambio de zona horaria por sí solo afecta a la presentación. La fiabilidad del reloj del dispositivo condiciona la comprobación, que puede pasar por alto cambios o manipulaciones. El sistema opera offline, sin NTP, verificación externa ni mecanismos criptográficos o avanzados para reconstruir el tiempo. Un valor temporal remoto no amplía el vencimiento local.

**Vigencia lógica y retención física (RN-16).** Si falta evidencia válida o una inconsistencia impide comprobar la vigencia, se bloquea la continuación. Se conservan en privado el prefijo propio validado y la evidencia mínima. Cada contexto retenido cuenta en los 10 permitidos y sus bytes cuentan en el límite de 1 GiB por dispositivo. El usuario puede cancelar definitivamente para eliminar el parcial. La retención puede superar 24 h e incluso prolongarse indefinidamente si la vigencia sigue indeterminada y el usuario no cancela. No concede permiso. Cuando vuelve a ser posible comprobar la vigencia, se evalúa el mismo vencimiento fijado, sin renovarlo. Se limpia el parcial propio al comprobar expiración o ante cancelación, revocación o invalidez demostrada. Si la app está cerrada, se reconcilia al abrir antes de admitir una continuación. Se preservan los archivos confirmados y los demás parciales válidos.

**Evidencia terminal (RN-18).** La ventana desde el commit exitoso del receptor es distinta del plazo de recuperación de contenido de RN-16. Comprobar con UTC local y la política temporal simplificada. Si su vigencia es indeterminada, bloquear la conciliación detallada, preservar el vencimiento original y mantener evidencia privada dentro de capacidad reservada. Una consulta no renueva el plazo. Expirar o borrar el historial no modifica archivos confirmados ni el éxito receptor. Conservar una barrera durable mínima mientras la clave pueda reutilizarse.

## 10. Requisitos no funcionales

Los límites aprobados se distinguen de los valores provisionales pendientes de revisión para que las pruebas tengan resultados verificables. No son resultados de experimentos ni garantías sobre cualquier red.

| ID | Área | Requisito y verificación |
| --- | --- | --- |
| RNF-01 | Compatibilidad | El flujo principal debe demostrarse Android → Windows y Windows → Android sobre equipos o entornos de prueba adecuados, con la misma versión compatible del protocolo. |
| RNF-02 | Operación offline | El flujo principal debe completarse con acceso a Internet deshabilitado y comunicación LAN disponible. No debe contactar servicios externos para transferir archivos. |
| RNF-03 | Capacidad | Admitir archivos de 0 bytes hasta 500 MiB inclusive (524 288 000 bytes). Límites aprobados: hasta 10 archivos y 1 GiB (1 073 741 824 bytes) total por lote; hasta 10 lotes salientes esperando además de uno activo. Límites de recuperación aprobados: hasta 10 contextos suspendidos por dispositivo y 1 GiB de parciales conservados por dispositivo. Comprobar espacio y cuotas antes de autorizar, al reanudar y durante la recepción; reservar capacidad de contexto y parcial para la operación activa de modo que pueda suspenderse. Si no hay capacidad, rechazar la nueva operación con explicación (no borrar parciales válidos ajenos sin consentimiento). No reservar ni cargar todos los contenidos en RAM. |
| RNF-04 | Memoria | Procesar archivos por streams con buffers acotados, sin leer un archivo completo en RAM. Verificarlo por revisión y pruebas de archivos de distintos tamaños. |
| RNF-05 | Descubrimiento | Objetivo: detectar un equipo visible en hasta 10 s en una LAN de prueba compatible; expirar disponibilidad tras 15 s sin anuncios. Comprobar con varias ejecuciones y documentar condiciones. |
| RNF-06 | Tiempos de espera | Conexión: 5 s; decisión humana (inicial o continuación): 60 s; inicio del primer archivo y del siguiente tras confirmación: 30 s; inactividad de transmisión: 30 s; vigencia aprobada del QR: 120 s desde su generación. Los demás tiempos de esta fila siguen pendientes de aprobación. Los plazos de solicitud empiezan cuando se activa el lote, no mientras está en cola. El timeout de transmisión puede producir interrupción recuperable; el plazo de recuperación de 24 h sigue corriendo en suspensión, en cola de continuación y en intentos fallidos. No se impone el plazo de inactividad a una transferencia que sigue avanzando. |
| RNF-07 | Confidencialidad y autenticidad | Usar TLS bilateral con identidad y credencial vigentes antes de metadatos sensibles o archivos. Una conexión existente no prorroga la vigencia. Retirar autorización y salida pendiente al vencer, resolver efectos irreversibles ya admitidos y conservar hechos durables, sin extender RN-16 ni migrar permisos. Proteger claves privadas y excluirlas del repositorio. |
| RNF-08 | Validación y mínimo privilegio | Validar formato, tamaño, nombre y autorización; restringir escritura a destinos permitidos y limitar conexiones y solicitudes. Comprobar entradas inválidas y operaciones no autorizadas. |
| RNF-09 | Usabilidad | La interfaz permanece operable durante las tareas de red, muestra estados y errores comprensibles, distingue pausar, reanudar y cancelar definitivamente, informa de los datos recuperables y del vencimiento exacto o estimado. Con vigencia indeterminada, explica el bloqueo y ofrece la cancelación definitiva. La interfaz evita depender únicamente del color para comunicar resultados. |
| RNF-10 | Persistencia | Historial, preferencias, manifiesto, checkpoints recuperables, evidencia temporal y vencimientos fijados se conservan tras reinicio. Los bytes confirmados deben tener correspondencia con datos duraderos; se reconcilian inconsistencias y temporales antes de aceptar una continuación. Los lotes ordinarios en espera no se restauran automáticamente; los autorizados válidos se ofrecen para reanudación manual, nunca se transmiten solos. No se declaran éxitos falsos. |
| RNF-11 | Mantenibilidad | Separar interfaz, estado, lógica de transferencia, persistencia y servicios de red conforme a la arquitectura aprobada; documentar responsabilidades y contratos. |
| RNF-12 | Verificabilidad | Mantener pruebas unitarias, de integración y al menos un flujo principal automatizado. Los requisitos tienen identificadores y criterios de aceptación trazables a escenarios y pruebas. |
| RNF-13 | Privacidad y observabilidad | No registrar contenido, credenciales, tokens ni claves. Las métricas se conservan localmente y los datos de demostración son sintéticos. |
| RNF-14 | Recuperación y almacenamiento | Verificar bloques con tamaño acotado y hash incremental, sin cargar todo el archivo en memoria. Tamaño de bloque candidato aprobado como referencia de diseño: 1 MiB (1 048 576 bytes), con último bloque de longitud real; el tamaño definitivo y su contrato se ratificarán en arquitectura/API. Mantener parciales bajo control local, sin acceso público ni publicación prematura; limpiar tras cancelación, corrupción o expiración. Comprobar recuperación ante cierres en puntos de escritura y persistencia de checkpoint. |

No se fija una velocidad mínima de transferencia sin conocer la red y los dispositivos. Para las métricas se utilizarán bytes, segundos y una unidad de velocidad indicada explícitamente; el tiempo restante será una estimación, no una garantía.

## 11. Información persistente

| Entidad conceptual | Información mínima |
| --- | --- |
| Configuración local | Identificador de instalación, nombre, disponibilidad, preferencias de recepción. |
| Dispositivo emparejado | Identificador remoto, nombre conocido, identidad criptográfica verificada, fecha de emparejamiento, última dirección conocida si resulta necesaria. |
| Lote de transferencia | Identificador de operación, dispositivo, dirección, cantidad, tamaño total, manifiesto inmutable, estado, fechas, tiempos de espera y transmisión, métricas, motivo terminal, fechas de suspensión y vencimiento. |
| Archivo del lote | Identificador de elemento y lote, nombre, tamaño, hash esperado, hashes de bloques esperados, estado, bytes procesados, métricas, motivo de fallo y referencia local al archivo recibido cuando corresponda. |
| Checkpoint de recuperación | Identificadores de lote y archivo, identidad remota vinculada, referencia privada al temporal en receptor y a fuente accesible en emisor, offset confirmado, tamaño de bloque y evidencia de bloques verificados, instante de suspensión si es fiable, evidencia durable de actividad, tipo de referencia y vencimiento si puede fijarse, estado de confirmación/cancelación. No contiene permisos de sesión reutilizables. |

Los archivos recibidos se guardan en el sistema de archivos, no como BLOB en SQLite. Los secretos y claves privadas no se almacenan en texto plano en el historial o la configuración. La ubicación física, esquema SQL y gestión de claves se detallarán en arquitectura y seguridad. Los anuncios de dispositivos no emparejados son información temporal, no un registro permanente obligatorio. La cola ordinaria conserva orden y referencias de selección durante la sesión; SQLite registra estados para reconciliar el historial y recuperar manualmente lotes autorizados. Los parciales `.part` se guardan en almacenamiento privado de la aplicación, no como BLOB. La escritura de bloques y sus checkpoints debe tolerar cierres entre operaciones: antes de reanudar se valida el prefijo durable y se trunca cualquier exceso no confirmado; si el checkpoint confirmado no es íntegro, se invalida la recuperación. Se conservan marcadores duraderos de confirmación o cancelación para impedir duplicados y reactivaciones. No se persisten QR de conexión ni permisos de sesión reutilizables. El acceso a fuentes tras reiniciar se garantiza mediante referencias autorizadas por la plataforma o nueva selección y verificación de contenido idéntico; no se exige acceso general al almacenamiento.

## 12. Casos límite y criterios transversales

| Caso | Resultado esperado |
| --- | --- |
| No existen equipos disponibles | Mostrar estado vacío y alternativas de conexión manual o QR. |
| Equipos en una red con aislamiento | Informar falta de conectividad; no prometer que la IP manual la resolverá. |
| Dos dispositivos con el mismo nombre | Distinguirlos por identidad y datos de conexión. |
| Cambia la IP de un equipo conocido | Actualizar la dirección sin cambiar su confianza criptográfica. |
| Identidad desconocida o modificada | Bloquear transferencia y solicitar verificación. |
| Archivo vacío / nombre Unicode | Procesar contenido válido y conservar un nombre seguro cuando la plataforma lo permita. |
| Nombre con separadores, recorrido de ruta o nombre reservado | Rechazar o normalizar de forma segura sin escribir fuera del destino. |
| Archivo superior al límite o tamaño declarado falso | Rechazar o interrumpir sin publicar datos parciales; preservar archivos previos confirmados. |
| Solicitud duplicada o autorización reutilizada | No iniciar otra transferencia ni duplicar archivos; no aceptar elementos ajenos al manifiesto autorizado. |
| Falta de espacio o permisos | Informar error y liberar recursos. |
| Se desconecta Wi-Fi o se cierra una app | Si el lote estaba autorizado, registrar interrupción recuperable, conservar checkpoint y ofrecer continuación manual al abrir y reconectar; si no estaba autorizado, no recuperar permisos. |
| Hash incorrecto | No publicar archivo como válido; detener resto del lote y conservar los ya confirmados. |
| Nombre ya existente | Guardar con un nombre seguro alternativo. |
| Confirmación final perdida | El emisor registra no confirmada, no éxito. |
| El archivo recibido fue borrado después | Mantener el historial e informar que el archivo ya no está disponible. |

Casos relacionados con lotes, cola y descubrimiento QR:

| Caso | Resultado esperado |
| --- | --- |
| Selección supera cantidad o tamaño agregado permitido | No encolar; explicar qué límite se excedió. |
| Cola llena | Rechazar nuevo lote sin eliminar los existentes. |
| Receptor ocupado | Cabeza espera reintento o cancelación; no envía contenido ni adelanta lotes. |
| Archivo desaparece o cambia durante la espera | No enviar silenciosamente; exigir revisión o nueva selección. |
| Fallo en segundo archivo de tres | Conservar el primero si confirmado, marcar segundo fallido y tercero no iniciado; mostrar resultado parcial. |
| QR ilegible, expirado, incompatible o con dirección ajena al alcance LAN | Rechazar sin iniciar conexión arbitraria; ofrecer IP manual. |
| QR anuncia una huella distinta de la identidad presentada | Bloquear el emparejamiento y la transferencia. |
| Permiso de cámara denegado o ausencia de cámara | Ofrecer lectura desde imagen o IP manual. |
| Reinicio con lotes pendientes | Registrar fallo por cierre antes de autorizar para los lotes ordinarios pendientes; mostrar por separado lotes autorizados recuperables y no iniciar automáticamente ninguna transferencia. |

Casos relacionados con pausa y recuperación:

| Caso | Resultado esperado |
| --- | --- |
| Pausa en medio de un bloque | Conservar solo los bloques durables confirmados; descartar el bloque incompleto; liberar turno. |
| Wi-Fi se pierde y vuelve | No transmitir automáticamente; ofrecer recuperación manual si la vigencia se puede comprobar conforme a RN-16. |
| Cierre inesperado entre escritura y checkpoint | Validar prefijo persistido y truncar bytes extra no confirmados; si no es válido, invalidar recuperación. |
| Original cambiado o acceso perdido | Si cambió el contenido, impedir reanudar; si solo se perdió acceso, permitir nueva selección idéntica verificada. |
| Offset inválido, bloque corrupto o manifiesto distinto | Bloquear continuación y limpiar parcial inválido; no escribir en posiciones arbitrarias ni publicar archivo. |
| Cancelación con el otro equipo desconectado | Invalidar recuperación local de forma duradera; limpiar remoto al conocer la cancelación o vencer; no reactivar el lote. |
| Vencimiento estando la app cerrada | Al abrir, rechazar la recuperación y limpiar si se comprueba la expiración. Si la vigencia es indeterminada, mantener la continuación bloqueada y aplicar la retención privada de RN-16. |
| Lote suspendido tras confirmar archivos previos | Conservar archivos previos, recuperar el actual y continuar pendientes sin duplicarlos. |
| Otro lote activo o cola llena al reanudar | No iniciar en paralelo; encolar al final si hay capacidad, o informar y conservar suspensión válida. |
| Cuota de recuperación agotada | Al alcanzar 10 contextos suspendidos o 1 GiB de parciales por dispositivo, impedir una nueva operación que exceda la capacidad reservable, sin borrar recuperaciones válidas ajenas; permitir continuar una operación existente si respeta las cuotas. |
| Confirmación de archivo perdida durante suspensión | Reconciliar evidencia persistida sin duplicados; si el resultado final no se puede comprobar, mantener no confirmada. |

## 13. Criterios de aceptación del MVP y trazabilidad

| ID | Demostración o prueba de aceptación | Cobertura principal |
| --- | --- | --- |
| AC-01 | Cambiar el nombre, reiniciar y verificar persistencia de identidad y configuración. | RF-01, RF-02, RF-20 |
| AC-02 | Descubrir un equipo, detectar su desaparición y conectar por IP manual o QR válido. | RF-03–RF-05, RF-23, RNF-05 |
| AC-03 | Emparejar equipos y bloquear una identidad no verificada o revocada. | RF-06, RF-07, RNF-07 |
| AC-04 | Transferir un lote de varios archivos sintéticos Android → Windows y Windows → Android; comparar tamaño y SHA-256 de cada archivo, revisar guardado y confirmaciones. | RF-08–RF-16, RNF-01 |
| AC-05 | Rechazar y expirar solicitudes; comprobar que no se transmitió contenido. | RF-09–RF-11, RNF-06 |
| AC-06 | Cancelar con ambos iniciadores, con desconexión y con equipo oculto para una operación conocida. Verificar invalidez, limpieza local, conservación de confirmados y propagación cuando se conoce. Intercalar oferta tardía y barrera durable anticipada, incluido fallo o agotamiento. | RF-14, RF-17, RF-27, RN-17 |
| AC-07 | Probar fuentes alteradas, tamaños incorrectos, nombres inseguros y nombres Unicode válidos sobre 255 B hasta 1024 B. Verificar nombre local seguro cuando proceda, rechazo sobre 1024 B, autorización no reutilizable, archivo ajeno y dispositivo ocupado. | RF-08, RF-11, RF-15–RF-17, RF-24, RNF-08 |
| AC-08 | Cerrar y abrir LocalDrop; consultar registros, preferencias y estados terminales. | RF-18–RF-20, RNF-10 |
| AC-09 | Consultar diagnóstico y métricas reales; verificar que no se inventan mediciones. | RF-13, RF-21, RF-22 |
| AC-10 | Repetir el flujo principal sin Internet y con LAN disponible. | RNF-02, RN-12 |
| AC-11 | Transferir archivos sintéticos de 0 bytes, 1 MiB, 10 MiB, 100 MiB y 500 MiB; rechazar 500 MiB + 1 byte; aceptar lotes válidos de hasta 10 archivos y 1 GiB inclusive, y rechazar 11 archivos o 1 GiB + 1 byte. | RF-08, RF-15, RNF-03, RNF-04 |
| AC-12 | Perder confirmación final con receptor terminal. Comparar alcance inmediato, conciliación manual autorizada y ausencia de evidencia o vigencia. Probar límite de la ventana terminal de 24 h e indeterminación. Verificar conservación del resultado receptor, ausencia de nuevos datos y éxito emisor solo cuando se acreditan todos los recibos. | RF-16–RF-19, RF-26, RN-10, RN-18 |
| AC-13 | Encolar tres lotes, comprobar orden FIFO y ausencia de solapamiento, cancelar un pendiente y verificar que no se envió solicitud para él; comprobar el límite de 10 pendientes, rechazar un undécimo, y comprobar que la cabeza ocupada bloquea el avance de los siguientes hasta reintento manual o cancelación. | RF-09, RF-14, RF-24, RN-04, RNF-03 |
| AC-14 | Comprobar que solo se admite aceptar o rechazar el lote completo, sin selección parcial previa. Aceptar tres archivos e introducir un fallo no recuperable en el segundo: conservar el primero confirmado, marcar el segundo fallido, impedir el tercero y mostrar resultado parcial. Probar también cancelación y lote de archivos vacíos. | RF-12–RF-19, RN-13 |
| AC-15 | Generar y mostrar QR en ambas plataformas; escanear con cámara en Android e importar una imagen QR en ambas plataformas. Comprobar vigencia de 120 s y rechazo por el emisor del QR al vencer el plazo, incluso si el lector presenta una vigencia distinta. Rechazar QR inválido, expirado, fuera de LAN o de identidad discrepante; comprobar que no evita emparejamiento ni autorización. | RF-05–RF-07, RF-23, RN-14, RNF-06–RNF-08 |
| AC-16 | Reiniciar con lotes ordinarios pendientes o autorizados activos; comprobar historial reconciliado, recuperables separados y ausencia de envíos automáticos. | RF-18, RF-24, RF-26, RF-27, RNF-10 |
| AC-17 | Pausar manualmente un archivo sintético de 500 MiB en medio de un bloque, reanudar tras nuevo consentimiento y comprobar que el primer byte reenviado coincide con el checkpoint durable, sin reenviar bloques confirmados; comparar SHA-256 final. | RF-25–RF-27, RF-15, RN-15 |
| AC-18 | Cortar Wi-Fi durante el segundo archivo de un lote, restablecer la LAN y reanudar manualmente; conservar el primero sin duplicarlo, completar los pendientes y verificar todos los hashes. | RF-17, RF-26, RF-27, RN-18 |
| AC-19 | Reiniciar ambos equipos durante un lote autorizado y recuperar desde checkpoint, incluidos cierres entre escritura y confirmación. Reseleccionar fuente pendiente idéntica si perdió permiso. Confirmar que las fuentes ya confirmadas pueden faltar o cambiar sin releerlas ni retransmitirlas. | RF-26, RF-27, RNF-10, RNF-14 |
| AC-20 | Alterar fuente, prefijo, hash de bloque, offset, manifiesto o identidad y comprobar rechazo seguro, sin publicar contenido inválido ni reusar permisos de sesión. Probar también rechazo explícito del receptor. | RF-07, RF-15, RF-26, RF-27, RN-15, RN-17 |
| AC-21 | Con relojes de prueba, comprobar vencimiento exacto tras suspensión registrada y estimado tras cierre abrupto sin instante fiable. Verificar el aviso de estimación, la conservación del plazo por reinicios, cola, negociación e intentos fallidos y que solo reanudar efectivamente y volver a suspender inicia otro plazo. Comprobar vigencia por extremo, bloqueo y retención privada dentro de las cuotas cuando la vigencia sea indeterminada. Demostrar cancelación y limpieza cuando se comprueba la expiración o invalidez, sin borrar confirmados. Al volver a poder comprobar la vigencia, verificar el mismo vencimiento. | RF-26, RF-27, RN-16, RNF-09, RNF-10, RNF-14 |
| AC-22 | Pausar un lote con otros esperando; verificar liberación del turno, incorporación de la continuación al final de FIFO, ausencia de solapamiento, tratamiento de cola llena/receptor ocupado y persistencia del vencimiento. Verificar los límites de 10 contextos suspendidos y 1 GiB de parciales por dispositivo: rechazar operaciones que excedan la capacidad reservable sin borrar parciales válidos ajenos. | RF-24–RF-27, RN-04, RNF-03, RNF-14 |

Los escenarios BDD y las pruebas deberán referenciar estos identificadores. Los casos que requieran dos dispositivos reales se verificarán además del flujo automatizado local. Todas las pruebas figuran como pendientes en esta versión.

## 14. Investigación y requisitos del proceso académico

La investigación principal comparará la transferencia mediante lectura completa (solo en un experimento controlado y con tamaños seguros para la RAM disponible) y mediante streams, utilizando archivos sintéticos y condiciones controladas. Se incluirá una transferencia por streams de 500 MiB y, si es viable, un lote múltiple; no se obliga a cargar 500 MiB en RAM en el experimento de referencia. Se registrarán tamaño, duración de extremo a extremo, velocidad de transmisión y consumo de memoria, separando las mediciones de cualquier estimación. Como evaluación complementaria, se propone medir bytes reenviados, tiempo de recuperación y coste de checkpoints frente a reiniciar desde cero, manteniendo el experimento de streams como investigación principal. El diseño experimental, las fuentes y los resultados se documentarán en `docs/investigacion.md`.

Para el proceso de desarrollo se utilizará Codex, especificación previa al código, escenarios BDD, TDD, revisión humana, ramas y PRs, CI/CD y protección de `main`. Se contempla un servidor MCP de diagnóstico limitado a recursos de prueba y un Agent Skill especializado en pruebas del protocolo. Se registrarán interacciones relevantes y al menos tres errores reales del agente con su detección y corrección en `docs/bitacora_ia.md`. Estos requisitos del proceso no son funciones que el usuario final deba ejecutar.

## 15. Definición de terminado

- Requisitos y criterios de aceptación revisados por los integrantes; cambios de alcance documentados.
- Flujo principal demostrado en Android y Windows, con lote múltiple, cola FIFO, descubrimiento QR y verificación individual del contenido recibido.
- Escenarios de rechazo, errores, seguridad y persistencia comprobados, incluida pausa/reanudación manual, pérdida de conexión, cierre y recuperación, cancelación definitiva, expiración y corrupción de bloques.
- Pruebas unitarias y de flujo principal automatizadas; análisis estático limpio y CI verde.
- Documentos de arquitectura, API, seguridad, MCP, investigación, bitácora y retrospectiva actualizados con evidencias reales.
- Bloque avanzado implementado y evaluado; revisión de dependencias y modelo de amenazas documentados.
- Release v1.0, APK instalable y documentación de ejecución para Windows; demostración en vivo y respaldo de la demo.
- Ningún requisito se considera satisfecho únicamente porque el agente haya generado código o una descripción.

## 16. Decisiones técnicas pendientes

Las decisiones de diseño e implementación deberán desarrollarse en los siguientes documentos, respetando los requisitos, restricciones y criterios de aceptación establecidos en esta especificación.

| Documento | Aspectos por definir |
| --- | --- |
| `docs/arquitectura.md` | Arquitectura del sistema, componentes, tecnologías, versiones mínimas de Android y Windows, persistencia, acceso a archivos de origen, escritura durable, gestión de recursos, checkpoints, reconciliación y limpieza de archivos temporales. |
| `docs/api.md` | Descubrimiento UDP, formato QR, contratos de comunicación, endpoints, manifiestos, tiempos de espera, bloques, offsets, confirmaciones, pausa, reanudación, cancelación y tratamiento de errores. |
| `docs/seguridad.md` | Modelo de amenazas, verificación bilateral de identidad, emparejamiento, certificados TLS, protección de claves, autenticación de manifiestos, autorización, validación de entradas y protección de archivos temporales. |
| `docs/investigacion.md` | Viabilidad técnica, referencias bibliográficas, metodología experimental, métricas de rendimiento, consumo de memoria y evaluación de los mecanismos de recuperación. |

Los tiempos de espera y descubrimiento establecidos como valores de referencia, así como el tamaño candidato de bloque de 1 MiB, deberán ratificarse durante el diseño técnico.

Cualquier modificación del alcance, comportamiento o restricciones del producto deberá reflejarse en esta especificación antes de su implementación. Los documentos de diseño deberán mantener trazabilidad con los requisitos y criterios de aceptación correspondientes.