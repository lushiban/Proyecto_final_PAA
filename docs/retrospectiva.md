# LocalDrop — Retrospectiva

El usuario ratificó G0 el 07/12/2026. La siguiente decisión es G1. [Acta G0](../evidencias/planificacion/aprobacion-g0.md).

La retrospectiva final corresponde a [TASK-15-02](../spec/tasks.md#task-15-02--bitácora-final-y-retrospectiva) y se completa con resultados de implementación, revisión y defensa.

En planificación, la revisión de SEC-06 evidenció que un diagnóstico general no servía para abrir un canal de control con un equipo oculto. Se definió una confirmación T en el socket efectivo y se mantuvo el filtro de cada ruta. La integración de G0 también separó los criterios técnicos que permiten empezar a integrar de los controles que solo pueden repetirse sobre un artefacto de release. [Cierre SEC-06](../evidencias/seguridad/informe-cierre-v1.0.md) · [Integración G0](../evidencias/planificacion/informe-integracion-g0.md).

Para el cierre, documentar qué se delegó, qué se comprobó personalmente, resultados y límites del MVP, y las mejoras respaldadas por evidencia. Vincular los errores reales del agente y su corrección a la [bitácora](bitacora_ia.md) y a los PR o verificaciones correspondientes.

## Cierre candidato del MVP, 08/12/2026

El responsable comunicó pruebas físicas de Android → Windows (5 MiB) y Windows → Android (1 MiB) con SHA-256 coincidente sobre el Paquete A. Codex verificó directamente las 18 pruebas que incluían aportes de Claude, añadió caducidad de token con reloj inyectado, tasa media de operación y limpieza acotada de temporales al inicio, y observó RED→GREEN. El cierre local obtuvo 21/21 pruebas, análisis sin problemas, cobertura 51,94 % y builds Android/Windows con código 0. Se conservó una copia de los builds anteriores antes de editar producción. [Evidencia técnica](../evidencias/mvp/cierre-tecnico.md).

La ejecución real del MCP stdio y el banco de hashing local satisfacen dos entregables académicos sin incorporar herramientas del agente al runtime. El control humano se documenta con ratificaciones históricas y con la [aprobación específica de H1/merge](../evidencias/mvp/aprobacion-h1.md); la publicación sigue sin autorización. [MCP](mcp.md), [investigación](investigacion.md) y [bloque avanzado](bloque_avanzado.md).

Lecciones concretas: comprobar las salidas de herramientas y sus versiones (el SDK MCP 2.x cambió `FastMCP` por `MCPServer`); probar el caso negativo y la regresión completa; no confundir observación física de un build con validación de otro; y medir memoria de manera acotada a la métrica realmente instrumentada. El [primer run del PR #7](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48127726658) terminó verde en Ubuntu y Windows. Quedan cobertura limitada de UI/transporte, negativos físicos, licencia, video y aprobación del profesor. La arquitectura original mTLS y recuperación no se declaran implementadas por el recorte del MVP.

## Integración académica paralela

El relevo de Claude aportó el MCP de cinco herramientas, una réplica independiente de INV-L01 y el paquete de defensa. La revalidación detectó coerción de tipos en stdio y verificó la corrección con el mismo cliente. Los experimentos coinciden en la reducción del pico de asignaciones Python con streaming. Queda documentada la diferencia entre bloques históricos de 2 MiB y los streams de Dart del MVP. [MCP](mcp.md) · [Investigación](investigacion.md) · [Defensa](INDICE_DEFENSA.md)