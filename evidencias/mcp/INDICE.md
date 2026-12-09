# Evidencias MCP LocalDrop

| Sesión | Evidencia | Resultado |
| --- | --- | --- |
| Paquete A, servidor mínimo | [Sesión original](sesion-mvp.md) | Una herramienta sobre el caso `demo`. |
| Entrega de Claude | [Unitarias](claude/unitarias.txt), [sesión stdio](claude/sesion-protocolo.json) | 16 y 18 comprobaciones reportadas. Se retiró la ruta absoluta del registro. |
| Integración, control previo | [Paginación RED](invocaciones/paginacion-antes.json) | Cuatro valores no enteros aceptados en el transporte. Se extrajeron los cuatro casos pertinentes del registro local. |
| Integración, servidor corregido | [19 pruebas unitarias](pruebas/unitarias-integracion.txt), [22 comprobaciones stdio](invocaciones/integracion-stdio.json) | Las 34 comprobaciones originales y siete regresiones nuevas pasaron. |

| Codex local, descubrimiento e invocación | [App-server](invocaciones/codex-app-server.json) | Cinco herramientas y dos llamadas reales. |
| Codex local, Skill y control | [Sesiones efímeras](invocaciones/codex-skill.json) | Dos sesiones completadas, ambas con llamadas reales y resultados correctos. |

[Contrato y límites](../../docs/mcp_anexo.md) · [Configuración del cliente Codex](../../docs/mcp.md)
