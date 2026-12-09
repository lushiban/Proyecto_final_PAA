# Matriz de cumplimiento de LocalDrop

| Criterio del guion | Peso de referencia | Evidencia y estado |
| --- | --- | --- |
| Ciclo de vida y control humano | 20 | SDD, BDD, RED→GREEN observado, ratificación G0, recorte, H1 y merge del PR #7. [Bloque avanzado](bloque_avanzado.md) |
| Producto y arquitectura | 20 | Windows anfitrión y Android cliente. P0 y P1 observados en Paquete A. Está pendiente repetir en el candidato. [Cierre](entrega_final.md) |
| Calidad y automatización | 15 | 21 pruebas, análisis sin avisos y 51,94 % de cobertura local. Último run de #7 verde sobre `db893bc`. [CI](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48131988112) |
| MCP y bloque avanzado | 15 | 19 unitarias y 22 comprobaciones stdio en el MCP completo. El bloque avanzado se acredita con HITL y evaluación. [MCP](mcp.md) · [Skill](agent_skill.md) |
| Seguridad | 10 | Certificado y token, consentimiento, SHA-256, guardado privado y limpieza de incompletos. Negativos físicos del candidato pendientes. [Seguridad](seguridad.md) |
| Investigación | 10 | Dos ejecuciones de hashing local, con 18 y 30 mediciones. [INV-L01](investigacion.md) |
| Documentación y defensa | 10 | Guion, resumen, componentes, preguntas, comandos y planes de respaldo. [Índice](INDICE_DEFENSA.md) |

Los pesos provienen del guion de trabajo recuperado. La calificación y la aceptación del alcance corresponden al profesor. La licencia, el video de respaldo y la autorización de publicación siguen pendientes. [Estado de entrega](entrega_final.md)
