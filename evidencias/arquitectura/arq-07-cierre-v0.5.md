# ARQ-07 · Revisión focalizada de arquitectura v0.5

**Fecha** 07-12-2026\
**Rama** `planificacion_de_proyecto`\
**Estado** candidata a 1.0, con excepciones normativas pendientes.

## Diseño aprobado y alcance

La aprobación humana seleccionó la política D: evidencia durable de actividad con heartbeat y vencimiento conservador ante cierre abrupto. Se combina la estabilidad de una suspensión registrada con un criterio que evita ampliar vigencia cuando la hora de cierre se desconoce. El heartbeat reutiliza el coordinador, el reloj, recuperación y el adaptador transaccional. Se descartó reconstruir la suspensión con la hora de reapertura porque podría ampliar la vigencia. Buscar evidencia confiable adicional de plataforma sigue siendo una opción de verificación.

| Estado temporal | Regla |
| --- | --- |
| Registrada | La suspensión fiable fija su instante y el vencimiento 24 h después. |
| Inferida | La última evidencia local válida y durable fija un límite conservador. El vencimiento se presenta como estimado con aviso de posible reducción. |
| Indeterminada | Una referencia insuficiente o incoherente bloquea continuar. La propuesta conserva temporalmente el prefijo válido bajo las cuotas, permite cancelar y limpia con expiración demostrable u otra causa válida. |

El primer registro se persiste al quedar conocida la aceptación inicial en cada extremo, incluso con offset cero. Una oportunidad de muestreo verifica progreso válido, turno y generación. Un commit de avance puede incluir la evidencia y evitar otra escritura. Un commit fallido mantiene el último dato fiable. Se detiene el heartbeat del contexto suspendido y se rechazan eventos de generaciones antiguas. Una continuación adquiere consentimiento nuevo y conserva el vencimiento hasta acreditar trabajo efectivo. Al reconciliar solo la última confirmación se registra el resultado terminal sin una ventana nueva.

## Contraste con la SDD y el BDD

| Referencia | Coherencia y efecto de la propuesta |
| --- | --- |
| RF-25 | La pausa registrada mantiene su instante, prefijo y resultado. El heartbeat no sustituye una suspensión registrada. |
| RF-26 y FL-08 | Se conservan acción manual, turno, identidades, consentimiento nuevo, fuente y checkpoint, con verificación de la vigencia propia en ambos extremos. Con vigencia indeterminada se bloquea continuar. |
| RF-27 y RNF-14 | Se conserva el prefijo privado, el checkpoint y su validación. La evidencia temporal no acredita bytes. Estimación y retención indeterminada necesitan una excepción normativa. |
| RN-16 y RNF-06 | Solo tras reanudación efectiva acreditada y otra suspensión se abre un plazo nuevo. Se preservan plazos de conexión, espera y el transcurso del plazo original. Los 30 s del heartbeat son candidatos y no reemplazan el plazo de inactividad. |
| RNF-09 y RNF-10 | Se persisten el vencimiento fijado y su evidencia, y la vista presenta exactitud, estimación o incertidumbre. El aviso para una estimación se propone como requisito observable. |
| AC-21 y AC-22 | Los fixtures vigentes conservan su sentido para suspensión fiable. Se amplía la propuesta con casos de reloj o cierre inciertos. La FIFO y las cuotas aprobadas se mantienen, incluida la contabilización de los parciales retenidos. |

La [propuesta normativa](arq-07-propuesta-sdd.md) contiene el texto anterior y el propuesto por sección. Los [14 escenarios](arq-07-escenarios-propuestos.feature) emplean relojes y datos sintéticos y quedan fuera del BDD vigente.

## Validación

- Mermaid 11.16.0 con jsdom 26.1.0 y Node.js 24.20.0 aceptó **8/8**. El control negativo obtuvo un error de sintaxis. [Salida reproducible](resultado-validacion-v0.5.json)
- Revisión semántica de los ocho bloques. Topología, capas y confianza mantuvieron la relación entre red, credenciales y consentimiento. Componentes ahora muestran el reloj y escritura transaccional. La transferencia registra evidencia inicial desde offset cero. La recuperación comprueba vigencia local en ambos extremos y conserva el camino sin carga. El ER vincula la evidencia causal con el contexto. El diagrama de estados usa las mismas transiciones de la SDD y condiciona la continuación a vigencia comprobable.
- Un chequeo auxiliar cotejó **33 transiciones** entre estados nombrados con la tabla de los **16 estados** de SDD §9.1, con cero diferencias en sus pares origen–destino. Las entradas y salidas del gráfico y las condiciones de los arcos se revisaron por separado. En el primer chequeo se dividió la anotación de `Verificando → NoConfirmada` por una coma interna. Al excluir los paréntesis antes de separar destinos, el falso positivo desapareció.
- **102 identificadores**, cero diferencias con las matrices vigentes, **121 definiciones y 216 casos BDD** corroborados contra la auditoría archivada. Los 14 escenarios propuestos pasaron verificación estructural de nombres, etiquetas y orden de pasos. Su compilación oficial y ejecución quedan pendientes.
- Cotas conservadas para bloques de 2 MiB: **250 por archivo de 500 MiB**, **521 por lote de hasta 1 GiB y diez archivos**. Se conservaron los límites de contexto y parciales. La comprobación independiente de las fórmulas temporales dio D2 a las 10:00:00 UTC para una suspensión fiable D1 a las 10:00:00, y D2 a las 10:00:30 UTC para última evidencia fiable D1 a las 10:00:30. Son cálculos de fixtures, sin medición experimental.
- Se conservaron los doce ADR ratificados y ADR-06 parcial. Se revisaron los 15 hallazgos. [Matriz de cierre](matriz-cierre.md)

## Investigación y pruebas futuras

| Pendiente | Riesgo | Investigación necesaria y prueba | Evidencia esperada y aceptación del MVP | Responsable |
| --- | --- | --- | --- | --- |
| ARQ-01 | Duplicar, sobrescribir o atribuir mal un archivo tras fallo de publicación. | Identidad durable y escritura exclusiva por destino. Inyectar falla al reservar, entre visibilidad y commit y durante cancelación. | Matriz por plataforma y destino. Evidencia verificable de identidad, archivo íntegro único y reconciliación sin reemplazo. Un destino sin esa evidencia queda fuera de los destinos admitidos. | Adaptadores de almacenamiento, planificación de pruebas e integración. |
| ARQ-08 | Quedar sin capacidad para persistir cancelación, checkpoint o resultado. | Comparar reserva de cierre y márgenes reales de SQLite/WAL. Agotar espacio con operaciones y staging en curso, incluida presión sobre heartbeat. | Trazas de commit/reapertura y cuotas. El sistema conserva estados y prefijos válidos, evita ACK prematuros y no libera espacio borrando recuperaciones ajenas. | Persistencia y almacenamiento, planificación técnica e integración. |
| ARQ-14 | SDK o plugin incompatible con el mínimo ratificado. | Fijar minSdk 29, decidir targetSdk aparte y verificar plugins, permisos y Windows x64. Probar flujo cruzado con los artefactos reales. | Manifiesto, arquitectura del ejecutable y resultados Android API 29 / Windows 11 x64. Flujo bidireccional y offline bajo el alcance de la SDD. | Configuración de plataforma e integración. |
| ADR-06 | Exponer datos sensibles antes de verificar la identidad bilateral o perder control sobre claves. | Investigar backend TLS, bootstrap, identidad persistente y custodia de claves. Probar ausencia, discrepancia, revocación, cambio de IP y release sin banco de ensayo. | Evidencia de autenticación previa a bytes sensibles en ambas direcciones, claves protegidas y artefacto de producción aislado del banco. | Diseño de seguridad y validación de transporte antes de integrar y distribuir. |
| Cadencia y reloj | Precisión incierta, escrituras extra, consumo y comportamientos distintos por plataforma. | Comparar cadencias y reutilización de checkpoints con reloj controlado. Probar pérdida de commits, disco lleno, sueño, reinicio de app/dispositivo, saltos civiles, cambio de zona horaria y discrepancia entre pares. | Distribución medida de intervalos durables, coste de commits y latencia, rendimiento y energía en ambos sistemas. Elegir intervalo basado en resultados y comprobar los casos aceptados de fecha exacta, estimada e indeterminada. | Planificación de investigación y pruebas de Android/Windows. |

Dart documenta tiempo transcurrido con Stopwatch y representación UTC con DateTime. Android documenta tiempo transcurrido desde arranque, incluido sueño, y un reloj civil ajustable. Windows distingue QPC de tiempo civil UTC. La comparabilidad en el mismo arranque requiere demostrar la época desde el adaptador. Un reinicio total cierra esa comparación. [Dart Stopwatch](https://api.dart.dev/dart-core/Stopwatch-class.html) · [DateTime.toUtc](https://api.dart.dev/dart-core/DateTime/toUtc.html) · [Android SystemClock](https://developer.android.com/reference/android/os/SystemClock) · [Windows QPC](https://learn.microsoft.com/en-us/windows/win32/sysinfo/acquiring-high-resolution-time-stamps) · [Windows tiempo civil](https://learn.microsoft.com/en-us/windows/win32/api/sysinfoapi/nf-sysinfoapi-getsystemtimepreciseasfiletime)

## Paso a 1.0

1. Resolver expresamente el plazo estimado y la retención con tiempo indeterminado. Si alguna se rechaza, revisar la parte correspondiente de la política antes de ratificar.
2. Tras autorización, aplicar las aclaraciones aceptadas en SDD/BDD y volver a comprobar su trazabilidad con el diseño.
3. Registrar ratificación humana y promover la versión. Mantener los pendientes técnicos con sus condiciones de aceptación del MVP.

La v0.5 queda como candidata. La validación actual fue documental. El cambio de versión no acreditará implementación, seguridad, rendimiento ni durabilidad.

En la comprobación final apareció un cambio concurrente en `AGENTS.md`, ajeno a esta corrección y conservado. La SDD, el BDD, la propuesta y los informes previos conservaron sus hashes.
