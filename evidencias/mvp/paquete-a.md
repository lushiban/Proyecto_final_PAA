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

PC y Android detectados en la misma LAN; TCP al puerto del anfitrión accesible desde Android. La app Windows inició HTTPS con certificado de prueba efímero cuyo SAN coincide con la IPv4 LAN. La app Android inició y muestra las tres vistas. Certificado público y archivo sintético copiados por USB; clave privada permanece en PC con ACL limitada a usuario, SYSTEM y Administrators. El teléfono rechazó automatizar toques por ADB con `INJECT_EVENTS`; no se cambiaron ajustes del dispositivo. Transferencia física y comprobación de hash/historial: **pendientes de observación** (ver actualización siguiente). No confundir conectividad TCP con transferencia.

## Resultados de prueba física — observados por el usuario el 08/12/2026

Los siguientes resultados fueron **observados y ejecutados por el usuario en dispositivos físicos**, no por el agente. El agente no repitió compilaciones, instalaciones ni transferencias; solo registra lo comunicado. No se conservan capturas, logs ni tokens enlazados: la evidencia es la observación y verificación independientes del usuario.

### Preparación

- `adb install -r` del APK: `Success`. Windows y Android ejecutaron LocalDrop a la vez en dispositivos físicos de la misma LAN (se mantiene la restricción de firma debug del apartado anterior).
- La aplicación Android conectó al anfitrión Windows mediante **HTTPS**: el servidor fue verificado con el certificado público previamente instalado (fuera de banda) y las peticiones se autenticaron con el token temporal. El usuario observó la conexión establecida; no se conserva captura ni log de la negociación.
- Esto demuestra verificación del servidor TLS y autenticación por token, **no** autenticación TLS bilateral (mTLS). ADR-06 sigue abierto y pospuesto.

### P0 — Android → Windows (archivo sintético 5 MiB)

| Dato | Valor |
|---|---|
| Archivo | `localtest-5mib.bin` |
| Tamaño | 5 242 880 B |
| Hora aproximada | 07:59:51 |
| Estado | `completed` en el historial de Android y en el de Windows |
| Duración mostrada — Android | 20 362 ms |
| Duración mostrada — Windows | 9 022 ms |
| SHA-256 en ambos historiales y valor esperado | `943295f134e8c676470d3ebd9a50d0e29f09f7797eccbe965c1168302e1bcd7d` |

- Verificación independiente del usuario: `Get-FileHash -Algorithm SHA256` sobre el archivo recibido en Windows. Coincidencia exacta con el SHA-256 esperado y registrado.
- Las duraciones son valores mostrados por cada app. **No son benchmarks comparables**: se desconoce el intervalo exacto de medición en cada cliente (incluido si cubre consentimiento, escritura, hashing o solo el stream), por lo que no se concluye rendimiento entre plataformas ni se usan como resultado de INV-L01.

### P1 — Windows → Android (archivo sintético 1 MiB)

| Dato | Valor |
|---|---|
| Archivo | `localtest-1mib.bin` (1 048 576 B de valor cero) |
| Hora aproximada | 08:04:45 |
| Estado | `completed` en el historial de Windows y en el de Android |
| Duración mostrada — Windows | 998 ms |
| Duración mostrada — Android | 1 070 ms |
| SHA-256 del original, de ambos historiales y de la copia exportada | `30e14955ebf1352266dc2ff8067e68104607e750abb9d3b36582b8af909fcb58` |

- Verificación independiente del usuario: `Get-FileHash` sobre el original en Windows y `adb shell sha256sum /sdcard/Download/localtest-1mib.bin` sobre la copia exportada a Descargas. Coincidencia exacta con el valor esperado y el registrado en ambos historiales.
- Incidente de la consulta inicial: `sha256sum` falló porque el archivo **aún no había sido exportado** a Descargas. Tras pulsar «Exportar copia» el archivo apareció y su hash coincidió. Es un orden de pasos del usuario, no se clasifica como defecto del software; la exportación a Descargas no había sido probada antes y ahora consta como verificada por este camino.
- Mismas advertencias que P0 sobre comparabilidad de duraciones.

### Contraste con los criterios de A3/A4 y H1

Demostrado por observación del usuario en hardware físico:

- A3 (P0): Android → Windows funciona de extremo a extremo; archivo guardado con el mismo SHA-256 que el origen (verificado de forma independiente); historial `completed` en ambos extremos; certificado público verificado y token temporal admitidos por el cliente.
- A4 (P1): Windows → Android funciona de extremo a extremo; historial `completed` en ambos extremos; integridad verificada de forma independiente sobre el original y sobre la copia exportada en el dispositivo.
- H1 tal como está formulado (Android → Windows íntegro, historial, consentimiento, negativos fundamentales y P1 concluido o pendiente explícito): **los resultados técnicos están cumplidos por observación del usuario**; H1 **no se cierra** en este registro porque exige decisión humana explícita y no se autoaprueba por agente.

Pendientes reales (no cubiertos por estas pruebas):

- No hay captura, log, CSV ni artefacto conservado del run físico; la evidencia es la observación del usuario, sin revisión independiente por tercero.
- Consentimiento por archivo en el flujo físico: no se conservó evidencia textual del paso; los negativos de consentimiento (409 sin consentimiento) siguen acreditados solo en loopback (`flow_probe`).
- Sin prueba física de casos negativos: certificado incorrecto, token caducado o erróneo, rechazo de consentimiento, destino existente sin sobrescritura, archivos de 50 MiB o límite de tamaño, interrupción de red.
- Sin prueba física de nombres conflictivos o Unicode en el destino.
- CI, revisión independiente, PR y aprobación del profesor siguen fuera del alcance de este registro.

## Errores del agente y correcciones

1. Configuración con cascada de `HttpClient` produjo error de compilación en la prueba HTTPS; se reemplazó por asignaciones explícitas y el ensayo pasó.
2. Script de escritura SQLite usó comillas Python incompatibles con cadenas SQL Dart; se corrigió antes de crear el archivo y la prueba SQLite pasó.
3. Script de refinamiento introdujo `+` literal en firma Dart; se retiró, `flutter analyze` y pruebas pasaron.
4. Un test contenía NUL literal y Git lo trató como binario; se sustituyó por `String.fromCharCode(0)` y pasó la regresión, commit de corrección separado.
5. La UI inicial de Windows mostraba el token completo en pantalla y una captura transitoria de herramienta lo incluyó. Esa captura no se añadió al repositorio; se cerró el anfitrión, invalidando el token. La UI ahora lo oculta y permite copia local; build Windows y pruebas volvieron a pasar. No se reproduce el token.

Estos resultados son del agente; no son aprobación humana ni prueba de interoperabilidad física. ADR-06 continúa técnicamente abierto y pospuesto. P1 sigue activo.
