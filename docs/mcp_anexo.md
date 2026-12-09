# Implementación del MCP de diagnóstico

El servidor recomendado para desarrollo y defensa es `tools/localdrop_mcp`. Usa el SDK oficial Python MCP 2.3.0, `MCPServer`, contratos de salida Pydantic y transporte stdio. Su nombre de protocolo es `localdrop_diagnostics`. El servidor de una herramienta del Paquete A se conserva como antecedente reproducible. [Guía y comandos](mcp.md)

## Contratos comprobados

| Herramienta | Entrada | Resultado y alcance |
| --- | --- | --- |
| `list_test_cases` | `limit` 1–50, `offset` 0–199, ambos opcionales | Seis casos de catálogo. |
| `validate_manifest` | `case_id` | Perfil sintético con bloques lógicos de 2 MiB. El esquema privado difiere del wire protocol activo. |
| `verify_file_integrity` | `case_id`, `file_id` | Compara tamaño y SHA-256 del original y recibido en fragmentos de 64 KiB. Para un oráculo independiente calcular ambos hashes fuera del servidor. |
| `inspect_recovery` | `case_id`, `file_id` | Contrasta offsets, continuidad y orden de los eventos declarados de una traza sintética. AC-17 histórico: 175 bloques durables y 75 pendientes. |
| `summarize_metrics` | `case_id` | Agrega valores de la muestra sintética. La velocidad calculada usa bytes de contenido y duración de la muestra. |

El catálogo, los identificadores ASCII y los nombres permitidos determinan las rutas. Se rechazan enlaces simbólicos y duros, puntos de reanálisis y archivos irregulares. Las lecturas quedan acotadas a 1 MiB de catálogo, 256 KiB de manifiesto, 2 MiB de métricas, 8 MiB y 20 000 eventos de traza, y 500 MiB por archivo de integridad. La respuesta estructurada tiene un tope de 64 KiB. El plazo de 120 s del hash se comprueba entre lecturas. La raíz se configura al iniciar y debe permanecer bajo control del proyecto durante la sesión. Los controles de metadatos detectan cambios observables, con el supuesto de que ningún escritor hostil modifica el directorio al mismo tiempo. El servidor expone únicamente stdio y sus herramientas carecen de operaciones de escritura, shell, red, credenciales e historial SQLite.

## Coerción y evidencia

Con el código recibido, el SDK aceptó `true`, `false`, `"1"` y `1.0` antes de llamar a `list_test_cases`. La comprobación interna llegaba tarde. La firma con `StrictInt` valida en la frontera del SDK. Los cuatro casos se rechazan con error de herramienta sin sobre aplicativo. Las 18 comprobaciones previas y las cuatro nuevas pasaron, junto con las 16 unitarias originales y tres adicionales. [RED y GREEN por stdio](../evidencias/mcp/INDICE.md)

Los diagnósticos del perfil histórico se ejecutan sobre fixtures. Flutter conserva su límite de 50 MiB, streams de Dart y hash final. El fixture válido de recuperación acredita el punto de continuación según la traza, que incluye el primer bloque reanudado. Las trazas de recuperación y métricas sintéticas sirven para demostrar el verificador.
