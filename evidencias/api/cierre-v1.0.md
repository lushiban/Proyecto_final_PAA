# Cierre documental de LocalDrop API v1.0

**07/12/2026. Planificación en `planificacion_de_proyecto`.** La revisión corrigió los 14 hallazgos de v0.3, validó la candidata v0.4 y promovió el mismo contrato a v1.0. Los 18 endpoints, D01–D09 y los 13 ADR se conservan. Las correcciones autorizadas incorporan los nombres de 1024 B, la exención de fuentes ya confirmadas, las ventanas terminales de 30 s/24 h, la cancelación autenticada en equipos ocultos y la barrera anticipada de oferta.

## Cambios normativos y de diseño

- **SDD v1.2.** Se conservan 102 IDs. Cambiaron 15 entradas, documentadas con texto anterior y nuevo en [el registro normativo](cambios-sdd-v1.2.md).
- **BDD.** Se preservaron las 131 definiciones y 230 casos anteriores mediante comparación de AST y casos compilados. Las cinco definiciones nuevas agregan 22 casos sobre nombres, fuentes, recibo terminal, ocultación y cancelación adelantada. [Trazabilidad BDD v1.2](../bdd/matriz-trazabilidad-v1.2.json).
- **Arquitectura v1.1.** Se sincronizaron la secuencia de continuación, el modelo de evidencia, las barreras, el listener y el destino seguro, con 13 ADR y política D preservados. [Cierre de arquitectura](../arquitectura/cierre-v1.1-api.md).
- **API.** Quedan definidos los estados, idempotencia, efectos, pérdida de respuestas, scope de lectura, perfil HTTP, temporizadores por fase, UDP/QR y métricas. El contrato de recibos usa evidencia durable sin reabrir el terminal receptor. El control usa las rutas existentes.
- **Decisiones D01–D09.** Se conservan HTTPS/HTTP 1.1 y REST, UDP/HTTPS en 45454/45455 y cadencia de 3 s, LD1, polling de 1 s, JCS/SHA/UUIDv4, PUT por bloque, presupuestos y plazos salvo cambios expresos, control bidireccional y métricas por rol. La reserva dedicada de anticipados se concretó en 10 por identidad y 128 por dispositivo como decisión de diseño dentro de API-05.

## Verificación

| Comprobación | Resultado |
| --- | --- |
| Gherkin oficial | 93 escenarios individuales en ambas versiones; 38 → 43 esquemas; 137 → 159 filas; 131 → 136 definiciones; 230 → 252 casos. Cero incidencias o nombres duplicados. |
| Mermaid oficial | 3/3 API y 8/8 arquitectura. Un diagrama arquitectónico cambió; los otros siete son idénticos. Control negativo rechazado. |
| JSON y JCS | 17 ejemplos, QR aparte, restricciones cruzadas, negativos de sintaxis/representación, SHA-256 y vectores de canonicalización para fixtures. |
| Tamaños | Cotas 61 531 B canónico y 61 679 B oferta compacta. Alternativa sobreescapada sintética de 273 867 B rechazada por presupuesto de entrada. Conservados los topes 64/256 KiB. B = 2 MiB; 250 bloques por archivo y 521 por lote. |
| Inventarios | Coinciden catálogo de 18 endpoints, 31 oráculos de contrato, 102 identificadores y 13 ADR. |

[Matriz de 18 endpoints](matriz-endpoints.md) · [Cierre de 14 hallazgos](matriz-cierre.md) · [31 CT](trazabilidad-ct.md) · [Trazabilidad normativa](matriz-trazabilidad.md) · [Resultados y hashes](resultado-validacion-v0.4.json) · [Reproducción](reproduccion.md).

## Estado del repositorio y próximos hitos

Se editaron `docs/api.md`, `spec/spec.md`, `spec/escenarios.feature`, `docs/arquitectura.md` y `docs/bitacora_ia.md`. Las evidencias nuevas se ubican en `evidencias/api/` y los resultados de v1.2/v1.1 se añadieron a `evidencias/bdd/` y `evidencias/arquitectura/`. La auditoría original se conserva byte por byte.

El HEAD inicial es `687411afd95a6419bf50011c4e14a16d3791d9e4`. Ramas, índice y archivos protegidos se comprueban en los resultados. Se preservaron modificaciones preexistentes fuera del alcance. Sin operación de Git de escritura ni ejecución del runtime.

Mensajes sugeridos para revisión posterior: `docs: close LocalDrop API v1.0 and align normative contracts` y `docs: record API closure evidence and validation`.

ADR-06 permanece parcial y obligatorio. Bootstrap, criptografía, identidad, certificados, pairing y revocación se detallarán en seguridad. Perfil HTTP real, interfaces UDP, QR físico, permisos, memoria, durabilidad, publicación, persistencia y métricas requieren evidencias técnicas posteriores. [Criterios de ensayo y riesgos](decisiones-pendientes.md).

**API de LocalDrop v1.0 ratificada como contrato documental, coherente con SDD v1.2, BDD actualizado y arquitectura v1.1. Mecanismos criptográficos definitivos y validación técnica pendientes.**
