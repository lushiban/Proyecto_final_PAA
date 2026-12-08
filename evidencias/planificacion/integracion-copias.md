# LocalDrop — Integración de copias y revisión G0

**Estado:** candidata documental del 07/12/2026, no aplicada al repositorio. Revisión humana y verificación local pendientes.

## Qué contiene el paquete

- 13 documentos en sus rutas previstas; las cinco fuentes ratificadas (SDD, BDD, arquitectura, API y seguridad) se preservan exactamente.
- Siete documentos derivados actualizados: propuesta, AGENTS, investigación, MCP, Agent Skill, plan y tareas. Plan/tareas pasan a v0.2 candidata. La bitácora se conserva íntegra y se añade una entrada identificable.
- `validacion-copias.json` registra los hashes SHA-256 de entrada y salida. No reemplazar archivos locales cuyo hash de entrada difiera; conciliar cambios ajenos.

## Correcciones principales

| Documento | Integración |
| --- | --- |
| Propuesta | Lotes múltiples, FIFO, QR, recuperación y seguridad obligatorios; compresión y demás ampliaciones fuera del alcance. |
| AGENTS | Línea base vigente, permisos, gate T, expiración, RN-16, recibos y marcadores; G0/G1 no autoaprobados. |
| Plan | 16 incrementos y seis gates preservados. SPK-SEC-01–07 vinculados con tareas y ARQ-01/08/14; G2 admite integración tras evidencia crítica, cierre técnico completo depende también de candidato/release. |
| Tasks | 89 IDs y dependencias conservados; índice BDD 121→143 por título literal, asignaciones recíprocas, matriz CT/ST candidata y criterios actualizados. |
| Investigación | INV-01–04 conservados; mTLS y ALPN ratificados; alternativas históricas no autorizan sustitución. Anexo histórico preservado salvo aviso editorial inicial. |
| MCP | Cinco tools y permisos sin cambios; manifiesto según API v1.1; distinguir presupuestos de MCP y de red; recuperación, evidencias y aislamiento. |
| Skill | Oráculos sincronizados; sin cambios de permisos ni afirmaciones de activación/mejora. |
| Bitácora | Apéndice de esta intervención, sin alterar historial. |

## Validaciones realizadas sobre las copias

- Recuento textual estructurado de BDD: 97 escenarios, 46 outlines, 175 filas de Examples = 272 casos; 143 títulos únicos. No se ejecutó el compilador oficial.
- 121 títulos antiguos del backlog local aparecen exactamente en BDD vigente. Los 22 restantes tienen IDs locales añadidos. Se comprobó reciprocidad de fichas e índice.
- Grafo de 89 tareas: sin ciclos, sin dependencias inexistentes; aristas conservadas.
- Catálogo API: 19 rutas; CT-01–38 y ST-01–40 presentes. La matriz nueva asigna grupos de responsabilidad; no constituye prueba de cobertura semántica/funcional.
- Cinco archivos ratificados y 13 entradas originales intactos por comparación binaria. No se reejecutaron Mermaid, JCS ni Gherkin oficial; las evidencias previas reportadas no son validaciones de esta intervención.

## Cumplimiento académico: trabajo pendiente

| Obligación | Trabajo previsto |
| --- | --- |
| Frontend, datos, arquitectura, API, asincronía | INC-03–10 e INC-14 |
| SDD/BDD, pruebas y revisión | INC-00, TDD transversal, INC-14 |
| CI análisis/pruebas/build por PR, main protegida | INC-01, verificación transversal e INC-15 |
| MCP real, cinco herramientas y seguridad efectiva | INC-11 |
| Skill: activación y mejora con evidencia | INC-12 |
| Investigación aplicada, resultados y commits/PR | INC-13 |
| Secretos, dependencias, modelo de amenazas | INC-02, 05, 08, 14 y 15 |
| README, licencia/créditos, retrospectiva, release, demo | INC-15 |
| Bitácora, revisión humana y al menos tres errores reales del agente | Transversal, consolidación INC-15 |

Fuente académica: Proyecto_Final.pdf, §§4–8 (pp. 3–5). La propuesta tiene objetivo académico de una página; revisar extensión final en el formato de entrega. Verificar acceso profesor, equipo o autorización de trabajo individual y condiciones de revisión de PR. Nada de lo planificado acredita por sí mismo cumplimiento.

## Qué no se ha modificado ni comprobado

Se conservaron los cinco contratos incluso donde mantienen encabezados o referencias históricas (por ejemplo, encabezado BDD menciona v1.1 y SDD §4.3 conserva referencia de 1 MiB candidata; el diseño ratificado es 2 MiB). Codex debe distinguir contexto histórico de referencia vigente y corregir solo metadatos editoriales si procede, registrando nuevos hashes. No se puede verificar repo, rama, HEAD, permisos, README, retrospectiva, SKILL.md efectivo, configuración MCP/CI, informes ni evidencias locales no adjuntos. No se efectuó auditoría criptográfica nueva ni pruebas de red. La matriz CT/ST y la granularidad de responsabilidades requieren revisión semántica local, no solo conteos.

## Aplicación

1. Extraer fuera del repo. Inspeccionar diff y comparar hashes originales con los archivos locales. No sobrescribir si hay discrepancia.
2. Integrar exclusivamente los siete derivados y el apéndice de bitácora tras revisión. Conservar fuentes ratificadas y evidencias históricas. Añadir estas evidencias de copias si el usuario lo autoriza.
3. Ejecutar validaciones documentales oficiales disponibles y comprobar trazabilidad, contratos y dependencias. Revisar README, SKILL.md, CI y archivos no aportados. No instalar paquetes sin autorización.
4. Presentar cambios y bloqueos para G0 humano. Primera decisión de desarrollo posterior: TASK-01-01 (G1), luego 01-02, 01-03, 01-04/05 según dependencias. No comenzar implementación por inferencia.

**Dictamen:** candidata preparada para revisión G0, no certificación del repositorio ni aprobación humana. ADR-06 permanece abierto técnicamente.
