# LocalDrop

Transferencia de un archivo por operación entre Android y Windows en una LAN IPv4, sin Internet ni nube. Windows actúa como anfitrión HTTPS; Android escanea un QR del anfitrión (o se conecta manualmente). TLS unilateral con certificado fijado fuera de banda, token temporal, consentimiento del receptor por archivo y verificación de tamaño y SHA-256.

Proyecto académico individual de Programación Asistida de Aplicaciones (USFQ) desarrollado con ingeniería asistida por agentes. [Créditos](CREDITOS.md) · [Estado de la entrega](docs/entrega_final.md)

| Documento | Contenido |
| --- | --- |
| [MVP ratificado](docs/mvp_entrega.md) | Producto y criterio de cierre. |
| [SDD](spec/spec.md) · [BDD](spec/escenarios.feature) · [Backlog](spec/tasks.md) | Especificación, escenarios escritos (no ejecutados) y trazabilidad. |
| [Arquitectura](docs/arquitectura.md) · [API](docs/api.md) · [Seguridad](docs/seguridad.md) | Diseño, contrato `/lite/v1` y modelo de amenazas. |
| [Componentes de código](docs/componentes_codigo.md) | Explicación módulo por módulo. |
| [MCP](docs/mcp.md) · [Skill](docs/agent_skill.md) · [Evaluación agéntica](docs/agentic_evaluacion.md) | Herramientas de desarrollo y evaluación del bloque avanzado. |
| [Investigación](docs/investigacion.md) | Benchmark INV-L01 de hashing local y su réplica. |
| [Matriz de cumplimiento](docs/matriz_cumplimiento.md) · [Retrospectiva](docs/retrospectiva.md) · [Bitácora IA](docs/bitacora_ia.md) | Cobertura del guion, lecciones y registro de asistencia. |
| [Alcance original](docs/alcance-original.md) · [Cambio de alcance](docs/cambio_alcance.md) | Histórico de la v1.0 conservado en Git `scope/pre-mvp-v1.3`. |

## Funcionalidad del MVP

- Una operación por sesión: Android → Windows (P0) y Windows → Android (P1).
- Archivos regulares de 0 a 50 MiB en streaming; jamás se carga el archivo entero en memoria para el hash.
- Certificado público aceptado fuera de banda (QR generado por el anfitrión o importación manual comparando SHA-256 del DER) y fijado en el cliente con un `SecurityContext` sin raíces públicas.
- Windows genera y persiste la identidad de anfitrión (clave P-256 en CNG, certificado autofirmado `CN=LocalDrop` con SAN IP, 30 días) cifrada con DPAPI; el par PEM manual sigue disponible.
- Token temporal de 32 bytes (64 hex, 10 min), invalidado al reiniciar el anfitrión; límite de 20 fallos de autenticación; comparación XOR acumulada.
- Consentimiento del receptor antes de cualquier byte de contenido; ofertas con estado y caducidad.
- Marcado y verificación de tamaño/SHA-256; al no publicar se conserva el archivo previo; destino privado con directorio único (sin sobrescritura).
- Historial SQLite con dirección, estado, tamaño, digest, duración y tasa media punta a punta.
- Tres vistas: Conexión, Transferencia, Historial.

**Fuera del alcance:** mTLS, FFI, OpenSSL en Android, UDP, FIFO, checkpoints, recuperación tras caída, servidor Android, nube, segundo plano y transferencias múltiples simultáneas. El emparejamiento QR es el descrito arriba (IPv4, puerto, token y certificado público), no un protocolo adicional.

## Requisitos

- Flutter 3.47.1 y Dart compatible con `^3.13.1`.
- Android 10+ (cliente) o Windows 11 x64 (anfitrión, requiere Modo de desarrollador para compilar el bundle nativo).
- LAN IPv4 sin bucle ni link-local. Dispositivo y PC en la misma red.

```powershell
cd Aplicacion/local_drop
flutter pub get
flutter analyze --no-pub
flutter test --coverage --no-pub
flutter build apk --release
flutter build windows --release
```

## Operación (10 pasos)

1. Windows: elige la IPv4 de la red LAN en el desplegable y el puerto, y pulsa **Iniciar anfitrión**. El anfitrión reutiliza o genera su identidad TLS.
2. Windows: pulsa **Mostrar QR**. El código contiene IPv4, puerto, token temporal, caducidad y certificado público; se oculta a los 90 s.
3. Android: pulsa **Escanear QR**, concede cámara y apunta al código. La app muestra `HTTPS en <ip>:<puerto>`.
4. Android: confirma la conexión; el cliente fija el certificado y comprueba la sesión antes del primer transfer.
5. Android → Windows: elige un archivo de 0 a 50 MiB, pulsa **Enviar**.
6. Windows: en la vista de transferencia, acepta la oferta; el archivo llega en streaming y se publica solo tras verificar tamaño y SHA-256.
7. Windows → Android: elige el archivo y pulsa **Ofrecer**. Android consulta la oferta, la acepta o rechaza, y descarga.
8. En ambos casos, el archivo recibido queda en el directorio privado de LocalDrop; expórtarlo es una acción explícita.
9. Revisa Historial: estado, sha, duración y tasa media punta a punta (informa el 100 % de bytes ≠ guardado confirmado; el recibo es la confirmación).
10. Al terminar, detén el anfitrión (confirma si hay transferencia activa). Un cambio de IPv4 o de perfil de red retira el QR y bloquea nuevas sesiones hasta reiniciar el anfitrión.

### Alternativa manual

Si no se quiere usar el QR: en Windows, **Conexión manual** muestra el certificado público PEM, la huella SHA-256 del DER y el token temporal (revelado 90 s). En Android, importa el PEM por USB, compara la huella por un canal independiente, marca la casilla de comprobación e introduce IP, puerto y token.

Windows también admite un par PEM propio: **Usar certificado y clave manualmente** antes de iniciar. Genera fuera de Git una clave P-256 y un certificado de entidad final `serverAuth` con SAN IP:

```powershell
$privateDir = Join-Path $env:LOCALAPPDATA 'LocalDrop\tls'
New-Item -ItemType Directory -Path $privateDir -Force | Out-Null
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -noenc -days 30 -subj '/CN=LocalDrop' -addext 'subjectAltName=IP:<IPv4_LAN>' -addext 'basicConstraints=critical,CA:FALSE' -addext 'keyUsage=critical,digitalSignature' -addext 'extendedKeyUsage=serverAuth' -keyout (Join-Path $privateDir 'server.key') -out (Join-Path $privateDir 'server.crt')
```

Restringe ACL al usuario, SYSTEM y administradores; no copies la clave al teléfono ni al repo.

## Arquitectura

```mermaid
flowchart LR
    subgraph Android["Android — cliente"]
        AUI["UI: Conexión / Transferencia / Historial"]
        AC["LocalDropController"]
        ASCAN["pairing_scanner_page<br/>mobile_scanner"]
        ALC["LiteClient<br/>pinning + connectionFactory"]
        AFS["LocalFileStore<br/>temp/receive-*"]
        ADB["SQLite history"]
        AUI --> AC
        ASCAN -->|PairingCode| AC
        AC --> ALC
        AC --> AFS
        AC --> ADB
    end
    subgraph Windows["Windows — anfitrión"]
        WUI["UI: Conexión / Transferencia / Historial"]
        WPC["PairingCode + PrettyQrView"]
        WC["LocalDropController"]
        WP["windows_pairing<br/>CNG + DPAPI + INetworkListManager"]
        WLH["LiteHost<br/>/lite/v1"]
        WFS["LocalFileStore"]
        WDB["SQLite history"]
        WUI --> WC
        WPC --> WC
        WP --> WC
        WC --> WLH
        WC --> WFS
        WC --> WDB
    end
    ALC <-->|"TLS 1.2+ · HTTP/1.1 streaming<br/>Bearer token temporal"| WLH
    WPC -.->|"QR: ip, puerto, token, exp, cert"| ASCAN
```

El QR no abre endpoints nuevos: transporta fuera del canal los datos que Android necesitaría introducir a mano. Detalle en [arquitectura](docs/arquitectura.md) y [API](docs/api.md).

## Seguridad (resumen honesto)

- Autenticación del servidor por certificado fijado, no por CA públicas; no se acepta ningún certificado ni HTTP.
- El token demuestra posesión de la sesión; no hay identidad criptográfica de Android ni mTLS.
- El QR muestra token y certificado en pantalla durante su vida útil: quien vea el QR en esos ~10 minutos puede usar la sesión. No se persiste en disco.
- Certificado Windows y clave privada cifrados con DPAPI; parámetro error genérico; el DER se valida como PEM antes de conectar y la coincidencia exacta ocurre en el handshake.
- Consentimiento antes de contenido, límite de tamaño y sha reales, nombre validado (traversal/reservados), destino sin sobrescritura, limpieza de temporales propios al arranc starter.
- SHA-256 detecta corrupción, no malware; los archivos recibidos no se abren automáticamente.
- Prueba de token robado, SO comprometido, caída física y todos los negativos físicos no constan. [Seguridad](docs/seguridad.md)

## Desarrollo y pruebas

Lo último ejecutado en el candidato QR (09/12/2026, local):

| Verificación | Resultado |
| --- | --- |
| `flutter analyze` | 0 problemas |
| `flutter test` | 27/27 pruebas, cobertura 47,17 % de líneas |
| MCP unitarias | 19/19 |
| MCP protocolo stdio | 22/22 |
| `flutter build apk --release` | exit 0 |
| `flutter build windows --release` | exit 0 |
| `git diff --check` | limpio |

CI (GitHub Actions) se ejecuta en cada PR a `main`: Ubuntu (`analyze`/`format`/`test`/APK **debug**) y Windows (`build` debug + zip). La build *release* reproducible se genera localmente. `docs/escenarios.feature` (BDD) es especificación escrita; no se registra como suite ejecutada. [Evidencia técnica](evidencias/mvp/cierre-tecnico.md) · [Paquete A físico](evidencias/mvp/paquete-a.md)

Repetir:

```powershell
cd Aplicacion/local_drop
flutter analyze --no-pub
flutter test --coverage --no-pub
```

```powershell
$mcpPython = '.local/localdrop-mcp/Scripts/python.exe'
& $mcpPython -B -m unittest discover -s tools/localdrop_mcp/tests -v
& $mcpPython -B tools/localdrop_mcp/scripts/mcp_client_probe.py --fixture-root tools/localdrop_mcp/fixtures --output (Join-Path $env:TEMP 'localdrop-mcp-demo.json')
```

Preparar el entorno Python aislado: [MCP](docs/mcp.md#preparar-y-verificar).

## Ingeniería asistida por agentes

Desarrollo SDD + BDD escritos + TDD observado RED → GREEN → refactor, por cortes funcionales, con hitos de control humano (H1, ratificación, recortes). La colaboración con Codex, Claude y Gemini, incluidos sus errores, está registrada en [bitácora](docs/bitacora_ia.md); la revisión agéntica y los juicios registrados en [evaluación](docs/agentic_evaluacion.md). La evaluación del profesor no se sustituye por revisiones de agentes.

MCP de este repositorio (`tools/localdrop_mcp`) expone cinco herramientas de solo lectura sobre fixtures sintéticos: `list_test_cases`, `validate_manifest`, `verify_file_integrity`, `inspect_recovery`, `summarize_metrics`. Es una herramienta de desarrollo (stdio, Python) y no una dependencia de la app Flutter; ver [MCP](docs/mcp.md). El [Skill](docs/agent_skill.md) documenta el flujo de verificación de protocolo.

## Investigación

INV-L01 comparó hashing local de 1, 10 y 50 MiB entre lectura completa y streaming de 64 KiB (Python 3.14 y meditiones en subproceso). Conclusión acotada: el input/output de disco domina el tiempo; `tracemalloc` de Python no equivale a memoria del proceso Flutter ni al Working Set de Windows. [Metodología y datos](docs/investigacion.md)

## Limitaciones reales

- La validación física del candidato QR (incluido `mobile_scanner` y permisos de cámara en hardware Android real) **no consta**; P0 y P1 se observaron en el build de Paquete A antes de la integración QR.
- Cobertura 47,17 % (baja respecto 51,94 % del Paquete A) por código de UI/QR sin pruebas de widget.
- La app no verifica al cliente criptográficamente (no mTLS): sesión protegida por token y certificado del servidor.
- Sin recuperación tras caída, sin reanudación ni transferencias paralelas; una operación por sesión.
- Sin firma de distribución: el APK de release es académico.
- No hay release v1.0 publicado ni licencia del código propio elegida (decisión pendiente del titular).

## Licencia

Sin decisión. La licencia del código propio no fue elegida ni publicada; los componentes de terceros conservan la suya. Ver [Créditos](CREDITOS.md). Reutilización pública pendiente de autorización.
