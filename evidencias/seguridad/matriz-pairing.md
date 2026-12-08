# Rutas P

Todas requieren TLS bilateral con pins OOB, actor y rol comprobados, ventana P original de 120 s y HTTP/1.1. Los esquemas, tipos, campos, cabeceras, límite 16 KiB y catálogo están en [API §5.2](../../docs/api.md#52-pairing-en-p).

| Ruta | Actor, entrada y guardas | Salida y efecto | Pérdida, repetición y reinicio |
| --- | --- | --- | --- |
| POST /v1/pairings | Iniciador, UUID, roles, pins, nonce y contexto susceptible de ligarse | 202 con Location, nonce R, digest y pending. Sin confianza nueva. | Repetición dentro de ámbito conserva desafío y monitor; conflicto 409. Reinicio no restaura intento. |
| GET /v1/pairings/{pairingId} | Iniciador original P o residual, sin cuerpo | 200 estado tipado y razón. Confirmed atestigua commit local R y dos decisiones conocidas por R. | 404 ajeno/desconocido. No renueva. Si expira P se pierde alcance. |
| POST /v1/pairings/{pairingId}/proof | Iniciador del intento, digest, decisión y fase | 200 estado y razón. Commit de R solo tras dos decisiones positivas. | Repetición residual equivalente solo consulta. 409 incompatible. Pérdida deja incertidumbre. |

[Fixtures](transcript-fixtures.json).
