# LocalDrop — Plan técnico de implementación (SDD)

**Versión:** 0.2 ratificada en G0 · **Fecha:** 07/12/2026\
**Destino:** `spec/plan.md`\
**Estado:** G0 ratificada y publicada. G1 autorizada el 07/12/2026 (Ecuador) para infraestructura inicial y CI/CD de INC-01.\
**Rama G0:** `planificacion_de_proyecto`. **Rama de trabajo INC-01:** `chore/ci-infrastructure`.\
**Base normativa:** SDD v1.3, BDD vigente, arquitectura v1.2, API v1.1 y seguridad v1.0.

## 1. Propósito y estrategia

Convertir la especificación de LocalDrop en incrementos pequeños, integrables y verificables. El producto final debe transferir archivos directamente Android ↔ Windows en una LAN IPv4 sin Internet ni servidor central, con identidad bilateral, consentimiento, integridad, persistencia, FIFO y recuperación manual. El plan no redefine el MVP ni reemplaza los contratos de arquitectura, API o seguridad. [El backlog](tasks.md) desglosa los 16 incrementos en 89 tareas y registra sus dependencias, oráculos y puertas.

La estrategia propuesta es **incremental por cortes verticales**, con pruebas primero, integración continua temprana y prototipos técnicos aislados para los riesgos más altos. Se construye primero un flujo completo con un archivo sintético, sin degradar las garantías de seguridad del flujo real, y se extiende a lotes, FIFO y recuperación. Los incrementos intermedios no constituyen el MVP aprobado. No se declaran completos requisitos que solo tengan cobertura parcial.

Prioridad: cerrar contratos y comprobar viabilidad de identidad/TLS, almacenamiento y durabilidad antes de depender de ellos; obtener pronto un flujo real; completar todos los criterios AC-01–AC-22; verificar las herramientas de desarrollo y producir evidencias académicas durante el trabajo, no únicamente al final.

## 2. Fuentes, estado inicial y autoridad

| Fuente del repositorio | Estado de partida del plan | Papel |
| --- | --- | --- |
| `spec/spec.md` | v1.3 aprobada | Alcance y comportamiento normativo. |
| `spec/escenarios.feature` | 143 definiciones, 272 casos compilados y 175 filas de Examples | Oráculos, no pruebas ejecutadas. |
| `docs/propuesta.md` | Alineada con SDD y ratificada en G0 | Motivación y alcance resumido. |
| `docs/arquitectura.md` | v1.2; diseño ratificado; ADR-06 abierto técnicamente | Decisiones de diseño. |
| `AGENTS.md` | Sincronizado con la línea base documental ratificada | Permisos, flujo de trabajo y reglas del agente. |
| `docs/investigacion.md` | Metodología sincronizada; resultados pendientes | INV-01–04. |
| `docs/mcp.md` | v0.2; diseño funcional ratificado | Cinco herramientas Python, stdio y lectura exclusiva. |
| `.agents/skills/localdrop-protocol-verification/SKILL.md`, `docs/agent_skill.md` | Diseño sincronizado y SKILL.md v0.1 localizado; activación y mejora por comprobar | Bloque avanzado y comparación con/sin Skill. |
| `docs/api.md`, `docs/seguridad.md` | v1.1 y v1.0 ratificadas documentalmente | Contratos obligatorios; pruebas técnicas pendientes. |
| `Proyecto_Final.pdf` | Guía académica, §§4–11 | Requisitos del proceso, entrega y defensa. |

La integración cotejó las trece copias contra el checkout, los cierres previos, el README, el SKILL.md efectivo y el PDF académico. El 1 MiB que la SDD registra como candidato corresponde a la etapa anterior al diseño; el bloque lógico definitivo es 2 MiB según ADR-08 y API §9.2. [Informe G0](../evidencias/planificacion/informe-integracion-g0.md).

El entorno Flutter inicial ya existe bajo `Aplicacion/local_drop/`. Según registros previos, Flutter 3.47.1 / Dart 3.13.1 y comprobaciones del proyecto base se reportaron correctamente; no se han reejecutado en este plan ni prueban funcionalidad de LocalDrop. Verificar versiones efectivas, dispositivos y permisos en la fase autorizada.

## 3. Restricciones técnicas y decisiones

Mantener las decisiones ratificadas documentalmente, sujetas a prueba de viabilidad, sin introducir nuevos ADR mediante este plan:

| Área | Base de diseño |
| --- | --- |
| Plataformas | Flutter; Android 10/API 29+ y Windows 11 x64; ambos emisores/receptores, primer plano. |
| Capas | MVVM, dominio Dart puro, puertos y adaptadores; ChangeNotifier y Streams; composición e inyección explícitas. |
| Red | P2P, servidor HTTPS embebido por dispositivo, UDP Broadcast periódico, IPv4/puerto y QR. REST/JSON para control y cuerpo binario para bloques. |
| Datos | Drift/SQLite, WAL + FULL; archivos y parciales en sistema de archivos, no BLOB. |
| Transferencia | Bloques lógicos de 2 MiB (2 097 152 B), último de longitud real; SHA-256 por bloque y archivo; envío secuencial, memoria acotada. |
| Coordinación | Un coordinador y máquina de estados, una operación activa por equipo, FIFO local, eventos tardíos invalidados. |
| Recuperación | Bytes verificados y flush antes de commit de checkpoint y ACK; offset validado receptor; journal de publicación sin reemplazo y reconciliación. |
| Archivos | SAF Android y adaptador Windows; permisos mínimos, temporales privados, publicación segura. |
| Seguridad | TLS 1.3/mTLS, X.509 P-256 de 365 días, pin DER completo, OOB bilateral, ALPN P/T sin fallback, gate T `GET /v1/trust/confirm` → 204 en el mismo socket; consentimiento S independiente. Keystore/AES-GCM y DPAPI; revocación y expiración. ADR-06 abierto técnicamente; banco unilateral solo aislado autorizado, nunca en release. |
| Herramientas agentic | Codex, MCP Python local stdio solo lectura de evidencias sintéticas y Skill de verificación, fuera del runtime. |

Límites: 0–500 MiB/archivo, 1–10 archivos/1 GiB por lote, 10 pendientes más activo, 10 suspendidos/1 GiB parcial, nombre 1024 B UTF-8, QR y P 120 s independientes, UDP 45454/HTTPS 45455 por defecto, anuncio 3 s, apertura 5 s incluyendo gate T, S* 30 s, conciliación terminal 24 h desde commit R. RN-16: 24 h exactas o estimadas, retención privada bajo cuotas si indeterminada. Marcadores anticipados 10/128 sin liberación insegura; cancelación conocida independiente. Consultar API §§13–14 y seguridad; bloque ratificado 2 MiB. No modificar límites ni elegir dependencias sin revisión.

## 4. Puertas de autorización y viabilidad

**G0 aprobada y publicada. G1 aprobada por el usuario el 07/12/2026 (Ecuador), limitada a INC-01. G2–G5 pendientes de sus dependencias, pruebas y decisiones humanas.** [Acta G0](../evidencias/planificacion/aprobacion-g0.md) · [Acta G1](../evidencias/ci/TASK-01-01/acta-g1.md).

| Puerta | Requisitos para cerrarla | Si no se alcanza |
| --- | --- | --- |
| G0 — Línea base documental | Cotejar cierres ya ratificados, sincronizar documentos derivados, comprobar plan/tareas, cobertura y dependencias, aprobar humanamente. | Mantener planificación. |
| G1 — Habilitación de desarrollo | Autorizar cambio de fase en AGENTS.md, ramas y permisos acotados, entorno local, CI inicial y prototipos necesarios. Aprobar dependencias antes de instalarlas. | No ejecutar Flutter, instalación, código ni workflows de forma unilateral. |
| G2 — Viabilidad crítica | Evidencia preliminar eliminatoria de SP-01–05 y SPK-SEC-01–06 aplicables antes de integración: bootstrap/mTLS, ALPN/gate, pairing y claves, control/recursos, expiración/revocación, publicación y durabilidad. Revisar adaptadores y aprobar integración dependiente. ADR-06 solo se cierra técnicamente con toda evidencia, incluida SPK-SEC-07 en candidato/release. | Bloquear integración dependiente; nunca degradar seguridad. |
| G3 — Primer corte vertical | Flujo de un archivo sintético Android↔Windows con confianza bilateral y consentimiento, tamaño/hash y guardado independiente, pruebas automáticas pertinentes y CI verde. | Corregir el flujo antes de ampliar; loopback no acredita interoperabilidad física. |
| G4 — MVP verificable | Completar AC-01–22 y RNF, pruebas negativas, integración física, operación offline, cobertura y revisión humana; no dejar requisitos obligatorios sin verificar. | Reportar brechas y riesgos; no declarar MVP terminado. |
| G5 — Entrega académica | MCP utilizado y cinco tools verificadas, Skill activado y mejora demostrada, investigación aplicada, evidencias/bitácora, revisión/CI, documentación y candidato a release aprobados; publicación autorizada y comprobación posterior para cerrar INC-15. | Registrar resultados reales y corregir o re-evaluar; no afirmar cumplimiento sin evidencia. |

G0 no exige repetir las auditorías ya cerradas. G2 permite integrar sobre contratos ratificados cuando se demuestran las garantías críticas del adaptador; no equivale al cierre técnico completo de ADR-06, que incluye validaciones finales de plataforma y release. La autorización G1 vigente cubre INC-01. El trabajo de otros incrementos requiere ampliación expresa de alcance y sus puertas aplicables. G3 puede solaparse con verificadores independientes. Las excepciones requieren autorización.

## 5. Incrementos y dependencias

INC-00 queda cerrado documentalmente. INC-01 está autorizado con permisos específicos para acciones sensibles. INC-02–15 esperan autorización y dependencias. Las pruebas descritas son resultados esperados. Los IDs INC no sustituyen los IDs SDD. Dependencias indican condiciones mínimas de inicio; las pruebas, documentación, revisión y CI se realizan de forma transversal.

| ID | Incremento | Depende de | Resultado verificable y trazabilidad principal |
| --- | --- | --- | --- |
| INC-00 | Cierre de planificación | — | G0: auditoría y contratos, plan/tareas revisados, matriz de riesgos y pendientes. |
| INC-01 | Base de desarrollo y CI | INC-00, G1 | Reutilizar proyecto Flutter, checks reproducibles, rama protegida, PR real, compilación APK y Windows en runners adecuados; RNF-11/12. |
| INC-02 | Pruebas de viabilidad críticas | INC-00, INC-01 (entorno habilitado) | Ensayos aislados TLS, claves, SAF/Windows, SQLite/journal; informe de evidencia y G2. RF-06/07/16/27, RNF-07/10/14. |
| INC-03 | Dominio y puertos | INC-00, INC-01 | Validación de lotes, nombres, offsets, estados, métricas y reglas puras; contratos mínimos para los puertos. RF-08/13/24/27, RNF-03/11/12. |
| INC-04 | Persistencia, identidad local y archivos | INC-03; gates de INC-02 aplicables | Configuración e historial, identidad persistente, repositorios, temporales y publicación segura. AC-01/08; base AC-07/19. |
| INC-05 | Transporte seguro y emparejamiento manual | INC-03/04, G2 de TLS | HTTPS, identidad bilateral, confianza persistente y conexión manual; rechazo antes de datos sensibles. AC-02/03 parciales. |
| INC-06 | Primer corte vertical de transferencia | INC-04/05, G2 | Selección de un archivo, turno único, consentimiento, streams, hashes de bloques/archivo, checkpoint durable, journal y confirmación; vista mínima. G3; AC-04/05/07/10/11 parciales. |
| INC-07 | Lotes y coordinación FIFO | INC-06 | Manifiesto múltiple, confirmación por archivo, cola de 10, ocupado y reintento, cancelación, límites y métricas de bytes. AC-04/05/06/07/13/14. |
| INC-08 | Pausa, recuperación y reconciliación | INC-07 | Suspensión, nuevo consentimiento, checkpoint, pérdida de ACK, cuotas, vencimiento, cierre y recuperación; AC-06/12/16–22. |
| INC-09 | Descubrimiento UDP y QR | INC-05 (puede avanzar en paralelo con INC-07/08) | Broadcast, expiración, QR 120 s, generación/lectura en plataformas, alternativas y disponibilidad. AC-02/15. |
| INC-10 | Interfaz, diagnóstico e historial completos | INC-06; cierre tras INC-07/08/09 | Ocho vistas SDD, navegación adaptable, acciones por estado, diagnóstico y accesibilidad; AC-01/08/09, RNF-09. |
| INC-11 | MCP de diagnóstico independiente | INC-01; API/esquemas pertinentes aprobados; cierre con INC-08/10 | Cinco herramientas, tests MCPT-01–14 y llamadas Codex con evidencias reales; MCPT-15 se verifica sobre el candidato a release en INC-14/15; ningún acceso al runtime. |
| INC-12 | Agent Skill y evaluación | INC-11; oráculos y fixtures congelados | Activación explícita/implícita y comparación con/sin Skill con mismo MCP; casos SE-01–10. |
| INC-13 | Investigación aplicada | INC-02 (INV-04), INC-06 (instrumentación), INC-08 (recuperación), INC-11 (verificación) | INV-01 principal, INV-02/03 complementarias, INV-04 viabilidad; datos originales, análisis, commits/PRs, límites. |
| INC-14 | Integración y validación del MVP | INC-07/08/09/10 | G4: AC-01–22, seguridad, pruebas físicas A↔W, offline, cobertura y defectos corregidos. |
| INC-15 | Entrega, release y defensa | INC-11/12/13/14 | G5: release v1.0, APK, Windows, documentación, licencia/créditos, demo y plan B. |

```mermaid
flowchart TD
  A[INC-00 Cierre documental] --> B[INC-01 CI y entorno]
  B --> C[INC-02 Viabilidad]
  B --> D[INC-03 Dominio]
  C --> E[INC-04 Datos y archivos]
  D --> E
  E --> F[INC-05 Transporte seguro]
  C --> F
  F --> G[INC-06 Primer corte vertical]
  G --> H[INC-07 Lotes y FIFO]
  H --> I[INC-08 Recuperacion]
  F --> J[INC-09 UDP y QR]
  G --> K[INC-10 UI e historial]
  I --> K
  J --> K
  B --> L[INC-11 MCP]
  I --> L
  K --> L
  L --> M[INC-12 Skill]
  C --> N[INC-13 Investigacion]
  G --> N
  I --> N
  L --> N
  K --> O[INC-14 Validacion MVP]
  O --> P[INC-15 Entrega]
  M --> P
  N --> P
```

El diagrama representa dependencias de cierre y no todas las posibilidades de solapamiento. Las decisiones de ejecución, cambios de rama y asignaciones se confirman con el equipo.

## 6. Contenido de los incrementos y criterios de salida

### INC-00 — Cierre documental (completado)

- Cotejar informes de cierre de arquitectura, API y seguridad y conservar sus evidencias; no repetir auditorías generales.
- Verificar contratos ratificados API v1.1 y seguridad v1.0 (19 rutas, 38 CT y 40 ST), ALPN/gate T y pendientes técnicos. No aprobar por anticipado viabilidad.
- Alinear propuesta con recuperación obligatoria y límites si todavía presenta alcance antiguo; no modificar la SDD sin aprobación formal. Resolver contradicciones concretas de estados, eventos concurrentes, vencimientos y publicación antes de implementar cada contrato.
- Revisar el plan y el backlog existente; reconciliar índice BDD, dependencias, pruebas y trazabilidad. Aprobación humana G0 y ruta Git de transición; conservar evidencias.
- Salida registrada: G0 aprobado y publicado. INC-01 se desarrolla en una rama separada conforme a la autorización G1.

### INC-01 — Base técnica y automatización temprana

- Registrar la autorización G1 limitada a infraestructura inicial y CI/CD en AGENTS.md. Inspeccionar rama, árbol, índice, workflow y configuración reales. Preservar el proyecto Flutter existente; verificar SDK, licencias, capacidad Windows/Android y disponibilidad de equipos. No crear segunda app.
- Para la primera CI usar el esqueleto, test y lockfile actuales. Verificar versiones de herramientas. Las capas, los fixtures nuevos y los cambios de dependencias esperan su autorización correspondiente.
- Preparar análisis, formato, pruebas, cobertura y APK en Ubuntu. Preparar compilación Windows en runner Windows con SDK y Visual Studio compatibles. Desde la incorporación de Python, añadir checks de MCP independientes. Usar permisos mínimos, sin secretos en logs y sin ejecutar código no confiable con credenciales privilegiadas. Artefactos y cobertura con retención acordada. Las pruebas físicas se registran aparte.
- Configurar protección de `main` y checks requeridos por autorización humana; no afirmar que están activos hasta inspeccionar settings y PR real. Si la protección depende del acceso/plan del repo, escalar al responsable, no simularla. Integrar documentación por PR y CI verde conforme a la política acordada, sin push directo.
- Salida: primer PR con CI ejecutada y evidencias; comandos locales y builds reales registrados (o bloqueo preciso de entorno, no falso verde). Verificación temprana de ambos destinos y reproducción desde checkout limpio.

### INC-02 — Spikes de viabilidad (aislados)

Un spike es una prueba técnica aislada, no código de producción. Usar fixtures, red autorizada y permisos aprobados; guardar informe, versiones, controles negativos y decisión. Los siete SPK-SEC del [plan de pruebas vigente](../evidencias/seguridad/spikes-adr06-v1.0.md) se integran en SP-01–05 y validaciones posteriores; ver la correspondencia de spikes en este incremento.

| Spike | Pregunta y comprobación | Condición de aceptación / salida |
| --- | --- | --- |
| SP-01 TLS bilateral | Bootstrap sin DER previo en ambos roles, perfil X.509, TLS 1.3/mTLS, ALPN P/T y gate T en socket efectivo, sin 0-RTT/tickets; presión de conexiones y control independiente. | Evidencia positiva/negativa en SDK y ambos sistemas; si Dart no cumple, probar backend mantenido/nativo sin alterar perfil. SPK-SEC-01/02/05. |
| SP-02 Bootstrap y claves | OOB bilateral, QR–intento, commits separados, consulta residual P, inicios cruzados, Keystore/AES-GCM, DPAPI, revocación y expiración. | Rechazo de identidades inválidas, sin permisos migrados, asimetrías sin falso T; protección real en reposo. SPK-SEC-03/04/06. |
| SP-03 Archivos Android/Windows | SAF URI, permisos persistibles, seek o alternativa secuencial; destino no sobrescrito, propiedad del archivo publicado, enlaces/reparse points, otro volumen. | Demostrar almacenamiento privado y publicación/reconciliación sin sobrescritura ni duplicado; documentar limitaciones del proveedor y adaptar estrategia antes de integrarla. |
| SP-04 Durabilidad | Motor SQLite efectivo, PRAGMA por conexión, versión corregida frente a avisos conocidos, write/flush/commit/ACK, cierre en puntos de fallo, journal y carrera cancelación/publicación. | Recuperación coherente o invalidación segura; no ACK prematuro, no publicar parcial, no borrar archivo ajeno; distinguir cierre de proceso de fallo de energía. |
| SP-05 Red y ciclo de vida | UDP en LAN, binding interfaz, permisos y firewall acotados, offline, cierre y cambio de IP; medir alcance y limitaciones. | Conectividad bidireccional real en LAN compatible y diagnósticos; no desactivar protecciones ni asumir que IP manual supera aislamiento. |

SP-01/02 y SP-03/04 bloquean integración dependiente. SP-05 comprueba LAN, dispositivos, QR y presión de recursos con SP-01. G2 requiere los resultados críticos; SPK-SEC-07 se comprueba sobre producto y release, no bloquea la construcción del candidato por circularidad. Banco TLS unilateral solo aislado y autorizado, nunca acredita AC-03/RNF-07. Cambios de ADR/contrato requieren aprobación.

### Correspondencia de spikes y fases

| Spike de seguridad | Tarea de viabilidad / implementación | Evidencia final |
| --- | --- | --- |
| SPK-SEC-01 | TASK-02-01, TASK-05-01 | TASK-14-01/02 |
| SPK-SEC-02 | TASK-02-01, TASK-05-01 | TASK-14-02 |
| SPK-SEC-03 | TASK-02-02, TASK-05-02, TASK-09-03 | TASK-14-02 |
| SPK-SEC-04 | TASK-02-02, TASK-04-02 | TASK-14-02 |
| SPK-SEC-05 | TASK-02-01/05, TASK-08-07/09, TASK-09-04 | TASK-14-02 |
| SPK-SEC-06 | TASK-02-02, TASK-05-03, TASK-08-09 | TASK-14-02 |
| SPK-SEC-07 | TASK-14-01/04 | TASK-15-05 |

ARQ-01 → TASK-02-03/04 y TASK-04-06; ARQ-08 → TASK-02-04, TASK-08-07/09; ARQ-14 → TASK-01-02/05 y TASK-02-05, validación final INC-14. Los IDs completos y criterios eliminatorios de seguridad prevalecen sobre este resumen. G2 es una puerta de admisión técnica, no cierre anticipado de pruebas de release.

### INC-03 — Dominio y contratos internos

- Modelar identidad/peer, lote, archivo, manifiesto, checkpoint, sesión/consentimiento, estados y errores según contratos vigentes; usar identificadores y tipos explícitos, no DTO de red como autoridad de dominio. Reloj, IDs, fuentes, red y persistencia mediante puertos; introducirlos según necesidad, sin abstraer todo de antemano.
- TDD para tamaños exactos/+1, archivo vacío, lote 0/11, sumas y hashes, offsets alineados con longitud final, nombres, transiciones terminales, cuotas, cálculo de progreso y métricas. Separar hash de forma válida de evidencia de integridad; preservar reglas de confianza, consentimiento y no duplicación.
- Diseñar coordinación central de eventos/turno, generaciones de sesión e invariantes; probar con dobles controlados sin I/O largo en la sección serializada. Una sola cola y máquina de estados. Si falta semántica de estado aprobada, no inventarla.
- Salida: dominio Dart puro y pruebas unitarias, contratos revisados y ningún import de UI/Drift/red en dominio. Todavía no acredita envío real.

### INC-04 — Datos, identidad local y almacenamiento

- Crear esquema Drift y repositorios a partir de SDD §11; persistir configuración, confianza, historial, lote, archivo, checkpoint y marcadores/journal. No BLOB de archivos ni claves privadas en tablas ordinarias. Versionar migraciones con pruebas; registrar WAL/FULL efectivos y versión real de SQLite; aislamiento adecuado del executor y recursos.
- Crear identidad persistente con protección según seguridad aprobada, nombre editable y visibilidad persistente. Preparar adaptadores de fuentes/recepción; gestionar URI/permiso revocado, reselección idéntica, destino privado, cuota y publicación exclusiva, incluyendo journal y reconciliación. No confirmar archivo antes de guardado y registro duradero comprobable.
- Pruebas: reinicio de identidad y configuración, migraciones, fallos de escritura, mismo nombre, nombres Unicode y reservados, ausencia de permisos y espacio, no acceso fuera de destino, conservación de archivos confirmados. Verificar SP-03/04 antes de usar adaptadores en el flujo real.
- Salida: persistencia y almacenamiento utilizables, evidencia de recuperación local de inconsistencias, base AC-01/08. La interfaz completa de historial se cierra más adelante.

### INC-05 — Contacto manual y transporte autenticado

- Implementar servidor HTTPS embebido y cliente, lifecycle en primer plano, conexión manual IPv4/puerto y negociación de versión, identidad remota verificada antes de datos sensibles, emparejamiento bilateral OOB y confianza persistente. Desconocidos solo acceden al bootstrap limitado; IP y nombre no son credenciales.
- Implementar perfil ratificado tras SP-01/02, P inmutable y T nuevo; verificar gate 204 completo antes de datos sensibles. Revocación solo sin operación activa, invalidación durable de generación; expiración corta admisión y salidas, drena efectos ya admitidos y conserva confirmados. Completar pruebas de efectos con INC-08/14.
- TDD y pruebas de integración: identidad desconocida, discrepante, expirada/inválida según perfil, IP cambiante, permisos y datos sensibles no enviados, timeout de conexión y versionado. Probar ambos sentidos reales, además del loopback.
- Salida: contacto manual y confianza bilateral demostrables. AC-03 se cierra con pruebas de revocación/recuperación en INC-08/14, no solo con TLS.

### INC-06 — Primer corte vertical real

- Construir un flujo delgado de un archivo: elegir fuente, escoger peer emparejado, preparar manifiesto por streams, reservar turno y capacidad, solicitar consentimiento completo y esperar aceptación. Enviar por HTTPS bloques binarios de 2 MiB; verificar cada bloque, escribir/flush, commit de checkpoint y ACK. Validar tamaño/SHA-256 final, publicar sin reemplazo, persistir confirmación, informar historial y liberar recursos. Incluir archivo vacío y último bloque corto.
- Integrar ViewModels y vistas mínimas de configuración, conexión, selección, solicitud entrante y progreso/resultado. No duplicar estado de dominio en widgets. Incluir rechazo, expiración, ocupado, fallo de integridad y cancelación básica según contrato. Un módulo aún sin recuperación completa no puede declarar cerrado RF-26/27 o todos los estados de error.
- Pruebas: flujo automatizado con endpoints controlados y almacenamiento de prueba; además ejecución física Android→Windows y Windows→Android con hash independiente y LAN offline. Mantener el núcleo de coordinación, persistencia y seguridad desde este primer corte para reducir retrabajo.
- Salida G3: transferencia íntegra real de un archivo, evidencia y CI verde. Es una demostración incremental, no el MVP, no omite la obligación posterior de lotes, QR, recuperación y todos los límites.

### INC-07 — Lotes múltiples y FIFO

- Extender el manifiesto inmutable a 1–10 archivos y 1 GiB; selección y revalidación al tomar turno, secuencia estricta, solo aceptar/rechazar lote completo, confirmación por archivo antes del siguiente. Preparación y lectura acotadas sin cargar el lote entero.
- Completar coordinador único de entrada/salida: reserva del turno y cuota, cola local de 10, sin conexiones/permiso/plazos por lote en espera, ocupado sin cola remota, cabeza espera reintento manual o cancelación, ningún adelantamiento. Cerrar recursos antes de liberar turno. Probar solicitudes cruzadas y callbacks tardíos; política exacta de arbitraje entrada/cola debe estar aprobada.
- Progreso ponderado por bytes, para lote de cero bytes por confirmados; métricas reales sin velocidad/ETA inventados. Fallo en segundo archivo conserva primero, impide tercero; cancelar no borra confirmados. No iniciar otro archivo tras ACK final perdido sin reconciliación (INC-08).
- Salida: AC-04/05/07/13/14 con evidencia de FIFO, límites, fallo parcial y pruebas de secuencia; AC-06/12 aún se completan con recuperación.

### INC-08 — Pausa, reanudación, cancelación y reconciliación

- Implementar suspensión por cualquiera de los extremos y pérdida de red/inactividad/cierre, distinguir de cancelación terminal; conservar únicamente prefijo durable válido, truncar cola no confirmada, liberar turno y persistir vencimiento. No restaurar cola ordinaria como activa al reiniciar.
- Reanudar manualmente al final de FIFO con misma identidad y manifiesto, fuente íntegra o reselección idéntica, espacio/cuota, checkpoint receptor validado y sesión/consentimiento nuevos; no retransmitir bloques o archivos confirmados y validados. Si el prefijo es corrupto, invalidar todo el parcial de ese archivo, no reparar bloques selectivamente. Si se pierde confirmación, reconciliar journal/evidencia sin duplicados; si no se puede aclarar, conservar estado no confirmada terminal.
- Aplicar RN-16 exacta/estimada/indeterminada, cuota de parciales y misma fecha al restablecer coherencia. Fuentes confirmadas exentas solo con recibo durable verificado; S* 30 s y conciliación terminal 24 h desde commit R. Cancelaciones conocidas aun oculto; anticipadas 10/128, 409 sin liberar barreras, limpiar solo artefactos atribuibles y preservar confirmados.
- Pruebas de fallos: pérdida de ACK de bloque y archivo, cierre entre write/flush/commit/ACK y journal/publicación, Wi-Fi perdido durante segundo archivo, reanudación después de cierre, límites y expiración con reloj controlado, corrupción, offset inválido, identidad revocada, cancelación concurrente. Caso 500 MiB/350 MiB: 175 bloques durables y offset 367 001 600 B, 75 bloques restantes; demostrar con trazas y hash independiente.
- Salida: AC-06/12/16–22 y cierre de pruebas de revocación; no equiparar cierre forzado de app a corte de energía. Verificación física adicional según BDD.

### INC-09 — Descubrimiento y QR

- UDP Broadcast periódico y deduplicación, excluir propio equipo, expiración configurable, disponibilidad visible y persistente, interfaz/red permitida; anuncios sin secretos/metadatos sensibles. Contacto manual permanece como alternativa cuando hay alcance real.
- Generar QR en ambos sistemas, leer cámara Android e imagen en ambos; formato y versión aprobados, IPv4/puerto/identificador/huella, invitación vigente 120 s comprobada por generador, invalidar al desactivar visibilidad; sin links arbitrarios ni confianza/consentimiento implícitos. Lectura desde imagen con límites de recursos y soporte offline, incluso primer uso.
- Pruebas de anuncios duplicados/falsos, cambio IP, objetivo de detección y expiración en LAN medida, QR 119/120/121 s según contrato, identidad discrepante, imagen ilegible, permiso denegado, Windows sin cámara y redes aisladas.
- Salida: AC-02/15, métricas de descubrimiento con condiciones registradas; no prometer velocidad universal.

### INC-10 — Experiencia de usuario y diagnóstico

- Completar las ocho vistas SDD §7: Inicio, Dispositivos, Enviar, Recepción entrante, Transferencias y cola, Historial y detalle, Diagnóstico, Configuración. Adaptar navegación a Android/Windows, preservar un único estado de aplicación, mostrar solicitud entrante en primer plano desde cualquier vista.
- Diferenciar descubierto, emparejado, autorizado, transmitiendo, verificando, suspendido y confirmado; errores, tiempos, ETA cuando hay datos, progreso reajustado al checkpoint, acciones por rol y estado, aviso de expiración. No basarse solo en color, no bloquear interfaz durante hashing/I/O. Abrir archivos por acción del usuario, no ejecutar automáticamente.
- Diagnóstico de conexión sin transferencia; historial persistente y referencias de archivo, eliminar registro terminal sin borrar recibido, exigir cancelar antes de borrar recuperable, mostrar archivo eliminado externamente; preferencias y gestión de confianza.
- Pruebas widget y flujo, accesibilidad básica y navegación, persistencia y estados, disponibilidad de acciones; comprobación manual en ambas plataformas. Salida: AC-01/08/09, RNF-09 y UX de AC restantes.

### INC-11 — MCP de diagnóstico

- Implementar `tools/localdrop_mcp/` conforme a `docs/mcp.md` v0.2, Python, SDK oficial verificado, stdio local y lectura exclusiva de catálogo/artefactos sintéticos. Contratos y política de acceso primero; sin shell, red, escritura, paths arbitrarios ni acceso a BD activa. Entorno aislado, IDs permitidos, rechazar enlaces/rutas peligrosas, presupuestos y respuestas estructuradas.
- Construir `list_test_cases` y `verify_file_integrity` temprano con oráculos independientes; después `validate_manifest` con API aprobada, `inspect_recovery` y `summarize_metrics` con esquemas de evidencia congelados. Hash independiente por streaming. Distinguir PASS, FAIL, INCONCLUSIVE y ERROR; comprobar causalidad, no certificar TLS/durabilidad por logs.
- TDD MCPT-01–14, incluido acceso indebido, límites, instrucciones maliciosas y lectura exclusiva. MCPT-15 se verifica en INC-14/15 sobre el candidato a release. Conectar Codex solo con aprobación y verificar list/call reales con versión, salida y transcript sanitizado. Al menos un caso de aplicación real además de fixtures fabricados para probar el verificador.
- Salida: cinco tools implementadas y verificadas; `docs/mcp.md`, tests, configuración de ejemplo sin rutas reales ni secretos y `evidencias/mcp/`. MCP puede adelantarse por herramientas sin depender de todo el producto; cierre del incremento requiere evidencias reales y MCPT-01–14; el cierre académico completo requiere además MCPT-15 en INC-14/15.

### INC-12 — Agent Skill propio

- Revisar y ratificar `.agents/skills/localdrop-protocol-verification/SKILL.md` y `docs/agent_skill.md`, verificar descubrimiento/compatibilidad en Codex local. No añadir scripts o permisos por defecto. Registrar activación explícita e implícita y casos negativos.
- Comparar mismo modelo, MCP, permisos, SDD/BDD y casos SE-01–10 en sesiones nuevas, con/sin Skill como variable; oráculos y rúbrica aprobados antes de medir. Usar piloto balanceado si recursos limitan el plan de tres repeticiones por caso; no seleccionar después los casos favorables. Medir calidad, falsos PASS, trazabilidad, violaciones y activación; conservar todos los resultados y corregir si no se demuestra mejora.
- Salida: evidencia de uso efectivo y mejora (o resultado negativo registrado y re-evaluación pendiente), `evidencias/skill/`, revisión humana y bitácora. El archivo SKILL.md por sí solo no cumple bloque avanzado.

### INC-13 — Investigación aplicada

- INV-01 (principal): comparar lectura completa solo en banco aislado con tamaños seguros y streams, mismo protocolo, integridad, persistencia y condiciones; medir memoria, tiempo y throughput por dirección. 10/100 MiB según margen de RAM; 500 MiB mediante streams obligatorio, no forzar lectura completa de 500 MiB. No introducir el banco de lectura completa en producción.
- INV-02: comparar 512 KiB, 1, 2 y 4 MiB en banco, con número de bloques/commits y métricas; no negociar tamaño alterno en MVP sin ADR/API revisados. INV-03: comparar reinicio desde cero y recuperación manual desde checkpoint, bytes reenviados, tiempo y coste de reconciliación. INV-04: documentar SP-01–05 y la evidencia crítica de SPK-SEC-01–06 al revisar G2. Incorporar la evidencia del candidato y del artefacto final de SPK-SEC-07 en INC-14/15. Las alternativas históricas no autorizan sustituir mTLS.
- Instrumentar desde INC-06/08, no reconstruir tiempos después. Congelar método, oráculos, versiones, unidades, configuración, repeticiones y exclusiones antes del ensayo. Cinco repeticiones propuestas por configuración, calentamiento excluido, alternar orden, registrar fallos y medir hash independiente. Reducir complementarias o repeticiones de forma justificada y aprobada si faltan recursos, sin reducir pruebas obligatorias del MVP.
- Datos sintéticos grandes fuera de Git; conservar generadores/semillas, datos crudos, métricas, gráficos, resultados, límites y links a commits/PRs en `docs/investigacion.md` y `evidencias/investigacion/`. Diferenciar cálculos teóricos, mediciones y decisiones. Salida: investigación realmente aplicada y verificada; ningún resultado inventado.

### INC-14 — Integración, calidad y seguridad del MVP

- Ejecutar regresión completa, matriz de aceptación de §8, revisión de requisitos y trazabilidad BDD → pruebas. Automatizar al menos un flujo principal extremo a extremo controlado; complementar con los dos sistemas físicos adecuados, direcciones inversas y prueba sin Internet. Mismo SO condicionado a equipos disponibles. Verificar límites de 500 MiB/1 GiB, lotes vacíos, recuperación y fallos; registrar hardware/SDK, versión y condiciones.
- Revisar amenazas y controles, TLS real, permisos, manifiestos/offsets/nombres, cuotas, cancelación, secretos y dependencias directas/transitivas/nativas; conservar fallos y correcciones. Pruebas negativas en entornos autorizados, no atacar redes reales. Revisar código, linter, cobertura (reportar cifra observada, no objetivo inventado), CI y PRs. Construir candidato a release autorizado y comprobar exclusión de adaptadores/credenciales de ensayo y herramientas agentic de producción (MCPT-15), repetir en el artefacto final si cambia.
- Salida G4: evidencia verificable para todos AC y RNF, defectos bloqueantes corregidos. Si falta un dispositivo, ejecución o control, consignarlo como pendiente, no sustituir por mock ni rebajar criterio.

### INC-15 — Entrega y defensa

- Completar README (qué es, modalidad de trabajo, requisitos, ejecución Android/Windows, permisos, red compatible y límites, capturas), propuesta, arquitectura/API/seguridad, investigación, MCP, Skill, retrospectiva, `.env.example`, licencia y créditos. Conservar la verificación pública del repositorio y la declaración de autorización del profesor para la modalidad individual. Registrar aportes y PR del usuario, revisión humana y la revisión externa que solicite el profesor. Bitácora con al menos tres errores reales del agente, detección y corrección comprobables; defectos deliberados de fixtures no cuentan.
- Revisar `main` protegida y CI verde, PRs y aprobación; construir APK instalable y entrega/instrucciones Windows desde revisión final, comprobar que el MCP/Skill y credenciales de laboratorio no formen parte del artefacto (MCPT-15). Registrar versión, commit y hashes de artefactos si se generan. Publicar release/tag v1.0 únicamente con autorización y artefacto comprobado.
- Preparar demo en vivo del flujo principal, pausa/reanudación y diagnóstico, evidencia de MCP/Skill, pipeline y PR real; video de respaldo si falla red. Ensayar explicación y modificación de código, decisiones y límites de acuerdo con la modalidad individual. Salida G5 con checklist real; no prometer aprobación o nota.

## 7. Trabajo paralelo y ruta crítica

Ruta crítica propuesta: INC-00 → INC-01 → (INC-02/03) → INC-04 → INC-05 → INC-06 → INC-07 → INC-08 → INC-10 → INC-14 → INC-15. INC-09 es otra dependencia de cierre de INC-10. INC-11/12/13 también bloquean G5; no son tareas opcionales de última hora.

Con autorización de cada incremento, el plan permite trabajo paralelo en dominio y pruebas de viabilidad, descubrimiento y recuperación, verificadores MCP y motor Dart, e investigación e instrumentación. La autorización actual cubre INC-01. Evitar agentes editando el mismo coordinador, modelo o contrato. Registrar autoría y revisión por tarea, usar ramas pequeñas y dependencias explícitas, y coordinar archivos compartidos antes de editar. El usuario desarrolla y aprueba. La revisión asistida queda identificada como tal. Confirmar con el profesor si exige revisión externa en modalidad individual.

No se fija duración en días ni fechas de defensa sin calendario confirmado y capacidad del equipo. Revisar carga y riesgos al cerrar cada incremento. Si falta tiempo, priorizar el flujo obligatorio, adelantar CI/MCP y reducir experimentos complementarios previa revisión; nunca eliminar requisitos aprobados por decisión del agente. Cualquier reducción del MVP debe seguir cambio formal de alcance con responsable y profesor cuando corresponda.

## 8. Matriz de aceptación (cobertura planificada, no ejecución)

Cada AC remite a la SDD §13 y a escenarios etiquetados. La columna de cierre indica el incremento que completa el comportamiento, además de la validación final INC-14. Los resultados deben enlazar pruebas concretas cuando existan.

| AC | Conducta a comprobar | Incremento de cierre | Evidencia esperada |
| --- | --- | --- | --- |
| AC-01 | Identidad/configuración persistente | INC-10 (base 04) | Unidad, integración, reinicio y UI. |
| AC-02 | UDP, expiración, manual, QR | INC-09 | LAN real, reloj de prueba, UI y negativo. |
| AC-03 | Emparejar, bloquear desconocido/revocado | INC-08 (base 05) | Integración TLS bilateral, revocación y negativos. |
| AC-04 | Lotes múltiples en ambos sentidos, hashes | INC-07 | Flujo automatizado + Android↔Windows físico. |
| AC-05 | Rechazo/expiración sin contenido | INC-07 | Traza de red/control, reloj, estado/turno. |
| AC-06 | Cancelación activa/suspendida y offline | INC-08 | Persistencia, limpieza, rechazo posterior. |
| AC-07 | Corrupción, nombres, permisos, ocupado | INC-08 (base 04/06/07) | Negativos de dominio, red, archivos, estado. |
| AC-08 | Historial, preferencias, reinicio | INC-10 | Persistencia y widget, eliminación segura. |
| AC-09 | Diagnóstico y métricas reales | INC-10 | Valores conocidos, pruebas de UI y mediciones. |
| AC-10 | Flujo sin Internet | INC-14 (primer corte 06) | LAN física, Internet deshabilitado, lote completo. |
| AC-11 | Límites y memoria acotada | INC-14 (base 03/07/13) | Límites exactos y +1, streams 500 MiB, lote 1 GiB, instrumentación. |
| AC-12 | Confirmación perdida, estados coherentes | INC-08 | Inyección de pérdida, reconciliación sin duplicados. |
| AC-13 | FIFO, 10 pendientes, ocupado y cancelación | INC-07 | Unidad del coordinador e integración concurrente. |
| AC-14 | Consentimiento global, fallo parcial, vacíos | INC-07 | Integración de tres archivos y lote vacío de contenido. |
| AC-15 | QR ambas plataformas, 120 s y discrepancias | INC-09 | Cámara Android/imagen A-W, reloj, negativos. |
| AC-16 | Reinicio, no restaurar cola ni enviar solo | INC-08 | Reinicio controlado, historial y recuperación. |
| AC-17 | Pausa y recuperación manual 500/350 MiB | INC-08 | Offset exacto, no reenvío durable, hash final. |
| AC-18 | Wi-Fi perdido en segundo archivo | INC-08 | Ensayo físico, conservar primero y completar pendientes. |
| AC-19 | Cierre ambas apps, checkpoints y reselección | INC-08 | Prueba física, crash injection y fuente idéntica. |
| AC-20 | Fuente/prefijo/identidad/offset/manifiesto inválidos | INC-08 | Negativos sin publicación ni permiso reutilizado. |
| AC-21 | Expiración 24 h, limpieza, no renovar | INC-08 | Reloj controlado y cierre/reapertura. |
| AC-22 | Recuperación + FIFO + cuotas | INC-08 | Concurrencia, 10 contextos, 1 GiB parciales y reserva. |

Cobertura transversal RNF: RNF-01/02 (INC-06/14), RNF-03/04 (03/06/07/08/13/14), RNF-05/06 (05/09 y coordinador 07/08), RNF-07/08 (02/04/05/06/08/09/14), RNF-09 (10/14), RNF-10/14 (04/06/08/14), RNF-11/12 (01/03 y revisión continua), RNF-13 (04/11/14 y proceso). Mantener además trazabilidad HU/RF/RN/FL a través de AC/BDD y tareas. No afirmar que esta tabla certifica cobertura semántica de todos los escenarios; `spec/tasks.md` debe incluir los escenarios concretos afectados y las pruebas correspondientes.

## 9. Estrategia de verificación y TDD

| Nivel | Qué verificar | Entorno |
| --- | --- | --- |
| Unidad | Dominio, validadores, máquina de estados, reloj, métricas, política de acceso MCP. | Dart puro y Python; fixtures pequeños. |
| Integración de componentes | Drift/SQLite, flush/checkpoint, journal, adaptadores, TLS, UDP, parsers y API. | Sandbox/loopback controlado y pruebas de plataforma. |
| Widget/UI | ViewModels, estados, navegación, consentimiento, acciones y errores. | Flutter test, dobles explícitos. |
| Flujo automatizado | Al menos selección/solicitud/aceptación/transmisión/confirmación de un archivo en entorno controlado y extensión a lotes/recuperación. | integration_test o harness aprobado, componentes reales relevantes. |
| Dispositivos | Android↔Windows, offline, pérdida de red, cierre, QR, permisos y memoria. | Equipos o entornos adecuados; registrar alcance real. |
| Seguridad y agentes | Negativos, límites, control de herramientas, MCP y activación/comparación Skill. | LAN/fixtures autorizados, scripts y evidencias aislados. |

Para cambios funcionales: escribir prueba desde criterio de aceptación → ejecutar y observar fallo esperado (RED) → implementar mínimo correcto → GREEN → refactor con pruebas verdes. Si la prueba falla por instalación o fixture roto, no cuenta como RED del comportamiento. Registrar comandos, versiones, salida y commit; no modificar aserciones/skip para conseguir verde. Las auditorías y spikes pueden ser exploratorios: declararlos como tales y convertir conclusiones en pruebas antes de integración. Casos `@dos_dispositivos` necesitan evidencia adicional; `@parametrizable` usa valores aprobados y `@evidencia_complementaria` requiere instrumentación. No contar escenarios compilados como tests ejecutados.

Comandos previstos, **solo después de autorización**, desde `Aplicacion/local_drop/`: `flutter pub get` (si resolución aprobada), `flutter analyze`, `flutter test`, `flutter test --coverage`, `flutter build apk`, `flutter build windows` según plataforma. Formatear Dart y revisar diff. Comandos Python y de dispositivos se fijarán en tareas después de elegir entorno/SDK. No se ejecutan en esta versión del plan.

## 10. Organización Git, CI y revisión humana

La línea base G0 está publicada en `planificacion_de_proyecto`. La infraestructura inicial se prepara en `chore/ci-infrastructure` desde el commit G0. El PR documental y el de infraestructura quedan sujetos a autorización. En implementación, proponer ramas por tarea desde base autorizada y actualizada; integrar por PR a `main` protegida con CI verde y revisión humana. Ejemplos no ejecutables: `feat/domain-validation`, `spike/tls-identity`, `feat/secure-transfer`, `feat/checkpoint-recovery`, `feat/mcp-integrity`. No convertir todos los incrementos en una sola rama larga ni mezclar cambios de auditoría con implementación.

Antes de editar: estado Git y diff inicial, documentos, alcance y pruebas. Después: revisar diff e índice, archivos explícitos, evidencia y comando de verificación. `git add`, commits, push, PR, merge, cambios de settings, tags y publicación requieren autorización conforme a AGENTS.md. Nunca force push, reset destructivo, limpiar cambios ajenos o desactivar controles. Si falla CI, identificar causa y corregir; no hacer merge de un check fallido.

El workflow inicial se amplía con tests de integración/MCP según disponibilidad; build Android y Windows en entornos adecuados. No exigir red física de dos dispositivos en CI hospedada: esa evidencia se obtiene aparte. Los resultados de CI, revisión humana y ejecución local son estados distintos. Mantener permisos mínimos, acciones/dependencias verificadas y protección contra ejecución privilegiada de PRs no confiables.

## 11. Evidencias, documentación y bitácora

| Ruta prevista | Contenido |
| --- | --- |
| `evidencias/bdd/`, `evidencias/arquitectura/` | Evidencias existentes, auditorías y decisiones; preservar sin sobrescribir. |
| `evidencias/viabilidad/` | SP-01–05, entorno, resultados positivos/negativos y ADR revisados. |
| `evidencias/pruebas/` | TDD red/green, integración, matriz AC, logs sanitizados y pruebas físicas. |
| `evidencias/ci/` | Links/IDs de workflow, checks, cobertura, PR y artefactos. |
| `evidencias/seguridad/` | STRIDE, pruebas negativas, revisión de dependencias y secretos. |
| `evidencias/mcp/`, `evidencias/skill/` | MCPT, llamadas reales, activación, evaluación A/B y oráculos. |
| `evidencias/investigacion/` | Método, datos originales, métricas, resultados, gráficos y límites. |
| `evidencias/demo/` | Demo, entorno, evidencia de release y plan B (video o link autorizado). |

Rutas son propuestas salvo las ya existentes. No versionar binarios grandes, datos personales, rutas privadas, tokens, claves, base real o fixtures gigantes; conservar reproducibilidad mediante generadores, metadatos y referencias permitidas. En cada incremento añadir bitácora autorizada: prompt relevante, herramienta/modelo/versiones, decisiones, qué se delegó, verificación del agente y humana, errores reales, corrección y referencias a diff/PR/evidencia. Preservar contenido original. Ningún agente puede inventar tres incidentes ni atribuirse aprobación humana.

Actualizar documentos cuando cambien contratos aprobados; no mantener plan y tareas divergentes de la SDD. Al cerrar un incremento registrar estado, pruebas exactas, ambiente, limitaciones, pendientes y aprobaciones. Si aparece una decisión nueva, registrarla en ADR/API/seguridad según corresponda y revisar pruebas afectadas antes de modificar código.

## 12. Riesgos y mitigación

| Riesgo | Prioridad cualitativa | Prevención y respuesta | Puerta |
| --- | --- | --- | --- |
| R-01 mTLS/ALPN/gate T no viable con Dart | Alta | SP-01/02, backend mantenido/nativo con mismas garantías; no fallback ni sustitución del protocolo sin aprobación. | G2/G4 |
| R-02 SAF y Windows no garantizan publicación/seek/propiedad | Alta | SP-03/04 y adaptadores; limitar ruta a mecanismo comprobado, revisar contrato si necesario. | G2 |
| R-03 Crash entre disco y SQLite/confirmación | Alta | Orden durable, journal, pruebas de puntos de fallo, no éxito falso ni duplicado. | G2/G4 |
| R-04 Carrera FIFO, revocación, cancelación | Alta | Coordinador único, eventos serializados, generación de sesión y tests deterministas. | G3/G4 |
| R-05 Plazo 24 h y permisos de fuente tras reinicio | Alta | Reloj de prueba, política de anomalía, reselección verificada y expiración persistente. | G4 |
| R-06 Red aislada, firewall, permisos o equipo no disponible | Alta | Ensayos autorizados tempranos, LAN alternativa legítima y plan B de demo; reportar brechas físicas. | G2/G4 |
| R-07 Memoria/disco en límites de 500 MiB/1 GiB | Alta | Streams con backpressure, reserva, medir y escalar sintéticos; no provocar OOM. | G4 |
| R-08 Exceso de alcance o escasez de tiempo | Alta | Corte vertical temprano, ramas pequeñas, piloto complementario aprobado, revisar alcance formal si imprescindible. | Todas |
| R-09 Dependencia falsa/incompatible/vulnerable | Alta | Fuentes originales, lockfile, avisos y motor nativo, licencia y aprobación. | G1/G2/G5 |
| R-10 MCP/Skill no añade valor o amplía privilegios | Alta | Verificadores independientes, permisos efectivos, negativos y comparación controlada; iterar si falla. | G5 |
| R-11 Agente debilita pruebas o inventa resultados | Alta | TDD observado, oráculos independientes, revisión humana, bitácora y evidencia negativa. | Todas |
| R-12 CI/protección/release no reproducibles | Alta | INC-01 temprano, runners compatibles, PR real, permisos y artefactos verificados. | G1/G5 |

Prioridades son juicio de diseño, no probabilidades medidas ni resultado de auditoría. El modelo STRIDE detallado y los riesgos residuales se mantienen en seguridad/investigación, no se sustituyen por esta tabla.

## 13. Definición de terminado y estados

Una tarea puede estar: pendiente, autorizada, en progreso, bloqueada, lista para revisión, aprobada/integrada. Para funcionalidad, distinguir además implementada, verificada localmente, verificada en CI y verificada en dispositivos. Una tarea documental no equivale a implementación. Aprobación humana e integración no se infieren del informe del agente.

Cierre de incremento: criterios de salida alcanzados, pruebas pertinentes y fallos negativos observados, diff y trazabilidad revisados, riesgos/limitaciones explícitos, bitácora/evidencia autorizadas y PR revisado con checks aplicables. Si falta prueba obligatoria, queda pendiente/bloqueado; no se considera resuelta por un texto o mock. Cierre del MVP y del proyecto se rige por SDD §15 y guía del curso, incluyendo las verificaciones académicas. G5 aprueba la preparación y publicación del candidato; después de G4 y aprobación humana de G5, publicar y verificar el release real para cerrar INC-15.

## 14. Cierre G0 y próximas acciones

[El backlog v0.2](tasks.md) conserva 89 IDs en 16 incrementos. El índice BDD conserva los primeros 121 IDs por título y añade los 22 de las revisiones posteriores. Los IDs BDD del backlog son localizadores, no etiquetas Gherkin.

1. Conservar [el informe de integración](../evidencias/planificacion/informe-integracion-g0.md) y el acta de TASK-00-06. La preparación del PR documental se registra por separado y se rige por la política Git del repositorio.
2. G1 consta ratificada en TASK-01-01. Completar TASK-01-02 antes de ejecutar el workflow y verificar sus artefactos. Aplicar los checkpoints de revisión independiente, aprobación humana y permisos Git/GitHub.
3. Mantener G2 como autorización de integración dependiente tras las pruebas críticas y completar SPK-SEC-07 en candidato y artefacto final.
