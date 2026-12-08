> **Ratificado por el responsable el 08/12/2026 para v1.0.** Este aviso prevalece sobre las menciones a «propuesta» contenidas en el texto original. La aprobación del profesor no consta.

# LocalDrop — MVP funcional reducido y plan de ejecución

**Fecha:** 8 de diciembre de 2026 (Ecuador)
**Estado:** línea base ratificada por el responsable el 08/12/2026; no acredita aprobación del profesor.
**Destino sugerido:** `docs/mvp_entrega.md` (base para actualizar SDD, BDD, arquitectura y backlog).
**Documento complementario:** `LocalDrop_01_Alcance_retirado_y_pospuesto.md`.

## 1. Objetivo de entrega

Construir una aplicación Flutter instalable para Android y Windows que permita intercambiar archivos directamente por una LAN compatible, sin Internet, cuentas, nube ni servidor externo. Debe ser sencilla, segura dentro de su modelo de amenaza reducido, verificable, explicable en vivo y extensible.

Se propone mantener el nombre LocalDrop. «Lite» describe el alcance técnico acotado y no obliga a modificar marca, package ID o estructura del proyecto. El release académico será `v1.0`, si satisface el alcance ratificado y los requisitos de entrega. No significa que se completó el backlog histórico de 89 tareas.

**Prioridad absoluta:** demostrar Android → Windows con un archivo sintético, consentimiento explícito, HTTPS autenticado, integridad final, guardado y registro SQLite. El sentido Windows → Android se conserva como objetivo del MVP acotado mediante descarga iniciada por Android. Si la primera dirección funciona y la segunda no puede cerrarse antes de la entrega, pedir aprobación explícita para limitar la versión a una dirección y actualizar contratos, interfaz y defensa. Nunca presentar una dirección simulada como funcional.

El tiempo disponible son tres ventanas de cuota de Codex de cinco horas. No son horas garantizadas de ejecución del agente. El plan está ordenado por entregables y riesgos, no por una estimación ficticia de tiempo o tokens.

## 2. Alcance y prioridades

- **P0:** mínimo técnico y académico que no debe sacrificarse sin una nueva revisión de alcance. Incluye el flujo Android → Windows y la totalidad de requisitos académicos obligatorios.
- **P1:** completar el objetivo bidireccional ratificado de esta propuesta. Se ejecuta después de comprobar el flujo P0; no se elimina automáticamente.
- **P2:** mejoras opcionales, solo si P0/P1 (o su alcance revisado) y la entrega están garantizados. No iniciar mTLS, FFI, FIFO o recuperación durable en la última ventana.

| ID nuevo | Prioridad | Requisito verificable |
|---|---|---|
| L-RF-01 | P0 | Crear un ID local aleatorio de instalación y persistir nombre/configuración en SQLite. El ID no es una credencial. |
| L-RF-02 | P0 | Windows inicia/detiene el anfitrión HTTPS y muestra IP/puerto y estado. Android introduce IP y puerto manualmente. |
| L-RF-03 | P0 | Android verifica el certificado de Windows con confianza explícita obtenida fuera de banda antes de enviar peticiones sensibles. |
| L-RF-04 | P0 | Windows genera credencial de sesión temporal aleatoria, que Android recibe fuera de banda; autorizar solicitudes, invalidar al detener/reiniciar y al vencer. |
| L-RF-05 | P0 | Seleccionar un archivo regular mediante selector autorizado; permitir cancelar sin iniciar transferencia. Mostrar nombre y tamaño. |
| L-RF-06 | P0 | Preparar metadatos inmutables de un archivo (nombre, tamaño, SHA-256). Rechazar fuentes inaccesibles, tamaños fuera de límite o cambios incompatibles. |
| L-RF-07 | P0 | Presentar oferta en Windows; el receptor acepta o rechaza explícitamente antes de recibir contenido. Solicitudes expiran y ocupado no inicia otra operación. |
| L-RF-08 | P0 | Transferir Android → Windows mediante stream HTTPS, sin cargar todo el archivo en memoria. |
| L-RF-09 | P1 | Windows selecciona y ofrece un archivo; Android consulta la oferta autenticada, acepta explícitamente y descarga por HTTPS. Windows recibe confirmación solo tras guardado e integridad en Android. |
| L-RF-10 | P0 | Mostrar estado y progreso real en bytes/porcentaje, duración y velocidad media si existe medición suficiente. Distinguir transmisión completa de guardado verificado. |
| L-RF-11 | P0 | Verificar tamaño y SHA-256 final antes de publicar; temporal privado y destino local seguro sin sobrescritura; mostrar ubicación o acción de exportación disponible. |
| L-RF-12 | P0 | Cancelar/interrumpir, expirar solicitudes, liberar recursos, limpiar parciales propios y permitir un nuevo intento manual con nuevo consentimiento. No recuperación desde offset. |
| L-RF-13 | P0 | Registrar en SQLite dirección, identificador, nombre, tamaño, fechas, hash, resultado local, duración y error. Historial consultable tras reiniciar. |
| L-RF-14 | P0 | Mostrar diagnóstico básico: IP, puerto, anfitrión/sesión, estado de conexión y último error real. No inferir identidad de TCP/IP. |
| L-RF-15 | P2 | ETA/velocidad instantánea, UDP, QR u otras mejoras solo mediante nuevo alcance y pruebas. |

### Límites del MVP

| Parámetro | Valor propuesto |
|---|---|
| Plataformas | Android 10/API 29+ y Windows 11 x64; probar equipos reales disponibles, no afirmar cobertura de todas las versiones. |
| Topología | Windows anfitrión HTTPS; Android cliente. Ambos pueden ser emisores/receptores de contenido si P1 se implementa. |
| Red | LAN IPv4 compatible; puerto inicial 45455 configurable. Sin Internet durante uso. No resolver aislamiento de clientes ni NAT. |
| Archivo | 0–50 MiB inclusive (52 428 800 B); un archivo por operación. |
| Concurrencia | Una operación pendiente/activa por anfitrión y cliente; ocupado se rechaza; sin cola. |
| Transporte | HTTPS HTTP/1.1; stream continuo con backpressure. TLS 1.3 preferido, mínimo 1.2 si es necesario y verificado. |
| Autorización | Token de sesión de 32 bytes aleatorios, representado en hexadecimal u otro formato fijo seguro; memoria, no DB; plazo inicial 10 min. No iniciar una operación que exceda permisos vigentes. |
| Consentimiento | Propuesta inicial: 60 s para decidir; 30 s para comenzar tras aceptar; timeout de inactividad 30 s; conexión 5 s; ajustar solo con evidencia y aprobación. |
| Límite de operación | Propuesta: máximo 10 min desde inicio y no más allá de la expiración de la sesión; si vence, abortar de forma controlada. |
| Metadatos | JSON UTF-8 tipado y limitado (p. ej. 8 KiB), nombre hasta 255 bytes UTF-8 o límite menor documentado por plataforma, SHA-256 hex canónico, tamaño entero válido. |
| Archivos | No BLOB de contenido en SQLite; destino controlado por la app, nombres generados seguros, archivos incompletos no visibles como recibidos. |
| Historial | Resultado conocido localmente, sin transacción distribuida. No reanudar automáticamente. |

Los valores de sesión y timeout son decisiones propuestas para simplificar y fijar oráculos. No son requisitos del profesor ni mediciones ya efectuadas. No ampliar el tamaño, roles o permisos automáticamente.

## 3. Flujo que se debe poder demostrar

### Flujo principal Android → Windows (P0)

1. Windows abre LocalDrop, genera o carga su identidad TLS de servidor de forma segura, inicia el anfitrión y muestra IP/puerto, referencia de certificado y token temporal. El usuario traslada a Android la referencia pública y el token por un canal independiente confiable.
2. Android abre LocalDrop, selecciona el certificado público confiable del anfitrión, introduce IP/puerto y token, y realiza la comprobación HTTPS autenticada. Si el certificado, la IP esperada, la vigencia o el token son incorrectos, no envía datos de negocio.
3. Android elige un archivo sintético y prepara su tamaño y SHA-256 por streaming. Se utiliza una fuente estable durante la oferta/carga o una copia temporal privada acotada en disco, nunca `readAsBytes()` para el archivo completo en el runtime de transferencia.
4. Android presenta la oferta con nombre, tamaño y hash. Windows muestra al usuario la solicitud asociada a la sesión autorizada; el nombre del cliente es informativo, no identidad criptográfica.
5. Windows acepta o rechaza el archivo completo. Si acepta, reserva una única operación y fija los metadatos. Android consulta el estado de forma acotada, sin sondeo paralelo. Antes de aceptación no hay contenido permitido.
6. Android envía el contenido en una sola petición HTTPS con longitud declarada y límite real. Windows recibe mediante stream, escribe en temporal privado, calcula hash incremental y verifica tamaño/hash.
7. Solo si la verificación y el guardado son satisfactorios, Windows publica con nombre local seguro que no sobrescribe y registra resultado en SQLite. Responde confirmación al cliente. Android marca confirmado únicamente si recibió respuesta válida; si se pierde, marca no confirmado.
8. Ambos muestran resultado e historial. Se liberan sockets/streams/archivos/turno. El usuario puede seleccionar un nuevo archivo.

### Segundo sentido Windows → Android (P1)

Windows selecciona el archivo y ofrece sus metadatos en la sesión autorizada. Android consulta la oferta, decide explícitamente, y únicamente tras aceptar inicia la descarga. Android escribe en su directorio autorizado, verifica tamaño y SHA-256, guarda y registra el resultado. Envía un recibo simple autenticado a Windows. Windows registra éxito remoto confirmado solo si recibe ese recibo; no se presume transacción distribuida. El anfitrión conserva la fuente únicamente hasta terminar/expirar/cancelar. No se añade servidor Android.

### Flujos negativos mínimos

- Certificado inesperado o expirado, IP incompatible, token inválido/vencido: conexión o solicitud rechazada; cero metadatos/archivos no autorizados.
- Archivo fuera de límite, tamaño declarado falso, hash incorrecto, nombre malicioso, destino inaccesible, oferta ajena, intento antes de consentimiento: rechazo; no publicación ni falso éxito.
- Rechazo, timeout, ocupado, cancelación, pérdida de Wi-Fi o cierre: liberar turno y recursos; eliminar parcial local cuando sea posible o limpiar en el próximo inicio; conservar archivos válidos previos. No declarar limpieza remota sin prueba.
- Pérdida de recibo: estado no confirmado para el emisor; receptor puede haber guardado correctamente. No reenvío automático; un nuevo intento requiere decisión humana y nueva oferta. La prevención de duplicados entre intentos separados tras caída no es una garantía de esta versión.

## 4. Arquitectura mínima extensible

```mermaid
flowchart TD
  UI[Flutter: pantallas y diálogos] --> VM[ViewModels / ChangeNotifier]
  VM --> UC[Casos de uso y coordinador de una operación]
  UC --> D[Dominio Dart: archivo, oferta, estado y validaciones]
  UC --> TP[Puerto de transporte]
  UC --> FP[Puerto de archivos]
  UC --> HP[Puerto de historial/configuración]
  TP --> W[Anfitrión HTTPS Windows]
  TP --> A[Cliente HTTPS Android]
  FP --> FS[Selector y directorio privado]
  HP --> DB[SQLite]
```

Mantener `Aplicacion/local_drop/`, no generar una segunda aplicación Flutter. Separar solo lo necesario; no construir una infraestructura genérica de Clean Architecture ni registrar abstracciones para funciones no implementadas.

| Capa | Responsabilidad |
|---|---|
| `lib/presentation/` | Pantallas, ViewModels, formularios, consentimiento, progreso y navegación. Sin lógica de sockets, hashes o SQL. |
| `lib/domain/` | Objetos de valor, oferta, estado, reglas de tamaño, nombre, autorización y resultado. Dart puro cuando proceda. |
| `lib/application/` | Casos de uso, coordinador de una operación, cancelación, progreso y puertos mínimos. |
| `lib/infrastructure/` | HTTPS, generación/lectura de credenciales según mecanismo aprobado, archivos, SHA-256, SQLite y reloj. |
| `lib/main.dart` / composición | Selección de adaptadores por plataforma e inyección explícita. |
| `test/`, `integration_test/` | Unitarias, widgets si aportan valor, prueba de flujo y negativas. |
| `tools/`, `.agents/skills/`, `evidencias/` | MCP, Skill, investigación y bancos históricos; fuera del runtime y empaquetado. |

Nombres de carpetas orientativos: adaptar al código existente sin duplicar módulos. Preferir ChangeNotifier y Streams, inyección por constructor y las dependencias mínimas ya disponibles. Elegir SQLite/Drift si el soporte Android/Windows está comprobado; si no, una alternativa SQLite mantenida y justificada. No imponer ORM complejo si retrasa el flujo. Verificar existencia, versiones, licencia, mantenimiento, vulnerabilidades conocidas y lockfile de toda nueva dependencia antes de adoptarla; no inventar nombres de paquetes.

### Diagrama de comunicación

```mermaid
flowchart LR
  A[Android Flutter - cliente] <-->|HTTPS en LAN IPv4| W[Windows Flutter - anfitrión]
  A --> AD[(SQLite local)]
  W --> WD[(SQLite local)]
  A --> AF[Archivos privados]
  W --> WF[Archivos privados]
```

No hay dependencia de OpenAI, MCP, Codex, servidores externos ni Internet durante la transferencia. La instalación de dependencias y CI puede requerir Internet; no confundirlo con el runtime offline.

## 5. Seguridad simplificada: implementación y criterio de parada

### 5.1. Primera comprobación antes de desarrollar el resto del transporte

Comprobar de forma focalizada que `dart:io` permite HTTPS unilateral real en Windows y cliente Dart/Flutter Android. Reutilizar la evidencia previa de aceptación de hojas autofirmadas por Dart cliente como antecedente, no como prueba de la nueva integración. No repetir el diferencial Dart/BoringSSL ni el banco OpenSSL.

- Preferir certificado servidor autofirmado de entidad final, vigente y con SAN IP correspondiente a la IP usada, EKU de servidor y clave compatible. Generarlo con herramienta mantenida; no implementar primitivas criptográficas.
- Para la primera entrega, se permite aprovisionamiento local explícito y documentado del certificado/clave Windows mediante OpenSSL CLI ya disponible u otra herramienta aprobada. Generar en directorio de datos privado, fuera de Git; aplicar acceso restringido por usuario del SO. La aplicación carga esos archivos desde ubicación local autorizada. El certificado público se importa en Android por un canal fuera de banda confiable, p. ej. copia local/USB antes de la demo. No se transporta la clave privada.
- El cliente utiliza un contexto dedicado sin raíces públicas, confía exclusivamente en la hoja pública esperada, conserva verificación de vigencia y SAN y demuestra que un certificado distinto falla antes de HTTP. Comparar huella SHA-256 DER si procede y mostrarla para verificación independiente. No confiar en certificados obtenidos solo de la conexión que se quiere autenticar. No utilizar `badCertificateCallback` que devuelva `true` sin una validación estricta; la vía preferida no usa callback de bypass.
- Si el backend no admite la verificación requerida, realizar un diagnóstico focalizado y presentar alternativa segura o decisión humana. No cambiar a HTTP, aceptación universal o token enviado en claro. Continuar con UI, dominio, SQLite y pruebas independientes mientras se resuelve el bloqueo.
- No habilitar early data. No afirmar que los tickets TLS están desactivados ni que existe mTLS. Requerir autorización en cada petición de aplicación. Desactivar redirecciones automáticas y proxy externo en el cliente LAN cuando la API lo permita; comprobar endpoint efectivo. No enviar credenciales a destinos distintos.
- Si cambia la IP y el certificado ya no corresponde, reprovisionar y volver a establecer confianza por el canal independiente. No mantener excepciones automáticas de identidad.

Esta provisión reduce integración nativa, pero agrega un paso de configuración que debe aparecer en README y en la demo. No distribuir claves de ejemplo ni depender de OpenSSL 3.5.10 nativo en el ejecutable. Si se usa OpenSSL CLI para la preparación, documentar el requisito de configuración y versión real. Si se decide automatizar la provisión, comprobar biblioteca y evitar secretos embebidos antes de autorizarla.

### 5.2. Autorización de sesión y transferencia

- Generar token de 32 bytes con CSPRNG del runtime/biblioteca mantenida. Mantenerlo únicamente en memoria y mostrarlo localmente para transferirlo OOB. No usar código de seis dígitos como única credencial ni incluir token en URL, historial, logs o captura.
- Validar `Authorization: Bearer ...` antes de procesar cuerpos/metadatos sensibles, con comparación segura apropiada y límites de intentos/conexiones. Rechazar token ausente, incorrecto o expirado. No exponer token en respuestas. No persistir una sesión al reiniciar.
- Vincular cada oferta a la sesión, identificador generado por el anfitrión, dirección y metadatos inmutables. Una autorización no se reutiliza para otro archivo, tamaño, hash o estado. No admitir carga/descarga en estado previo a aceptación. Mantener como terminal una operación consumida durante la sesión, con retención acotada; si se alcanza capacidad, exigir nueva sesión. No prometer idempotencia durable tras reinicio.
- El consentimiento del receptor es una acción humana independiente de la conexión. Android decide para descargas y Windows para cargas. Cambiar manifiesto exige oferta nueva. Evitar doble inicio mediante guardas de estado y exclusión.
- Al expirar/revocar sesión o detener anfitrión, impedir nuevas solicitudes y cancelar operaciones no publicadas de forma segura; no borrar archivos ya confirmados. Un resultado remoto perdido se registra como no confirmado.

### 5.3. Riesgos y mitigaciones que deben constar en `docs/seguridad.md`

| Amenaza | Mitigación mínima / límite |
|---|---|
| Suplantación/MITM | Certificado confiable por canal independiente, SAN/vigencia y rechazo de hoja distinta. |
| Token robado | CSPRNG, expiración, memoria, no logs, revocación y límites; quien roba token vigente puede hacerse pasar por cliente de sesión, no hay mTLS. |
| Acceso o envío sin consentimiento | Guardas por sesión, operación y fase; pruebas negativas antes de contenido. |
| Archivo alterado o tamaño falso | Tamaño y SHA-256 calculado incrementalmente; no publicar inválidos. |
| Path traversal, colisiones y symlinks/reparse | No usar ruta remota como ruta local; directorio app-controlado, nombre único/exclusión sin sobrescritura, validar rutas; rechazar casos no soportados. |
| Agotamiento de recursos | Tamaño/cuerpos, tiempo, una operación, límites de conexiones y solicitudes, limpieza. Sin promesa de resistencia a DoS físico. |
| Pérdida de conexión, caída o recibo perdido | Temporales privados, no éxito falso, limpieza de inicio; sin recuperación durable ni garantía de deduplicación entre sesiones. |
| Filtración de claves o datos | Fuera de Git, credenciales temporales, permisos locales, datos sintéticos, `.env.example` sin valores reales. SO comprometido fuera del modelo. |
| Dependencia o agente inseguro | Dependencias revisadas, lockfile, CI, PR, revisión humana, MCP limitado; no instrucciones de logs como órdenes. |
| Archivo malicioso válido | Guardar sin ejecutar/abrir automáticamente; SHA-256 no es antivirus. |

El nuevo modelo reduce las garantías anteriores. No declarar seguridad absoluta ni equivalencia con ADR-06. La seguridad y la revisión de permisos son obligatorias aunque mTLS quede pospuesto.

## 6. API REST propuesta: contrato pequeño

Namespace `/lite/v1`, sin compatibilidad automática con los 19 endpoints originales. Ocho combinaciones método/ruta propuestas (menos si se ratifica una única dirección). Ajustar nombres y estados en un único documento antes del código; no agregar rutas por conveniencia sin actualizar contrato. Todos los endpoints de negocio requieren sesión válida. No exponer lista de archivos o directorios del anfitrión.

| Método y ruta | Función |
|---|---|
| `GET /lite/v1/session` | Comprobar sesión y versión; respuesta mínima autenticada, sin secretos. |
| `POST /lite/v1/transfers` | Android propone carga de archivo; cuerpo JSON con nombre, tamaño, SHA-256. Windows genera ID; 202 pendiente o 409 ocupado. |
| `GET /lite/v1/transfers/current` | Consultar la operación de esa sesión (ID, dirección, metadatos autorizados, estado); 204 si no hay. Permite ver oferta local de Windows para P1. |
| `POST /lite/v1/transfers/{id}/decision` | Android acepta/rechaza oferta de descarga P1; Windows decide cargas mediante UI local. |
| `PUT /lite/v1/transfers/{id}/content` | Carga de Android, solo oferta de carga aceptada. Binario con Content-Length exacto. |
| `GET /lite/v1/transfers/{id}/content` | Descarga P1, solo oferta de descarga aceptada; Windows sirve exclusivamente el archivo seleccionado. |
| `POST /lite/v1/transfers/{id}/receipt` | P1: Android comunica resultado de verificación/guardado, asociado a la misma operación; no reemplaza verificación local. |
| `POST /lite/v1/transfers/{id}/cancel` | Cancelar operación conocida de la sesión cuando proceda; no elimina archivos ya publicados. |

Ejemplo de metadatos sintéticos (hash ilustrativo; en pruebas se calcula el real):

```json
{"name":"prueba.bin","size":1048576,"sha256":"0000000000000000000000000000000000000000000000000000000000000000"}
```

Respuesta de oferta: ID generado por anfitrión y estado `pending`; no aceptar ID remoto como ruta. Cuerpo JSON limitado y estrictamente tipado; rechazar valores faltantes, inválidos o no representables. Sin enviar token como parte del JSON. Usar estados HTTP coherentes: 400 entrada inválida, 401 sesión inválida, 403 operación no autorizada, 404 operación no accesible, 409 ocupado/estado incompatible, 413 tamaño excedido, 422 integridad inválida, 500/507 errores de guardado/espacio según contrato. No filtrar información de otras sesiones ni detalles del sistema de archivos. Respuestas sin caché para datos de sesión/transferencia.

Máquina simple: `pending → accepted → transferring → verifying → completed`; terminales alternativos `rejected`, `expired`, `cancelled`, `failed`, `interrupted`, `unconfirmed` (este último es resultado local del emisor). No permitir transición de terminal a activo. El 100 % de bytes no habilita `completed` por sí solo. Liberar turno al llegar a terminal tras cerrar recursos. Para el segundo sentido, emitir `completed` remoto solo tras recibo válido; si se pierde, no reintentar automáticamente.

## 7. Persistencia SQLite y archivos

Esquema conceptual mínimo, sujeto a migración real probada:

| Tabla | Campos esenciales |
|---|---|
| `settings` | `installation_id`, `display_name`, opciones no sensibles (p. ej. puerto), versión de esquema. |
| `transfers` | ID local, ID de operación, dirección, nombre original seguro para UI, tamaño, SHA-256 esperado/observado cuando disponible, inicio/fin UTC, estado local, bytes observados, duración, error tipado y referencia local al archivo publicado cuando exista. |

- Crear DB al primer inicio, migración versionada, consultas asíncronas. Probar cierre/reinicio e historial real. No almacenar tokens, claves, contenido o hashes de bloques.
- Guardar temporales propios en directorio privado separado de los finales; no recibir rutas del peer. Usar nombres locales generados, evitando componentes reservados, separadores y colisión. Publicar sin sobrescritura; usar mecanismo de exclusión soportado o directorio privado de operación creado de forma exclusiva y documentar sus límites. Verificar con prueba de colisión, no solo `exists()` previo.
- Escribir incrementalmente, aplicar backpressure y límite efectivo de bytes. Cerrar y sincronizar según APIs disponibles antes de marcar guardado; no prometer durabilidad de hardware ni transacción atómica entre archivo y SQLite. Si publicación/DB falla, no confirmar éxito al otro extremo; conservar y reportar cualquier archivo íntegro ya publicado.
- Al iniciar, limpiar únicamente temporales propios no activos y marcar registros en curso como interrumpidos; no borrar finales ni restaurar transferencias. Si un archivo final ya no existe, mostrar no disponible. Si hubo caída entre publicación y registro, declarar posible resultado no confirmado/archivo huérfano íntegro, sin inventar reconciliación.
- Android: usar selector autorizado; si el plugin devuelve URI o stream, respetar ese contrato, no solicitar acceso global. Guardar en directorio de la app; proveer una acción de exportación/compartir mediante mecanismo permitido del SO cuando sea viable, o una forma real de acceso/inspección documentada. No afirmar que el archivo quedó en Descargas sin comprobarlo. Windows: mostrar ubicación final y permitir abrir carpeta con una acción explícita del usuario.

## 8. Interfaz: tres vistas, sin extras

| Vista | Elementos necesarios |
|---|---|
| Conexión/anfitrión | Nombre local, estado, IP/puerto, iniciar/detener anfitrión Windows; en Android introducir IP/puerto, importar referencia pública y token, conectar/desconectar. Mostrar error concreto. |
| Transferencia | Selector de archivo, nombre/tamaño, botón ofrecer/enviar, diálogo receptor aceptar/rechazar, estado/progreso, cancelación y resultado. P1: oferta Windows y descarga Android. |
| Historial y detalles | Lista SQLite, fecha, dirección, archivo, tamaño, hash/integridad, duración, velocidad media, estado/error y ubicación o exportación cuando disponible. |

Usar Material/Flutter y diseño adaptable simple. Nombre/configuración y diagnóstico pueden estar en Conexión, sin pantalla independiente. Mostrar estados vacíos, carga y errores. Evitar animaciones, temas personalizados, onboarding complejo y pantallas de funcionalidades pospuestas. No bloquear el hilo UI con hashing/IO síncrono prolongado; medir y usar isolate si realmente es necesario.

## 9. Criterios de aceptación y pruebas mínimas

Crear BDD breve, trazado a los nuevos IDs; observar RED antes de implementar comportamientos TDD y GREEN/REFACTOR posteriores. No contar escenarios escritos como pruebas ejecutadas. Pruebas focalizadas durante implementación; regresión consolidada por paquete, con `flutter analyze`, `flutter test` y builds CI al cerrar. Utilizar fixtures sintéticos y directorios temporales.

| ID | Oráculo | Evidencia esperada |
|---|---|---|
| L-AC-01 | ID/nombre e historial persisten tras reinicio. | Test SQLite real y comprobación manual. |
| L-AC-02 | Conexión manual correcta con certificado esperado; certificado inesperado/vencido y token ausente/incorrecto/vencido no habilitan datos. | Prueba de transporte real positiva y negativa; cero solicitudes sensibles previas. |
| L-AC-03 | Oferta pendiente/rechazada/expirada/ajena no permite contenido; nueva aceptación habilita exactamente el archivo autorizado. | Test de estado y HTTP negativo. |
| L-AC-04 | Android → Windows: archivo sintético llega, tamaño/hash coinciden y archivo es accesible; historial correcto. | Flujo automatizado representativo con transporte/DB reales cuando sea posible y prueba física. |
| L-AC-05 | Windows → Android: descarga aceptada, guardado y hash, recibo válido; si se pierde, Windows no afirma éxito. | Prueba física si P1 sigue activo. |
| L-AC-06 | Archivo vacío, 1, 10, 50 MiB válidos; 50 MiB + 1 byte se rechaza; límites se aplican también a bytes reales. | Tests parametrizados y mediciones representativas. |
| L-AC-07 | Hash alterado, tamaño incorrecto o fuente cambiada no publican archivo como válido. | Negativos de integridad. |
| L-AC-08 | Path traversal, nombre reservado, colisión y destino inaccesible no escriben fuera ni sobrescriben. | Pruebas de filesystem en entorno adecuado. |
| L-AC-09 | Dos ofertas simultáneas: una sola admitida. No doble carga/descarga ni reutilización de permiso terminal. | Test de exclusión y estado. |
| L-AC-10 | Cancelación, timeout, desconexión y cierre: no éxito falso, limpieza local y nuevo intento solo manual; archivos válidos se preservan. | Tests y demo de error; no reclamar recuperación. |
| L-AC-11 | Progreso entre 0–100 %, UI operable, velocidad/duración reales; para 0 bytes estado completado solo tras verificar/guardar. | Test unitario/widget y observación. |
| L-AC-12 | Transferencia sin Internet, LAN disponible, sin servicios externos. | Prueba física y descripción del entorno. |
| L-AC-13 | Procesamiento incremental con memoria acotada y resultados SHA-256 equivalentes. | Código y experimento de investigación INV-L01. |
| L-AC-14 | Build Android y Windows, CI verde y release sin claves, bypass, herramientas de agente o bancos experimentales. | Artefactos, inspección y ejecución de demo. |

Automatizar al menos un flujo principal extremo a extremo representativo, además de unitarias. Si CI solo ejecuta loopback/fixtures, declarar que eso no sustituye prueba Android–Windows real. Obtener reporte de cobertura de código nuevo y revisar las áreas críticas sin inflar porcentaje; el 92,31 % histórico correspondía al esqueleto Flutter y no mide este producto.

## 10. Cumplimiento académico: todo lo que se conserva

La guía `Proyecto_Final.pdf`, pp. 2–7, exige producto funcional y persistencia, ciclo de vida completo, arquitectura, automatización, seguridad, interoperabilidad con MCP, al menos una opción avanzada, investigación aplicada, evidencias, release y defensa. No exige mTLS ni 19 endpoints. La simplificación del producto no recorta la evaluación.

| Criterio y ponderación propuesta (p. 6) | Entregable mínimo real |
|---|---|
| Ciclo de vida y proceso — 20 | `docs/propuesta.md`, SDD/BDD antes del código reducido, `AGENTS.md`, historial Git, ramas, commits, PRs y bitácora. Registro explícito del cambio de alcance y aprobaciones. |
| Producto y arquitectura — 20 | Flujo real Flutter, frontend, operaciones asíncronas, SQLite, MVVM y capas. `docs/arquitectura.md` con diagramas/decisiones, `docs/api.md` con endpoints/JSON. |
| Calidad y automatización — 15 | TDD, tests unitarios y al menos un flujo principal, linter limpio, cobertura, PR con revisión, GitHub Actions en verde y main protegida. |
| MCP y bloque avanzado — 15 | Un MCP usado o construido de verdad, documentado y con permisos; Skill propio activado y mejora demostrada. |
| Seguridad — 10 | Modelo de amenazas breve, secretos fuera del repo, entradas validadas, mínimo privilegio y dependencias revisadas. `.env.example` sin secretos. |
| Investigación — 10 | `docs/investigacion.md` con fuentes, aplicación real, enlace a commits/PR, resultados, límites y errores corregidos. |
| Documentación y defensa — 10 | README de instalación/ejecución/capturas, retrospectiva, licencia/créditos, release `v1.0`, artefacto, presentación, demo en vivo y respaldo grabado. |

Conservar CI existente y sus dos jobs (Ubuntu análisis/tests/APK y Windows x64 build) y ruleset reportado 28986466; comprobar estado vigente antes de operar. No bajar requisitos de CI para obtener verde. El profesor debe confirmar cómo se satisface la revisión de PR en modalidad individual. Mantener aprobación humana y revisión independiente, sin presentarlas como sustituto de revisión formal externa si se exige. No asumir nota ni aprobación del cambio de alcance.

### 10.1. MCP mínimo

Preferencia: servidor Python stdio propio `localdrop_diagnostics`, SDK oficial y una sola tool `verify_file_integrity` (nombre orientativo), que recibe un ID de caso autorizado y SHA-256 esperado; calcula tamaño y SHA-256 de fixture sintético en un directorio dedicado y devuelve resultado estructurado. Sin shell, red, escritura, rutas arbitrarias, acceso a archivos personales o base activa. Rechazar traversal, symlinks/reparse no autorizados y tamaño excesivo. Probar positivo, hash diferente y acceso no permitido. Verificar versión/permiso/configuración efectiva, listado e invocación real desde Codex y registrar transcript sanitizado. No distribuir MCP en la app.

Si la instalación o interoperabilidad del MCP propio amenaza el plazo, utilizar un MCP existente confiable (por ejemplo, documentación técnica) con autorización y permisos mínimos; documentar un uso real que contribuya al desarrollo y su resultado. No inventar invocaciones. La opción de respaldo conserva el requisito del profesor, pero modifica el alcance interno de cinco herramientas; registrar esa decisión. No dedicar la última ventana a construir cinco tools.

### 10.2. Agent Skill (opción avanzada elegida)

Conservar `localdrop-protocol-verification` en `.agents/skills/localdrop-protocol-verification/SKILL.md`, ajustando sus instrucciones a HTTPS, consentimiento, archivo individual, SHA-256, límites y evidencia real. Probar descubrimiento/activación explícita y una petición implícita pertinente según el cliente instalado, con evidencia verificable; una mención del nombre no basta. Ejecutar comparación con y sin Skill sobre el mismo caso sintético, misma versión/modelo/permisos/herramientas y oráculos congelados. Medir, por ejemplo, hallazgos correctos, falsos positivos, criterios omitidos y necesidad de corrección. Registrar resultado incluso si no mejora; ajustar el Skill y repetir una vez si es necesario, sin fabricar mejora. Mantener un control fuera de alcance cuando sea viable. No añadir A2A ni multiagente como requisito extra: la guía exige al menos una opción avanzada.

### 10.3. Investigación aplicada

**INV-L01:** comparar lectura completa frente a procesamiento incremental de archivos sintéticos de 1, 10 y 50 MiB. El experimento de lectura completa se realiza exclusivamente en banco aislado, no en el runtime de producción. Reutilizar mismo equipo, archivo/hash, operación equivalente y condiciones; idealmente tres repeticiones por variante y tamaño. Si no alcanza el tiempo, declarar cantidad y límites. Medir tiempo transcurrido, pico de memoria del proceso con metodología explícita y resultado de integridad. Controlar/sanitizar variables de entorno y usar el mismo mecanismo de medición; distinguir memoria total del proceso de memoria atribuible al archivo. Si se mide hashing local en lugar de transferencia real, decirlo y no concluir rendimiento de red. Conservar CSV/logs y comparar medianas si hay repeticiones, no inventar cifras. Relacionar resultados con el motor por streams implementado y enlaces a commits/PR.

**INV-L02 (complementaria):** conservar el estudio mTLS Dart/BoringSSL/OpenSSL: fallo de servidor Dart con hojas CA=false, hipótesis sobre flags no confirmada internamente, cruce con OpenSSL, SDK nativo Windows 3.5.10, N01–N09 PASS, N10 INCONCLUSIVE. Explicar por qué no se integra en v1.0, ausencia de pruebas Android/FFI y cambio de alcance. No confundir viabilidad experimental con funcionalidad de producción. No repetir N10 o el banco para completar una función pospuesta.

### 10.4. Bitácora y evidencias de errores del agente

El profesor exige al menos tres casos reales de errores del agente con detección/corrección. Ya existen informes útiles: opción Windows `--target-platform` no soportada; capturador PowerShell vacío o referencia sin inicializar; certificado con vigencia incorrecta de un día; socket sin cerrar; extensiones X.509 fuera del perfil; rechazo que devolvía código 0. Seleccionar al menos tres respaldados por logs reales del repo, enlazarlos y explicar cómo se corrigieron y verificaron. Registrar también errores nuevos del MVP. No recrear salidas perdidas ni atribuir ejecuciones inexistentes. Diferenciar verificación del agente y comprobación humana.

## 11. Backlog reducido — tres paquetes de ejecución

No se modifica todavía `spec/tasks.md` por este archivo. Se propone un backlog activo de **12 grupos de trabajo**, no 12 prompts obligatorios. Cada grupo puede contener varias operaciones. Agrupar implementaciones coherentes y mantener commits revisables; no introducir todas las modificaciones en un único PR sin revisión. Los tres paquetes son objetivos para las ventanas disponibles, no estimaciones de tiempo ni garantía de terminación.

| Grupo | Entregable | Prioridad / esfuerzo de razonamiento |
|---|---|---|
| A1 | Ratificación, preservar evidencias, SDD/BDD y contratos reducidos, autorización y rama(s). | P0 / Medium |
| A2 | Prueba focal HTTPS, dominio/estado, SQLite, archivos y tests de reglas. | P0 / High para transporte, Medium resto |
| A3 | Flujo Android → Windows con UI mínima, consentimiento, stream, integridad, historial, errores y test. | P0 / High |
| A4 | Descarga Windows → Android con mismas guardas y prueba; si no se puede, decisión humana explícita. | P1 / High |
| B1 | Revisiones focales, negativos de seguridad, persistencia, UX, regresión y cobertura. | P0 / Medium–High según problema |
| B2 | MCP mínimo propio o alternativa real utilizada, permisos y documentación. | P0 / Medium |
| B3 | Skill acotado, activación y comparación con/sin Skill. | P0 / Medium |
| B4 | Experimento de memoria/tiempo e informe aplicado; integrar evidencias mTLS y bitácora. | P0 / Medium |
| C1 | Prueba física, offline, corrección de fallos bloqueantes y grabación de respaldo. | P0 / High si hay fallo complejo |
| C2 | CI final, revisión independiente requerida, revisión dependencias/secretos, aprobación humana y merge. | P0 / Medium–High |
| C3 | APK y build Windows instalables, inspección/ejecución, README, retrospectiva, licencia/créditos y release. | P0 / Medium |
| C4 | Defensa: presentación, recorrido por repo, demo, plan B grabado y comprensión del código. | P0 / Medium |

### Ventana de cuota 1 — Paquete A: producto funcional

Priorizar de extremo a extremo en vez de construir todas las capas antes de probar red. Autorizar juntos A1–A4, con límites explícitos y dependencias. Primero actualizar especificación y contratos de forma focalizada y crear una base aprobada para código. Reutilizar infraestructura Git/CI existente. Resolver HTTPS mediante una prueba mínima real. En paralelo lógico, avanzar dominio puro, SQLite y UI que no dependan del transporte, sin saltar gates de seguridad. Completar la primera transferencia, probar en dispositivos reales tan pronto como sea posible y registrar fallos. Si queda margen, completar P1. No continuar el viejo INC-02 ni instalar OpenSSL Android para mTLS. Si no hay dispositivo disponible, dejar evidencia local y seguir módulos independientes, pero reservar la comprobación física.

**Hito H1:** Android → Windows funciona, guarda un archivo íntegro, registra historial, consentimiento y negativos fundamentales pasan. P1 concluido o explícitamente pendiente de ratificación. Un PR puede quedar listo con CI y revisión por realizar; no declarar merge o CI antes de la ejecución.

### Ventana de cuota 2 — Paquete B: requisitos académicos y calidad

Priorizar resolver cualquier bloqueo P0 del flujo antes de mejorar diseño. Completar P1 si sigue en alcance. Probar negativos de seguridad y persistencia, MCP real, Skill, investigación y bitácora. Documentar decisiones y resultados mientras se ejecutan. Agrupar B1–B4 por cambios coherentes; si es posible ejecutar verificadores y documentación mientras otros módulos independientes avanzan. No incorporar nuevas funcionalidades antes de asegurar la rúbrica.

**Hito H2:** MVP ratificado funcional y probado, MCP y Skill con evidencia, investigación aplicada y errores del agente registrados. Documentación técnica consistente y PRs revisables. Los resultados no verificados siguen pendientes.

### Ventana de cuota 3 — Paquete C: entrega

Congelar funcionalidades, corregir solo fallos bloqueantes, validar ambos dispositivos y operación offline según alcance, correr CI/regresión, revisar permisos y dependencias, aprobar PRs y generar artefactos. Probar instalación/ejecución, preparar README y release `v1.0`, presentación y video de respaldo. No gastar la última cuota en FFI, mTLS, UDP, QR o refactorizaciones no esenciales. Si algún criterio no se cumple, declarar límite y no inventar un cierre.

**Hito H3:** release publicado tras autorización y comprobación, artefactos reales, repositorio público/accesible, main protegida, documentación y defensa listas. La entrega requiere validación humana; no se autoaprueba por agente.

## 12. Política operativa para Codex: avanzar con menos interrupciones

- Usar GPT-6 Sol según disponibilidad del usuario: High para transporte/seguridad/concurrencia y errores complejos; Medium para implementación rutinaria, UI, DB simple, MCP, Skill, documentación y Git. Extra High excepcional. No asumir que una potencia garantiza cuota o éxito.
- Un encargo amplio por paquete, no un prompt por archivo o por test. Leer `AGENTS.md`, contratos activos y secciones necesarias; no releer toda la historia, repetir auditorías ni regenerar evidencias válidas. Trabajar por cortes funcionales, corregir errores propios y continuar con tareas independientes si aparece un bloqueo.
- Autorizar explícitamente ramas/worktrees, cambios de código y pruebas, comandos locales y dependencias identificadas; pedir una aprobación agrupada cuando sea necesario instalar componentes nuevos, cambiar permisos o usar dispositivos. No elevar privilegios ni modificar firewall global sin autorización. No usar subagentes por defecto; conservar revisión independiente cuando proceda.
- Aplicar TDD y conservar evidencias pequeñas de RED/GREEN y regresión. Pruebas focales durante desarrollo, `flutter analyze`, `flutter test` y compilación al cierre del grupo. No cambiar tests para hacer verde código incorrecto.
- No repetir sondeos de CI; el usuario verifica el run desde GitHub y comunica el estado. No push directo a main, bypass, merge sin autorización/revisión o borrar ramas/evidencias históricas. No `git add .` indiscriminado.
- Detener solo la tarea afectada ante decisión arquitectónica o de alcance, seguridad fundamental, dependencia no autorizada, acción sensible, hardware faltante o aprobación humana obligatoria. Continuar tareas independientes cuando estén autorizadas. No continuar con un mecanismo inseguro.
- Informe final de paquete: grupos completados/parciales/bloqueados, código y archivos, tests reales, defectos corregidos, estado Git/PR/CI, limitaciones, pasos humanos imprescindibles y siguiente paquete. No incluir teorías repetidas ni resultados inventados.

## 13. Entrega y comprobación final

- [ ] Ratificar cambio de alcance y registrar retroalimentación del profesor si corresponde; confirmar revisión individual.
- [ ] Preservar el backlog original y todos los resultados históricos; verificar que los documentos activos no prometen funciones pospuestas.
- [ ] `docs/propuesta.md`, `spec/spec.md`, `spec/escenarios.feature`, `spec/plan.md`, `spec/tasks.md`, `AGENTS.md` consistentes con el MVP antes de implementación; historial de decisión visible.
- [ ] `docs/arquitectura.md` con diagramas y decisiones; `docs/api.md` con contrato ejecutado; `docs/seguridad.md` con amenazas, controles y límites.
- [ ] Flutter Android/Windows con flujo completo según alcance, persistencia SQLite, UX, SHA-256, HTTPS verificado y consentimiento; pruebas físicas/offline registradas.
- [ ] Tests unitarios, al menos un flujo principal automatizado, negativos, análisis limpio, reporte de cobertura real, PRs revisados y CI verde, main protegida.
- [ ] `docs/mcp.md` con configuración, permisos y una invocación real; Skill propio activado y evaluación con/sin Skill documentada.
- [ ] `docs/investigacion.md` con fuentes, resultados medidos, commits/PRs y límites; `docs/bitacora_ia.md` con al menos tres errores reales corregidos y verificación humana.
- [ ] Sin secretos, fixtures privados, herramientas del agente o bancos inseguros en artefactos. `.env.example` sin valores reales; dependencias y licencias revisadas.
- [ ] README: descripción, instalación, provisión segura del certificado público/clave local, ejecución, requisitos LAN, capturas sanitizadas y límites conocidos.
- [ ] `docs/retrospectiva.md`, licencia/créditos, APK y build Windows comprobados, release `v1.0` publicado por autorización expresa.
- [ ] Demo en vivo con archivo sintético, respaldo grabado si falla LAN, presentación breve con arquitectura, SDD/BDD, PR/CI, MCP/Skill, investigación y fallos; poder explicar y modificar código en vivo.

## 14. Puntos de extensión sin sobreingeniería

El puerto de transporte puede recibir una implementación mTLS/FFI en una versión futura sin cambiar ViewModels. El coordinador puede adquirir una cola FIFO; el repositorio de historial puede migrar a lotes/checkpoints; un servicio de descubrimiento puede alimentar los datos de conexión manual; un módulo de confianza puede sustituir el token por pairing bilateral. Estas son rutas de evolución, no clases vacías ni funcionalidades disponibles. Mantener versionado de API y migraciones SQLite. Las ampliaciones requieren nuevos contratos y pruebas; no prometer compatibilidad automática con los contratos originales.

## 15. Fuentes, decisiones y límites de este documento

Fuentes base: `Proyecto_Final.pdf`, pp. 2–7; SDD v1.3, API v1.1, arquitectura v1.2, seguridad v1.0, plan/backlog históricos, MCP, Skill, investigación y acta G0 aportados al proyecto; informes de Codex sobre CI y mTLS hasta el banco N01–N10. Se leyó la guía académica y se contrastaron las copias disponibles, no el estado vivo de Git. No se ejecutó código, no se instalaron dependencias ni se verificó un nuevo flujo de red para redactar esta propuesta.

Decisiones nuevas propuestas: Windows anfitrión, conexión manual, HTTPS unilateral estricto con provisión OOB, sesión temporal, 50 MiB, una operación/un archivo, tres vistas, SQLite simple, API corta, MCP mínimo y 12 grupos de trabajo. Los valores concretos de timeout/tamaño y la provisión del certificado deben ratificarse y comprobarse. El cambio no está aprobado por el profesor en la información disponible. No se asegura que las tres ventanas de cuota sean suficientes. Si la prueba de HTTPS, el acceso a dispositivos o el empaquetado bloquean el proyecto, comunicarlo de inmediato y reordenar alcance sin degradar seguridad ni falsificar cumplimiento.
