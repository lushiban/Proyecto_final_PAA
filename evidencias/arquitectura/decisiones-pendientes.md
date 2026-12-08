# Decisiones pendientes de arquitectura v0.4

## Aprobación humana sobre el plazo de recuperación

La SDD mantiene 24 h por suspensión efectiva. El plazo conocido se conserva y la reanudación efectiva es la única situación que puede habilitar un plazo nuevo tras otra suspensión. UTC puede cambiar independientemente del tiempo transcurrido. Android documenta `elapsedRealtime` monotónico desde el arranque e incluyente de suspensión del dispositivo. Windows documenta QPC independiente de UTC y con una base desde arranque. Ninguna de esas lecturas identifica por sí sola el instante de muerte de un proceso. Correlacionar persistencia y reloj monotónico requiere saber que se compara la misma época de arranque. [Android SystemClock](https://developer.android.com/reference/android/os/SystemClock) · [Windows QPC](https://learn.microsoft.com/en-us/windows/win32/sysinfo/acquiring-high-resolution-time-stamps)

| Opción | Consecuencia |
| --- | --- |
| Propuesta conservadora. Acotar el corte con la última evidencia local fiable de actividad y usar el extremo temprano cuando no pueda conocerse con precisión. | Reduce el riesgo de extender la autorización. Puede acortar el plazo observable hasta el intervalo no observado. Requiere aprobación humana. |
| Obtener evidencia adicional. Vincular un evento confiable de sistema o del par autenticado y conservar el caso indeterminado mientras falte evidencia. | Puede recuperar precisión. Puede demorar o impedir temporalmente la reanudación en modo offline. Requiere valorar disponibilidad y aprobar el tratamiento observable de la incertidumbre. |
| Usar la reapertura como instante de suspensión. | Puede ampliar el plazo. Se descarta por RN-16. |

Ensayos pendientes: mismo arranque tras muerte del proceso, reinicio total, ajuste del reloj hacia atrás o adelante, discrepancia entre pares, espera en cola que cruza las 24 h y reanudación efectiva seguida de otra suspensión.

## Investigaciones y selecciones técnicas

| Tema | Evidencia de salida |
| --- | --- |
| ADR-06, autenticación bilateral | Par autenticado antes de bytes sensibles en ambos roles y sistemas, identidad estable tras cambio de IP, revocación, claves protegidas y release sin banco. |
| ADR-09, reserva y durabilidad | Confirmar PRAGMA y SQLite efectivo. Demostrar con inyección de fallos que una reserva útil para el cierre permite registrar checkpoint, cancelación y resultado bajo presión de espacio. |
| ADR-10/11, destinos de publicación | Probar referencia inequívoca del objeto propio, staging privado/pendiente, verificación, publicación sin reemplazo y reconciliación idempotente por destino. |
| ADR-07/12, composición y plataformas | Determinar la primitiva de instancia primaria, después fijar mínimo Android 29 y Windows x64. Verificar permisos, lifecycle, plugins y artefactos. |

## Contratos delegados

- **API**. Superficies según disponibilidad, políticas de endpoint, versión, límites, formato de manifiesto y bloques, ACK, resultado conocido de aceptación, consulta de confirmación tras pérdida, petición desde receptor, errores y retención de evidencia.
- **Seguridad**. Bootstrap bilateral, prueba de posesión, selección del backend TLS, protección de claves, vigencia y revocación, política temporal aprobada, autorización de control y cuerpo, aislamiento del banco y pruebas de release.
- **Planificación técnica**. Orden de validación, ajustes de plataforma y suites para pruebas intercaladas, I/O, pérdida de energía si se amplía la garantía e interoperabilidad real.

La autorización humana entregada habilita esta edición documental. La aprobación de v0.4 y la política temporal indeterminada quedan pendientes.

## Actualización v0.5 · 07-12-2026

La decisión humana posterior ratificó **política D** para ARQ-07, heartbeat persistente y referencia conservadora ante cierre abrupto. La tabla anterior se conserva como historial de deliberación v0.4. El intervalo inicial de 30 s permanece candidato, sujeto a evidencia. Usar la reapertura como origen de vigencia sigue descartado. Obtener evidencia fiable adicional puede ayudar a comprobar el plazo local.

Las dos decisiones funcionales que requieren aprobación son el vencimiento estimado que puede acortar las 24 h observadas desde el cierre real y la retención privada con vigencia indeterminada que puede prolongar la conservación física. Ambos textos están en la [propuesta SDD](arq-07-propuesta-sdd.md). Los [14 escenarios](arq-07-escenarios-propuestos.feature) se mantienen separados.

La [revisión focalizada](arq-07-cierre-v0.5.md) registra condiciones del MVP para ARQ-01, ARQ-08, ARQ-14 y ADR-06. El cambio a v1.0 requiere resolución explícita de las excepciones normativas, sincronización de SDD/BDD y ratificación humana.

## Actualización v1.0 · 07-12-2026

El responsable aprobó ambas excepciones normativas. La SDD v1.1 y el BDD actualizado las incorporan. Las alternativas y solicitudes de aprobación temporal previas quedan como historial. La variante ratificada usa el reloj civil local en UTC y comprobaciones básicas, sin reconstrucción monotónica entre reinicios. La retención indeterminada se contabiliza en las cuotas, admite cancelación y carece de autorización de continuación.

Quedan abiertos ARQ-01, ARQ-08, ARQ-14, ADR-06, pruebas de heartbeat y reloj, mediciones de rendimiento y memoria y validación física Android–Windows. La [evidencia de cierre](cierre-v1.0.md) fija su verificación y condiciones de aceptación.
