# Informe posterior de arquitectura v0.4

**Fecha** 07-12-2026\
**Rama** `planificacion_de_proyecto`\
**Estado** revisión humana pendiente

## Cambios respecto de v0.3

| Área | v0.3 | v0.4 |
| --- | --- | --- |
| Red | Ciclo de vida del HTTPS ambiguo frente al primer contacto. | Arranque reconciliado, listener en reposo y anuncio condicionado al endpoint operativo. El HTTP directo y el control independiente quedan como invariantes. |
| Exclusión | Coordinador por proceso y descarte de eventos tardíos. | Instancia primaria por instalación, adquisición indivisible y barrera de efectos, con liberación idempotente tras cierre o drenaje. |
| Consentimiento y recuperación | El protocolo durable detallaba a partir del bloque. | Consentimiento persistido antes de comunicarlo, contexto desde offset cero y reconciliación de aceptación incierta sin reutilizar permiso. |
| Guardado y confirmación | Journal de tres fases con punto decisivo aún abierto. | Invariantes de propiedad, staging protegido, no reemplazo, resultado indeterminado conservador y orden de cancelación/publicación. Evidencia retenida tras el fin local y el borrado de historial. |
| Capacidad y fuentes | Revalidación y cuotas propuestas sin separar todos los recursos. | Reservas de contexto, parcial, staging y persistencia por rol. Revisión de fuente estable, opción de snapshot acotado y reselección verificada. |
| Seguridad y plataforma | Banco aislado por intención de diseño. Mínimos ratificados con scaffolding heredado. | Composiciones de ensayo/release separadas, artefacto sujeto a prueba negativa. Tarea futura de minSdk 29, targetSdk explícito y Windows x64. |
| Tiempo | Vencimiento persistente y nueva suspensión efectiva con criterio técnico abierto. | Vencimiento conocido y evidencia temporal por época. El manejo del corte no observado y del retroceso queda sujeto a aprobación cuando afecte al plazo observable. |

## Validación semántica de los diagramas

Mermaid 11.16.0 aceptó los ocho bloques y rechazó el control de sintaxis inválida. Se contrastó cada diagrama con el texto y la SDD. [Resultado reproducible](resultado-validacion.json)

| Bloque y líneas de v0.4 | Revisión |
| --- | --- |
| Topología, 59–68 | Ambos listeners están operativos en reposo y los dos pares pueden iniciar. Las flechas de UDP y HTTPS significan comunicación, y §6.6 ordena propiedad, identidad, SQLite, reconciliación y endpoint antes de anunciar. |
| Capas, 87–102 | Presentación depende de aplicación y esta de dominio/puertos. La implementación de interfaces y el cableado de composición están diferenciados. |
| Componentes, 136–154 | Flechas sólidas etiquetadas expresan interacción. El camino de red separa contacto inicial y solicitudes autenticadas. El único coordinador concede turno y delega persistencia, archivos y recuperación. |
| Descubrimiento y confianza, 199–212 | UDP/IP/QR proporcionan un candidato LAN. La ruta pública de primer contacto y la confirmación humana preceden a la ruta sensible. La validación bilateral precede al manifiesto y el consentimiento al contenido. |
| Transferencia, 309–336 | Ambos roles adquieren turno. La aceptación deja contexto durable en offset cero. El archivo contiene su propio bucle de bloques, con commit antes del ACK y confirmación antes del siguiente archivo. El caso vacío conserva la finalización sin bloque. |
| Estados, 372–415 | Entrada receptora y emisor FIFO, transiciones mostradas compatibles con SDD §9.1, y reanudación por rol. La rama sin retransmisión actualiza el resultado conocido del emisor. La tabla normativa rige las transiciones omitidas. |
| Recuperación, 423–448 | La petición del receptor carece de efecto sobre la FIFO. El emisor actúa manualmente, ambos lados adquieren turno, hay consentimiento nuevo y los offsets verificados incluyen cero. La rama de evidencia puede completar sin carga. |
| Datos, 464–529 | ID interno y unicidades compuestas se explican en el texto. Los marcadores y el historial dependen de operación, con historial borrable. Confirmación y cancelación sobreviven según su vigencia. |

## Trazabilidad y cálculos

Se contrastaron los **102 identificadores** de la SDD con la matriz BDD archivada y la matriz v0.4, incluidas sus líneas. Se contabilizaron **121 definiciones**, **35 esquemas**, **130 filas de ejemplos** y **216 casos concretos con nombres únicos**. Los hashes de SDD/BDD coinciden con el registro original de compilación Cucumber 43.0.0 y Messages 35.0.0. RNF-11 y RNF-12 se asignan a arquitectura, código y pruebas. El resto de identificadores tiene etiquetas BDD. Los 102 tienen mecanismo o evidencia futura en la [matriz de trazabilidad](matriz-trazabilidad.md).

Para un lote con hasta diez archivos no vacíos, la suma de los techos de bloques se acota por el techo del total dividido por el bloque más nueve. Los ejemplos alcanzables y las cantidades de hashes figuran en el resultado reproducible. A 2 MiB, 500 MiB da **250 bloques** y un lote límite da **521**. Los hashes de bloque ocupan hasta **16 672 bytes binarios** por lote y **16 992** al sumar diez hashes completos. Las cotas comparativas son **1 033** bloques a 1 MiB y **265** a 4 MiB. Se comprobaron los bordes de longitud y el offset de **367 001 600 bytes**, equivalente a 175 bloques de 2 MiB. El benchmark y la memoria efectiva permanecen pendientes.

## ADR y coherencia con la SDD

| ADR | Estado v0.4 | Revisión |
| --- | --- | --- |
| 01 | Ratificado | HTTPS embebido en P2P, con listener previo al contacto. |
| 02 | Ratificado | MVVM, dominio puro y puertos/adaptadores. Se detallan responsabilidades. |
| 03 | Ratificado | ChangeNotifier y Streams. Se precisa el control de buffers. |
| 04 | Ratificado | Broadcast UDP periódico. Se anuncia un endpoint operativo. |
| 05 | Ratificado | HTTPS binario por bloque y REST/JSON de control. |
| 06 | Parcial | Banco TLS separado. mTLS de producción sigue siendo requisito y bloqueo de integración. |
| 07 | Ratificado | Coordinador único, FIFO y estados explícitos, con propiedad y barreras de efectos. |
| 08 | Ratificado | Streams, 2 MiB y un bloque lógico en vuelo. |
| 09 | Ratificado | Drift sobre SQLite, WAL/FULL, persistencia de bytes anterior a checkpoint/ACK. |
| 10 | Ratificado | Journal y confirmaciones idempotentes, con comprobación nativa pendiente. |
| 11 | Ratificado | SAF y archivos Windows con capacidades verificadas por adaptador. |
| 12 | Ratificado | Android 10 API 29 y Windows 11 x64. Tarea futura en el entorno de la aplicación. |
| 13 | Ratificado | Codex, MCP, Skills y agentes fuera del runtime. |

El contraste de las correcciones con la SDD conservó los límites, la autenticación bilateral, el orden FIFO, el consentimiento nuevo, el guardado con integridad y el inicio manual de las continuaciones. El reloj incierto permanece como decisión explícita pendiente. No se observaron contradicciones nuevas en los mecanismos revisados. La comprobación es documental. La [matriz de cierre](matriz-cierre.md) conserva el estado de los 15 hallazgos.

## Riesgos y comprobaciones futuras

Primero validar TLS bilateral y protección de claves. Después probar publicación exclusiva y reconciliable por destino, durabilidad de archivos y de SQLite con el motor efectivo, y reservas ante disco lleno. Seguir con intercalaciones, dos instancias, cancelación desconectada, pérdida de ACK, suspensión desde offset cero y reapertura. Completar con interoperabilidad Android API 29 y Windows x64, LAN sin acceso a Internet, QR offline, revisión de licencias y transitivas y medición de buffers y memoria. [Decisiones pendientes y contratos](decisiones-pendientes.md)

Fuentes técnicas de la revisión incluyen las secciones R28–R37 del [documento de arquitectura](../../docs/arquitectura.md), con referencias primarias sobre flush, WAL, reloj, exclusión nativa, publicación, TLS, routeo HTTP y streams. La realización de los ensayos requiere una fase posterior. La v0.4 queda en revisión humana.
