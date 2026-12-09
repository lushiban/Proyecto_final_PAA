# LocalDrop

Flutter para transferir un archivo por operación en LAN IPv4 sin Internet. Windows es anfitrión HTTPS y Android inicia conexiones manuales por IP/puerto. El MVP ratificado el 08/12/2026 incluye Android → Windows y Windows → Android, certificado público confiable fuera de banda, token temporal, consentimiento, stream, tamaño/SHA-256, guardado privado sin sobrescritura e historial SQLite.

**Estado:** P0 y P1 fueron observados en equipos físicos por el usuario con hashes verificados; esos resultados corresponden al build anterior a las correcciones de cierre. La versión actual compila en Android y Windows, pasó 21 pruebas locales y análisis estático, y el [PR #7](https://github.com/lushiban/Proyecto_final_PAA/pull/7) se integró en `main` como `7b605e8` con ambos jobs verdes en el [run 48131988112](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48131988112). Falta repetir la prueba física sobre esta versión. No consta aprobación del profesor. No usar datos personales o secretos para probar. El alcance original y sus 89 tareas se conservan en `scope/pre-mvp-v1.3`; [decisión de recorte](docs/cambio_alcance.md), [MVP y plan](docs/mvp_entrega.md), [SDD activa](spec/spec.md), [BDD](spec/escenarios.feature), [API](docs/api.md), [arquitectura](docs/arquitectura.md), [seguridad](docs/seguridad.md), [backlog activo](spec/tasks.md) y [matriz de entrega](docs/entrega_final.md).

El código Flutter existente está en [Aplicacion/local_drop](Aplicacion/local_drop/). Los comandos de provisión y ejecución aparecen abajo; ningún certificado privado o token debe entrar en Git o en un release. CI y protección de `main` existentes se conservan.

## Desarrollo y defensa

- [MCP de diagnóstico y comandos](docs/mcp.md), con cinco herramientas sobre fixtures sintéticos.
- [Skill de verificación](docs/agent_skill.md) y [evaluación de asistencia agéntica](docs/agentic_evaluacion.md).
- [INV-L01 y réplica independiente](docs/investigacion.md).
- [Índice de defensa](docs/INDICE_DEFENSA.md) y [estado de la entrega](docs/entrega_final.md).

## Prueba y ejecución local del Paquete A

Requisitos para reproducir CI: Flutter 3.47.1 y Dart compatible con `^3.13.1`. Para la aplicación, Android 10+ o Windows 11 x64 y una LAN IPv4 compatible. `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build windows --release` y `flutter build apk --release` se ejecutan desde `Aplicacion/local_drop/`. El build de plugins en Windows requiere Modo de desarrollador. Las pruebas de CI y la prueba en dispositivos siguen siendo comprobaciones independientes.

Windows aloja HTTPS. Antes de iniciar, generar fuera de Git una clave P-256 y un certificado servidor autofirmado de entidad final con SAN IP que coincida exactamente con la IPv4 LAN usada, vigencia y EKU `serverAuth`; por ejemplo, con OpenSSL CLI mantenido:

```powershell
$privateDir = Join-Path $env:LOCALAPPDATA 'LocalDrop\tls'
New-Item -ItemType Directory -Path $privateDir -Force | Out-Null
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -noenc -days 30 -subj '/CN=LocalDrop' -addext 'subjectAltName=IP:<IPv4_LAN>' -addext 'basicConstraints=critical,CA:FALSE' -addext 'keyUsage=critical,digitalSignature' -addext 'extendedKeyUsage=serverAuth' -keyout (Join-Path $privateDir 'server.key') -out (Join-Path $privateDir 'server.crt')
openssl x509 -in (Join-Path $privateDir 'server.crt') -noout -ext subjectAltName -dates -fingerprint -sha256
```

Sustituir `<IPv4_LAN>` por la IP real. Restringir ACL de la clave al usuario, SYSTEM y administradores; no copiar la clave al teléfono ni al repo. En Windows seleccionar IP, certificado público y clave, e iniciar el anfitrión. En Android importar por USB el certificado público y comparar su huella SHA-256 DER por un canal independiente antes de marcar la casilla, introducir IP/puerto y el token temporal copiado localmente, y conectar. Si cambia IP, certificado o sesión, repetir provisión/autorización. El token no se guarda en SQLite ni se muestra por defecto; limpiar el portapapeles tras usarlo.

Seleccionar un archivo regular de 0–50 MiB. Para Android → Windows, Android ofrece y Windows acepta antes del contenido. Para Windows → Android, Windows ofrece y Android consulta, acepta y descarga; Android no escucha conexiones. El receptor conserva el archivo bajo directorio privado de LocalDrop y lo puede exportar explícitamente por stream; Windows muestra ruta local. El historial muestra una tasa media en B/s calculada como bytes observados localmente / tiempo entre inicio de operación y resultado local; incluye consentimiento, transferencia, verificación y confirmación, y no equivale a velocidad de red. Los temporales incompletos propios se limpian al arrancar. No hay permisos globales de almacenamiento, recuperación, cola, QR, UDP ni mTLS. 100 % de bytes enviados no equivale a confirmación de guardado. La prueba física y los límites pendientes están registrados en [evidencia del Paquete A](evidencias/mvp/paquete-a.md) y [cierre técnico](evidencias/mvp/cierre-tecnico.md).
