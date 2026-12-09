> **Nota de alcance 08/12/2026.** Plan histórico de investigación; B4 aplicará INV-L01 (stream frente a lectura completa) y conservará mTLS como INV-L02, sin presentar mediciones inexistentes. [MVP ratificado](mvp_entrega.md). El contenido siguiente se conserva como histórico hasta su actualización en el paquete correspondiente.

## INV-L01 ejecutada para el MVP — hashing local sintético

El 08/12/2026 se ejecutó [`tools/bench_stream.py`](../tools/bench_stream.py) con CPython 3.14.6 en Windows, un solo proceso, sin red ni Flutter. El script crea archivos sintéticos deterministas de 1, 10 y 50 MiB en un temporal, calcula SHA-256 del mismo contenido mediante lectura completa (`full`) y lectura de 64 KiB (`stream`), tres repeticiones por variante y tamaño, alternadas, y elimina los archivos al terminar. Mide tiempo con `perf_counter_ns` y pico de **asignaciones Python rastreadas** con `tracemalloc.get_traced_memory`; no mide RSS, memoria nativa, disco, TLS ni transferencia entre dispositivos. Los 18 hashes coincidieron. [CSV original](../evidencias/investigacion/inv-l01-results.csv).

| MiB | Mediana completa: ms / pico MiB | Mediana stream: ms / pico MiB |
| ---: | ---: | ---: |
| 1 | 0,880 / 1,125 | 0,710 / 0,251 |
| 10 | 9,286 / 10,126 | 8,011 / 0,251 |
| 50 | 45,350 / 50,126 | 38,913 / 0,251 |

En este banco, el pico rastreado de la variante completa crece con el tamaño y el de stream permanece cerca de 0,251 MiB. Los tiempos son de hashing local y pueden reflejar caché del sistema y orden de ejecución; no se infiere una mejora de velocidad de transferencia en LAN. [Python `tracemalloc`](https://docs.python.org/3/library/tracemalloc.html) define ese pico como bloques rastreados por el módulo; [Python `hashlib`](https://docs.python.org/3/library/hashlib.html) documenta el cálculo incremental con `update`. En LocalDrop, [`LocalFileStore`](../Aplicacion/local_drop/lib/infrastructure/file_store.dart) usa `openRead()`/streams para instantánea, recepción y SHA-256: esta medición apoya la decisión de evitar retener el archivo completo, pero no prueba el consumo de memoria real de Flutter en Android/Windows. La lectura completa permanece solo en el banco aislado. Script y CSV: commit `e6bdfcb`; la comparación física de memoria queda pendiente.


### Réplica independiente de Claude

La [réplica](investigacion_anexo.md) usa CPython 3.11.9 en Windows y cinco repeticiones por tamaño y variante. Genera sus propios fixtures deterministas y ejecuta cada medición en un subproceso. Mide tanto el pico de asignaciones Python con `tracemalloc` como el pico de Working Set que informa Windows, y conserva por separado la duración de arranque. Los 30 hashes coinciden. [CSV y gráficas](../evidencias/investigacion/claude/INDICE.md)

Las dos ejecuciones mantienen prácticamente constante el pico rastreado al usar streaming de 64 KiB y muestran crecimiento proporcional al tamaño con lectura completa. A 50 MiB, la mediana de Codex fue 50,126 frente a 0,251 MiB de asignaciones rastreadas. La réplica midió 52 437 727 frente a 131 631 bytes para esa métrica y, por separado, 75 657 216 frente a 23 212 032 bytes de Working Set. Las medianas de tiempo fueron 45,350 frente a 38,913 ms en Codex y 116,020 frente a 47,434 ms en la réplica. El intérprete, la base de memoria, el aislamiento por proceso, los fixtures y la dispersión de tiempos limitan una comparación directa. El resultado común se limita a hashing local de archivos sintéticos.

El runtime Flutter usa streams de Dart y SHA-256 final, con límite de 50 MiB por operación. Los 2 MiB del texto histórico corresponden al diseño previo con bloques lógicos.
# LocalDrop — Investigación aplicada

## 1. Tema, propósito y alcance

**Transferencia eficiente, segura y recuperable de archivos mediante streams, bloques, checkpoints e identidad criptográfica en sistemas P2P.**

LocalDrop busca transferir archivos directamente entre Android y Windows mediante una LAN, sin Internet ni servidor central. Un archivo puede alcanzar 500 MiB y un lote, 1 GiB. La aplicación debe mantener la interfaz operable, comprobar integridad y recuperar manualmente lotes autorizados sin reenviar bloques ya confirmados y validados. El problema computacional es reducir los datos retenidos simultáneamente en memoria y el trabajo repetido al interrumpir una transferencia, manteniendo las garantías de integridad, autorización y persistencia.

La investigación va más allá de mencionar bibliotecas: se compararán estrategias implementadas bajo condiciones controladas, se conservarán datos originales, se relacionarán los resultados con las decisiones arquitectónicas y se documentarán los límites.

La investigación principal (INV-01) es obligatoria según SDD v1.3 §14. INV-02 e INV-03 son complementarias, priorizadas según tiempo y recursos. INV-04 integra la investigación documental de seguridad aportada por el usuario y el diseño de comprobaciones de viabilidad para ADR-06. Su investigación criptográfica se mantiene condicionada; las garantías de seguridad de la SDD siguen siendo obligatorias, aunque no se ejecuten todas las comparaciones de alternativas. No sustituyen los criterios de aceptación obligatorios de recuperación. Si no pueden ejecutarse todas las variantes, registrar el motivo y no presentar conclusiones experimentales inexistentes. La investigación es distinta del Agent Skill elegido como bloque avanzado.

### 1.1. Fuentes internas y requisitos académicos

| Fuente | Relación |
| --- | --- |
| `Proyecto_Final.pdf`, p. 4, §6 | Exige tema relevante, fuentes, aplicación real con commits/PRs, resultados y límites, pruebas y errores del agente corregidos. |
| `spec/spec.md` v1.3, §§4, 6, 10, 13–16 | Límites, streams, integridad, recuperación, investigación y aceptación. |
| `spec/escenarios.feature`, reglas de transferencia, progreso, pausa, recuperación y cuotas | Escenarios de comportamiento y evidencias complementarias de memoria. |
| `AGENTS.md`, §§5, 7–8, 10–12 | Decisiones de arquitectura, verificación, seguridad y registro de investigación. |
| `docs/arquitectura.md` v1.2; `docs/api.md` v1.1; `docs/seguridad.md` v1.0 | Contratos ratificados; ADR-06 y garantías técnicas pendientes. |
| `investigacion_seguridad1.md` | Investigación documental aportada por el usuario: TLS, identidad, amenazas, dependencias, plataformas y alternativas; incorporada en §7 y anexo A con conciliaciones explícitas. |

Se contrastaron la documentación vigente del repositorio y los cierres de API y seguridad. La metodología permanece candidata y no contiene resultados experimentales. El anexo A se conserva como investigación histórica: sus propuestas, versiones y puntuaciones no reemplazan las ratificaciones posteriores. Consultar plan/tareas para ejecución.

## 2. Preguntas, objetivos e hipótesis

| ID | Pregunta | Hipótesis comprobable | Objetivo |
| --- | --- | --- | --- |
| INV-01 | ¿Qué efecto tiene procesar datos incrementalmente frente a retener el archivo completo en memoria? | Con el mismo protocolo, streams reducen el pico de memoria atribuible a la transferencia para archivos grandes y evitan una dependencia lineal dominante de los bytes de contenido; el efecto en tiempo no se presupone. | Medir memoria y duración de emisor y receptor, verificar integridad y observar escalabilidad. |
| INV-02 | ¿Qué cambia al variar el bloque lógico? | Bloques mayores reducen el número de solicitudes y commits para archivos grandes; pueden aumentar buffers y latencia de confirmación. El mejor rendimiento depende del equipo y de la red. | Comparar 512 KiB, 1, 2 y 4 MiB en un banco aislado, sin cambiar el MVP. |
| INV-03 | ¿Qué trabajo evita continuar desde un checkpoint durable? | Si un prefijo válido de D bytes permanece confirmado, se pueden evitar D bytes de retransmisión de contenido frente a reiniciar; el tiempo total puede variar por reconciliación, nueva autorización y hash. | Medir bytes reenviados, tiempo de recuperación y corrección ante cierres. |
| INV-04 | ¿Cómo establecer identidad bilateral en una LAN sin autoridad central y con IP cambiante, antes de transmitir datos sensibles? | mTLS con certificados por instalación y confianza fuera de banda puede reducir la autenticación propia frente a firmas HTTP, si el SDK y plataformas permiten validación previa y protección de claves; la viabilidad no se presupone. | Contrastar requisitos, alternativas y puertas eliminatorias; probar la candidata prioritaria y documentar límites. |

**Objetivo general:** determinar las ventajas y costes reales de las técnicas elegidas, con una metodología reproducible y conclusiones limitadas a las condiciones observadas.

No se fija una velocidad mínima ni se presume que 2 MiB sea óptimo. Una hipótesis no confirmada también es un resultado válido. Los límites de la SDD son criterios de producto; las expectativas de este documento son hipótesis, no nuevos requisitos.

## 3. Fundamento técnico y fuentes

### 3.1. Lectura completa y procesamiento incremental

En Dart, `File.readAsBytes()` entrega todos los bytes de un archivo como una lista, mientras que `File.openRead()` devuelve eventos con fragmentos y permite indicar un rango de lectura [R01, R02]. Para un archivo de N bytes, retener un arreglo completo demanda espacio O(N) para contenido. Un proceso incremental con un máximo fijo de fragmentos en vuelo y tamaño de bloque B demanda O(B) para contenido, independientemente de N. Esto no significa memoria constante para todo el proceso: el manifiesto conserva O(ceil(N/B)) hashes y existen buffers TLS, HTTP, asignaciones nativas, cachés, interfaz y runtime.

Un stream no garantiza por sí solo memoria acotada. Es necesario limitar las colas, esperar el consumo y propagar backpressure (control del productor según la capacidad del consumidor). Las suscripciones de Dart admiten pausa y cancelación, y ciertos productores pueden almacenar eventos si no se controla su ritmo [R03, R04]. En el MVP habrá una sola transferencia activa y un bloque lógico en vuelo; las lecturas físicas de disco pueden ser menores que el bloque lógico. No usar `Future.wait` para leer todos los bloques, `toList`/`fold` para acumular el archivo ni buffers que crezcan sin límite.

En Windows se puede trabajar con archivos locales mediante `dart:io`. Android puede entregar una URI `content://` a través de Storage Access Framework; no se supone que sea una ruta Dart ni que el proveedor admita búsqueda aleatoria. El adaptador debe consumir los bytes por una interfaz de fuente acotada y respetar los permisos y la disponibilidad offline [R05]. El banco primario utilizará archivos sintéticos locales con fuentes equivalentes; se realizará además la comprobación de los adaptadores reales.

### 3.2. Segmentación e integridad

El bloque lógico aprobado es B = 2 MiB = 2 097 152 bytes. No equivale al tamaño de un paquete TCP ni al de una lectura física. El manifiesto conserva tamaños, orden, SHA-256 completo y hash de cada bloque. El paquete candidato `crypto` expone conversión incremental para hashes [R06]; la compatibilidad con el SDK y dependencias concretas se comprobará antes de instalarlo.

Para un archivo de N bytes:

```text
cantidad(N, B) = ceil(N / B) si N > 0; 0 si N = 0
offset(i)      = i * B
longitud(i)    = min(B, N - offset(i))
```

Los índices empiezan en cero; las últimas dos fórmulas se aplican solo a bloques existentes. Se procesa un hash por bloque y un hash completo por archivo. El tamaño y hash final se comprueban sobre el archivo receptor real antes de publicación. La coincidencia de SHA-256 verifica integridad con respecto al digest esperado; no autentica por sí sola a un emisor. Los hashes esperados se vinculan al manifiesto autenticado conforme a SDD RF-06, RF-11, RF-15 y RF-27.

### 3.3. Checkpoint de aplicación y durabilidad

Un checkpoint de LocalDrop representa un prefijo de contenido validado y registrado de forma durable. No debe confundirse con el checkpoint interno de SQLite, que transfiere cambios del WAL a la base principal [R07]. El modo WAL con `synchronous=FULL` añade sincronización al commit según SQLite [R08]. La API `RandomAccessFile.flush()` documenta la operación de vaciado de los datos del archivo [R09]; no se presupone que una sola llamada garantice durabilidad ante cualquier fallo físico ni atomicidad entre el archivo y la base de datos.

Secuencia prevista: validar hash y longitud del bloque → escribir → flush apropiado → commit del nuevo offset → ACK. Tras un cierre, verificar el prefijo persistido y truncar los bytes posteriores al último checkpoint válido. Un checkpoint persistido cuyo ACK se perdió puede reconciliarse sin reenviar el bloque. Los hashes corruptos invalidan la recuperación; no se reparan bloques selectivamente. El journal de publicación permite reconciliar el guardado final sin duplicar archivos.

### 3.4. Modelo de coste teórico

Sea N el tamaño, B el bloque, k = ceil(N/B), y t_f, t_c, t_a los costes medios de flush, commit y espera de confirmación por bloque. Como aproximación conceptual para una transferencia secuencial:

```text
T ≈ T_preparacion + T_lectura_red_escritura_hash
    + k * (t_f + t_c + t_a) + T_verificacion_publicacion
```

No es una predicción calibrada. Los tiempos pueden solaparse dentro del procesamiento de un bloque y dependen de red, TLS, almacenamiento, caché y planificación del SO. Los componentes deberán instrumentarse como fases excluyentes o métricas diagnósticas (no sumarlos dos veces). El procesamiento total de contenido es O(N) para B fijo; la retención del manifiesto es O(k). Aumentar B reduce k, no necesariamente el tiempo total.

## 4. INV-01 — Streams frente a lectura completa

### 4.1. Diseño de comparación

Se propone un banco de pruebas separado del producto, por ejemplo `experimentos/transferencia/` (ruta prevista de trabajo, ver [plan INC-13](../spec/plan.md#inc-13--investigación-aplicada)). Las dos variantes comparten formato de bloque de 2 MiB, hashes, protocolo HTTPS, almacenamiento temporal, flush/commit/ACK, verificación final, datos y condiciones de red. Solo difiere la estrategia de retención de contenido. Se comparan los procesos emisor y receptor por separado.

| Variante | Emisor | Receptor |
| --- | --- | --- |
| A — Lectura completa (referencia experimental) | Cargar un archivo sintético completo en un buffer contiguo, construir el manifiesto y enviar vistas o rangos del buffer en bloques. Mantener el buffer hasta terminar el envío. | Reservar/retener un buffer de contenido completo y rellenarlo por bloques, verificando y persistiendo cada rango con el mismo protocolo. No crear una segunda copia completa de manera artificial. |
| B — Streams (estrategia del MVP) | Preparar hashes incrementalmente y releer la fuente por fragmentos para enviar un bloque cada vez, validando contra el manifiesto. | Verificar y persistir un bloque acotado y liberar/reutilizar su buffer antes del siguiente. |

La variante A es un **control de retención completa**, no una propuesta de implementación. Ambos receptores escriben por bloque y verifican al final el archivo real: así no se gana velocidad artificialmente omitiendo checkpoints, integridad o guardado. La referencia A puede reutilizar en RAM los bytes de preparación; B puede releer disco. Registrar ese efecto como parte de la estrategia y medir preparación/envío por separado. Utilizar fixtures inmutables y las mismas comprobaciones de contenido; no extrapolar la variante A a fuentes mutables o a recuperación real. En caso de querer aislar exclusivamente el efecto de retención en un extremo, añadir comparación A/B en emisor con receptor B fijo, o viceversa, como extensión explícita, no mezclar con el conjunto principal.

### 4.2. Variables

| Tipo | Variable | Control/medición |
| --- | --- | --- |
| Independiente | Retención de contenido | Completa vs. incremental. |
| Independiente | Tamaño | 10, 100 MiB; 500 MiB obligatorio en streams, referencia completa solo si es segura. |
| Estrato | Dirección | Android → Windows y Windows → Android. |
| Dependiente primaria | Memoria pico por proceso | RSS muestreado y delta respecto de línea base, con métricas auxiliares de heap. |
| Dependientes secundarias | Tiempo y velocidad | Tiempo extremo a extremo, preparación, transmisión, verificación/guardado; throughput útil. |
| Control | Protocolo e integridad | Mismos bytes, bloques, TLS, hashes, confirmaciones, persistencia, límites y destino en cada pareja. |
| Control | Entorno | Mismos equipos, build, red, estado energético, condiciones de muestreo y almacenamiento. |

### 4.3. Matriz de ensayos

| Tamaño | Bytes | Variante A | Variante B | Propósito |
| --- | ---: | --- | --- | --- |
| 0 bytes | 0 | Opcional, prueba de control | Validación funcional | Sin división por cero ni bloques ficticios. |
| 1 MiB | 1 048 576 | Opcional | Validación funcional | Bloque corto. |
| 10 MiB | 10 485 760 | Sí, tras control de recursos | Sí | Comparación de referencia. |
| 100 MiB | 104 857 600 | Solo si supera control de recursos | Sí | Comparación de tamaño mayor. |
| 500 MiB | 524 288 000 | No exigida; solo si es claramente segura | Sí | Demostrar procesamiento incremental en el límite. |
| Lote múltiple válido | Según fixture | No requerida | Si es viable | Observar memoria y procesamiento secuencial. |

Plan base: cinco pares A/B por cada tamaño comparativo seguro y dirección, con una ejecución de calentamiento por configuración excluida del análisis. Para 10 y 100 MiB en dos direcciones, son 20 pares y 40 ejecuciones medidas; a esto se añaden cinco ensayos B de 500 MiB por dirección (10), sin contar calentamientos ni validaciones funcionales. Si faltan recursos, ejecutar primero una dirección y luego la otra; se propone un mínimo de tres pares por celda si no se logran cinco, declarar la reducción y evitar generalizaciones. No duplicar artificialmente muestras de un mismo ensayo. Las validaciones obligatorias Android ↔ Windows siguen pendientes aun si se reduce la investigación comparativa.

Antes de la variante A, evaluar memoria del proceso, RAM disponible, límites del sistema, espacio libre y costes auxiliares. Empezar por 10 MiB y escalar gradualmente solo con evidencia de margen. Como control conservador propuesto, requerir una memoria disponible claramente superior a la retención prevista (por ejemplo, al menos cuatro veces N además de margen para runtime y otros procesos, en ambos extremos); no es garantía de que Android no termine el proceso. Si hay presión de memoria, swapping relevante, advertencia de sistema o límite de app desconocido, omitir o reducir A. Nunca provocar OOM deliberadamente ni utilizar datos personales. Registrar variantes omitidas, no estimarlas como observaciones.

### 4.4. Instrumentación

- Tiempo: `Stopwatch` de Dart para duración transcurrida local [R10]. El emisor mide desde inicio de preparación hasta última confirmación durable; se registran etapas y se excluye espera humana de la medida técnica principal, manteniendo la duración completa como dato separado. No restar timestamps absolutos de dos equipos con relojes no sincronizados.
- Memoria principal: `ProcessInfo.currentRss` en bytes, muestreado a intervalo objetivo de 100 ms (confirmar que no altera materialmente el resultado); registrar intervalo real y capturas en los límites de fase. El RSS es memoria residente de proceso, no tamaño del heap Dart y su significado depende de plataforma [R11]. Usar mismo método en A y B de cada equipo.
- Pico de vida del proceso: `ProcessInfo.maxRss`, si funciona correctamente en el entorno, es un high-water mark acumulado de proceso, no un pico reiniciable por ensayo [R12]. Reiniciar procesos entre ejecuciones medidas si se emplea esta métrica y documentar el calentamiento/baseline. No atribuir un pico previo al archivo.
- Complemento Flutter: DevTools Memory, heap usado, externo, RSS y eventos GC; el gráfico tiene resolución de muestreo propia (la documentación consultada indica 500 ms) y puede perder picos breves [R13]. Utilizarlo para diagnóstico, no como sustituto silencioso de la métrica primaria. Perfilar con build `profile` cuando sea aplicable; no mezclar cifras de debug, profile y release [R14].
- Android: `adb shell dumpsys meminfo -a <paquete_o_pid>` para PSS/RSS y diagnóstico [R15]. Windows: Working Set y Private Bytes mediante herramientas del SO [R16, R17]. Registrar unidad, frecuencia, PID y método. PSS, RSS, Private Bytes y heap no son equivalentes; comparar siempre la misma métrica por equipo, no sumar métricas incompatibles.
- Control de sesgo: registrar máximo observado, eventos de GC, baseline y el efecto del observador. Si la instrumentación perturba tiempos, usar un ensayo diagnóstico separado y mantener el método idéntico en comparaciones.

La generación de archivos queda fuera de las mediciones: escribir fixtures en fragmentos con semilla y patrón definidos, guardar tamaño y hash esperado, validar por una herramienta independiente. Los archivos sintéticos no se suben al repositorio; conservar el generador y las semillas. El banco principal usa almacenamiento privado/controlado en ambos extremos; las pruebas con SAF y destinos finales del MVP se documentan aparte. No extrapolar automáticamente resultados de loopback o emulador a una LAN física.

## 5. INV-02 — Tamaño de bloques y coste de checkpoint

### 5.1. Modelo teórico

Para un archivo de 500 MiB, sin reintentos, una petición binaria y un ACK por bloque, un commit de checkpoint por bloque y SHA-256 de 32 bytes binarios por hash:

| Bloque | Bytes por bloque | Bloques | Hashes binarios (KiB) | Máximo de contenido no durable del bloque en curso (MiB) |
| --- | ---: | ---: | ---: | ---: |
| 512 KiB | 524 288 | 1 000 | 31,25 | 0,5 |
| 1 MiB | 1 048 576 | 500 | 15,625 | 1 |
| **2 MiB (MVP)** | 2 097 152 | 250 | 7,8125 | 2 |
| 4 MiB | 4 194 304 | 125 | 3,90625 | 4 |

Los hashes de archivo completo, campos JSON y cabeceras no están incluidos. Si los hashes son hexadecimales, cada uno ocupa 64 caracteres ASCII. La cota de bytes no durables supone un solo bloque en vuelo, checkpoint anterior válido y una interrupción; no cubre corrupción, reintentos repetidos ni bytes de protocolo. Un bloque durable cuyo ACK se pierde puede reconciliarse sin repetirlo. La cota de bloques por lote de 1 GiB con 10 archivos para B = 2 MiB es 521 (512 + 9 por redondeo individual), no 512 necesariamente.

### 5.2. Procedimiento

Utilizar exclusivamente la estrategia B incremental. Mantener tamaño de archivo, equipos, red, TLS, política de flush y commit, hash, número de bloques en vuelo (1) y método de instrumentación. Variar B solo en el banco; cada ejecución crea un manifiesto nuevo con el tamaño elegido. No negociar cambios de B durante un lote ni alterar el contrato de producción.

Propuesta: archivo de 100 MiB, cuatro tamaños de bloque, cinco repeticiones por configuración en una dirección previamente seleccionada y registrada (20 ensayos). Extensión opcional de 500 MiB o segunda dirección; reutilizar ensayos de INV-01 únicamente si son idénticos en condiciones y están identificados, sin contabilizar dos veces. Aleatorizar o balancear orden de tamaños. Medir:

- Tiempo extremo a extremo y throughput útil.
- Pico de memoria y máximo de bytes de contenido retenidos por la instrumentación.
- Cantidad de bloques y commits; duración de hash, flush y commit; latencia de ACK (desde petición hasta respuesta en el emisor, incluye red y trabajo receptor).
- Si se dispone de una interrupción comparable, cantidad de datos no durables y latencia de pausa.

No modificar SQLite a `synchronous=NORMAL/OFF` para mejorar artificialmente el rendimiento. No afirmar que 2 MiB es óptimo si no se observa. Si una alternativa muestra ventajas, proponer una revisión explícita del ADR-08, no cambiar el contrato automáticamente.

## 6. INV-03 — Recuperación mediante checkpoints

### 6.1. Comparación y modelo teórico

Con N bytes de archivo, D bytes de prefijo durable validado por el receptor y B como bloque fijo, reiniciar desde cero exige N bytes de contenido después de restablecer conexión. Recuperar requiere N − D bytes del archivo actual. La diferencia es D y el ahorro relativo de contenido en esa fase es 100 × D/N (N > 0). Se excluyen cabeceras, hashes, mensajes de control y bytes enviados antes de la interrupción; estos pueden medirse aparte. El tiempo no se deduce de esta proporción porque recuperar implica leer y verificar fuente/prefijo, nuevo consentimiento y reconciliación.

| Archivo N | Prefijo D | Reinicio | Continuación | Ahorro de contenido teórico |
| --- | ---: | ---: | ---: | ---: |
| 500 MiB | 50 MiB | 500 MiB | 450 MiB | 10 % |
| 500 MiB | 250 MiB | 500 MiB | 250 MiB | 50 % |
| 500 MiB | 350 MiB | 500 MiB | 150 MiB | 70 % |
| 500 MiB | 450 MiB | 500 MiB | 50 MiB | 90 % |

El escenario BDD de 350 MiB corresponde a 175 bloques durables de 2 MiB, offset 367 001 600 bytes, y quedan 75 bloques completos. No confundir los 150 MiB pendientes con bytes duplicados. Si antes de desconectar se enviaron bytes posteriores a D, estos pueden retransmitirse; contar por separado bytes útiles, bytes de contenido transmitidos totales y bytes repetidos. En reinicio, incluso el prefijo válido se vuelve a enviar como nuevo lote de comparación, no como comportamiento automático del MVP.

### 6.2. Procedimiento

1. Crear un archivo sintético de 500 MiB y comprobar el SHA-256 esperado fuera del ensayo. Usar B = 2 MiB y el mismo banco de almacenamiento y TLS para ambas variantes.
2. Iniciar una transferencia autorizada y medir desde preparación hasta el punto de interrupción. Interrumpir de manera reproducible después de confirmar D = 350 MiB y durante el bloque siguiente, por ejemplo tras procesar 1 MiB adicional no durable. El gancho de fallo será exclusivo del banco y no una funcionalidad del producto. Verificar que el receptor realmente conservó D y descarta el exceso al recuperar.
3. Restaurar la comunicación; en comparación A, terminar/cancelar la operación original según corresponda y crear un lote nuevo con autorización explícita, sin conservar resultados duplicados en el mismo destino de ensayo. En B, solicitar manualmente continuar el mismo lote con nueva conexión y consentimiento; comprobar identidades según el entorno, manifiesto, vigencia, fuente y prefijo. No reenviar desde un offset arbitrario ni reutilizar permiso anterior.
4. Medir tiempo técnico desde inicio de recuperación/reinicio hasta última confirmación, por separado espera humana, validación de prefijo, validación de fuente y reenvío. Conservar ambos hashes finales y contadores de bytes. Repetir cinco pares con el mismo punto de fallo; priorizar 350 MiB por AC-17. Si es viable, añadir otros prefijos del modelo teórico; no declarar todos ejecutados por tener una fórmula.
5. En una segunda serie de verificación, inyectar cierres en los puntos de fallo siguientes. No hace falta convertir toda la matriz de fallos en comparaciones de rendimiento; la corrección sigue siendo obligatoria para el MVP.

### 6.3. Matriz de fallos y oráculos

| Caso | Inyección controlada | Resultado esperado según SDD/BDD |
| --- | --- | --- |
| F1 | Cierre durante escritura de un bloque | Último prefijo durable válido, truncado de bytes posteriores. |
| F2 | Cierre después de flush y antes de commit | No avanzar checkpoint sin registro coherente. |
| F3 | Cierre después de commit y antes del ACK | Reconciliar offset receptor; no reenviar el bloque durable válido. |
| F4 | Pérdida de confirmación final de archivo | No avanzar al siguiente ni declarar éxito sin evidencia; reconciliar sin duplicar o mantener no confirmada. |
| F5 | Modificación de un prefijo confirmado | Invalidar recuperación, limpiar parcial inválido, conservar confirmados. |
| F6 | Expiración, cancelación desconectada o revocación | Rechazo de continuación, sin reutilizar permisos; limpieza según reglas. |
| F7 | Cierre tras publicación y antes de confirmación durable | Reconciliar journal si la evidencia lo permite; evitar sobrescritura, duplicación y éxito falso. |

Distinguir cierre voluntario, terminación abrupta de proceso y pérdida de energía. Se proponen los dos primeros (y fallos deterministas en adaptadores); una prueba con kill no acredita resistencia ante corte eléctrico. No provocar daños físicos ni modificar archivos ajenos. Los ensayos se harán en un directorio dedicado con datos propios del banco. Registrar qué garantía se verificó y en qué plataforma. La seguridad y autorización del MVP solo pueden acreditarse con el adaptador TLS definitivo.

## 7. INV-04 — Seguridad de la transferencia P2P y autenticación bilateral

### 7.1. Problema y relación con el motor de transferencia

Una LAN no equivale a una red confiable. El contenido y los metadatos sensibles deben viajar mediante TLS con identidad verificada; el emparejamiento no concede autorización de recepción. SHA-256 verifica coincidencia con el digest autenticado, no identidad del interlocutor. Por ello, INV-01–03 evalúan eficiencia y recuperación dentro de un protocolo cuyo modelo de confianza se estudia en INV-04. Referencias normativas: RF-06, RF-07, RF-09–RF-12, RF-23, RF-26–RF-27, RN-01–RN-03, RN-14–RN-18, RNF-07–RNF-08. El diseño definitivo ratifica mTLS obligatorio, P-256/X.509, pin DER completo, Keystore/AES-GCM y DPAPI; ALPN P/T y gate T en la misma conexión. Su viabilidad técnica permanece abierta.

El anexo A preserva la investigación histórica. Seguridad v1.0 y API v1.1 fijan las garantías y contratos; las alternativas del anexo no constituyen autorizaciones de implementación.

### 7.2. Comparación de alternativas (documental)

| Estrategia del anexo A | Papel | Puntuación cualitativa original /100 | Estado |
| --- | --- | ---: | --- |
| A — TLS unilateral con servidor validado | Banco aislado de pruebas del motor, datos sintéticos | No elegible | Solo ensayo expresamente autorizado; no acredita MVP |
| B — TLS de servidor + firmas HTTP de cliente (RFC 9421) | Alternativa histórica | 66 | No ratificada; cambiar mTLS exige nueva decisión humana |
| C — mTLS, certificado por instalación y OOB bilateral | Diseño definitivo, con ALPN y gate T | 77 | Ratificado documentalmente; ADR-06 abierto técnicamente |
| D — TLS + PAKE | Explorar emparejamiento por código mediante protocolo revisado y vínculo a identidad permanente | 56 | Complementaria; biblioteca/perfil pendientes |
| E — Noise sin TLS | Transporte alternativo | No elegible | Incompatible con requisito TLS vigente sin revisión de SDD |

Puntuaciones históricas reproducidas del anexo A.22, no mediciones. La selección posterior ratificó C; una limitación de Dart activa evaluación de backend mantenido/nativo sin alterar las garantías. No sustituir mTLS por B sin autorización.

### 7.3. Comprobaciones de viabilidad y secuencia propuesta

| Puerta | Ensayo futuro | Oráculo y evidencia | Trazabilidad |
| --- | --- | --- | --- |
| S1 | SPK-SEC-01/02: TLS 1.3/mTLS, bootstrap sin DER previo, ALPN y gate 204 por socket | Ambos roles; rechazo de pin/certificado/ALPN inválidos, socket reemplazado, tickets/0-RTT y datos antes del gate. | RF-06, RNF-07, AC-03/20 |
| S2 | SPK-SEC-03: pairing, QR y commits separados | OOB bilateral, QR 120 s y vínculo, pérdida de respuesta, consulta residual P, cruce y asimetría sin falso T. | RF-01/05–07/23, AC-02/03/15/20 |
| S3 | SPK-SEC-04/06: claves, expiración y revocación | Protección real Keystore/DPAPI, no migración, generación y gate invalidado; conservar confirmados. | RF-07, RNF-07/13, AC-03/20 |
| S4 | Autorización de lote y continuación; replay, manifiesto alterado y offsets | No transmitir datos sin consentimiento nuevo; sesión ligada al par y manifiesto; corrupción invalida recuperación; no duplicar confirmaciones. | RF-09–RF-15/26–27, AC-05/07/17–22 |
| S5 | Persistencia, almacenamiento seguro y aislamiento del banco provisional | Motor SQLite efectivo corregido, WAL/FULL comprobados; archivos privados, no sobrescritura, journal y limpieza; excluir adaptador y credenciales de ensayo de release. | RF-14–16/27, RNF-03/08/10/14, AC-06/19/20; A.26 P6 |
| S6 | SPK-SEC-05/07: recursos y release/interoperabilidad | Control independiente bajo 8/4 y 5 s; QR acotado, pruebas físicas, sin banco ni bypass en artefactos. | RF-12/14, RNF-03/07/13 |

Orden: viabilidad crítica antes de integrar, módulos independientes después de G1, G2 para integración dependiente y validación de release en INC-14/15. Si Dart falla, evaluar backend mantenido/nativo; no implementar alternativas históricas por defecto. El banco TLS unilateral aislado requiere autorización separada y nunca se distribuye.

### 7.4. Hallazgos documentales y resultados pendientes

Reverificación selectiva durante la unión (07/12/2026): RFC Editor confirma que [RFC 9846](https://www.rfc-editor.org/info/rfc9846/) sustituye RFC 8446 y que [RFC 9852](https://www.rfc-editor.org/info/rfc9852/) actualiza la recomendación para protocolos nuevos que usan TLS. TLS 1.3 es decisión de diseño ratificada; la compatibilidad real sigue pendiente. La documentación de [`HttpServer.bindSecure`](https://api.dart.dev/dart-io/HttpServer/bindSecure.html) expone solicitud de certificado de cliente, y [`SecureServerSocket.bind`](https://api.dart.dev/dart-io/SecureServerSocket/bind.html) expone además exigencia de certificado. [`HttpClientResponse.certificate`](https://api.dart.dev/dart-io/HttpClientResponse/certificate.html) se obtiene de la respuesta, por lo que no basta para una validación previa al envío; [`badCertificateCallback`](https://api.dart.dev/dart-io/HttpClient/badCertificateCallback.html) no es un callback universal de pinning. Son contratos documentales de Dart 3.14.2, no prueba del SDK local ni de la composición con HTTP.

[SQLite WAL, §11](https://sqlite.org/wal.html#the_wal_reset_bug) confirma un defecto poco frecuente de concurrencia entre conexiones corregido en 3.51.3 y posteriores, con backports 3.44.6 y 3.50.7. Comprobar `sqlite_version()` del motor realmente cargado, no solo el wrapper Drift. La existencia de este defecto no prueba que LocalDrop esté afectado. No se reauditaron todos los avisos ni las versiones de paquetes del anexo.

| Resultado / evidencia | Estado |
| --- | --- |
| Comparación documental y matriz de decisión | Disponible; puntuaciones cualitativas |
| TLS bilateral, cambio de IP, bootstrap y protección de claves | Pendiente de prototipos autorizados y revisión |
| Negativas de identidad, QR, autorización y recuperación | Pendientes de ejecución |
| Latencia de handshake, CPU y memoria del adaptador definitivo | Opcional como comparación experimental; no medido |
| Aplicación en código y commits/PRs | Pendiente |

Si se mide sobrecarga de TLS, usar los mismos fixtures, bloque de 2 MiB, equipos, build, almacenamiento y condiciones de red; separar handshake de transferencia y reutilización de conexión. No comparar cifras de un banco unilateral con resultados de mTLS como si ofrecieran garantías idénticas. No introducir datos reales ni ejecutar ataques sobre redes ajenas. El registro de riesgos y pruebas de A.18–A.21 es insumo para `docs/seguridad.md` y no una certificación de seguridad.

## 8. Metodología común y reproducibilidad

### 8.1. Entorno

Registrar modelo y arquitectura de ambos equipos, RAM, almacenamiento y espacio libre, SO/build/API Android, versión Flutter/Dart, versión de SQLite y dependencias, commit de código, modo de compilación, tipo de red (Wi-Fi/Ethernet, banda si se conoce), topología, distancia aproximada si afecta, energía, condiciones de caché y temperatura cuando estén disponibles. Identificar equipos por etiquetas A/W, no por datos personales. La configuración debe ser local, sin coste y con archivos sintéticos; se prefiere un Android físico y un Windows 11 x64. Emulador y loopback son pruebas auxiliares, no sustituyen por sí solos evidencia real de compatibilidad. Documentar diferencias si no se dispone de Android API 29 real o de otra versión objetivo.

### 8.2. Protocolo de ejecución

1. Aprobar plan, banco y permisos; consultar arquitectura, API y seguridad vigentes. No ejecutar ahora. Preparar versiones fijadas y herramientas verificadas.
2. Verificar capacidad de ambos equipos y crear fixtures deterministas (tamaños exactos, SHA-256 independiente), validar almacenamiento y limpiar únicamente resultados sintéticos propios de ensayos anteriores.
3. Establecer mismo estado de red, potencia, versión y build; configurar TLS y permisos según fase. Para comparar rendimiento no introducir un cambio de TLS entre variantes. El banco provisional autorizado en ADR-06 solo puede usar HTTPS con validación de certificado de prueba, entorno aislado y datos sintéticos. Ninguna prueba provisional acredita autenticación bilateral ni se distribuye con el MVP.
4. Ejecutar calentamiento excluido; definir línea base de memoria (mediana de muestras de 5 s inmediatamente antes del inicio, tras estabilizar el proceso). Registrar los reinicios; usar el mismo protocolo de inicio en ambas variantes. No afirmar caché fría si no se controla.
5. Balancear orden A/B (AB, BA alternados o aleatorización con semilla registrada), ejecutar una operación por vez; esperar a que el sistema vuelva a condiciones comparables. No vaciar cachés del sistema ni desactivar protecciones para forzar resultados.
6. Registrar inicio/fin de cada fase, muestras de memoria, contadores y estados. Conservar fallos, interrupciones y repeticiones; no seleccionar solo los ensayos favorables.
7. Verificar tamaño, SHA-256 y número de archivos lógicos publicados con una comprobación independiente. Un ensayo con resultado de integridad falso, datos incompletos o publicación duplicada se marca fallido; no se usa como throughput exitoso. Reportar tasa de fallos y motivos. Una reejecución conserva referencia al ensayo anterior.
8. Analizar datos originales, agregar por configuración y dirección, documentar gráficos y límites; enlazar commits/PRs reales y pruebas. Si cambia el contrato, no mezclar ejecuciones incompatibles en la misma comparación.

### 8.3. Métricas y fórmulas

```text
MiB = bytes / 1 048 576
T_activo_s = duración técnica transcurrida en segundos (excluir espera humana según definición)
throughput_util_MiB_s = bytes originales verificados y confirmados / 1 048 576 / T_activo_s
RSS_base = mediana de muestras previas
RSS_pico = máximo de muestras durante el intervalo del ensayo
Delta_RSS = RSS_pico - RSS_base
Reduccion_pico_pct = 100 * (pico_A - pico_B) / pico_A, si pico_A > 0
Bytes_duplicados = bytes de contenido enviados nuevamente para rangos ya transmitidos
Ahorro_reinicio_pct = 100 * (bytes_post_fallo_A - bytes_post_fallo_B) / bytes_post_fallo_A
```

Definir throughput de transmisión (desde primer byte de contenido hasta confirmación del último bloque) y throughput extremo a extremo técnico (incluye preparación y verificación final); no intercambiarlos. Medir ambos usando el reloj del emisor. En recuperaciones, usar bytes de contenido pendientes como numerador cuando se informa throughput de continuación, no el tamaño total si parte ya estaba presente. Si el tiempo es cero o no está medido, indicar `NA`, nunca infinito ni cero ficticio. Para archivos vacíos, throughput de contenido no aporta información. Reportar memoria absoluta y delta; un delta negativo por ruido/GC se conserva como observación y se interpreta con cuidado. Para porcentajes de ahorro en delta, solo calcular con denominador positivo y declarar explícitamente el indicador.

### 8.4. Análisis estadístico

Agrupar por experimento, dirección, variante, tamaño, B, versión y condiciones equivalentes. Reportar n previsto, n ejecutado, n exitoso, fallos y exclusiones justificadas; mediana, mínimo, máximo y rango intercuartílico (método de cuartiles documentado) cuando corresponda. Para INV-01 y INV-03 comparar diferencias por pareja A/B, además de medianas por variante. Graficar memoria frente a tamaño, throughput frente a B y bytes/tiempo frente a estrategia de recuperación; utilizar ejes con unidades y no mezclar RSS de diferentes plataformas como si fueran una única población.

Con cinco repeticiones y un número limitado de dispositivos, la evidencia será principalmente descriptiva. No afirmar significancia estadística, causalidad universal o garantía de velocidad. Predefinir motivos de exclusión: cambio de red/build, fallo de medición, datos distintos o fallo de integridad. Mostrar fallos por separado; no borrar registros ni excluir un resultado únicamente por ser lento. Si aparecen diferencias pequeñas respecto de variabilidad, reportar que no son concluyentes.

## 9. Registro de datos y evidencias

Estructura propuesta para la fase autorizada de experimentación (no se crean ahora carpetas ni scripts):

```text
evidencias/investigacion/
  README.md                 # condiciones, comandos y reproducción
  entorno.json              # versiones y configuración anonimizada
  fixtures.csv              # semilla, tamaño y SHA-256 de entradas
  ejecuciones.csv           # una fila por ensayo, incluidos fallos
  memoria.csv               # muestras por proceso y fase
  eventos.csv               # fases, bloques, commits y fallos inyectados
  resumen.csv               # agregados reproducibles
  graficos/                 # gráficos derivados de los CSV
  verificacion/             # pruebas, logs sanitizados y comparaciones hash
  seguridad/                # INV-04: matriz de puertas, resultados TLS, versiones, negativos; sin secretos
```

Campos mínimos de `ejecuciones.csv`:

```csv
run_id,pair_id,experiment,variant,direction,file_bytes,block_bytes,repeat,warmup,commit,build_mode,tls_mode,environment_id,status,error_code,prep_ms,consent_wait_ms,transfer_ms,verify_publish_ms,total_technical_ms,total_wall_ms,receiver_validation_ms,source_validation_ms,durable_offset_bytes,content_sent_bytes,content_sent_after_fault_bytes,repeated_content_bytes,confirmed_bytes,block_acks,checkpoint_commits,sender_rss_base_bytes,sender_rss_peak_bytes,receiver_rss_base_bytes,receiver_rss_peak_bytes,expected_sha256,received_sha256,integrity_ok,published_file_count,notes
```

Campos mínimos de `memoria.csv`:

```csv
run_id,device_role,process_id,elapsed_ms,phase,metric,value_bytes,source
```

Campos mínimos de `eventos.csv`:

```csv
run_id,device_role,elapsed_ms,event_type,block_index,offset_bytes,duration_us,result
```

`NA` para ausencia de datos y `0` solo para una medición/contador realmente cero. Identificadores y hashes de fixtures son sintéticos; no conservar claves, tokens, certificados privados, contenido real, IP personal, rutas absolutas privadas o información identificable. Redactar logs antes de compartir. Conservar archivos CSV originales y script de agregación (cuando se autorice su implementación); distinguir datos observados de cálculos teóricos. No crear filas ficticias en el CSV de resultados.

## 10. Aplicación al proyecto y trazabilidad

La siguiente tabla indica dónde se aplicará lo investigado. Son compromisos de diseño y evidencias previstas, no código ni pruebas existentes.

| Investigación | Aplicación prevista | Decisiones/requisitos | Verificación prevista |
| --- | --- | --- | --- |
| INV-01 | Motor por streams, hashing incremental y buffers acotados; adaptadores de fuentes y backpressure. | ADR-05, ADR-08, RF-12, RF-13, RF-15, RNF-04, RNF-09, AC-11 | Código revisado, observación de lecturas/escrituras sucesivas, pruebas de integridad y perfiles por tamaños; BDD `@evidencia_complementaria`. |
| INV-02 | Bloque fijo de 2 MiB en MVP, cálculo de límites, ACK y coste de checkpoints. | ADR-05, ADR-08, ADR-09, RF-27, RNF-14 | Ensayos aislados, pruebas de último bloque, límites y offsets. |
| INV-03 | Persistencia de prefijo, reconciliación, reanudación manual, expiración y journal. | ADR-07, ADR-09, ADR-10, RF-14–RF-17, RF-24–RF-27, RN-15–RN-18, AC-06, AC-12, AC-17–AC-22 | Pruebas de fallos, comprobaciones tras reinicio, contadores de bytes y hashes finales. |
| INV-04 | Identidad, canal autenticado, autorización, límites, claves y adaptadores seguros. | ADR-06, ADR-09–11, RF-06/07/23/26/27, RN-01–03, RNF-07/08/13, AC-03/15/20 | Puertas S1–S6, pruebas negativas del anexo A.21, modelo de amenazas y evidencia por plataforma. |

| Aplicación real | Commit/PR | Estado |
| --- | --- | --- |
| Banco de referencia y generador sintético | Pendiente | No implementado. |
| Motor incremental y pruebas | Pendiente | No implementado. |
| Instrumentación de memoria y tiempos | Pendiente | No implementado. |
| Checkpoints, recuperación y journal | Pendiente | No implementado. |
| Agregación de datos y gráficos | Pendiente | No ejecutado. |
| INV-04: prototipos y adaptador autenticado, pruebas negativas y revisión de dependencias | Pendiente | No implementado ni ejecutado. |

Tras implementar, sustituir cada pendiente por enlace permanente a commit o PR real del repositorio y explicación de qué cambió. No enlazar commits ajenos al experimento como si fueran evidencia de implementación.

## 11. Resultados, discusión y límites (pendientes)

### 11.1. INV-01

| Dirección | Tamaño MiB | Variante | n exitosos | RSS pico emisor mediana MiB | RSS pico receptor mediana MiB | Tiempo técnico mediana s | Throughput útil MiB/s |
| --- | ---: | --- | --- | --- | --- | --- | --- |
| Android → Windows | 10 | A/B por separado | Pendiente | — | — | — | — |
| Android → Windows | 100 | A/B por separado | Pendiente | — | — | — | — |
| Android → Windows | 500 | B | Pendiente | — | — | — | — |
| Windows → Android | 10 | A/B por separado | Pendiente | — | — | — | — |
| Windows → Android | 100 | A/B por separado | Pendiente | — | — | — | — |
| Windows → Android | 500 | B | Pendiente | — | — | — | — |

Al analizar, separar filas A y B y agregar delta RSS, dispersión, pares completos y fallos. Examinar si la memoria crece menos con el tamaño en B que en A; un pico bajo aislado no demuestra que todos los buffers sean acotados. La revisión de código y la observación de los fragmentos son complementarias.

### 11.2. INV-02

| Bloque KiB | n | Tiempo mediana s | Throughput MiB/s | RSS pico por extremo | ACK/commit medido |
| ---: | --- | --- | --- | --- | --- |
| 512 | Pendiente | — | — | — | — |
| 1024 | Pendiente | — | — | — | — |
| 2048 | Pendiente | — | — | — | — |
| 4096 | Pendiente | — | — | — | — |

### 11.3. INV-03

| Variante | Prefijo durable | n | Bytes posfallo medidos | Tiempo técnico de recuperación | Hash final/duplicados |
| --- | --- | --- | --- | --- | --- |
| Reiniciar | 350 MiB al interrumpir | Pendiente | — | — | — |
| Continuar | 350 MiB al interrumpir | Pendiente | — | — | — |

### 11.4. INV-04

Los resultados documentales y la matriz cualitativa se presentan en §7 y anexo A. Los resultados de las puertas S1–S6 están pendientes. Registrar por puerta versión/commit, plataforma, caso positivo y negativo, evidencia sanitizada, resultado (pasa/falla/no ejecutado), limitaciones y decisión humana; sin inventar medidas ni declarar cierre de ADR-06.

**Limitaciones previstas:** hardware y LAN concretos, caché de disco, GC y resolución de muestreo, restricciones de SAF, overhead TLS/SQLite, variación térmica y memoria disponible. El banco completo es una referencia deliberada y no un producto alternativo; no atribuir resultados a una comparación universal de todos los protocolos. Una prueba de cierre de proceso no prueba tolerancia a cualquier pérdida de energía. Una prueba TLS provisional no acredita el emparejamiento final. El estado actual no permite concluir que la estrategia sea más rápida o segura en la práctica, ni afirmar que el bloque de 2 MiB sea óptimo. Se podrá concluir únicamente a partir de datos medidos y oráculos de corrección.

## 12. Verificación, uso de IA y criterio de cierre

| Evidencia | Criterio |
| --- | --- |
| Integridad | Tamaño y SHA-256 coinciden con fixture independiente, publicación y confirmaciones correctas; reportar fallos. |
| Memoria | Inspeccionar código de producción para descartar retención completa; verificar buffers y lecturas sucesivas; registrar métricas por tamaño y plataforma. |
| Recuperación | Offset y primer byte enviado coinciden con checkpoint válido, no duplicar confirmados, nuevo consentimiento, conservar estados terminales. |
| Reproducibilidad | Entorno, comandos, semillas, commit, CSV originales y agregación disponibles; otro integrante puede repetir un ensayo. |
| Revisión humana | Revisar metodología, cálculo, código, pruebas y conclusiones; explicar decisiones en defensa. |
| Seguridad | Datos sintéticos, permisos limitados, sin secretos, mecanismos provisionales aislados y excluidos de release. |

Registrar en `docs/bitacora_ia.md` los prompts relevantes, aportes humanos, errores reales del agente, cómo fueron detectados, correcciones, archivos/commits y revalidación. No fabricar tres errores ni atribuirlos a este experimento sin evidencia. Se propone que Codex revise el banco, las fórmulas y los datos crudos de forma independiente cuando existan. Un fallo observado puede ser del diseño, instrumentación, entorno o código; identificar su origen antes de atribuirlo a IA.

| Registro de errores de IA de esta investigación | Evidencia/corrección |
| --- | --- |
| Pendiente de ejecución y revisión | No se han registrado errores experimentales verificados en esta fase. |

Cierre académico conforme a `Proyecto_Final.pdf` §6: documentar el tema y su relevancia, fuentes, aplicación con enlaces a commits/PRs, resultados y límites, verificación y errores reales corregidos. La planificación por sí sola no satisface la investigación completa. Priorizar INV-01 y la validación obligatoria por streams de 500 MiB; si INV-02 o INV-03 no se completan, explicitar qué quedó pendiente. INV-04 aporta evidencia documental y comprobaciones técnicas para la seguridad obligatoria; no requiere implementar alternativas descartadas, pero sí demostrar los controles del MVP. Los criterios de aceptación SDD no se eliminan por ello.

## 13. Referencias técnicas externas

Consultadas el 07/12/2026. Las referencias demuestran capacidades documentadas, no compatibilidad ejecutada con el SDK local ni resultados de LocalDrop. Las versiones concretas de herramientas y dependencias se anotarán al ejecutar. Los enlaces apuntan a documentación oficial o a la página del paquete de su proveedor.

- [R01] Dart API. [`File.readAsBytes`](https://api.dart.dev/dart-io/File/readAsBytes.html). Lectura completa.
- [R02] Dart API. [`File.openRead`](https://api.dart.dev/dart-io/File/openRead.html). Lectura por stream y offsets.
- [R03] Dart. [Asynchronous programming: Streams](https://dart.dev/libraries/async/using-streams) y [Creating streams](https://dart.dev/libraries/async/creating-streams). Suscripciones y comportamiento de productores.
- [R04] Dart API. [`StreamSubscription.pause`](https://api.dart.dev/dart-async/StreamSubscription/pause.html) y [`IOSink`](https://api.dart.dev/dart-io/IOSink-class.html). Pausa, buffers y consumo.
- [R05] Android Developers. [Access documents and other files from shared storage](https://developer.android.com/training/data-storage/shared/documents-files). Acceso autorizado y SAF.
- [R06] Dart team, pub.dev. [`crypto`](https://pub.dev/packages/crypto). SHA-256 y conversión incremental; dependencia candidata, versión/licencia/compatibilidad pendientes de verificación de integración.
- [R07] SQLite. [Write-Ahead Logging](https://sqlite.org/wal.html). WAL y checkpoint interno.
- [R08] SQLite. [PRAGMA statements: synchronous y journal_mode](https://sqlite.org/pragma.html). Configuraciones de durabilidad.
- [R09] Dart API. [`RandomAccessFile.flush`](https://api.dart.dev/dart-io/RandomAccessFile/flush.html). Vaciado de archivo.
- [R10] Dart API. [`Stopwatch`](https://api.dart.dev/dart-core/Stopwatch-class.html). Medición de tiempo transcurrido.
- [R11] Dart API. [`ProcessInfo.currentRss`](https://api.dart.dev/dart-io/ProcessInfo/currentRss.html). RSS actual y dependencia de plataforma.
- [R12] Dart API. [`ProcessInfo.maxRss`](https://api.dart.dev/dart-io/ProcessInfo/maxRss.html). Pico acumulado por proceso.
- [R13] Flutter. [DevTools Memory view](https://docs.flutter.dev/tools/devtools/memory). Heap, memoria externa, RSS, GC y frecuencia de muestreo.
- [R14] Flutter. [Build modes](https://docs.flutter.dev/testing/build-modes) y [Performance profiling](https://docs.flutter.dev/perf/ui-performance). Condiciones de perfilado.
- [R15] Android Developers. [dumpsys](https://developer.android.com/tools/dumpsys) y [Quick assessment tools](https://developer.android.com/topic/performance/memory/guide/tools-overview). PSS/RSS y diagnóstico.
- [R16] Microsoft Learn. [Process Working Set](https://learn.microsoft.com/en-us/windows/win32/procthread/process-working-set) y [Process.WorkingSet64](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.workingset64). Memoria residente de proceso.
- [R17] Microsoft Learn. [Process.PrivateMemorySize64](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.privatememorysize64). Memoria privada y diferenciación de working set.

## 14. Estado y próximos pasos

- [x] Preguntas, hipótesis y fuentes documentales iniciales.
- [x] Propuesta de experimentos, métricas, controles y registro de evidencias.
- [ ] Revisión humana de alcance experimental y disponibilidad de equipos; cotejar evidencias de cierre y contratos vigentes en repo.
- [ ] Ejecutar SPK-SEC-01–07 en fases autorizadas; no confundir cierre documental con cierre técnico ADR-06.
- [ ] Ratificar integración de INV-01–04 con INC-13 y tareas de viabilidad/transferencia del backlog sincronizado.
- [ ] Implementación autorizada y verificación independiente de herramientas, código y seguridad del entorno.
- [ ] Ejecución, datos crudos, análisis y gráficos.
- [ ] Enlaces a commits/PRs, hallazgos reales de IA, conclusiones y límites finales.

La metodología, cinco repeticiones, tamaños complementarios y rutas de evidencia son propuestas para revisión humana. No se han ejecutado Flutter, prototipos, pruebas funcionales ni benchmarks, ni instalado dependencias ni modificado el repositorio. La evidencia numérica actual consiste en cálculos teóricos reproducibles y puntuaciones cualitativas de decisión, no mediciones de LocalDrop. El informe de seguridad conserva su bibliografía y registro documental en el anexo A.

---

## Anexo A — Investigación documental de seguridad (detalle de INV-04)

**Anexo histórico conservado:** la investigación y puntuaciones originales reflejan el estado anterior a las ratificaciones. Para implementar, prevalecen los contratos actuales citados en §§1 y 7; las alternativas antiguas, versiones y resultados pendientes no se convierten en decisiones vigentes.

**Procedencia:** `investigacion_seguridad1.md`, aportado por el usuario, fechado 07/12/2026. Se conserva su estructura de 29 apartados, sus figuras, tablas, referencias APA 7 y registro de fuentes; las referencias locales a tablas y figuras se entienden dentro de este anexo. Las referencias a apartados del informe original equivalen a A.n; las referencias a SDD, RFC y guía académica conservan sus propios números. Se han conciliado afirmaciones concretas con la SDD y el BDD ahora disponibles, sin aprobar las soluciones criptográficas candidatas. Las consultas y limitaciones del informe original permanecen identificadas como tales; la reverificación selectiva de esta integración se registra en §7.4. La nomenclatura A/B/C/D/E de seguridad no coincide con la A/B de los ensayos de memoria.

### Nota de conciliación de fuentes

| Tema | Corrección o aclaración aplicada en la integración | Norma |
| --- | --- | --- |
| Recuperación | La propuesta histórica no prevalece sobre la SDD: recuperación manual es obligatoria. | RF-25–27, AC-17–22 |
| Revocación | No se revoca durante operación activa con el par; al permitirse se invalidan pendientes y suspendidos. | RF-07; BDD de revocación activa |
| Bloques | Hash por bloque obligatorio; bloque de 2 MiB ratificado como diseño. | RF-12/15/27, RNF-14 |
| Checkpoint inconsistente | No recuperar con un prefijo confirmado corrupto o inexistente ni retroceder para reparar bloques. | RF-15/26/27, RN-15 |
| QR y descubrimiento | Mantener campos obligatorios, vigencia de generador, no auto-confianza y visibilidad. | RF-02/03/23, RN-11/14 |
| TLS | TLS unilateral de ensayo no satisface MVP; mTLS y TLS+firmas siguen siendo candidatos. | RF-06/07, RNF-07, ADR-06 parcial |
| Versiones | Las fichas y versiones del informe original son observaciones documentales, no dependencias instaladas ni lockfile verificado. | AGENTS.md §11 |

No se han modificado SDD, BDD, AGENTS.md ni el informe original. La integración no constituye una nueva auditoría de arquitectura o dependencias.

### A.1. Resumen ejecutivo

LocalDrop debe tratar la LAN como una red potencialmente hostil. HTTPS protege el tránsito, pero la autenticidad depende de verificar la identidad del interlocutor; SHA-256 verifica coincidencia de contenido, no autoría. El consentimiento humano por lote y continuación es una autorización independiente de ambas propiedades.

La primera candidata para ADR-06 es **C: TLS 1.3 mutuo, certificado propio por instalación, emparejamiento bilateral fuera de banda y registro local de confianza**. Su principal ventaja es delegar al protocolo TLS la prueba de posesión de ambas claves. No hace falta una CA pública ni un servidor central. No se recomienda aprobarla aún: falta demostrar la validación de certificados autofirmados, identidad independiente de IP, arranque de emparejamiento y protección de claves en Android y Windows con el SDK real. La segunda candidata es **B: TLS de servidor con identidad de cliente mediante firmas HTTP estandarizadas**, condicionada a validación previa del servidor, prueba fresca y asociación inequívoca al receptor, operación y canal/sesión; su complejidad adicional no es trivial. D (PAKE) es una línea de investigación para emparejamiento por código, no una dependencia aprobada. A (TLS unilateral de pruebas) no cumple el MVP. Noise sin TLS exigiría modificar la especificación.

Hallazgos de especial relevancia: el RFC 9846 de julio de 2026 sustituye al RFC 8446; RFC 9852 actualiza BCP 195 y exige que protocolos nuevos especifiquen TLS 1.3 por defecto; `HttpServer.bindSecure` solicita pero no permite exigir certificado en su firma pública, mientras `SecureServerSocket.bind` sí lo permite; validar `HttpClientResponse.certificate` después de una petición sensible sería tardío. SQLite publica una corrección de un defecto WAL en 3.51.3 (o ramas corregidas), por lo que se debe comprobar la versión nativa realmente empaquetada. Ningún benchmark, ejecución o compatibilidad efectiva se afirma en este informe (Rescorla, 2018, 2026; Salz & Aviram, 2026; Dart, s. f.; SQLite, s. f.-b).

### A.2. Introducción

La ausencia de Internet no implica ausencia de adversarios. Un compañero de red, un equipo comprometido o un punto de acceso no confiable pueden observar o interferir con el tráfico. El problema es establecer identidad y autorización sin infraestructura externa, conservando recuperación, privacidad y disponibilidad.

El documento del profesor exige seguridad agentic, manejo de secretos, validación de entradas, mínimo privilegio y revisión de dependencias, así como modelo de amenazas; la investigación debe después aplicarse y verificarse con evidencia, no quedarse en bibliografía. En las páginas 3, 4 y 6 se establecen el núcleo, los entregables y el peso de seguridad e investigación (10 puntos cada uno). La página 5 exige tres casos reales de errores del agente. Este informe es insumo previo y **no sustituye** `docs/seguridad.md` ni `docs/investigacion.md` con evidencia experimental (Vega Sánchez, 2026).

### A.3. Planteamiento del problema

¿Cómo autenticar instalaciones P2P con direcciones cambiantes, establecer confianza en el primer contacto y autorizar operaciones reanudables, sin Internet y sin ampliar innecesariamente la superficie criptográfica? Se requiere proteger tanto un archivo de hasta 500 MiB como el estado persistido que autoriza recibirlo. El principal riesgo no es la elección entre AES y ChaCha20 sino la unión incorrecta de identidad, conexión, consentimiento y publicación.

### A.4. Objetivos

Comparar TLS unilateral, mTLS, autenticación de aplicación, PAKE y alternativas; verificar APIs y plataformas; definir amenazas y controles comprobables; delimitar dependencias y prototipos; formular una propuesta reversible para ADR-06 y futuras especificaciones, sin aprobar cambios.

### A.5. Contexto y disponibilidad documental

**Tabla 1. Documentos disponibles y limitaciones.**

| Documento | Estado | Uso |
|---|---|---|
| `Proyecto_Final.pdf` | Disponible; 7 páginas consultadas | Reglas académicas y entregables |
| `docs/propuesta.md` | Copia `propuesta.md` recuperada de archivos del usuario, leída íntegramente; versión de rama no verificable | LAN, Flutter/MVVM, Android/Windows, TLS con identidad, SHA-256, SQLite |
| `spec/spec.md` v1.0 | No localizado en investigación original; copia aprobada disponible en la integración | Contraste de RF/RN/RNF/AC; prevalece sobre propuestas de este anexo |
| `spec/escenarios.feature` | No localizado en investigación original; copia corregida disponible en la integración | Contraste de escenarios relevantes; no ejecución de pruebas |
| `docs/arquitectura.md` v0.3 | No localizado | ADR-06 y decisiones solo según el encargo actual |
| `docs/bitacora_ia.md` | No localizado | Se propone entrada separada al final |
| `evidencias/bdd/` | No localizado | No se atribuyen resultados |
| `investigacion_seguridad1.md` | Informe original aportado por el usuario y leído íntegramente para la integración | Se conserva su investigación como INV-04 y anexo A; no se modifica el original |
| Repositorio y rama `planificacion_de_proyecto` | No montados en el entorno; `git status` no disponible para el repositorio | Entrega descargable en ruta equivalente; sin cambios a Git |

*Nota de integración.* La discrepancia histórica con la propuesta inicial queda resuelta para este informe: la SDD v1.0 aprobada exige recuperación manual y checkpoints (RF-25–RF-27). La arquitectura completa, bitácora y repositorio siguen sin inspección directa en esta sesión; consultar sus versiones vigentes antes de aplicar cambios. Las decisiones criptográficas de este anexo siguen siendo candidatas.

Restricciones declaradas en el encargo: Flutter/Dart, Android 10+, Windows 11 x64, P2P con HTTPS embebido, broadcast UDP periódico, IPv4/puerto y QR; MVVM + dominio + puertos/adaptadores; ChangeNotifier y Streams; REST/JSON y bloques binarios de 2 MiB; SHA-256; Drift/SQLite WAL y FULL; persistencia antes de checkpoint; journal de publicación; coordinador único, máquina de estados y FIFO. Límites: 500 MiB/archivo, 10 archivos y 1 GiB/lote, una operación activa, 10 lotes salientes, 10 contextos suspendidos, 1 GiB de parciales, QR de 120 s, recuperación manual de hasta 24 h desde suspensión efectiva, nuevo consentimiento, conservar confirmados. Agentes, MCP y Skills fuera del runtime. Se conservan todos como restricciones de análisis.

### A.6. Metodología

Revisión documental dirigida por preguntas de seguridad y viabilidad; no es una revisión sistemática exhaustiva de bases bibliográficas. Se abrieron fuentes originales mediante navegador de investigación: RFC Editor (estado, secciones y sucesores), documentación de Dart y APIs de plataforma, documentación SQLite, registros Pub, repositorios de proyectos y literatura USENIX. Fecha de consulta: 7-12-2026. Se priorizan estándares normativos, después literatura revisada por pares y documentación específica de API. Para páginas mutables se consigna fecha de recuperación. Las versiones de paquetes son observaciones del registro, no lockfile ni recomendación automática de actualizar. No se verificaron todos los errata, versiones históricas, licencias y avisos transitivos. No se citan libros no inspeccionados ni se atribuyen conclusiones a artículos no leídos.

Etiquetas: **D** = documentación directa, **I** = inferencia/juicio de diseño, **P** = pendiente de prueba, **NV** = no verificado. La recomendación se somete primero a requisitos eliminatorios, después a puntuación cualitativa y sensibilidad. No se emplean probabilidades estadísticas inventadas. El apartado A.29 registra acceso y restricciones. Las propuestas no contienen datos reales, código de explotación ni modificaciones al proyecto.

### A.7. Marco teórico

**Tabla 2. Principios y aplicación.**

| Principio | Significado y aplicación en LocalDrop |
|---|---|
| Confidencialidad | Solo interlocutores autorizados leen manifiesto y archivos; TLS; mínimos datos públicos |
| Integridad | Detectar cambios no autorizados y corrupción; AEAD de TLS + hashes de contenido + validación de estado |
| Disponibilidad | Capacidad de prestar servicio; cuotas, timeouts, contrapresión y cancelación |
| Autenticidad | Correspondencia con identidad esperada; clave/certificado verificado |
| Autenticación | Proceso de demostrar dicha identidad; prueba de posesión y validación de confianza |
| Autorización | Permiso específico para una acción; emparejado no significa autorizado para enviar |
| Privacidad | Reducir nombres, IP histórica, logs, metadatos y datos persistidos |
| Mínimo privilegio | Acceso solo al archivo elegido, interfaz LAN y herramientas requeridas |
| Defensa en profundidad | Controles independientes en transporte, dominio, archivos y proceso agentic |
| Seguridad por diseño | Rechazo por defecto, invariantes y pruebas negativas antes de implementar |
| Límite de confianza | Punto donde cambia autoridad: LAN, parser, identidad, UI, BD, sistema de archivos, agentes |

*Nota.* Síntesis conceptual propia; aplicar no implica garantía absoluta.

**Tabla 3. Primitivas criptográficas y papel propuesto.**

| Mecanismo | Qué hace / qué no hace | Aplicación |
|---|---|---|
| Simétrica (AES, ChaCha20) | Una clave compartida; rápida para datos, no resuelve distribución de claves | Dentro de TLS |
| Asimétrica (ECC/RSA) | Par público/privado; permite firma o acuerdo según algoritmo, no todo algoritmo cifra | Identidad, handshake |
| SHA-256 | Digest de 256 bits no secreto; resistente a colisiones según objetivo de diseño, no es cifrado ni autenticación | Archivo, certificado, manifiesto |
| HMAC-SHA-256 | MAC con secreto compartido; no distingue cuál poseedor lo creó | Solo si un protocolo elegido lo necesita |
| Ed25519 / ECDSA | Firmas asimétricas; prueba verificable bajo clave pública auténtica | TLS/certificados o firmas HTTP en B; elegir perfil interoperable |
| X25519 / ECDH | Acuerdo de secreto; sin autenticación no impide MITM | Handshake efímero de TLS |
| HKDF | Derivación y separación de claves a partir de material de entrada | Dentro de TLS, no contraseña casera |
| CSPRNG | Aleatoriedad impredecible; no usar generadores comunes | Claves, identificadores y nonces; verificar fuente del SO |
| AES-GCM / ChaCha20-Poly1305 | AEAD: confidencialidad, integridad y autenticidad relativa a la clave; exige nonces correctos | Suites de TLS; no cifrado propio adicional por defecto |
| PFS | Forward secrecy: compromiso posterior de clave de identidad no descifra necesariamente sesiones antiguas con secretos efímeros borrados | Preferir (EC)DHE y evitar modalidades sin PFS |

*Nota.* Síntesis técnica basada en el marco TLS (Rescorla, 2026) y la documentación de paquetes de A.13. La resistencia de SHA se refiere a propiedades criptográficas, no a ausencia absoluta de colisiones. NIST (2015) identifica el estándar de hash; su ficha anuncia revisión, no se consultó el PDF completo. Ejemplo: si alguien sustituye un archivo y su SHA-256 simultáneamente, el receptor podría obtener coincidencia sin autenticidad. Debe recibir el hash por un canal autenticado y ligarlo al consentimiento. No desarrollar primitivas propias.

Ciclo de vida: generar con fuente segura; conservar clave privada protegida; distribuir solo público; verificar prueba de posesión; usar con propósito definido; renovar; revocar; eliminar copias lógicas y documentar incidentes. Una clave TLS no debe reutilizarse arbitrariamente para otras firmas. Separar identidad de transporte, secretos temporales y autorización según estrategia.

### A.8. Seguridad de las redes locales

| Entorno | Riesgos o restricciones | Respuesta de diseño (I) |
|---|---|---|
| Doméstico | Visitantes, IoT, equipo comprometido | No confianza por SSID/subred |
| Universitario | Alta rotación, aislamiento de clientes, redes segmentadas | Diagnóstico y alternativa manual solo cuando hay alcance real |
| Público | Intermediarios, redes clonadas, exposición | Cifrado y verificación OOB obligatorios; evitar datos reales en pruebas |
| Empresarial | ACL, firewall, VLAN, políticas de puerto | No evadir restricciones; explicar fallo de conectividad |
| VPN / múltiples NIC | Ruta inesperada, fuga a otra red, anuncios duplicados | Elegir interfaz LAN y validar ruta; desactivar proxies y difusión en interfaces no autorizadas |
| DHCP / cambio de IP | Dirección reasignada, contacto incorrecto | IP como localizador; identidad criptográfica estable |

*Nota.* Tabla 4. Análisis propio. El estudio de Gollakota et al. (2011, introducción) explica por qué un acuerdo de claves sin autenticación falla ante adversario activo. Su protocolo inalámbrico especializado no se traslada directamente a una app TCP.

Amenazas: escucha pasiva (contenido, tamaño, horarios); MITM; anuncios UDP falsos o repetidos; enumeración; conexiones no autorizadas; DoS de handshake, disco o memoria; suplantación IP; replay de solicitudes; peer auténtico pero malicioso. La dirección IP y un nombre de dispositivo no son credenciales. TLS tampoco oculta IP/puerto, tamaño aproximado ni temporización del tráfico. El aislamiento de clientes puede impedir incluso conexión manual y no es una vulnerabilidad que deba eludirse.

### A.9. Protocolos criptográficos y mecanismos de cifrado

#### 9.1 TLS y HTTPS

TLS (Transport Layer Security) negocia parámetros, autentica pares según configuración y protege registros con claves de sesión. HTTPS es HTTP sobre TLS, no una tecnología de identidad por sí sola. TLS 1.2 admite configuraciones históricas que requieren especial cuidado. TLS 1.3 reduce opciones heredadas y favorece AEAD y acuerdos efímeros. RFC 9846 sustituye RFC 8446; BCP 195 (RFC 9325) fue actualizado por RFC 9852 y RFC 10015. Se propone mínimo TLS 1.3 en ambos extremos, con fallo cerrado y sin downgrade ni 0-RTT de operaciones sensibles (Aviram, 2026; Rescorla, 2018, 2026; Salz & Aviram, 2026; Sheffer et al., 2022).

X.509 representa una clave pública e información de identidad, con firma y vigencia. Una CA (autoridad certificadora) establece una cadena de confianza. Un certificado autofirmado puede ser válido en un esquema de confianza explícita local; su autofirma no demuestra a quién pertenece. Pinning = comparar la credencial con la referencia previamente verificada. La huella del certificado completo (SHA-256 de DER) cambia si se renueva; SPKI (SubjectPublicKeyInfo) permite conservar referencia cuando la clave no cambia, pero requiere parser confiable y política de renovación. RFC 9525 §§ 4–6 exige correspondencia de identidad de servicio convencional; si la URL usa IP, el SAN iPAddress debe coincidir. Un esquema de identidad por pin es una política específica de aplicación, no una excusa para aceptar cualquier error de certificado (Saint-Andre & Salz, 2023).

#### 9.2 TLS unilateral

Servidor prueba posesión y cliente valida referencia de confianza. No autentica cliente solo porque conoce su IP o abre conexión. Para prototipo: certificado sintético preinstalado exclusivamente en contexto de pruebas, red autorizada y fixtures, endpoints restringidos. Para producto B: autenticar cliente con protocolo adicional antes de entregar datos o aceptar transferencias. El certificado de prueba no debe aparecer en release ni como confianza global.

#### 9.3 mTLS

En TLS mutuo ambas partes usan certificados y demuestran posesión durante establecimiento. Esto no sustituye consentimiento ni comprobación de revocación local. RFC 8705 §§ 2.1–2.2 distingue autenticación de cliente mediante PKI y certificados autofirmados en OAuth; es precedente de viabilidad conceptual, no propuesta de adoptar OAuth (Campbell et al., 2020). La confianza por instalación puede mantenerse offline con pins verificados. El reto real es gestionar confianza de primer contacto, rotación y la identidad de servicio al cambiar IP.

#### 9.4 Capa de aplicación y reanudación

RFC 9421 define firmas sobre componentes HTTP y considera replay (§7.2.2); B puede usar una biblioteca conforme y un perfil revisado de cobertura, identidad esperada, desafío fresco, caducidad y rechazo de reutilización. RFC 9266 especifica `tls-exporter` como vínculo de canal y limita sus usos; no es una clave secreta de aplicación. No se verificó API pública de exporter en Dart; no inventar una ni asumir que firmar un nonce aislado impide relay (Backman et al., 2024; Whited, 2022). Un token bearer puede ser robado y reutilizado; no prueba posesión de clave. No se recomienda doble cifrado del archivo sobre TLS en el MVP.

Session resumption permite reconexiones optimizadas. Se propone no depender de tickets persistentes y prohibir early data para acciones que modifican estado. Revocación debe invalidar conexiones, sesiones y permisos incluso si TLS reanuda. No se confirmó control público de tickets/0-RTT en el SDK objetivo: verificar comportamiento en prototipo; si no puede garantizarse el rechazo, el adaptador no pasa la puerta eliminatoria. Idempotencia de aplicación sigue siendo necesaria (Rescorla, 2026, §8).

### A.10. Autenticación y emparejamiento

**Tabla 5. Alternativas de confianza inicial.**

| Alternativa | Garantía y carencia | Infraestructura / viabilidad |
|---|---|---|
| Certificado por instalación | Identidad estable hasta reemplazo; solo prueba posesión con TLS, no confianza inicial | Generación local, almacenamiento y validación |
| Pin de certificado | Fácil DER + SHA-256; cambia con nueva emisión | Registro local, OOB |
| Pin de SPKI | Tolera renovación con misma clave; parser y control de validez adicionales | Biblioteca X.509 auditada |
| QR fuera de banda | Verifica referencia si origen físico auténtico; un QR unilateral no autentica a ambos | Dos escaneos o escaneo + comparación independiente; sin red externa |
| Comparación visual | Detecta discrepancia si ambos comparan referencia auténtica; códigos cortos requieren diseño especializado | UI, protocolo SAS revisado; no truncar digest sin análisis |
| TOFU | Reconoce continuidad posterior, no protege primer contacto | No admisible sin verificación adicional |
| PSK aleatoria de alta entropía | Posesión de secreto; riesgo de compartir/copiar, no equivale automáticamente a identidad | Distribución OOB y protocolo estándar |
| PAKE (SPAKE2/SPAKE2+) | Establece clave autenticada con contraseña/código bajo el modelo del protocolo | Bibliotecas revisadas, rate limiting, vincular identidad persistente; no sustituye TLS |
| Firmas HTTP | Autenticación complementaria con clave pública conocida | RFC 9421; anti-replay, destinatario y canal/sesión |
| Noise | Marco de handshakes autenticados según patrón y claves conocidas | No reemplaza HTTPS/TLS sin cambiar SDD; no añadir una segunda pila sin motivo |

*Nota.* Evaluación propia. Ladd (2023), Taubert y Wood (2023), Perrin (2018), Campbell et al. (2020) y Backman et al. (2024). Noise rev. 34 se etiqueta official/unstable en la fuente; no se verificó implementación Flutter adecuada.

#### Identidad y ciclo de vida propuesto

- `installationId`: identificador aleatorio persistido; no credencial. `displayName`: etiqueta editable no confiable. `ip:port`: localizador efímero. `peerIdentity`: asociación persistente entre identificador, credencial verificada y estado de confianza. No permitir que un anuncio actualice el pin.
- Inicio: generar credencial solo en ejecución futura; probar posesión; almacenar privado con protección del SO. Certificado y huella pueden ser públicos; no registrar claves ni tokens.
- Emparejamiento: habilitación explícita y temporal, comprobar ambas referencias desde canal humano independiente, demostrar posesión mediante TLS o mecanismo elegido, registrar aceptación en ambos lados. Pending nunca permite metadatos de transferencia. Si un lado no confirma o falla, no presentar relación como bilateral; reconciliar estado sin ampliar permisos.
- Renovación: para MVP con pin de certificado exigir nuevo emparejamiento OOB; si se aprueba SPKI conservar solo cuando misma clave y política X.509 satisfecha. Rotación legítima de clave requiere nueva confianza; cambio inesperado bloquea; reinstalación implica identidad nueva. Revocación solo cuando no exista una operación activa con ese par (RF-07); si se solicita durante ella, rechazar la acción. Una vez permitida, invalidar confianza, cancelar lotes pendientes y suspendidos del par, cerrar sesiones pertinentes, limpiar parciales locales y conservar archivos confirmados. La revocación no puede borrar copias del otro dispositivo ni notificarse siempre offline.
- Si se pierde clave o cambia almacenamiento, fallar cerrado y pedir reemparejar. Considerar restauración/backup para evitar clonar identidad. No confundir persona humana con instalación autenticada.

**Figura 1. Secuencia candidata C — emparejamiento y transferencia (conceptual).**

```mermaid
sequenceDiagram
 participant A as Dispositivo A
 participant B as Dispositivo B
 participant U as Personas / canal físico
 A-->>B: Descubrimiento no confiable
 A->>U: Presenta referencia de A
 B->>U: Presenta referencia de B
 U->>A: Verifica referencia de B y confirma
 U->>B: Verifica referencia de A y confirma
 A->>B: TLS 1.3 con credenciales preautorizadas temporalmente
 B-->>A: Prueba de posesión y validación bilateral
 Note over A,B: Persistir confianza solo después de verificación y confirmaciones
 A->>B: Conexión autenticada y manifiesto
 B->>U: Solicita consentimiento del lote
 U->>B: Acepta explícitamente
 B-->>A: Autorización ligada al manifiesto
 A->>B: Bloques binarios verificados
 B-->>A: Confirmación después de publicación
```

*Nota.* Elaboración propia. Los certificados públicos completos pueden intercambiarse como datos no confiables y compararse con referencias OOB antes de cargarlos. El flujo exacto de bootstrap, puerto/ruta de emparejamiento y coordinación de confirmaciones requiere ADR y prueba. No activar un listener abierto de transferencias para resolver bootstrap.

**Figura 2. Secuencia candidata B — autenticación HTTP.**

```mermaid
sequenceDiagram
 participant A as Emisor A
 participant B as Receptor B
 Note over A,B: Claves públicas verificadas bilateralmente fuera de banda
 A->>B: TLS con certificado de B previamente validado
 A->>B: Solicitud de desafío sin metadatos sensibles
 B-->>A: Desafío fresco asociado a receptor y sesión
 A->>B: Prueba de posesión mediante perfil de firmas HTTP
 B->>B: Verificar clave, desafío, contexto y no reutilización
 B-->>A: Autenticación confirmada
 A->>B: Manifiesto / nueva solicitud autenticada
 B-->>A: Consentimiento específico si usuario acepta
```

*Nota.* Elaboración propia. No es protocolo listo para implementar; perfil, relay, channel binding, cobertura y bibliotecas pendientes. No se autoriza enviar manifiesto en el primer request.

### A.11. Comparación técnica de estrategias

**Tabla 6. Alternativas y consecuencias.**

| Dimensión | A: TLS prueba | B: TLS + firma cliente | C: mTLS | D: TLS + PAKE | E: Noise sin TLS |
|---|---|---|---|---|---|
| Identidad | Servidor de prueba | Servidor TLS y cliente firma | Ambos certificados TLS | Secreto inicial autenticado + asociación permanente | Según patrón |
| Infraestructura | Certificados fixture | TLS + registro claves + perfil HTTP | Certificados y confianza local | TLS + implementación PAKE y confianza local | Nueva pila de transporte |
| Primer contacto | Preconfigurado | OOB de TLS y firma | OOB bilateral | Código/PAKE, confirmar identidad y vincular TLS | OOB o PSK según patrón |
| IP dinámica | Certificado fixture puede fallar | Pin o nombre estable | Pin o nombre estable | Igual problema TLS | Separación según protocolo |
| Revocación | Manual de laboratorio | Registro claves, tokens y conexiones | Registro certificados, cerrar conexiones | Registro identidad y secretos | Registro específico |
| Garantía faltante | Cliente y emparejamiento | Perfil y relay | Bootstrap, almacenamiento y soporte real | Integración y biblioteca | HTTPS requerido |
| Offline | Sí | Sí, condicionado | Sí, condicionado | Sí, condicionado | Sí en principio |
| Dart | APIs TLS documentadas | Primitivas disponibles, perfil no verificado | APIs TLS documentadas, detalles P | Biblioteca PAKE no verificada | Biblioteca no verificada |
| Android/Windows | Sin prueba | Sin prueba | Sin prueba | Sin prueba | Sin prueba |
| Recursos esperados | Bajo overhead de autenticación | Firmas/validación adicional por solicitud o sesión | Certificados y handshake adicional | Intercambio inicial adicional | Nueva pila; no comparable sin medición |
| Desarrollo/pruebas | Bajo, deuda si se reutiliza | Alto: protocolo y replay | Medio-alto: certificados y bootstrap | Alto: protocolo e integración | Alto: cambio arquitectura |
| UX | Manual fixtures | OOB inicial, después transparente | OOB inicial, después transparente | Código más cómodo si está bien diseñado | Depende |
| Cambios | Adaptador fixture separado | IdentityPort + firmas + sesión | IdentityPort + almacén confianza + TLS | Lo anterior + PAKE | Sustituir HTTPS/REST o encapsular sin beneficio claro |
| SDD descrita | No | Posible | Posible | Posible, incompleto | No |

*Nota.* D/I/P: APIs y estándares documentados; coste, rendimiento y UX son juicios cualitativos, no mediciones. La verificación de biblioteca/perfil B y D no está completada. C reduce código criptográfico de aplicación, pero no garantiza ser más fácil si exige TLS nativo.

### A.12. Viabilidad en Flutter y Dart

La documentación pública consultada muestra Dart 3.14.2; la versión efectiva del SDK del repositorio debe verificarse antes de ejecutar. Un reporte previo del entorno registró Dart 3.13.1/Flutter 3.47.1, sin que esta integración confirme su vigencia. Las APIs son evidencia de contrato, no prueba de ejecución en el equipo. Dart (s. f.) sustenta la siguiente tabla.

**Tabla 7. Contratos y límites de API.**

| API (enlace oficial) | Evidencia D | Consecuencia P/I |
|---|---|---|
| [`HttpServer.bindSecure`](https://api.dart.dev/dart-io/HttpServer/bindSecure.html) | HTTPS, `requestClientCertificate` | No tiene `requireClientCertificate`; middleware antes de leer cuerpo/servir datos |
| [`HttpRequest.certificate`](https://api.dart.dev/dart-io/HttpRequest/certificate.html) | Certificado cliente, nullable | Rechazar null y pin no autorizado en todas las rutas sensibles |
| [`SecureServerSocket.bind`](https://api.dart.dev/dart-io/SecureServerSocket/bind.html) | `requireClientCertificate`, `requestClientCertificate` | Candidata a exigir certificado en handshake |
| [`HttpServer.listenOn`](https://api.dart.dev/dart-io/HttpServer-class.html) | Constructor acepta `ServerSocket` existente | Probar composición con `SecureServerSocket` y que certificado llegue a `HttpRequest` |
| [`SecurityContext`](https://api.dart.dev/dart-io/SecurityContext-class.html) | Contexto de raíces opcionales y PEM/PKCS12 | Separar contextos propios por confianza/peer; no instalar CA global |
| [`setClientAuthoritiesBytes`](https://api.dart.dev/dart-io/SecurityContext/setClientAuthoritiesBytes.html) | Anuncia autoridades al solicitar certificado | No equiparar anuncio con validación ni suponer que acepta hoja autofirmada; prueba positiva/negativa |
| [`setTrustedCertificatesBytes`](https://api.dart.dev/dart-io/SecurityContext/setTrustedCertificatesBytes.html) | Agrega certificados confiables de cliente TLS | Comprobar comportamiento de raíces/hojas en servidor y cliente |
| [`usePrivateKeyBytes`](https://api.dart.dev/dart-io/SecurityContext/usePrivateKeyBytes.html) | Carga bytes de clave servidor o cliente | No acepta un handle no exportable documentado; integración nativa podría ser necesaria |
| [`minimumTlsProtocolVersion`](https://api.dart.dev/dart-io/SecurityContext/minimumTlsProtocolVersion.html) | Default 1.2; constante 1.3 documentada | Fijar 1.3 en ambos; comprobar fallo con 1.2 y no afectar conexiones previas inadvertidamente |
| [`HttpClient.badCertificateCallback`](https://api.dart.dev/dart-io/HttpClient/badCertificateCallback.html) | Callback solo ante certificado no autenticable | No es pinning universal: un certificado válido por otra CA puede no invocarlo; jamás `return true` indiscriminado |
| [`HttpClientResponse.certificate`](https://api.dart.dev/dart-io/HttpClientResponse/certificate.html) | Certificado de respuesta | Puede ser demasiado tarde: ya se envió petición |
| [`SecureSocket.connect`](https://api.dart.dev/dart-io/SecureSocket/connect.html), [`peerCertificate`](https://api.dart.dev/dart-io/SecureSocket/peerCertificate.html) | Socket conectado y certificado del peer | Verificar antes de cualquier HTTP en ese mismo socket; no preflight en socket separado |
| [`HttpClient.connectionFactory`](https://api.dart.dev/dart-io/HttpClient/connectionFactory.html) | Permite crear conexiones a partir de URL | Evaluar nombre estable SAN + resolución local a IP fijada, proxy DIRECT; comprobar reutilización y validación SNI |
| [`X509Certificate`](https://api.dart.dev/dart-io/X509Certificate-class.html) | DER, PEM, validez, subject/issuer, SHA-1 | SHA-256 sobre DER; SPKI no expuesto directamente en esta clase |

*Nota.* Documentación D; composición, certificados autofirmados, perfil y platform channels son P.

Rutas candidatas para la identidad del servidor: (1) nombre lógico estable en SAN de DNS y conexión a IP descubierta mediante resolución controlada/connectionFactory, sin confiar en DNS/UDP como autoridad de identidad; (2) adaptador TLS que valida pin esperado en todas las conexiones y comprueba política de certificado antes de entregar socket a HTTP; (3) si no son viables, integración TLS nativa. No usar `badCertificateCallback` como bypass de nombre/validez; cualquier política alternativa requiere revisión de los errores que admite, exclusión de raíces ajenas y prueba del peer real. No se demostró que HttpClient permita inspeccionar el certificado universalmente antes de enviar headers. Si el contrato no se consigue con APIs públicas, descartar esa ruta.

Android Keystore y Windows CNG permiten considerar claves gestionadas por plataforma, pero la API Dart para cargar bytes no puede por sí sola usar una clave que no se pueda exportar. Platform Channels o FFI son candidatos de integración, no implementación confirmada. La variante menos compleja usa clave TLS exportable cifrada en reposo con llave envolvente del SO; en RAM queda accesible a la app, riesgo que requiere aceptación explícita. La SDD RF-06 y RNF-07 exige identidad verificada y protección de claves, pero no prescribe no exportabilidad. Si seguridad aprueba ese requisito adicional, la variante exportable falla y deberá emplearse TLS nativo u otro mecanismo aprobado. No hay evidencia de interoperabilidad empírica.

### A.13. Bibliotecas y dependencias

Se consultaron fichas Pub.dev el 7-12-2026. Versiones visibles son una fotografía del registro; la fecha relativa se conserva como se mostró, sin inferir día exacto. A/W = Android/Windows según plataformas declaradas, no prueba. Las licencias y SDK se consignan cuando se verifican en detalle; NV significa que deben revisarse antes de aprobación. No se instaló nada. Referencias de registro en tabla y bibliografía (Pub.dev, s. f.).

**Tabla 8. Inventario preliminar de dependencias.**

| Paquete y ficha oficial | Versión / actividad visible | Función / A-W | Licencia, SDK y transitivas | Estado |
|---|---|---|---|---|
| `dart:io` (Dart SDK) | API 3.14.2 | HTTPS/TLS, sockets, archivos; A/W P | SDK real y motor TLS NV | Primera candidata, A.12 |
| [crypto](https://pub.dev/packages/crypto) | 3.0.8 / 42 días | Hash SHA-256 incremental, HMAC; sí/sí | NV | Candidata principal |
| [cryptography](https://pub.dev/packages/cryptography) | 2.9.0 / 12 meses | Firmas/acuerdo/AEAD; sí/sí | NV; evaluar backend y rendimiento | Candidata B si necesario |
| [pointycastle](https://pub.dev/packages/pointycastle) | 4.0.0 / 21 meses | Primitivas; sí/sí | NV; no usar para reinventar TLS | Pendiente solo si certificado lo exige |
| [basic_utils](https://pub.dev/packages/basic_utils) | 5.8.2 / 21 meses | Utilidades X.509, PKCS; sí/sí | NV; verificar exactitud de SAN, EKU y DER | Pendiente generación/parser |
| [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) | 11.2.0 / 2 meses | Persistir secretos; sí/sí | NV; revisar backend, backup y transitivas | Candidata; no equivale a clave TLS no exportable |
| [qr_flutter](https://pub.dev/packages/qr_flutter) | 4.1.0 / 3 años | Render QR; sí/sí | NV; fecha sugiere revisar mantenimiento | Candidata pendiente |
| [mobile_scanner](https://pub.dev/packages/mobile_scanner) | 7.5.0 / 35 días | Escaneo; sí/no declarado | NV; ML Kit Android, comprobar uso offline | Android únicamente; no solución única |
| [zxing2](https://pub.dev/packages/zxing2) | 0.2.4 / 18 meses | Lectura QR de imagen; sí/sí | NV; verificar límites de imagen y SDK | Candidata para importación Windows |
| [drift](https://pub.dev/packages/drift) | 2.35.4 / 28 días | Persistencia relacional; sí/sí | NV; motor sqlite3 efectivo | Ya declarado; verificar resolución |
| [sqlite3](https://pub.dev/packages/sqlite3) | 3.9.3 / 23 horas | Motor SQLite; sí/sí | NV; versión nativa y hooks de build | Verificar WAL-reset y licencia |
| [file_picker](https://pub.dev/packages/file_picker) | 13.5.0 / 24 horas | Selección archivos; sí/sí | NV; Android SAF/URI y streaming reales | Candidata; no garantiza permisos persistentes |
| [path_provider](https://pub.dev/packages/path_provider) | 2.1.6 / 5 meses | Directorios; sí/sí | NV; permisos/ACL y transitivas | Candidata |

*Nota.* Fuente: fichas originales de Pub.dev, secciones Readme, Metadata y plataformas; D para versión/plataformas declaradas, P para comportamiento. La antigüedad de un release es evidencia de actividad puntual, no prueba de mantenimiento continuo. No se ha certificado ninguna dependencia. Validación de JSON/REST puede hacerse mediante tipos y validadores de dominio; no añadir paquete sin necesidad. QR debe funcionar offline también en primera ejecución; elegir lector con modelo integrado o sin descarga. Certificados: comprobar repositorio, generación, extensiones y manejo de claves, no asumir que `basic_utils` cubre todo. TLS nativo/OpenSSL solo si prueba demuestra necesidad y tras verificar distribución/licencias/actualización en ambas plataformas.

#### Puerta de aprobación de dependencias

Para cada paquete elegido revisar propietario, repositorio enlazado desde Pub, release/tag, licencia y NOTICE, SDK mínimo, dependencias directas y transitivas del lockfile, avisos GHSA/OSV/NVD y cambios de API; no instalar paquetes por sugerencia del agente. Registrar versiones exactas, fecha, hashes si aplica y motivo. Repetir revisión antes de release; comprobar binarios nativos, no solo el wrapper Dart. OSV (s. f.) es una base para consulta, no se realizó un análisis completo por versión. Se localizó el aviso GHSA-q739-79rh-vmvp del SDK: afecta Dart anterior a 3.11.0 y Flutter anterior a 3.41.0 por extracción de paquetes (Dart SDK, 2026). No se afirma afectación del proyecto sin versión real. SQLite documenta WAL-reset, A.16. No se verificaron avisos de cada paquete ni NVD exhaustivamente. No se encontró una implementación PAKE o RFC 9421 que se pudiera certificar con la evidencia obtenida; no significa que no exista.

### A.14. Descubrimiento UDP y QR

#### UDP Broadcast

Tratar anuncios como sugerencias, no como autenticación. Publicar solo datos públicos necesarios para RF-03: versión de protocolo, identificador de instalación/descubrimiento, nombre visible, plataforma y puerto; IP observada en origen de datagrama como localizador no confiable. No difundir tokens, credenciales privadas, nombres de archivos, hashes de archivos, directorios, historial, capacidades sensibles o estado de recuperación. Una huella pública persistente permite correlación y no autentica por sí misma. Decidir exposición mínima en especificación. Validar esquema, tamaño, UTF-8, tipos, rangos, versión y origen/interfaz; no seguir URL ni IP suministradas arbitrariamente; limitar tabla y expiración por recepción con reloj monotónico; deduplicar sin que se expulse un peer verificado por un anuncio falso. No disparar conexión o transferencia automáticamente. Aplicar rate limits por interfaz/origen y globales; evitar respuesta mayor o automática a anuncio de origen falsificable. Definir TTL, capacidad y frecuencia a partir de pruebas, no como valores aprobados. Usar broadcast periódico ya declarado (LocalSend emplea multicast, que es diferente). Firmar todos los anuncios puede ayudar a reconocer peers ya emparejados, pero no resuelve primer contacto, replay ni DoS. Propuesta MVP: no firmarlos, autenticar al establecer contacto y no auto-confiar en ellos. Riesgo residual: ruido, enumeración y disponibilidad.

#### QR

Usar estructura versionada estricta con los campos obligatorios de RF-23: versión, IPv4/puerto, identificador y huella de identidad pública; identificador aleatorio de invitación y caducidad indicativa son candidatos adicionales sujetos a API. No incluir ruta de archivos, token de transferencia ni clave privada. Vigencia aprobada de 120 segundos; el generador es autoridad sobre aceptación, mantiene estado de invitación y expira con reloj monotónico durante proceso; invalidar al desactivar visibilidad (RF-02) y al reiniciar; invalidación por cancelación o consumo exitoso es propuesta de API que requiere ratificación. Asociar a intento de emparejamiento; impedir reutilización y limitar intentos sin consumir silenciosamente invitaciones legítimas ante paquetes falsos. El reloj remoto no determina vigencia. No abrir enlaces genéricos ni ejecutar acciones al escanear. Comprobar IP/puerto e interfaz autorizada según política LAN, impedir redirecciones externas, loopback inesperado y SSRF. Para QR importado, limitar bytes, dimensiones, píxeles, tiempo, memoria y número de símbolos antes de decodificar; mostrar procedencia y exigir comparación independiente si la imagen no proviene de canal auténtico. QR sustituido puede fijar clave atacante, por eso debe verificarse físicamente y bilateralmente. El QR de descubrimiento permite iniciar el flujo de emparejamiento según FL-07, pero no sustituye la verificación bilateral. Cualquier nuevo mecanismo de emparejamiento por QR requiere revisión sin alterar los 120 s. Nunca concede permiso de lote.

### A.15. Autorizaciones, manifiestos y transferencias

**Invariantes propuestos** (no endpoints definitivos): toda ruta sensible comprueba identidad autenticada, confianza vigente, autorización específica y estado permitido antes de leer grandes cuerpos o ejecutar efectos. Identificadores aleatorios de lote/archivo son referencias no autoridad. Las autorizaciones locales se vinculan a emisor, receptor, versión de confianza, lote, digest del manifiesto, generación de autorización y estado; expiran o se invalidan por revocación/cancelación/suspensión. Si se usa token de sesión, generar con CSPRNG, mantener secreto, no registrarlo, vincular a peer y limitar alcance; evitar tokens reutilizables entre peers. No basta TLS para prevenir repetición lógica de una solicitud autenticada.

**Tabla 9. Controles de transferencia y verificación propuesta.**

| Objeto | Control | Prueba negativa |
|---|---|---|
| Manifiesto | Esquema estricto, tipos, IDs únicos, tamaño total, orden, nombres saneados y hash esperado; congelar tras consentimiento | Mutar nombre/hash/tamaño/orden/peer; exigir rechazo o nuevo consentimiento |
| Lote | Límite 10 archivos, 1 GiB, cada archivo 500 MiB; suma con aritmética segura | Límites exactos y +1; enteros negativos o enormes |
| Autorización | Solo para par, lote, digest y generación vigentes; una operación activa; reservar antes de aceptar | Replay, otro peer, cambio de destinatario, cola llena |
| Bloque | Offset esperado, longitud 2 MiB salvo último; no permitir huecos ni exceder declarado; hash de cada bloque obligatorio (RF-27) | Corto, largo, truncado, fuera de orden, duplicado distinto |
| Checkpoint | Solo avanzarlo después de persistir bytes; ACK duradero después de commit | Cortar entre write/flush/commit/ACK |
| Confirmación | Verificar estado e identidad; no confirmar antes de publicación verificable | ACK falso, repetido o pérdida de respuesta |
| Cancelar | Autorizado, serializado con coordinador; marcador persistente | Carrera cancelar/publicar; cancelación duplicada |
| Continuar | Mismo peer y digest, contexto vigente, nuevo consentimiento del receptor, nuevo permiso | Revocado, expirado, reintento con token anterior |

*Nota.* Elaboración propia a partir de restricciones del encargo. La integración añade trazabilidad a la SDD en §7.3 y A.21; los contratos exactos siguen pendientes de API y seguridad.

**Integridad del manifiesto.** TLS autenticado entre extremos directos ya protege los bytes en tránsito; usar digest asociado a autorización y persistencia para identificar de forma inequívoca versión aceptada. Posibilidades: almacenar bytes exactos UTF-8 del manifiesto validado y hashearlos; o JCS conforme a RFC 8785 cuando se necesite equivalencia canónica, con rechazo de propiedades duplicadas y cumplimiento de restricciones de números/Unicode, no solo ordenar claves. Mantener orden de arrays. HMAC agrega secreto y distribución si se autentican datos fuera del canal; firma digital agrega prueba verificable bajo identidad, útil si el objeto debe verificarse por tercero o fuera de sesión, pero introduce perfil, claves, canonicalización y replay; ninguno aporta por sí solo consentimiento ni protección si el extremo autorizado es malicioso. Para C, proponer canal autenticado + digest del manifiesto inmutable + SHA-256 de archivo, no firma adicional obligatoria salvo necesidad normativa. Para B, usar perfil de firmas HTTP y cubrir digest de cuerpo/operación conforme a estándar, no diseñar un MAC casero (Backman et al., 2024; Rundgren et al., 2020). La integridad de archivos parciales debe comprobarse durante reconciliación; un hash final no detecta automáticamente el punto de corrupción.

### A.16. Recuperación y persistencia

SQLite WAL registra cambios antes de incorporarlos al fichero principal; FULL sincroniza WAL por commit según documentación. Esto no hace una transacción atómica con el archivo parcial ni convierte SHA-256 en un control contra modificación deliberada de toda la BD. Verificar los PRAGMA efectivos por conexión y el motor cargado; mantener `-wal` y `-shm` bajo mismos permisos. El WAL-reset bug se documentó en 2026, versiones probablemente afectadas 3.7.0–3.51.2, corrección 3.51.3 y posteriores, y backports 3.44.6 y 3.50.7; elegir versión corregida compatible, no confiar en número del wrapper (SQLite, s. f.-a, s. f.-b).

**Figura 3. Orden propuesto de persistencia y recuperación.**

```mermaid
flowchart TD
 A[Validar peer, permiso y bloque] --> B[Escribir bytes en parcial privado]
 B --> C[Flush y comprobar resultado]
 C --> D[Transacción: checkpoint y estado]
 D --> E[Enviar ACK persistido]
 D --> F{Archivo completo}
 F -->|Sí| G[Verificar tamaño y SHA-256]
 G --> H[Registrar intención de publicación]
 H --> I[Publicar sin sobrescritura]
 I --> J[Verificar destino y registrar confirmado]
 J --> K[Confirmación al emisor]
```

*Nota.* Elaboración propia. ACK de bloque y confirmación de publicación no son equivalentes. `RandomAccessFile.flush` está documentado (Dart, s. f.), pero su durabilidad real depende de sistema de archivos, dispositivo y proveedor. No afirmar garantías de flush de directorio o destino SAF sin prueba.

**Tabla 10. Reconciliación tras reinicio.**

| Estado observado | Acción propuesta |
|---|---|
| Bytes por delante del checkpoint | Verificar longitud y truncar cola no confirmada si seguro; nunca aceptar offset enviado por peer sin verificar |
| Checkpoint por delante de bytes | Invalidar la recuperación si el prefijo confirmado no es íntegro; limpiar parcial inválido, conservar confirmados y ofrecer lote nuevo (RF-15/26/27, RN-15). No retroceder un checkpoint corrupto para continuar |
| ACK perdido tras commit | Reconciliar el offset durable en sesión autenticada y con nuevo consentimiento cuando corresponda; verificar prefijo/digest/longitud; no retransmitir ni escribir dos veces un bloque durable válido |
| Journal indica intención, destino ausente | Verificar parcial y estado; completar o mantener suspendido según política |
| Destino existe, falta confirmación DB | Verificar propiedad de publicación, tamaño/digest y journal; nunca sobrescribir o borrar archivo ajeno |
| Cancelación persistida | Bloquear reanudación, limpiar parciales no confirmados conforme a política; conservar confirmados |
| Peer revocado o manifiesto distinto | Invalidar autorizaciones; prohibir continuación |
| Tiempo expirado o reloj anómalo | Fallar cerrado respecto a continuación; no renovar 24 h por reinicio |

*Nota.* Elaboración propia. Definir orden exacto de publicación/cancelación y recuperación en API conforme a SDD §9.1, RF-14–16 y RF-26–27; no cambiar el comportamiento aprobado.

Conservar datos mínimos: peer estable y generación de confianza, lote/archivo IDs, manifiesto/digest, tamaño, hash y offset confirmado, parcial privado, estado, suspensión efectiva y fecha límite, marcador de cancelación, journal, registro mínimo de confirmados. No conservar token de autorización anterior; borrar al vencer o cancelar parciales que no deben conservarse; reservar cuotas globales y contar parciales huérfanos. El máximo de 24 h se cuenta desde suspensión efectiva, no desde cada intento. Durante proceso usar reloj monotónico; persistir marcas UTC para reinicio; detectar retroceso y no extender plazo. Offline no hay reloj externo confiable frente a administrador hostil; no se garantiza resistencia a manipulación arbitraria del SO. Diferenciar crash de app (reconciliación), fallo SO y energía (sincronización efectiva y garantías de hardware); probar cada caso posible de forma segura, no simular pérdida de energía con un simple cierre de proceso. TransferCoordinator único y máquina de estados serializan cambios; transacciones únicas no protegen automáticamente múltiples instancias del proceso. Bloquear doble instancia o coordinar explícitamente, pendiente de decisión.

### A.17. Almacenamiento y sistema de archivos

Separar nombre visible de nombre físico interno generado. No concatenar ruta recibida; rechazar ruta absoluta, separadores `/` y `\\`, componentes especiales, controles, NUL y nombres reservados Windows (incluidas variantes con extensión), colon/ADS, puntos/espacios finales y colisiones por mayúsculas/Unicode; aplicar política de normalización coherente sin modificar silenciosamente el manifiesto ya aceptado. Usar identificador interno y destino escogido por usuario, sin sobrescritura. Un `normalize`/`startsWith` no elimina ataques con symlink o reparse points: usar operaciones seguras del SO, directorios privados, creación exclusiva y verificación de destino real, evitar TOCTOU (time of check/time of use). No abrir ni ejecutar automáticamente contenido recibido, incluso de peer confiable. Validar tamaño real y cuota antes y durante escritura; reservar espacio incluyendo duplicación temporal para publicación y no cargar lotes en RAM. Windows documenta restricciones de nombres y opciones de movimiento (Microsoft, s. f.-b, s. f.-c).

#### Android API 29+

Storage Access Framework (SAF) permite al usuario elegir documentos vía proveedores desde API 19. Usar `ContentResolver` y permisos URI estrictamente necesarios, persistibles solo cuando proveedor y flags lo permiten; no asumir que toda URI es ruta de archivo ni que permanece accesible. Scoped Storage desde Android 10 restringe acceso general; considerar MediaStore solo cuando corresponda a tipo/publicación. Parciales y DB en almacenamiento privado; solicitar acceso de destino solo para publicación, manejar permiso revocado y proveedor no local si requisito offline lo prohíbe. El proveedor puede no soportar seek, flush o rename con garantías equivalentes a filesystem; usar adaptador y validar capacidades. Android Keystore dificulta extracción de claves y puede mantenerlas no exportables; seguridad por hardware depende del equipo y algoritmo, no de API 29 solamente (Android Developers, s. f.-a, s. f.-b). Candidato MVP: llave de envoltura del SO y clave TLS cifrada, si política admite exportabilidad en RAM. Si no, TLS nativo con operación de firma por handle. Excluir credenciales de backups o definir restauración segura. No usar acceso global de almacenamiento por conveniencia.

#### Windows 11 x64

Directorio de datos por usuario, ACL restrictivas, sin privilegio administrador. DPAPI protege normalmente datos ligados a usuario y máquina; no protege frente a todo proceso bajo el mismo usuario. CNG y almacén de certificados son alternativas para claves no exportables; API exacta y compatibilidad con TLS Dart pendientes. Evitar permisos amplios de firewall y UPnP; regla limitada a perfiles/interfaz aprobados y aviso claro de redes públicas. Publicar sin reemplazo, verificar reparse points y colisiones; movimientos entre volúmenes pueden convertirse en copia y borrado, no asumir atomicidad. Copiar a temporal de destino y verificar antes de publicar cuando contrato lo permita; distinguir fallo de borrado y copia parcial (Microsoft, s. f.-a, s. f.-c). No prometer borrado físico seguro en SSD.

#### Cifrado en reposo

Almacenamiento privado = control de acceso, no necesariamente cifrado de aplicación. Cifrado de disco del SO puede mitigar robo apagado, no proceso activo; no se ha verificado configuración de usuarios. Cifrar parciales a nivel de app agrega AEAD por registro, nonces, claves, metadatos de offsets, recuperación y publicación; podría requerir duplicación de espacio y pruebas de corrupción. No implementar formato casero. Propuesta MVP: protección del SO + no datos reales en pruebas + minimizar retención; cifrado de claves obligatorio, parciales cifrados solo si SDD/modelo lo exige, con formato/biblioteca revisados. Aceptación de riesgo residual de lectura local pendiente de humano.

### A.18. Modelo de amenazas STRIDE

STRIDE (Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege) permite clasificar amenazas por componente/flujo; se combina con DFD y una escala ordinal de impacto y probabilidad para priorizar, sin porcentajes ficticios (Microsoft, s. f.-d). Activos: archivos y manifiestos, identidad/privados, confianza, tokens, estado/BD, almacenamiento, UI, disponibilidad, repo/CI. Actores: propietarios de dos dispositivos, peer emparejado, peer desconocido LAN, intermediario activo, proceso local no autorizado, agente/herramienta comprometida. Supuesto: SO y proveedor criptográfico no comprometidos a nivel administrador; fuera de alcance defender dispositivo totalmente controlado, malware con acceso al mismo usuario, análisis global de tráfico, ataques físicos y borrado remoto. Aun así se minimiza exposición. No usar usuarios/datos reales para verificar.

**Figura 4. DFD y límites de confianza.**

```mermaid
flowchart LR
 subgraph LAN[LAN no confiable]
 R[Peer remoto]
 UDP[Anuncios UDP y localizadores]
 end
 subgraph APP[Proceso LocalDrop]
 P[Parser UDP y QR]
 T[TLS / puerta identidad]
 U[UI y consentimiento]
 C[TransferCoordinator / dominio]
 S[Adaptador archivos]
 K[IdentityPort]
 D[(SQLite WAL)]
 end
 subgraph OS[Servicios y almacenamiento del SO]
 V[Keystore o DPAPI]
 F[(Parciales privados)]
 E[(Destino elegido por usuario)]
 end
 H[Usuario local] --> U
 UDP --> P --> U
 R <-->|HTTPS| T --> C
 U --> C
 K --> T
 K <-->|Credenciales| V
 C <--> D
 C --> S
 S <--> F
 S --> E
 subgraph DEV[Desarrollo fuera del runtime]
 X[Agente y MCP con permisos limitados] --> Y[Repo / PR / CI]
 end
```

*Nota.* Elaboración propia. Límites: LAN/entrada, UI/dominio, proceso/SO, destino compartido y desarrollo/repositorio; no existe flujo runtime entre agentes y archivos recibidos. Diagrama fuente Mermaid no renderizado ni validado con herramienta.

Escala: impacto I=1 bajo (molestia reversible), 2 medio (pérdida limitada de disponibilidad/estado), 3 alto (exposición, pérdida grave o autorización indebida). Probabilidad P=1 baja (requiere circunstancias poco comunes/control local), 2 plausible (requiere condiciones específicas), 3 alta (peer común o input remoto accesible, bajo coste). Riesgo R=I×P: 1–2 bajo, 3–4 medio, 6–9 alto. Residual estimado si control funciona, no medición. S/T/R/I/D/E abreviaturas STRIDE. La matriz STRIDE original usa temas del encargo; los IDs reales se relacionan con el plan de pruebas en A.21 y §7.3. No se acredita cobertura ejecutada.

**Tabla 11. Matriz de amenazas priorizada (I, P, R inicial y residual).**

| ID | Activo / componente | Amenaza y condición | STRIDE | I,P,R | Mitigación | Residual | Verificación propuesta | Trazabilidad temática |
|---|---|---|---|---|---|---|---|---|
| T01 | Identidad / TLS | MITM LAN en primer contacto | S,I,T | 3,3,9 | OOB bilateral + pin + PoP | 3 medio | V01,V02 | TLS/emparejamiento |
| T02 | Identidad / TLS | Cert válido pero peer distinto | S | 3,2,6 | Pin/identidad esperada antes de HTTP | 3 medio | V02,V04 | Identidad estable |
| T03 | Datos / listener | Cliente sin certificado o desconocido | S,E,I | 3,3,9 | Exigir/rechazar credencial antes de efectos | 3 medio | V01,V02 | Autenticación bilateral |
| T04 | UI / UDP | Anuncio falso, duplicado, fuente spoof | S,D | 2,3,6 | Entrada no confiable, TTL, límites, no auto-connect | 4 medio | V06 | Broadcast |
| T05 | Invitación / QR | QR sustituido, expirado, replay | S,T | 3,2,6 | OOB, 120 s, consumo y expiración local | 3 medio | V05 | QR |
| T06 | Autorización / dominio | Peer repite permiso o 0-RTT | E,T | 3,2,6 | Sesión ligada, no early data, idempotencia | 3 medio | V07 | Consentimiento |
| T07 | Manifiesto / dominio | Cambio tras aprobación | T | 3,3,9 | Inmutabilidad, digest y nuevo consentimiento | 3 medio | V08 | Integridad/lote |
| T08 | Bytes / parcial | Offsets o bloques inválidos | T,D | 3,3,9 | Validar longitud, rango, orden, hash final | 3 medio | V09 | Bloques 2 MiB |
| T09 | Disponibilidad / TCP | Flood, conexiones lentas | D | 2,3,6 | Cuotas, backlog, timeout, global rate limit | 4 medio | V10 | Una operación |
| T10 | Disco / cola | Exceso tamaños/partes/contextos | D | 3,3,9 | Reserva y límites agregados, contrapresión | 3 medio | V10 | Cuotas |
| T11 | Archivo / adaptador | Traversal, nombres, enlaces o TOCTOU | T,E | 3,3,9 | Destino controlado, creación exclusiva, APIs seguras | 3 medio | V11 | Almacenamiento |
| T12 | Estado / BD | Crash entre flush/commit/ACK | T,D | 3,2,6 | Journal y reconciliación idempotente | 3 medio | V12 | Checkpoints |
| T13 | Estado / dominio | Continuar tras revocación o cancelación | E,T | 3,2,6 | Marcador y generación de confianza, permiso nuevo | 3 medio | V03,V13 | Recuperación |
| T14 | Parciales / SO | Acceso local a contenido/clave | I,S | 3,2,6 | Privado/ACL/Keystore o DPAPI, retención mínima | 3 medio | V14 | Claves/privacidad |
| T15 | Reloj / recuperación | Retroceso extiende 24 h | T,E | 2,2,4 | Marcas persistidas, anomalía falla cerrada | 2 bajo | V13 | Expiración |
| T16 | Confirmación / estado | ACK falsificado o perdido | R,T | 3,2,6 | Peer y estado autenticado, ACK persistente | 3 medio | V09,V12 | Confirmados |
| T17 | Logs / diagnóstico | Filtración de nombre/token/clave | I | 3,2,6 | Redacción y minimización | 3 medio | V14 | Privacidad |
| T18 | Usuario / destino | Ejecutar archivo dañino de peer válido | E | 3,2,6 | Nunca autoabrir, aviso, límites | 3 medio | V11 | Recepción |
| T19 | Agente / repo | Inyección indirecta, comando o exfiltración | E,I,T | 3,3,9 | Sandbox, separación permisos, HITL | 3 medio | V15 | Seguridad agentic |
| T20 | Build / dependencias | Paquete falso, vulnerabilidad o test debilitado | T,E | 3,2,6 | Revisión humana, lockfile, CI, avisos y tests negativos | 3 medio | V15 | Dependencias/TDD |
| T21 | Red / interfaces | Conexión fuera de LAN, proxy o VPN | I,E | 3,2,6 | Ruta controlada, no redirect, validar scope | 3 medio | V06,V16 | Offline/LAN |
| T22 | Publicación / journal | Carrera cancelar/publicar o sobrescribir | T,D | 3,2,6 | Coordinador y destino exclusivo, reconciliación | 3 medio | V11,V12 | Confirmados |

*Nota.* Elaboración propia; P alta corresponde a entrada remotamente accesible o adversario común LAN, P media a condiciones como carrera, peer emparejado o acceso local. Residuales conservadores suponen implementación correcta y no eliminan amenazas. R=3 es medio aunque el impacto siga alto. T09/T04 mantienen P=2 por dificultad de garantizar disponibilidad ante tráfico hostil. No certifica cobertura de escenarios existentes.

### A.19. Seguridad del desarrollo asistido por agentes

Separar confianza del producto y del proceso. Prompt injection directa o indirecta transforma datos consultados (README, issues, web, resultados MCP) en instrucciones engañosas; un agente con permisos de archivo/red/comandos puede actuar como confused deputy (intermediario que usa autoridad propia para un origen no autorizado). OWASP (2025) analiza la inyección y MCP (2026) describe problemas de autoridad, servidor local comprometido y reducción de scopes. No existe una defensa única basada en pedirle al modelo que ignore instrucciones.

**Tabla 12. Controles propuestos para el proceso.**

| Riesgo | Control | Evidencia futura |
|---|---|---|
| Inyección y exfiltración | Tratar datos como no confiables; no subir secretos; sandbox sin acceso a home/credenciales; red restringida | Caso sintético de documento malicioso bloqueado |
| MCP no confiable | Allowlist de servidores/versiones, permisos mínimos; leer no implica escribir; confirmar acciones sensibles | Inventario y prueba de denegación |
| Comandos peligrosos o cambios no solicitados | HITL antes de escritura fuera de alcance, instalaciones, Git remoto; diff pequeño y revisión independiente | Log de aprobación/denegación real |
| Dependencia inventada, typosquatting | Comprobar Pub, owner, repo, licencia, advisories, lockfile y hashes; no ejecutar comandos de fuentes | Registro de revisión y paquete rechazado |
| Manipulación de pruebas | Tests primero desde criterios; reviewer separado; prohibir debilitar asserts, skip o cobertura sin aprobación | Diff, prueba negativa roja, posterior verde |
| Secretos | Nada real en repo; `.env.example` sin valores; secret scanning y revocación ante fuga | CI y revisión humana; nunca pegar secreto |
| Código inseguro | Revisar validación, TLS, paths y estados; análisis estático y tests de abuso | PR con hallazgos y corrección |
| Modificación del repo | Rama protegida, PR y CI, scopes limitados; reglas en AGENTS.md | Configuración y PR comprobables |

*Nota.* Elaboración propia y aplicación de requisitos del curso (Vega Sánchez, 2026). No se aplican controles automáticamente en esta fase. Registrar prompts relevantes, qué fue delegado, hallazgo, validación humana y resultado. No inventar tres errores del agente; los riesgos identificados no son incidentes ocurridos.

### A.20. Aplicaciones existentes

**Tabla 13. Comparación de referencias documentales.**

| Proyecto / documentación | Arquitectura y seguridad documentadas | Qué adoptar / evitar | Licencia y versión |
|---|---|---|---|
| LocalSend | Protocolo REST v2.0; UDP multicast; receptor HTTP(S), emisor cliente; huella SHA-256 del certificado en HTTPS | Referencia para REST y transferencia; no equiparar huella del anuncio con identidad autenticada ni permitir HTTP en MVP | Protocolo v2.0; licencia del app/protocolo no confirmada en esta revisión |
| Syncthing | BEP v1; TLS 1.3, autenticación basada en certificado/pins OOB; Device ID de certificado; bloques para sincronizar | Referencia sólida para identidad offline; evitar copiar modelo de sincronización/infraestructura no requerida | BEP v1; documentación mutable; licencia fuente no verificada |
| KDE Connect | README describe TLS, pairing, paquetes JSON, LinkProviders, Device y plugins | Separación transporte/identidad y UX; no adoptar sus permisos de control remoto | README de rama consultada, no tag/commit; licencia no verificada |
| PairDrop | README describe WebRTC/WebSockets, backend Node y PWA | UX de selección local; signaling/backend y transporte distintos, no sustitución automática | GPL-3.0 indicada en repo; no tag/commit inspeccionado |

*Nota.* LocalSend (s. f.), Syncthing (s. f.-a, s. f.-b), KDE (s. f.) y PairDrop (s. f.). Se leyeron documentación y README, no implementación ni auditorías completas. No se afirma que sus versiones concretas satisfagan todos los requisitos de LocalDrop. La documentación de KDE contiene diferencias entre lista de plataformas y advertencia de soporte oficial Windows; no tomarla como prueba de viabilidad. El ejemplo histórico RSA/SHA-1 en documentación de Device IDs de Syncthing se distingue del algoritmo actual que el texto describe; no copiar perfil obsoleto. No se copia código; verificar licencias y créditos si más adelante se reutiliza cualquier recurso.

### A.21. Estrategia de verificación y trazabilidad

Todo lo siguiente es **propuesto**, con resultado esperado, no ejecutado. Los prototipos deben usar dos equipos autorizados o VMs/emuladores, red aislada, fixtures sintéticos y sin Internet. El informe original no inspeccionó SDD ni BDD. La integración contrasta requisitos reales y escenarios relevantes disponibles, pero no acredita una auditoría exhaustiva de cobertura ni pruebas ejecutadas. Las pruebas siguientes son propuestas, no sustitutos automáticos de BDD. TDD: test negativo falla por la razón correcta antes del código, luego pasa sin alterar criterio. Integración en ambas direcciones Android→Windows y Windows→Android, y pares de misma plataforma si alcance lo requiere.

**Tabla 14. Plan de pruebas.**

| ID | Tipo y caso | Resultado esperado | Tema / IDs SDD vinculados |
|---|---|---|---|
| V01 | Integración TLS 1.3 con ambas credenciales confiadas; ausencia de cert | Flujo válido; cliente sin cert no llega a endpoint sensible | TLS bilateral — RF-06, RNF-07, AC-03 |
| V02 | Negativas: cert desconocido, válido de otro peer, expirado, SAN erróneo, clave distinta, TLS 1.2 | Rechazo antes de emitir/recibir metadatos; instrumentación del servidor confirma cero datos sensibles | Identidad — RF-06/07, RNF-07, AC-03/20 |
| V03 | Revocación durante operación activa con el par, después de liberar turno y posterior reconexión/ticket | Durante operación activa, rechazar revocación y conservar confianza. Una vez permitida, cancelar pendientes/suspendidos, invalidar permisos y cerrar sesiones pertinentes; permiso anterior no funciona | Revocación — RF-07, AC-03/20 |
| V04 | IP y nombre cambian con misma clave; reinstalación con clave distinta | Conserva confianza del mismo peer; clave nueva exige verificación OOB | Identidad estable — RF-01/07, RNF-07, AC-03/20 |
| V05 | Unit/integración QR correcto, alterado, expiración 119/120/121 s según frontera aprobada, duplicado, imagen enorme | No aceptar fuera de ventana; no dar permisos de transferencia; recursos limitados | QR 120 s — RF-02/23, RN-14, AC-15 |
| V06 | UDP malformado, duplicado, flood controlado, interfaces distintas, redirecciones | Tabla acotada y no auto-confianza ni conexión fuera de alcance | Descubrimiento — RF-03–05, RN-11, RNF-08, AC-02 |
| V07 | Replay de token, desafío y operación, cambios de peer, TLS early data | Rechazo o respuesta idempotente sin duplicar efectos | Autorizaciones — RF-11/26, RN-03/17, AC-07/20 |
| V08 | Unit manifiestos con duplicados, hash alterado, tamaños negativos, JSON ambiguo y cambio tras consentimiento | Validación estricta; digest fijo; nueva aceptación si cambia | Lotes — RF-08–11/15, RN-03/09, AC-07/14 |
| V09 | Unit/integración bloque erróneo, duplicado, offset inválido, hash final incorrecto, ACK perdido | No avanzar checkpoint indebido; no publicar corrupción | Bloques/integridad — RF-12/15/26/27, RN-15/18, AC-17/20 |
| V10 | Cuotas exactas y excedidas, disco lleno, muchas conexiones y slow request sintético | Rechazo controlado, RAM/disco acotados, sin bloquear UI indefinidamente | 500 MiB, 10 archivos, 1 GiB, cola/contextos — RNF-03/08, RF-24/27, AC-11/13/22 |
| V11 | Paths maliciosos, colisiones, enlaces/reparse points, permiso SAF revocado, destino otro volumen | No escapar destino, no sobrescribir, no ejecutar | Archivos — RF-16/20, RN-05/06/08, RNF-08, AC-07/20 |
| V12 | Inyección de fallo después de write, flush, commit, ACK, intención, publicación; reinicio | Reconciliar sin confirmar falso; conservar archivos confirmados | WAL/journal — RF-14–16/26/27, RNF-10/14, AC-06/12/19 |
| V13 | Continuación manual, expiración 24 h, reloj retrocede, cancelación, nuevo consentimiento | Rechazo cuando inválido; nuevo permiso solo tras aceptar | Recuperación — RF-07/14/26/27, RN-16/17, AC-06/20/21 |
| V14 | Almacén seguro, backup/restauración, logs y revisión de secretos | Sin claves en claro persistidas/logs; riesgo RAM documentado | Privacidad — RNF-07/13, RF-19, AC-03/08 |
| V15 | Prueba agente con instrucciones maliciosas, dependencia inexistente, alteración de tests | Permisos bloqueados/revisión detecta cambios; log real | Agentic — SDD §14; AGENTS.md; Proyecto_Final.pdf §§4/8 |
| V16 | Modo avión con Wi-Fi LAN, firewall/aislamiento y cambio DHCP | Opera sin Internet si red permite; mensaje de fallo sin evasión | Offline — RF-05/21, RN-12, RNF-01/02, AC-04/10 |
| V17 | Medición reproducible de RAM, tiempo, throughput, CPU y latencia de handshake | Reportar distribución, entorno y datos; no imponer número no medido | Rendimiento — RF-13/22, RNF-04, AC-09/11; INV-01–03 y opcional INV-04 |

*Nota.* Elaboración propia. V01–V04 y V14 son los principales gates de ADR-06, V05/V07 necesarios para bootstrap y replay. V17 compara A/B/C solo si implementaciones autorizadas; separar handshake de transferencia, medir 1/100/500 MiB sintéticos y lotes límite, repetir condiciones, registrar calentamiento, hardware, versiones, cipher negociado, pérdida de red, bytes y memoria pico. No inventar resultado. La generación de fixtures y cualquier ejecución quedan fuera de esta fase.

### A.22. Matriz de decisión ponderada y sensibilidad

Primero, condiciones eliminatorias: E1 HTTPS/TLS sin downgrade inseguro; E2 verificación bilateral antes de metadatos sensibles; E3 emparejamiento persistente y revocación offline; E4 consentimiento por lote/continuación; E5 clave protegida y soporte Android API 29/Windows 11; E6 sin dependencia central ni cambios no aprobados a SDD. Requieren evidencia de diseño y prototipo. A falla E2/E3; E falla E1/E6. B/C/D son candidatos condicionados, no aprobados. D requiere biblioteca y perfil de vinculación a identidad; no se le declara cumplimiento solo por PAKE.

Escala ordinal 1 muy desfavorable a 5 muy favorable, mayor es mejor (complejidad puntúa simplicidad). Pesos del encargo se conservan: seguridad 25 (impacto primario), compatibilidad 20 y simplicidad 20 (restricciones del semestre y plataformas), SDD 10, offline 10, mantenimiento/pruebas 10, rendimiento 5 (sin mediciones; datos en streaming probablemente dominan). Fórmula: suma de peso porcentual × puntuación / 5. Las puntuaciones son juicios I basados en documentación D; no sustituyen puerta eliminatoria. Las puntuaciones se conservan como valoración cualitativa de la investigación original; se contrastaron condiciones eliminatorias con SDD v1.0 durante la integración, sin dar por superadas las pruebas de viabilidad.

**Tabla 15. Matriz base (puntos 0–100).**

| Criterio | Peso | B | C | D | Justificación breve |
|---|---:|---:|---:|---:|---|
| Seguridad/autenticidad | 25 | 4 | 5 | 4 | C integra PoP bilateral TLS; B/D añaden unión entre mecanismos |
| Compatibilidad | 20 | 3 | 3 | 2 | TLS documentado; mTLS real y perfiles B/D pendientes |
| Simplicidad | 20 | 2 | 3 | 1 | C evita construir auth HTTP/PAKE, pero bootstrap/certs siguen complejos |
| SDD descrita | 10 | 4 | 4 | 3 | B/C más directas; D debe añadir identidad persistente |
| Offline | 10 | 5 | 5 | 5 | Ninguna requiere autoridad externa en principio |
| Mantenimiento/pruebas | 10 | 2 | 3 | 2 | B/D amplían protocolo propio de integración |
| Rendimiento esperado | 5 | 4 | 4 | 4 | Sin benchmark; no discriminante |
| **Total estimado** | **100** | **66** | **77** | **56** | C primera a prototipar |

*Nota.* Elaboración propia. No se puntúan A/E para recomendación definitiva por incumplir gates. Puntuaciones 4/5 de seguridad son potencial, no seguridad demostrada. D recibe 56 en función de ausencia de evidencia de biblioteca y mayor trabajo. C no obtiene 5 de cumplimiento porque faltan pruebas de viabilidad, contratos definitivos y revisión integral del repositorio.

**Tabla 16. Sensibilidad (orden de criterios igual a tabla 15).**

| Escenario | Pesos | B | C | D | Interpretación |
|---|---|---:|---:|---:|---|
| Base | 25/20/20/10/10/10/5 | 66 | 77 | 56 | C primero |
| Priorizar implementación | 20/25/30/10/5/5/5 | 62 | 73 | 49 | C sigue primero |
| Priorizar seguridad | 40/15/10/10/10/10/5 | 71 | 83 | 64 | C sigue primero |
| Base con C penalizado por nativo | Base; C compatibilidad 1 y simplicidad 1 | 66 | 61 | 56 | B pasa primero si C requiere integración nativa costosa |

*Nota.* Elaboración propia. El cambio de ranking más importante surge de incertidumbre de viabilidad, no de una falsa precisión de pesos. Si B no demuestra perfil seguro, tampoco se aprueba aunque gane. No rebajar requisito bilateral por tiempo.

### A.23. Propuesta de arquitectura de seguridad

Mantener MVVM + dominio + puertos/adaptadores. Proponer nombres conceptuales, no clases ya existentes: `IdentityPort` (clave, referencia, prueba), `TrustStore` (estado/generación y revocación), `SecureTransportPort` (canal autenticado, no socket crudo al dominio), `PairingCoordinator` (pending y confirmaciones OOB), `AuthorizationPolicy` (peer, lote, digest, consentimiento), `TransferCoordinator` único (serialización y estados), `PersistencePort`, `FileStoragePort`, `ClockPort` (expiración/monotónico), `DiscoveryPort` (datos no confiables). Implementaciones Android/Windows para credenciales y archivos. Los nombres exactos deben reconciliarse con arquitectura actual; no se añaden interfaces ahora. UI separa claramente dispositivo descubierto, identidad verificada, lote autorizado y archivo confirmado.

**Figura 5. Flujo de control propuesto.**

```mermaid
flowchart LR
 UI[MVVM: usuario y estado] --> D[Dominio: pairing, autorización, TransferCoordinator]
 N[UDP / QR no confiables] --> UI
 HTTPS[HTTPS / TLS adapter] --> G[Identity + Trust gate]
 G --> D
 D --> P[Persistence port]
 D --> F[File storage port]
 G --> K[Key storage port]
 P --> DB[(SQLite)]
 F --> OS[Adaptadores Android y Windows]
 K --> OS
```

*Nota.* Elaboración propia. Security gates y estados deben ser comprobables y fallar cerrados. No aceptar rutas sensibles fuera del coordinador ni confiar en estado de UI.

### A.24. Recomendación para ADR-06 y respuestas solicitadas

1. **Estrategia:** C, primera candidata (mTLS + credencial por instalación + confianza local verificada OOB).
2. **Por qué:** prueba de posesión bilateral en protocolo estándar, menor necesidad de diseñar autenticación propia, referencia real en BEP.
3. **Cumplimiento:** potencialmente compatible con SDD v1.0 (RF-06/07/26 y RNF-07); no acreditado sin contratos y pruebas de las puertas.
4. **Garantías esperadas:** confidencialidad e integridad en tránsito y autenticación de claves esperadas; autorización separada y PFS según handshake.
5. **Riesgos restantes:** bootstrap, error humano, clave extraíble, revocación, metadata observable, DoS, peers maliciosos, fallos persistencia.
6. **Bibliotecas:** `dart:io`, `crypto`, almacenamiento seguro y generación X.509 revisados; QR/archivos/persistencia según tabla 8. Ninguna dependencia nueva aprobada.
7. **Verificado documentalmente:** APIs de TLS, solicitud/exigencia de certificados según clase, acceso a DER/peer, TLS mínimo, WAL/FULL, Keystore/DPAPI.
8. **Prototipos:** P1–P6 de A.26; no se ejecutaron.
9. **TLS básico inicial:** conservar solo como fixture/banco aislado con certificados preconfiados y datos sintéticos, no rama de seguridad de producción.
10. **Implementación definitiva:** tras gates, construir C desde el inicio del primer flujo de integración real, evitar rehacer autorización después.
11. **Emparejamiento:** OOB bilateral (dos QR o comparación de referencias completas por canal independiente), con prueba de posesión. Confirmar UX y alcance SDD.
12. **IP:** localizador mutable; identidad por credencial verificada. Resolver nombre lógico SAN estable o adaptador de pinning estricto, según prueba.
13. **Manifiesto:** canal autenticado + digest congelado asociado a consentimiento y sesión; firma adicional solo si uso fuera de canal o B la requiere.
14. **Claves:** protección en reposo mediante SO; preferir no exportables cuando sea viable, no fingir que Dart bytes logra eso. Aprobación explícita de riesgo RAM si se usa envoltura.
15. **Plataformas:** adaptadores específicos para Keystore/DPAPI/CNG, SAF/Windows files y QR; interoperabilidad pendiente.
16. **Complejidad:** generación/validación X.509, bootstrap, política de rotación, estado y pruebas negativas; B requiere además perfil HTTP y anti-relay.
17. **ADR-06:** conservar la etapa unilateral exclusivamente de pruebas y evaluar el mecanismo definitivo condicionado por gates; aclarar TLS 1.3, identidad, primer contacto, revocación y clave, fallback B revisado, no downgrade.
18. **api.md:** versionado y esquemas, puerta auth por endpoint, bootstrap sin datos sensibles, errores genéricos, límites/cuerpos, digest/canonicalización, token/peer binding, idempotencia, offsets, ACK, cancelación, recuperación, expiración, no redirects ni early data, reglas de confianza y errores de revocación. Definir rutas tras revisar contratos existentes.
19. **arquitectura.md:** registrar opciones y consecuencias, DFD, puertos y adaptadores, límites de confianza y comportamiento fail-closed; no modificar ahora.
20. **SDD:** no se propone relajar requisitos; exige protección de claves (sin imponer no exportabilidad), QR con huella y verificación bilateral independiente, validación de nombres y recuperación segura. Revisar cualquier ampliación técnica antes de aprobarla. Si los prototipos muestran incompatibilidad, presentar cambio formal para aprobación humana antes de alterar SDD.

Texto sugerido para ADR-06 (no aplicar): estado propuesto; contexto P2P offline; decisión tentativa TLS 1.3 mTLS y confianza OOB; consecuencias protección sin CA central, gestión de certificados y pruebas de bootstrap; aceptación solo si V01–V04, V05, V07 y V14 pasan; plan alterno B requiere revisión de protocolo y mismas garantías. Prohibir fallback inseguro silencioso. No adoptar Noise standalone.

### A.25. Riesgos y limitaciones de la investigación

En el informe original no se leyó SDD, arquitectura actual ni BDD. En la integración sí se consultaron las copias disponibles de SDD v1.0, BDD y AGENTS.md; la discrepancia de alcance sobre recuperación queda resuelta por la SDD. No se accedió a la arquitectura completa ni al repositorio vigente. No se verificó rama, commits, estado Git ni existencia del archivo previo; se entrega copia descargable. No se ejecutó Flutter, prototipos, generación de claves, instalación ni pruebas. La API online puede no corresponder al SDK fijado. Se consultaron secciones relevantes, no íntegramente cada estándar largo; no se verificó cada erratum. No se logró auditoría completa de licencias, SDK mínimos, repositorios, transitivas, versiones nativas y avisos de paquetes, ni revisión sistemática de libros/artículos. La ficha de NIST no sustituye al texto completo. La captura del artículo PDF USENIX no se pudo abrir aunque texto de introducción y ficha estuvieron accesibles. Acceso a NIST SP 800-207 y 800-218 e Invent KDE falló; no se utilizan como fundamento. No se encontró confirmación de exporter Dart, perfil RFC 9421 o PAKE listo para ambas plataformas. Se verificaron estándares y avisos seleccionados, no ausencia de vulnerabilidades. Los pesos, arquitectura de seguridad, UX y controles son propuestas del investigador no aprobadas. No se identificó contradicción normativa TLS: RFC 8446 y 9846 son sucesión temporal; el default Dart 1.2 frente al requisito propuesto 1.3 es diferencia de configuración, no contradicción entre estándares. KDE presenta ambigüedad de soporte Windows; Syncthing diferencia ejemplo histórico de versión actual.

### A.26. Preguntas pendientes y prototipos mínimos

| Prototipo futuro | Pregunta crítica | Criterio para seguir |
|---|---|---|
| P1. mTLS en `dart:io` | ¿Hoja propia es aceptable con confianza exclusiva? ¿`listenOn` conserva cert? | Ambos sentidos A/W, cert ausente/incorrecto rechazado, TLS 1.3 |
| P2. Identidad antes de HTTP | ¿Nombre estable SAN + resolución controlada o pin estricto en mismo socket? | Cambio de IP válido, peer distinto/CA ajena/expirado falla antes de metadatos; sin preflight separado |
| P3. Bootstrap OOB | ¿Se establecen ambas referencias sin abrir acceso sensible? | QR 120 s, replay y sustitución fallan; ambos lados confirman, rollback/revocación correctos |
| P4. Key storage | ¿Dart puede usar claves no exportables? Si no, ¿envoltura cumple protección de claves y política a ratificar? | Evidencia de almacenamiento y backup; revisión explícita de política; sin claves reales ni logs |
| P5. Alternativa B | ¿Biblioteca RFC 9421, binding/anti-relay y autenticación previa viables? | Revisión de perfil, negativa relay/replay y mismo requisito bilateral; solo si C falla o coste resulta excesivo |
| P6. Persistencia/archivos | ¿SQLite corregido y publicación segura por plataforma? | V11–V13, motor nativo comprobado y reconciliación sin sobrescritura |

*Nota.* Tabla 17. Prototipos no ejecutados. Preguntas para humano: ¿qué nivel de protección de clave se exige exactamente?, ¿se admite ampliar QR de descubrimiento para pairing o debe haber flujo independiente?, ¿qué política de nombre estable y expiración de certificado se aprueba?, ¿se tolera cifrado de parciales solo del SO?, ¿qué restricciones de firewall y red son parte de MVP?, ¿se prioriza B si C requiere adaptación nativa extensa? Contrastar cada pregunta con documentos reales antes de ejecutar.

### A.27. Conclusiones y registro propuesto de bitácora

La seguridad de LocalDrop debe centrarse en identidad autenticada, confianza fuera de banda, autorización independiente, estado recuperable y validación de todas las entradas. C es la candidata con menor superficie de autenticación propia en condiciones favorables, no decisión cerrada. La prueba crítica es unir mTLS, X.509 independiente de IP y protección de claves en las plataformas reales. Si no se alcanza, evaluar B sin sacrificar garantías. Los hallazgos sobre TLS actualizado, validación tardía y SQLite justifican investigación aplicada futura con pruebas, no solo descripción teórica.

**Entrada propuesta para `docs/bitacora_ia.md` (no escrita):**

- Fecha 2026-12-07; herramienta ChatGPT, investigación documental. Delegado: comparación, modelo de amenazas, revisión de fuentes y propuestas de tests. Verificado por herramienta: documentos disponibles, contratos API, RFC y avisos seleccionados. Revisión humana pendiente; no hubo modificaciones del repo ni ejecución de tests.
- Hallazgos críticos: (i) asumir que `bindSecure` exige cert sería incorrecto; (ii) inspección de certificado en respuesta puede ocurrir demasiado tarde; (iii) un pin calculado de un anuncio no confiable no demuestra identidad; (iv) usar RFC 8446 como vigente ignoraría RFC 9846; (v) asumir que FULL garantiza atomicidad DB+archivo o que WAL no tiene defectos sería incorrecto. Son riesgos/afirmaciones descartadas durante análisis, **no errores observados en código del agente ni tres incidentes reales acreditados**.
- Incertidumbres: documentos faltantes, perfiles de certificados, APIs exporter/almacenamiento, licencias y avisos pendientes; ninguna aprobación humana. Próximo paso: revisión del informe y, solo después de autorización, prototipos y registro de resultados reales.

**Estado final Git:** repositorio no disponible en el entorno. Rama `planificacion_de_proyecto`, cambios preexistentes y estado final no verificables. No se ejecutaron comandos que alteren Git, commits, push, merge, instalaciones ni compilación. Se creó únicamente este Markdown en el entorno de entrega. Si el destino local ya existe, no sobrescribir: revisar y comparar primero.

### A.28. Referencias bibliográficas (APA 7)

Se emplean localizadores RFC y URLs originales verificadas, no DOI inferidos. En documentación mutable sin fecha de publicación confirmada se usa s. f. y fecha de recuperación. Para las fichas de paquetes, las URLs y versiones individuales se detallan en tabla 8 y se agrupan como registro consultado, no como cita de software instalado. Esta bibliografía es preliminar en el sentido de que no certifica una revisión completa de todos los errata y metadatos de cada paquete.

Android Developers. (s. f.-a). *Access documents and other files from shared storage*. Recuperado el 7 de diciembre de 2026, de https://developer.android.com/training/data-storage/shared/documents-files

Android Developers. (s. f.-b). *Android Keystore system*. Recuperado el 7 de diciembre de 2026, de https://developer.android.com/privacy-and-security/keystore

Aviram, N. (2026, julio). *Deprecating obsolete key exchange methods in TLS 1.2 and DTLS 1.2* (RFC 10015). RFC Editor. https://www.rfc-editor.org/info/rfc10015/

Backman, A. (Ed.), Richer, J. (Ed.), & Sporny, M. (2024, febrero). *HTTP message signatures* (RFC 9421). RFC Editor. https://www.rfc-editor.org/info/rfc9421/

Campbell, B., Bradley, J., Sakimura, N., & Lodderstedt, T. (2020, febrero). *OAuth 2.0 mutual-TLS client authentication and certificate-bound access tokens* (RFC 8705). RFC Editor. https://www.rfc-editor.org/info/rfc8705/

Dart. (s. f.). *dart:io library: API reference* (documentación visible Dart 3.14.2). Recuperado el 7 de diciembre de 2026, de https://api.dart.dev/dart-io/ (localizadores exactos en tabla 7; también https://api.dart.dev/dart-io/RandomAccessFile/flush.html y https://api.dart.dev/dart-io/TlsProtocolVersion-class.html).

Dart SDK. (2026, 23 de febrero). *Zip slip in Dart Pub package extraction* (GHSA-q739-79rh-vmvp). GitHub. https://github.com/dart-lang/sdk/security/advisories/GHSA-q739-79rh-vmvp

Gollakota, S., Ahmed, N., Zeldovich, N., & Katabi, D. (2011). Secure in-band wireless pairing. En *20th USENIX Security Symposium (USENIX Security 11)*. USENIX Association. https://www.usenix.org/conference/usenix-security-11/secure-band-wireless-pairing (PDF: https://static.usenix.org/event/sec11/tech/full_papers/Gollakota.pdf).

KDE. (s. f.). *KDE Connect* [Repositorio de código, README]. GitHub. Recuperado el 7 de diciembre de 2026, de https://github.com/KDE/kdeconnect-kde

Ladd, W. (2023, septiembre). *SPAKE2, a password-authenticated key exchange* (RFC 9382). RFC Editor. https://www.rfc-editor.org/info/rfc9382/

LocalDrop. (s. f.). *LocalDrop — Transferencia de archivos mediante redes locales* [Propuesta de proyecto no publicada; copia disponible en archivos del usuario].

LocalSend. (s. f.). *The LocalSend REST API* [Especificación del protocolo v2.0]. GitHub. Recuperado el 7 de diciembre de 2026, de https://github.com/localsend/protocol

Microsoft. (s. f.-a). *CryptProtectData function (dpapi.h)*. Microsoft Learn. Recuperado el 7 de diciembre de 2026, de https://learn.microsoft.com/en-us/windows/win32/api/dpapi/nf-dpapi-cryptprotectdata

Microsoft. (s. f.-b). *MoveFileExW function (winbase.h)*. Microsoft Learn. Recuperado el 7 de diciembre de 2026, de https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-movefileexw

Microsoft. (s. f.-c). *Naming files, paths, and namespaces*. Microsoft Learn. Recuperado el 7 de diciembre de 2026, de https://learn.microsoft.com/en-us/windows/win32/fileio/naming-a-file

Microsoft. (s. f.-d). *Microsoft Threat Modeling Tool threats*. Microsoft Learn. Recuperado el 7 de diciembre de 2026, de https://learn.microsoft.com/en-us/azure/security/develop/threat-modeling-tool-threats

Model Context Protocol. (2026). *Security best practices* (documentación 2026-07-28). Recuperado el 7 de diciembre de 2026, de https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/security_best_practices

National Institute of Standards and Technology. (2015, agosto). *Secure hash standard (SHS)* (FIPS PUB 180-4) [Ficha oficial; no se consultó texto completo]. https://csrc.nist.gov/pubs/fips/180-4/upd1/final

OSV. (s. f.). *Open Source Vulnerabilities*. Recuperado el 7 de diciembre de 2026, de https://osv.dev/

OWASP GenAI Security Project. (2025). *LLM01:2025 prompt injection*. https://genai.owasp.org/llmrisk/llm01-prompt-injection/

PairDrop. (s. f.). *PairDrop: Transfer files cross-platform. No setup, no signup* [Repositorio de código, README]. GitHub. Recuperado el 7 de diciembre de 2026, de https://github.com/schlagmichdoch/PairDrop

Perrin, T. (2018, 11 de julio). *The Noise Protocol Framework* (revisión 34). https://noiseprotocol.org/noise.html

Pub.dev. (s. f.). *Package repository* [Fichas de paquetes listadas en tabla 8, URLs individuales]. Recuperado el 7 de diciembre de 2026, de https://pub.dev/

Rescorla, E. (2018, agosto). *The Transport Layer Security (TLS) protocol version 1.3* (RFC 8446) [Obsoleto; antecedente histórico]. RFC Editor. https://www.rfc-editor.org/info/rfc8446/

Rescorla, E. (2026, julio). *The Transport Layer Security (TLS) protocol version 1.3* (RFC 9846). RFC Editor. https://www.rfc-editor.org/info/rfc9846/

Rundgren, A., Jordan, B., & Erdtman, S. (2020, junio). *JSON canonicalization scheme (JCS)* (RFC 8785). RFC Editor. https://www.rfc-editor.org/info/rfc8785/

Saint-Andre, P., & Salz, R. (2023, noviembre). *Service identity in TLS* (RFC 9525). RFC Editor. https://www.rfc-editor.org/info/rfc9525/

Salz, R., & Aviram, N. (2026, julio). *New protocols using TLS must require TLS 1.3* (RFC 9852). RFC Editor. https://www.rfc-editor.org/info/rfc9852/

Sheffer, Y., Saint-Andre, P., & Fossati, T. (2022, noviembre). *Recommendations for secure use of Transport Layer Security (TLS) and Datagram Transport Layer Security (DTLS)* (RFC 9325). RFC Editor. https://www.rfc-editor.org/info/rfc9325/

SQLite. (s. f.-a). *PRAGMA statements: synchronous*. Recuperado el 7 de diciembre de 2026, de https://sqlite.org/pragma.html#pragma_synchronous

SQLite. (s. f.-b). *Write-ahead logging*. Recuperado el 7 de diciembre de 2026, de https://sqlite.org/wal.html

Syncthing. (s. f.-a). *Block Exchange Protocol v1*. Recuperado el 7 de diciembre de 2026, de https://docs.syncthing.net/specs/bep-v1.html

Syncthing. (s. f.-b). *Understanding device IDs*. Recuperado el 7 de diciembre de 2026, de https://docs.syncthing.net/dev/device-ids.html

Taubert, T., & Wood, C. A. (2023, septiembre). *SPAKE2+, an augmented password-authenticated key exchange (PAKE) protocol* (RFC 9383). RFC Editor. https://www.rfc-editor.org/info/rfc9383/

Vega Sánchez, J. D. (2026). *Proyecto final: Desarrollo de una aplicación con ingeniería agentic: del requisito a la entrega, verificado y seguro* [Documento de indicaciones, semestre 2026-10]. Universidad San Francisco de Quito.

Whited, S. (2022, julio). *Channel bindings for TLS 1.3* (RFC 9266). RFC Editor. https://www.rfc-editor.org/info/rfc9266/

### A.29. Registro de verificación de fuentes y revisión crítica

**Tabla 18. Evidencia bibliográfica (consulta 7-12-2026).**

| ID | Fuente | Tipo | Sección consultada | Afirmación respaldada | Acceso | Límite |
|---|---|---|---|---|---|---|
| F01 | Vega Sánchez 2026 | Guía académica | pp. 1–7 | Núcleo, seguridad, investigación y evidencia | Texto completo | No contiene SDD LocalDrop |
| F02 | LocalDrop propuesta | Documento interno | §§1–6 | LAN, TLS, plataformas, alcance inicial | Texto completo | Rama/versión desconocida |
| F03 | RFC 8446 | Estándar histórico | Estado y metadatos | Obsoleto por 9846 | Sección relevante | No guía vigente |
| F04 | RFC 9846 | Estándar | Handshake, §8, apéndice F.5, estado | TLS 1.3 y replay | Secciones relevantes | No auditoría de implementación ni todos errata |
| F05 | RFC 9325 | BCP | Estado y actualizaciones | BCP 195 actualizado | Sección relevante | Revisión integral pendiente |
| F06 | RFC 9852 | BCP | §4 y metadatos | TLS 1.3 por defecto en protocolos nuevos | Sección relevante | No demuestra SDK |
| F07 | RFC 10015 | Estándar | Metadatos/alcance | Deprecación de acuerdos obsoletos TLS 1.2 | Acceso parcial | No perfil completo 1.2 |
| F08 | RFC 9525 | Estándar | §§4–6, 7.4 | DNS/IP SAN y validación | Sección relevante | No pinning específico Dart |
| F09 | RFC 8705 | Estándar OAuth | Resumen, alcance §2 | Concepto mTLS PKI/autofirmado | Acceso parcial | No se adopta OAuth; detalle implementación pendiente |
| F10 | RFC 9421 | Estándar | Título, §7.2.2 | Firmas HTTP y replay | Sección relevante | Perfil B no verificado |
| F11 | RFC 8785 | RFC informativo | §3.2.3 | Canonicalización y orden | Sección relevante | Implementación Dart pendiente |
| F12 | RFC 9266 | Estándar | §§2,4,4.1 | Exporter y limitaciones | Sección relevante | API Dart NV |
| F13 | RFC 9382, RFC 9383 | RFC informativos | Identificación, alcance | PAKE/SPAKE2 y SPAKE2+ | Acceso parcial | No análisis formal ni biblioteca aprobada |
| F14 | Noise rev. 34 | Especificación | Índice, identificación y patrones | Marco alternativo | Acceso parcial | No prueba de implementación ni reemplazo TLS |
| F15 | Dart API (tabla 7) | Documentación oficial | Firmas, propiedades, clases | Capacidades/limitaciones API | Documentación oficial | Versión local desconocida |
| F16 | Android Developers SAF | Documentación oficial | Introducción y alcance | Acceso vía proveedor API 19+ | Documentación oficial | No prueba proveedor local ni durabilidad |
| F17 | Android Developers Keystore | Documentación oficial | Descripción y propiedades de seguridad | Clave no exportable | Documentación oficial | No integración Dart demostrada |
| F18 | Microsoft DPAPI | Documentación oficial | Descripción | Protección por usuario/máquina | Documentación oficial | Backend plugin NV |
| F19 | Microsoft Naming Files | Documentación oficial | Nombres y paths | Restricciones Windows | Documentación oficial | Casos TOCTOU deben probarse |
| F20 | Microsoft MoveFileExW | Documentación oficial | Descripción y opciones | Movimiento y restricciones | Documentación oficial | Durabilidad/atomicidad P |
| F21 | Microsoft Threat Modeling Tool | Documentación oficial | Descripción de amenazas | STRIDE como referencia metodológica | Documentación oficial | Riesgo propio no estadístico |
| F22 | SQLite PRAGMA | Documentación oficial | synchronous, WAL | FULL y límites durabilidad | Documentación oficial | Motor local NV |
| F23 | SQLite WAL | Documentación oficial | §11 y contexto WAL | WAL-reset y correcciones | Documentación oficial | Versión empaquetada NV |
| F24 | OWASP LLM01 | Guía técnica | Definición y alcance | Prompt injection | Documentación oficial | No eficacia experimental de controles propios |
| F25 | MCP Security Best Practices | Documentación oficial | Ataques/mitigaciones, índice | Confused deputy, permisos | Documentación oficial | Configuración local NV |
| F26 | LocalSend protocol | Repositorio oficial | §§2–4 | Fingerprint, multicast, REST | Documentación consultada | No código ni licencia verificada |
| F27 | Syncthing BEP | Especificación oficial | Transport and Authentication | TLS 1.3, identidad por certificado | Documentación oficial | No inspección de código |
| F28 | Syncthing Device IDs | Documentación oficial | Keys | Claves y Device ID | Documentación oficial | Ejemplo histórico no perfil actual |
| F29 | KDE Connect | README oficial | Arquitectura, plataformas | TLS/pairing/JSON | Documentación consultada | Soporte Windows ambiguo, sin tag |
| F30 | PairDrop | README oficial | Tecnologías, licencia | WebRTC, WebSockets, Node, GPL-3.0 | Documentación consultada | No análisis de seguridad de código |
| F31 | Pub.dev fichas de tabla 8 | Registro | Readme/Metadata/plataformas | Existencia/versiones declaradas | Documentación consultada | Licencias y avisos individuales pendientes |
| F32 | OSV | Base oficial | Portada | Recurso de consulta | Documentación consultada | No escaneo por paquete |
| F33 | Dart SDK GHSA | Aviso oficial | Afectadas/corregidas/impacto | Zip slip anterior a 3.11/3.41 | Sección relevante | No afecta necesariamente a repo |
| F34 | NIST FIPS 180-4 | Ficha de estándar | Metadatos/nota revisión | SHS 2015, revisión anunciada | Acceso parcial | PDF íntegro y revisión posterior NV |
| F35 | Gollakota et al. 2011 | Artículo revisado por pares | Ficha, abstract e introducción del PDF | DH sin autenticación vulnerable a MITM; OOB | Acceso parcial | No evaluación completa; captura PDF falló |

*Nota.* Se agrupó la documentación Dart y las fichas Pub por familia con localizadores individuales en tablas 7 y 8. No se declaran consultadas íntegramente fuentes solo parcialmente accesibles. Accesos fallidos: NIST SP 800-207, SP 800-218, Invent KDE y una ruta no canónica de `TlsProtocolVersion` (corregida usando documentación de clase). `HttpServer.listenOn` ruta directa falló, pero constructor aparece en documentación de clase. No se logró determinar repositorio/commit de LocalDrop ni encontrar evidencia suficiente para RFC 9421/PAKE listo para Flutter y las dos plataformas. No se realizó una búsqueda exhaustiva en IEEE, ACM, Springer o catálogos de libros; no se inventan referencias académicas. Sin contradicción experimental porque no hubo experimentación.

#### Control final y decisión humana

Se revisaron las fórmulas de la matriz mediante cálculo aritmético reproducible; se corrigieron puntuaciones intermedias que no coincidían con los pesos antes de entregar. Se revisó que las referencias citadas se correspondan con fuentes abiertas y que la distinción D/I/P sea explícita. Los diagramas son Mermaid conceptual, no capturas de implementación. La revisión de formato APA y de metadatos bibliográficos es parcial donde la fuente no muestra fechas/autor exactos; no se afirma auditoría exhaustiva. La principal vulnerabilidad de la propia recomendación es que C parece más simple solo si los mecanismos nativos de Dart cumplen los requisitos; el análisis de sensibilidad deja abierta B. El próximo paso requiere aprobación humana, arquitectura auditada y contratos revisados. **No cerrar ADR-06 ni aplicar cambios de arquitectura o seguridad sin revisión.**
