# Comandos de demostración

Usar PowerShell desde la raíz del repositorio. Preparar primero el [entorno MCP](mcp.md#preparar-y-verificar).

## 1. MCP local

```powershell
$mcpPython = '.local/localdrop-mcp/Scripts/python.exe'
& $mcpPython -B -m unittest discover -s tools/localdrop_mcp/tests -v
& $mcpPython -B tools/localdrop_mcp/scripts/mcp_client_probe.py --fixture-root tools/localdrop_mcp/fixtures --output (Join-Path $env:TEMP 'localdrop-mcp-demo.json')
codex mcp get localdrop_diagnostics --json
```

Mostrar los resultados de integridad válida e inválida, offset de recuperación sintética y rechazo de un parámetro mal tipado. Para el Skill, seguir la [prueba en Codex](agent_skill.md). Si falta el entorno, abrir las [sesiones guardadas](../evidencias/mcp/INDICE.md).

## 2. Pruebas de Flutter

```powershell
Push-Location Aplicacion/local_drop
try {
    flutter analyze --no-pub
    flutter test --coverage --no-pub
} finally {
    Pop-Location
}
```

Usar un checkout con dependencias de Flutter preparadas. Si falta el SDK o el tiempo de exposición es corto, mostrar el [cierre técnico](../evidencias/mvp/cierre-tecnico.md) y el [run del PR #7](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48131988112).

## 3. INV-L01

```powershell
Import-Csv evidencias/investigacion/inv-l01-results.csv | Group-Object variant
Import-Csv evidencias/investigacion/claude/resumen.csv |
    Format-Table size_mib,variant,duration_median_ms,tracemalloc_peak_median_bytes,process_peak_working_set_median_bytes
```

Para repetir Claude, usar el [comando que escribe en un directorio temporal](investigacion_anexo.md#7-reproducción). Para repetir Codex, ejecutar este bloque con Python 3.14 disponible. La copia escribe el CSV bajo el temporal. [Metodología](investigacion.md)

```powershell
$originalRun = Join-Path $env:TEMP ('localdrop-inv-codex-' + [guid]::NewGuid())
$toolsDir = New-Item -ItemType Directory -Path (Join-Path $originalRun 'tools') -Force
Copy-Item -LiteralPath 'tools/bench_stream.py' -Destination $toolsDir.FullName
uv run --offline --no-project --no-python-downloads --python 3.14 python -B (Join-Path $toolsDir.FullName 'bench_stream.py')
```

## 4. Producto con artefactos ya compilados

```powershell
$apk = Read-Host 'Ruta del APK candidato'
$exe = Read-Host 'Ruta al local_drop.exe dentro del ZIP candidato extraído'
adb devices
adb install -r $apk
Start-Process -FilePath $exe
$sample = Join-Path $env:TEMP ('localdrop-demo-' + [guid]::NewGuid() + '.bin')
[IO.File]::WriteAllBytes($sample, [byte[]]::new(1MB))
Get-FileHash -Algorithm SHA256 -LiteralPath $sample
adb push $sample /sdcard/Download/
```

Usar el dispositivo aprobado y el bundle completo de Windows. Seguir el [emparejamiento HTTPS](../README.md#conectar-android-y-windows) o su alternativa manual. Mostrar el consentimiento y mantener el QR y el token fuera de las capturas públicas. Si la demo en vivo falla, mostrar la [prueba física anterior del Paquete A](../evidencias/mvp/paquete-a.md) e identificar el build que produjo esa evidencia.
