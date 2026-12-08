# Pendientes de seguridad, implementación e investigación

| Responsable | Riesgo y pendiente | Criterio observable y evidencia esperada |
| --- | --- | --- |
| Seguridad, ADR-06 | Bootstrap P, contrato criptográfico de pairing, confianza bilateral, prueba de posesión, transcript, anti-replay y huella | Rechazar identidad ausente, falsa o revocada antes de leer/escribir manifiesto; transcript liga actor, rol y tentativa. Esquemas reservados y pruebas aisladas. |
| Seguridad, ADR-06 | Identidad con IP cambiante, certificados y claves, cambio de confianza y revocación de canales, vínculo QR | Mismo par verificado en nuevo endpoint con credencial válida; cambio inesperado bloquea; revocar corta el alcance permitido; QR cruzado, vencido y con huella distinta falla. Informe en Android/Windows. |
| Seguridad y release | Privacidad de metadatos y exclusión del banco TLS provisional | Inspección de artefactos, grafo y dependencias; únicamente material público en P, sin cuerpos sensibles ni rutas en logs; no hay adaptador de ensayo en release. |
| Transporte | Framing y límites previos a parseo, backpressure y capacidad de control reservada | Medir memoria/buffers, rechazar entradas incompletas y abrir control autenticado mientras se frena PUT. Registrar recursos en 8/4 conexiones. |
| Descubrimiento | Interfaz UDP, múltiples NIC, colisiones, cambios y saturación | Endpoint ligado a interfaz real, desaparición a 15 s, detección objetivo 10 s en LAN compatible, sin afirmar cobertura de 128. Probar fallback manual y QR sin Internet. |
| QR y plataformas | Lectura/generación offline y reconocimiento a TTL exacto | Cámara por Android, importación por ambas, controles de imagen y binarios offline, cambio de IP e identidad. |
| Temporización | Presión de hilos/disco, validación de fuente 500 MiB, límites de cabeceras, I/O y cierre pendientes de cuantificar | Trazas con reloj controlable, sondeo en vuelo, transiciones 5/30/60 s y tamaños límite. Documentar ajuste humano si los eventos o valores ratificados cambian. |
| Persistencia, ARQ-01 | Publicación exclusiva y atribución durable Windows/Android | Cortar en cada estado del journal; una publicación, ausencia de reemplazo y recibo durable atribuible. |
| Persistencia, ARQ-08 | Reservas, disco lleno, marcadores, evidencia indeterminada y compactación | Llenar presupuesto, preservar barreras, restaurar tras reinicio, impedir replay y no duplicar contabilidad. Medir coste físico y comprobar que la capacidad de controles conocidos queda separada. Cualquier compactación que modifique garantías se eleva a decisión humana. |
| Persistencia, política D | SQLite WAL/FULL, heartbeat candidato, reloj y commit del último recibo | Cortes tras flush/commit/ACK y alrededor de commit terminal; vencimiento fijo, retención privada acotada y ausencia de avance ficticio. |
| Plataforma, ARQ-14 | Configuración, interoperabilidad Android–Windows y nombres SAF | Dispositivos mínimos, flujos en ambos sentidos, restricciones de destino, nombre original largo y alias sin sobrescritura. |
| Investigación, API-D09 | Memoria, rendimiento e instrumentación por rol | Métricas observadas de rangos y tiempos, contra fixtures, bajo pérdida de ACK, reanudación y reinicio. Etiquetar medidas desconocidas. |

Esta revisión no ejecuta los ensayos. El cierre de negocio deja ADR-06 parcial y obligatorio.
