# Evaluación de asistencia agéntica en LocalDrop

La entrega paralela de Claude siguió el alcance y las prohibiciones fijadas por el responsable. El agente implementó y ejecutó sus verificaciones, registró errores y pidió continuar tras compactación. La revisión de integración verifica sus artefactos. La aprobación del PR nuevo corresponde al responsable. Los controles del SDK, del clasificador y de CI son decisiones automáticas. G0, el recorte, H1 y el merge de #7 tienen evidencia humana en el [bloque avanzado](bloque_avanzado.md).

## Incidentes revisados

| Caso | Observación | Corrección contrastada |
| --- | --- | --- |
| E1 | Import de `mcp.server.fastmcp` fallido con el SDK 2.x. | `MCPServer` en la versión fijada. La categoría ya se registró en la sesión MCP mínima. |
| E2 | `InvalidSignature` al registrar una respuesta estructurada de tipo `dict` genérico. | Modelo Pydantic `ToolResult`; la sesión lee la respuesta estructurada. |
| E3 | `FileNotFoundError` en el oráculo SHA-256 del cliente. | Se usa `fixtures/cases/<id>/original/file_01` y su par `received`. |
| E4 | El muestreador periódico podía perder el pico de Working Set. | El experimento consulta `PeakWorkingSetSize` en un subproceso por medición. |
| E5 | `GetProcessMemoryInfo` falló en el prototipo del experimento. | El script final declara `argtypes` y `restype` para Win32. |
| E6 | La entrega describe un `Copy-Item` contra un directorio ausente. | El directorio y el anexo aparecen en la entrega final. El extracto primario del fallo falta en el material recuperado. |

Cinco incidencias tienen extracto contrastado, con cuatro categorías nuevas frente al antecedente de Codex. E6 queda como reporte de Claude sin corroboración primaria. E4 y E5 se tratan por separado porque una afecta la metodología y la otra la llamada a la API. Los incidentes corresponden a scripts, herramientas y decisiones del agente durante la preparación de entregables. [Extractos sanitizados](../evidencias/agentic/INDICE.md)

La integración observó además una coerción real en la frontera del SDK. El registro RED y la regresión por stdio permiten distinguir este defecto del verificador de los defectos de la aplicación Flutter. [Evidencia de la integración](../evidencias/mcp/INDICE.md)

Dos sesiones comparables de Codex invocaron el MCP con y sin Skill. El [registro de activación](agent_skill.md) documenta la diferencia de trazabilidad observada y el límite de la muestra. El análisis de extractos puede omitir fallos silenciosos. La evaluación carece de una comparación entre modelos.
