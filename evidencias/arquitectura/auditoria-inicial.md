# Auditoría inicial de arquitectura v0.3

**Fecha** 07-12-2026\
**Rama** `planificacion_de_proyecto`\
**HEAD de referencia** `687411afd95a6419bf50011c4e14a16d3791d9e4`\
**SHA-256 de `docs/arquitectura.md` v0.3** `80ead963a5d92c9a230554ec876c1eb553d18bc2b2634a131c438faca900b7b9`

Síntesis del informe entregado antes de la autorización de correcciones. La SDD v1.0 fue la fuente normativa. Se leyeron la propuesta, la especificación, los escenarios, la arquitectura, la bitácora y las dos matrices BDD. Mermaid 11.16.0 aceptó ocho diagramas. El chequeo independiente contrastó los 102 identificadores con el JSON BDD y corroboró 121 definiciones y 216 casos. La evaluación de APIs fue documental. Dictamen inicial **Requiere correcciones**. El árbol de trabajo y los siete hashes de entrada se conservaron durante esa auditoría.

Las líneas de la tabla corresponden a la v0.3 identificada por el hash anterior.

| Hallazgo | Gravedad | Arquitectura v0.3 | Evidencia y consecuencia |
| --- | --- | --- | --- |
| ARQ-01 | Alta | 512–521 | El journal no cerraba el punto decisivo entre visibilidad, cancelación y confirmación. Podía quedar un objeto visible de pertenencia indeterminada. |
| ARQ-02 | Alta | 282–284, 483–504 | El primer checkpoint no podía representar por sí solo una aceptación ya concedida con offset cero. |
| ARQ-03 | Alta | 388–397, 516, 536 | Faltaba conservar explícitamente evidencia de reconciliación cuando el receptor termina antes de que el emisor conozca el último ACK. |
| ARQ-04 | Alta | 124–133, 318, 495–498, 521 | Descartar callbacks tardíos dejaba abierta la posibilidad de efectos de I/O o commits persistentes incompatibles. |
| ARQ-05 | Alta | 168, 318 | Un coordinador por proceso no garantizaba un único servicio y turno por instalación. |
| ARQ-06 | Alta | 57, 188–192, 283 | El ciclo de vida podía leerse como ligado a la operación autorizada aunque hacía falta escuchar antes del primer contacto. |
| ARQ-07 | Alta | 400, 536 | Faltaba resolver o reconocer el instante desconocido de suspensión y el retroceso del reloj civil. |
| ARQ-08 | Alta | 534–536 | La reserva no distinguía todos los recursos por rol ni cómo persistir resultados ante disco lleno. |
| ARQ-09 | Alta | 123, 253, 282–284, 530 | La revalidación exigida no definía cómo vincular la fuente mutable al contenido revisado. |
| ARQ-10 | Media | 119–120, 188–192, 234 | Faltaban reglas explícitas para HTTP directo, redirecciones y revalidación al reutilizar. |
| ARQ-11 | Media | 126, 225–232, 380–398 | La solicitud de reanudación del receptor carecía de ruta asignada en el diseño. |
| ARQ-12 | Media | 219–221, 691 | El banco provisional carecía de una frontera de composición verificable en release. |
| ARQ-13 | Media | 430–475, 536 | El ER podía trasladarse a un esquema físico con claves globales y dependencia indebida del historial. |
| ARQ-14 | Media | 590–595 | El scaffolding heredaba el mínimo 24 de Flutter frente a API 29 ratificado. |
| ARQ-15 | Baja | 135–153, 300–312, 335–376 | Los diagramas requerían distinguir tipos de flechas y representar los caminos de recepción, confirmación y recuperación. |

Continúa en la [matriz de cierre](matriz-cierre.md) y el [informe posterior](informe-posterior.md).
