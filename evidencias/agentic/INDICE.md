# Extractos de la entrega paralela

Se conservaron fragmentos mínimos de las líneas seleccionadas. Los números corresponden a la fuente local y se incluyen para permitir cotejo privado.

| Caso | Extracto o dato observado | Contraste |
| --- | --- | --- |
| E1, línea 199 | `ModuleNotFoundError: No module named 'mcp.server.fastmcp'.` | [Implementación con MCPServer](../../tools/localdrop_mcp/src/localdrop_mcp/server.py), [antecedente de Codex](../mcp/sesion-mvp.md). |
| E2, línea 321 | `InvalidSignature: Function list_test_cases: return type <class 'dict'> is not serializable for structured output` | [Contrato ToolResult](../../tools/localdrop_mcp/src/localdrop_mcp/contracts.py). |
| E3, línea 525 | `FileNotFoundError` en el oráculo al abrir un supuesto `file_01.bin`. | [Cliente corregido](../../tools/localdrop_mcp/scripts/mcp_client_probe.py). |
| E4, línea 701 | Se contrasta el cambio de `RssSampler` al contador `PeakWorkingSetSize`. Las muestras descartadas no están disponibles. | [Script final](../investigacion/claude/scripts/inv_l01.py). |
| E5, línea 659 | `OSError: GetProcessMemoryInfo fallo`. La excepción de subproceso de la línea 655 corresponde al mismo episodio. | [Firmas y medición final](../investigacion/claude/scripts/inv_l01.py). |
| E6 | El informe de Claude describe un error `Copy-Item` por directorio ausente. | Evidencia secundaria. La traza seleccionada y el extracto de errores disponibles carecen de esa línea. |

La [evaluación](../../docs/agentic_evaluacion.md) indica qué se puede contabilizar.
