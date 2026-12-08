# Trazabilidad focal de SEC-06

SDD v1.3 conserva sus 102 identificadores. El gate concreta RF-06 y RNF-07, la restricción de RF-02 y la cancelación de RF-14; la autorización posterior conserva RF-09, RF-26 y los controles del lote. RNF-11 y RNF-12 siguen siendo requisitos de arquitectura y proceso con cobertura en sus respectivas evidencias, sin necesidad de nuevos escenarios de conducta API. Se preservan las 140 definiciones BDD previas.

| SDD | Conducta BDD | Arquitectura v1.2 | API y seguridad | Oráculos |
| --- | --- | --- | --- | --- |
| RF-06, RF-09, RNF-07, AC-03 | [El emisor espera a comprobar la confianza del otro equipo](../../spec/escenarios.feature#L1560) y «Resolver el resultado local de emparejamiento» | §§4, 6.3–6.6 y ADR-06 | API §§3.1, 5.1–5.3; seguridad §§6–7; TH-02/03/05/11/15 | CT-32–34, CT-37; ST-34–37 |
| RF-02, RF-06, RF-14, AC-06 | [Un equipo oculto recibe una cancelación conocida después de reconectar](../../spec/escenarios.feature#L1568) y «La cuota de anticipados no consume la reserva de cancelaciones conocidas» | §§6.5–6.6, 8.1 y ADR-06 | API §§5.3, 10.1 y 14; seguridad §§6.6, 9, 11; TH-08/11 | CT-24, CT-35/38; ST-24/38/40 |
| RF-06, RF-07, RF-26, RNF-07, AC-12/20 | [Una conexión nueva exige volver a comprobar confianza](../../spec/escenarios.feature#L1576) y «Retirar el alcance de una credencial que deja de ser vigente» | §§6.6, 8.4 y ADR-06 | API §§5.3, 7, 11–12; seguridad §§6.5–6.6, 8–9; TH-03/05/09/15 | CT-25/34/36/37; ST-27/37/39 |
| RF-12, RF-14, RF-25, RNF-03/07, AC-06/17 | Escenarios previos de control, cancelación y pausa durante transferencia | §§6.6, 8.1 y ADR-06 | API §§5.3, 10, 13–14; seguridad §§6.6, 11; TH-08/09 | CT-11/16/38; ST-29/40 |

## Oráculos de integración y contrato

Los siguientes oráculos especifican comprobaciones para una fase posterior.

| Nº | Condición y resultado exigido | CT / ST |
| --- | --- | --- |
| 1 | Oferta exclusiva de `localdrop-p/1`, TLS/OOB válidos: se habilita P restringido. | 32 / 34 |
| 2 | Oferta exclusiva de `localdrop-t/1` con TLS y guardas válidas: T pendiente hasta completar 204. | 32 / 34 |
| 3 | ALPN ausente: cierre sin HTTP. | 32 / 35 |
| 4 | ALPN desconocido o no verificable: cierre sin HTTP. | 32 / 35 |
| 5 | ALPN diferente del solicitado: cierre. | 32 / 35 |
| 6 | Fallback a perfil P o HTTP genérico: se rechaza. | 32 / 35 |
| 7 | Sin certificado cliente: cierre anterior a HTTP. | 32 / 35 |
| 8 | Pin incorrecto aunque la biblioteca confíe en la hoja: cierre anterior a HTTP. | 32 / 35 |
| 9 | P pide una ruta T: se deniega sin negocio. | 37 / 36 |
| 10 | T pendiente adelanta manifiesto junto con el gate o sin él: cierre sin entregar cuerpo. | 33 / 36 |
| 11 | 204 completo y conforme: confirma solo el socket vigente, sin turno ni S. | 33 / 34 |
| 12 | Respuesta perdida: I cierra sin enviar datos sensibles aunque R haya completado la salida. | 34 / 37 |
| 13 | Cabeceras truncadas o respuesta discrepante: I cierra sin confirmar T. | 34 / 37 |
| 14 | Resultado de otro socket: se rechaza como evidencia de esta conexión. | 34 / 37 |
| 15 | Pool reemplaza socket: nuevo handshake, ALPN, guardas y gate antes de HTTP sensible. | 34 / 37 |
| 16 | Oculto con par confiable: gate y mando conocido permitido en ambos sentidos, incluida reconexión. | 24/35 / 38 |
| 17 | Oculto después del gate: oferta nueva rechazada, al igual que nueva continuación y diagnóstico general. | 35 / 38 |
| 18 | Par no emparejado solicita confirmar: cierre previo a HTTP. | 35 / 35 |
| 19 | Expira credencial tras confirmar: sin efectos nuevos ni salidas vencidas, conserva confirmados. | 36 / 39 |
| 20 | Revocación admitida tras confirmar: invalida; RF-07 sigue bloqueando revocación voluntaria con el mismo par activo. | 36 / 39 |
| 21 | Cambio de generación: retiro del canal y permisos afectados. | 36 / 39 |
| 22 | Reinicio: no se restaura gate. | 36 / 39 |
| 23 | Consentimientos y commits de pairing completos: el socket P sigue siendo P. | 37 / 36 |
| 24 | T confirmado sin S: se rechaza el contenido. | 37 / 36 |
| 25 | PUT ocupado: control independiente con su propio gate y guardas 8/4; pendiente a 5 s libera cupo. | 11/38 / 40 |

[Matriz final de rutas](matriz-autorizacion-v1.0.md) · [Spikes](spikes-adr06-v1.0.md) · [Trazabilidad BDD previa](../bdd/).
