# Sesión MCP real — 08/12/2026

Comando desde la raíz: `uv run --no-project --python 3.14 --with mcp==2.3.0 python tools/localdrop_diagnostics/client_probe.py`. Código de salida: **0**. SDK oficial Python MCP 2.3.0, transporte stdio, cliente y servidor en procesos distintos. Fixture de texto sintético de 74 bytes; no hay claves, rutas personales ni datos reales en esta evidencia.

```text
initialize: localdrop_diagnostics 2026-07-28
tools/list: ['verify_file_integrity']
tools/call positive: {'case_id': 'demo', 'size': 74, 'sha256': '4f06ec0470f421137d3c17e18f50b3fe940f9eda37e6c51dca0a4ec7058735c5', 'status': 'PASS'}
tools/call mismatch: {'case_id': 'demo', 'size': 74, 'sha256': '4f06ec0470f421137d3c17e18f50b3fe940f9eda37e6c51dca0a4ec7058735c5', 'status': 'FAIL'}
tools/call unknown: {'status': 'ERROR', 'reason': 'Unknown case or invalid SHA-256'}
```

El cliente comprueba por aserción el nombre de la herramienta y los tres estados. `FAIL` es una discrepancia de integridad detectada, no un fallo de ejecución; `ERROR` rechaza `../demo` antes de leer ningún archivo ajeno. El intento previo de importar `FastMCP` terminó con código 1 porque el SDK 2.x lo renombró a `MCPServer`; se corrigió conforme a la documentación oficial. No se registró el servidor en un host externo ni se afirmó activación automática.
