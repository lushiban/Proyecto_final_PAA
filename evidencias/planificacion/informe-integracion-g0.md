# LocalDrop — Informe de integración y revisión G0

**Fecha:** 07/12/2026 · **Rama:** `planificacion_de_proyecto` · **Estado:** listo para revisión humana de la planificación.

## Integración y diferencias

Los **13 documentos locales** coincidieron con sus SHA-256 de entrada y las **13 copias candidatas** con sus SHA-256 de salida. No hubo archivos divergentes que exigieran resolver conflictos. La bitácora local era el prefijo exacto de la candidata. Los dos archivos del paquete se archivaron como evidencia histórica de la intervención sobre copias y conservan sus bytes. [Informe de copias](integracion-copias.md) · [Hashes de copias](validacion-copias.json) · [Verificación del checkout](validacion-integracion-g0.json).

| Archivo o grupo | Integración local |
| --- | --- |
| [Propuesta](../../docs/propuesta.md) | Alcance ratificado, incluido lote, FIFO, recuperación y mTLS. Condensada a una página A4 en una maquetación de comprobación con Arial 10,5 pt. |
| [AGENTS.md](../../AGENTS.md) | Línea base vigente, vigencia y gate T, precedencia normativa y permisos G0/G1. Se identificó la ubicación real del Skill. |
| [Plan](../../spec/plan.md) y [tareas](../../spec/tasks.md) | v0.2 listas para revisión G0. Se actualizaron fuentes, puertas, responsables CT/ST, correspondencia SPK, evidencia académica y comprobación de candidato y release. |
| [Investigación](../../docs/investigacion.md) | INV-01–04 y metodología sincronizados. El anexo conserva sus propuestas históricas. |
| [MCP](../../docs/mcp.md) y [diseño Skill](../../docs/agent_skill.md) | API v1.1 y seguridad v1.0 como fuentes. Cinco tools, Python/stdio y permisos conservados. SDK exacto, activación y mejora siguen en sus tareas. |
| [Bitácora](../../docs/bitacora_ia.md) | Entrada candidata incorporada una vez. Se añadió el registro de la integración local al final. |
| SDD v1.3, arquitectura v1.2, API v1.1 y seguridad v1.0 | Conservaron el SHA-256 inicial. El valor candidato de 1 MiB de la SDD se contextualiza en el plan. El bloque lógico ratificado por ADR-08 y API sigue siendo 2 MiB. |
| [BDD](../../spec/escenarios.feature) | Se actualizó un comentario que aún citaba SDD v1.1. Definiciones, etiquetas, pasos y filas conservaron el mismo texto y posiciones. SHA-256 inicial `29eaac1a34b1e53dec05b325e485628c2be08647f1584b37b09ccd2b5813475d`; final `beff9b33283921ab1882a749aab5f496b8a9227f3f8f235ecdd5b67765cf3fca`. |
| [README](../../README.md) y [retrospectiva](../../docs/retrospectiva.md) | Se alinearon con la fase de planificación. Instalación del producto, capturas, equipo definitivo, release y retrospectiva final se completarán con evidencia. |
| Otros archivos | El SKILL.md v0.1 existe y enumera las mismas cinco herramientas del diseño MCP. Se conservaron su contenido y permisos. No se encontró configuración MCP del proyecto en las ubicaciones inspeccionadas. El directorio de workflows contiene solo `.gitkeep`. `.env.example` solo contiene comentarios y `.gitignore` conserva sus reglas. Código y evidencias históricas de BDD, arquitectura, API y seguridad se verificaron por hash. |

## Grafo y trazabilidad

Se comprobaron **89 tareas**, **16 incrementos** y **180 aristas**, iguales a las del backlog de entrada. El recorrido topológico no encontró ciclos ni dependencias inexistentes. La raíz es TASK-00-01 y la mayor profundidad es de 45 tareas. G0–G5 permanecen separados.

- **G2** corresponde a TASK-02-06. Requiere los resultados críticos SP-01–05 y SPK-SEC-01–06, incluidas las garantías obligatorias de TLS, ALPN/gate, recursos, almacenamiento y durabilidad. Después de la decisión humana se puede integrar el producto dependiente. El grafo comprueba que TLS de producto y el candidato dependen de G2, y que G2 puede evaluarse sin candidato ni release.
- **SPK-SEC-07** comprueba la interoperabilidad del producto y el candidato en INC-14. TASK-15-05 verifica también el artefacto final tras la autorización G5. ADR-06 permanece abierto hasta disponer del conjunto de evidencias, incluidas las de Android y Windows y la exclusión del banco provisional del release.
- **ARQ-01, ARQ-08 y ARQ-14** permanecen pendientes técnicos: publicación exclusiva atribuible, reservas y capacidad efectiva, y comprobación de plataformas mínimas.

Las fichas citan **102/102 identificadores** de la SDD. **143/143 títulos BDD** coinciden literalmente con el índice oficial, incluida la línea correspondiente. Los **121 IDs previos** se conservan y los **22 restantes** están vinculados. La relación entre el índice y las fichas es recíproca. RNF-11 y RNF-12 se trazan a revisión técnica, arquitectura y pruebas.

Se cotejaron los oráculos de **38 CT y 40 ST** con el alcance de sus tareas. Entre los ajustes, CT-29 queda en negociación y sondeos, CT-21 en validación y publicación de producto, CT-28 en journal/cancelación y CT-38 en transporte, control y capacidad. ST-18/33 quedan en inspección de candidato/release y ST-19/30/31 en aislamiento MCP y evaluación del Skill. Las asignaciones describen qué se deberá probar. La evidencia funcional de estos oráculos se obtendrá durante las tareas autorizadas. [Matriz CT/ST](../../spec/tasks.md#9-correspondencia-de-contratos-y-oráculos-técnicos).

## Verificaciones reproducibles

| Comprobación | Resultado |
| --- | --- |
| Cucumber Gherkin 43.0.0 / Messages 35.0.0 | 97 escenarios, 46 outlines, 143 definiciones, 272 casos y 175 filas. Sin incidencias, parámetros sin resolver ni duplicados. |
| Mermaid 11.16.0 / jsdom 30.1.2 | 22 diagramas en siete documentos. Los 22 parsearon y el control negativo fue rechazado. El primer comando incluyó `spec/tasks.md`, que carece de diagramas y activa la guarda del validador. Se repitió seleccionando archivos con bloques Mermaid. |
| API y seguridad | 13 ADR, 19 endpoints, 38 CT, 40 ST, 15 TH y siete spikes. Los dos ejemplos HTTP del gate y sus controles textuales pasaron. |
| JSON, JCS y fixtures | 17 ejemplos API validados con el verificador local. Los transcripts de 550, 578 y 847 B reproducen sus tres SHA-256 históricos. |
| Grafo, índice BDD y MCP | 89 tareas acíclicas, 16 incrementos, G0–G5 y cinco herramientas declaradas iguales en los dos catálogos. |
| Referencias e integridad | Rutas locales y anclas del conjunto vigente comprobadas. Se verificaron los hashes de los insumos y archivos históricos y se ejecutaron las dos variantes de `git diff --check`. |

Los comandos exactos son reproducibles con Node 24.20.0 y las instalaciones locales ya disponibles. Los argumentos de herramientas se indican como variables para evitar rutas personales en la evidencia. `$backlogEntrada` es el `spec/tasks.md` anterior a la integración identificado por el hash de entrada del paquete.

```powershell
node evidencias/bdd/validar-gherkin.cjs $paquetesGherkin spec/escenarios.feature spec/spec.md $salidaGherkin
$diagramas = rg -l '^```mermaid\s*$' docs spec
node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON evidencias/api/validar-mermaid.mjs $mermaidCore $jsdom @diagramas
node evidencias/api/validar-api.cjs
node evidencias/seguridad/validar-transcript.cjs
node evidencias/seguridad/validar-gate-t.cjs
node evidencias/planificacion/verificar-g0.cjs $salidaGherkin $backlogEntrada
git --no-optional-locks diff --check
git --no-optional-locks diff --cached --check
```

## Rúbrica académica y estado de evidencia

Se revisó el PDF original del profesor, siete páginas, especialmente §§2, 4–8, 10 y 11. SHA-256 `51a5a76bfb18fcb9ea46669f544a4385760a30d6e8addd2af792cacba4099b1e`. La tabla vincula el diseño actual y la futura evidencia exigida.

| Obligación | Evidencia de planificación | Ejecución y evidencia prevista |
| --- | --- | --- |
| Idea, alcance, equipo y acceso del profesor (§§2, 5, 7) | Propuesta alineada y maquetación de una página comprobada. | TASK-00-06 confirma pareja o acuerdo del profesor para modalidad individual, acceso de lectura desde la propuesta o carácter público y responsables. No se verificaron permisos en GitHub. |
| Aplicación funcional, frontend, asincronía, datos persistentes y flujo completo (§§3–5) | SDD, MVVM, puertos, almacenamiento, API y criterios AC. | INC-03–10 y 14. Código, pruebas, SQLite, evidencia física Android↔Windows y demo con datos sintéticos. |
| SDD, BDD, arquitectura, API y seguridad (§§4–5) | SDD y contratos ratificados documentalmente, 143 definiciones compiladas, diagrama, ADR y modelo de 15 amenazas. `.env.example` revisado. | TASK-02-01–06, INC-05/08 y 14. Controles de entrada, claves, dependencias, mínimo privilegio, viabilidad y revisión del artefacto. |
| TDD, linter, revisión de PR y cobertura (§§2, 4–5, 7) | Método de verificación y oráculos trazados en plan y tareas. | INC-01, tareas TDD y TASK-14-03. Evidencia RED–GREEN–REFACTOR, unitarias y al menos un flujo principal automatizado, cobertura, análisis y revisiones y aportes de ambos integrantes cuando corresponda. |
| CI/CD, `main` protegida y artefacto (§§4, 5, 7) | Checks y protección previstos. | TASK-01-03–05 y TASK-14-04. Análisis, pruebas y build en cada PR, CI verde y APK; build Windows según el plan. |
| MCP y Skill propio (§4) | Diseño MCP, cinco herramientas y SKILL.md v0.1 existente. | INC-11 registra uso real, pruebas y aislamiento. INC-12 acredita activación y mejora con comparación controlada. |
| Investigación aplicada (§6) | INV-01–04, fuentes y metodología. | INC-13 conserva mediciones, errores, resultados y límites, comprobación independiente y enlaces a commits/PR. |
| Bitácora y tres errores reales (§8) | Bitácora con casos registrados, entre ellos clasificación incorrecta del dialecto, error de sintaxis en un borrador Gherkin, falso desajuste del comparador de diagramas y omisión de IDs FL en un validador. | TASK-15-02 consolida revisión humana, detección y corrección con evidencia. El requisito académico se revisa junto a la defensa. |
| README, licencia, créditos y retrospectiva (§§5, 7) | README de fase inicial y retrospectiva de planificación. | TASK-15-01/02 completa instalación, capturas, equipo, licencia, créditos y lecciones respaldadas por resultados. |
| Release v1.0 y defensa (§§7, 10–11) | G4, G5 y plan de entrega trazados. | TASK-15-03–05. Artefacto comprobado, tag/release autorizado y verificado, demo en vivo y respaldo grabado, PR real, pipeline, MCP e investigación, y preguntas individuales. |

Estas comprobaciones sustentan la preparación documental de G0. El funcionamiento del producto, las garantías técnicas y los resultados académicos de ejecución tienen evidencias futuras asignadas.

## Git, alcance y siguiente decisión

HEAD se mantuvo en `687411afd95a6419bf50011c4e14a16d3791d9e4`. El índice Git conservó el hash y permanece sin cambios preparados. Los cambios preexistentes ajenos a la integración y los archivos históricos se conservaron. El registro diferencia el estado inicial y final y los hashes por archivo. [Estado y hashes](validacion-integracion-g0.json).

Primera tarea después del G0 humano: **TASK-01-01**, decisión humana de G1 en el [backlog](../../spec/tasks.md#task-01-01--autorizar-transición-y-g1). Tras G1, la primera tarea de entorno es TASK-01-02. La recomendación es revisar y aprobar G0 en TASK-00-06, confirmando equipo, acceso del profesor y responsables.

**Dictamen:** La planificación de LocalDrop se encuentra preparada para aprobación humana G0. Los contratos, requisitos, instrucciones, plan y tareas son coherentes. Las incertidumbres técnicas están representadas mediante spikes y pruebas futuras. ADR-06 permanece abierto técnicamente. El desarrollo podrá comenzar después de la autorización G1.
