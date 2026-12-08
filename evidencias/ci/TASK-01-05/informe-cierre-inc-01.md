# INC-01 — Informe de consolidación de infraestructura

**Estado:** verificación técnica de TASK-01-05 ratificada por el responsable; **INC-01 pendiente** de revisión, aprobación e integración del PR documental de esta evidencia. Fecha de registro: 07/12/2026 (Ecuador).

## Criterios y evidencia

| Criterio | Evidencia y resultado |
| --- | --- |
| G1 y entorno base | [Acta G1](../TASK-01-01/acta-g1.md); [verificación local](../TASK-01-02/resultado-verificacion.md). |
| CI positiva, negativa y cobertura | [TASK-01-03](../TASK-01-03/resultado-ci-positivo.md), [control negativo](../TASK-01-03/resultado-ci-negativo.md): runs `47960086752` y `47966864773`; 92.31 % de líneas del esqueleto inicial, no del producto. |
| APK y Windows | [TASK-01-04](../TASK-01-04/resultado-artefactos.md): builds de CI e inspección estructural estática de APK y ZIP Windows; sin instalación ni ejecución en destino. |
| Protección, PR e integración | [Configuración](configuracion-proteccion-main.md) y [resultado efectivo](resultado-proteccion-main.md): ruleset 28986466, PR #2 y #4 integrados, PR #3 y #5 cerrados sin merge. |
| Revisión y autoridad | La revisión técnica independiente anterior se reutilizó para PR #4 porque el árbol era idéntico. El responsable ratificó los resultados técnicos de TASK-01-05 y autorizó este cierre documental. La revisión formal externa académica, si la exige la asignatura, requiere confirmación con el profesor. |

El merge de sincronización no cambió contenido; el árbol aprobado es `9662ba45ce8169d2775a11d73c025e3e50019014`. `main` quedó en `919c0de0048987898583d85ecb71473172ff8888` antes de este PR documental. El control #5 acreditó un check Ubuntu obligatorio fallido y estado `BLOCKED` sin conflictos ni divergencia; no se intentó merge. Se conservaron las ramas y los worktrees experimentales.

## Autorías y límites

Codex realizó la planificación G0/G1 y las primeras verificaciones de CI. Durante su límite de uso, Gemini 4 Hydrogen mediante Antigravity ejecutó la validación positiva, inspección estática de artefactos y control negativo inicial, con su autoría conservada en la bitácora y evidencias. Codex retomó la sincronización de historiales, integración de PR #4 y demostración de protección con PR #5. La revisión independiente no se atribuye al autor del cambio.

La cobertura de 92.31 % se limita a `lib/main.dart` del esqueleto; no mide funciones LocalDrop. La inspección de binarios valida estructura, no funcionamiento ni seguridad. La interoperabilidad Android–Windows, pruebas físicas, transporte seguro y ADR-06 siguen sin demostración técnica. INC-02 no se ha iniciado.

## Condición de cierre

La documentación queda lista para revisión en un PR propio. **No declarar INC-01 cerrado** hasta que ese PR tenga sus checks requeridos aprobados, revisión y aprobación humana, integración en `main`, y se constaten los criterios reales de aceptación de INC-01. Cualquier exigencia académica adicional de revisión externa debe quedar resuelta o registrada como pendiente.
