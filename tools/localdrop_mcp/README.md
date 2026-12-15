# localdrop_mcp

Servidor MCP stdio de solo lectura para nueve casos sintéticos de LocalDrop (seis casos MVP/históricos y tres casos sintéticos v2). Python 3.11+ y SDK oficial 2.3.0. Las herramientas se ejecutan fuera de Flutter. [Instalación, configuración y comandos](../../docs/mcp.md)

- `src/localdrop_mcp/` contiene el servidor, contratos y verificadores.
- `fixtures/` contiene un catálogo y artefactos sintéticos. La raíz se recibe mediante `--fixture-root` al iniciar.
- `tests/` prueba política, integridad, manifiestos, recuperación y métricas.
- `scripts/mcp_client_probe.py` negocia el protocolo sobre stdio y llama a las cinco herramientas.
- `scripts/make_fixtures.py` genera los mismos casos. Para comprobar la generación desde la raíz, usar un directorio temporal nuevo:

```powershell
$fixtures = Join-Path $env:TEMP ('localdrop-fixtures-' + [guid]::NewGuid())
& .local/localdrop-mcp/Scripts/python.exe -B tools/localdrop_mcp/scripts/make_fixtures.py --output $fixtures
```

[Contratos y límites](../../docs/mcp_anexo.md) · [Evidencias](../../evidencias/mcp/INDICE.md)
