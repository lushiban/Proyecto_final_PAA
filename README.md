# LocalDrop

Flutter para transferir un archivo por operación en LAN IPv4 sin Internet. El MVP ratificado el 08/12/2026 prioriza Android → Windows; Windows → Android sigue como P1 obligatorio salvo nueva decisión humana. Windows es anfitrión HTTPS y Android inicia conexiones manuales por IP/puerto. Certificado público confiable fuera de banda, token temporal, consentimiento, stream, tamaño/SHA-256, archivo privado sin sobrescritura e historial SQLite son requisitos, no funcionalidades verificadas aún.

**Estado:** Paquete A en desarrollo. No hay aún demo física, build final ni aprobación del profesor acreditados. No usar datos personales o secretos para probar. El alcance original y sus 89 tareas se conservan en `scope/pre-mvp-v1.3`; [decisión de recorte](docs/cambio_alcance.md), [MVP y plan](docs/mvp_entrega.md), [SDD activa](spec/spec.md), [BDD](spec/escenarios.feature), [API](docs/api.md), [arquitectura](docs/arquitectura.md), [seguridad](docs/seguridad.md), [backlog activo](spec/tasks.md).

El código Flutter existente está en [Aplicacion/local_drop](Aplicacion/local_drop/). La configuración de certificados, ejecución y pruebas se documentará con la implementación real; ningún certificado privado o token debe entrar en Git o en un release. CI y protección de `main` existentes se conservan.

## Prueba y ejecución local del Paquete A

Requisitos: Flutter/Dart 3.13.1, Android 10+ o Windows 11 x64, LAN IPv4 compatible. `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build windows --release` y `flutter build apk --release` se ejecutan desde `Aplicacion/local_drop/`. El build de plugins en Windows requiere Modo de desarrollador. Las pruebas de CI y la prueba en dispositivos siguen siendo comprobaciones independientes.

Windows aloja HTTPS. Antes de iniciar, generar fuera de Git una clave P-256 y un certificado servidor autofirmado de entidad final con SAN IP que coincida exactamente con la IPv4 LAN usada, vigencia y EKU `serverAuth`; por ejemplo, con OpenSSL CLI mantenido:

```powershell
$privateDir = Join-Path $env:LOCALAPPDATA 'LocalDrop\tls'
New-Item -ItemType Directory -Path $privateDir -Force | Out-Null
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -noenc -days 30 -subj '/CN=LocalDrop' -addext 'subjectAltName=IP:<IPv4_LAN>' -addext 'basicConstraints=critical,CA:FALSE' -addext 'keyUsage=critical,digitalSignature' -addext 'extendedKeyUsage=serverAuth' -keyout (Join-Path $privateDir 'server.key') -out (Join-Path $privateDir 'server.crt')
openssl x509 -in (Join-Path $privateDir 'server.crt') -noout -ext subjectAltName -dates -fingerprint -sha256
```

Sustituir `<IPv4_LAN>` por la IP real. Restringir ACL de la clave al usuario, SYSTEM y administradores; no copiar la clave al teléfono ni al repo. En Windows seleccionar IP, certificado público y clave, e iniciar el anfitrión. En Android importar por USB el certificado público y comparar su huella SHA-256 DER por un canal independiente antes de marcar la casilla, introducir IP/puerto y el token temporal copiado localmente, y conectar. Si cambia IP, certificado o sesión, repetir provisión/autorización. El token no se guarda en SQLite ni se muestra por defecto; limpiar el portapapeles tras usarlo.

Seleccionar un archivo regular de 0–50 MiB. Para Android → Windows, Android ofrece y Windows acepta antes del contenido. Para Windows → Android, Windows ofrece y Android consulta, acepta y descarga; Android no escucha conexiones. El receptor conserva el archivo bajo directorio privado de LocalDrop y lo puede exportar explícitamente por stream; Windows muestra ruta local. No hay permisos globales de almacenamiento, recuperación, cola, QR, UDP ni mTLS. 100 % de bytes enviados no equivale a confirmación de guardado. La prueba física y los límites pendientes están registrados en [evidencia del Paquete A](evidencias/mvp/paquete-a.md).
