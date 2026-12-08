# Cierre técnico candidato del MVP — 08/12/2026

Rama `codex/mvp-paquete-a`, base inicial `913d97e`, cambios de código/pruebas en `19018fd`. El usuario comunicó P0 y P1 físicos sobre el Paquete A anterior a estas correcciones; [registro separado](paquete-a.md). Esta página acredita únicamente verificaciones locales de la versión candidata. No acredita nueva prueba física, CI ni release publicado.

## Cambios de cierre y TDD

| Requisito | RED observado | GREEN observado |
| --- | --- | --- |
| L-AC-02, caducidad temporal | `flutter test --no-pub test/https_security_test.dart --plain-name 'token expires after ten minutes without restarting host'`: exit 1, constructor sin `now` | misma prueba: exit 0; reloj inyectado, válida hasta antes de 10 min y rechazada en el límite |
| L-RF-10, tasa media | prueba focal de historial: exit 1, getter ausente | `flutter test --no-pub test/history_store_test.dart`: exit 0, 2 pruebas |
| L-RF-12, limpieza al arranque | prueba focal de temporales: exit 1, método ausente | `flutter test --no-pub test/file_store_test.dart`: exit 0, 3 pruebas |

La tasa media = bytes observados localmente / intervalo entre inicio de operación y resultado local, con microsegundos; incluye consentimiento, envío/descarga, verificación y confirmación según rol. No mide exclusivamente velocidad de red y se omite con duración no positiva. La limpieza solo visita `temp/source-*` y `temp/receive-*` del directorio privado al inicio, sin eliminar `received/` ni entradas con otros nombres. La prueba de fallo de escritura se reforzó para comprobar en **el mismo almacén** el archivo confirmado anterior y la ausencia de nueva publicación.

Las pruebas TLS aportadas por Claude generan dos certificados RSA sintéticos en Dart (`test/support/tls_fixtures.dart`) y eliminan el directorio temporal. La generación propia ocupa 449 líneas y añade coste de mantenimiento en pruebas; se conservó porque pasó el handshake real en la suite local, evita certificados privados preexistentes y no se añadió una dependencia nueva sin revisión. Este generador no se usa en producción. No hay `test/support/_probe.dart` en el worktree inspeccionado.

## Verificaciones observadas

| Comando | Código | Resultado |
| --- | ---: | --- |
| `flutter test --no-pub` antes de estos cambios | 0 | 18 aprobadas |
| `flutter analyze --no-pub` tras cambios | 0 | Sin problemas |
| `flutter test --coverage --no-pub` tras cambios | 0 | 21 aprobadas, 0 fallidas, 0 omitidas reportadas |
| LCOV `coverage/lcov.info` | — | LH 562 / LF 1082 = 51,94 % de líneas instrumentadas |
| `flutter build apk --release --no-pub` | 0 | APK candidato 55 991 089 B |
| `flutter build windows --release --no-pub` | 0 | `build/windows/x64/runner/Release/local_drop.exe` |

Los builds se ejecutaron en secuencia por el problema de memoria del equipo. El ZIP Windows contiene `local_drop.exe`, `flutter_windows.dll`, `sqlite3.dll`, `native_assets.json` y `data/` con assets. Los artefactos se guardaron fuera de Git. El APK usa firma de demostración; verificar su configuración antes de distribuirlo.

| Artefacto local | Bytes | SHA-256 |
| --- | ---: | --- |
| `LocalDrop-Android-v1.0-candidate.apk` | 55 991 089 | `62CB460E9B2208999E2E58E83FB7CAFEEBEF682134E398EF5F5E5D2ABD7CD944` |
| `LocalDrop-Windows-x64-v1.0-candidate.zip` | 13 193 940 | `7F1EB78C79756E04D035CA36A856F2DA8529DAB54D5CF2ED42342C137179A7CA` |

CI del [PR borrador #7](https://github.com/lushiban/Proyecto_final_PAA/pull/7): [run 48127726658](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48127726658), código 0; Ubuntu concluyó formato, análisis, pruebas, cobertura y APK debug; Windows concluyó build x64 debug y ZIP. Este run corresponde al commit `8be4fc7`; el ajuste documental posterior requiere un nuevo check. [MCP](../mcp/sesion-mvp.md) y [bloque avanzado](../../docs/bloque_avanzado.md) tienen evidencia propia.

Pendientes: prueba física de la versión candidata en ambos sentidos y negativos físicos, licencia, revisión académica si corresponde y autorización de release. El responsable [aprobó H1 y merge](aprobacion-h1.md) con el límite de no haber probado el candidato; no autorizó release. No declarar `v1.0` definitivo hasta resolver esos bloqueos.
