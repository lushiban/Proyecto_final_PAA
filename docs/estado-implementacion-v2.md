# LocalDrop v2 — trabajo realizado y continuidad

Fecha de corte: **15 de diciembre de 2026**. Informe solicitado por el titular para dejar constancia del trabajo y permitir que otro agente continúe.

La fuente principal de seguimiento sigue siendo [plan-ejecucion-v2.md](plan-ejecucion-v2.md). Este informe complementa sus casillas con el estado real del código, Git, pruebas y pendientes. Las anotaciones cronológicas anteriores pueden describir estados ya superados; este corte identifica cuál fue la última observación disponible.

## 1. Estado general

**El plan F0–F7 no está terminado.** F0 y F1 tienen implementación y verificación local; F2 funciona y tiene CI verde en el commit indicado, pero conserva una tarea dependiente de recuperación. F3 está implementada y probada localmente, con validación física pendiente y una corrección de CI todavía sin commit. F4 tiene trabajo local parcial, todavía sin integrar ni cerrar. F5, F6 y F7 no se han implementado.

La aplicación implementada sigue transfiriendo **0–50 MiB**. No se han habilitado ni demostrado transferencias de 10 GiB, recuperación por bloques, cola de cien archivos ni Compartir/Enviar a. Las capacidades anunciadas son `content50`, `events` y `receipts`.

| Fase | Estado al corte | Evidencia principal | Falta para cerrarla |
|---|---|---|---|
| F0 — base y contratos | Implementada; referencia y correcciones verificadas | Baseline 27 pruebas; cierre 32; análisis | Pruebas físicas generales se conservan para F7 |
| F1 — interfaz | Implementada; verificación local | 40 pruebas, análisis, Windows/APK debug, accesibilidad y referencias visuales | Validación física de interfaz/cámara/picker y revisión humana |
| F2 — sesiones/eventos | Implementada; CI verde en `811fb08` | 53 pruebas al cierre; HTTPS/WSS real loopback; ambos jobs CI PASS | T2.1.6 con F4/F5; p95 de notificación en LAN física |
| F3 — descubrimiento | Implementada localmente; cierre remoto pendiente | 59 pruebas locales, análisis y builds; corrección posterior 12 pruebas focales | Subir corrección SQLite y observar CI; matriz física de descubrimiento/permisos |
| F4 — persistencia | **Parcial, cambios locales sin commit** | Migración/historial: 6 pruebas; almacenamiento/operaciones: 7; build Windows | Resolver el estado transitorio del historial, integrar servicios, completar credenciales/limpieza/UI y validar todo |
| F5 — grandes/recuperación | No implementada | Solo contrato/documentación | Todas sus etapas |
| F6 — cola e integración del SO | No implementada | Solo contrato/documentación | Todas sus etapas |
| F7 — validación y entrega | No ejecutada como fase | Evidencias parciales de fases anteriores | Validación integral, física, rendimiento, MCP, documentación final y candidato |

Los números corresponden a ejecuciones distintas. No deben sumarse como cobertura acumulada: algunas pruebas se repiten entre archivos y fases. Loopback, pruebas de canales y compilaciones no acreditan una transferencia entre un teléfono y una PC.

## 2. Autorizaciones y restricciones vigentes

- El titular autorizó implementar completamente F0–F7 y actualizar especificaciones/instrucciones, preservando la historia.
- También autorizó **push de `codex/localdrop-v2-*` al repositorio y PR en borrador para F0–F7**. No es necesario volver a pedir esa autorización.
- Merge y publicación siguen requiriendo aprobación humana. No se realizó ninguno.
- No se instalaron artefactos de esta evolución en dispositivos ni se modificó el firewall.
- La firma Android de distribución no está configurada: los builds candidatos usados son debug; el mecanismo heredado también utiliza firma debug en la configuración denominada release.
- Se preservaron `.claude/`, `historial-claude-final.txt` y los trabajos históricos. No ejecutar `reset`, `clean`, stash destructivo ni tocar el worktree histórico de mTLS.
- Las restricciones antiguas del MVP que excluían descubrimiento y recuperación se actualizaron para el alcance autorizado en `AGENTS.md`. No se autorizó incorporar nube, servidor Android, mTLS ni servicio permanente en segundo plano.

## 3. Repositorio, ramas y PR

Repositorio local:

```text
C:\Users\eduta\Documents\Universidad\Semestre 3\Programacion de Apps\Proyecto_final
```

Remoto: [lushiban/Proyecto_final_PAA](https://github.com/lushiban/Proyecto_final_PAA).

Base original revisada: `70a9a2f3bbbfe85a11a9476d7665f387af694726`.

**Rama actual:** `codex/localdrop-v2-f4-persistence`. **HEAD actual:** `7a12b11`. Hay cambios locales sin commit; no asumir que HEAD contiene F4 ni la última corrección de F3.

| Rama | Commits de esta fase | PR / base | Situación |
|---|---|---|---|
| `codex/localdrop-v2-f0-base` | `0e569d4`, `f4131ad` | [#11](https://github.com/lushiban/Proyecto_final_PAA/pull/11), base `main` | Subida; borrador |
| `codex/localdrop-v2-f1-interface` | `c49378b` | [#12](https://github.com/lushiban/Proyecto_final_PAA/pull/12), base F0 | Subida; borrador |
| `codex/localdrop-v2-f2-sessions` | `bf08b2f`, `38ae21e`, `811fb08` | [#13](https://github.com/lushiban/Proyecto_final_PAA/pull/13), base F1 | Subida; borrador; CI verde observado en `811fb08` |
| `codex/localdrop-v2-f3-discovery` | `7a12b11` | [#14](https://github.com/lushiban/Proyecto_final_PAA/pull/14), base F2 | Subida; borrador; corrección posterior local pendiente |
| `codex/localdrop-v2-f4-persistence` | Ninguno propio todavía | Sin PR | Rama local sobre F3; implementación parcial sin commit |

No se crearon ramas F5–F7. Se trabaja en el checkout existente, sin nuevo worktree. Los PR están apilados para continuar sin eludir la aprobación humana del merge.

### CI observado

- F0, `f4131ad`: ambos checks SUCCESS, [run 49499976652](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/49499976652).
- F1: no se observaron checks propios; el filtro anterior solo disparaba CI para las bases originales. No se declara CI verde propio de #12.
- F2, `38ae21e`: Windows pasó; Ubuntu pasó 51 pruebas y falló dos comparaciones visuales. [Run 49578763487](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/49578763487).
- Se corrigió CI en `811fb08`: las referencias de píxeles creadas en Windows se comparan en Windows; semántica/diseño/interacción siguen ejecutándose en Ubuntu. No se aumentó tolerancia ni se regeneraron imágenes para ocultar diferencias. **Ambos jobs PASS** en [run 49581472876](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/49581472876).
- F3, `7a12b11`: Ubuntu pasó 58 pruebas y falló el control de contención SQLite. [Run 49582357529](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/49582357529). Windows estaba pendiente en la última consulta específica de sus checks; no se verificó aquí su resultado posterior. La corrección local aún no tiene CI.

## 4. Qué se hizo en F0

Se revisaron repositorio, instrucciones, cambios preexistentes, herramientas, SDK y firma. Se registró una referencia reproducible y se incorporó el nuevo alcance autorizado sin borrar el MVP.

Documentos activos creados/actualizados:

- [AGENTS.md](../AGENTS.md), [spec.md](../spec/spec.md).
- [Especificación v2](../spec/evolucion-v2.md), [escenarios v2](../spec/evolucion-v2.feature).
- [API v2](api-v2.md), [ADR-07](adr/ADR-07-evolucion-v2.md).
- [Plan de ejecución](plan-ejecucion-v2.md).
- Copias históricas literales en `docs/history/mvp-2026-12-14/`: instrucciones, especificación y plan propuesto original.

Correcciones reales del transporte v1:

- Espera de recibo Windows → Android limitada a sesenta segundos; falta de confirmación ya no retiene indefinidamente el cupo.
- Limpieza del identificador activo del cliente al terminar, cancelar o fallar.
- Orden de transición/recibo ajustado para evitar una carrera.
- Pruebas de cancelación, parada del anfitrión, caducidad y cambio de red lógico.

Se conservó la caducidad fail-closed de v1 durante la carga. Desacoplar emparejamiento/sesión pertenece a v2. Se definió manifiesto paginado para evitar que 5120 hashes de 10 GiB contradigan el máximo JSON de 64 KiB.

Evidencia: [checkpoint F0](../evidencias/v2/f0/checkpoint.md), carpeta `evidencias/v2/f0/`. Baseline 27 pruebas; cuatro fallos RED observados; cierre 32 pruebas y análisis limpio.

## 5. Qué se hizo en F1

- `main.dart` reducido a arranque; composición en `app.dart` y `app_runtime.dart`.
- Controladores separados de conexión, transferencias e historial; retirado el controlador monolítico.
- Material 3 claro/oscuro, tres vistas, componentes comunes, navegación inferior bajo 840 px y lateral desde ese ancho.
- Opciones técnicas avanzadas separadas del flujo principal; selección y revisión antes de ofrecer; consentimiento explícito; historial con detalles/exportación.
- Mensajes de error seguros mediante `AppFailure`, sin mostrar directamente excepciones que puedan contener rutas o secretos.
- Guardas de destrucción y recarga coordinada de historial para evitar notificaciones tardías y consultas redundantes.

Verificado: 40 pruebas, análisis limpio, builds Windows/APK debug, anchos 360/839/840/1280, texto 200 %, teclado y semántica. Transferencias bidireccionales reales por HTTPS loopback mediante los controladores. Las imágenes en `test/goldens/` son referencias del renderizador de pruebas, **no capturas de hardware**.

Evidencia y límites: [checkpoint F1](../evidencias/v2/f1/checkpoint.md).

## 6. Qué se hizo en F2 y qué falta

Código principal en `LIB/infrastructure/`: `session_service.dart`, `event_hub.dart`, `event_client.dart`, `v2_host.dart`, `v2_client.dart`; modelos en `LIB/protocol/v2/`.

- Canje atómico de token QR de un uso; sesión aleatoria de 256 bits solo en memoria, inactividad 30 minutos y máximo absoluto ocho horas. Polling/ping no renuevan la sesión.
- Rutas `/localdrop/v2` en el mismo HTTPS; exclusión de operaciones simultáneas con v1.
- WSS autenticado, certificado fijado, compresión desactivada, mensajes de 64 KiB, secuencias/revisiones y límite de cien eventos sin ACK.
- Snapshot HTTPS al conectar/reconectar; reintentos exponenciales con jitter; progreso limitado a cuatro eventos por segundo; heartbeat de aplicación 20/60 segundos.
- Ofertas automáticas visibles en la interfaz, revisión y aceptación por archivo; modo compatible v1 explícito.
- Idempotencia, resultados terminales consultables, recibo pendiente/tardío/duplicado y persistencia local anterior al recibo. El archivo guardado se conserva si la confirmación falla.
- Historial v2 actualizado sin duplicar el resultado; paginación y límites de operaciones/claves en memoria.
- Apagado HTTPS garantizado incluso si falla la persistencia del historial.

Decisiones técnicas verificadas:

- Upgrade WSS manual con el mismo `HttpClient` fijado y redirecciones desactivadas: el camino `WebSocket.connect(customClient:)` del SDK inspeccionado no establecía esa restricción.
- Código privado de cierre `4008` por saturación: Dart 3.13.1 rechazó `1013` en prueba.
- QR conserva el sobre JSON compacto de seis campos, acepta v1/v2; no se añadió un esquema de URI innecesario.

Pruebas al cierre: 53/53; análisis; builds Windows/APK. HTTPS/WSS real loopback, reinicio, pérdida de eventos/recibos, autorización antes de upgrade, saturación, caducidad y consentimiento visible. [Checkpoint F2](../evidencias/v2/f2/checkpoint.md).

**Pendiente T2.1.6:** conservar progreso al expirar la sesión absoluta cuando exista recuperación F4/F5. También queda pendiente medir p95 de notificación <1 s en LAN física. La recuperación actual no existe y no se anuncia.

## 7. Qué se hizo en F3 y qué falta

- Windows: `windows_discovery.cpp/.h`, registro DNS-SD real por API nativa, vinculado a la IPv4/interfaz elegida y posterior al inicio HTTPS. Identidad efímera de anuncio, versión y capacidades; sin tokens ni claves. Retirada al detener/cambiar red, callbacks asíncronos y gestión de cancelación/cierre.
- Android: `NsdBridge.kt`, NSD nativo, IPv4, límites de datos y cien servicios; una resolución simultánea para compatibilidad Android 10, dentro del máximo de cuatro. Generaciones descartan respuestas de redes anteriores.
- `discovery_service.dart` y vista Dispositivos: encontrados como identidad sin verificar; seleccionar limpia confianza previa y rellena dirección/puerto, sin abrir una conexión autenticada. QR/manual establecen la confianza.
- Permisos condicionados por SO y target; revisión al volver a la actividad. El permiso LAN se comprueba antes de crear el transporte.
- Mínimo Android fijado a API 29; target/compile permanecen en 36. No se declara ACCESS_LOCAL_NETWORK para target ≤36, conforme a la documentación consultada.
- [Guía de descubrimiento y firewall](descubrimiento-v2.md), sin ejecutar cambios de firewall.

Verificado localmente: 59/59 pruebas, análisis limpio y builds Windows/APK debug. Las pruebas incluyen datos malformados, nombres iguales/IDs distintos, límite de lista, desaparición/reset, denegación previa al transporte y retirada fallida visible. [Checkpoint F3](../evidencias/v2/f3/checkpoint.md).

### Incidencia abierta de CI F3

La regresión local detectó `SQLITE_BUSY` al leer durante escritura de recibo. Se reprodujo con una transacción EXCLUSIVE y se añadió espera SQLite. Pasó localmente, pero CI Ubuntu volvió a fallar ese control.

Se preparó una corrección que reintenta asíncronamente BUSY/LOCKED durante un máximo de cinco segundos, repitiendo la operación completa y su rollback. **Pasaron 12 pruebas focales** de historial y HTTPS/WSS en `green-history-retry.txt`. La corrección permanece local en `history_store.dart`: el último commit/push no se ejecutó. No está probado que el problema de CI haya quedado resuelto hasta subirla y observar el run.

No se ha demostrado la causa interna específica de la diferencia SQLite Windows/Ubuntu. No presentar esa hipótesis como hecho.

### Pendientes F3

- Subir esa corrección, verificar CI del commit exacto y registrar el resultado.
- T3.3.2: si se migra a target 37, incorporar declaración/flujo correspondiente y validar en ese SO; el candidato actual apunta a 36.
- T3.3.3: denegación/revocación/retorno de Ajustes en dispositivo real.
- Dos anfitriones con nombres iguales, desaparición, hotspot, multicast bloqueado y cambios físicos de interfaz/red.
- Criterio físico: al menos diecinueve de veinte descubrimientos en diez segundos o menos sobre la red de referencia.

## 8. F4: trabajo parcial y estado transitorio exacto

**F4 no debe marcarse completada. No tiene commit ni PR propio.** Hay código real y pruebas parciales, pero todavía no está integrado en todos los flujos.

### Base de datos

Se creó `database_worker.dart`: un propietario isolate por ruta de base, ejecución serializada de solicitudes y transacciones, sin pasar conexiones SQLite entre isolates. La conexión se cierra entre solicitudes. Migración transaccional a `user_version=2`, aditiva:

- `operations`, `chunks`, `queue`, `receipts`, `managed_assets`.
- Preservación de ajustes/historial v1, incluidas filas históricas duplicadas.
- Mapa de recibos único por operación/dirección para nuevos upserts.
- `operation_store.dart`: creación/consulta/actualización, registros de bloques y archivos administrados, estados activos → interrumpido y cola → requiere confirmación al reiniciar.

Pruebas de `operation_store_test.dart` + `history_store_test.dart`: **6/6** en [db.txt](../evidencias/v2/f4/db.txt). Incluyen migración, reapertura, rollback y veinte escrituras concurrentes de un mismo recibo. El RED inicial fue un fallo de compilación por clases aún ausentes, no un fallo conductual.

### Almacenamiento y credenciales

- `managed_storage.dart`: áreas separadas source/blocks/assembly, paths propios validados, limpieza por registros, retención de siete días, descarte y conteo de bytes. Conserva archivos publicados y rutas no registradas. Falta integración en el arranque y con el motor.
- `storage_budget.dart`: reserva lógica, doble espacio pendiente para receptor y margen de 512 MiB, control de reservas acumuladas; consulta nativa de espacio libre. No elimina el riesgo de disco lleno posterior.
- `secure_recovery_store.dart`: escritura de blobs cifrados, nunca plaintext deliberado; canal nativo, identificador validado y error si la clave no está disponible.
- Android `SecureRecoveryBridge.kt`: AES-256-GCM, clave no exportable Android Keystore, IV aleatorio, identificador de operación como AAD; consulta `StatFs`. Se añadió `allowBackup=false`. Falta build APK F4 y ejecución en dispositivo.
- Windows `storage_crypto.h` y `windows_storage.cpp/.h`: DPAPI del usuario con binding a operación y consulta de espacio disponible; integrado el canal en el runner.
- `storage_crypto_test.cpp`: prueba nativa escrita para roundtrip, binding y alteración. **Todavía no se compiló/ejecutó ese target de prueba.**

Pruebas de operaciones + almacenamiento: **7/7** en [storage.txt](../evidencias/v2/f4/storage.txt). Incluyen conservación/expiración, archivos no registrados/publicados, paths inválidos, reserva insuficiente y fallo seguro cuando el adaptador de claves falla. No acreditan AES-GCM en Android ni DPAPI ejecutado. Parte de estas pruebas se añadió después del código; no se afirma un RED conductual previo que no se observó.

Build Windows F4: compiló debug en 15,6 s, [build-windows.txt](../evidencias/v2/f4/build-windows.txt). Es un build sobre árbol de trabajo con cambios, sin commit de procedencia definitivo. No acredita cierre de fase.

### MUY IMPORTANTE: dos versiones del historial al interrumpirse

Para corregir primero el PR F3 sin mezclar F4 se preservó temporalmente el historial nuevo:

1. `LIB/infrastructure/history_store.dart` contiene actualmente **la variante F3 corregida**, con esquema v1 y reintento asíncrono; pasó las doce pruebas focales citadas.
2. `LIB/infrastructure/history_store.dart.f4` contiene **la variante F4**, que delega en `DatabaseWorker` y utiliza el esquema v2. Fue la usada en las pruebas F4 de migración.
3. `database_worker.dart` **todavía usa `PRAGMA busy_timeout=5000`**; no recibió el reintento asíncrono observado necesario en CI.

El comando que iba a guardar/subir primero la corrección F3 fue bloqueado antes de ejecutarse; las acciones posteriores de restaurar F4 y trasladar el reintento al worker tampoco se ejecutaron. **No borrar el archivo `.dart.f4` como si fuera basura ni lanzar F4 asumiendo que la variante activa ya migra a v2.** Este informe conserva el estado tal como quedó; no se alteró código para preparar el informe.

### Pendientes de implementación/verificación F4

| Tareas del plan | Situación y trabajo restante |
|---|---|
| T4.1.1–T4.1.5 | Código y pruebas parciales disponibles; completar variante activa del historial, reintento serializado en worker, integración y regresión. Verificar migración interrumpida por caída de proceso, no solo rollback por excepción |
| T4.1.6 | Conversión a interrumpido implementada en repositorio y probada; integrar en arranque real de la app |
| T4.2.1–T4.2.3 | Almacenamiento administrado y retención escritos/probados en aislamiento; sustituir `cleanIncompleteAtStartup` general del runtime y registrar también el trabajo que corresponda de v1; reconciliar archivos/registros/orfandad |
| T4.2.4 | Falta UI de espacio ocupado, operaciones conservadas y descarte con consentimiento |
| T4.2.5–T4.2.6 | Presupuesto probado con proveedor de espacio controlado; integrar antes de aceptar/preparar, comprobar adaptadores reales y ENOSPC durante escritura |
| T4.3.1–T4.3.2 | Falta emitir la credencial aleatoria de 256 bits por aceptación y guardar únicamente su hash en el anfitrión, con ciclo de vida real |
| T4.3.3–T4.3.4 | Adaptadores Keystore/DPAPI escritos; Windows compila. Falta prueba nativa DPAPI y build/prueba Android; revisar atomicidad, binding y credencial ilegible |
| T4.3.5 | Invalidación parcial en estados/limpieza; falta enlazar cancelación/finalización/expiración real del transporte y borrado seguro de la copia protegida |
| T4.3.6 | Falta flujo de nuevo emparejamiento y confirmación explícita de reanudación; depende también del motor F5 |

Revisión crítica pendiente: ciclo de vida/cierre/fallo del isolate, orden de solicitudes durante reintentos, directorios ya registrados, registros sin archivos, enlaces, validación defensiva de argumentos nativos, fallos de escritura/rename de credenciales y coherencia de operación/archivo/recibo. No anunciar `recovery` mientras el flujo completo no esté verificado.

## 9. Qué falta implementar en F5

Todas las tareas T5.1.1–T5.4.6 permanecen pendientes de implementación del motor:

1. Preparación: instantánea privada por streaming, tamaño real, SHA-256 global y por bloque en la copia; límite 10 GiB, manifiesto inmutable/canónico, progreso y preparación de como máximo el siguiente archivo.
2. Bloques: uno cada vez, inicialmente 2 MiB; índice/longitud/hash, archivo temporal individual, cierre + persistencia antes de confirmar; duplicados iguales idempotentes y diferentes rechazados.
3. Fallos: treinta segundos de inactividad, tres reintentos transitorios, pausa y reanudación explícita.
4. Recuperación: revalidar bloques al reiniciar, comparar manifiesto/digest, recuperar mapa y reenviar solo ausentes/dañados. Exigir credencial, consentimiento y sesión nueva; certificado cambiado exige QR nuevo antes de credencial.
5. Finalización: ensamblar por streaming, verificar SHA/tamaño completo, publicar en directorio único del mismo volumen, persistir antes del recibo y reconciliar caída entre rename y DB.
6. Liberar trabajo/credenciales cuando corresponda, sin borrar archivos publicados.

Faltan `transfer_manifest.dart`, `chunk_store.dart`, `chunk_transfer_engine.dart`, `recovery_service.dart` y rutas/cliente/UI de bloques. Las tablas escritas en F4 no equivalen a esas funciones.

Validación requerida: 0 bytes, bordes de bloque, 50 MiB, 1 GiB, 10 GiB; cortes durante escritura/confirmación/ensamblado/publicación, reinicio de ambos procesos, corrupción selectiva y cancelación. Límite de buffers propios 16 MiB. Transferencia física de 10 GiB en ambos sentidos y SHA original conservado siguen pendientes.

## 10. Qué falta implementar en F6

Todas las tareas T6.1.1–T6.3.9 siguen pendientes:

- Entrada común `IncomingSelection`, hasta cien elementos, errores por archivo, quitar/reordenar, cola persistente, una transferencia activa y consentimiento individual. Reinicio exige confirmar continuación.
- Android `ACTION_SEND`/`ACTION_SEND_MULTIPLE`, arranque frío/caliente, `EXTRA_STREAM` y `ClipData`, URI `content://`, `ContentResolver` y copia streaming mientras el permiso temporal sea válido. No convertir URI a ruta. Distinguir proveedor inaccesible, cancelación, disco lleno y pérdida de permiso tras muerte del proceso.
- Windows `WM_DROPFILES`, acceso directo **Enviar a** por usuario, argumentos como rutas sin ejecutar comandos, una instancia mediante mutex y canal local con ACL del usuario y rechazo de clientes remotos.
- Límites y validación de mensajes/rutas/tipos; rechazar directorios, enlaces y virtuales no compatibles con explicación; Mostrar en el Explorador; desregistro sin borrar recibidos.

No hay implementados todavía `selection_inbox`, `transfer_queue`, `ShareIntentBridge.kt`, `windows_shell_integration` ni scripts Enviar a. Validar app cerrada/abierta, cien archivos, Unicode/espacios, segunda instancia y caída durante importación.

## 11. Qué falta ejecutar en F7

Todas las tareas T7.1.1–T7.3.8 siguen abiertas como fase final:

- Recorrido integral descubrimiento → QR → oferta → consentimiento → transferencia → historial, ambos sentidos, sobre candidato concreto.
- Recuperación de transferencia iniciada desde Compartir/Enviar a, suspensión, bloqueo de pantalla, red cambiante, disco lleno, compatibilidad v1 y versiones incompatibles.
- Medir preparación/red/verificación/confirmación por separado; comparar bloques de 256 KiB, 1 MiB y 2 MiB, cinco repeticiones; memoria/CPU/fluidez/retransmisión/dispersión. Mantener 2 MiB salvo mejora de mediana ≥10 % sin regresión de memoria/recuperación.
- Actualizar README, arquitectura, API, seguridad y guía final; conservar historia separada.
- Fixtures sintéticos MCP v2 y actualización del Skill; ejecutar realmente las herramientas antes de afirmar nueva cobertura. El Skill fue leído, pero **no se ejecutaron herramientas MCP para validar v2** ni se añadieron fixtures v2 en esta ejecución.
- Preparar APK y paquete Windows completos, hashes y procedencia sobre el commit candidato exacto; configuración de firma cuando el titular facilite identidad.
- Instalación limpia y actualización; video nuevo y matriz final de cumplimiento.
- CI verde del candidato final, pruebas físicas ligadas a sus hashes y revisión humana para merge/publicación.

No existen todavía un paquete final v2 certificado, hashes de entrega, video nuevo ni aprobación humana final. Los builds debug intermedios no son un release.

## 12. Evidencias y herramientas para continuar

Las carpetas `evidencias/v2/f0/`, `f1/`, `f2/`, `f3/` contienen checkpoints y salidas. F4 contiene `red-db.txt`, `db.txt`, `storage.txt` y `build-windows.txt`; falta su cierre técnico completo.

Toolchain observado:

```text
Flutter: C:\Users\eduta\Develop\flutter\bin\flutter.bat
Dart:   C:\Users\eduta\Develop\flutter\bin\dart.bat
Flutter 3.47.1 / Dart 3.13.1
Revisión Flutter: 6655482ec06e547f90abf8ae7590466f4415978d
Android compile/target 36; min 29 desde F3
NDK 28.2.13676358; AGP 9.1.0; Kotlin 2.4.0; Java target 17
Python utilizable: C:\Users\eduta\AppData\Local\Python\pythoncore-3.14-64\python.exe
```

Desde `Aplicacion/local_drop`, las comprobaciones habituales son `dart format`, `flutter analyze`, `flutter test`, `flutter build windows --debug` y `flutter build apk --debug`, usando las rutas instaladas. Flutter necesita acceso a su caché externa y Git mutante a `.git`: tramitarlo por la vía de aprobación prevista, sin eludirla.

No volver a declarar la suite completa verde basándose únicamente en las pruebas focales nuevas. El último conjunto completo observado fue F3 59/59 antes de la corrección posterior y F4 parcial.

## 13. Bloqueo al interrumpirse y pasos exactos de continuación

La revisión automática de permisos **no pudo completarse por límite de uso**. Rechazó sin ejecutar el comando que iba a hacer `git add`, `commit`, actualizar por avance rápido la rama local F3 y `push` de su corrección. El mensaje indicó que no era un dictamen de acción insegura. No se eludió el control. La autorización del titular para push/PR sigue vigente; falta que la infraestructura de aprobación permita ejecutar la acción.

Orden de continuación recomendado a partir del estado real:

1. Leer este informe, `AGENTS.md`, el plan y los checkpoints. Revisar `git status` y confirmar que no haya nuevos cambios del usuario.
2. Preservar ambas versiones de historial. Aislar la corrección F3 actualmente activa de los cambios F4. Registrar y subir solo esa corrección y su evidencia al PR #14 cuando vuelva a funcionar la vía normal de aprobación; no mezclar la migración v2 en ese commit. No usar force push remoto.
3. Consultar CI de ese commit y corregir cualquier fallo real antes de darlo por cerrado.
4. Recuperar la implementación F4 de `history_store.dart.f4` al archivo activo una vez salvada la corrección F3. Incorporar al worker el reintento asíncrono acotado de transacciones BUSY/LOCKED, conservando serialización. Repetir migración/historial y regresión.
5. Integrar OperationStore/ManagedStorage/StorageBudget/SecureRecoveryStore en AppRuntime, flujo de transferencia y UI; reemplazar la limpieza general y completar ciclo de vida de credenciales. Ejecutar prueba nativa DPAPI, build Android y verificaciones disponibles. Documentar lo que requiera teléfono.
6. Cerrar F4 con análisis, pruebas, builds, revisión, evidencia/commit/PR/checkpoint. Continuar F5 → F6 → F7 respetando dependencias.
7. Mantener abiertas las pruebas físicas no disponibles y las aprobaciones humanas de merge/publicación; continuar trabajo independiente autorizado.

La solicitud actual fue dejar este archivo: no se ejecutaron nuevas instalaciones, pruebas físicas, commits, pushes ni merges para prepararlo. Las casillas que siguen pendientes en el plan no deben marcarse solo por existir código local.
