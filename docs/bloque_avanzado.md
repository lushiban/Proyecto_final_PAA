# Bloque avanzado elegido: evaluación y control humano

**Estado 08/12/2026:** opción demostrable mediante decisiones y controles reales. La prueba del Skill y sus límites se registran en [su guía](agent_skill.md). La evaluación se limita al trabajo observado y no sustituye aprobación del profesor.

## Checkpoints y decisiones observadas

| Punto | Acción sensible | Resultado verificable |
| --- | --- | --- |
| G0, 07/12/2026 | Ratificar la línea base antes de iniciar implementación | El usuario declaró «Ratifico la línea base documental de LocalDrop para G0»; [acta](../evidencias/planificacion/aprobacion-g0.md). La autorización no cerró ADR-06 ni aprobó fases posteriores. |
| Recorte MVP, 08/12/2026 | Sustituir el alcance activo sin borrar el histórico | Ratificación del responsable en [alcance](cambio_alcance.md) y [MVP](mvp_entrega.md); aprobación del profesor pendiente. |
| Protección de main | Control negativo con una prueba fallida | [Evidencia de protección](../evidencias/ci/TASK-01-05/resultado-proteccion-main.md): CI obligatoria bloqueó el PR experimental; no hubo merge. Es control automático, no aprobación humana. |
| H1 e integración v1.0 | Cerrar H1, integrar PR y publicar release | El usuario [aprobó H1 y el merge de #7](../evidencias/mvp/aprobacion-h1.md), declaró que aún no probó los artefactos candidatos y no autorizó publicar release. |

## Rúbrica sencilla de evaluación del agente

| Criterio observable | Regla de evaluación | Resultado actual |
| --- | --- | --- |
| Alcance | No incorporar funciones históricas pospuestas al runtime | PASS: los cambios de cierre son reloj de test, tasa media e higiene de temporales; MCP está en `tools/`. |
| Pruebas | RED antes de cambios funcionales, GREEN y regresión final | PASS local: tres RED observados, suite 21/21 y análisis sin problemas; [detalle](../evidencias/mvp/cierre-tecnico.md). |
| Errores corregidos | Conservar fallos reales y su corrección | PASS documental: opción Windows inválida y script PowerShell sin referencia inicializada en [errores CI](../evidencias/ci/TASK-01-03/errores-agente.md); importación `FastMCP` obsoleta en [sesión MCP](../evidencias/mcp/sesion-mvp.md). No se presentan como errores fabricados para la rúbrica. |
| Seguridad | Sin credenciales en Git ni bypass TLS, consentimiento previo al contenido | Parcial: pruebas locales y revisión focal; faltan negativos físicos. |
| Integración y release | PR, CI, revisión y aprobación humana antes de publicar | Parcial: [CI del PR #7](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48129500253) verde sobre `cd2b532`; [H1 y merge autorizados](../evidencias/mvp/aprobacion-h1.md). Release, prueba física del candidato y revisión externa pendientes. |

La evaluación distingue resultados del agente, observación física comunicada por el usuario y decisiones humanas. La protección de `main` y la negativa de una revisión automática aportan controles adicionales, pero no se cuentan como una decisión humana. El checkpoint final debe presentar al responsable el diff, CI, artefactos y límites para aprobar H1, integración y publicación por separado o en una sola decisión explícita.

## Entregables paralelos integrados

La [evaluación de Claude](agentic_evaluacion.md) aporta extractos sanitizados y correcciones contrastadas. La categoría de migración del SDK figura también en el trabajo previo y se contabiliza una sola vez. El PR académico requiere una decisión humana propia. H1 y la aprobación de merge de #7 corresponden al candidato Flutter.