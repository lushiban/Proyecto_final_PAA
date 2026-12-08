# Guion de defensa LocalDrop — 5 a 7 minutos

## Antes de entrar

Usar el APK y Windows **candidatos** del 08/12/2026. Conservar la misma LAN IPv4, certificado servidor vigente cuyo SAN corresponda a la IP Windows, clave privada solo en Windows y certificado público copiado al Android por USB. [Provisión detallada](../README.md). Llevar un archivo sintético de 1 MiB en ambos equipos, comprobar su SHA-256 y evitar datos personales. Validar P0/P1 con estos builds antes de afirmar que la nueva versión fue probada en hardware.

Rutas verificadas en este equipo, expresadas relativas al perfil del usuario para no publicar su nombre de cuenta:

```text
APK: $env:USERPROFILE\.codex\visualizations\2026\12\08\01a256b4-2e6b-7572-8f54-a843837f28c6\localdrop-delivery\LocalDrop-Android-v1.0-candidate.apk
ZIP: $env:USERPROFILE\.codex\visualizations\2026\12\08\01a256b4-2e6b-7572-8f54-a843837f28c6\localdrop-delivery\LocalDrop-Windows-x64-v1.0-candidate.zip
EXE compilado: $env:USERPROFILE\.codex\worktrees\mvp-paquete-a\Proyecto_final\Aplicacion\local_drop\build\windows\x64\runner\Release\local_drop.exe
```

Comandos PowerShell desde la raíz del worktree, con el teléfono autorizado:

```powershell
adb devices
$apk = Join-Path $env:USERPROFILE '.codex\visualizations\2026\12\08\01a256b4-2e6b-7572-8f54-a843837f28c6\localdrop-delivery\LocalDrop-Android-v1.0-candidate.apk'
$exe = Join-Path $env:USERPROFILE '.codex\worktrees\mvp-paquete-a\Proyecto_final\Aplicacion\local_drop\build\windows\x64\runner\Release\local_drop.exe'
adb install -r $apk
Start-Process -FilePath $exe
fsutil file createnew "$env:TEMP\localdrop-demo-1mib.bin" 1048576
Get-FileHash -Algorithm SHA256 "$env:TEMP\localdrop-demo-1mib.bin"
adb push "$env:TEMP\localdrop-demo-1mib.bin" /sdcard/Download/localdrop-demo-1mib.bin
```

`adb install -r` conserva datos si la firma es compatible; si falla, detenerse y no desinstalar ni borrar datos por rutina. El ejecutable del ZIP debe extraerse **con todo** `data/` y las DLL en la misma carpeta antes de abrirlo. No llevar clave privada ni token en el ZIP.

## Exposición cronometrada

**0:00–0:40 — Problema.** «LocalDrop permite pasar un archivo entre Android y Windows en la misma LAN sin Internet ni nube. El MVP usa Windows como anfitrión HTTPS y Android como cliente; ambos pueden enviar contenido por los dos flujos.» Mostrar [alcance ratificado](mvp_entrega.md) y distinguirlo del diseño original preservado.

**0:40–2:40 — Demo en vivo.** En Windows, elegir IP/certificado/clave local, iniciar HTTPS y mostrar huella. En Android, importar certificado público, cotejar la huella fuera de banda, introducir IP/puerto/token y conectar. Android → Windows: elegir el archivo sintético, ofrecer, aceptar explícitamente en Windows y esperar «guardado confirmado»; comprobar historial/hash y archivo recibido. Windows → Android: elegir el archivo en Windows, ofrecer, consultar oferta en Android, aceptar/descargar, exportar copia y comprobar hash (`adb shell sha256sum /sdcard/Download/localdrop-demo-1mib.bin` si se exportó con ese nombre). Mostrar que 100 % de bytes no significa éxito hasta verificar. [Evidencia física anterior](../evidencias/mvp/paquete-a.md) y [cierre candidato](../evidencias/mvp/cierre-tecnico.md).

**2:40–3:25 — Ingeniería.** Explicar tres vistas Flutter, coordinador de una operación, [`LiteHost`](../Aplicacion/local_drop/lib/infrastructure/lite_host.dart), [`LiteClient`](../Aplicacion/local_drop/lib/infrastructure/lite_client.dart), [`LocalFileStore`](../Aplicacion/local_drop/lib/infrastructure/file_store.dart) y SQLite en [`HistoryStore`](../Aplicacion/local_drop/lib/infrastructure/history_store.dart). [SDD](../spec/spec.md) define límites; [BDD](../spec/escenarios.feature) expresa comportamientos; tres cambios de cierre siguieron RED→GREEN, sin presentar BDD como pruebas ejecutadas.

**3:25–4:10 — Calidad y CI.** Mostrar `flutter analyze --no-pub` sin problemas, `flutter test --coverage --no-pub` con 21 aprobadas y 51,94 % de cobertura local. El [workflow](../.github/workflows/ci.yml) construye Ubuntu y Windows; [control negativo](../evidencias/ci/TASK-01-05/resultado-proteccion-main.md) bloqueó un PR fallido. El [run 48127726658](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48127726658) del PR #7 concluyó verde; revisar el run del último commit antes de exponer.

**4:10–4:50 — MCP real.** Desde la raíz ejecutar:

```powershell
uv run --no-project --python 3.14 --with mcp==2.3.0 python tools/localdrop_diagnostics/client_probe.py
```

Se debe ver `initialize`, `tools/list` y `tools/call` con `PASS`, `FAIL`, `ERROR`. Explicar que verifica un fixture sintético allowlisted y no accede a archivos personales ni a la app en ejecución. [Código y límites](mcp.md), [transcript](../evidencias/mcp/sesion-mvp.md).

**4:50–5:35 — Bloque avanzado e investigación.** Elegí evaluación y control humano: G0 y recorte tienen ratificación; el responsable [aprobó H1 y merge](../evidencias/mvp/aprobacion-h1.md), pero no release y aún no probó el candidato; [rúbrica](bloque_avanzado.md). INV-L01 comparó hashing local de 1/10/50 MiB; a 50 MiB el pico rastreado mediano fue 50,126 MiB para lectura completa y 0,251 MiB para streaming, sin afirmar velocidad de red. [Metodología/CSV](investigacion.md).

**5:35–6:30 — Errores, seguridad y límites.** Tres fallos reales: opción Flutter Windows `--target-platform` inválida, script PowerShell con referencia sin inicializar ([registro CI](../evidencias/ci/TASK-01-03/errores-agente.md)) y `FastMCP` obsoleto para SDK 2.x ([MCP](../evidencias/mcp/sesion-mvp.md)); cada salida llevó a corrección y repetición. HTTPS verifica servidor y token autoriza peticiones, pero no es mTLS. Requiere LAN compatible, provisión manual, una operación, 50 MiB; no hay recuperación durable ni descubrimiento. [Seguridad](seguridad.md) y [matriz de entrega](entrega_final.md).

## Plan B si falla la LAN o la demo

Abrir el APK y el build Windows ya compilados y recorrer las tres vistas sin exponer secretos. Mostrar la evidencia física previa con hashes y su fecha, aclarando que corresponde al build anterior; enseñar `flutter analyze`, `flutter test --coverage`, el CSV de investigación y la sesión MCP real. Si hay capturas sanitizadas disponibles, usarlas con su versión y fecha. **No existe video de respaldo verificado**: grabarlo manualmente antes de la defensa con ambos equipos, haciendo P0/P1, consentimiento, historial, hashes y exportación; no grabar ni mostrar token, clave privada, rutas personales o datos reales. Conservar el archivo bruto fuera de Git y anotar fecha/build.

## Preguntas probables

- **¿Por qué no mTLS?** El MVP ratificado usa TLS con certificado servidor confiado fuera de banda y token temporal; ADR-06 de la arquitectura original sigue abierto. Ver [seguridad](seguridad.md) y [`LiteClient`](../Aplicacion/local_drop/lib/infrastructure/lite_client.dart).
- **¿Cuándo se considera exitoso?** Después de verificar tamaño/SHA-256 y publicar en destino privado; el cliente necesita respuesta o recibo válido. Una pérdida de respuesta deja resultado no confirmado. Ver [`LocalFileStore`](../Aplicacion/local_drop/lib/infrastructure/file_store.dart) y [`LiteHost`](../Aplicacion/local_drop/lib/infrastructure/lite_host.dart).
- **¿Qué protege SQLite?** Persistencia del historial y ajustes entre reinicios, sin guardar archivos como BLOB ni tokens. Ver [`HistoryStore`](../Aplicacion/local_drop/lib/infrastructure/history_store.dart).
- **¿Qué mide la tasa media?** Bytes observados / intervalo completo de operación hasta resultado local; incluye consentimiento y verificación, no es velocidad instantánea de red. Ver `TransferRecord.averageBytesPerSecond`.
- **¿Qué comprueba el MCP?** Un hash de fixture sintético mediante stdio real; `PASS` no acredita transferencia física. Ver [`server.py`](../tools/localdrop_diagnostics/server.py).
- **¿Qué queda para v1.0 definitivo?** Repetición física del candidato, licencia, revisión académica si corresponde y publicación autorizada; H1 y merge ya fueron aprobados. Ver [matriz](entrega_final.md).
