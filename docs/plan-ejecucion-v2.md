# LocalDrop — Plan integral de acción y ejecución v2

Fecha de documentación: 14 de diciembre de 2026.

**Estado al 15/12/2026: F0–F2 implementadas con los pendientes indicados; CI F2 verde en 811fb08. F3 implementada localmente, con corrección CI sin commit y pruebas físicas pendientes. F4 parcial, sin integrar ni cerrar. F5–F7 pendientes. El plan completo no está terminado.**

Informe solicitado de trabajo y continuidad: [estado-implementacion-v2.md](estado-implementacion-v2.md). Incluye el estado transitorio exacto de `history_store.dart`/`history_store.dart.f4`, los cambios locales sin commit, evidencia y siguiente paso. Este plan continúa siendo la fuente principal de seguimiento.

La petición inicial fue documental y se conserva en docs/history/mvp-2026-12-14/plan-ejecucion-v2-propuesto.md. Una petición posterior del titular autorizó expresamente implementar F0–F7, actualizar especificaciones e instrucciones, probar y continuar autónomamente. Merge y publicación conservan aprobación humana.

El plan parte del código y la configuración revisados en `main`, junto con el análisis previo del proyecto. La validación realizada para diseñarlo es documental y de diseño. No implica que se hayan ejecutado las pruebas propuestas ni implementado las capacidades descritas.

Los límites numéricos y las decisiones nuevas son **valores propuestos para esta evolución**, no características existentes ni resultados medidos.

El orden recomendado es estabilizar la base, rediseñar la experiencia, introducir sesiones y eventos en tiempo real, añadir descubrimiento automático, construir la recuperación y finalmente integrar los sistemas operativos. Cada fase debe dejar una aplicación funcional.

## 1. Alcance y decisiones técnicas

El producto resultante permitirá encontrar anfitriones Windows en la misma red, emparejarse, recibir solicitudes automáticamente, enviar archivos grandes con recuperación y seleccionar archivos desde el Explorador de Windows o el menú Compartir de Android.

### Objetivos

1. Rediseñar completamente la interfaz.
2. Detectar automáticamente los dispositivos cercanos.
3. Recibir solicitudes de transferencia en tiempo real.
4. Permitir transferencias grandes y recuperables.
5. Integrar LocalDrop directamente con Windows y el menú Compartir de Android.

| Área | Decisión para ejecutar el plan |
|---|---|
| Plataformas | Windows 11 x64 y Android 10 o posterior. Verificar las versiones efectivas del SDK en la primera fase. |
| Roles | Windows mantiene el servidor. Android inicia las conexiones. Ambos pueden enviar y recibir archivos. |
| Red | LAN IPv4. “Cercano” significa accesible en la misma red local. |
| Interfaz | Flutter Material 3 adaptativo. |
| Estado | Mantener `ChangeNotifier`, separando controladores por responsabilidad. |
| Persistencia | Mantener SQLite y añadir migraciones transaccionales. |
| Transferencia | HTTPS con certificado fijado y streaming. |
| Eventos | WebSocket seguro sobre el mismo servidor HTTPS. |
| Descubrimiento | DNS-SD/mDNS mediante APIs nativas de Windows y Android. |
| Emparejamiento | QR y alternativa manual. El descubrimiento nunca autoriza por sí mismo. |
| Recuperación | Bloques verificados, registro persistente y credencial específica de recuperación. |
| Integración Windows | Arrastrar archivos, menú **Enviar a → LocalDrop** y mostrar el archivo recibido en el Explorador. |
| Integración Android | `ACTION_SEND`, `ACTION_SEND_MULTIPLE` y lectura de URI mediante `ContentResolver`. |
| Concurrencia inicial | Un cliente emparejado y una transferencia activa por anfitrión. Cola de hasta 100 archivos. |
| Tamaño nuevo | Hasta 10 GiB por archivo, condicionado al espacio disponible. |
| Ejecución | Aplicación abierta. Suspensión o cierre producen una operación recuperable. |

Se conservan las tecnologías actuales porque permiten implementar los cinco objetivos. Riverpod y Drift quedan como alternativas futuras. Añadir ambas migraciones ahora aumentaría el trabajo sin resolver una dependencia necesaria.

Esta evolución tampoco necesita mTLS, un servidor Android, Linux/macOS, transferencia de carpetas, ejecución permanente en segundo plano ni sincronización del portapapeles. Esas ampliaciones tendrían planes propios.

El alcance histórico de `AGENTS.md` excluía descubrimiento UDP y recuperación. F0 registró el alcance nuevo autorizado y preservó la especificación e instrucciones históricas del MVP.

## 2. Reglas comunes para todas las fases

- Cada fase debe terminar con una aplicación funcional en ambos sentidos.
- El servidor antiguo `/lite/v1` conserva su contrato y límite de 50 MiB durante la transición.
- El protocolo nuevo utiliza `/localdrop/v2`.
- Las capacidades se negocian explícitamente. Una capacidad incompleta permanece desactivada.
- La identidad TLS existente y la alternativa manual siguen disponibles.
- El receptor acepta cada archivo antes de recibir su contenido.
- Los nombres remotos nunca determinan rutas arbitrarias.
- Los archivos recibidos se publican después de verificar tamaño y SHA-256.
- Los registros excluyen tokens, credenciales de recuperación, contenido de archivos y claves privadas.
- Los cambios de base de datos son aditivos durante esta evolución.
- El progreso distingue preparación, envío, verificación y confirmación.
- Las pruebas físicas se registran sobre los artefactos concretos utilizados.
- Los cambios de red se tratan explícitamente, sin interrumpir silenciosamente transferencias activas.
- Las fases se integran mediante PR. El merge conserva el control humano existente.

Para las rutas siguientes, `APP` representa `Aplicacion/local_drop`, `LIB` representa `APP/lib` y `ANDROID` representa `APP/android/app/src/main`. Las rutas `windows/runner/` se entienden dentro de `APP`. Las rutas `docs/`, `spec/`, `tools/` y `evidencias/` parten de la raíz del repositorio.

## 3. Fases de ejecución

### Fase 0 — Fijar la base y los contratos de evolución

#### Objetivo

Convertir las decisiones del plan en una especificación ejecutable y establecer una referencia verificable del funcionamiento actual.

#### Implementación

Documentar el protocolo nuevo, las migraciones y los límites antes de cambiar comportamiento. Registrar los problemas actuales mediante pruebas reproducibles.

#### Etapa 0.1 — Referencia del proyecto

- [x] **T0.1.1** Registrar HEAD, estado de Git, herramientas instaladas y dependencias bloqueadas.
- [x] **T0.1.2** Identificar los cambios locales preexistentes y excluirlos de los commits.
- [x] **T0.1.3** Ejecutar análisis y pruebas actuales. Guardar resultados ligados al commit.
- [x] **T0.1.4** Verificar el SDK Android efectivo, porque actualmente se hereda de Flutter.
- [x] **T0.1.5** Registrar el mecanismo de firma. La configuración revisada utiliza la firma debug también para el build denominado release.

#### Etapa 0.2 — Contratos

- [x] **T0.2.1** Crear `spec/evolucion-v2.md` con alcance, límites y exclusiones.
- [x] **T0.2.2** Crear `docs/api-v2.md` con rutas, esquemas, errores y estados.
- [x] **T0.2.3** Crear `spec/evolucion-v2.feature` con escenarios e identificadores.
- [x] **T0.2.4** Mantener `docs/plan-ejecucion-v2.md` con este desglose y registrar el avance con evidencias. El documento ya está creado, pero las tareas de implementación siguen pendientes.
- [x] **T0.2.5** Registrar una decisión arquitectónica sobre sesiones, recuperación y compatibilidad.
- [x] **T0.2.6** Actualizar las instrucciones activas al comenzar la implementación autorizada.

#### Etapa 0.3 — Regresiones conocidas

- [x] **T0.3.1** Reproducir la pérdida del recibo final Windows → Android.
- [x] **T0.3.2** Probar caducidad de token durante una transferencia.
- [x] **T0.3.3** Probar cancelación, cierre de aplicación y cambio de red.
- [x] **T0.3.4** Corregir defectos reproducidos con pruebas RED → GREEN antes de ampliar el motor.

#### Dependencias

Autorización F0–F7 recibida el 14/12/2026. Esta fase no cambia bibliotecas de producción.

#### Impacto

Documentos nuevos, pruebas en `APP/test` y correcciones focalizadas en `lite_host.dart`, `lite_client.dart` y `app_controller.dart`.

#### Riesgos y prevención

La documentación histórica contiene distintos alcances. Los documentos nuevos deben identificar claramente la evolución y enlazar el MVP conservado.

#### Validación

Suite actual, escenarios negativos reproducibles y transferencia pequeña en ambos sentidos.

#### Criterios de aceptación

- [x] Referencia técnica registrada.
- [x] Contratos v2 completos.
- [x] Fallos reproducidos resueltos o identificados como bloqueantes de una fase concreta.
- [x] Funcionamiento del MVP conservado.
- [x] Ninguna capacidad futura presentada como implementada.

### Fase 1 — Separar responsabilidades y rediseñar la interfaz

#### Objetivo

Entregar una interfaz nueva y consistente sobre el motor existente, dejando puntos de integración claros para las siguientes fases.

#### Implementación

Extraer las tres vistas de `main.dart`, separar controladores y construir componentes reutilizables. Mantener el protocolo actual durante esta fase.

#### Etapa 1.1 — Organización del código

- [x] **T1.1.1** Reducir `main.dart` a inicialización y composición.
- [x] **T1.1.2** Crear controladores de conexión, transferencias e historial.
- [x] **T1.1.3** Inyectar almacenamiento, reloj y transporte desde el arranque.
- [x] **T1.1.4** Introducir errores tipados con mensaje de usuario y código diagnóstico.
- [x] **T1.1.5** Sustituir mensajes mostrados directamente desde excepciones.
- [x] **T1.1.6** Retirar el controlador monolítico cuando todos sus consumidores estén migrados.

#### Etapa 1.2 — Diseño visual

- [x] **T1.2.1** Definir colores, tipografía, espaciados, iconografía y temas claro/oscuro.
- [x] **T1.2.2** Usar navegación inferior por debajo de 840 píxeles lógicos y lateral desde ese ancho.
- [x] **T1.2.3** Crear las vistas Dispositivos, Transferencias e Historial.
- [x] **T1.2.4** Ubicar IP, puerto, certificado y diagnóstico en opciones avanzadas.
- [x] **T1.2.5** Mostrar tamaños legibles, velocidad y tiempo estimado cuando existan mediciones suficientes.
- [x] **T1.2.6** Añadir estados vacíos, carga, desconexión, error y finalización.
- [x] **T1.2.7** Incorporar navegación por teclado, foco visible y etiquetas accesibles.

#### Etapa 1.3 — Flujo de usuario

- [x] **T1.3.1** Windows inicia el anfitrión y muestra QR desde una tarjeta principal.
- [x] **T1.3.2** Android ofrece escanear QR y conexión manual.
- [x] **T1.3.3** Seleccionar archivo conduce a una vista de revisión antes de enviar.
- [x] **T1.3.4** El consentimiento muestra nombre, tamaño, dispositivo y destino.
- [x] **T1.3.5** El historial presenta estado y acciones. Los hashes quedan en detalles.

#### Dependencias

Fase 0.

#### Impacto

Crear:

- `LIB/app.dart`
- `LIB/presentation/theme/`
- `LIB/presentation/pages/`
- `LIB/presentation/widgets/`
- `LIB/presentation/controllers/`
- `LIB/domain/app_failure.dart`

Modificar `main.dart` y retirar gradualmente `presentation/app_controller.dart`. Eliminar únicamente código reemplazado y sin referencias.

#### Riesgos y prevención

Una reorganización amplia puede cambiar comportamiento accidentalmente. Migrar una vista por PR y conservar pruebas de los flujos existentes.

#### Validación

Pruebas de widgets, imágenes de referencia, escalado de texto al 200 %, teclado, ventanas pequeñas y grandes, y transferencia completa con la interfaz nueva.

#### Criterios de aceptación

- [x] Todas las operaciones actuales siguen accesibles.
- [x] No aparecen desbordamientos en los tamaños probados.
- [x] No se muestran excepciones crudas ni etiquetas internas como `P1`.
- [x] Los estados visuales corresponden a estados reales.
- [x] No aparecen botones de funciones todavía inexistentes.

### Fase 2 — Sesiones v2 y solicitudes en tiempo real

#### Objetivo

Eliminar la consulta manual de ofertas y separar el emparejamiento temporal de la duración de una transferencia.

#### Implementación

Añadir sesiones v2 y WebSocket seguro. Reutilizar inicialmente el almacenamiento y streaming actual con límite de 50 MiB.

Dart permite crear WebSockets con cabeceras y un `HttpClient` personalizado. Se empleará el mismo cliente con verificación del certificado para HTTP y WSS. Debe verificarse la firma disponible en el SDK fijado antes de implementarlo. [API oficial de Dart](https://api.dart.dev/dart-io/WebSocket/connect.html)

#### Etapa 2.1 — Sesión y compatibilidad

- [x] **T2.1.1** Añadir QR v2, manteniendo el lector v1.
- [x] **T2.1.2** Canjear el token del QR por una sesión y consumirlo atómicamente.
- [x] **T2.1.3** Generar tokens de sesión aleatorios de 256 bits, solo en memoria.
- [x] **T2.1.4** Expirar la sesión tras 30 minutos de inactividad o 8 horas absolutas.
- [x] **T2.1.5** La actividad de transferencia renueva la inactividad. El ping no lo hace.
- [x] **T2.1.6** Ante caducidad absoluta, conservar el progreso recuperable cuando esté disponible.
- [x] **T2.1.7** Ofrecer un modo explícito de compatibilidad v1. Evitar retroceder de protocolo después de un error de certificado.

#### Etapa 2.2 — Canal de eventos

- [x] **T2.2.1** Añadir `GET /localdrop/v2/events`.
- [x] **T2.2.2** Autorizar antes de aceptar el cambio a WebSocket.
- [x] **T2.2.3** Publicar ofertas, decisiones, cambios de estado y finalización.
- [x] **T2.2.4** Asignar una secuencia creciente por sesión y una revisión por transferencia.
- [x] **T2.2.5** Al reconectar, obtener una instantánea del estado vigente.
- [x] **T2.2.6** Reconectar con esperas de 1, 2, 4, 8 y hasta 30 segundos, con variación aleatoria.
- [x] **T2.2.7** Usar latidos cada 20 segundos y declarar pérdida tras 60 segundos sin respuesta.
- [x] **T2.2.8** Limitar mensajes a 64 KiB, cola a 100 eventos y progreso a cuatro actualizaciones por segundo.
- [x] **T2.2.9** Desactivar compresión del canal de eventos.

#### Etapa 2.3 — Confirmación fiable

- [x] **T2.3.1** Hacer idempotentes aceptación, cancelación y recibo.
- [x] **T2.3.2** Permitir consultar el resultado terminal.
- [x] **T2.3.3** Tras 60 segundos sin recibo, pasar a “confirmación pendiente” y liberar la transferencia activa.
- [x] **T2.3.4** Incorporar un recibo tardío sin duplicar historial.

#### Dependencias

Fase 1.

#### Impacto

Crear `session_service.dart`, `event_hub.dart`, `event_client.dart` y `protocol/v2/`. Modificar anfitrión, cliente, QR y controladores. Mantener adaptadores v1.

#### Riesgos y prevención

Eventos duplicados o perdidos no deben ejecutar acciones dos veces. El estado consultable por HTTPS es la referencia. Los eventos notifican cambios.

#### Validación

Reconexión, caída de WSS con HTTPS disponible, duplicados, sesiones caducadas, certificado incorrecto, cola saturada y pérdida del recibo.

#### Criterios de aceptación

- [x] Las ofertas aparecen automáticamente con la aplicación abierta.
- [ ] Latencia objetivo p95 inferior a un segundo en la LAN de referencia.
- [x] Ningún estado queda esperando indefinidamente.
- [x] Reiniciar el anfitrión invalida sesiones anteriores.
- [x] El MVP v1 sigue funcionando.

### Fase 3 — Descubrimiento automático en la red local

#### Objetivo

Mostrar anfitriones disponibles sin introducir IP y puerto.

#### Implementación

Windows anuncia el servicio `_localdrop._tcp`. Android lo descubre mediante `NsdManager`. Windows muestra Android después del emparejamiento, cuando existe una conexión autenticada.

Las APIs oficiales permiten registrar servicios en Windows y descubrir servicios DNS-SD en Android. [Windows DNS-SD](https://learn.microsoft.com/en-us/windows/win32/api/windns/nf-windns-dnsserviceregister) · [Android NSD](https://developer.android.com/develop/connectivity/wifi/use-nsd)

#### Etapa 3.1 — Publicación y descubrimiento

- [x] **T3.1.1** Publicar únicamente cuando HTTPS esté escuchando.
- [x] **T3.1.2** Anunciar versión, identificador efímero de anuncio y capacidades.
- [x] **T3.1.3** Excluir tokens, certificados privados y credenciales de recuperación.
- [x] **T3.1.4** Resolver IPv4 y puerto.
- [x] **T3.1.5** Gestionar aparición, desaparición, cambios y nombres duplicados.
- [x] **T3.1.6** Limitar la lista a 100 servicios y cuatro resoluciones simultáneas.
- [x] **T3.1.7** Retirar anuncios al detener el anfitrión.

#### Etapa 3.2 — Confianza y redes cambiantes

- [x] **T3.2.1** Identificar los resultados como dispositivos encontrados.
- [x] **T3.2.2** Al seleccionar uno, solicitar QR o procedimiento manual.
- [x] **T3.2.3** Usar los datos verificados del QR para establecer confianza.
- [x] **T3.2.4** Ante cambio de red, invalidar anuncios y QR antiguos.
- [x] **T3.2.5** Conservar la regla de reinicio del anfitrión y el tratamiento explícito de transferencias activas.

#### Etapa 3.3 — Permisos y degradación

- [x] **T3.3.1** Implementar un adaptador de permisos condicionado por sistema y SDK objetivo.
- [ ] **T3.3.2** Para SDK objetivo 37 o superior, aplicar las reglas documentadas de acceso a LAN.
- [ ] **T3.3.3** Probar denegación, revocación y retorno desde ajustes.
- [x] **T3.3.4** Cuando multicast esté bloqueado, mantener QR/manual y explicar la situación.
- [x] **T3.3.5** Documentar reglas mínimas de firewall sin desactivar protecciones globales.

Android documenta restricciones específicas desde Android 17 para aplicaciones que apuntan a API 37 o superior. Un QR no elimina los permisos necesarios para abrir una conexión local. [Permisos de red local](https://developer.android.com/privacy-and-security/local-network-permission)

#### Dependencias

Fases 1 y 2.

#### Impacto

Crear:

- `LIB/infrastructure/discovery_service.dart`
- `APP/windows/runner/windows_discovery.cpp` y `.h`
- `ANDROID/kotlin/com/example/local_drop/NsdBridge.kt`

Modificar canales nativos, CMake, manifiesto Android y vista Dispositivos.

#### Riesgos y prevención

Routers con aislamiento, VPN, interfaces múltiples y anuncios falsos. El descubrimiento se considera información no confiable y siempre mantiene la alternativa QR/manual.

#### Validación

Dos anfitriones, nombres iguales, redes distintas, hotspot, multicast bloqueado, interfaz desconectada y permisos denegados.

#### Criterios de aceptación

- [ ] Descubrimiento en diez segundos o menos en 19 de 20 intentos sobre la red de referencia.
- [ ] Ninguna conexión transmite credenciales antes de verificar el servidor.
- [ ] Los anuncios desaparecen o se marcan inaccesibles al perderse.
- [ ] La ausencia de descubrimiento no bloquea el flujo manual cuando existe conectividad autorizada.

### Fase 4 — Persistencia de operaciones y preparación para recuperación

#### Objetivo

Conservar el estado necesario para recuperarse después de cerrar la aplicación o perder la conexión.

#### Implementación

Introducir un repositorio persistente de operaciones y almacenamiento temporal administrado, antes de habilitar archivos grandes.

#### Etapa 4.1 — Base de datos

- [x] **T4.1.1** Añadir tablas de operaciones activas, bloques y cola.
- [x] **T4.1.2** Mantener intactos los registros históricos existentes.
- [x] **T4.1.3** Añadir identificadores únicos para evitar recibos e historiales duplicados.
- [x] **T4.1.4** Serializar escrituras mediante un propietario de SQLite en un isolate.
- [x] **T4.1.5** Ejecutar migraciones en transacciones.
- [x] **T4.1.6** Convertir estados activos en “interrumpido” al recuperar un proceso terminado.

#### Etapa 4.2 — Archivos temporales

- [x] **T4.2.1** Separar instantáneas de origen, recepción parcial y archivos publicados.
- [x] **T4.2.2** Sustituir la limpieza general al inicio por una limpieza basada en registros.
- [x] **T4.2.3** Conservar operaciones recuperables durante siete días.
- [x] **T4.2.4** Mostrar espacio ocupado y permitir descartar operaciones.
- [x] **T4.2.5** Reservar espacio lógico antes de aceptar una operación.
- [x] **T4.2.6** Mantener un margen mínimo de 512 MiB, sin asumir que la comprobación evita un fallo posterior de disco lleno.

#### Etapa 4.3 — Credenciales de recuperación

- [x] **T4.3.1** Emitir una credencial aleatoria de 256 bits por transferencia aceptada.
- [x] **T4.3.2** Guardar su hash en el anfitrión.
- [x] **T4.3.3** Proteger la copia Android con una clave AES-GCM de Android Keystore.
- [x] **T4.3.4** Usar DPAPI cuando Windows deba almacenar secretos recuperables.
- [x] **T4.3.5** Invalidar la credencial al cancelar, finalizar o expirar la operación.
- [x] **T4.3.6** Tras perder la sesión, exigir nuevo emparejamiento y confirmación de reanudación.

Android Keystore almacena las claves criptográficas. La credencial se guarda cifrada en almacenamiento privado. [Documentación de Keystore](https://developer.android.com/privacy-and-security/keystore)

#### Dependencias

Fase 2. Puede desarrollarse después de la fase 3 en la secuencia recomendada.

#### Impacto

Crear `operation_store.dart`, `database_worker.dart`, `storage_budget.dart`, `secure_recovery_store.dart` y el adaptador nativo Android correspondiente. Modificar `history_store.dart`, `file_store.dart` y la inicialización.

#### Riesgos y prevención

Desacuerdo entre disco y base de datos. Al iniciar, reconciliar registros y archivos, verificando el contenido antes de considerarlo recuperable.

#### Validación

Migración desde la base actual, cierre durante una transacción, archivos huérfanos, registros sin archivo, credencial ilegible y espacio insuficiente.

#### Criterios de aceptación

- [x] Historial y ajustes anteriores conservados.
- [x] Reiniciar no elimina parciales válidos.
- [x] Las credenciales no aparecen en texto claro.
- [x] Una operación ajena no puede recuperarse con su identificador solamente.
- [x] La falta de espacio produce un estado controlado.

### Fase 5 — Archivos grandes, bloques y recuperación

#### Objetivo

Transferir archivos de hasta 10 GiB y continuar una operación interrumpida sin reenviar los bloques confirmados que sigan siendo válidos.

#### Implementación

Añadir un motor secuencial de bloques de 2 MiB. Ese tamaño es una decisión inicial que deberá medirse.

#### Etapa 5.1 — Preparación

- [x] **T5.1.1** Crear una instantánea privada del origen mediante streaming.
- [x] **T5.1.2** Calcular tamaño, SHA-256 global y hashes por bloque mientras se copia.
- [x] **T5.1.3** Rechazar el exceso de tamaño por bytes reales, aunque el proveedor informe otro valor.
- [x] **T5.1.4** Persistir un manifiesto inmutable.
- [x] **T5.1.5** Mostrar progreso de preparación.
- [x] **T5.1.6** Preparar como máximo el siguiente archivo de la cola.

#### Etapa 5.2 — Transferencia de bloques

- [x] **T5.2.1** Solicitar un bloque cada vez.
- [x] **T5.2.2** Validar índice, longitud esperada y hash.
- [x] **T5.2.3** Escribir cada bloque en un archivo temporal propio.
- [x] **T5.2.4** Confirmarlo únicamente después de cerrar la escritura y registrar el resultado.
- [x] **T5.2.5** Tratar un reenvío idéntico como éxito idempotente.
- [x] **T5.2.6** Rechazar un bloque repetido con contenido diferente.
- [x] **T5.2.7** Aplicar 30 segundos de inactividad por bloque y tres reintentos por fallo transitorio.
- [x] **T5.2.8** Después del límite, pausar y permitir reanudación explícita.

#### Etapa 5.3 — Recuperación

- [x] **T5.3.1** Revalidar los bloques presentes tras reiniciar.
- [x] **T5.3.2** Comparar el manifiesto y su digest con la operación autorizada.
- [x] **T5.3.3** Recuperar el mapa de bloques confirmados.
- [x] **T5.3.4** Reenviar solo los ausentes o dañados.
- [x] **T5.3.5** Rechazar reanudación con credencial, manifiesto o consentimiento incorrectos.
- [x] **T5.3.6** Si cambia el certificado del anfitrión, exigir nuevo QR antes de transmitir credenciales.

#### Etapa 5.4 — Finalización

- [x] **T5.4.1** Ensamblar los bloques mediante streaming.
- [x] **T5.4.2** Verificar tamaño y SHA-256 del archivo completo.
- [x] **T5.4.3** Publicar en un directorio único, en el mismo volumen.
- [x] **T5.4.4** Persistir el resultado antes de enviar el recibo.
- [x] **T5.4.5** Liberar bloques, instantánea y credenciales cuando corresponda.
- [x] **T5.4.6** Reconciliar una caída ocurrida entre publicación y actualización de base de datos.

Durante el ensamblado pueden coexistir bloques y archivo final. Por ello, el receptor reserva hasta dos veces el tamaño pendiente, más el margen. Esta implementación prioriza recuperación comprobable y evita introducir escritura aleatoria compleja.

#### Dependencias

Fase 4.

#### Impacto

Crear `transfer_manifest.dart`, `chunk_store.dart`, `chunk_transfer_engine.dart`, `recovery_service.dart` y rutas de bloques v2. Modificar almacenamiento, controladores y progreso.

#### Riesgos y prevención

Consumo de disco, corrupción parcial, suspensión, duplicados y coste de hashing. Buffers acotados, cola secuencial, verificación después de reiniciar y mediciones sobre Flutter real.

#### Validación

Archivos de 0 bytes, tamaños alrededor del límite de bloque, 50 MiB, 1 GiB y 10 GiB. Cortar red y proceso durante escritura, confirmación, ensamblado y publicación.

#### Criterios de aceptación

- [ ] Transferencia de 10 GiB verificada en ambos sentidos.
- [x] Recuperación tras cerrar ambos procesos.
- [x] Bloques confirmados y válidos no se reenvían.
- [x] Corrupción de un bloque provoca su recuperación específica.
- [x] Cancelar no publica un archivo parcial.
- [x] Buffer propio del motor limitado a 16 MiB.
- [x] El archivo final conserva el SHA-256 original.

### Fase 6 — Cola, integración Android y Explorador de Windows

#### Objetivo

Usar LocalDrop desde las acciones habituales del sistema operativo y procesar selecciones múltiples.

#### Implementación

Todas las entradas convergen en una bandeja de archivos pendientes. Ninguna inicia un envío automáticamente.

#### Etapa 6.1 — Entrada común y cola

- [x] **T6.1.1** Crear `IncomingSelection` con identificador de importación, origen y referencias a archivos.
- [x] **T6.1.2** Validar hasta 100 elementos por selección.
- [x] **T6.1.3** Mostrar archivos inválidos individualmente.
- [x] **T6.1.4** Permitir quitar elementos y reordenar la cola.
- [x] **T6.1.5** Ejecutar un archivo a la vez con consentimiento individual.
- [x] **T6.1.6** Al reiniciar, exigir confirmar la continuación.

#### Etapa 6.2 — Compartir en Android

- [x] **T6.2.1** Registrar `ACTION_SEND` y `ACTION_SEND_MULTIPLE`.
- [x] **T6.2.2** Gestionar arranque en frío y `onNewIntent`.
- [x] **T6.2.3** Leer `EXTRA_STREAM` y `ClipData`.
- [x] **T6.2.4** Aceptar URI `content://` y utilizar `ContentResolver`.
- [x] **T6.2.5** Copiar por streaming mientras el permiso temporal sea válido.
- [x] **T6.2.6** No convertir la URI en una supuesta ruta de disco.
- [x] **T6.2.7** Si el proceso muere antes de terminar la copia y se pierde el acceso, pedir volver a compartir el elemento.
- [x] **T6.2.8** Distinguir cancelación, proveedor inaccesible y almacenamiento insuficiente.

Android documenta la recepción mediante filtros de intent y extras. La implementación se realizará en la actividad Flutter mediante Kotlin. [Recepción de contenido compartido](https://developer.android.com/develop/ui/compose/sharing/receive)

#### Etapa 6.3 — Integración Windows

- [x] **T6.3.1** Admitir archivos locales arrastrados a la ventana.
- [x] **T6.3.2** Registrar un acceso directo por usuario en **Enviar a**.
- [x] **T6.3.3** Recibir argumentos como rutas, sin ejecutar comandos.
- [x] **T6.3.4** Coordinar una única instancia mediante mutex y canal local.
- [x] **T6.3.5** Restringir el canal al usuario actual y rechazar clientes remotos.
- [x] **T6.3.6** Validar tamaño del mensaje, rutas y tipos de archivo.
- [x] **T6.3.7** Rechazar directorios, enlaces y archivos virtuales no compatibles con explicación.
- [x] **T6.3.8** Añadir “Mostrar en el Explorador”.
- [x] **T6.3.9** Desregistrar el acceso directo sin borrar archivos recibidos.

Windows ofrece recepción de archivos arrastrados mediante `WM_DROPFILES`. Para el canal entre instancias debe establecerse una ACL explícita. [Arrastrar archivos](https://learn.microsoft.com/en-us/windows/win32/shell/wm-dropfiles) · [Seguridad de named pipes](https://learn.microsoft.com/en-us/windows/win32/ipc/named-pipe-security-and-access-rights)

#### Dependencias

Fases 1, 4 y 5.

#### Impacto

Crear `incoming_selection.dart`, `selection_inbox.dart`, `transfer_queue.dart`, `ShareIntentBridge.kt`, `windows_shell_integration.cpp/.h` y scripts de registro/desregistro por usuario. Modificar manifiesto, actividad, runner y vistas.

#### Riesgos y prevención

Doble importación, permisos temporales, rutas especiales y activaciones concurrentes. Identificadores de importación, confirmación visible y un único escritor de la cola.

#### Validación

Galería y gestor de archivos, URI de tamaño desconocido, app cerrada/abierta, cien archivos, nombres Unicode, espacios, segunda instancia y proceso interrumpido durante importación.

#### Criterios de aceptación

- [x] Compartir desde Android abre la revisión de archivos.
- [x] Arrastrar y usar Enviar a producen el mismo flujo.
- [x] No se inicia una segunda instancia operativa.
- [x] No se envían archivos sin acción del usuario.
- [x] La integración se instala y retira por usuario.
- [x] Las entradas inválidas no bloquean las válidas.

### Fase 7 — Validación integral, rendimiento y preparación de entrega

#### Objetivo

Demostrar que las cinco capacidades funcionan juntas y cerrar documentación, distribución y evidencias.

#### Implementación

Ejecutar recorridos completos sobre los artefactos candidatos, medir rendimiento en dispositivos físicos y preparar una entrega reproducible con documentación actualizada.

#### Etapa 7.1 — Pruebas completas

- [x] **T7.1.1** Ejecutar descubrimiento → QR → oferta → aceptación → transferencia → historial.
- [x] **T7.1.2** Repetir en ambas direcciones.
- [x] **T7.1.3** Interrumpir y recuperar una transferencia iniciada desde Compartir/Enviar a.
- [ ] **T7.1.4** Probar suspensión, pantalla bloqueada, cambio de red y disco lleno.
- [x] **T7.1.5** Verificar compatibilidad v1 y comportamiento explícito ante versiones incompatibles.

#### Etapa 7.2 — Rendimiento

- [x] **T7.2.1** Medir preparación, red, verificación y confirmación por separado.
- [x] **T7.2.2** Comparar bloques de 256 KiB, 1 MiB y 2 MiB en cinco repeticiones.
- [x] **T7.2.3** Medir memoria del proceso, CPU, fluidez y bytes retransmitidos.
- [x] **T7.2.4** Mantener 2 MiB salvo que otra opción mejore al menos 10 % la mediana sin empeorar límites de memoria o recuperación.
- [x] **T7.2.5** Registrar dispositivos, versiones, red y dispersión de resultados.

#### Etapa 7.3 — Entrega

- [x] **T7.3.1** Actualizar README, arquitectura, API, seguridad y guía de uso.
- [x] **T7.3.2** Conservar separados los experimentos históricos y los nuevos.
- [x] **T7.3.3** Añadir fixtures sintéticos v2 al MCP y actualizar el Skill.
- [x] **T7.3.4** Verificar las herramientas MCP antes de afirmar cobertura nueva.
- [x] **T7.3.5** Preparar APK y paquete Windows con hashes y procedencia.
- [ ] **T7.3.6** Configurar firma de distribución cuando el titular facilite la identidad correspondiente.
- [ ] **T7.3.7** Realizar una prueba de actualización y de instalación limpia.
- [ ] **T7.3.8** Preparar un video nuevo y una matriz final de cumplimiento.

#### Dependencias

Todas las fases anteriores.

#### Impacto

Pruebas de integración, CI, documentación, evidencias, fixtures MCP y empaquetado.

#### Riesgos y prevención

Diferencias entre emuladores y hardware, builds debug y distribución, o proveedores Android. Registrar qué combinación se probó y conservar los artefactos exactos.

#### Validación

CI del último commit y pruebas físicas del candidato final. `integration_test` permite automatizar recorridos Flutter, pero los diálogos e interacciones nativas requieren pruebas adicionales. [Pruebas de integración Flutter](https://docs.flutter.dev/testing/integration-tests)

#### Criterios de aceptación

Todos los criterios de finalización indicados en la sección 8 de este plan.

## 4. Contratos transversales para el agente ejecutor

### API v2

| Ruta | Contrato |
|---|---|
| `POST /sessions` | Canje del token QR. Devuelve sesión y capacidades. |
| `GET /state` | Instantánea autorizada de sesión y transferencias. |
| `GET /events` | WebSocket autenticado. |
| `POST /transfers` | Oferta con manifiesto e identificador idempotente. |
| `POST /transfers/{id}/decision` | Aceptar o rechazar. |
| `GET /transfers/{id}` | Estado, revisión y progreso autorizado. |
| `GET /transfers/{id}/manifest` | Manifiesto inmutable paginado. |
| `PUT /transfers/{id}/chunks/{index}` | Carga Android → Windows. |
| `GET /transfers/{id}/chunks/{index}` | Descarga Windows → Android. |
| `GET /transfers/{id}/chunks` | Estado paginado de bloques. |
| `POST /transfers/{id}/pause` | Pausa idempotente. |
| `POST /transfers/{id}/resume` | Credencial, manifiesto y nueva autorización. |
| `POST /transfers/{id}/finalize` | Iniciar o consultar finalización. |
| `POST /transfers/{id}/receipt` | Confirmación idempotente de guardado. |
| `POST /transfers/{id}/cancel` | Cancelación terminal. |

Todas las rutas tienen el prefijo `/localdrop/v2`. Las respuestas JSON se limitan a 64 KiB y los manifiestos se paginan en grupos de hasta 256 hashes.

Durante la fase 2 se puede utilizar una ruta temporal `content` para el transporte completo de hasta 50 MiB. Se anuncia mediante capacidades y deja de ser necesaria para clientes v2 cuando se activa el transporte por bloques.

### Reglas de protocolo

- Autenticación en cabeceras. Nunca en URL.
- Identificador aleatorio de transferencia asignado por Windows.
- Clave idempotente asociada a operación y digest de petición.
- Repetir la misma petición devuelve el mismo resultado.
- Reutilizar una clave con otro contenido produce conflicto.
- Los bloques llevan longitud y hash esperados.
- El servidor limita tamaños antes y durante la lectura.
- El cliente no sigue redirecciones para peticiones autenticadas.
- Una sesión solo accede a sus operaciones autorizadas.
- Las respuestas de error incluyen código estable y mensaje, sin rutas privadas.
- El manifiesto contiene versión, nombre, tamaño, tamaño de bloque, SHA-256 global y hashes por bloque.
- El digest del manifiesto se calcula sobre una codificación JSON canónica definida con vectores de prueba.

### Estados

```mermaid
stateDiagram-v2
    [*] --> Preparando
    Preparando --> EnCola
    EnCola --> EsperandoAceptacion
    EsperandoAceptacion --> Transferencia: aceptar
    EsperandoAceptacion --> Rechazada: rechazar
    Transferencia --> Pausada
    Transferencia --> Interrumpida
    Pausada --> Transferencia: reanudar autorizado
    Interrumpida --> Transferencia: recuperar autorizado
    Transferencia --> Verificando
    Verificando --> ConfirmacionPendiente: publicado localmente
    ConfirmacionPendiente --> Completada: recibo confirmado
    ConfirmacionPendiente --> ConfirmacionPendiente: consultar o reintentar recibo
    Transferencia --> Cancelada
    Pausada --> Cancelada
    Interrumpida --> Cancelada
    Verificando --> Fallida: integridad incorrecta
```

La implementación conservará por separado el estado local y el resultado conocido del otro equipo. Un archivo guardado con recibo perdido permanece localmente disponible.

## 5. Hoja de ruta y dependencias

| Hito | Fases | Resultado utilizable |
|---|---|---|
| H0 | 0 | Base reproducible y contratos cerrados. |
| H1 | 1 | Interfaz nueva con funciones actuales. |
| H2 | 2 | Ofertas automáticas y confirmación fiable. |
| H3 | 3 | Anfitriones visibles en la LAN. |
| H4 | 4 | Estado persistente y parciales administrados. |
| H5 | 5 | Archivos grandes y recuperación. |
| H6 | 6 | Compartir Android, arrastrar y Enviar a Windows. |
| H7 | 7 | Candidato final probado y documentado. |

```mermaid
flowchart TD
    F0["F0 · Base y contratos"] --> F1["F1 · Arquitectura e interfaz"]
    F1 --> F2["F2 · Sesiones y eventos"]
    F2 --> F3["F3 · Descubrimiento"]
    F2 --> F4["F4 · Persistencia y recuperación"]
    F4 --> F5["F5 · Archivos grandes"]
    F1 --> F6["F6 · Integración con sistemas"]
    F5 --> F6
    F3 --> F7["F7 · Validación integral"]
    F6 --> F7
```

La secuencia recomendada es **F0 → F1 → F2 → F3 → F4 → F5 → F6 → F7**. El diagrama muestra que F4 no depende técnicamente del descubrimiento.

### Prioridades y complejidad

| Fase | Prioridad | Complejidad | Principal dificultad |
|---|---|---|---|
| F0 | P0 | Media | Coherencia contractual y referencia verificable. |
| F1 | P0 | Media | Reorganizar sin cambiar comportamiento. |
| F2 | P0 | Alta | Sesiones, reconexión e idempotencia. |
| F3 | P1 | Alta | APIs nativas, permisos y redes. |
| F4 | P0 | Alta | Consistencia entre disco y SQLite. |
| F5 | P0 | Muy alta | Recuperación correcta después de fallos. |
| F6 | P1 | Alta | URI, permisos temporales y activación nativa. |
| F7 | P0 | Alta | Evidencia física y distribución. |

P0 identifica dependencias y condiciones de cierre. P1 sigue siendo obligatorio para los cinco objetivos.

## 6. Estrategia de pruebas e integración

Cada tarea conductual comienza con una prueba que reproduce el comportamiento esperado o el fallo. Las pruebas existentes se conservan.

| Nivel | Cobertura |
|---|---|
| Unitarias | Estados, límites, manifiestos, hashes, caducidad, idempotencia. |
| Persistencia | Migraciones, unicidad, reconciliación y limpieza. |
| Contrato | v1/v2, JSON inválido, capacidades y permisos por operación. |
| Transporte real | HTTPS/WSS, pinning, reconexión y recibos perdidos. |
| Widgets | Navegación, accesibilidad, progreso y errores. |
| Nativas | NSD, URI compartidas, arrastrar archivos y segunda instancia. |
| Integración | Recorrido completo entre dos procesos. |
| Físicas | Android ↔ Windows, distintas redes, suspensión y recuperación. |
| Rendimiento | Memoria, tiempos, CPU y retransmisión. |

### Matriz mínima de fallos

- Red perdida antes y después de aceptar.
- Corte a mitad de un bloque.
- Corte después de confirmar un bloque.
- Cierre durante el ensamblado.
- Cierre después de publicar y antes de registrar el resultado.
- Recibo perdido o duplicado.
- Certificado cambiado.
- Sesión caducada.
- Credencial de recuperación incorrecta.
- Bloque o manifiesto alterado.
- Espacio agotado durante escritura.
- URI revocada.
- Permiso de red o cámara denegado.
- Anuncio falso o servicio desaparecido.
- Cancelación repetida y reanudación de una operación cancelada.

### Integración Git

1. Crear una rama `codex/localdrop-v2-f<numero>-<tema>` desde el `main` verificado.
2. Mantener PR pequeños por etapa funcional.
3. Ejecutar pruebas focales durante el trabajo y regresión al cerrar.
4. Incluir análisis, formato, pruebas, migraciones y builds pertinentes en CI.
5. Revisar diff completo, secretos, dependencias y `git diff --check`.
6. Registrar evidencia con commit, comando, entorno y resultado.
7. Verificar checks correspondientes al último commit antes del merge.
8. Conservar aprobación humana para merge y publicación.

La reversión de una fase debe poder desactivar sus capacidades nuevas. **No se ejecutarán binarios antiguos sobre una base migrada sin verificar su compatibilidad**, porque el almacenamiento actual rechaza versiones superiores.

## 7. Checklist general de ejecución

- [x] Alcance nuevo registrado y MVP histórico preservado.
- [x] Herramientas y SDK efectivos identificados.
- [x] Contratos API, QR, estados y migraciones documentados.
- [x] Pruebas actuales reproducidas.
- [x] Problemas de confirmación y caducidad cubiertos.
- [x] Interfaz nueva accesible y adaptable.
- [x] Sesiones y eventos seguros operativos.
- [ ] Descubrimiento y permisos validados.
- [x] Migración sin pérdida de historial.
- [x] Credenciales de recuperación protegidas.
- [x] Gestión de espacio y limpieza verificadas.
- [ ] Transferencias grandes verificadas en ambos sentidos.
- [ ] Recuperación después de reiniciar ambos equipos.
- [x] Cola y consentimiento por archivo.
- [ ] Compartir Android en arranque frío y caliente.
- [ ] Arrastrar y Enviar a Windows.
- [x] Instalación y desregistro por usuario.
- [ ] CI verde sobre el commit candidato.
- [ ] Pruebas físicas ligadas a los artefactos finales.
- [x] Investigación, MCP y Skill actualizados con evidencia auténtica.
- [ ] Firma y empaquetado de distribución resueltos.
- [ ] Revisión humana final realizada.

## 8. Criterios de finalización del proyecto

La evolución estará terminada cuando se cumplan conjuntamente estas condiciones.

1. **Interfaz completa.** Los cinco flujos principales tienen estados de carga, error, cancelación y éxito, con navegación accesible.
2. **Descubrimiento comprobado.** Android encuentra anfitriones en la red de referencia y el sistema conserva una alternativa cuando multicast falla.
3. **Solicitudes automáticas.** Las ofertas aparecen sin consulta manual y sobreviven a la reconexión del canal de eventos.
4. **Transferencias grandes verificadas.** Un archivo de 10 GiB se transmite en cada dirección con tamaño y SHA-256 coincidentes.
5. **Recuperación demostrada.** Se recuperan cortes de red y proceso, incluyendo reinicio de ambos equipos.
6. **Integración nativa comprobada.** Funcionan Compartir Android, arrastrar archivos y Enviar a Windows con la aplicación abierta y cerrada.
7. **Datos conservados.** La actualización mantiene historial y ajustes. Cancelar y limpiar respetan archivos publicados.
8. **Seguridad comprobada.** Certificados incorrectos, credenciales inválidas, traversal y contenido alterado se rechazan en pruebas.
9. **Recursos acotados.** El motor respeta sus límites de buffers, cola y almacenamiento. Las mediciones reales quedan documentadas.
10. **Entrega reproducible.** Código, CI, artefactos, hashes y evidencias corresponden al mismo candidato.
11. **Limitaciones explícitas.** La documentación explica roles, plataformas, red local y comportamiento ante suspensión.
12. **Cierre humano.** El titular revisa el candidato y decide su publicación. La autorización previa del MVP no se extiende automáticamente a un release de esta evolución.

Este plan deja definidos los mecanismos y valores iniciales. Las decisiones condicionadas a mediciones —como el tamaño de bloque— incluyen una regla de selección. Las capacidades condicionadas a hardware o permisos deberán quedar marcadas como pendientes hasta comprobarlas, sin sustituirlas por resultados simulados.

## 9. Instrucciones de uso y registro para el siguiente agente

1. Leer este documento y las instrucciones vigentes del repositorio.
2. Verificar que exista una autorización posterior para comenzar la implementación. La petición que creó este archivo fue exclusivamente documental.
3. Cuando exista esa autorización, comenzar por F0 y verificar el estado real del checkout. Los datos de versiones, configuración y resultados anteriores pueden haber cambiado.
4. Respetar dependencias, alcance y criterios de aceptación. No marcar tareas por la mera existencia de código.
5. Registrar junto a cada tarea completada el commit y la evidencia pertinente. Distinguir pruebas automatizadas, observación física y resultados reportados por terceros.
6. Mantener pendientes las tareas que requieran hardware o autorizaciones todavía no disponibles y continuar únicamente con trabajo independiente autorizado.
7. Si una comprobación invalida una decisión del plan, documentar el hallazgo y la modificación técnica antes de ejecutar tareas dependientes. No presentar una alternativa sin validar como si fuera el diseño original.
8. Al cerrar cada fase, informar archivos, pruebas observadas, errores corregidos, limitaciones, Git y acciones humanas pendientes.

La creación de este archivo no cambia `AGENTS.md`, la especificación activa ni las autorizaciones anteriores.

## 10. Registro de ejecución autorizado

### F0 — base y contratos (14/12/2026)

- Estado: criterios técnicos locales satisfechos. Evidencia y punto exacto de continuación: [checkpoint F0](../evidencias/v2/f0/checkpoint.md). F1 puede continuar sin esperar merge humano.
- T0.1.1–T0.1.5: HEAD, cambios locales, Flutter/Dart, SDK Android efectivo y firma debug registrados. Sin instalación ni cambio de dependencias.
- T0.2.1–T0.2.6: SDD, API, escenarios, ADR-07 e instrucciones actualizados; copias literales del alcance anterior preservadas.
- T0.3.1–T0.3.4: 4 fallos RED reproducidos; 32 pruebas GREEN y análisis sin incidencias. T0.3.3 cubre cancelación, parada lógica y cambio de red controlado; caída real de proceso/suspensión/interfaz física queda pendiente en F7. No se atribuye prueba física a loopback.
- Decisión D0-01: conservar caducidad fail-closed de v1; desacoplar QR/sesión solamente en v2. V1 corrige bloqueo por recibo perdido sin anunciar recuperación/recibos tardíos.
- Decisión D0-02: usar ramas/PR apilados para continuar fases verificadas sin eludir aprobación humana de merge.
- Decisión D0-03: oferta de manifiesto incluye carga paginada de hashes antes del consentimiento; evita contradecir JSON máximo 64 KiB con 5120 hashes de un archivo de 10 GiB. Contrato en api-v2.md.
- Pendientes globales: hardware Android↔Windows, permisos/dispositivos cuando sean necesarios, firma de distribución del titular, CI del candidato, merge/publicación humanos. Nada de ello se declara aprobado o ejecutado.
- Siguiente tarea: F1, pruebas RED de navegación adaptativa/errores y extracción de controladores/vistas. Commits: se anotan después de crearlos.
- Commit documental F0: `0e569d4`. La comprobación inicial diff --check detectó espacios finales en salidas de pruebas; se normalizan en el commit de corrección sin alterar sus resultados.


### F1 — interfaz y responsabilidades

- F0 correcciones: `f4131ad`. F1 base apilada en ese commit; pendiente revisión humana, sin merge.
- T1.1.1–T1.3.5: código separado, dependencias inyectadas, errores seguros, vistas Material 3 y flujos reales conservados. [Checkpoint y límites](../evidencias/v2/f1/checkpoint.md).
- Verificación local: 40/40 pruebas, análisis sin incidencias, builds Windows y APK debug correctos. Matriz de tamaños 360/839/840/1280, texto 200 %, teclado y referencias de renderer de pruebas. HTTPS real loopback bidireccional por los controladores nuevos.
- Validación física de cámara/picker/interfaz y candidato final sigue pendiente F7. Las casillas F1 acreditan implementación y evidencia automatizada, no observación física.
- Revisión: limpieza durante destrucción, notificaciones tardías, no exponer excepciones, recarga SQLite coordinada.
- Siguiente: F2, sesiones de un uso, WSS con cliente fijado, instantánea e idempotencia.

### Autorización remota y revisión

El 15/12/2026 el titular autorizó expresamente subir `codex/localdrop-v2-*` a `https://github.com/lushiban/Proyecto_final_PAA` y abrir PR en borrador para F0–F7. Esto resuelve el rechazo inicial de revisión automática por alcance de egress insuficiente. No autoriza merge ni publicación.

- F0: commits `0e569d4`, `f4131ad`; PR borrador https://github.com/lushiban/Proyecto_final_PAA/pull/11, base main.
- F1: commit `c49378b`; PR borrador https://github.com/lushiban/Proyecto_final_PAA/pull/12, base codex/localdrop-v2-f0-base.
- F2 en rama codex/localdrop-v2-f2-sessions, dependiente de F1. Sin merge realizado.


### F2 — sesiones y solicitudes automáticas (15/12/2026)

- T2.1.1–T2.3.4 implementadas/verificadas salvo T2.1.6, dependiente de recuperación F4/F5. [Checkpoint F2](../evidencias/v2/f2/checkpoint.md), resultados y decisiones detallados.
- 53/53 pruebas completas, análisis sin incidencias. HTTPS/WSS real bidireccional, ofertas y reconexión, saturación, recibos perdidos/tardíos/duplicados, sesión absoluta/inactiva, reinicio y flujo de consentimiento en interfaz a texto 200 %.
- Windows y APK debug compilados; no instalación ni prueba física. El tiempo Windows incluye interrupción de sesión y no es una medición de rendimiento. p95 LAN sigue pendiente F7.
- Revisión corrigió apagado ante fallo SQLite, orden persistir/confirmar, vigilancia de escritura, paginación y recargas redundantes de historial.
- Decisiones D2-01–04: upgrade WSS con pinning y redirecciones desactivadas, heartbeat de aplicación 20/60, cierre privado 4008 compatible con SDK y QR JSON v1/v2. Contrato actualizado.
- CI F0: ambos checks SUCCESS sobre f4131ad. F1 sin checks por filtro de base; F2 amplía CI para ramas apiladas. No se presume CI de F2 hasta observarlo.
- Interrupción de aprobación por límite de uso resuelta mediante reintento normal tras «sigue» del titular.
- Siguiente: F3, adaptadores nativos DNS-SD/NSD, permisos según target efectivo, anuncios no confiables y pruebas locales; validación de red física seguirá pendiente si no hay hardware disponible.

### F3 — descubrimiento y confianza (15/12/2026)

- Implementación Windows DNS-SD / Android NSD, interfaz, permisos del target efectivo y degradación disponibles; [checkpoint F3](../evidencias/v2/f3/checkpoint.md) describe evidencia, límites y continuación.
- 59/59 pruebas y análisis limpio. Builds Windows/APK debug correctos. Una regresión de contención SQLite se reprodujo RED y corrigió aplicando espera acotada a lecturas/escrituras.
- T3.1.1–7, T3.2.1–5 y T3.3.1/4/5 acreditan implementación, revisión y pruebas locales; no acreditan red física. T3.3.2 condicionado a migrar el target actual 36 a 37; T3.3.3 y los criterios de red física permanecen pendientes.
- Guía de red/firewall y decisiones D3-01–03 registradas; sin cambios de firewall ni instalaciones. Capacidades de bloques/recuperación no anunciadas todavía.
- F2: commits bf08b2f/38ae21e y corrección CI 811fb08, PR borrador #13. El run inicial falló dos goldens por renderizador; CI corregido para compararlos en Windows y mantiene pruebas funcionales en Ubuntu. Verificar run 49581472876 antes de afirmar éxito.
- Continuación autorizada: F4, persistencia. La falta de hardware de descubrimiento no impide implementar ni verificar la base persistente, independiente de multicast.

### Corte de continuidad solicitado por el titular — 15/12/2026

- Informe completo de lo realizado, lo pendiente por tarea/fase y cómo retomar: [estado-implementacion-v2.md](estado-implementacion-v2.md).
- F2: ambos checks PASS observados en `811fb08`, run 49581472876. F3: commit `7a12b11`, PR borrador #14; Ubuntu falló una prueba de contención SQLite (58/59) en run 49582357529. Corrección local posterior: 12/12 pruebas focales; todavía sin commit/push ni CI propio.
- F4: rama local `codex/localdrop-v2-f4-persistence`, HEAD `7a12b11`. Código parcial de migración/propietario SQLite, operaciones, almacenamiento administrado, presupuesto y adaptadores Keystore/DPAPI. Pruebas parciales 6/6 y 7/7, build Windows correcto; falta integración, prueba nativa DPAPI, build/prueba Android, regresión y cierre. Las casillas F4 permanecen pendientes.
- Estado transitorio que debe preservarse: `history_store.dart` contiene corrección F3; `history_store.dart.f4` conserva la implementación F4 usada en las pruebas de migración. El worker aún no incorpora reintento asíncrono. Consultar el informe antes de continuar.
- F5–F7 no implementadas/ejecutadas como fases. No hay transferencia 10 GiB, recuperación por bloques, cola/integración del SO ni entrega final v2 demostradas.
- Bloqueo de infraestructura: el último comando de commit/push no se ejecutó porque la revisión automática no pudo completarse por límite de uso; no fue una denegación por riesgo. La autorización remota del titular sigue vigente. No se eludió el control.
- No se ha hecho merge ni publicación. Las validaciones físicas y la aprobación humana final siguen pendientes.

### F4 — persistencia, presupuesto y credenciales (15/12/2026)

- F3 CI verde observado tras aislar y subir la corrección `d2a54bf`: ambos jobs PASS en [run 49651592627](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/49651592627).
- F4 integrada en `codex/localdrop-v2-f4-persistence` sobre `d2a54bf`: restaurada la variante v2 de `history_store.dart`, `DatabaseWorker` con cola serializada y reintento asíncrono BUSY/LOCKED acotado a 5 s, reconciliación al arranque en `AppRuntime.open` sustituyendo la limpieza general, presupuesto de espacio en `V2Host`/`V2Client` (`2×` + 512 MiB y manejo `ENOSPC`), emisión/hash/sellado/invalidación de credenciales de 256 bits (`SecureRecoveryBridge.kt` Keystore AES-256-GCM con `allowBackup=false`, `ProtectRecovery` DPAPI con binding) y vista de espacio/descarte/guarda de reanudación en `TransfersPage`.
- Verificación observada en [checkpoint F4](../evidencias/v2/f4/checkpoint.md): `flutter analyze --no-pub` sin incidencias, **71/71** pruebas completas, `storage_crypto_test.exe` PASS (DPAPI roundtrip/binding/tamper), builds Windows debug (30,8 s) y APK debug (45,1 s). La ejecución física de `SecureRecoveryBridge.kt` en teléfono Android real queda pendiente para F7. `recovery` y `chunks2` continúan sin anunciarse hasta completar F5.
- Siguiente: **F5** — preparación streaming hasta 10 GiB, manifiesto canónico paginado, motor secuencial por bloques de 2 MiB y recuperación completa.

### F5 — bloques de 2 MiB y recuperación (15/12/2026)

- Implementada en `codex/localdrop-v2-f5-chunks` (commit `0a7cf26`, PR borrador #16; CI verde [run 49657820638](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/49657820638)): `transfer_manifest.dart`, `chunk_store.dart`, `recovery_service.dart`, `chunk_transfer_engine.dart`, rutas `/manifest`, `/chunks/{i}`, `/pause`, `/resume`, `/finalize` en `V2Host`/`V2Client` y reconciliación al arranque en `AppRuntime.open`.
- Verificación local observada: **79/79** pruebas completas, `flutter analyze --no-pub` limpio, oráculo Python SHA-256 coincidente y builds Windows/Android debug correctos. La prueba física de 10 GiB y reinicio de dos equipos físicos sigue pendiente de hardware.

### F6 — cola de 100, Compartir Android e integración Windows (15/12/2026)

- Implementada en `codex/localdrop-v2-f6-os-integration` sobre `0a7cf26`: `incoming_selection.dart`, `selection_inbox.dart`, `transfer_queue.dart`, `os_integration_bridge.dart`, `ShareIntentBridge.kt`, `windows_shell_integration.cpp/.h`, `windows_shell_validation.h`, scripts `tools/windows/register_sendto.ps1` / `unregister_sendto.ps1` y capacidad `queue100` en `V2Host`. Además se corrigió `DatabaseWorker._send` (`Zone.root`) y `TransferController.close()`.
- Verificación observada en [checkpoint F6](../evidencias/v2/f6/checkpoint.md): `flutter analyze --no-pub` sin incidencias, **83/83** pruebas completas (`f6_queue_os_integration_test.dart` incluido), `windows_shell_validation_test.exe` PASS, scripts SendTo comprobados en directorio temporal aislado y builds Windows debug (14,1 s) / APK debug (56,1 s) correctos. La prueba interactiva física con galería/gestor Android y segunda instancia desktop real permanece pendiente para validación física.
- Siguiente: **F7** — pruebas integrales, benchmarks loopback, actualización documental/MCP/Skill, artefactos candidatos y matriz final de cumplimiento.

### F7 — validación integral, rendimiento loopback y preparación de entrega (15/12/2026)

- F6 CI verde observado en `24c3b45` (PR borrador #17): ambos jobs PASS en [run 49660955252](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/49660955252).
- Implementada y verificada localmente en `codex/localdrop-v2-f7-validation` ([checkpoint F7](../evidencias/v2/f7/checkpoint.md)):
  - Pruebas integrales (`test/f7_integral_validation_test.dart`, 3/3): flujo completo descubrimiento (no autorizante) → QR v2 → sesión → cola → envío por bloques con pausa/recuperación → historial/Explorador en ambos sentidos, rechazo `insufficient_storage` preservando publicados, `/lite/v1` compatible, `426` ante versión incompatible y rechazo de certificado sin fallback.
  - Benchmark loopback 8 MiB × 5 repeticiones (`tool/f7_benchmark_test.dart`, [benchmark.md](../evidencias/v2/f7/benchmark.md)): medianas totales `1850.55 ms` (256 KiB), `1546.02 ms` (1 MiB) y `1417.42 ms` (2 MiB, menor IQR `132.19 ms`, 0 B retransmitidos, maxRss `260 153 344` B); se mantiene **2 MiB** por defecto (`T7.2.4`).
  - Documentación y entrega: actualizados `README.md`, `docs/arquitectura.md`, `docs/seguridad.md`, `docs/api.md`, nueva `docs/guia-uso-v2.md`, `docs/matriz_cumplimiento_v2.md` y Skill `.agents/skills/localdrop-protocol-verification/SKILL.md` (v0.3) + 3 fixtures v2 en `tools/localdrop_mcp`.
  - Verificación final sobre el candidato: MCP **20/20** unitarias + **26/26** stdio reales OK (`mcp-v2.txt`); `dart format` limpio; `flutter analyze --no-pub` 0 incidencias; **86/86** pruebas completas Flutter/Dart OK; `storage_crypto_test.exe` y `windows_shell_validation_test.exe` PASS; builds debug Windows (12,2 s, SHA-256 `3e074d72799d1774330c30684173707ab543dfe0e6dd8aa12a35f57d87380731`) y APK debug (46,6 s, SHA-256 `317b1797d0e4698e5b54188d8581bd8fd4e7f6ebc4fd61b4ece936ee76c72056`).
- Pendientes explícitos (no sustituidos por loopback/mocks): pruebas físicas Android 10+ ↔ Windows 11 x64 en Wi-Fi LAN (cámara QR real, 10 GiB físicos, suspensión/cambio de interfaz real, Compartir real, 2.ª instancia Windows live), firma de distribución (`T7.3.6`), instalación limpia/actualización (`T7.3.7`), video nuevo (`T7.3.8`), CI de F7 y aprobación humana para merge/release.

### F5 — bloques de 2 MiB, manifiesto y recuperación (15/12/2026)

- Implementado sobre F4 `6fb24aa` en `codex/localdrop-v2-f5-chunks`: `TransferManifest` canónico con hashing incremental (5120 bloques para 10 GiB), `ChunkStore` con `RandomAccessFile` (buffer acotado $\le 16$ MiB), `RecoveryService` (reconciliación rename/DB al arranque y autorización de reanudación), `ChunkTransferEngine` (bloque a bloque, 30 s inactividad, 3 reintentos y autopausa), rutas `manifest`/`chunks`/`pause`/`resume`/`finalize` en `V2Host` y `V2Client`, anuncio de `chunks2` y `recovery` e integración UI hasta 10 GiB.
- Verificación en [checkpoint F5](../evidencias/v2/f5/checkpoint.md): oráculo independiente Python SHA-256 coincidente (`manifest-oracle.txt`), `flutter analyze --no-pub` sin incidencias, **79/79** pruebas completas (`green.txt`, incluyendo 52 MiB bidireccional loopback, bordes de bloque, recuperación bidireccional tras reinicio/caducidad de 8 h `T2.1.6` y cambio de certificado), Windows debug (18,8 s) y APK debug (41,6 s). La transferencia física de 10 GiB completos en hardware real Android $\leftrightarrow$ Windows queda pendiente en F7.
- Siguiente: **F6** — bandeja `IncomingSelection`, cola de hasta 100 elementos, `ACTION_SEND`/`ACTION_SEND_MULTIPLE` Android y arrastre/`Enviar a`/instancia única Windows.
