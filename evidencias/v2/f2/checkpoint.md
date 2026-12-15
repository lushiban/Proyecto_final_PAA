# F2 — sesiones, WSS y confirmación



Base F1 `c49378b`. Rama `codex/localdrop-v2-f2-sessions`. Autorización expresa de push/PR F0–F7 registrada en el plan; no merge/publicación.



SessionService consume QR atómicamente, sesión CSPRNG de 256 bits en memoria, inactividad 30 min/absoluta 8 h; ping/polling no renuevan actividad. V2Host sobre el mismo HTTPS conserva v1 y excluye admisión simultánea entre protocolos. V2Client fija certificado para HTTP y upgrade WSS sin redirecciones, eventos autenticados, snapshot paginada, reconexión exponencial con jitter y heartbeat 20/60. Ventana máxima 100 ACK pendientes, payload 64 KiB, progreso 4 Hz. No se anuncian bloques ni recuperación.



Estados terminales consultables, decisión/cancelación/recibo idempotentes y claves ligadas a digest. Recibo pendiente libera cupo en 60 s; recibo tardío hace upsert del mismo historial. Persistencia local precede recibo y el archivo local sigue accesible cuando falta confirmación. Historial terminal del anfitrión persistido antes de anunciar completed. SQLite sigue esquema 1; F4 implementará escritor único, migraciones y operaciones durables. Sesiones no sobreviven reinicio.



Interfaz: QR v2 con lector v1, compatibilidad explícita, solicitud automática visible en banner y revisión/consentimiento, transferencia bidireccional. Fábricas v1/v2 inyectadas. Una sesión caducada requiere desconectar y emparejar; no se degrada tras fallo de certificado.



## Evidencia observada



- [RED inicial](red.txt): 3 fallos reales 404 en rutas no implementadas.

- [Transporte](transport.txt): 10 pruebas de sesión/WSS, token de un uso, caducidad, reinicio, oferta perdida durante desconexión, autorización anterior al upgrade, saturación, recibo perdido/tardío/duplicado y transferencia real bidireccional loopback.

- [RED apagado](red-shutdown.txt): fallo inyectado de historial impedía cerrar HTTPS. Corregido: cerrar servidor siempre y registrar historyWriteFailed. La prueba focal pasó después.

- [Suite completa](green.txt): 53/53. Incluye interfaz con HTTPS/WSS real y consentimiento a 360 px y texto 200 %. El harness Flutter normalmente sustituye HTTP por 400: el test usa HttpOverrides con transporte real loopback y runAsync; no simula transferencias.

- [Windows debug](build-windows.txt) y [Android debug](build-android.txt) compilaron correctamente. El tiempo de Windows incluye la interrupción de sesión y no representa rendimiento. APK emitió avisos Java/XML SDK sin error; no se instaló en hardware.

- [Análisis](analysis.txt): resultado final del comando de cierre. El primer cierre detectó tres llaves de estilo pendientes, corregidas con dart fix; no se descarta ese resultado.



## Decisiones verificadas



D2-01: WebSocket.connect del SDK 3.13.1 no configura followRedirects=false; se usa upgrade HTTPS fijado y fromUpgradedSocket validando RFC6455, sin extensiones. D2-02: heartbeat de aplicación permite 20/60 independientes; pingInterval nativo no. D2-03: Dart rechazó 1013 en prueba, se usa 4008 para saturación. D2-04: conservar sobre QR JSON compacto, sin añadir URI innecesaria. Fuentes/contrato en api-v2.md.



Revisión: 100 operaciones/4096 claves en memoria, páginas de 50; vigilancia de escrituras a 30 s de inactividad; sockets de descarga con cierre explícito; consulta/latido no prorrogan sesión; cerrar canal no bloquea apagado; tokens no persistidos. Historial cliente se recarga al cambiar historial, no por cada actualización de bytes.



## Continuación y límites



Registrar commit/PR F2 al completar análisis. T2.1.6 (conservar progreso al vencer 8 h cuando exista recuperación) depende de F4/F5; recovery no anunciado. p95 LAN <1 s pendiente de hardware F7. No atribuir loopback a LAN física.



F3: APIs oficiales consultadas: DnsServiceRegister asíncrona (DNS_REQUEST_PENDING, interfaz IPv4 específica, registro ligado al proceso), NsdManager y permisos LAN. SDK target/compile 36: no declarar/solicitar ACCESS_LOCAL_NETWORK para target<37 según Android. Min real 24 debe hacerse explícito 29. Implementar canales nativos/ciclo de vida, anuncios no confiables y fallback manual. No alterar firewall ni instalar en dispositivos sin autorización necesaria.



CI observado: PR11 HEAD f4131ad, Ubuntu/APK y Windows SUCCESS (run 49499976652). PR12 HEAD c49378b sin checks porque el filtro original no incluía ramas apiladas; F2 amplía filtro a codex/localdrop-v2-* y su PR deberá verificar la pila. No atribuir CI verde a F1/F2 todavía.



Interrupción: la revisión automática no ejecutó un comando por límite de uso. Tras la instrucción «sigue», el reintento por la misma vía de aprobación se ejecutó; no se eludió el control.



### Corrección de CI observada el 15/12/2026



El run 49578763487 del commit 38ae21e pasó Windows y 51 pruebas en Ubuntu, pero falló las dos comparaciones de píxeles de referencias creadas en Windows (360: 1,98 % de píxeles diferentes). `ci-failed.txt` conserva el log. Las referencias se comparan ahora en el job Windows con el SDK fijado; diseño, teclado y semántica continúan ejecutándose también en Ubuntu. No se aumenta la tolerancia ni se regeneran imágenes para ocultar diferencias. `visual-windows.txt` registra la comparación local.
