# LocalDrop

Transferencia directa de archivos entre **Android 10+** (cliente) y **Windows 11 x64** (anfitrión HTTPS/WSS) sobre red local IPv4, sin Internet ni nube. Coexistencia explícita entre el protocolo evolucionado **`/localdrop/v2`** (bloques secuenciales de 2 MiB hasta 10 GiB, eventos WSS, recuperación tras pausa/reinicio con consentimiento y cola de hasta 100 elementos) y el modo compatible **`/lite/v1`** (0–50 MiB en stream).

Proyecto académico individual de Programación Asistida de Aplicaciones (USFQ). Los documentos históricos ratificados del MVP permanecen intactos en [mvp_entrega.md](docs/mvp_entrega.md) y `docs/history/mvp-2026-12-14/`.

## Documentación activa v2

| Documento | Contenido |
| --- | --- |
| [Especificación v2](spec/evolucion-v2.md) · [BDD v2](spec/evolucion-v2.feature) | Alcance normativo, límites y escenarios Gherkin escritos. |
| [Plan de ejecución F0–F7](docs/plan-ejecucion-v2.md) | Bitácora, decisiones, checklist y estado real de cada fase. |
| [Arquitectura v2](docs/arquitectura.md) | Capas Flutter Material 3, runtime SQLite, TLS/WSS, bloques y SO. |
| [API v2 (`/localdrop/v2`)](docs/api-v2.md) · [API v1 (`/lite/v1`)](docs/api.md) | Contratos HTTPS/WSS y compatibilidad heredada. |
| [Seguridad v2](docs/seguridad.md) | Pinning TLS fuera de banda, sesiones, Keystore/DPAPI y ACL. |
| [Guía de uso v2](docs/guia-uso-v2.md) | Operación en Windows/Android, cola, Compartir, Enviar a y red/firewall. |
| [Matriz final de cumplimiento v2](docs/matriz_cumplimiento_v2.md) | Trazabilidad MVP (`A1`–`A4`) + evolución (`F0`–`F7`) y pendientes físicos. |
| [MCP `localdrop_diagnostics`](docs/mcp.md) · [Anexo](docs/mcp_anexo.md) | Verificador stdio de solo lectura con fixtures MVP + v2. |
| [Experimento histórico INV-L01](docs/investigacion.md) · [Benchmark loopback F7](evidencias/v2/f7/benchmark.md) | Estudios separados por entorno y unidades (Python vs Flutter loopback). |

## Capacidades principales (v2)

- **Interfaz adaptativa Material 3** (`Dispositivos`, `Transferencias`, `Historial`), con soporte de ancho compacto y escritorio (`840dp`), escala de texto 200 % y controladores separados (`ConnectionController`, `TransferController`, `HistoryController`).
- **Emparejamiento, código de 6 dígitos (SAS) y equipos confiables (`/localdrop/v2`)**: al tocar un equipo descubierto por LAN se calcula un código visual de 6 dígitos vinculado criptográficamente al certificado X.509 DER exacto y nonces; al confirmar en Windows se recuerda la confianza (hash SHA-256 en SQLite `user_version=3` en Windows y token sellado por Keystore/DPAPI en el cliente) para reconexión directa en 1 toque sin repetir código ni QR, con botón **Olvidar** para revocarla. QR v1/v2 y conexión manual con huella verificada se conservan como respaldo. Sesiones efímeras de un cliente (`idle` 30 min / `absolute` 8 h) y eventos automáticos por WSS.
- **Descubrimiento LAN no autorizante**: NSD en Android (`ServiceInfoCallback` en API 34+ para registros dual-stack `AAAA`+`A`) y DNS-SD en Windows (`MethodChannel`); detecta candidatos IPv4 locales sin otorgar confianza hasta verificar identidad por código de 6 dígitos, QR o importación manual.
- **Persistencia SQLite v2/v3 y almacenamiento administrado**: migración aditiva desde `user_version=1` hasta `user_version=3` (`operations`, `chunks`, `queue`, `receipts`, `managed_assets`, `trusted_devices`, `trusted_hosts`), único escritor serializado en `DatabaseWorker` (`Zone.root` + reintento BUSY/LOCKED acotado a 5 s), presupuesto de espacio (`2 × tamaño + 512 MiB` en receptor) y credenciales selladas con Android Keystore (`allowBackup=false`) o Windows DPAPI.
- **Bloques secuenciales y recuperación**: preparación streaming hasta **10 GiB**, manifiesto canónico JSON paginado (máx. 256 hashes por página), bloques secuenciales de **2 MiB**, validación SHA-256 por bloque y global, reintentos acotados (3) + pausa limpia y reanudación con consentimiento.
- **Cola e integración con el sistema operativo**: bandeja común hasta **100** elementos (`SelectionInbox` + `TransferQueue`) sin envío automático, **Compartir** en Android (`ACTION_SEND` / `ACTION_SEND_MULTIPLE` por `ContentResolver` en frío y caliente) y Windows **Arrastrar y soltar** / **Enviar a** / **Mostrar en el Explorador** sobre instancia única (mutex + named pipe con ACL por SID del usuario).

## Compilación y pruebas

```powershell
cd Aplicacion/local_drop
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
flutter build windows --debug --no-pub
flutter build apk --debug --no-pub
```

Para las pruebas nativas C++ en Windows (`storage_crypto_test` y `windows_shell_validation_test`):

```powershell
cmake --build Aplicacion/local_drop/build/windows/x64 --target storage_crypto_test --config Debug
cmake --build Aplicacion/local_drop/build/windows/x64 --target windows_shell_validation_test --config Debug
```

Para verificar el MCP `localdrop_diagnostics` (9 casos sintéticos: 6 MVP/históricos + 3 v2):

```powershell
$mcpPython = '.local/localdrop-mcp/Scripts/python.exe'
& $mcpPython -B -m unittest discover -s tools/localdrop_mcp/tests -v
& $mcpPython -B tools/localdrop_mcp/scripts/mcp_client_probe.py --fixture-root tools/localdrop_mcp/fixtures --output evidencias/v2/f7/mcp-v2.json
```

## Estado de validación y limitaciones explícitas

- **Integrado en `main` (`c7e0b9e`, PR #19) con CI verde (`run 49910865986`):** `dart format` limpio, `flutter analyze --no-pub` 0 incidencias, **104/104 pruebas automatizadas** (incluidos los 2 goldens visuales en Windows y `trusted_pairing_test.dart`), pruebas nativas C++ (`storage_crypto_test.exe` + `windows_shell_validation_test.exe`) y verificador MCP (`20/20` unitarias + `26/26` stdio).
- **Validado en hardware físico real (Windows 11 x64 ↔ Xiaomi Android 16 API 36 en Wi-Fi LAN, sin `adb forward`/`reverse`):** descubrimiento NSD en 6–55 ms, verificación inicial con código SAS de 6 dígitos, persistencia de equipos confiables, reconexión directa en 1 toque tras cierre/reapertura de Android (150–310 ms) y transferencias bidireccionales completadas con verificación SHA-256 (`IMG_20261215_184342.jpg` Android → Windows y `Deber_15.tex` Windows → Android).
- **Validación física aún pendiente en dispositivos reales:** escaneo físico con cámara QR de respaldo (`V04`), transferencia física de archivo grande por bloques con corte/reanudación (`F5`/`V20`), corte/restauración de Wi-Fi en sesión activa (`V11`/`V12`), revocación física con *Olvidar* (`V16`), Compartir real desde galería/gestor Android y arrastre/segunda instancia viva desde Explorador Windows (`F6`).
- **Firma, video y publicación:** el perfil `release` de Android usa aún firma debug (`T7.3.6`); el keystore propio de distribución, el video demostrativo v2 (`T7.3.8`) y la publicación de un GitHub Release siguen a decisión del titular.
- **Experimentos separados:** [docs/investigacion.md](docs/investigacion.md) documenta el experimento histórico INV-L01 en Python (no confundir con throughput de Flutter), mientras [evidencias/v2/f7/benchmark.md](evidencias/v2/f7/benchmark.md) registra las mediciones Dart en loopback local IPv4.

## Licencia

Sin decisión. La licencia del código propio no ha sido elegida ni publicada; los componentes de terceros conservan sus licencias originales ([Créditos](CREDITOS.md)).
