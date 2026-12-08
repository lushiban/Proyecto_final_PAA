# Trazabilidad de oráculos CT

Son oráculos de contrato para automatización posterior. Los fixtures, cálculos y parsers ejecutados figuran en resultado-validacion-v0.4.json.

| CT y línea API | SDD | BDD, líneas | Hallazgos | Oráculo |
| --- | --- | --- | --- | --- |
| CT-10 · 711 | RF-26, RN-18, AC-12 | 1055, 1079 | API-02, API-03, API-12 | Reconciliar evidencia con nuevo consentimiento, sin carga ni nueva ventana |
| CT-11 · 712 | RF-25, AC-17 | 832, 863 | API-06, API-07 | Cerrar admisión y resolver efectos; turno libre después de drenaje |
| CT-12 · 713 | RF-02, RF-14, AC-06 | 59, 1369, 1387 | API-04, API-05 | Marcador durable; ninguna reactivación; limpieza propia y remota al conocerlo |
| CT-13 · 714 | RN-16, AC-21, AC-22 | 1300, 1314, 1322 | API-03 | Bloqueo y retención bajo cuotas; mismo vencimiento, cancelación disponible |
| CT-14 · 715 | RF-23, RN-14, AC-15 | 172, 202 | API-11 | Generador rechaza; no autoriza por sí solo |
| CT-15 · 716 | RNF-08, RF-27 | 560, 883 | API-09 | Rechazar/cerrar sin ACK durable; distinguir transporte de integridad comprobada |
| CT-16 · 717 | RN-04, RF-25 | 731, 804, 832 | API-06, API-09 | Rechazar sin segundo efecto; control autorizado sigue disponible |
| CT-17 · 718 | RF-07, RF-26, AC-20 | 261, 272, 948 | API-03, API-08 | Sin carga ni acceso a recibos detallados por permiso antiguo |
| CT-18 · 719 | RF-19, RN-18 | 1411, 1428, 1472 | API-05, API-08 | No duplicar lote ni eliminar marcador necesario |
| CT-19 · 720 | RF-11, RN-03 | 411, 804 | API-08 | Aislar por identidad/rol/digest; ningún control afecta al otro |
| CT-20 · 721 | RF-26, RNF-06 | 348, 1063 | API-02, API-07 | Preparar fuentes inequívocamente pendientes antes del consentimiento, verificar/confirmar estabilidad tras recibos, nunca reabrir fuente confirmada; si fuente pendiente inválida, bloquear ready. |
| CT-21 · 722 | RF-08, RF-16, RN-05, AC-07 | 569, 601 | API-01 | Admitir nombres válidos hasta límite, conservar Unicode, destino seguro y oferta compacta bajo topes. |
| CT-22 · 723 | RF-14, AC-06 | 1428 | API-05 | Si commit de barrera primero, 410 sin diálogo. Si admisión primero, cerrar o invalidar conforme al orden durable. Emisor cancelado no carga. |
| CT-23 · 724 | RF-14, RF-19, RNF-10 | 1428, 1472 | API-05, API-08 | 500/resultado desconocido o 409 MARKER_QUOTA, cancelación local intacta, barreras durables sobreviven. |
| CT-24 · 725 | RF-02, RF-14, AC-06 | 59 | API-04 | Resolver cancelación mínima antes de NOT_VISIBLE. Bloquear solicitudes nuevas y alcance público. |
| CT-25 · 726 | RF-07, RF-16, RN-18 | 261, 1079 | API-03 | Otro HTTPS autenticado conserva solo el alcance lógico vigente. Invalidación o expiración retiran acceso detallado. |
| CT-26 · 727 | RF-26, RN-16, RN-18, AC-12 | 1079, 1101 | API-02, API-03 | Solo lectura manual autorizada en vigencia de ambos. El terminal R no se reabre ni se carga; no extender RN-16. |
| CT-27 · 728 | RF-15, RF-25, RF-27 | 832, 911 | API-06, API-08 | A lo sumo un efecto nuevo, sin modificar prefijo por duplicado ni emitir ACK no autorizado. |
| CT-28 · 729 | RF-14, RF-16, AC-06, AC-14 | 1395, 1402 | API-05, API-06 | Resolver journal y confirmar solo el efecto ya admitido y durable. Preservar los archivos confirmados. |
| CT-29 · 730 | RF-11, RF-17, RNF-06 | 389, 444, 1029 | API-07 | El sondeo en vuelo no es ausencia; desarmar al aceptar. El plazo duro cae al alcanzarlo. Sondeos no prolongan vigencia. |
| CT-30 · 731 | RF-11, RF-16, RF-17, RN-10, RN-18 | 381, 1079, 1101 | API-12, API-14 | Estado conocido en 200, mutación inelegible Problem Details, 404 uniforme y recibo inmutable. |
| CT-31 · 732 | RF-13, RF-18, RF-22 | 704, 713 | API-13 | Rangos repetidos por rol, cobertura única por unión, ajuste al durable y reinicio con medición desconocida si falta evidencia. |
| CT-01 · 702 | RF-24, AC-13 | 786, 804 | API-08 | 409 PEER_BUSY; sin turno remoto, diálogo, datos ni salto FIFO |
| CT-02 · 703 | RF-11, RN-03 | 371, 411 | API-08 | Un solo consentimiento; cuerpo distinto 409 |
| CT-03 · 704 | RF-06, RF-11, AC-03, AC-05 | 240, 444, 1021 | API-06, API-09 | Rechazo antes de consumir contenido sensible |
| CT-04 · 705 | RF-26, RF-27, AC-19 | 428, 1273 | API-02, API-03, API-07 | Sin carga; contacto manual, evidencia mínima y nuevo consentimiento si vigencia comprobable |
| CT-05 · 706 | AC-11, AC-14 | 492, 664 | API-06 | 0/1/1/2/250 bloques; último tamaño real; finish obligatorio |
| CT-06 · 707 | RF-15, RF-27, AC-20 | 560, 911 | API-06, API-09 | No escribir fuera de prefijo; conflicto o error de integridad; invalidar cuando corresponda |
| CT-07 · 708 | RF-27, AC-19 | 883, 891 | API-06 | No ACK durable; resolver evidencia previa, nunca declarar bytes confirmados |
| CT-08 · 709 | AC-17, AC-19 | 902, 923 | API-06 | Continuación manual; offset receptor validado sin reenvío del bloque |
| CT-09 · 710 | AC-12, AC-14, AC-18 | 625, 1045 | API-06, API-08, API-12 | Un objeto publicado; no comenzar siguiente hasta reconciliar |
