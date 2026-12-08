# Amenazas y oráculos

Los ST numerados en seguridad son pruebas futuras.

| TH | Activo, actor y precondición | Frontera/superficie | Prevención/oráculo base | Detección, evidencia y residual | SDD y ST nuevo complementario |
| --- | --- | --- | --- | --- | --- |
| TH-01 | Presencia/identidad, intruso LAN o QR no autenticado | D y P | D no autoriza; verificar endpoint, pin OOB y vigencia QR; ST-01/02. | Registro intacto frente a candidato; engaño social residual | RF-03/06/23 · ST-25 |
| TH-02 | Claves y primer contacto, intermediario LAN con par aún no confiable | D/P y handshake | Huella obtenida independientemente, pin previo a HTTP, prueba TLS bilateral, confirmación local; ST-03/04. | Observación de cero HTTP previo; backend no probado | RF-06 RNF-07 · ST-22 |
| TH-03 | Credencial y permiso ante sustitución, caducidad o revocación | P/T/S* | Identidad lógica + pin exacto, TLS 1.3, guardas de confianza; ST-05/06. | Rechazo previo a HTTP y salida, caso de IP legítima | RF-07/26 · ST-23/27 |
| TH-04 | Clave privada ante copia/restauración o proceso local | Keystore/DPAPI | Protección por plataforma, exclusión de backup y sin exportación normal; ST-07. | Prueba de arranque, perfil móvil y exclusiones; usuario comprometido residual | RNF-07/10 · ST-28 |
| TH-05 | Decisión, sesión y mando bajo replay de mensaje anterior | P/T/S/S* | Desafíos frescos, transcript, fase, generación, claves idempotentes, sin 0-RTT; ST-08/09. | Mismo hash lógico sin efecto ni prórroga; resultados asimétricos | RF-11/26 RN-03 · ST-25/26 |
| TH-06 | Manifiesto/prefijo; par o corrupción de datos | T/S | JCS, SHA-256, límites, autorización y checkpoint; ST-10. | Sin ACK inválido ni publicación; integridad no implica benignidad | RF-11/15/27 · ST-27 |
| TH-07 | Publicación, nombre hostil o proveedor mutado | SAF/Windows y journal | Destino local, validación y publicación exclusiva; ST-11. | Probar referencias estables, ausencia de reemplazo y destino correcto | RF-16 RN-05/06 · ST-27 |
| TH-08 | Memoria/CPU/disco con presión antes o después de TLS | Socket/TLS/HTTP/almacén | Admisión acotada, presión de retorno, reservas y cancelación; ST-12/13. | Trazas de recursos y mando conocido durante PUT; red saturable | RF-14/25 RNF-08 · ST-29/32 |
| TH-09 | Resultado durable con expiración/revocación/cancelación concurrente | S, coordinador y journal | Coordinador, guardas transaccionales y journal; ST-14. | Trazar barrera, commit y salida; persistencia física pendiente | RF-07/14/16/27 · ST-27 |
| TH-10 | Resultado terminal después de borrar historial o repetir ID | T/SQLite | Marcador durable, clave lógica y barreras tras compactar; ST-15. | Reinicio, colisiones y saturación sin reapertura; cupos persistentes | RF-19 RN-18 · ST-32 |
| TH-11 | Recibos/privacidad con actor fuera de alcance | T/S/S* | T/S/S*, autorización por recurso, errores uniformes, logs mínimos; ST-16. | 404 común y no emisión tardía; medir permisos efectivos | RF-19 RNF-13 · ST-24/27 |
| TH-12 | Vigencia ante incoherencia temporal o reinicio | UTC local y monotónico | RN-16, UTC y bloqueo ante incoherencia detectable; ST-17; riesgo residual aceptado. | Vencimientos fijos y bloqueo detectable; reloj manipulado residual | RN-16/18 RF-26 · ST-27 |
| TH-13 | Artefacto y evidencia con dependencia o agente comprometido | CI/host MCP/Skill | Lockfile, revisión de fuentes, CI, mínimo privilegio y pruebas negativas; ST-18/19. | Oráculo independiente de permisos, conducta e integridad; release inspeccionado | RNF-08/11/12/13 · ST-30/31/33 |
| TH-14 | Archivo íntegro malicioso de un par autorizado | Guardado y apertura local | No ejecución, previsualización activa ni extracción automática; aviso al abrir; ST-20. | Ver ausencia de lanzamiento; riesgo al abrir manualmente | RF-08/16 RN-06 · ST-33 |
| TH-15 | Éxito conocido, caída tras commit o respuesta perdida | Pairing, ACK y recibos | Evidencia por rol, reconciliación autenticada, no éxito falso; ST-21. | Comparar evidencia durable por rol sin fabricar éxito | RF-06/16/26 · ST-26/27 |
