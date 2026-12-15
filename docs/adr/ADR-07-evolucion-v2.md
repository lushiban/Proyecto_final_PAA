# ADR-07 — evolución compatible, sesiones y recuperación

Estado: aceptada para implementación autorizada el 14/12/2026; validación por fase pendiente.

Conservar `/lite/v1` y añadir `/localdrop/v2` al mismo HTTPS. QR v2 canjea un token de un uso por sesión en memoria; token de emparejamiento no limita una transferencia v2. Pinning previo a HTTP/WSS. V1 explícito, nunca fallback tras fallo TLS; capabilities solo completas.

HTTPS es referencia de estado; WSS notifica secuencia/revisión y exige snapshot tras reconexión. Recibo y cancelación idempotentes; perder confirmación no retiene cupo indefinidamente. El receptor conserva el archivo publicado aunque pierda recibo.

Recuperación por bloques cerrados y registrados antes de confirmar, manifiesto inmutable, credencial y nuevo consentimiento. SQLite de propietario único, migraciones aditivas; reconciliar disco/DB al iniciar. Publicación atómica en mismo volumen, destino único. No se afirma transacción distribuida ni durabilidad frente a pérdida eléctrica sin prueba.

Se conserva ChangeNotifier sin Riverpod/Drift. F0 no cambia bibliotecas. Canales nativos para NSD, secretos e integración. SDK base efectivo min 24, target/compile 36; hacer explícito API 29 al configurar Android v2. Permisos LAN condicionados al SDK real, sin presumir API 37 instalada.

PR apilados permiten continuar fases verificadas sin eludir merge humano. Validación física pendiente no bloquea unidades técnicamente independientes, ni permite declarar terminada la fase.
