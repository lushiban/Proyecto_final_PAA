# LocalDrop — Ratificación humana de G0

**Fecha:** 07/12/2026 · **G0:** aprobada por el usuario · **G1:** pendiente en TASK-01-01.

## Declaración del usuario

> Ratifico la línea base documental de LocalDrop para G0.
>
> Modalidad: Individual, autorizado por el profesor.
>
> Acceso del profesor: Repositorio público

Se registra la autorización del profesor para la modalidad individual como **declaración del usuario**. No se aportó un comprobante independiente de esa autorización. La visibilidad pública del repositorio sí se verificó mediante una consulta sin iniciar sesión a GitHub, que devolvió HTTP 200 e indicó visibilidad pública. El remoto `origin` coincide con el repositorio declarado. Queda sin acreditar un acceso efectivo del profesor. [Repositorio](https://github.com/lushiban/Proyecto_final_PAA) · [Comprobaciones de integración](preparacion-integracion-main.md).

## Línea base aprobada

- [SDD v1.3](../../spec/spec.md) y [BDD vigente](../../spec/escenarios.feature). 102 IDs, 143 definiciones, 272 casos compilados y 175 filas de ejemplos.
- [Arquitectura v1.2](../../docs/arquitectura.md), [API v1.1 definitiva](../../docs/api.md) y [seguridad v1.0](../../docs/seguridad.md). 13 ADR, 19 endpoints, 38 CT, 40 ST y 15 amenazas.
- [Plan v0.2](../../spec/plan.md), [backlog v0.2](../../spec/tasks.md) e [instrucciones](../../AGENTS.md). 89 tareas, 16 incrementos, 180 dependencias y puertas G0–G5.
- [Propuesta](../../docs/propuesta.md), [investigación](../../docs/investigacion.md), [MCP](../../docs/mcp.md), [Skill](../../docs/agent_skill.md) y [bitácora](../../docs/bitacora_ia.md). Se conservan las cinco herramientas previstas, `localdrop-protocol-verification` y los [siete spikes](../seguridad/spikes-adr06-v1.0.md).

## Responsabilidades

| Rol | Responsable |
| --- | --- |
| Responsable del proyecto | Usuario |
| Desarrollo | Usuario, asistido por agentes |
| Agente principal | Codex |
| Revisión técnica asistida | Agentes o herramientas autorizadas |
| Aprobación humana | Usuario |
| Evaluación académica | Profesor de la asignatura |

Las revisiones asistidas se registran como tales. Si la asignatura exige revisión por un tercero para la modalidad individual, se confirmará con el profesor antes de dar ese requisito por satisfecho.

## Alcance de la decisión

El usuario cierra la planificación documental con TASK-00-06. ARQ-01, ARQ-08 y ARQ-14 siguen pendientes técnicos. **ADR-06 permanece abierto técnicamente** hasta demostrar las garantías del adaptador, la interoperabilidad Android↔Windows y los criterios del artefacto final. G2–G5 quedan pendientes. G1, el inicio de implementación y las actuaciones de Git requieren sus propias autorizaciones. [Integración previa y evidencias](informe-integracion-g0.md) · [Validaciones anteriores](validacion-integracion-g0.json).
