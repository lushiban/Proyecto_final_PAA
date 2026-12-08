# Matriz de cierre de hallazgos

**Revisión** 07-12-2026 · Arquitectura v0.4 en revisión humana.

- **Resuelto documentalmente** aplica a un mecanismo o invariante ya descritos. Su comprobación en código y plataformas sigue pendiente.
- **Atendido mediante una tarea futura de implementación** aplica al ajuste explícitamente programado en el scaffolding.
- **Parcialmente resuelto** conserva una parte abierta del mecanismo.
- **Pendiente de investigación** conserva una alternativa que requiere prueba técnica para decidir.
- **Pendiente de aprobación humana** conserva una decisión que puede modificar el resultado observable.

| ID | Gravedad inicial | Estado | Evidencia v0.4 | Pendiente concreto |
| --- | --- | --- | --- | --- |
| ARQ-01 | Alta | Parcialmente resuelto | §9.4. Fases, prueba de propiedad, staging protegido, colisiones, punto decisivo y reconciliación conservadora. | Elegir y demostrar la identidad durable del objeto, recuperación de huérfanos y operación exclusiva en cada destino admitido. |
| ARQ-02 | Alta | Resuelto documentalmente | §7.3 y §9.2–9.3. Consentimiento durable antes de comunicar, offset cero y tratamiento de respuesta perdida. | Definir mensajes y probar los cierres antes y después de la aceptación. |
| ARQ-03 | Alta | Resuelto documentalmente | §8.4 y §9.2. Dos resultados locales, evidencia autónoma y reconciliación sin carga. | Precisar intercambio y retención en API, comprobar último ACK perdido y borrado de historial. |
| ARQ-04 | Alta | Resuelto documentalmente | §8.1, §9.3 y §9.4. Autorización de efectos por generación, commit condicionado, drenaje y orden entre cancelación y publicación. | Probar intercalaciones y desconexiones. |
| ARQ-05 | Alta | Resuelto documentalmente | §6.6 y §8.1. Propiedad previa a SQLite/listeners, segunda apertura y recuperación de instancia. | Seleccionar mecanismo nativo, probar doble apertura y muerte abrupta. |
| ARQ-06 | Alta | Resuelto documentalmente | §3.1 y §6.6. Listener en reposo, arranque reconciliado, bind antes de anunciar y ciclo de red/visibilidad. | Verificar las superficies del servidor en estado real. |
| ARQ-07 | Alta | Pendiente de aprobación humana | §9.6. Suspensión conocida, anclaje monotónico/civil, tratamiento de incertidumbre y alternativa conservadora. | Aprobar política para muerte abrupta o reloj alterado después de examinar cuánto afecta al plazo observable. |
| ARQ-08 | Alta | Pendiente de investigación | §9.6. Contexto, parciales, espacio físico, staging, margen de persistencia y reconciliación separados por rol. | Dimensionar y verificar reserva física y commits con disco lleno. La estrategia sigue como candidata. |
| ARQ-09 | Alta | Resuelto documentalmente | §7.1 y §9.5. Contenido revisado, capacidad de estabilidad, relectura o snapshot acotado y reselección. | Probar proveedores y fallos concretos, incluidas fuentes remotas, modificadas o sin seek. |
| ARQ-10 | Media | Resuelto documentalmente | §6.2 y §6.5. HTTP directo, redirección desactivada, revalidación LAN y de confianza, y control separado. | Contratos API/seguridad e integración de red. |
| ARQ-11 | Media | Resuelto documentalmente | §4 y §8.4. Petición del receptor autenticada, con acción posterior del emisor para encolar. | Definir comunicación y tratamiento del emisor no disponible. |
| ARQ-12 | Media | Resuelto documentalmente | §6.4 y §13.2. Entrada y grafo propios del banco, exclusión del release y prueba negativa. | Inspección futura del artefacto. ADR-06 sigue parcial por mTLS definitivo. |
| ARQ-13 | Media | Resuelto documentalmente | §9.2. Claves por identidades y lote, digest inmutable, evidencia retenida fuera de historial. | Esquema físico, restricciones y reglas concretas de retención. |
| ARQ-14 | Media | Atendido mediante una tarea futura de implementación | §11.1. Fijar y verificar API 29 y x64, con objetivo Android independiente. | Configurar en implementación, verificar plugins, permisos y artefactos. |
| ARQ-15 | Baja | Resuelto documentalmente | §3.1, §3.3, §4, §6.3, §7.3, §8.3–8.4 y §9.2. Ocho diagramas parseados y revisados semánticamente. | Contrastar los diagramas con los contratos y el código cuando existan. |

Balance **11 resueltos documentalmente, 1 atendido con tarea futura, 1 parcial, 1 pendiente de investigación y 1 pendiente de aprobación humana**. Véanse la [arquitectura](../../docs/arquitectura.md), las [decisiones pendientes](decisiones-pendientes.md) y el [resultado de validación](resultado-validacion.json).

## Actualización v0.5 · 07-12-2026

La política D recibió aprobación humana como mecanismo de diseño. ARQ-07 se cierra documentalmente en arquitectura. La excepción de plazo, la retención indeterminada y las pruebas técnicas siguen abiertas con controles explícitos.

| Hallazgo | Estado v0.5 | Evidencia o condición pendiente |
| --- | --- | --- |
| ARQ-01 | Parcialmente resuelto | §9.4. Demostrar identificación durable y publicación exclusiva por destino. |
| ARQ-02 | Resuelto documentalmente | §7.3 y §9.2. Offset cero incluye su evidencia inicial de actividad. |
| ARQ-03 | Resuelto documentalmente | §8.4 y §9.2. Reconciliación sin carga y sin plazo nuevo. |
| ARQ-04 | Resuelto documentalmente | §8.1 y §9.7. La guarda transaccional también protege la evidencia temporal. |
| ARQ-05 | Resuelto documentalmente | §6.6 y §8.1. Instancia primaria y reconciliación al iniciar. |
| ARQ-06 | Resuelto documentalmente | §6.6. La evaluación temporal precede a admitir continuaciones. |
| ARQ-07 | Resuelto documentalmente | §9.7. Política D aprobada, con reloj, heartbeat, caducidad local y datos conceptuales. Excepciones normativas y verificación técnica pendientes. |
| ARQ-08 | Pendiente de investigación | §9.6–9.7. Dimensionar reserva para estado de cierre, checkpoint y evidencia bajo presión de almacenamiento. |
| ARQ-09 | Resuelto documentalmente | §9.5. Fuente revisada y estable, con validación incremental. |
| ARQ-10 | Resuelto documentalmente | §6.5. Transporte directo y control que progresa durante carga. |
| ARQ-11 | Resuelto documentalmente | §8.4. Solicitud manual desde receptor sin encolar automáticamente. |
| ARQ-12 | Resuelto documentalmente | §6.4. Banco separado. El backend bilateral de producción sigue pendiente. |
| ARQ-13 | Resuelto documentalmente | §9.2. La evidencia temporal y los marcadores pertenecen al contexto, fuera del historial borrable. |
| ARQ-14 | Atendido mediante una tarea futura de implementación | §11.1. Fijar minSdk 29 y comprobar Android y Windows x64. |
| ARQ-15 | Resuelto documentalmente | Ocho diagramas revalidados. Actualización en componentes, transferencia, estados, recuperación y modelo de datos. |

Balance v0.5: **12 resueltos documentalmente, 1 parcial, 1 en investigación y 1 atendido mediante tarea futura**. Los [cambios normativos propuestos](arq-07-propuesta-sdd.md) permanecen fuera de la SDD y el BDD vigentes.

## Ratificación v1.0 · 07-12-2026

La SDD v1.1 incorpora las dos excepciones aprobadas de ARQ-07. La arquitectura queda ratificada documentalmente. El estado de implementación y validación técnica se mantiene pendiente.

| Hallazgo | Estado en v1.0 | Pendiente o alcance del cierre |
| --- | --- | --- |
| ARQ-01 | Parcialmente resuelto | Demostrar identificación durable y publicación exclusiva por destino admitido. |
| ARQ-02 | Resuelto documentalmente | Contexto y evidencia inicial desde offset cero. |
| ARQ-03 | Resuelto documentalmente | Reconciliación de confirmación sin retransmitir ni abrir otro plazo. |
| ARQ-04 | Resuelto documentalmente | Barreras por generación, incluidas las muestras tardías. |
| ARQ-05 | Resuelto documentalmente | Propiedad de instancia y reconciliación tras muerte. |
| ARQ-06 | Resuelto documentalmente | HTTPS disponible en reposo tras reconciliar. |
| ARQ-07 | Cerrado documental y normativamente | Política D simplificada, vencimiento estimado, retención y validación local en UTC. Heartbeat, fallos y reloj por comprobar técnicamente. |
| ARQ-08 | Pendiente de investigación | Probar reservas y persistencia al agotarse el espacio. |
| ARQ-09 | Resuelto documentalmente | Capacidad de fuente estable, revalidación y reselección. |
| ARQ-10 | Resuelto documentalmente | HTTPS directo y control durante carga. |
| ARQ-11 | Resuelto documentalmente | Solicitud de reanudación desde receptor sin encolar automáticamente. |
| ARQ-12 | Resuelto documentalmente | Banco provisional separado. ADR-06 sigue parcial. |
| ARQ-13 | Resuelto documentalmente | Identificadores y evidencia fuera del historial borrable. |
| ARQ-14 | Atendido mediante tarea futura | Configurar y verificar Android minSdk 29 y Windows 11 x64. |
| ARQ-15 | Resuelto documentalmente | Ocho diagramas y cotejo semántico actualizados. |

Balance: **12 con cierre documental, incluido ARQ-07, 1 parcial, 1 en investigación y 1 atendido mediante tarea futura**. Véanse las [condiciones del MVP](cierre-v1.0.md).
