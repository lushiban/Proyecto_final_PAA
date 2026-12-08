# Decisiones humanas de la corrección API

Ratificación expresa del 07/12/2026, recogida en el encargo de corrección posterior a [la auditoría focalizada](auditoria-v0.3.md).

| Hallazgo | Decisión autorizada | Aplicación y alternativas consideradas |
| --- | --- | --- |
| API-01 | Nombre original hasta 1024 B UTF-8 | JCS compacto obligatorio al emitir oferta; aceptar representaciones alternativas acotadas. Se conserva el presupuesto vigente. Truncar, normalizar el manifiesto o aumentar los presupuestos no es necesario. |
| API-02 | Eximir fuente de un archivo con recibo durable verificado | Evidencia autorizada antes de decidir qué fuentes validar. Fuente pendiente o parcial conserva validación de tamaño, SHA-256 y estabilidad. Se evita exigir el original en conciliación sin carga. |
| API-03 | S* inmediato de 30 s y conciliación terminal de 24 h desde commit exitoso de R | Timer monotónico de lectura y UTC durable de evidencia. Sin reutilizar sesión, sin ampliar RN-16 ni reabrir datos. El receptor conserva el terminal aunque E quede no confirmado. |
| API-04 | Cancelaciones autenticadas de operaciones conocidas con dispositivo oculto | Resolver marcador y actor antes de NOT_VISIBLE en los controles precisos, incluido el rechazo terminal de un intento nuevo. No se abre contacto público. |
| API-05 | Barrera durable anticipada, autenticada y acotada | El diseño concreta una reserva inicial de 10 por identidad y 128 globales para anticipados, separada de las cancelaciones conocidas. Ante saturación se informa incertidumbre y solo se niega la nueva reserva. Una compactación exige barrera durable equivalente. |

Se conservan D01–D09 y los 13 ADR. Las cifras específicas de la reserva anticipada son una concreción de diseño de esta tarea dentro de la autorización de acotarla, sin alterar cuotas anteriores. La compatibilidad de aplicación, los controles criptográficos y el dimensionamiento físico quedan pendientes. [API](../../docs/api.md) · [Pendientes](decisiones-pendientes.md).
