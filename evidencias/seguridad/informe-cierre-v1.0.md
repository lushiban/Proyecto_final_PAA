# LocalDrop — Cierre documental de seguridad v1.0

Fecha de ratificación humana y cierre de diseño: 07/12/2026. Rama `planificacion_de_proyecto`.

## Resultado y decisión incorporada

SEC-06 queda resuelto documentalmente. Seguridad v1.0 y API v1.1 fijan dos perfiles sobre el mismo listener HTTPS, `localdrop-p/1` para emparejamiento restringido y `localdrop-t/1` para comunicación confiable. Los IDs son ASCII y sensibles a mayúsculas. El cliente ofrece uno, ambos extremos comprueban el resultado efectivo y el canal se cierra si falta, discrepa o queda sin verificar. Se mantienen TLS 1.3 bilateral, pins DER, HTTP/1.1 y el puerto predeterminado 45455. El diseño ratificado concreta SEC-D01, SEC-D05 y SEC-D06. [Ratificación y alternativas](ratificacion-alpn.md) · [RFC 7301](https://www.rfc-editor.org/rfc/rfc7301.html) · [RFC 9846](https://www.rfc-editor.org/rfc/rfc9846.html).

## Contrato, estados y ocultación

`GET /v1/trust/confirm` es la única ruta nueva. En una conexión T, después de comprobar credenciales, confianza persistente local y generación, el cliente envía la petición sin cuerpo y el servidor confirma con `204 No Content`, también sin cuerpo. Se aplica el presupuesto existente de apertura de 5 s hasta validar el resultado T. El aceptante limita su apertura T pendiente a 5 s desde aceptar TCP. El gate se asocia al socket y permanece en memoria. Su repetición válida no altera plazos, confianza persistente, turno ni S/S*. [API §5.3](../../docs/api.md#53-confirmación-mínima-t) · [RFC 9110 §15.3.5](https://www.rfc-editor.org/rfc/rfc9110.html#section-15.3.5) · [RFC 9112 §6.3](https://www.rfc-editor.org/rfc/rfc9112.html#section-6.3).

La máquina local pasa de apertura a handshake, autenticación, T pendiente y T confirmado. El servidor revalida y completa la salida en el socket efectivo. El iniciador solo avanza al validar el 204 completo en ese mismo socket. Pérdida, truncamiento o conexión sustituida impiden usar el gate anterior. Revocación admitida, expiración y cambio de generación invalidan el estado; se conserva el drenaje de efectos ya admitidos y se retira la salida vencida. Completar el pairing deja el canal P con su alcance original. [Seguridad §§6.4–6.6](../../docs/seguridad.md#64-negociación-alpn-y-perfiles-pt).

El diagnóstico general exige visibilidad y devuelve información de conectividad. El gate mínimo permite a un par ya confiable abrir un canal de control aunque el otro equipo esté oculto, sin divulgar visibilidad ni autorizar ofertas nuevas. La comprobación de ruta permite el mando conocido, su consulta atribuible y la reconciliación mínima según el contrato. Cualquiera puede iniciar una conexión de control, incluida una independiente de la carga. El resultado autenticado comunica la decisión del extremo conforme sobre esa conexión. ALPN indica el perfil, y el mecanismo no permite verificar el contenido de la base de datos remota. [Matriz de autorización](matriz-autorizacion-v1.0.md).

## Hallazgos, inventario y documentos

| Estado heredado o actualizado | Hallazgos |
| --- | --- |
| Diseño definido, pendiente de validación técnica | SEC-01, SEC-03, SEC-05, SEC-08, SEC-09, SEC-11, SEC-13 |
| Resuelto normativa y documentalmente | SEC-02, SEC-07 |
| Resuelto documentalmente | SEC-04, **SEC-06**, SEC-10, SEC-14, SEC-15, SEC-16 |
| Riesgo residual expresamente aceptado | SEC-12 |

Se preservaron la [auditoría v0.2](auditoria-v0.2.md), la [candidata v0.3](seguridad-v0.3.md) byte por byte y sus evidencias. El único cambio de estado en la [matriz de cierre](matriz-cierre-v1.0.md) corresponde a SEC-06.

- [Seguridad v1.0](../../docs/seguridad.md) incorpora las guardas, estados por conexión, efectos de revocación, amenazas y ST.
- [API v1.1](../../docs/api.md) pasa de **18 a 19 endpoints**. Se añaden formato, efectos, errores y pérdida del 204, ejemplos HTTP y CT. Los 18 contratos anteriores conservan sus efectos de negocio. [Inventario completo](../api/matriz-endpoints-v1.1.md).
- [Arquitectura v1.2](../../docs/arquitectura.md) sincroniza ConnectionService, PairingService, puerto seguro, adaptadores HTTP, TrustRepository y TransferCoordinator. Se conservan los 13 ADR y se mantiene abierto técnicamente ADR-06.
- [SDD v1.3](../../spec/spec.md) conserva sus 102 IDs y su SHA-256. [BDD](../../spec/escenarios.feature) agrega tres escenarios observables y conserva todos los previos. ALPN y los detalles del socket quedan en CT/ST.
- Se ajustó la precondición del CT-25 y se actualizó la referencia del ST-24. Se añadieron CT-32–38 y ST-34–40; la [trazabilidad](trazabilidad-gate-t.md) recoge los 25 oráculos futuros exigidos.

## Validaciones y reproducción

| Comprobación | Resultado |
| --- | --- |
| Parser y compilador oficiales de Gherkin 43.0.0 / Messages 35.0.0 | 140 → 143 definiciones, 269 → 272 casos, 175 filas de ejemplos. Prefijo BDD idéntico, índice de definiciones originales idéntico y tablas de ejemplos iguales. Sin incidencias de sintaxis, parámetros, etiquetas o nombres compilados duplicados. |
| Mermaid 11.16.0 / jsdom 30.1.2 | 2 diagramas de seguridad, 3 de API, 8 de arquitectura. Los 13 parsean y el control negativo es rechazado. Se revisaron las fronteras P/T, gate, ruta y consentimiento. |
| JSON, manifest y JCS | 17 ejemplos API conservados y validados con las restricciones del verificador existente. Cota calculada de 61 531 B para manifiesto y 61 679 B para oferta. |
| Ejemplos HTTP y trazabilidad | 2 ejemplos de gate con framing de 124 B y 74 B contando CRLF. Tres controles textuales negativos rechazados. 19 rutas iguales en ambas matrices y en el catálogo; 9 decisiones fundamentales de API, 9 de seguridad, 15 amenazas, 38 CT y 40 ST. |
| Transcript histórico | 550, 578 y 847 B. Los tres SHA-256 reproducidos coinciden con el archivo histórico. |
| Herramienta focal | El primer conteo obtuvo 94 al limitarse a filas de tabla. Se añadieron los 8 IDs FL, que están en encabezados, y se confirmó el total de 102. |

Ejecución desde la raíz, con herramientas ya disponibles y Node 24.20.0. Sustituir las variables por las rutas locales de las mismas herramientas. [Resultado reproducible](resultado-validacion-v1.0.json).

```powershell
node evidencias/bdd/validar-gherkin.cjs $paquetesGherkin spec/escenarios.feature spec/spec.md $salidaTemporal
node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON evidencias/api/validar-mermaid.mjs $mermaidCore $jsdom docs/seguridad.md docs/api.md docs/arquitectura.md
node evidencias/api/validar-api.cjs
node evidencias/seguridad/validar-transcript.cjs
node evidencias/seguridad/validar-gate-t.cjs
git --no-optional-locks diff --check
git --no-optional-locks diff --cached --check
```

## Viabilidad y riesgos residuales

Dart documenta configuración y observación de ALPN. Revisar el SDK local mostró que, en la ruta directa, una fábrica personalizada del cliente entrega su socket al transporte sin que la URI HTTPS lo convierta por sí sola en un socket TLS. El adaptador debe demostrar TLS y pinning previos, selección ALPN en ambos roles, una asociación verificable con el socket efectivo pese al pooling, control independiente y soporte del perfil TLS íntegro. Los siete [spikes de ADR-06](spikes-adr06-v1.0.md) conservan la alternativa mantenida o nativa si Dart no demuestra las guardas. [Dart SecurityContext](https://api.dart.dev/dart-io/SecurityContext/setAlpnProtocols.html) · [Dart SecureSocket](https://api.dart.dev/dart-io/SecureSocket/selectedProtocol.html) · [Dart HttpClient](https://api.dart.dev/dart-io/HttpClient/connectionFactory.html).

Siguen pendientes la interoperabilidad física Android–Windows, protección de claves, verificación de release, reservas de control y comportamiento con presión o pérdida. Un par que viola el protocolo y la pérdida asimétrica son riesgos residuales con guardas independientes. Las comprobaciones realizadas son documentales y de fixtures; la aceptación técnica requiere las pruebas del perfil del adaptador.

## Entrega, evidencia e integridad

Los archivos de trabajo modificados son `docs/seguridad.md`, `docs/api.md`, `docs/arquitectura.md`, `spec/escenarios.feature` y `docs/bitacora_ia.md`, esta última mediante un apéndice. Las evidencias nuevas reúnen ratificación, matrices, trazabilidad de oráculos, spikes, copia candidata, verificador, resultado, inventario de API y el [registro de integridad](integridad-v1.0.json). AGENTS, SDD, código, archivos de dependencias y artefactos históricos protegidos conservan sus bytes de partida. El índice sigue vacío de cambios preparados y HEAD sigue en `687411afd95a6419bf50011c4e14a16d3791d9e4`. El árbol de trabajo conserva los cambios que existían al comenzar.

Commit sugerido, para una acción Git autorizada por separado: `docs: cerrar SEC-06 y ratificar seguridad y API`. Conviene seleccionar los cambios del cierre con cuidado porque los documentos modificados ya contenían trabajo sin commit.

## Dictamen

Seguridad de LocalDrop v1.0 ratificada como diseño documental. API v1.1 ratificada como contrato documental. Los perfiles P/T, la negociación ALPN y la confirmación autenticada del gate T quedan definidos. Los 16 hallazgos están resueltos documentalmente o delimitados como pendientes técnicos legítimos. ADR-06 permanece abierto técnicamente hasta demostrar las garantías obligatorias en Android y Windows.
