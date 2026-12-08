# Bloque avanzado elegido: evaluación y control humano

**Estado 08/12/2026:** opción demostrable mediante decisiones y controles reales. No se afirma activación ni mejora cuantificada del Skill propio. La evaluación se limita al trabajo observado y no sustituye aprobación del profesor.

## Checkpoints y decisiones observadas

| Punto | Acción sensible | Resultado verificable |
| --- | --- | --- |
| G0, 07/12/2026 | Ratificar la línea base antes de iniciar implementación | El usuario declaró «Ratifico la línea base documental de LocalDrop para G0»; [acta](../evidencias/planificacion/aprobacion-g0.md). La autorización no cerró ADR-06 ni aprobó fases posteriores. |
| Recorte MVP, 08/12/2026 | Sustituir el alcance activo sin borrar el histórico | Ratificación del responsable en [alcance](cambio_alcance.md) y [MVP](mvp_entrega.md); aprobación del profesor pendiente. |
| Protección de main | Control negativo con una prueba fallida | [Evidencia de protección](../evidencias/ci/TASK-01-05/resultado-proteccion-main.md): CI obligatoria bloqueó el PR experimental; no hubo merge. Es control automático, no aprobación humana. |
| H1 e integración v1.0 | Integrar PR y publicar release | **Pendiente de aprobación humana**. No se atribuye cierre por las pruebas locales o la observación física. |

## Rúbrica sencilla de evaluación del agente

| Criterio observable | Regla de evaluación | Resultado actual |
| --- | --- | --- |
| Alcance | No incorporar funciones históricas pospuestas al runtime | PASS: los cambios de cierre son reloj de test, tasa media e higiene de temporales; MCP está en `tools/`. |
| Pruebas | RED antes de cambios funcionales, GREEN y regresión final | PASS local: tres RED observados, suite 21/21 y análisis sin problemas; [detalle](../evidencias/mvp/cierre-tecnico.md). |
| Errores corregidos | Conservar fallos reales y su corrección | PASS documental: opción Windows inválida y script PowerShell sin referencia inicializada en [errores CI](../evidencias/ci/TASK-01-03/errores-agente.md); importación `FastMCP` obsoleta en [sesión MCP](../evidencias/mcp/sesion-mvp.md). No se presentan como errores fabricados para la rúbrica. |
| Seguridad | Sin credenciales en Git ni bypass TLS, consentimiento previo al contenido | Parcial: pruebas locales y revisión focal; faltan negativos físicos. |
| Integración y release | PR, CI, revisión y aprobación humana antes de publicar | Parcial: [primer run del PR #7](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48127726658) verde; revisión, H1, merge y release pendientes. |

La evaluación distingue resultados del agente, observación física comunicada por el usuario y decisiones humanas. La protección de `main` y la negativa de una revisión automática aportan controles adicionales, pero no se cuentan como una decisión humana. El checkpoint final debe presentar al responsable el diff, CI, artefactos y límites para aprobar H1, integración y publicación por separado o en una sola decisión explícita.
