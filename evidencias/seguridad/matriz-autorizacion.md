# Autorización de los 18 endpoints

P exige pins OOB y TLS bilateral. T exige gate del mismo socket, credenciales vigentes y versión local de confianza. S agrega consentimiento, fases, lote, digest y generación. S* es solo lectura atribuible. Para toda ruta, revocación o expiración retira autoridad de salida y efectos no cruzados. Una petición de otro actor obtiene respuesta indistinguible de recurso desconocido. Para las entradas y errores exactos consultar [API §§5.2, 7 y 14](../../docs/api.md). Los mandos conocidos constituyen la excepción de visibilidad, bajo gate T. Conexión reutilizada exige las mismas guardas.

| Ruta | Actor y mínimo | Fase, alcance y entrada relevante | Salida y efecto |
| --- | --- | --- | --- |
| `GET /v1/contact` | Par → equipo P/T | Candidato OOB o par confiable. Visible para nuevo contacto. | Versión, ID, nombre, plataforma, huella. Sin confianza ni permiso nuevos. |
| `POST /v1/contact/qr-check` | Lector → generador P/T | Credencial y endpoint del QR, `qrId` y registro visible vigente `<120 s`. | Resultado de comprobación e identidad pública. Sin extender vigencia. |
| `POST /v1/pairings` | Iniciador P | UUID, ambos pins, contacto tipado vigente y R visible. | Desafío y monitor. Sin permiso de transferencia. |
| `GET /v1/pairings/{pairingId}` | Iniciador original P o residual | Ambos pins, intento atribuible y plazo original. | Estado tipado; no renueva. |
| `POST /v1/pairings/{pairingId}/proof` | Iniciador P | Digest, actor, decisión definitiva y fase. Residual solo para repetición equivalente. | Estado atribuible; commit local R tras ambas decisiones. |
| `GET /v1/diagnostics/connectivity` | Par T | Visible, confianza persistente vigente y socket comprobado. | Sonda general opcional, sin actuar como gate universal. |
| `POST /v1/batches/{b}/offers` | E → R T | `b`, digest y manifiesto concordantes, intento elegible, visible, turno y reserva. | Estado de oferta o intento. Diálogo y eventual consentimiento separados. |
| `POST /v1/batches/{b}/resumptions` | E → R T en conexión nueva | Mismo par y manifiesto, FIFO manual, vigencias locales, turno y registro original. Oculto bloquea admisión nueva. | Validación o estado del intento. Marcador de cancelación atribuible puede prevalecer. |
| `GET /v1/batches/{b}/attempts/{a}` | E original T | Par, `b/a` y actor; sesión, fase y generación comprobadas antes de emitir detalles. | Estado mínimo o, tras consentimiento, sesión y prefijo autorizado. |
| `POST /v1/batches/{b}/attempts/{a}/ready` | E → R S | `b/a/s`, digest, fuentes pendientes verificadas, vigencia, turno y fase `accepted`. | Habilita `start` o devuelve conciliación de solo recibos autorizada. |
| `PUT /v1/batches/{b}/sessions/{s}/files/{f}/start` | E → R S | `b/s/f`, digest, generación, `ready`, archivo actual y recibo anterior cuando aplica. | Estado durable y offset. Inicia una vez, incluso vacío. |
| `PUT /v1/batches/{b}/sessions/{s}/files/{f}/blocks/{i}` | E → R S | Misma operación, archivo iniciado, índice, offset, longitud, hash y generación vigentes. | ACK solo tras verificación, escritura, sincronización, commit y permiso de salida. |
| `PUT /v1/batches/{b}/sessions/{s}/files/{f}/finish` | E → R S | Archivo iniciado, offset durable completo, efecto previo atribuible o fase válida. | Monitor de verificación o recibo. Journal y publicación sin segundo efecto. |
| `GET /v1/batches/{b}/sessions/{s}/files/{f}/receipt` | E → R S o S* | Mismo intento, par, archivo y generación. S* solo para recibos confirmados del alcance terminal original. | Estado autorizado o recibo. Sin efectos ni prórroga. |
| `POST /v1/batches/{b}/controls` | E ↔ R T para cancelar, S para pausar | `commandId`, digest, actor y sesión cuando corresponde. Cancelación conocida permitida oculto. Anticipada solo E → R visible y con cupo. | Resultado atribuible o drenaje. Puede cerrar admisión, pausar o cancelar. |
| `GET /v1/batches/{b}/controls/{commandId}` | Actor original T | `b`, mando y cabecera de digest. Oculto admite resultado de cancelación conocida. | Estado mínimo del mando. Sin efecto nuevo. |
| `POST /v1/batches/{b}/resume-requests` | R → E T | Lote original suspendido, digest y vigencia. Admisión visible, salvo rechazo mediante marcador conocido. | Presenta petición humana. Sin encolar ni transferir. |
| `POST /v1/batches/{b}/reconcile` | E ↔ R T | Lote y digest conocidos, actor atribuible. Oculto admite conciliación mínima de cancelación conocida. | Estado, razón y aceptación previa cuando se conoce. Sin recibos, offset ni permiso de contenido. |
