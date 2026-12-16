# F1 — interfaz y responsabilidades

Base: F0 `f4131ad`, sobre documentos `0e569d4`. Rama `codex/localdrop-v2-f1-interface`. Merge no realizado ni autorizado.

`main.dart` solo inicializa/componen; `app.dart` crea navegación adaptativa y temas, `app_runtime.dart` inyecta archivos, SQLite, reloj y fábricas de transporte. ConnectionController, TransferController e HistoryController tienen responsabilidades independientes. El controlador monolítico fue retirado sin referencias. Vistas independientes y componentes para tamaños/estados/errores; opciones de conexión técnicas agrupadas en avanzadas. Revisión de archivo precede envío, consentimiento informa origen/tamaño/destino, historial conserva detalles y exportación. No botones v2 sin capacidad implementada.

RED: cuatro pruebas nuevas fallaban sobre la navegación anterior ([red.txt](red.txt)). Durante la migración se detectaron errores del propio harness: desmontaje antes de navegar y espera de SQLite dentro de FakeAsync; se corrigieron moviendo la acción completa a runAsync. La ejecución final [green.txt](green.txt) pasa 40/40, [analysis.txt](analysis.txt) sin incidencias. Incluye v1 íntegro, transferencia real HTTPS loopback a través de los nuevos controladores en ambos sentidos, revisión sin envío, mensajes sin excepciones/rutas privadas, 360/839/840/1280 a texto 200 %, teclado y semántica.

Referencias visuales en `test/goldens/devices_360.png` y `devices_1280.png`: generadas y comprobadas con renderer Flutter de test (fuente Ahem, no captura de hardware). Inspeccionadas en sesión; sirven para regresión geométrica. No equivalen a prueba visual física Android/Windows.

[Windows debug](build-windows.txt): compilado correctamente (31.7 s). [APK debug](build-android.txt): compilado correctamente (80 s). Android emitió avisos de acceso nativo Java y XML SDK v4, sin error. No se instaló el APK ni se modificó firewall/dispositivos. Las compilaciones de esta fase preceden las últimas guardas de ciclo de vida del controlador; la suite/análisis final sí incluyen esas guardas. Los artefactos definitivos se reconstruyen en F7.

Revisión crítica: se evita notificar un controlador de conexión destruido, se libera instantánea si se destruye durante preparación, los errores se convierten a AppFailure sin interpolar texto de excepción y las recargas de historial comparten el Future en curso. La descarga con recibo perdido conserva su ruta en historial v1; recibos tardíos pertenecen a F2.

Continuación: F2, comenzar por pruebas de sesiones/consumo atómico y HTTPS/WSS fijado. SDK Dart 3.13.1 local confirma `customClient`, `maxPayloadLength` y `CompressionOptions.compressionOff`. `pingInterval` nativo exige pong dentro del mismo intervalo, por lo que heartbeat de aplicación permitirá 20 s/60 s sin afirmar equivalencia falsa. QR v1 actual es JSON compacto con seis campos; conservarlo y ampliar versión, sin inventar prefijo URI innecesario. Registrar ajuste en API/plan antes de implementar.

Pendientes físicos de F1: interacción nativa con cámara/picker y transferencia mediante interfaz en Android real, revisión visual del candidato final. Se concentran en F7; no sustituidos por golden/loopback. A1–A4 conservados por regresión local, hardware pendiente. H1 v2 técnico satisfecho; revisión/merge humanos pendientes.
