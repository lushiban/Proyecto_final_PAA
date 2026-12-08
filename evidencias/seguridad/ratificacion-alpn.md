# Ratificación humana del gate P/T

El encargo del 07/12/2026 registra esta decisión expresa del usuario:

> ALPN con localdrop-p/1 y localdrop-t/1 en el mismo endpoint HTTPS, más confirmación autenticada del gate T vinculada a la misma conexión antes de datos sensibles. Rechazar ALPN ausente, desconocido o discrepante, sin fallback. Autorizar el diseño de un intercambio mínimo no sensible para confirmar T, justificando su contrato y conservando la política de ocultación.

La decisión concreta SEC-D01, SEC-D05 y SEC-D06. Se documenta una única ruta, `GET /v1/trust/confirm`, en el listener existente y con respuesta 204. El inventario pasa de 18 a 19. El puerto, HTTPS, mTLS, framing HTTP/1.1, ALPN exactos y política de ocultación conservan la ratificación.

| Alternativa evaluada | Resultado |
| --- | --- |
| Contextos TLS locales | Permiten elegir validadores, pero no acreditan el reconocimiento remoto de confianza. |
| Solo ALPN | Vincula el perfil al handshake. La selección precede al fin de la autenticación del cliente y tampoco acredita por sí sola el estado de confianza de aplicación. |
| Usar GET de diagnóstico | Cambiaría su significado y revelaría campos de conectividad o impediría controles al ocultarse. |
| Usar contacto o confirmación P | Contacto devuelve identidad y atributos públicos; pairing decide confianza con alcance y ventanas propios. Reutilizarlos confundiría P con T. |
| ALPN más GET mínimo de T | El iniciador verifica su confianza local antes de la petición y recibe afirmación del servidor autenticado en el mismo socket. No requiere metadatos de negocio ni credencial transmisible. |

La prueba acredita el comportamiento observable de un par conforme. No certifica el estado de su almacenamiento interno. [Opciones de la candidata v0.3](decisiones-pendientes.md) · [Contrato HTTP y máquina de estados](../../docs/api.md#53-confirmación-mínima-t) · [Seguridad §§6.4–6.6](../../docs/seguridad.md#64-negociación-alpn-y-perfiles-pt).
