# LocalDrop — SDD activa v2.0 (MVP acotado)

> Desde el 14/12/2026 la evolución autorizada se especifica en [evolucion-v2.md](evolucion-v2.md). Este contrato sigue aplicando a `/lite/v1`; sus exclusiones no limitan las fases v2 autorizadas. Copia histórica literal: `docs/history/mvp-2026-12-14/spec.md`. No confundir versión documental 2.0 del MVP con protocolo `/localdrop/v2`.

**Ratificación humana:** 08/12/2026. Fuente detallada: [MVP y plan](../docs/mvp_entrega.md), §§2–3, 6–9; [alcance retirado](../docs/cambio_alcance.md). El contrato v1.3 permanece en Git `fdf21f235bb96fcc402775c9a75813617f130828` y en el tag `scope/pre-mvp-v1.3`. La aprobación del profesor no está documentada.

## Producto y prioridades

P0: transferir un archivo Android → Windows en LAN IPv4 sin Internet. Windows aloja HTTPS y Android inicia toda conexión. P1: Windows → Android mediante descarga iniciada por Android con el mismo anfitrión; P1 no se elimina sin nueva decisión humana. Android 10/API 29+ y Windows 11 x64 son objetivos de prueba. Las pruebas de loopback no demuestran interoperabilidad física.

## Requisitos funcionales

Son normativos L-RF-01–14 de [la tabla ratificada](../docs/mvp_entrega.md#2-alcance-y-prioridades), incluidos nombre e ID local en SQLite, conexión manual, certificado de Windows verificado con confianza fuera de banda, token temporal, archivo autorizado, oferta/consentimiento, stream, integridad, cancelación, historial y diagnóstico. L-RF-09 es P1. L-RF-15 es opcional y no autoriza iniciar extensiones. Los oráculos L-AC-01–14 de [criterios de aceptación](../docs/mvp_entrega.md#9-criterios-de-aceptación-y-pruebas-mínimas) aplican sin declarar pruebas ejecutadas por su mera redacción.

## Límites y reglas

Un archivo regular por operación, 0–50 MiB inclusive (52 428 800 bytes). Una operación pendiente o activa por cliente y anfitrión; ocupado se rechaza, sin FIFO. Puerto inicial 45455 configurable. HTTPS HTTP/1.1; TLS 1.3 preferido y TLS 1.2 mínimo si la interoperabilidad lo exige y se comprueba. Token de 32 bytes de CSPRNG, en memoria, vigencia inicial de 10 minutos. Oferta con metadatos inmutables y nombre de hasta 255 bytes UTF-8; JSON acotado a 8 KiB. Plazos iniciales: 60 s de decisión, 30 s para empezar y 30 s de inactividad, 5 s para conectar, 10 min de operación sin superar la sesión. Son parámetros ratificados para pruebas, sujetos a cambio solo con nueva decisión/evidencia.

El receptor consiente cada archivo por separado. No se acepta contenido antes de consentimiento. Verificar longitud real y SHA-256 incremental antes de publicar en destino privado sin sobrescritura. 100 % transmitido no es éxito. Ante recibo perdido, el emisor queda no confirmado. Reintento manual desde cero con nueva oferta. Cancelación/interrupción limpia temporales propios cuando sea posible; no afirma limpieza remota. Historial local SQLite sin contenido, tokens ni claves. No hay recuperación, checkpoints ni transacción distribuida.

## Estados y vistas

`pending → accepted → transferring → verifying → completed`; terminales `rejected`, `expired`, `cancelled`, `failed`, `interrupted`, `unconfirmed` (resultado local del emisor). Ningún terminal vuelve a activo. Tres vistas: conexión/anfitrión, transferencia/consentimiento, historial/detalle. Progreso en bytes, porcentaje y mediciones reales de duración/velocidad media. La ubicación final o exportación se muestra de forma real, sin afirmar Descargas en Android.

## Fuera de v1.0

mTLS, FFI, OpenSSL Android, UDP, QR, lotes, FIFO, bloques lógicos, pausa, checkpoints, recuperación, compatibilidad con los 19 endpoints anteriores, sincronización, nube y segundo plano. Su historia se conserva; [inventario de disposiciones](../docs/cambio_alcance.md). ADR-06 está técnicamente abierto y pospuesto. G2–G5 históricos no son puertas de este MVP. Los entregables académicos permanecen exigibles y se abordan en paquetes B/C, no en A.
