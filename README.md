# LocalDrop

Flutter para transferir un archivo por operación en LAN IPv4 sin Internet. Windows es anfitrión HTTPS y Android puede emparejarse por QR o conectarse manualmente. El MVP ratificado el 08/12/2026 incluye Android → Windows y Windows → Android, certificado público confiable fuera de banda, token temporal, consentimiento, stream, tamaño/SHA-256, guardado privado sin sobrescritura e historial SQLite.

**Estado del MVP del PR #7:** P0 y P1 se observaron en equipos físicos con hashes verificados en el build previo al cierre. El candidato de cierre compiló para Android y Windows y pasó 21 pruebas locales y análisis estático. El [PR #7](https://github.com/lushiban/Proyecto_final_PAA/pull/7) se integró como `7b605e8` con ambos jobs verdes en el [run 48131988112](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48131988112). La revisión de emparejamiento por QR requiere su propia prueba en hardware. El alcance original y sus 89 tareas se conservan en `scope/pre-mvp-v1.3`. [MVP ratificado](docs/mvp_entrega.md) · [SDD](spec/spec.md) · [BDD](spec/escenarios.feature) · [API](docs/api.md) · [Arquitectura](docs/arquitectura.md) · [Seguridad](docs/seguridad.md) · [Backlog](spec/tasks.md) · [Entrega](docs/entrega_final.md)

El código Flutter existente está en [Aplicacion/local_drop](Aplicacion/local_drop/). Los comandos de provisión y ejecución aparecen abajo; ningún certificado privado o token debe entrar en Git o en un release. CI y protección de `main` existentes se conservan.

## Desarrollo y defensa

- [MCP de diagnóstico y comandos](docs/mcp.md), con cinco herramientas sobre fixtures sintéticos.
- [Skill de verificación](docs/agent_skill.md) y [evaluación de asistencia agéntica](docs/agentic_evaluacion.md).
- [INV-L01 y réplica independiente](docs/investigacion.md).
- [Índice de defensa](docs/INDICE_DEFENSA.md) y [estado de la entrega](docs/entrega_final.md).

## Conectar Android y Windows

Requisitos para reproducir CI: Flutter 3.47.1 y Dart compatible con `^3.13.1`. Para la aplicación, Android 10+ o Windows 11 x64 y una LAN IPv4 compatible. `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build windows --release` y `flutter build apk --release` se ejecutan desde `Aplicacion/local_drop/`. El build de plugins en Windows requiere Modo de desarrollador. Las pruebas de CI y la prueba en dispositivos siguen siendo comprobaciones independientes.

1. En Windows, revisa la IPv4 y el puerto y pulsa **Iniciar anfitrión**. Windows reutiliza el certificado vigente que corresponde a esa IPv4. Si debe generar otro, usa CNG y un certificado autofirmado P-256 con SAN de la IPv4 y vigencia de 30 días. La clave se guarda cifrada mediante DPAPI en el registro privado del usuario de Windows.
2. Pulsa **Mostrar QR**. El código incluye la IPv4, el puerto, el token temporal, su caducidad efectiva y el certificado público. Mostrarlo de nuevo usa la identidad y el token de la sesión actual.
3. En Android, pulsa **Escanear QR**, concede acceso a la cámara y apunta al código que muestra el anfitrión. Confirma la conexión. Android coteja el certificado completo con el de la conexión TLS antes de enviar el token. El lector incluye el modelo de lectura en el APK.
4. Si Windows detecta que cambió la IPv4 o los perfiles de red activos, retira el QR, bloquea nuevas sesiones y ofertas, y pide reiniciar el anfitrión. La transferencia ya admitida puede continuar mientras la red lo permita. Detenerla desde la interfaz requiere confirmación.

### Conexión manual

En el anfitrión activo, **Conexión manual** permite guardar el certificado público y copiar el token temporal. También puedes elegir tu propio certificado y clave con **Usar certificado y clave manualmente** antes de iniciar. Para preparar ese par, genera fuera de Git una clave P-256 y un certificado servidor autofirmado de entidad final con SAN IP que coincida con la IPv4 LAN, vigencia y EKU `serverAuth`, por ejemplo con OpenSSL:

```powershell
$privateDir = Join-Path $env:LOCALAPPDATA 'LocalDrop\tls'
New-Item -ItemType Directory -Path $privateDir -Force | Out-Null
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -noenc -days 30 -subj '/CN=LocalDrop' -addext 'subjectAltName=IP:<IPv4_LAN>' -addext 'basicConstraints=critical,CA:FALSE' -addext 'keyUsage=critical,digitalSignature' -addext 'extendedKeyUsage=serverAuth' -keyout (Join-Path $privateDir 'server.key') -out (Join-Path $privateDir 'server.crt')
openssl x509 -in (Join-Path $privateDir 'server.crt') -noout -ext subjectAltName -dates -fingerprint -sha256
```

Sustituir `<IPv4_LAN>` por la IP real. Restringir ACL de la clave al usuario, SYSTEM y administradores; no copiar la clave al teléfono ni al repo. En Windows seleccionar IP, certificado público y clave, e iniciar el anfitrión. En Android importar por USB el certificado público y comparar su huella SHA-256 DER por un canal independiente antes de marcar la casilla, introducir IP/puerto y el token temporal copiado localmente, y conectar. Si cambia IP, certificado o sesión, repetir provisión/autorización. El token no se guarda en SQLite ni se muestra por defecto; limpiar el portapapeles tras usarlo.

Seleccionar un archivo regular de 0–50 MiB. Para Android → Windows, Android ofrece y Windows acepta antes del contenido. Para Windows → Android, Windows ofrece y Android consulta, acepta y descarga. El receptor conserva el archivo bajo directorio privado de LocalDrop y lo puede exportar explícitamente por stream. El historial muestra la tasa media de la operación, incluidos el consentimiento, la transferencia, la verificación y la confirmación. Los temporales incompletos propios se limpian al arrancar. El guardado queda confirmado tras verificar tamaño y SHA-256. La prueba física y los límites del candidato previo están registrados en [evidencia del Paquete A](evidencias/mvp/paquete-a.md) y [cierre técnico](evidencias/mvp/cierre-tecnico.md).
