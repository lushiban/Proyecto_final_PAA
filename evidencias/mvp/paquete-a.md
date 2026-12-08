# Paquete A — evidencia observada al 08/12/2026

## Alcance y Git

- Usuario ratificó los dos documentos de cambio el 08/12/2026 y autorizó A1–A4, dependencias indicadas, commits locales y pruebas en PC/Android. No consta aprobación del profesor.
- Worktree separado `codex/mvp-paquete-a` desde `fdf21f235bb96fcc402775c9a75813617f130828`; `main` local estaba retrasado respecto del último main conocido y `origin/main` local también. Tag local `scope/pre-mvp-v1.3` fija SDD/API/BDD/backlog original. Worktree `spike/mtls-identity` preservado; se copiaron informe N10 y diez logs de texto saneados, sin claves, certificados, tickets serializados ni binarios.
- N10: PASS conductual local para ofertas efectivas, mecanismo interno exacto del rechazo no demostrado. No se repitió.

## Pruebas de código y transporte

- `flutter test --no-pub test/domain_test.dart`: RED observado por import/módulo ausente; GREEN 4/4 después de implementar dominio.
- `flutter test --no-pub test/file_store_test.dart`: RED observado por módulo ausente; GREEN 2/2 después de snapshot SHA-256 y publicación privada.
- `flutter test --no-pub test/history_store_test.dart`: RED observado por módulo ausente; GREEN 1/1 con SQLite real y reapertura.
- `flutter test --no-pub`: 8/8, incluidos tres destinos de navegación en widget.
- `flutter analyze --no-pub`: cero issues tras correcciones.
- `tool/https_probe.dart` con dos certificados de prueba efímeros y OpenSSL CLI 3.5.6 fuera de Git: certificado esperado + token válido 204, token ausente 401, certificado distinto rechazado antes de petición HTTP observada (contador cero). Certificados y claves eliminados al terminar. Solo loopback, no acredita Android.
- `dart run tool/flow_probe.dart <fixture efímero>`: ambos sentidos HTTPS con archivo, verificación y SQLite pasaron en loopback; token erróneo 401 y contenido previo al consentimiento 409. `dart` directo falló por activo nativo SQLite ausente; `dart run` ejecutó build hooks y pasó. Ninguna ruta de test contiene datos reales.
- `flutter build windows --release --no-pub`: build Windows x64 completado; repetido después de ocultar el token de UI. `flutter build apk --release --no-pub`: APK completado (53,4 MB), instalado por ADB en Android autorizado. CI y artefactos instalables finales no evaluados.

## Actualización 08/12/2026 (continuación tras cambios de UI)

- Instancia anterior de `local_drop.exe` (PID 3936) detenida; no había escucha en 45455. No se detuvo ninguna otra instancia.
- Revisado `app_controller.dart`: la importación de certificado ya usa `readAsBytes()` del selector, no `File(path)`, de modo que funciona con URI de contenido en Android. Sin cambios de lógica.
- `dart format --set-exit-if-changed lib test tool`: 0 archivos modificados. `flutter analyze --no-pub`: cero issues. `flutter test --no-pub`: 8/8 PASS tras la modificación (Mostrar token 90 s).
- `flutter build windows --release --no-pub`: `local_drop.exe` compilado (43,8 s). `flutter build apk --release --no-pub`: `app-release.apk` 53,4 MB; `adb install -r`: Success en `6ae27ebd`.
- Límite detectado: el APK release usa la firma **debug** (`signingConfigs.getByName("debug")`, plantilla Flutter sin `key.properties`). No apto para distribuir; instalar con `-r` exige misma firma previa. No se cambió sin autorización.
- Fixtures de prueba física: certificado público `server.crt` (SAN IP `192.168.100.34`, expira 09/12/2026, huella SHA-256 `43ce19218765a3e60cae81db518d862d903bb2c7302d507ddae4c9e85e995011`) y archivo sintético `localtest-5mib.bin` (5 242 880 B, SHA-256 `943295f134e8c676470d3ebd9a50d0e29f09f7797eccbe965c1168302e1bcd7d`) copiados a `/sdcard/Download/` del teléfono. Clave privada permanece solo en PC.
- Reglas de firewall entrantes `local_drop.exe` Allow ya existentes; sin cambios.

## Prueba física en curso

PC y Android detectados en la misma LAN; TCP al puerto del anfitrión accesible desde Android. La app Windows inició HTTPS con certificado de prueba efímero cuyo SAN coincide con la IPv4 LAN. La app Android inició y muestra las tres vistas. Certificado público y archivo sintético copiados por USB; clave privada permanece en PC con ACL limitada a usuario, SYSTEM y Administrators. El teléfono rechazó automatizar toques por ADB con `INJECT_EVENTS`; no se cambiaron ajustes del dispositivo. Transferencia física y comprobación de hash/historial: **pendientes de observación**. No confundir conectividad TCP con transferencia.

## Errores del agente y correcciones

1. Configuración con cascada de `HttpClient` produjo error de compilación en la prueba HTTPS; se reemplazó por asignaciones explícitas y el ensayo pasó.
2. Script de escritura SQLite usó comillas Python incompatibles con cadenas SQL Dart; se corrigió antes de crear el archivo y la prueba SQLite pasó.
3. Script de refinamiento introdujo `+` literal en firma Dart; se retiró, `flutter analyze` y pruebas pasaron.
4. Un test contenía NUL literal y Git lo trató como binario; se sustituyó por `String.fromCharCode(0)` y pasó la regresión, commit de corrección separado.
5. La UI inicial de Windows mostraba el token completo en pantalla y una captura transitoria de herramienta lo incluyó. Esa captura no se añadió al repositorio; se cerró el anfitrión, invalidando el token. La UI ahora lo oculta y permite copia local; build Windows y pruebas volvieron a pasar. No se reproduce el token.

Estos resultados son del agente; no son aprobación humana ni prueba de interoperabilidad física. ADR-06 continúa técnicamente abierto y pospuesto. P1 sigue activo.
