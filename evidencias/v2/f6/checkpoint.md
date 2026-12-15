# Checkpoint Fase 6 — Cola, Compartir Android y Explorador Windows

- **Rama**: `codex/localdrop-v2-f6-os-integration` (base `codex/localdrop-v2-f5-chunks`, `0a7cf26`)
- **Fecha de verificación local**: 2026-12-15
- **F5 CI previo**: run `49657820638` (`codex/localdrop-v2-f5-chunks`, PR #16) — `completed / success`.

## Alcance implementado y verificado localmente

1. **Entrada común y cola persistente (T6.1.1–T6.1.6)**:
   - `Aplicacion/local_drop/lib/domain/incoming_selection.dart`: `IncomingSelection`, `IncomingItem`, `SelectionOrigin` (`androidShare`, `windowsDrop`, `windowsSendTo`, `picker`) con `importId` único.
   - `Aplicacion/local_drop/lib/infrastructure/selection_inbox.dart`: deduplicación por `importId`, validación individual de rutas/directorios/tamaños y tope estricto de 100 elementos con registro de excedente (`overflowCount`).
   - `Aplicacion/local_drop/lib/infrastructure/transfer_queue.dart`: persistencia SQLite en tabla `queue`, reordenamiento (`moveQueueItem`), eliminación limpiando únicamente copias staged privadas (`removeQueueItem`), preparación secuencial de un archivo a la vez con revisión previa (`prepareNextFromQueue`), y estado `needsConfirmation` al reiniciar con elementos pendientes.
   - `V2Host` ahora anuncia la capacidad `queue100` junto a `chunks2` y `recovery` cuando `operationStore != null`.
   - Además se corrigió `DatabaseWorker._send` para ejecutar su cadena `_tail` en `Zone.root` (evitando bloqueos de futures en zonas `FakeAsync` de tests de widgets) y `TransferController.close()` para drenar limpieza antes de cerrar la base en `AppRuntime.close()`.

2. **Compartir en Android (T6.2.1–T6.2.8)**:
   - `Aplicacion/local_drop/android/app/src/main/AndroidManifest.xml`: filtros `ACTION_SEND` y `ACTION_SEND_MULTIPLE`.
   - `Aplicacion/local_drop/android/app/src/main/kotlin/com/example/local_drop/ShareIntentBridge.kt` y `MainActivity.kt`: arranque en frío (`intent`) y caliente (`onNewIntent`), lectura de `EXTRA_STREAM` y `ClipData`, copia streaming por `ContentResolver` sin convertir `content://` en ruta de disco, limpieza de `.tmp` interrumpidos con aviso `takeInterruptedNotice`, y clasificación explícita de cancelación, proveedor inaccesible y almacenamiento insuficiente.

3. **Integración Windows Shell / Enviar a / Explorador (T6.3.1–T6.3.9)**:
   - `Aplicacion/local_drop/windows/runner/windows_shell_integration.cpp` (.h) + `windows_shell_validation.h` + `flutter_window.cpp` + `main.cpp`: recepción `WM_DROPFILES` (`DragAcceptFiles`), argumentos CLI como rutas sin ejecutar comandos, instancia única mediante mutex por SID (`Local\LocalDrop.SingleInstance.<SID>`) y named pipe con DACL explícita solo para el SID del usuario actual y bandera `PIPE_REJECT_REMOTE_CLIENTS`, rechazo individual de directorios/enlaces/archivos virtuales, validación de tamaño (64 KiB) y control chars, e integración con `Mostrar en el Explorador` (`/select,<ruta>`).
   - `tools/windows/register_sendto.ps1` y `tools/windows/unregister_sendto.ps1`: registro/desregistro de `LocalDrop.lnk` por usuario en `SendTo` sin borrar datos recibidos.

## Evidencias observadas en este corte

- Formato y análisis (`Aplicacion/local_drop`): `dart format lib test` (63 archivos, 0 cambios tras formato) y `flutter analyze --no-pub` -> `No issues found!` ([analysis.txt](analysis.txt)).
- Suite completa Flutter/Dart: `flutter test --no-pub --reporter expanded` -> **83/83** pruebas `All tests passed!` ([green.txt](green.txt)), incluyendo las 4 pruebas de `test/f6_queue_os_integration_test.dart` (`SelectionInbox`, `TransferQueue` + reinicio/confirmación, shell Windows/UI SendTo/Mostrar en Explorador sin autoenvío, y `OsIntegrationBridge` Android frío/caliente + aviso interrumpido).
- Compilación Windows + prueba nativa C++: `flutter build windows --debug --no-pub` (14,1 s) + `windows_shell_validation_test.exe` -> `PASS: Windows shell pipe message serialization, bounds and control validation` ([build-windows.txt](build-windows.txt), [windows-shell-native.txt](windows-shell-native.txt)).
- Scripts PowerShell SendTo en directorio temporal aislado (`-SendToDir`): creación y eliminación verificada de `LocalDrop.lnk` conservando intacto el binario de prueba ([sendto-script.txt](sendto-script.txt)).
- Compilación Android debug APK: `flutter build apk --debug --no-pub` -> `Built build\app\outputs\flutter-apk\app-debug.apk` (56,1 s) ([build-android.txt](build-android.txt)).

## Límites y pendientes para F7 / validación física

- La compartición real desde galería y gestor de archivos Android (cold/warm real, muerte de proceso OS mid-copy, URI sin tamaño) y la interacción real de Explorador Windows (arrastre directo sobre ventana y activación de segunda instancia desktop live) requieren dispositivos/sesión interactiva física y se mantienen pendientes como verificación física/desktop fuera de mocks.
