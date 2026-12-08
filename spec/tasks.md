# LocalDrop — Backlog técnico de tareas (SDD / BDD / TDD)

**Versión:** 0.2 ratificada en G0 · **Fecha:** 07/12/2026\
**Destino:** `spec/tasks.md`\
**Estado:** backlog ratificado en G0. El usuario autorizó G1 el 07/12/2026 (Ecuador), limitada a infraestructura inicial y CI/CD de INC-01.\
**Rama G0 publicada:** `planificacion_de_proyecto`. **Rama local INC-01:** `chore/ci-infrastructure`.\
**Origen:** `spec/plan.md` v0.2 ratificado, INC-00–15, G0–G5, SDD v1.3, BDD vigente, arquitectura v1.2, API v1.1 y seguridad v1.0.

## 1. Uso y fuentes

Este backlog descompone los incrementos de `plan.md` en tareas pequeñas con entregables revisables. No sustituye la SDD ni los contratos de arquitectura, API y seguridad. Las tareas son propuestas, no órdenes de ejecución. Consultar `AGENTS.md` antes de actuar. Si hay una discrepancia, detener la tarea afectada, comunicarla y obtener aprobación del cambio correspondiente; no ajustar la SDD para que el código pase.

Fuentes: versiones vigentes en el repositorio, cierres verificables, Gherkin oficial y guía académica. Las rutas de implementación y evidencia de ejecución corresponden a entregables futuros. [Informe G0](../evidencias/planificacion/informe-integracion-g0.md).

### 1.1 Control de alcance

- Flutter Android 10/API 29+ y Windows 11 x64, LAN directa, sin Internet/servidor central/cuentas. MVVM, dominio puro y puertos/adaptadores; ChangeNotifier y Streams; HTTPS embebido y UDP broadcast. Drift/SQLite WAL + FULL según arquitectura v1.2, sujeto a verificación técnica.
- 0–500 MiB inclusive por archivo, 1–10 archivos, 1 GiB/lote, 10 lotes salientes esperando además de uno activo. Bloques lógicos de 2 MiB ratificados de diseño (no confundir con referencia 1 MiB de SDD); último corto, SHA-256 por bloque y archivo. Una operación activa, FIFO estricto y consentimiento por lote/continuación.
- Checkpoint durable validado; 10 suspendidos/1 GiB parcial, RN-16 exacta/estimada/indeterminada; S* 30 s, conciliación terminal 24 h desde commit R; exención de fuente con recibo verificado, QR y P 120 s independientes; marcadores anticipados 10/128, reserva independiente para conocidos. Aplicar API v1.1 §§13–14.
- TLS 1.3/mTLS, pin DER completo, perfil X.509 P-256, OOB, ALPN P/T, gate 204 por socket, no fallback; Keystore/AES-GCM y DPAPI; expiración y revocación. ADR-06 abierto técnicamente. G2 exige evidencia eliminatoria preliminar, SPK-SEC-07 exige producto/release. MCP Python stdio y Skill solo desarrollo.

## 2. Convenciones operativas y autorización

IDs `TASK-<INC>-<secuencia>` estables. Dependencias significan que el resultado previo debe estar aprobado/verificado según corresponda; una dependencia puede cubrir un módulo parcial sin cerrar un criterio de aceptación completo. G0, G1, G2, G3, G4, G5 son puertas humanas, nunca autoaprobaciones. `DOC`: documentación; `HUM`: decisión/revisión humana; `SPIKE`: experimento de viabilidad aislado; `TDD`: cambio funcional con RED–GREEN–REFACTOR; `VER`: ejecución/integración/verificación de un resultado. No imponer TDD ficticio a documentación ni prototipos exploratorios.

INC-00 cerrado y publicado. TASK-01-01 registra G1 autorizada por el usuario. INC-01 puede avanzar según sus dependencias y permisos. Las fichas de otros incrementos indican puertas técnicas mínimas y esperan autorización de alcance. El usuario es responsable y único desarrollador asistido por agentes. Codex aporta evidencia y revisión técnica; el usuario aprueba. El profesor evalúa y confirma si corresponde revisión externa. Las acciones Git, instalaciones, cambios de permisos y ejecución siguen sujetos a AGENTS.md.

Cada ficha contiene alcance, dependencias, tipo, trazabilidad, prueba, aceptación y evidencia. Los 143 IDs BDD-001–143 son índices locales: se conservan los primeros 121 por título exacto y se asignan 122–143 a las nuevas definiciones en orden de aparición. No equivalen a etiquetas Gherkin ni a pruebas ejecutadas. INC-14 verifica todos los casos concretos.

### 2.1 Protocolo de cada tarea

1. Inspeccionar rama, estado/diff, fuentes, dependencias, gates y archivos; revisar alcance y riesgos con humano antes de acciones sensibles. Si no está autorizado: solo propuesta. Confirmar no conflicto con otro agente.
2. Para TDD: fijar oráculo independiente desde SDD/BDD; escribir prueba positiva y negativa/límite; observar RED por comportamiento esperado (no por entorno roto); mínimo cambio GREEN; refactor manteniendo pruebas; conservar resultados separados. No modificar expectativas, desactivar checks o inventar ejecución. Para VER usar el oráculo aprobado y conservar salida real. SPIKE: pregunta, protocolo, controles negativos, entorno, resultado y decisión; no reutilizar automáticamente código exploratorio. DOC/HUM: revisión de consistencia, diff y aprobación explícita.
3. Verificar diff, formato/análisis y pruebas aplicables; cuando autorizado, PR pequeño desde base aprobada, CI verde y revisión humana; `main` protegida sin push directo. Si una prueba falla, registrar y corregir o bloquear. Ramas por tarea/grupo estrecho acordado, no imponer una rama por cada ficha.
4. Registrar evidencia en ruta autorizada por tarea: `README.md` con versiones/ambiente, comandos, resultado, oráculo, referencias a requisitos y escenarios, limitaciones, revisión y enlace a commit/PR si existe; logs sanitizados. No guardar datos personales, claves, tokens, dumps reales ni binarios/fixtures gigantes. Registrar en bitácora la delegación, verificación humana y errores reales con corrección; conservar contenido original. Ninguna tarea se cierra sin criterio y evidencia revisados.

Plantilla de actualización: `estado: ...; responsable: ...; revisor: ...; autorización: ...; commit/PR: ...; pruebas y evidencia: ...; bloqueos: ...; fecha de revisión: ...`. Estados de AGENTS/plan: pendiente, autorizada, en progreso, bloqueada, lista para revisión, aprobada/integrada; distinguir implementación, pruebas locales, CI y dispositivos. Un fallo observado es información, no éxito. Para acciones futuras no usar los resultados esperados como si fueran mediciones.

### 2.2 Puertas y riesgos

| Puerta | Tarea de decisión | Condición |
| --- | --- | --- |
| G0 | TASK-00-06 | Auditoría, documentos y contratos aprobados o candidatos explícitos para spikes; no inicio de código. |
| G1 | TASK-01-01 | Aprobada el 07/12/2026 (Ecuador) para INC-01. TASK-01-02–05 conservan sus verificaciones y autorizaciones específicas. |
| G2 | TASK-02-06 | SP-01–05 y evidencia crítica SPK-SEC-01–06; autoriza integración dependiente, no declara ADR-06 completamente cerrado. SPK-SEC-07 en INC-14/15. |
| G3 | TASK-06-06 | Corte vertical seguro de un archivo Android↔Windows, evidencia y CI. |
| G4 | TASK-14-05 | AC-01–22 y RNF, regresión y pruebas físicas, revisión humana. |
| G5 | TASK-15-04 | Entrega académica, MCP/Skill/investigación, candidato a release; publicación comprobada en TASK-15-05. |

La autorización G1 del 07/12/2026 comprende solo INC-01. INC-02, INC-03, MCP y las restantes actividades esperan autorización del usuario. Toda integración sensible espera G2. Si el mecanismo de identidad o almacenamiento falla, no se acepta fallback inseguro. Riesgos R-01–12 de plan §12 se conservan; especial atención TLS, publicación, durabilidad, FIFO, reloj, cuotas, entorno, dependencia, agentes y CI. La prioridad es resolver riesgo antes de ampliar alcance; no fijar fechas ni recortar MVP sin revisión formal.

## 3. Resumen del backlog

| Incremento | Tareas | Condición inicial |
| --- | ---: | --- |
| INC-00 — Cierre de planificación | 6 | Cierre documental ratificado en G0 |
| INC-01 — Base de desarrollo y CI | 5 | Verificación técnica de TASK-01-01–05 documentada; cierre pendiente de revisión, aprobación e integración del PR documental. |
| INC-02 — Pruebas de viabilidad críticas | 6 | Bloqueado por fase y dependencias |
| INC-03 — Dominio y puertos | 6 | Bloqueado por fase y dependencias |
| INC-04 — Persistencia, identidad local y archivos | 6 | Bloqueado por fase y dependencias |
| INC-05 — Transporte seguro y emparejamiento manual | 4 | Bloqueado por fase y dependencias |
| INC-06 — Primer corte vertical de transferencia | 6 | Bloqueado por fase y dependencias |
| INC-07 — Lotes y coordinación FIFO | 4 | Bloqueado por fase y dependencias |
| INC-08 — Pausa, recuperación y reconciliación | 10 | Bloqueado por fase y dependencias |
| INC-09 — Descubrimiento UDP y QR | 4 | Bloqueado por fase y dependencias |
| INC-10 — Interfaz, diagnóstico e historial completos | 5 | Bloqueado por fase y dependencias |
| INC-11 — MCP de diagnóstico independiente | 8 | Bloqueado por fase y dependencias |
| INC-12 — Agent Skill y evaluación | 3 | Bloqueado por fase y dependencias |
| INC-13 — Investigación aplicada | 6 | Bloqueado por fase y dependencias |
| INC-14 — Integración y validación del MVP | 5 | Bloqueado por fase y dependencias |
| INC-15 — Entrega, release y defensa | 5 | Bloqueado por fase y dependencias |

**Total:** 89 tareas (7 DOC, 9 HUM, 5 SPIKE, 50 TDD, 18 VER). La ejecución de las tareas posteriores depende de sus puertas.

## 4. Fichas de tareas por incremento

### INC-00 — Cierre de planificación

#### TASK-00-01 — Inventario y línea base

- **Tipo / estado / puerta:** DOC · Verificada y cerrada documentalmente en G0.
- **Dependencias:** Ninguna (solo inspección autorizada).
- **Alcance previsto:** spec/, docs/, AGENTS.md; solo lectura inicial.
- **Trazabilidad:** Proceso académico/INC correspondiente (no asignar requisito funcional ficticio).
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Verificar rama, hashes, versiones, cambios ajenos y trabajos simultáneos; identificar diferencias entre copias y repo.
- **Aceptación:** Inventario fechado y diff inicial; discrepancias explícitas; no modificar archivos sin permiso.
- **Evidencia y cierre:** [Inspección inicial y final](../evidencias/planificacion/preparacion-integracion-main.md) y [validación de integración](../evidencias/planificacion/validacion-integracion-g0.json). Rama, HEAD, índice, remotos y hashes cotejados por Codex. Aceptado por el usuario dentro de G0. Las referencias remotas corresponden al momento de la consulta.

#### TASK-00-02 — Verificar cierre documental de arquitectura

- **Tipo / estado / puerta:** DOC · Verificada y cerrada documentalmente en G0.
- **Dependencias:** TASK-00-01.
- **Alcance previsto:** docs/arquitectura.md, evidencias/arquitectura/.
- **Trazabilidad:** RNF-11, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Cotejar arquitectura v1.2 y evidencias de cierre; verificar ARQ-01/08/14 y ADR-06 como pendientes técnicos planificados, sin repetir auditoría general.
- **Aceptación:** Informe recibido y hallazgos bloqueantes resueltos con aprobación; ADR-06 puede quedar condicionado a spikes.
- **Evidencia y cierre:** [Sincronización de arquitectura v1.2](../evidencias/arquitectura/sincronizacion-v1.2-seguridad.md) y [cierre focal de ADR-06](../evidencias/seguridad/informe-cierre-v1.0.md). Versión y 13 ADR cotejados por Codex, diseño ratificado por el usuario en G0. ARQ-01, ARQ-08, ARQ-14 y ADR-06 pendientes técnicamente.

#### TASK-00-03 — Alinear propuesta y SDD

- **Tipo / estado / puerta:** DOC · Verificada y cerrada documentalmente en G0.
- **Dependencias:** TASK-00-01.
- **Alcance previsto:** docs/propuesta.md, spec/spec.md (lectura).
- **Trazabilidad:** RNF-03.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Contrastar alcance, recuperación obligatoria y límites; elevar cambios normativos separados.
- **Aceptación:** Propuesta coherente; SDD y BDD intactos salvo cambio expresamente aprobado.
- **Evidencia y cierre:** [Propuesta](../docs/propuesta.md) e [informe de integración](../evidencias/planificacion/informe-integracion-g0.md). Alineación con SDD y maquetación de una página verificadas en la integración anterior. El usuario ratificó el alcance en G0. La autorización individual se registra por declaración del usuario.

#### TASK-00-04 — Verificar cierre documental de seguridad

- **Tipo / estado / puerta:** DOC · Verificada y cerrada documentalmente en G0.
- **Dependencias:** TASK-00-02.
- **Alcance previsto:** docs/seguridad.md.
- **Trazabilidad:** RF-06, RF-07, RNF-07, RNF-08, RNF-13.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Cotejar seguridad v1.0, los 16 hallazgos, ALPN/gate T, 15 TH, 40 ST y siete spikes, sin reabrir decisiones ratificadas.
- **Aceptación:** Controles y riesgos residuales trazados; gates de ADR-06 y alternativas pendientes identificados.
- **Evidencia y cierre:** [Cierre de seguridad v1.0](../evidencias/seguridad/informe-cierre-v1.0.md) y [siete spikes vigentes](../evidencias/seguridad/spikes-adr06-v1.0.md). Codex cotejó el diseño, 15 TH, 40 ST y la evidencia de SEC-06. Ratificación documental del usuario en G0. Las comprobaciones del adaptador y dispositivos quedan pendientes.

#### TASK-00-05 — Verificar cierre documental de API

- **Tipo / estado / puerta:** DOC · Verificada y cerrada documentalmente en G0.
- **Dependencias:** TASK-00-02, TASK-00-04.
- **Alcance previsto:** docs/api.md.
- **Trazabilidad:** RF-23, RF-26, RF-27, RNF-06.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Cotejar API v1.1, 19 endpoints, 38 CT y reglas de autorización/recuperación; verificar consistencia con seguridad v1.0.
- **Aceptación:** Contratos ratificados coherentes y pendientes técnicos en plan; no reescribir endpoints.
- **Evidencia y cierre:** [API v1.1](../docs/api.md), [matriz de 19 endpoints](../evidencias/api/matriz-endpoints-v1.1.md) y [resultado SEC-06](../evidencias/seguridad/resultado-validacion-v1.0.json). Codex cotejó los contratos y 38 CT. Ratificación documental del usuario en G0. CT y pruebas físicas siguen pendientes.

#### TASK-00-06 — Revisión integral de planificación y G0

- **Tipo / estado / puerta:** HUM · G0 aprobada por el usuario el 07/12/2026.
- **Dependencias:** TASK-00-03, TASK-00-04, TASK-00-05.
- **Alcance previsto:** spec/plan.md, spec/tasks.md, docs/agent_skill.md, AGENTS.md.
- **Trazabilidad:** RNF-11, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Revisar integración, grafo, 143 títulos BDD, CT/ST, spikes y cumplimiento académico. Registrar modalidad individual declarada, prueba de visibilidad pública, permisos y responsables. Distinguir la declaración sobre autorización del profesor de la comprobación de visibilidad.
- **Aceptación:** G0 aprobado por humano, contratos pendientes etiquetados, tareas revisadas; no habilita ejecución por sí solo.
- **Evidencia y cierre:** [Acta de aprobación G0](../evidencias/planificacion/aprobacion-g0.md) e [informe de integración previo](../evidencias/planificacion/informe-integracion-g0.md). Codex documentó la revisión de 89 tareas, 180 dependencias y 143 títulos BDD. El usuario aprobó G0 el 07/12/2026. G1 y la integración Git requieren decisiones y verificaciones propias.

### INC-01 — Base de desarrollo y CI

#### TASK-01-01 — Autorizar transición y G1

- **Tipo / estado / puerta:** HUM · Cerrada documentalmente · G1 autorizada por el usuario el 07/12/2026 (Ecuador) para INC-01.
- **Dependencias:** TASK-00-06.
- **Alcance previsto:** AGENTS.md, Git settings (solo autorizado).
- **Trazabilidad:** Proceso académico/INC correspondiente (no asignar requisito funcional ficticio).
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Registrar G0 publicado, rama CI derivada, alcance G1, distribución Ubuntu/Windows, revisión independiente y permisos de la fase. Tramitar el PR por separado conforme a la política Git.
- **Aceptación:** G1 habilitación explícita y registro; no sustituye evidencia CI posterior.
- **Evidencia y cierre:** [Acta G1](../evidencias/ci/TASK-01-01/acta-g1.md). Decisión del usuario y registro de Codex. La revisión independiente se aplica a los cambios de infraestructura.

#### TASK-01-02 — Comprobar entorno reproducible

- **Tipo / estado / puerta:** VER · Verificada para la línea base local · INC-01 autorizado.
- **Dependencias:** TASK-01-01.
- **Alcance previsto:** Aplicacion/local_drop/, evidencias/ci/.
- **Trazabilidad:** Proceso académico/INC correspondiente (no asignar requisito funcional ficticio).
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Verificar SDK y licencias reales, dispositivos Android/Windows, herramientas de compilación y checkout limpio de referencia.
- **Aceptación:** Versiones, comandos y salidas registrados; proyecto base preservado; cualquier fallo se bloquea, no se oculta.
- **Evidencia de verificación local:** [Diagnóstico, análisis y prueba](../evidencias/ci/TASK-01-02/resultado-verificacion.md). Doctor, análisis y una prueba del esqueleto con salida 0. Builds de CI y verificación física pendientes.

#### TASK-01-03 — CI análisis, pruebas y cobertura

- **Tipo / estado / puerta:** VER · **Aprobada por el responsable humano (07/12/2026 Ecuador)** · Verificación positiva (PR #2, run `47960086752`, cobertura LCOV 92.31 % del esqueleto) y control negativo (PR #3 cerrado sin merge, run `47966864773`) completados · INC-01 autorizado.
- **Dependencias:** TASK-01-02.
- **Alcance previsto:** .github/workflows/, Aplicacion/local_drop/test/.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Comprobar workflow con cambio válido y uno negativo controlado; formato/analyze/test/coverage; permisos mínimos.
- **Aceptación:** PR real con checks y reporte de cobertura; fallo detectable sin debilitar tests.
- **Evidencia inicial:** [Propuesta y revisión CI](../evidencias/ci/TASK-01-03/propuesta-ci.md) · [Resultado CI positivo](../evidencias/ci/TASK-01-03/resultado-ci-positivo.md) · [Resultado CI negativo](../evidencias/ci/TASK-01-03/resultado-ci-negativo.md). Limpieza de rama/worktree experimental pendiente de autorización.

#### TASK-01-04 — CI artefactos Android y Windows

- **Tipo / estado / puerta:** VER · **Aprobada por el responsable humano (07/12/2026 Ecuador)** · Compilaciones e inspección estática de artefactos verificadas en PR #2 (run `47960086752`) y dependencia TASK-01-03 aprobada · INC-01 autorizado.
- **Dependencias:** TASK-01-03.
- **Alcance previsto:** .github/workflows/.
- **Trazabilidad:** RNF-01, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Construir APK y Windows en runners compatibles; verificar artefactos, retención y logs sanitizados.
- **Aceptación:** Builds verificables o bloqueo de entorno explícito; no publicar release ni secretos.
- **Evidencia inicial:** [Artefactos previstos y comprobaciones pendientes](../evidencias/ci/TASK-01-04/propuesta-artefactos.md) · [Resultado de artefactos](../evidencias/ci/TASK-01-04/resultado-artefactos.md).

#### TASK-01-05 — Protección de main y revisión PR

- **Tipo / estado / puerta:** HUM · Verificación técnica ratificada por el responsable; cierre documental listo para revisión, pendiente de integración del PR de evidencias · INC-01 autorizado, aún no cerrado.
- **Dependencias:** TASK-01-03.
- **Alcance previsto:** GitHub settings, evidencias/ci/.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Aprobar checks obligatorios, protección y revisión; demostrar PR fallido bloqueado sin alterar main.
- **Aceptación:** Settings y PR reales comprobados; CI inicial de ambas plataformas cerrada tras 01-04.
- **Evidencia:** [Configuración de protección de main](../evidencias/ci/TASK-01-05/configuracion-proteccion-main.md), [resultado efectivo](../evidencias/ci/TASK-01-05/resultado-proteccion-main.md) e [informe de consolidación](../evidencias/ci/TASK-01-05/informe-cierre-inc-01.md). PR #2 y #4 integrados; PR #5 cerrado sin merge tras acreditar bloqueo por check obligatorio fallido. Responsable: `lushiban`; revisión independiente previa reutilizada por igualdad exacta del árbol. Aprobación formal externa académica, si corresponde, pendiente de confirmación con el profesor.

### INC-02 — Pruebas de viabilidad críticas

#### TASK-02-01 — SP-01: mTLS e identidad antes de HTTP

- **Tipo / estado / puerta:** SPIKE · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-01-04, TASK-01-05.
- **Alcance previsto:** evidencias/viabilidad/, prototipo aislado autorizado.
- **Trazabilidad:** RF-06, RF-07, RNF-07.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** SPK-SEC-01, SPK-SEC-02 y SPK-SEC-05: TLS 1.3 bilateral sin DER previo, perfil y pins, ALPN exacto, 204 gate por socket, no 0-RTT/tickets, pooling, ambos roles, presión de conexiones y control independiente. Probar backend mantenido/nativo si Dart no cumple.
- **Aceptación:** Evidencia eliminatoria positiva/negativa; sin HTTP sensible previo al gate ni fallback. Banco unilateral no acredita RNF-07.
- **Evidencia prevista:** `evidencias/viabilidad/TASK-02-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-02-02 — SP-02: bootstrap y claves

- **Tipo / estado / puerta:** SPIKE · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-01-04, TASK-01-05.
- **Alcance previsto:** evidencias/viabilidad/, prototipo aislado.
- **Trazabilidad:** RF-06, RF-07, RF-23, RNF-07, RNF-08.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** SPK-SEC-03, SPK-SEC-04 y SPK-SEC-06: OOB, QR vinculado, asimetrías de commit, pérdida de respuesta, cruces, consulta P 120 s; perfil X.509; Keystore/AES-GCM, DPAPI, backup, expiración y revocación.
- **Aceptación:** Sin falso T ni credenciales persistidas en claro; documentar protección y limitaciones reales, retiro de autorización y conservación de confirmados.
- **Evidencia prevista:** `evidencias/viabilidad/TASK-02-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-02-03 — SP-03: fuentes y publicación nativa

- **Tipo / estado / puerta:** SPIKE · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-01-04, TASK-01-05.
- **Alcance previsto:** evidencias/viabilidad/, adaptadores exploratorios.
- **Trazabilidad:** RF-08, RF-16, RNF-08, RNF-14.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** SAF URI y permisos persistibles, seek o alternativa secuencial; destino exclusivo, colisiones, enlaces/reparse points y otro volumen.
- **Aceptación:** Prueba de propiedad y no reemplazo/duplicado; proveedor incompatible identificado, sin acceso global.
- **Evidencia prevista:** `evidencias/viabilidad/TASK-02-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-02-04 — SP-04: durabilidad SQLite y journal

- **Tipo / estado / puerta:** SPIKE · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-01-04, TASK-01-05.
- **Alcance previsto:** evidencias/viabilidad/, banco aislado.
- **Trazabilidad:** RF-16, RF-27, RNF-10, RNF-14.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Motor nativo corregido, WAL/FULL por conexión, write/flush/commit/ACK, puntos de cierre y carrera publicación/cancelación.
- **Aceptación:** No ACK prematuro ni archivo ajeno borrado; recuperación o invalidación segura; distinguir crash de fallo de energía.
- **Evidencia prevista:** `evidencias/viabilidad/TASK-02-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-02-05 — SP-05: LAN y ciclo de vida

- **Tipo / estado / puerta:** SPIKE · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-01-04, TASK-01-05.
- **Alcance previsto:** evidencias/viabilidad/, equipos autorizados.
- **Trazabilidad:** RF-03, RF-04, RF-05, RNF-02, RNF-05.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** UDP, interfaces, firewall acotado, cambio IP, cierre, sin Internet y diagnóstico de aislamiento.
- **Aceptación:** Conectividad real en red compatible y límites documentados; no evadir políticas de red.
- **Evidencia prevista:** `evidencias/viabilidad/TASK-02-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-02-06 — Cerrar decisiones críticas y G2

- **Tipo / estado / puerta:** HUM · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-02-01, TASK-02-02, TASK-02-03, TASK-02-04, TASK-02-05.
- **Alcance previsto:** docs/arquitectura.md, docs/api.md, docs/seguridad.md.
- **Trazabilidad:** RNF-07, RNF-10, RNF-14.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Evaluar SP-01–05, resultados críticos SPK-SEC-01–06, ARQ-01/08/14 y contratos ratificados. Registrar criterios pendientes para SPK-SEC-07 en INC-14/15.
- **Aceptación:** G2 humano solo con garantías críticas demostradas; no afirmar cierre técnico completo de ADR-06 antes de evidencia final de release.
- **Evidencia prevista:** `evidencias/viabilidad/TASK-02-06/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-03 — Dominio y puertos

#### TASK-03-01 — Entidades y validación de lotes

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-01-04, TASK-01-05.
- **Alcance previsto:** dominio puro y test unitario.
- **Trazabilidad:** AC-11, HU-05, RF-08, RNF-03.
- **BDD:** BDD-027, BDD-028; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED 0/11 archivos, 500 MiB+1, 1 GiB+1, negativos/duplicados; GREEN límites inclusivos y archivo vacío.
- **Aceptación:** Tipos y sumas seguras; 1–10 archivos, 0–524288000 B, total ≤1073741824 B.
- **Evidencia prevista:** `evidencias/pruebas/TASK-03-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-03-02 — Manifiesto, bloques, nombres y offsets

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-03-01.
- **Alcance previsto:** dominio puro, contratos internos.
- **Trazabilidad:** AC-07, HU-08, RF-15, RF-16, RN-05, RN-06, RNF-08.
- **BDD:** BDD-050, BDD-051, BDD-123; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED hash/offset/longitud inválido, nombre peligroso; GREEN Unicode permitido, último bloque corto y vacío sin bloques.
- **Aceptación:** Manifiesto inmutable y validación 2 MiB; forma del hash no sustituye verificación real; no rutas remotas.
- **Evidencia prevista:** `evidencias/pruebas/TASK-03-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-03-03 — Máquina de estados y eventos

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-03-01.
- **Alcance previsto:** dominio, coordinador puro.
- **Trazabilidad:** HU-09, RF-14, RF-17, RF-26, RN-03, RN-17.
- **BDD:** BDD-115; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED transición terminal, evento tardío o doble turno; GREEN transiciones §9 y generación válida.
- **Aceptación:** Terminal no reutilizable; eventos serializados, sin I/O largo en sección crítica.
- **Evidencia prevista:** `evidencias/pruebas/TASK-03-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-03-04 — Modelo de consentimiento y confianza

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-03-02, TASK-03-03.
- **Alcance previsto:** dominio y puertos.
- **Trazabilidad:** AC-07, AC-20, HU-06, RF-11, RN-02, RN-03, RNF-08.
- **BDD:** BDD-036; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED sesión anterior, manifiesto mutado, peer/lote distinto; GREEN permiso ligado a manifiesto y sesión.
- **Aceptación:** Rechazo por defecto; no credenciales ni implementaciones de red en dominio.
- **Evidencia prevista:** `evidencias/pruebas/TASK-03-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-03-05 — Cálculo puro de progreso y métricas

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-03-01, TASK-03-03.
- **Alcance previsto:** dominio y reloj de prueba.
- **Trazabilidad:** AC-09, AC-14, FL-08, HU-07, HU-12, RF-13, RF-18, RF-22, RF-26, RF-27, RN-15, RNF-09.
- **BDD:** BDD-055, BDD-056, BDD-058, BDD-060, BDD-061, BDD-062; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED promedio por archivo erróneo, división por cero, ETA ficticia y rollback no mostrado; GREEN ponderación bytes o confirmados en lote vacío.
- **Aceptación:** 0–100 %, bytes confirmados/reenviados separados, métricas desconocidas nulas y tiempos diferenciados.
- **Evidencia prevista:** `evidencias/pruebas/TASK-03-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-03-06 — Puertos y límites de recuperación

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-03-02, TASK-03-03, TASK-03-04.
- **Alcance previsto:** dominio, puertos y dobles.
- **Trazabilidad:** RF-24, RF-26, RF-27, RN-15, RN-16, RNF-03, RNF-11, RNF-14.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** RED offset fuera de prefijo, contexto terminal, cuota excedida y vencimiento renovado indebidamente; GREEN políticas puras y reloj inyectado.
- **Aceptación:** Puertos mínimos para archivos, reloj, IDs, persistencia y red; dominio sin Flutter/Drift/I/O.
- **Evidencia prevista:** `evidencias/pruebas/TASK-03-06/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-04 — Persistencia, identidad local y archivos

#### TASK-04-01 — Esquema Drift y repositorios

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-03-06, TASK-02-06.
- **Alcance previsto:** infraestructura de persistencia, migraciones.
- **Trazabilidad:** RF-18, RF-19, RF-20, RF-27, RNF-10.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** RED migración pierde estado o PRAGMA incorrecto; GREEN configuración, confianza, lote, archivo, checkpoint y journal persistentes.
- **Aceptación:** Motor/PRAGMA comprobados, sin BLOB ni claves en tablas ordinarias; migraciones verificadas.
- **Evidencia prevista:** `evidencias/pruebas/TASK-04-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-04-02 — Identidad y preferencias persistentes

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-04-01.
- **Alcance previsto:** identidad local, configuración y adaptador de claves.
- **Trazabilidad:** AC-01, AC-08, HU-01, HU-11, RF-01, RF-02, RF-20, RNF-10.
- **BDD:** BDD-001, BDD-002, BDD-005; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED reinicio cambia ID o clave se guarda en claro, destino inaccesible; GREEN ID estable, nombre/preferencias conservados.
- **Aceptación:** Protección según seguridad, no regenerar identidad por cambio IP/nombre, alternativa de destino.
- **Evidencia prevista:** `evidencias/pruebas/TASK-04-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-04-03 — Adaptador de fuentes Android

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-03-06, TASK-02-06.
- **Alcance previsto:** adaptador SAF y pruebas Android.
- **Trazabilidad:** HU-05, RF-08, RNF-08.
- **BDD:** BDD-029; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED URI no legible/directorio/permiso perdido; GREEN lectura incremental de documento autorizado, sin acceso global.
- **Aceptación:** Manejo de permisos y capacidad de proveedor; ruta/seek no asumidos.
- **Evidencia prevista:** `evidencias/pruebas/TASK-04-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-04-04 — Adaptador de fuentes Windows

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-03-06, TASK-02-06.
- **Alcance previsto:** adaptador Windows y pruebas.
- **Trazabilidad:** RF-08, RNF-08.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** RED fuente ilegible o directorio; GREEN archivo regular y lectura acotada.
- **Aceptación:** Fuente válida y recursos cerrados; no acceso fuera de selección autorizada.
- **Evidencia prevista:** `evidencias/pruebas/TASK-04-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-04-05 — Temporales, reserva y escritura durable

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-04-01, TASK-04-03, TASK-04-04.
- **Alcance previsto:** adaptadores de recepción, repositorios.
- **Trazabilidad:** RF-12, RF-27, RNF-03, RNF-14.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** RED espacio insuficiente, write/flush fallido y bytes no durables; GREEN temporal privado y escritura controlada.
- **Aceptación:** Reserva/contabilidad consistente y no publicación prematura; cuotas completas se integran en INC-08.
- **Evidencia prevista:** `evidencias/pruebas/TASK-04-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-04-06 — Journal y publicación exclusiva

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-04-05.
- **Alcance previsto:** adaptadores destino Android/Windows, journal.
- **Trazabilidad:** AC-07, HU-08, RF-16, RN-05, RN-06, RNF-08.
- **BDD:** BDD-049, BDD-050, BDD-123; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED colisión, ruta/enlace peligroso y fallo tras intención; GREEN publicación verificada sin reemplazo, registro de propiedad.
- **Aceptación:** Ubicación accesible, no sobrescritura, reconciliación local segura; no borrar ajenos.
- **Evidencia prevista:** `evidencias/pruebas/TASK-04-06/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-05 — Transporte seguro y emparejamiento manual

#### TASK-05-01 — HTTPS embebido y cliente autenticado

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-03-04, TASK-04-02, TASK-02-06.
- **Alcance previsto:** adaptadores HTTPS, ciclo de vida.
- **Trazabilidad:** RF-06, RNF-07.
- **BDD:** BDD-141, BDD-143; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** CT-32–38/ST-22/23/34–40: cert/pin/ALPN inválidos, socket no TLS, pipeline, respuesta 204 perdida/truncada, socket sustituido, P→T, expiración y control independiente. GREEN gate T solo en socket efectivo.
- **Aceptación:** Implementar perfil ratificado tras G2; sin fallback/bypass. Apertura 5 s incluye gate; reglas 8/4 y control independiente.
- **Evidencia prevista:** `evidencias/seguridad/TASK-05-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-05-02 — Emparejamiento bilateral y registro de confianza

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-05-01.
- **Alcance previsto:** servicio pairing, trust store, UI mínima.
- **Trazabilidad:** AC-03, FL-01, HU-04, RF-06, RF-07, RF-09, RF-20, RN-01, RN-02, RNF-07.
- **BDD:** BDD-019, BDD-020, BDD-021, BDD-138; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED huellas discrepantes, ausencia de confirmación, cruces, pérdida de commit, vínculo QR/transcript erróneo, residual vencido. GREEN OOB y commits locales independientes.
- **Aceptación:** P restringido e inmutable; nueva conexión T y 204 antes de datos sensibles, consulta residual P dentro de ventana original.
- **Evidencia prevista:** `evidencias/seguridad/TASK-05-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-05-03 — Revocación e identidad inesperada

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-05-02, TASK-03-03.
- **Alcance previsto:** política confianza, repositorio, coordinador.
- **Trazabilidad:** AC-03, AC-20, HU-04, HU-11, RF-07, RF-26, RN-17.
- **BDD:** BDD-022, BDD-023, BDD-024, BDD-139; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED revocar con operación activa, identidad nueva hereda permiso; GREEN revocación sin operación activa invalida permisos.
- **Aceptación:** Revocación voluntaria sin operación activa; invalidar generación/gate. Expiración objetiva retira nuevas autorizaciones y salidas, drena efectos admitidos y conserva confirmados; nueva credencial sin permisos heredados. Integración en 08-09/14.
- **Evidencia prevista:** `evidencias/seguridad/TASK-05-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-05-04 — Conexión manual y errores de red

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-05-01, TASK-05-02.
- **Alcance previsto:** servicio conexión y validación de localizador.
- **Trazabilidad:** AC-02, FL-01, HU-02, HU-03, RF-03, RF-05, RF-06, RF-23, RN-01, RNF-06, RNF-08.
- **BDD:** BDD-009, BDD-010, BDD-011, BDD-012, BDD-137; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED IPv4/puerto inválidos, fuera LAN, no respuesta o incompatibilidad; GREEN conexión válida con pairing.
- **Aceptación:** Localizador no credencial; timeout ratificado y alternativa legítima, sin redirección fuera de LAN.
- **Evidencia prevista:** `evidencias/seguridad/TASK-05-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-06 — Primer corte vertical de transferencia

#### TASK-06-01 — Selección y preparación incremental

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-04-03, TASK-04-04, TASK-03-02, TASK-05-04.
- **Alcance previsto:** servicio selección/manifiesto, vista mínima.
- **Trazabilidad:** AC-07, FL-02, HU-05, RF-08, RF-09, RN-09.
- **BDD:** BDD-025, BDD-026, BDD-030, BDD-031; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED selector cancelado, fuente cambia o hash no coincide; GREEN selección válida y preparación streaming.
- **Aceptación:** Nombre/tamaño visibles; revalidar fuente al turno; un archivo inicialmente, ampliar lote INC-07.
- **Evidencia prevista:** `evidencias/pruebas/TASK-06-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-06-02 — Solicitud y consentimiento inicial

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-01, TASK-03-04, TASK-04-05, TASK-05-02.
- **Alcance previsto:** servicio solicitud, coordinador, UI recepción.
- **Trazabilidad:** AC-05, AC-07, AC-14, AC-20, FL-02, FL-03, HU-06, RF-09, RF-10, RF-11, RF-12, RF-17, RN-02, RN-03, RNF-03, RNF-06, RNF-08.
- **BDD:** BDD-032, BDD-033, BDD-034, BDD-035, BDD-036, BDD-037, BDD-039; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED contenido antes de aceptar, rechazo, expiración, ocupado, permiso repetido; GREEN aceptación completa del manifiesto.
- **Aceptación:** Sin bytes antes del consentimiento; no autorizar sin turno/espacio; sesión temporal y manifiesto congelado.
- **Evidencia prevista:** `evidencias/pruebas/TASK-06-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-06-03 — Motor streaming y verificación de bloques

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-02, TASK-04-05.
- **Alcance previsto:** motor transferencia, adaptadores, instrumentación.
- **Trazabilidad:** AC-07, AC-11, AC-17, AC-19, FL-05, HU-08, RF-12, RF-15, RF-16, RF-17, RF-27, RN-09, RN-13, RN-15, RNF-03, RNF-04, RNF-10, RNF-14.
- **BDD:** BDD-043, BDD-044, BDD-048, BDD-078; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED bloque alterado/longitud incorrecta, ACK antes de flush+commit; GREEN bloque válido y orden durable.
- **Aceptación:** 2 MiB, último corto, archivo vacío, buffers acotados, hash por bloque y archivo; evidencias de memoria/causalidad.
- **Evidencia prevista:** `evidencias/pruebas/TASK-06-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-06-04 — Verificación final, guardado y confirmación

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-03, TASK-04-06.
- **Alcance previsto:** motor, journal, historial.
- **Trazabilidad:** AC-12, FL-05, HU-08, HU-09, RF-12, RF-15, RF-16, RF-17, RF-18, RN-07, RN-08, RN-10, RN-18.
- **BDD:** BDD-046, BDD-052; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED tamaño/hash incorrectos o fallo de publicación; GREEN confirmar tras tamaño/hash/guardado durable.
- **Aceptación:** Sin éxito falso; pérdida de confirmación no equivale a completada; recuperación avanzada INC-08.
- **Evidencia prevista:** `evidencias/pruebas/TASK-06-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-06-05 — UI mínima, cancelación básica y flujo automático

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-04.
- **Alcance previsto:** ViewModels, vistas mínimas e integración.
- **Trazabilidad:** RF-10, RF-13, RF-14, RNF-09, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** RED interfaz anuncia éxito antes de confirmar o cancelación no libera recursos; GREEN flujo único automatizado con estados y errores.
- **Aceptación:** Cancelar conserva confirmados; no UI paralela ni acceso inseguro; prueba automatizada con adaptadores controlados.
- **Evidencia prevista:** `evidencias/pruebas/TASK-06-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-06-06 — Demostrar primer corte y G3

- **Tipo / estado / puerta:** HUM · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-05.
- **Alcance previsto:** evidencias/pruebas/, CI.
- **Trazabilidad:** AC-04, AC-10, RNF-01, RNF-02.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Ejecutar archivo sintético real Android→Windows y viceversa offline; hash independiente, guardado, consentimiento, pruebas y CI.
- **Aceptación:** G3 humano con ambos sentidos; loopback no sustituye dispositivo; no declarar MVP ni AC-04 completo.
- **Evidencia prevista:** `evidencias/pruebas/TASK-06-06/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-07 — Lotes y coordinación FIFO

#### TASK-07-01 — Lote múltiple y secuencia de archivos

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-06.
- **Alcance previsto:** selección, manifiesto, motor.
- **Trazabilidad:** AC-07, AC-11, AC-14, FL-05, HU-08, HU-09, RF-10, RF-11, RF-12, RF-13, RF-15, RF-16, RF-17, RF-18, RF-19, RN-07, RN-10, RN-13, RN-18, RNF-03.
- **BDD:** BDD-045, BDD-047, BDD-053, BDD-054, BDD-057; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED aceptar parte, segundo archivo falla, ACK primero perdido y avance indebido; GREEN lote secuencial y lote vacío.
- **Aceptación:** 1–10 archivos/1 GiB; confirmar cada archivo antes del siguiente; conservar confirmados, detener resto ante fallo.
- **Evidencia prevista:** `evidencias/pruebas/TASK-07-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-07-02 — FIFO y reserva de turno único

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-06, TASK-03-03.
- **Alcance previsto:** coordinador y cola.
- **Trazabilidad:** AC-07, AC-13, FL-06, HU-05, RF-09, RF-10, RF-14, RF-24, RN-04, RNF-03, RNF-06.
- **BDD:** BDD-064, BDD-065, BDD-068, BDD-069, BDD-072; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED doble turno, undécimo pendiente, conexión/permiso/plazo en cola; GREEN FIFO y cancelación local pendiente.
- **Aceptación:** 10 pendientes además de activo; entrada ocupado sin cola remota; política de arbitraje aprobada.
- **Evidencia prevista:** `evidencias/pruebas/TASK-07-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-07-03 — Ocupado, reintento y revalidación

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-07-02, TASK-07-01.
- **Alcance previsto:** coordinador, red y selector.
- **Trazabilidad:** AC-07, AC-13, FL-06, HU-04, HU-05, RF-06, RF-07, RF-09, RF-10, RF-14, RF-17, RF-24, RN-04, RNF-07.
- **BDD:** BDD-066, BDD-067, BDD-070, BDD-071; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED adelantar cabeza ocupada o enviar tras cambio identidad/disponibilidad; GREEN reintento explícito y cancelación libera cabeza.
- **Aceptación:** Sin adelantar ni enviar antes de turno; revalidar fuente/peer/destino, cerrar recursos.
- **Evidencia prevista:** `evidencias/pruebas/TASK-07-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-07-04 — Métricas globales e historial de lote

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-07-01, TASK-03-05.
- **Alcance previsto:** motor, historial, ViewModels.
- **Trazabilidad:** AC-09, RF-13, RF-18, RF-22.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** RED lote de vacíos produce NaN o 100 % equivale a éxito; GREEN ponderación y resultado parcial.
- **Aceptación:** Separar confirmación, velocidad y ETA real; instrumentación bytes y tiempos para INV-01–03.
- **Evidencia prevista:** `evidencias/pruebas/TASK-07-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-08 — Pausa, recuperación y reconciliación

#### TASK-08-01 — Pausa e interrupción recuperable

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-07-03, TASK-07-04.
- **Alcance previsto:** coordinador, motor, temporales.
- **Trazabilidad:** AC-17, AC-22, FL-04, FL-06, HU-05, HU-07, HU-09, RF-13, RF-17, RF-24, RF-25, RF-27, RN-04, RN-08, RN-10, RN-15, RNF-06, RNF-14.
- **BDD:** BDD-074, BDD-075, BDD-076, BDD-077, BDD-096; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED pausa perdida, corte de red, inactividad vs lentitud; GREEN suspender ambos roles, conservar prefijo y liberar turno.
- **Aceptación:** No cancelar por pausa ni marcar restantes fallidos; reconciliar notificación perdida y cerrar recursos.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-02 — Reconciliar checkpoint tras cierre

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-01, TASK-04-05.
- **Alcance previsto:** recuperación, checkpoint, archivos.
- **Trazabilidad:** AC-19, AC-20, FL-08, HU-13, RF-12, RF-18, RF-26, RF-27, RN-15, RNF-10, RNF-14.
- **BDD:** BDD-079, BDD-080, BDD-081; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED cierre antes/después commit, prefijo corrupto; GREEN validar hashes, truncar cola no durable, offset receptor.
- **Aceptación:** No retroceder selectivamente para reparar corrupción; invalidar recuperación; ACK perdido no cambia offset durable.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-03 — Recuperación manual y nuevo consentimiento

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-02, TASK-05-02.
- **Alcance previsto:** servicio recuperación, sesiones, coordinador.
- **Trazabilidad:** AC-16, AC-17, AC-18, AC-19, AC-20, AC-21, FL-08, HU-07, HU-09, HU-13, RF-11, RF-15, RF-17, RF-18, RF-19, RF-26, RF-27, RN-03, RN-15, RN-16, RN-17, RN-18, RNF-10.
- **BDD:** BDD-082, BDD-083, BDD-084, BDD-087, BDD-088, BDD-089, BDD-090, BDD-091, BDD-092, BDD-128; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED sesión vieja, manifiesto/peer diferente, rechazo, sin acción emisor; GREEN nueva sesión TLS y consentimiento, mismo lote.
- **Aceptación:** Reanudar solo manualmente desde offset válido; pérdida de negociación conserva contexto si vigente; no reenviar confirmados.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-04 — Reselección y validación de fuente

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-03, TASK-04-03, TASK-04-04.
- **Alcance previsto:** fuentes, recuperación.
- **Trazabilidad:** AC-19, AC-20, FL-08, HU-13, RF-15, RF-26, RF-27, RN-17.
- **BDD:** BDD-085, BDD-086, BDD-124; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED permiso revocado o contenido distinto; GREEN reselección idéntica por tamaño y SHA-256.
- **Aceptación:** Exigir fuentes pendientes idénticas; no reabrir archivos con recibo durable verificado sin carga. Fuente necesaria inaccesible o cambiada bloquea continuar según contrato.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-05 — Reconciliación de confirmación perdida

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-03, TASK-04-06.
- **Alcance previsto:** journal, recuperación e historial.
- **Trazabilidad:** AC-12, FL-05, FL-08, HU-09, RF-12, RF-16, RF-17, RF-18, RF-26, RN-18.
- **BDD:** BDD-093, BDD-094, BDD-095, BDD-125; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED duplicado tras ACK perdido o resultado indeterminado marcado éxito; GREEN reconciliar primera/última confirmación persistida.
- **Aceptación:** S* 30 s y conciliación terminal 24 h desde commit R con autorización y vigencia aplicables, sin carga/reapertura de R ni renovación; distinguir estado no confirmado.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-06 — Continuaciones FIFO y reinicio

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-03, TASK-07-03.
- **Alcance previsto:** coordinador, repositorio cola.
- **Trazabilidad:** AC-16, AC-22, FL-06, FL-08, HU-05, HU-07, HU-10, RF-17, RF-18, RF-24, RF-26, RF-27, RN-04, RN-16, RNF-03, RNF-10.
- **BDD:** BDD-073, BDD-097, BDD-098, BDD-099; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED restauración automática, adelanto o pérdida de contexto por cola llena; GREEN continuación al final y espera manual si ocupado.
- **Aceptación:** Cola ordinaria fallida por cierre antes de autorizar; autorizados recuperables separados, plazo original vigente.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-06/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-07 — Cuotas de contextos y parciales

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-02, TASK-08-06.
- **Alcance previsto:** reserva, almacenamiento, coordinador.
- **Trazabilidad:** AC-22, FL-08, HU-09, RF-10, RF-17, RF-25, RF-26, RF-27, RN-08, RN-13, RNF-03, RNF-14.
- **BDD:** BDD-100, BDD-101, BDD-102, BDD-103, BDD-104, BDD-131; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED undécimo contexto, 1 GiB+1 parcial, falta espacio durante recepción; GREEN reserva para activo y continuación de contexto válido.
- **Aceptación:** 10 contextos/1 GiB de parciales, incluidos indeterminados; no borrar válidos ajenos. Separar reserva de cancelaciones conocidas de anticipados 10/128.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-07/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-08 — Vencimiento persistente de 24 h

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-06, TASK-08-07.
- **Alcance previsto:** reloj, recuperación, limpieza.
- **Trazabilidad:** AC-21, AC-22, HU-09, HU-13, RF-24, RF-25, RF-26, RF-27, RN-16, RNF-10, RNF-14.
- **BDD:** BDD-105, BDD-106, BDD-107, BDD-108, BDD-109, BDD-126, BDD-127, BDD-129, BDD-130, BDD-133, BDD-134, BDD-135; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED extender plazo por reinicio/espera, aceptar heartbeat tardío o tiempo incoherente; GREEN 24 h exactas/estimadas, vigencia indeterminada bloquea y retiene bajo cuotas, misma fecha al recuperar coherencia.
- **Aceptación:** RN-16 íntegra, UTC/monotónico según fase, heartbeat candidato no garantía, cancelación disponible, conservar confirmados.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-08/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-09 — Cancelación offline, revocación y carreras

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-05, TASK-08-07, TASK-08-08, TASK-05-03.
- **Alcance previsto:** coordinador, marcadores durables, journal.
- **Trazabilidad:** AC-06, AC-14, AC-21, FL-04, HU-07, RF-14, RF-16, RF-17, RF-27, RN-07, RN-13, RN-16, RN-17, RNF-10.
- **BDD:** BDD-110, BDD-111, BDD-112, BDD-113, BDD-114, BDD-122, BDD-132, BDD-136, BDD-139, BDD-140, BDD-142; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED cancelar offline y reactivar, carrera oferta/barrera/commit/publicación, oculto conocido bloqueado, cupos agotados consumen reserva; GREEN invalidación durable y controles atribuibles.
- **Aceptación:** Conservar confirmados, 10/128 anticipados con 409 MARKER_QUOTA sin liberar barreras inseguras, reserva independiente de conocidos aun oculto, resultado remoto solo con evidencia.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-09/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-08-10 — Ensayos integrados de recuperación

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-04, TASK-08-05, TASK-08-09.
- **Alcance previsto:** evidencias/pruebas/.
- **Trazabilidad:** AC-17, AC-18, AC-19, AC-20, AC-21, AC-22.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Ejecutar AC-17–22 y casos de cierre/pérdida ACK; 500 MiB con checkpoint 350 MiB = 367001600 B, 175 bloques durables y 75 pendientes.
- **Aceptación:** Trazas y hash independiente, primer byte reenviado correcto, ambos extremos/roles; resultados reales y brechas.
- **Evidencia prevista:** `evidencias/pruebas/TASK-08-10/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-09 — Descubrimiento UDP y QR

#### TASK-09-01 — UDP broadcast y tabla de descubrimiento

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-05-04, TASK-02-06.
- **Alcance previsto:** servicio UDP, tabla peers.
- **Trazabilidad:** AC-02, FL-01, HU-02, RF-03, RF-04, RN-01, RN-11, RNF-05.
- **BDD:** BDD-006, BDD-007, BDD-008; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED anuncio propio/duplicado/malformado, mismo nombre y expiración; GREEN deduplicar por identidad de descubrimiento sin auto-confianza.
- **Aceptación:** Anuncios sin secretos ni datos de archivos; objetivos 10/15 s medidos conforme contrato; interfaz LAN permitida.
- **Evidencia prevista:** `evidencias/pruebas/TASK-09-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-09-02 — Visibilidad y ciclo de vida

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-09-01, TASK-04-02.
- **Alcance previsto:** servicio disponibilidad, configuración.
- **Trazabilidad:** AC-01, AC-15, HU-11, RF-02, RF-20, RF-23, RNF-10.
- **BDD:** BDD-003, BDD-004; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED desactivar acepta nuevas solicitudes o interrumpe activo; GREEN dejar de anunciar y aceptar, invalidar QR existente.
- **Aceptación:** Operación activa continúa; preferencias persistentes; cierre de integración QR tras 09-03.
- **Evidencia prevista:** `evidencias/pruebas/TASK-09-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-09-03 — Generación y validación QR

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-09-02, TASK-05-02.
- **Alcance previsto:** servicio QR y UI de generación.
- **Trazabilidad:** AC-02, AC-15, FL-07, HU-03, HU-04, RF-06, RF-23, RN-01, RN-14, RNF-06, RNF-07, RNF-08.
- **BDD:** BDD-013, BDD-014, BDD-015, BDD-016; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED versión/formato/huella inválida, 120 s vencido según generador aunque lector discrepe; GREEN QR vigente.
- **Aceptación:** LD1, 1024 B incluyendo prefijo, QR 120 s verificado por generador, enlace QR–intento y OOB inverso; ambos generan/importan, Android cámara; no links ni confianza implícita.
- **Evidencia prevista:** `evidencias/pruebas/TASK-09-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-09-04 — Lectura cámara/imagen y alternativas

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-09-03.
- **Alcance previsto:** adaptadores QR Android/Windows.
- **Trazabilidad:** AC-15, FL-07, HU-03, RF-23.
- **BDD:** BDD-017, BDD-018; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED cámara denegada, imagen no válida, equipo no responde; GREEN cámara Android e imagen ambos sistemas, fallback IP.
- **Aceptación:** Funcionamiento offline primer uso, límites de recursos, Windows sin cámara; comprobar todas combinaciones RF-23.
- **Evidencia prevista:** `evidencias/pruebas/TASK-09-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-10 — Interfaz, diagnóstico e historial completos

#### TASK-10-01 — Navegación y solicitudes entrantes

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-06.
- **Alcance previsto:** presentación y ViewModels.
- **Trazabilidad:** HU-06, RF-10, RF-11, RNF-09.
- **BDD:** BDD-038; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED solicitud no visible fuera de pantalla actual; GREEN notificación/vista de decisión durante navegación.
- **Aceptación:** Inicio, Dispositivos, Enviar y Recepción entrante conectados al estado único; completar integración al cierre INC-10.
- **Evidencia prevista:** `evidencias/pruebas/TASK-10-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-10-02 — Pantallas de cola y recuperación

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-10-01, TASK-08-10.
- **Alcance previsto:** presentación, ViewModels.
- **Trazabilidad:** RF-13, RF-14, RF-19, RF-24, RF-25, RF-26, RNF-09.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** RED acción no autorizada visible/ejecutada o suspensión confundida con fallo; GREEN acciones por rol y estado.
- **Aceptación:** Pausa/reanudar/cancelar diferenciados, posición, expiración, prefijo y resultado parcial accesibles.
- **Evidencia prevista:** `evidencias/pruebas/TASK-10-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-10-03 — Historial y detalles persistentes

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-08-10, TASK-07-04.
- **Alcance previsto:** presentación, historial.
- **Trazabilidad:** AC-08, AC-19, HU-10, HU-13, RF-14, RF-18, RF-19, RF-26, RF-27, RN-10, RNF-10.
- **BDD:** BDD-116, BDD-117, BDD-118, BDD-119, BDD-120; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED eliminar recuperable sin cancelar o borrar archivo al eliminar historial; GREEN terminales y recuperables tras reinicio.
- **Aceptación:** Ubicación/archivo eliminado externamente informados, no borrar recibido, preservar marcadores necesarios.
- **Evidencia prevista:** `evidencias/pruebas/TASK-10-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-10-04 — Diagnóstico y privacidad

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-07-04, TASK-09-04, TASK-08-10.
- **Alcance previsto:** diagnóstico, historial, configuración.
- **Trazabilidad:** AC-08, AC-09, HU-10, HU-12, RF-18, RF-19, RF-20, RF-21, RN-11, RNF-07, RNF-13.
- **BDD:** BDD-059, BDD-121; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED diagnóstico inicia envío, secretos registrados o métricas ficticias; GREEN IP/puerto/error conocidos y métricas reales.
- **Aceptación:** Sin contenido/tokens/claves, mediciones locales, duración cola/transmisión diferenciadas.
- **Evidencia prevista:** `evidencias/pruebas/TASK-10-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-10-05 — Completar ocho vistas y usabilidad

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-10-02, TASK-10-03, TASK-10-04, TASK-09-04.
- **Alcance previsto:** presentación Android/Windows.
- **Trazabilidad:** HU-07, RF-14, RF-25, RNF-09, RNF-11.
- **BDD:** BDD-063; títulos exactos en §5; ejecutar Examples aplicables.
- **TDD (RED/GREEN), refactor y regresión:** RED I/O bloquea UI o resultado solo por color; GREEN estados claros, navegación y acciones adaptables.
- **Aceptación:** Ocho vistas SDD §7, UI operable, accesibilidad básica y comprobación manual ambos sistemas.
- **Evidencia prevista:** `evidencias/pruebas/TASK-10-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-11 — MCP de diagnóstico independiente

#### TASK-11-01 — Preparar MCP aislado y contratos

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-01-04, TASK-01-05.
- **Alcance previsto:** tools/localdrop_mcp/, pruebas Python.
- **Trazabilidad:** RNF-12, RNF-13.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** RED petición ID no permitido o salida no conforme; GREEN catálogo, esquemas, presupuestos y SDK elegido tras revisión.
- **Aceptación:** Python stdio local; cinco tools, solo lectura de datos sintéticos, sin shell/red/escritura; versiones aprobadas.
- **Evidencia prevista:** `evidencias/mcp/TASK-11-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-11-02 — Tool catálogo

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-11-01.
- **Alcance previsto:** tools/localdrop_mcp/.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** MCPT-01: RED listado expone rutas o paginación errónea; GREEN catálogo vacío y orden estable.
- **Aceptación:** list_test_cases devuelve solo IDs autorizados.
- **Evidencia prevista:** `evidencias/mcp/TASK-11-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-11-03 — Tool integridad independiente

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1; no requiere G2 para esta tarea pura/aislada.
- **Dependencias:** TASK-11-01.
- **Alcance previsto:** tools/localdrop_mcp/.
- **Trazabilidad:** RF-15, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** MCPT-02–04: RED byte alterado pasa o falta expectativa produce PASS; GREEN SHA-256 incremental Python y tamaño.
- **Aceptación:** verify_file_integrity diferencia PASS/FAIL/INCONCLUSIVE/ERROR, no certifica publicación/TLS.
- **Evidencia prevista:** `evidencias/mcp/TASK-11-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-11-04 — Tool manifiesto

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-11-01, TASK-02-06.
- **Alcance previsto:** tools/localdrop_mcp/.
- **Trazabilidad:** RF-08, RF-11, RNF-03, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** MCPT-05: RED límites +1, JSON duplicado, hash/offset inválido; GREEN manifiesto válido con API ratificada.
- **Aceptación:** Validar API v1.1 §§6/14 y JCS, 1024 B nombres, topes 64 KiB manifiesto/256 KiB oferta; PASS solo para alcance demostrado, sin certificar integridad o autenticación.
- **Evidencia prevista:** `evidencias/mcp/TASK-11-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-11-05 — Tool recuperación

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-11-01, TASK-08-05.
- **Alcance previsto:** tools/localdrop_mcp/.
- **Trazabilidad:** RF-26, RF-27, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** MCPT-06–08: RED ACK prematuro, offset inválido, reenvío durable o causalidad incompleta; GREEN traza correcta.
- **Aceptación:** inspect_recovery evidencia causal y estados; si no alcanza, INCONCLUSIVE; no altera recuperación.
- **Evidencia prevista:** `evidencias/mcp/TASK-11-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-11-06 — Tool estadísticas

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-11-01, TASK-07-04.
- **Alcance previsto:** tools/localdrop_mcp/.
- **Trazabilidad:** RF-13, RF-22, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** MCPT-09: RED duración cero produce velocidad, agrupa condiciones distintas; GREEN mediana y grupos correctos.
- **Aceptación:** summarize_metrics no inventa datos; unidades y métricas distintas separadas.
- **Evidencia prevista:** `evidencias/mcp/TASK-11-06/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-11-07 — Seguridad y límites efectivos MCP

- **Tipo / estado / puerta:** TDD · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-11-02, TASK-11-03, TASK-11-04, TASK-11-05, TASK-11-06.
- **Alcance previsto:** tools/localdrop_mcp/, fixtures inocuos.
- **Trazabilidad:** RNF-08, RNF-13.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **TDD (RED/GREEN), refactor y regresión:** MCPT-10–12/14: RED acceso fuera root, enlaces/hardlinks, escritura, input enorme o instrucciones maliciosas; GREEN denegación y límites.
- **Aceptación:** Comparar hashes antes/después, acceso efectivo mínimo, no salida de campos sensibles; liberar recursos.
- **Evidencia prevista:** `evidencias/mcp/TASK-11-07/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-11-08 — Integración real con Codex y CI

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-11-07, TASK-08-10, TASK-10-05.
- **Alcance previsto:** docs/mcp.md, CI Python, evidencias/mcp/.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** MCPT-13: cliente oficial y Codex list/call, llamadas válidas e inválidas, evidencia real de LocalDrop además de oráculos fabricados.
- **Aceptación:** Cinco tools y MCPT-01–14 verificados, transcript sanitizado y versiones; MCPT-15 queda para candidato release.
- **Evidencia prevista:** `evidencias/mcp/TASK-11-08/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-12 — Agent Skill y evaluación

#### TASK-12-01 — Ratificar y comprobar descubrimiento Skill

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-11-08.
- **Alcance previsto:** .agents/skills/localdrop-protocol-verification/, docs/agent_skill.md.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Cotejar el SKILL.md v0.1 con los oráculos y las cinco herramientas vigentes. Validar frontmatter/compatibilidad y comprobar SA-01–06 explícita, implícita y negativas en sesiones nuevas autorizadas.
- **Aceptación:** Evidencia real de activación o bloqueo; no inferir activación por texto ni ampliar permisos.
- **Evidencia prevista:** `evidencias/skill/TASK-12-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-12-02 — Congelar oráculos y protocolo A/B

- **Tipo / estado / puerta:** HUM · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-12-01.
- **Alcance previsto:** docs/agent_skill.md, evidencias/skill/.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Ratificar rúbrica, casos SE-01–10, repeticiones/piloto y criterios antes de observar resultados.
- **Aceptación:** Mismo MCP, modelo, contexto, permisos, fixtures y presupuesto; condición A sin acceso al Skill; orden alternado.
- **Evidencia prevista:** `evidencias/skill/TASK-12-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-12-03 — Ejecutar comparación y evaluar mejora

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-12-02.
- **Alcance previsto:** evidencias/skill/, docs/agent_skill.md.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Medir informes pareados, activación, falsos PASS, violaciones y puntuación; comparar B−A sin sesgo de selección.
- **Aceptación:** Conservar todos resultados y revisión humana; si no mejora, corregir/reevaluar con conjunto reservado; no declarar éxito.
- **Evidencia prevista:** `evidencias/skill/TASK-12-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-13 — Investigación aplicada

#### TASK-13-01 — Congelar metodología e instrumentación

- **Tipo / estado / puerta:** HUM · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-06-06, TASK-02-06.
- **Alcance previsto:** docs/investigacion.md, evidencias/investigacion/.
- **Trazabilidad:** RNF-04, RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Definir condiciones, fixtures, memoria por proceso, tiempos, unidades, repeticiones y oráculos; validar instrumentación temprana.
- **Aceptación:** Método predefinido, límites seguros, sin resultados fabricados; baseline full-read exclusivamente aislada.
- **Evidencia prevista:** `evidencias/investigacion/TASK-13-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-13-02 — INV-01: streams vs lectura completa

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-13-01, TASK-11-08.
- **Alcance previsto:** banco experimental aislado, evidencias/investigacion/.
- **Trazabilidad:** AC-11, RNF-04.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Mismo protocolo/seguridad/persistencia; 10/100 MiB según RAM segura, 500 MiB solo streams; medir ambos roles/direcciones.
- **Aceptación:** Datos crudos, mediana/dispersión, hash independiente, limitaciones; no forzar OOM ni incorporar baseline al runtime.
- **Evidencia prevista:** `evidencias/investigacion/TASK-13-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-13-03 — INV-02: tamaño de bloque

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-13-01, TASK-11-08.
- **Alcance previsto:** banco experimental, evidencias/investigacion/.
- **Trazabilidad:** RNF-14.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Comparar 512 KiB, 1/2/4 MiB, número de commits, RAM, tiempos y throughput con variables controladas.
- **Aceptación:** Resultado medido y reproducible; 2 MiB de producto no cambia sin ADR/API aprobado.
- **Evidencia prevista:** `evidencias/investigacion/TASK-13-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-13-04 — INV-03: reinicio vs checkpoint

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-13-01, TASK-08-10, TASK-11-08.
- **Alcance previsto:** banco experimental, evidencias/investigacion/.
- **Trazabilidad:** RF-26, RF-27, RNF-14.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Comparar bytes reenviados, tiempo y coste de reconciliación; mismo contenido y punto de corte.
- **Aceptación:** Ahorro real separado del teórico; hash final y prefijo verificados; baseline reinicio solo banco aislado.
- **Evidencia prevista:** `evidencias/investigacion/TASK-13-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-13-05 — INV-04: resultados seguridad/viabilidad

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-02-06, TASK-13-01.
- **Alcance previsto:** docs/investigacion.md, evidencias/viabilidad/.
- **Trazabilidad:** RNF-07, RNF-08.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Contrastar alternativas, admisión G2 y resultados SP-01–05/SPK-SEC-01–06 con la investigación documental. Referenciar SPK-SEC-07 en INC-14/15 cuando exista evidencia, sin exigir el release para cerrar este análisis preliminar.
- **Aceptación:** Documentar la decisión aplicable a G2, evidencia y alternativas descartadas. El cierre técnico de ADR-06 depende también de la evidencia final de TASK-15-05.
- **Evidencia prevista:** `evidencias/investigacion/TASK-13-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-13-06 — Analizar y cerrar investigación

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-13-02, TASK-13-03, TASK-13-04, TASK-13-05.
- **Alcance previsto:** docs/investigacion.md, evidencias/investigacion/.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Reproducir cálculos, gráficas, resultados nulos/negativos, exclusiones y limitaciones; citar commits/PR.
- **Aceptación:** Conclusiones sustentadas; cualquier reducción complementaria aprobada y documentada; INV-01 obligatorio.
- **Evidencia prevista:** `evidencias/investigacion/TASK-13-06/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-14 — Integración y validación del MVP

#### TASK-14-01 — Integración bidireccional y offline

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-07-04, TASK-08-10, TASK-09-04, TASK-10-05.
- **Alcance previsto:** evidencias/pruebas/, equipos físicos.
- **Trazabilidad:** AC-04, AC-10, FL-02, HU-08, RF-11, RF-12, RF-15, RF-16, RF-18, RN-07, RN-12, RNF-01, RNF-02, RNF-07.
- **BDD:** BDD-040, BDD-041, BDD-042; títulos exactos en §5; ejecutar Examples aplicables.
- **Método de revisión/verificación:** AC-04/10: lote múltiple ambos sentidos, SHA-256 independiente, LAN sin Internet; mismo SO si disponible.
- **Aceptación:** Pruebas reales y versión compatible; justificar disponibilidad, no sustituir con loopback ni omitir A↔W.
- **Evidencia prevista:** `evidencias/pruebas/TASK-14-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-14-02 — Capacidad, seguridad y fallos

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-14-01.
- **Alcance previsto:** evidencias/pruebas/, evidencias/seguridad/.
- **Trazabilidad:** AC-07, AC-11, AC-15, AC-17, AC-18, AC-19, AC-20, AC-21, AC-22, RNF-03, RNF-04, RNF-08.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** AC-07/11/15/17–22, tamaños y límites, CT-01–38 y ST-01–40 aplicables, con matriz de evidencia/estado y negativas. Integrar SPK-SEC-01–06 y pruebas físicas; los oráculos de release y MCP se verifican en tareas asignadas.
- **Aceptación:** Sin bypass, corrupción, sobreescritura ni falso éxito; negativos y recursos registrados; riesgo residual revisado.
- **Evidencia prevista:** `evidencias/pruebas/TASK-14-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-14-03 — Cobertura, matriz de aceptación y regresión

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-14-01, TASK-14-02.
- **Alcance previsto:** evidencias/pruebas/, CI.
- **Trazabilidad:** AC-01, AC-02, AC-03, AC-04, AC-05, AC-06, AC-07, AC-08, AC-09, AC-10, AC-11, AC-12, AC-13, AC-14, AC-15, AC-16, AC-17, AC-18, AC-19, AC-20, AC-21, AC-22, RNF-01, RNF-02, RNF-03, RNF-04, RNF-05, RNF-06, RNF-07, RNF-08, RNF-09, RNF-10, RNF-11, RNF-12, RNF-13, RNF-14.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Ejecutar matriz BDD con Examples, pruebas unit/integración/widget, evidencia complementaria y AC-01–22; cobertura y análisis.
- **Aceptación:** Cada caso con resultado y evidencia o bloqueo; no contar compilación BDD como ejecución; RNF-11/12 revisados.
- **Evidencia prevista:** `evidencias/pruebas/TASK-14-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-14-04 — Revisar candidato y excluir banco/MCP

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-14-03.
- **Alcance previsto:** artefactos candidatos, evidencias/seguridad/.
- **Trazabilidad:** RNF-07, RNF-12, RNF-13.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** SPK-SEC-07, ST-18/33, MCPT-15, inspeccionar dependencias efectivas, licencia, secretos, binarios, TLS fixture y full-read de ensayo.
- **Aceptación:** MCP/Skill/bancos no incluidos en runtime, avisos revisados, builds reproducibles; no publicar todavía.
- **Evidencia prevista:** `evidencias/pruebas/TASK-14-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-14-05 — G4: aprobación del MVP

- **Tipo / estado / puerta:** HUM · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-14-04.
- **Alcance previsto:** matriz AC y acta de revisión.
- **Trazabilidad:** AC-01, AC-02, AC-03, AC-04, AC-05, AC-06, AC-07, AC-08, AC-09, AC-10, AC-11, AC-12, AC-13, AC-14, AC-15, AC-16, AC-17, AC-18, AC-19, AC-20, AC-21, AC-22.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Revisar criterios, RNF, pruebas físicas, CI, seguridad y defectos; aprobar o bloquear.
- **Aceptación:** G4 humano solo con todo requisito obligatorio verificado; brechas explícitas.
- **Evidencia prevista:** `evidencias/pruebas/TASK-14-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

### INC-15 — Entrega, release y defensa

#### TASK-15-01 — Documentación de usuario y licencia

- **Tipo / estado / puerta:** DOC · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-14-05.
- **Alcance previsto:** README.md, LICENSE, créditos.
- **Trazabilidad:** Proceso académico/INC correspondiente (no asignar requisito funcional ficticio).
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Instrucciones Android/Windows, permisos, LAN, instalación, ejecución, capturas, limitaciones y dependencias/licencias; revisar .env.example sin secretos, evidencia pública del repositorio, aportes individuales y requisitos de revisión definidos por el profesor.
- **Aceptación:** Reproducción desde entorno limpio; licencia y créditos ratificados por responsables, sin rutas ni secretos.
- **Evidencia prevista:** `evidencias/demo/TASK-15-01/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-15-02 — Bitácora final y retrospectiva

- **Tipo / estado / puerta:** DOC · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-14-05, TASK-12-03, TASK-13-06.
- **Alcance previsto:** docs/bitacora_ia.md, docs/retrospectiva.md.
- **Trazabilidad:** Proceso académico/INC correspondiente (no asignar requisito funcional ficticio).
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Revisar prompts, delegación, revisión humana y ≥3 errores reales detectados/corregidos, roles y PRs.
- **Aceptación:** Casos con evidencia auténtica y aprendizaje (defectos deliberados de fixtures no cuentan); si faltan, declararlo, no inventarlos.
- **Evidencia prevista:** `evidencias/demo/TASK-15-02/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-15-03 — Demo y candidato de entrega

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-15-01, TASK-15-02, TASK-14-04.
- **Alcance previsto:** evidencias/demo/, artefactos.
- **Trazabilidad:** Proceso académico/INC correspondiente (no asignar requisito funcional ficticio).
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Ensayar demo A↔W, recuperación, MCP, Skill, investigación y explicación/modificación de código. Recorrer un PR real y el pipeline, preparar respaldo grabado y preguntas individuales para la defensa.
- **Aceptación:** Candidato APK/Windows verificable, evidencia de funcionamiento, presentación y video/link autorizado si corresponde.
- **Evidencia prevista:** `evidencias/demo/TASK-15-03/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-15-04 — G5: autorización de entrega

- **Tipo / estado / puerta:** HUM · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-15-03, TASK-11-08, TASK-12-03, TASK-13-06, TASK-14-05.
- **Alcance previsto:** acta de aprobación, checklist académico.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Revisar cumplimiento académico, MCP cinco tools, mejora Skill, investigación, CI, seguridad y release candidato.
- **Aceptación:** Aprobación humana previa a tag/publicación; cualquier brecha bloquea cierre o se comunica formalmente.
- **Evidencia prevista:** `evidencias/demo/TASK-15-04/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

#### TASK-15-05 — Publicar y comprobar release v1.0

- **Tipo / estado / puerta:** VER · Bloqueada por fase actual · G1 y G2; dependencias directas incluyen puertas posteriores aplicables.
- **Dependencias:** TASK-15-04.
- **Alcance previsto:** GitHub release, evidencias/demo/.
- **Trazabilidad:** RNF-12.
- **BDD:** sin asignación primaria; usar pruebas técnicas/documentales de esta ficha y dependencias, sin declarar cobertura implícita.
- **Método de revisión/verificación:** Con autorización explícita crear tag/release y verificar artefactos descargados, hashes, instrucciones, SPK-SEC-07 y MCPT-15 sobre el artefacto final.
- **Aceptación:** Release real v1.0 comprobado y entrega/defensa documentadas; SPK-SEC-07 y demás criterios pendientes de ADR-06 con evidencia final revisada; no confundir candidato y publicación.
- **Evidencia prevista:** `evidencias/demo/TASK-15-05/` (ruta propuesta), oráculo, resultado, limitaciones, diff/PR cuando aplique; bitácora autorizada. Responsable/revisor: por asignar según §2.

## 5. Índice BDD y trazabilidad por definición

IDs locales conservados por título exacto (001–121 históricos); 122–143 nuevos en orden de aparición de la revisión. Las líneas corresponden a la revisión vigente del Feature y son orientativas; el título literal es el localizador estable. Los escenarios Outline incluyen todas las filas; una definición puede tener más de una tarea responsable parcial. INC-14 verifica la matriz integral.

| ID local | Línea vigente | Título literal | Tarea(s) |
| --- | ---: | --- | --- |
| BDD-001 | 26 | Crear y conservar una identidad de instalación | TASK-04-02 |
| BDD-002 | 35 | Conservar la identidad local al cambiar de dirección IP | TASK-04-02 |
| BDD-003 | 42 | Desactivar la visibilidad | TASK-09-02 |
| BDD-004 | 52 | Desactivar visibilidad durante una transferencia activa | TASK-09-02 |
| BDD-005 | 74 | Conservar preferencias de recepción y gestionar un destino inaccesible | TASK-04-02 |
| BDD-006 | 84 | Descubrir un equipo visible sin duplicados | TASK-09-01 |
| BDD-007 | 95 | Distinguir equipos con el mismo nombre | TASK-09-01 |
| BDD-008 | 101 | Expirar la disponibilidad de un equipo | TASK-09-01 |
| BDD-009 | 110 | Conectar manualmente a un equipo compatible | TASK-05-04 |
| BDD-010 | 117 | Rechazar datos de conexión inválidos — &lt;direccion&gt; / &lt;puerto&gt; | TASK-05-04 |
| BDD-011 | 132 | Informar de un destino no utilizable — &lt;condicion&gt; | TASK-05-04 |
| BDD-012 | 146 | Mostrar alternativas cuando no hay equipos descubiertos | TASK-05-04 |
| BDD-013 | 155 | Generar y leer un QR vigente en las plataformas objetivo — &lt;emisorQR&gt; / &lt;lectorQR&gt; / &lt;metodo&gt; | TASK-09-03 |
| BDD-014 | 172 | Rechazar un QR a los &lt;edad&gt; segundos aunque el lector lo considere válido | TASK-09-03 |
| BDD-015 | 186 | Rechazar un QR inadecuado — &lt;condicion&gt; | TASK-09-03 |
| BDD-016 | 202 | Bloquear un QR con huella discrepante | TASK-09-03 |
| BDD-017 | 210 | Ofrecer conexión manual cuando el destino de un QR válido no responde | TASK-09-04 |
| BDD-018 | 218 | Conectar sin depender de una cámara — &lt;condicion&gt; | TASK-09-04 |
| BDD-019 | 232 | Emparejar bilateralmente dos equipos | TASK-05-02 |
| BDD-020 | 240 | Impedir intercambio sensible sin identidad verificada — &lt;condicion&gt; | TASK-05-02 |
| BDD-021 | 254 | Conservar confianza al cambiar la dirección IP | TASK-05-02 |
| BDD-022 | 261 | Revocar la confianza de un equipo sin operación activa con él | TASK-05-03 |
| BDD-023 | 272 | Impedir revocar la confianza durante una operación con ese equipo | TASK-05-03 |
| BDD-024 | 280 | Bloquear nuevas operaciones y recuperación si cambia la identidad | TASK-05-03 |
| BDD-025 | 289 | Seleccionar y revisar varios archivos | TASK-06-01 |
| BDD-026 | 297 | Cancelar el selector sin iniciar una operación | TASK-06-01 |
| BDD-027 | 303 | Validar el límite individual inclusivo — &lt;bytes&gt; | TASK-03-01 |
| BDD-028 | 319 | Validar cantidad y tamaño agregado del lote — &lt;cantidad&gt; / &lt;bytes&gt; | TASK-03-01 |
| BDD-029 | 336 | Rechazar fuentes no admitidas — &lt;fuente&gt; | TASK-04-03 |
| BDD-030 | 348 | Revalidar fuentes cuando llega el turno del lote — &lt;cambio&gt; | TASK-06-01 |
| BDD-031 | 362 | Exigir revisión si una fuente cambia durante la preparación | TASK-06-01 |
| BDD-032 | 371 | Autorizar el manifiesto completo de un lote | TASK-06-02 |
| BDD-033 | 381 | Rechazar una solicitud inicial | TASK-06-02 |
| BDD-034 | 389 | Expirar una solicitud sin respuesta | TASK-06-02 |
| BDD-035 | 397 | No autorizar un lote que el receptor no puede guardar — &lt;recurso&gt; | TASK-06-02 |
| BDD-036 | 411 | Impedir la reutilización o modificación de una autorización — &lt;accion&gt; | TASK-03-04, TASK-06-02 |
| BDD-037 | 428 | Perder la conexión antes de la aceptación | TASK-06-02 |
| BDD-038 | 436 | Presentar una solicitud entrante durante la navegación | TASK-10-01 |
| BDD-039 | 444 | No iniciar contenido con una autorización inicial vencida | TASK-06-02 |
| BDD-040 | 455 | Completar un lote de archivos entre Android y Windows — &lt;origen&gt; / &lt;destino&gt; | TASK-14-01 |
| BDD-041 | 472 | Comprobar interoperabilidad en equipos de la misma plataforma si están disponibles — &lt;plataforma&gt; | TASK-14-01 |
| BDD-042 | 484 | Transferir archivos sin acceso a Internet | TASK-14-01 |
| BDD-043 | 492 | Transferir archivos válidos de diferentes tamaños — &lt;bytes&gt; | TASK-06-03 |
| BDD-044 | 507 | Procesar por streams un archivo sintético de &lt;tamaño&gt; MiB | TASK-06-03 |
| BDD-045 | 521 | Transferir lotes válidos en los límites agregados — &lt;cantidad&gt; / &lt;bytes&gt; | TASK-07-01 |
| BDD-046 | 533 | No publicar el archivo antes de verificarlo y guardarlo | TASK-06-04 |
| BDD-047 | 541 | Detener el lote ante un fallo no recuperable en su segundo archivo — &lt;fallo&gt; | TASK-07-01 |
| BDD-048 | 560 | Impedir confirmar contenido alterado durante la transmisión | TASK-06-03 |
| BDD-049 | 569 | Guardar un archivo sin sobrescribir otro con el mismo nombre | TASK-04-06 |
| BDD-050 | 578 | Impedir que el nombre remoto controle la ruta de escritura — &lt;nombre&gt; | TASK-03-02, TASK-04-06 |
| BDD-051 | 593 | Recibir un nombre Unicode válido | TASK-03-02 |
| BDD-052 | 615 | Perder la confirmación final sin contexto que permita reconciliarla | TASK-06-04 |
| BDD-053 | 625 | Detener el avance si se pierde la confirmación del primer archivo | TASK-07-01 |
| BDD-054 | 634 | Mantener no confirmado el lote si no se puede aclarar su primera confirmación | TASK-07-01 |
| BDD-055 | 645 | Mostrar progreso global ponderado por bytes | TASK-03-05 |
| BDD-056 | 655 | Mostrar progreso de un lote de archivos vacíos | TASK-03-05 |
| BDD-057 | 664 | Autorizar y completar un lote de dos archivos vacíos | TASK-07-01 |
| BDD-058 | 672 | No mostrar velocidad o tiempo restante ficticios — &lt;estado&gt; | TASK-03-05 |
| BDD-059 | 686 | Consultar diagnóstico sin transferir archivos | TASK-10-04 |
| BDD-060 | 695 | Distinguir métricas medidas y tiempos de espera | TASK-03-05 |
| BDD-061 | 704 | Mostrar métricas de una transferencia con bytes y tiempos conocidos | TASK-03-05 |
| BDD-062 | 713 | Reajustar el progreso al prefijo validado por el receptor | TASK-03-05 |
| BDD-063 | 721 | Mantener la interfaz operable durante las tareas de red | TASK-10-05 |
| BDD-064 | 731 | Procesar lotes según orden FIFO sin solapamiento | TASK-07-02 |
| BDD-065 | 742 | Esperar el turno sin conexión, permiso ni plazos de solicitud | TASK-07-02 |
| BDD-066 | 753 | Revalidar disponibilidad si el receptor se desconecta durante la espera | TASK-07-03 |
| BDD-067 | 761 | Bloquear la solicitud si el destino cambia de identidad mientras el lote espera | TASK-07-03 |
| BDD-068 | 770 | Rechazar el undécimo lote pendiente | TASK-07-02 |
| BDD-069 | 778 | Cancelar un lote pendiente no autorizado | TASK-07-02 |
| BDD-070 | 786 | No adelantar la cabeza de la cola cuando el receptor está ocupado | TASK-07-03 |
| BDD-071 | 797 | Liberar la cabeza ocupada al cancelar el lote | TASK-07-03 |
| BDD-072 | 804 | Responder ocupado a una nueva solicitud entrante — &lt;estado&gt; | TASK-07-02 |
| BDD-073 | 820 | No restaurar automáticamente la cola ordinaria tras el cierre | TASK-08-06 |
| BDD-074 | 832 | Pausar durante un bloque desde cualquiera de los extremos — &lt;participante&gt; | TASK-08-01 |
| BDD-075 | 849 | Conservar el último checkpoint ante una interrupción recuperable — &lt;evento&gt; | TASK-08-01 |
| BDD-076 | 863 | Reconciliar el estado cuando se pierde la notificación de pausa del &lt;extremo&gt; | TASK-08-01 |
| BDD-077 | 877 | No confundir una transferencia lenta con una inactiva | TASK-08-01 |
| BDD-078 | 883 | Confirmar un bloque únicamente después de verificarlo y persistirlo | TASK-06-03 |
| BDD-079 | 891 | Recuperar un checkpoint tras un cierre entre escritura y persistencia | TASK-08-02 |
| BDD-080 | 902 | Recuperar un bloque persistido antes del cierre que impidió comunicar su confirmación | TASK-08-02 |
| BDD-081 | 911 | Invalidar un checkpoint persistido cuyo prefijo no es íntegro | TASK-08-02 |
| BDD-082 | 923 | Reanudar un archivo pausado desde el offset durable | TASK-08-03 |
| BDD-083 | 936 | Continuar un lote tras perder Wi-Fi durante el segundo archivo | TASK-08-03 |
| BDD-084 | 948 | Recuperar manualmente un lote después de cerrar ambas aplicaciones | TASK-08-03 |
| BDD-085 | 958 | Recuperar el acceso a la fuente tras reiniciar — &lt;contenido&gt; | TASK-08-04 |
| BDD-086 | 972 | Completar el mismo lote al volver a seleccionar una fuente idéntica | TASK-08-04 |
| BDD-087 | 981 | Rechazar una recuperación no válida — &lt;condicion&gt; | TASK-08-03 |
| BDD-088 | 1004 | Ofrecer un lote nuevo si la recuperación del original no es posible | TASK-08-03 |
| BDD-089 | 1013 | Finalizar la recuperación si el receptor rechaza la continuación | TASK-08-03 |
| BDD-090 | 1021 | Exigir un consentimiento nuevo antes de transmitir en una continuación | TASK-08-03 |
| BDD-091 | 1029 | Mantener un contexto válido ante pérdida de conexión durante la negociación | TASK-08-03 |
| BDD-092 | 1038 | Solicitar la reanudación desde el receptor sin iniciar el envío | TASK-08-03 |
| BDD-093 | 1045 | Reconciliar la primera confirmación persistida antes de enviar el siguiente archivo | TASK-08-05 |
| BDD-094 | 1055 | Reconciliar la última confirmación persistida sin reenviar contenido | TASK-08-05 |
| BDD-095 | 1101 | No declarar éxito si la reconciliación no puede determinar el resultado final | TASK-08-05 |
| BDD-096 | 1112 | Liberar el turno de FIFO al suspender un lote | TASK-08-01 |
| BDD-097 | 1119 | Incorporar una continuación al final de FIFO con su vencimiento original | TASK-08-06 |
| BDD-098 | 1128 | No perder el contexto válido cuando la cola está llena | TASK-08-06 |
| BDD-099 | 1136 | Esperar reintento manual cuando el receptor está ocupado al continuar | TASK-08-06 |
| BDD-100 | 1145 | Rechazar una nueva operación que no puede reservar capacidad para suspensión — &lt;limite&gt; | TASK-08-07 |
| BDD-101 | 1159 | Reservar capacidad para suspender una operación activa | TASK-08-07 |
| BDD-102 | 1168 | Permitir continuar un contexto existente cuando respeta las cuotas | TASK-08-07 |
| BDD-103 | 1177 | Detener la validación de una continuación sin &lt;recurso&gt; | TASK-08-07 |
| BDD-104 | 1192 | Detener una recepción sin recuperación válida por &lt;causa&gt; | TASK-08-07 |
| BDD-105 | 1209 | No renovar el vencimiento de una suspensión por intentos sin éxito — &lt;evento&gt; | TASK-08-08 |
| BDD-106 | 1224 | Expirar una recuperación al cumplir 24 horas con la aplicación abierta | TASK-08-08 |
| BDD-107 | 1234 | Limpiar recuperaciones vencidas al abrir la aplicación | TASK-08-08 |
| BDD-108 | 1242 | Rechazar una continuación que vence mientras espera su turno | TASK-08-08 |
| BDD-109 | 1250 | Iniciar un plazo nuevo solo tras una reanudación efectiva y otra suspensión | TASK-08-08 |
| BDD-110 | 1350 | Cancelar definitivamente un lote activo o suspendido — &lt;estado&gt; / &lt;participante&gt; | TASK-08-09 |
| BDD-111 | 1369 | Cancelar definitivamente con el otro extremo desconectado desde &lt;quien_cancela&gt; | TASK-08-09 |
| BDD-112 | 1387 | Limpiar el parcial remoto si no llega la notificación de cancelación | TASK-08-09 |
| BDD-113 | 1395 | Conservar un archivo confirmado frente a una cancelación tardía | TASK-08-09 |
| BDD-114 | 1402 | Invalidar el archivo pendiente cuando la cancelación se confirma primero | TASK-08-09 |
| BDD-115 | 1411 | No reactivar una operación terminal — &lt;estado&gt; | TASK-03-03 |
| BDD-116 | 1447 | Consultar el resultado &lt;resultado&gt; después de reiniciar | TASK-10-03 |
| BDD-117 | 1464 | Distinguir resultados recuperables en el historial | TASK-10-03 |
| BDD-118 | 1472 | Eliminar un registro terminal sin borrar los archivos recibidos | TASK-10-03 |
| BDD-119 | 1479 | Exigir cancelación antes de eliminar un registro recuperable | TASK-10-03 |
| BDD-120 | 1486 | Consultar un archivo recibido que fue eliminado externamente | TASK-10-03 |
| BDD-121 | 1493 | No exponer secretos ni contenido en historial o diagnóstico | TASK-10-04 |
| BDD-122 | 59 | Comunicar una cancelación conocida con el equipo oculto del lado &lt;equipo&gt; | TASK-08-09 |
| BDD-123 | 601 | Recibir nombres Unicode largos con destino seguro — &lt;caso&gt; | TASK-03-02, TASK-04-06 |
| BDD-124 | 1063 | Validar solo fuentes necesarias tras comprobar recibos — &lt;caso&gt; | TASK-08-04 |
| BDD-125 | 1079 | Resolver un último recibo perdido con receptor terminal — &lt;caso&gt; | TASK-08-05 |
| BDD-126 | 1258 | Informar un vencimiento estimado tras un cierre entre heartbeats | TASK-08-08 |
| BDD-127 | 1266 | Usar la última evidencia confirmada cuando falla un heartbeat | TASK-08-08 |
| BDD-128 | 1273 | Continuar desde offset cero después de un cierre tras la aceptación | TASK-08-03 |
| BDD-129 | 1282 | Rechazar un heartbeat tardío de una generación anterior | TASK-08-08 |
| BDD-130 | 1288 | Bloquear la continuación con un retroceso de reloj tras &lt;tipo&gt; | TASK-08-08 |
| BDD-131 | 1300 | Contar parciales y contextos de vigencia indeterminada en la cuota — &lt;limite&gt; | TASK-08-07 |
| BDD-132 | 1314 | Cancelar definitivamente una recuperación de vigencia indeterminada | TASK-08-09 |
| BDD-133 | 1322 | Evaluar el mismo vencimiento al recuperarse la coherencia temporal — &lt;resultado&gt; | TASK-08-08 |
| BDD-134 | 1334 | Aplicar la vigencia local cuando los relojes de los pares difieren | TASK-08-08 |
| BDD-135 | 1341 | Mantener la vigencia UTC al cambiar solo la zona horaria | TASK-08-08 |
| BDD-136 | 1428 | Arbitrar la oferta en tránsito y la cancelación — &lt;caso&gt; | TASK-08-09 |
| BDD-137 | 1504 | Distinguir referencia de contacto y compatibilidad — &lt;caso&gt; | TASK-05-04 |
| BDD-138 | 1520 | Resolver el resultado local de emparejamiento — &lt;caso&gt; | TASK-05-02 |
| BDD-139 | 1537 | Retirar el alcance de una credencial que deja de ser vigente — &lt;caso&gt; | TASK-05-03, TASK-08-09 |
| BDD-140 | 1552 | La cuota de anticipados no consume la reserva de cancelaciones conocidas | TASK-08-09 |
| BDD-141 | 1560 | El emisor espera a comprobar la confianza del otro equipo | TASK-05-01 |
| BDD-142 | 1568 | Un equipo oculto recibe una cancelación conocida después de reconectar | TASK-08-09 |
| BDD-143 | 1576 | Una conexión nueva exige volver a comprobar confianza | TASK-05-01 |

## 6. Matriz de aceptación (AC-01–22)

La matriz agrupa las tareas contribuyentes que citan el AC; no implica que cada una cubra todo el criterio. TASK-14-03 consolida evidencia; TASK-14-05 decide G4. Las tareas de verificación explícita están incluidas. Copiar criterios normativos de SDD §13, no reemplazarlos por el resumen.

| AC | Tareas contribuyentes (además de 14-03 y 14-05) | Cierre |
| --- | --- | --- |
| AC-01 | TASK-04-02, TASK-09-02 | G4: criterio completo y evidencia |
| AC-02 | TASK-05-04, TASK-09-01, TASK-09-03 | G4: criterio completo y evidencia |
| AC-03 | TASK-05-02, TASK-05-03 | G4: criterio completo y evidencia |
| AC-04 | TASK-06-06, TASK-14-01 | G4: criterio completo y evidencia |
| AC-05 | TASK-06-02 | G4: criterio completo y evidencia |
| AC-06 | TASK-08-09 | G4: criterio completo y evidencia |
| AC-07 | TASK-03-02, TASK-03-04, TASK-04-06, TASK-06-01, TASK-06-02, TASK-06-03, TASK-07-01, TASK-07-02, TASK-07-03, TASK-14-02 | G4: criterio completo y evidencia |
| AC-08 | TASK-04-02, TASK-10-03, TASK-10-04 | G4: criterio completo y evidencia |
| AC-09 | TASK-03-05, TASK-07-04, TASK-10-04 | G4: criterio completo y evidencia |
| AC-10 | TASK-06-06, TASK-14-01 | G4: criterio completo y evidencia |
| AC-11 | TASK-03-01, TASK-06-03, TASK-07-01, TASK-13-02, TASK-14-02 | G4: criterio completo y evidencia |
| AC-12 | TASK-06-04, TASK-08-05 | G4: criterio completo y evidencia |
| AC-13 | TASK-07-02, TASK-07-03 | G4: criterio completo y evidencia |
| AC-14 | TASK-03-05, TASK-06-02, TASK-07-01, TASK-08-09 | G4: criterio completo y evidencia |
| AC-15 | TASK-09-02, TASK-09-03, TASK-09-04, TASK-14-02 | G4: criterio completo y evidencia |
| AC-16 | TASK-08-03, TASK-08-06 | G4: criterio completo y evidencia |
| AC-17 | TASK-06-03, TASK-08-01, TASK-08-03, TASK-08-10, TASK-14-02 | G4: criterio completo y evidencia |
| AC-18 | TASK-08-03, TASK-08-10, TASK-14-02 | G4: criterio completo y evidencia |
| AC-19 | TASK-06-03, TASK-08-02, TASK-08-03, TASK-08-04, TASK-08-10, TASK-10-03, TASK-14-02 | G4: criterio completo y evidencia |
| AC-20 | TASK-03-04, TASK-05-03, TASK-06-02, TASK-08-02, TASK-08-03, TASK-08-04, TASK-08-10, TASK-14-02 | G4: criterio completo y evidencia |
| AC-21 | TASK-08-03, TASK-08-08, TASK-08-09, TASK-08-10, TASK-14-02 | G4: criterio completo y evidencia |
| AC-22 | TASK-08-01, TASK-08-06, TASK-08-07, TASK-08-08, TASK-08-10, TASK-14-02 | G4: criterio completo y evidencia |

### 6.1 Cobertura documental de identificadores SDD

| Familia | IDs de la fuente | Referenciados en fichas |
| --- | ---: | ---: |
| HU | 13 | 13 |
| RF | 27 | 27 |
| RNF | 14 | 14 |
| RN | 18 | 18 |
| FL | 8 | 8 |
| AC | 22 | 22 |

Total: 102/102 IDs citados por trazabilidad primaria o revisión técnica. RNF-11/12 requieren arquitectura, código, CI y revisión, no escenarios inventados. La presencia de un ID en una ficha **no demuestra cumplimiento**, ni sustituye probar todos sus literales.

## 7. Trabajo paralelo y primeros encargos

G0 consta en TASK-00-06 y G1 limitada a INC-01 en TASK-01-01. TASK-01-02 verificó la línea base local. Revisar la propuesta de TASK-01-03 y TASK-01-04 y obtener autorización para publicar y ejecutar el primer PR de CI. TASK-01-05 depende de checks observados y permisos de GitHub. G2, G4 y G5 permanecen separados.

Ejemplo de prompt futuro (solo cuando fase y dependencias estén autorizadas): «Ejecuta exclusivamente TASK-03-01 de spec/tasks.md. Lee AGENTS.md, SDD, BDD y plan vigentes; verifica rama, autorización y dependencias. Presenta archivos afectados y oráculo. Realiza RED–GREEN–REFACTOR con límites exactos, conserva salida y no cambies requisitos. Entrega diff, pruebas, limitaciones y evidencia; no hagas commit/push sin autorización». Hoy no autoriza ejecutar ese ejemplo.

## 8. Pendientes, revisión y registro

G0 consta en el [acta del usuario](../evidencias/planificacion/aprobacion-g0.md). La revisión académica de un tercero, si corresponde al trabajo individual, queda por confirmar con el profesor. Antes de G2: resultados críticos de SP-01–05 y SPK-SEC-01–06, publicación/durabilidad, plataformas y permisos. SPK-SEC-07 se comprueba después en INC-14/15. No declarar ADR-06 cerrado anticipadamente. Confirmar recursos, responsables, calendario y rúbrica Skill antes de medir.

La revisión local conserva los 89 IDs y sus dependencias. Los validadores documentales y la evidencia de integración se detallan en el informe G0. La ejecución de producto, CI, spikes, MCP y evaluación Skill sigue pendiente.

## 9. Correspondencia de contratos y oráculos técnicos

Las tareas de la tabla son responsables de preparar, ejecutar o consolidar el oráculo literal de [API §B.5](../docs/api.md) o [seguridad §13](../docs/seguridad.md), según su fase. INC-14 consolida negativos y flujos físicos del producto. Los controles específicos de MCP/Skill y release tienen sus propias tareas. Todos los CT/ST están pendientes de ejecución.

| Oráculos | Tareas contribuyentes | Conducta que deben comprobar |
| --- | --- | --- |
| CT-01, CT-19 | TASK-06-02, TASK-07-02, TASK-07-03 | Ocupado sin admisión ni adelantamiento; aislamiento de operaciones con IDs iguales y roles opuestos. |
| CT-02, CT-29 | TASK-06-02, TASK-14-02 | Idempotencia del intento, decisión única y vigilancia/expiración de sondeos y ready. |
| CT-03, CT-37 | TASK-05-01, TASK-06-02, TASK-06-03 | Identidad antes de contenido y gate independiente de S, ready y start. |
| CT-04, CT-08 | TASK-08-02, TASK-08-03, TASK-08-05 | Aceptación perdida sin permiso automático; ACK perdido y prefijo durable sin retransmisión. |
| CT-05, CT-06, CT-07 | TASK-03-02, TASK-04-05, TASK-06-03 | Bloques y offsets límite, contenido discrepante y fallo de commit sin ACK. |
| CT-09, CT-30 | TASK-06-04, TASK-07-01, TASK-08-05, TASK-14-02 | Publicación y recibos sin segundo efecto, confirmación antes del siguiente archivo, consulta terminal y 404 uniforme. |
| CT-10, CT-25, CT-26 | TASK-05-03, TASK-08-05, TASK-08-08, TASK-08-10 | Pérdida del último recibo, S* por 30 s y conciliación manual en vigencias locales sin renovar terminal. |
| CT-11, CT-27 | TASK-06-03, TASK-08-01, TASK-08-09 | Control durante PUT y pausa en carrera con commit o duplicado, sin segundo efecto. |
| CT-12, CT-22, CT-23 | TASK-08-07, TASK-08-09, TASK-10-03 | Cancelación offline o anticipada, orden durable, fallos de persistencia/cupo, reinicio y borrado de historial. |
| CT-13 | TASK-08-08, TASK-08-10 | Vigencia indeterminada, cancelación y plazo invariable al volver a una hora coherente. |
| CT-14 | TASK-09-03, TASK-09-04 | Generador rechaza al vencer 120 s pese al reloj del lector. |
| CT-15, CT-16, CT-38 | TASK-05-01, TASK-06-03, TASK-08-01, TASK-14-02 | Framing y carga incompleta, un efecto en vuelo y control con socket propio dentro de 5 s/8/4. |
| CT-17 | TASK-05-03, TASK-08-02, TASK-08-09 | Sesiones revocadas o anteriores a reinicio carecen de acceso a contenido o recibos. |
| CT-18 | TASK-08-09, TASK-10-03 | Evidencia y barreras sobreviven al borrado sin reapertura ni duplicado. |
| CT-20 | TASK-06-01, TASK-08-03, TASK-08-04 | Preparar fuentes pendientes y eximir fuentes ya confirmadas con recibo atribuible. |
| CT-21 | TASK-03-02, TASK-04-06, TASK-06-02, TASK-14-02 | Unicode, límites de nombres, tope del manifiesto/oferta de red y destino seguro. |
| CT-24, CT-35 | TASK-05-01, TASK-08-09, TASK-09-02 | Gate de par confiable oculto seguido de control conocido; bloquear P y admisiones nuevas. |
| CT-28 | TASK-04-06, TASK-06-04, TASK-08-09 | Carrera de cancelación y publicación irreversible, journal y preservación de confirmados. |
| CT-31 | TASK-07-04, TASK-10-04, TASK-13-02 | Distinguir bytes únicos y repetidos tras ACK perdido, ajuste durable y medición ausente. |
| CT-32, CT-33, CT-34 | TASK-02-01, TASK-05-01, TASK-14-02 | ALPN exactos sin fallback, rechazo de pipeline y confirmación completa solo en socket efectivo. |
| CT-36 | TASK-05-03, TASK-08-09, TASK-14-02 | Retirar gate y salida al vencer, revocar, cambiar generación o reiniciar. |
| ST-01, ST-02 | TASK-09-01, TASK-09-03, TASK-09-04 | UDP no confiable y ciclo QR con vigencia, identidad y vía manual verificada. |
| ST-03, ST-05, ST-06, ST-22, ST-23 | TASK-02-01, TASK-05-01, TASK-05-04, TASK-14-02 | Pins y perfil previo a HTTP, IP cambiante, bootstrap sin DER previo, socket efectivo y rechazo de reanudación TLS. |
| ST-04, ST-08, ST-25, ST-26 | TASK-02-02, TASK-05-02, TASK-09-03 | Decisiones y commits independientes, transcript, residual, cruces, QR ligado y pérdida terminal. |
| ST-07, ST-28 | TASK-02-02, TASK-04-02, TASK-14-02 | Protección de claves, copia y restauración Android/Windows dentro de límites del perfil. |
| ST-09, ST-27, ST-39 | TASK-05-01, TASK-05-03, TASK-06-04, TASK-08-09 | Anti-replay y retirada de permisos y salidas ante expiración, revocación o generación nueva. |
| ST-10 | TASK-06-02, TASK-06-03, TASK-08-02, TASK-14-02 | Manifiesto, bloque, offset y prefijo inválidos no acreditan avance ni publicación. |
| ST-11, ST-20 | TASK-03-02, TASK-04-06, TASK-14-02 | Destino exclusivo, nombres y rutas, guardar ejecutable sin abrirlo ni ejecutarlo. |
| ST-12, ST-29, ST-40 | TASK-02-01, TASK-02-05, TASK-08-07, TASK-09-04, TASK-14-02 | Presión prehandshake/HTTP/QR y recursos reservados para control durante carga. |
| ST-13, ST-32 | TASK-08-07, TASK-08-09 | Agotamiento de espacio o marcadores, conservación de datos y reservas independientes. |
| ST-14, ST-15 | TASK-04-06, TASK-08-09, TASK-10-03 | Cancelación contra efectos, journal, reinicio y barrera retenida al borrar historial. |
| ST-16, ST-24, ST-38 | TASK-05-01, TASK-08-05, TASK-08-09, TASK-09-02 | Recibos limitados por actor y S*, cancelación atribuible en oculto después de confirmar T. |
| ST-17, ST-21 | TASK-08-05, TASK-08-08, TASK-08-10 | Reconciliación bajo vigencia y sin carga, pérdida de prueba y reloj incoherente. |
| ST-18, ST-33 | TASK-14-04, TASK-15-05 | Revisar dependencias y excluir banco, credenciales y bypass del candidato y artefacto final. |
| ST-19, ST-30, ST-31 | TASK-11-07, TASK-11-08, TASK-12-02, TASK-12-03 | Aislamiento efectivo MCP, defensa frente a instrucciones en datos e integridad y comparación A/B del Skill. |
| ST-34, ST-35, ST-36, ST-37 | TASK-02-01, TASK-05-01, TASK-05-02, TASK-06-02, TASK-14-02 | ALPN exactos en P y T, fallo cerrado, P inmutable, gate ligado al socket y S independiente. |
