# LocalDrop — especificación de evolución v2

Autorizada por el titular el 14/12/2026. Seguimiento: [plan](../docs/plan-ejecucion-v2.md). Este documento especifica objetivos, no acredita implementación. [MVP preservado](../docs/history/mvp-2026-12-14/spec.md) y [API v1](../docs/api.md) mantienen su alcance para `/lite/v1` (50 MiB).

## Producto y límites normativos

Windows 11 x64 aloja HTTPS y Android 10/API 29+ inicia HTTP/WSS. Ambos envían/reciben por LAN IPv4 con la aplicación abierta. Flutter Material 3, tres vistas Dispositivos/Transferencias/Historial, navegación inferior bajo 840 píxeles lógicos y lateral desde 840; claro/oscuro, texto al 200 %, teclado y etiquetas accesibles. Sin excepciones crudas, secretos ni prioridades internas en interfaz.

Un cliente emparejado y una transferencia activa por anfitrión. Cola máxima 100 archivos; importar no autoriza envío. Selección, revisión y consentimiento por archivo. Descubrimiento `_localdrop._tcp` solo informa; QR/manual verifican certificado antes de credenciales. Cambio de red invalida anuncios y QR sin cancelar silenciosamente operaciones.

Sesión aleatoria de 256 bits en memoria; token QR de un uso, 30 min de inactividad y 8 h absolutas. Transferir renueva actividad, ping no. Reiniciar invalida sesiones; Windows ofrece desvinculación explícita segura que revoca credenciales previas y rota el token QR sin detener el anfitrión ni interrumpir silenciosamente transferencias activas. WSS autorizado antes del upgrade, sin compresión, eventos ≤64 KiB, cola ≤100, progreso ≤4 Hz, heartbeat 5 s y pérdida a 15 s; reconexión 1/2/4/8 s con jitter ±20 % y snapshot HTTPS. [API](../docs/api-v2.md).

Máximo 10 GiB (10 737 418 240 bytes) inclusive v2, preparación privada inmutable, SHA-256 global y por bloques de 2 MiB (2 097 152 bytes). Cero bytes es válido, cero bloques. Un bloque activo, buffer propio ≤16 MiB; inactividad 30 s, tres reintentos transitorios y después pausa explícita. Cambiar bloque exige medición y regla F7.

SQLite aditiva con migraciones transaccionales y un propietario escritor en isolate. Conservar historial y ajustes. Tras caída, activos pasan a interrumpidos. Separar instantáneas, parciales y publicados; retención recuperable siete días. Limpieza basada en registros, nunca borrar publicados. Reserva hasta 2×tamaño pendiente y margen 512 MiB; manejar ENOSPC durante escritura.

Credencial de recuperación de 256 bits por operación aceptada: hash en anfitrión y copia cifrada con Keystore/AES-GCM o DPAPI. ID no basta. Recuperar requiere emparejamiento vigente, digest coincidente, revalidar bloques y nuevo consentimiento. Cancelar/finalizar/expirar invalida credencial. Publicar por rename en directorio único del mismo volumen, persistir antes de recibo; reconciliar caída entre publicación y registro. Separar guardado local y confirmación remota.

Android recibe SEND/SEND_MULTIPLE, EXTRA_STREAM/ClipData y `content://` por ContentResolver, en frío/caliente; streaming mientras exista permiso temporal, nunca convertir URI a ruta. Windows arrastre y Enviar a, instancia única, canal local del usuario, entradas acotadas, sin ejecutar rutas. Rechazar directorios/enlaces/virtuales por elemento. Instalación/desregistro por usuario sin borrar datos.

## Compatibilidad, exclusiones y aceptación

V1 explícito, nunca fallback tras error TLS. Solo anunciar capacidades completas. F2 puede usar `content50` antes de `chunks2`. No ejecutar binario antiguo sobre DB migrada sin verificar compatibilidad. Fuera: mTLS, nuevo FFI, OpenSSL Android, servidor Android, Linux/macOS, carpetas, servicio permanente, nube y portapapeles. Firma debug no es distribución.

Los criterios F0–F7 y §8 del plan son normativos. [BDD](evolucion-v2.feature) asigna identificadores; ejecución separada en `evidencias/v2/`. Cierre exige 10 GiB bidireccional, recuperación tras reiniciar ambos equipos, pruebas nativas físicas y mediciones sobre candidato con hash. Build/loopback no sustituye hardware.
