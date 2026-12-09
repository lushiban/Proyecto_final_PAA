# Matriz de cumplimiento de LocalDrop

| Criterio del guion | Peso de referencia | Evidencia y estado |
| --- | --- | --- |
| Ciclo de vida y control humano | 20 | SDD, BDD, RED→GREEN observado, ratificación G0, recorte, H1 y merge del PR #7. [Bloque avanzado](bloque_avanzado.md) |
| Producto y arquitectura | 20 | Windows anfitrión y Android cliente. P0 y P1 observados en Paquete A. Emparejamiento QR y certificado automático integrados en el candidato. Está pendiente repetir la prueba física y validar el QR. [Cierre](entrega_final.md) |
| Calidad y automatización | 15 | El candidato QR ejecutó 27/27 pruebas y análisis sin avisos, con 47,17 % de cobertura (incluye código QR sin pruebas de widget). El Paquete A tenía 21 pruebas y 51,94 %. [CI de #8](https://github.com/lushiban/Proyecto_final_PAA/actions) |
| MCP y bloque avanzado | 15 | 19 unitarias y 22 comprobaciones stdio en el MCP completo. El bloque avanzado se acredita con HITL y evaluación. [MCP](mcp.md) · [Skill](agent_skill.md) |
| Seguridad | 10 | Certificado fijado (QR y manual), token, consentimiento, SHA-256, guardado privado y limpieza de incompletos. QR expone token por pantalla; negativos físicos del candidato pendientes. [Seguridad](seguridad.md) |
| Investigación | 10 | Dos ejecuciones de hashing local, con 18 y 30 mediciones. [INV-L01](investigacion.md) |
| Documentación y defensa | 10 | README, arquitectura, API, seguridad, MVP, componentes de código, MCP y Skill, investigación y bitácora. [README](../README.md) · [Componentes](componentes_codigo.md) |

Los pesos provienen del guion de trabajo recuperado. La calificación y la aceptación del alcance corresponden al profesor. La licencia, el video de respaldo y la autorización de publicación siguen pendientes. [Estado de entrega](entrega_final.md)
