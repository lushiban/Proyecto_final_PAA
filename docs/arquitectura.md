# LocalDrop — Arquitectura de software

- **Estado:** v1.2, sincronización focalizada con SDD v1.3, API v1.1 definitiva y seguridad v1.0. ADR-06 permanece abierto técnicamente.
- **Documento:** `docs/arquitectura.md`
- **Fuente normativa:** `spec/spec.md` v1.3 y `spec/escenarios.feature`. Seguridad §§6.4–6.6 y API §5.3 especifican ALPN y gate T.
- **Plataformas:** Android 10 (API 29) o superior y Windows 11 x64

## 1. Propósito y alcance

Este documento establece la estructura interna, responsabilidades, dependencias, mecanismos de comunicación, persistencia, concurrencia y recuperación de LocalDrop. Complementa la SDD sin sustituir sus requisitos y criterios de aceptación. Los contratos de red se concretarán en `docs/api.md`, el modelo de amenazas y las decisiones criptográficas en `docs/seguridad.md`, y los experimentos en `docs/investigacion.md`.

La aplicación será un sistema distribuido de dos o más pares en una LAN IPv4. Cada instalación puede emitir y recibir archivos; no existe servidor central, cuenta, relay, nube ni dependencia de Internet durante la operación. El servidor HTTPS es un componente embebido en cada instalación, no un servicio externo. El proyecto académico exige frontend y datos, API REST documentada si hay backend, asincronía, separación en capas y un patrón como MVVM, persistencia SQLite, diagrama y decisiones justificadas (Proyecto_Final.pdf, pp. 3–4).

El diseño toma como referencia 13 HU, 27 RF, 14 RNF, 18 RN, 8 FL y 22 AC de la SDD. El [resultado oficial de Gherkin](../evidencias/bdd/parser-v1.1.json) registra el recuento de los escenarios y su compilación. La SDD prevalece sobre la propuesta inicial.

La v0.4 corrigió los mecanismos señalados en la [auditoría independiente](../evidencias/arquitectura/auditoria-inicial.md). La v0.5 incorporó el diseño de la política D. La SDD v1.1 y esta revisión incorporan su ratificación normativa con comprobación temporal simplificada. Se conservan los trece ADR, el bloque de 2 MiB y la autenticación bilateral obligatoria.

### 1.1. Restricciones de producto que condicionan el diseño

| Restricción | Consecuencia arquitectónica |
| --- | --- |
| Una operación activa por dispositivo, entrante o saliente | Árbitro local único; adquisición de turno antes de preparar, autorizar, transferir o verificar. |
| FIFO de hasta 10 lotes salientes pendientes | Cola en memoria para la sesión y registro persistente para historial; no restaurar la cola ordinaria. |
| Hasta 10 archivos, 500 MiB por archivo y 1 GiB por lote | Validación previa y durante la operación; memoria independiente del tamaño del archivo. |
| Identidad verificada y consentimiento por lote/continuación | Autenticación de pares separada de permisos de sesión y autorización de contenido. |
| QR de 120 s, descubrimiento UDP y conexión manual | Múltiples entradas hacia un mismo servicio de contacto y verificación. |
| Pausa y recuperación manual bajo RN-16 | Persistir contexto, prefijo y vencimiento. Aplicar un plazo exacto o estimado. Bloquear continuar si la vigencia es indeterminada (§9.7). |
| 10 contextos suspendidos y 1 GiB de parciales por equipo | Reserva de capacidad, validación de cuotas y conservación de parciales válidos ajenos. |
| Archivos íntegros, no sobrescribir ni duplicar | Temporales privados, publicación segura, confirmaciones idempotentes. |
| Primer plano y operación offline | Gestión explícita del ciclo de vida; no servicio de ejecución en segundo plano. |

## 2. Atributos de calidad y prioridades

| Prioridad | Atributo | Decisión de diseño | Evidencia esperada |
| --- | --- | --- | --- |
| P0 | Seguridad e integridad | TLS con autenticación bilateral, manifiesto inmutable, validación de hash y consentimiento | AC-03, 05, 07, 15, 20; revisión de seguridad |
| P0 | Consistencia y recuperación | Coordinador único, checkpoint durable y publicación reconciliable | AC-06, 12, 16–22 |
| P0 | Operación offline | Red local y persistencia sin servicios remotos | AC-04, 10 |
| P1 | Eficiencia de memoria | Streams, backpressure, buffers acotados, sin BLOB de archivos | AC-11; experimento de memoria |
| P1 | Mantenibilidad | Dominio puro, puertos y adaptadores, inyección explícita | RNF-11; revisión de dependencias entre capas |
| P1 | Verificabilidad | Reloj, almacenamiento y transporte sustituibles en pruebas | RNF-12; trazabilidad y pruebas de flujo |
| P1 | Usabilidad | Estados observables, UI no bloqueante, errores tipados | AC-09, RNF-09 |

Ante un conflicto se prioriza integridad, consentimiento y conservación de datos sobre velocidad o conveniencia. No se promete velocidad mínima ni recuperación ante cualquier fallo físico del almacenamiento.

## 3. Selección de la arquitectura

### 3.1. Arquitectura distribuida

| Alternativa | Beneficios | Costes / limitaciones | Decisión |
| --- | --- | --- | --- |
| Cliente-servidor centralizado | Coordinación y descubrimiento sencillos | Requiere servidor, posible relay y dependencia externa | Descartada: contradice RNF-02 y RN-12. |
| P2P directo con servidor HTTPS embebido en cada par | Simetría de roles, autonomía, offline y reutilización del mismo protocolo | Cada equipo necesita escuchar, autenticar al otro y resolver estados concurrentes | **Ratificada (ADR-01).** |
| P2P mediante WebRTC y señalización | Canal de datos y soluciones para NAT | Señalización, complejidad y dependencias innecesarias para una LAN | No seleccionada para el MVP. |
| Wi-Fi Direct o Bluetooth | Enlaces sin una infraestructura LAN convencional | Adaptadores nativos y complejidad de interoperabilidad | Fuera del MVP. |

Cada instalación escucha y puede iniciar conexiones HTTPS. El par emisor actúa como cliente del receptor en una transferencia. Los dos servidores también atienden primer contacto y control según su estado. Un equipo visible en reposo tiene disponible su listener antes de anunciarse o mostrar un QR de contacto. Adquirir el turno corresponde a admitir una operación, después de que exista un listener (§6.6 y §8.1).

```mermaid
flowchart LR
    A[LocalDrop Android visible e inactivo] --> SA[Listener HTTPS disponible]
    B[LocalDrop Windows visible e inactivo] --> SB[Listener HTTPS disponible]
    A <-->|Presencia UDP IPv4| B
    A -->|Contacto y solicitudes HTTPS| SB
    B -->|Contacto y solicitudes HTTPS| SA
    A --> DA[(SQLite y archivos locales A)]
    B --> DB[(SQLite y archivos locales B)]
```

Las flechas de red representan comunicación en ejecución. Ambos pares pueden ocupar cualquiera de los roles de una operación.

El mismo diseño sirve para Android ↔ Android y Windows ↔ Windows; su comprobación depende de la disponibilidad de equipos. No se habilita acceso WAN, UPnP, NAT traversal ni reenvío de puertos.

### 3.2. Arquitectura interna

| Alternativa | Evaluación |
| --- | --- |
| MVC | Adecuada para aplicaciones pequeñas, pero facilita que el controlador acumule estado, lógica de red y persistencia. |
| MVVM sin dominio separado | Buen encaje con Flutter; suficiente en aplicaciones CRUD, pero los invariantes de transferencia podrían dispersarse entre ViewModels y repositorios. |
| MVVM con dominio y casos de uso | Separa UI reactiva, reglas puras, coordinación e infraestructura; favorece TDD y simulación de fallos. |
| Clean Architecture estricta en todos los módulos | Aislamiento alto, pero genera capas y abstracciones innecesarias para funciones simples. |

**Decisión ratificada (ADR-02):** MVVM en presentación, con separación de aplicación, dominio e infraestructura inspirada en Clean Architecture y arquitectura hexagonal. No se trata de adoptar una plantilla completa: se introducirán puertos donde haya efectos externos o necesidad de sustitución. La guía de Flutter recomienda MVVM, repositorios y servicios, y permite una capa de dominio adicional para lógica compleja [R01–R02].

### 3.3. Capas y dirección de dependencias

```mermaid
flowchart TD
    V[Views Flutter] --> VM[ViewModels y estado de UI]
    VM --> UC[Casos de uso y coordinador]
    UC --> D[Dominio puro Dart]
    UC --> P[Puertos de aplicación]
    I[Adaptadores de infraestructura] -. implementan .-> P
    I --> D
    I --> N[Red UDP y HTTPS]
    I --> S[(SQLite)]
    I --> F[Sistema de archivos y plataforma]
    I --> K[Almacén seguro de identidad]
    C[Composition root] -. construye e inyecta .-> VM
    C -. construye e inyecta .-> UC
    C -. construye e inyecta .-> I
```

Las flechas sólidas del diagrama de capas son dependencias de código. Las discontinuas hacia puertos representan implementación de interfaces y las que salen de composición indican construcción e inyección. El dominio usa tipos puros de Dart. Aplicación depende del dominio y de sus interfaces. Presentación accede a casos de uso y snapshots. Infraestructura conoce los modelos que necesita para implementar los puertos. Solo composición conoce los concretos.

| Capa | Responsabilidades | No debe hacer |
| --- | --- | --- |
| Presentación | Views adaptativas, ViewModels, navegación, estados de UI, acciones del usuario | Gestionar archivos, certificados, sockets, transacciones ni reglas de recuperación. |
| Aplicación | Casos de uso, coordinación de transferencia, arbitraje, procesamiento de eventos, políticas de recuperación | Usar APIs concretas de plataforma fuera de los puertos. |
| Dominio | Entidades, value objects, estados, transiciones, invariantes FIFO, límites, autorización y reglas puras | I/O, timers reales, dependencias Flutter, criptografía de bajo nivel. |
| Infraestructura | UDP/HTTPS, adaptadores SQLite, archivos, plataforma, reloj, hashing, almacenamiento seguro | Tomar decisiones de negocio al margen del coordinador. |

## 4. Componentes y responsabilidades

Los siguientes nombres agrupan responsabilidades de diseño. La implementación puede compartir módulos y primitivas donde preserven los contratos.

| Componente | Responsabilidad | Trazabilidad |
| --- | --- | --- |
| `IdentityService` | Crear identidad de instalación y gestionar identidad criptográfica mediante puerto seguro. | RF-01, 06–07 |
| `DiscoveryService` | Emitir/recibir anuncios UDP; mantener presencia y cambios de dirección. | RF-02–04, RN-11 |
| `ConnectionService` | Resolver autoridad y endpoint LAN, seleccionar propósito P/T y abrir el canal seguro con el ALPN correspondiente. La sonda es opcional y conserva filtro de visibilidad. | RF-05, 06, 21, 23 |
| `PairingService` | Gestionar verificación bilateral, confirmación humana y recuperación residual acotada en P. Si concluye pairing, cualquier T se abre por separado. | RF-06–07, RNF-07 |
| `QrService` | Generar, decodificar y validar datos de contacto y vigencia. | RF-23, RN-14 |
| `SelectionService` | Revisar la selección, abrir fuentes autorizadas, comprobar estabilidad y preparar el manifiesto por streams cuando se obtiene el turno. | RF-08–09, RN-09 |
| `TransferCoordinator` | Arbitrar turno, FIFO, generación, transiciones y efectos. Originar muestras de actividad elegible y cerrar el heartbeat al salir de la fase activa (§9.7). | RF-09–14, 17, 24–27 |
| `TransferEngine` | Ejecutar I/O secuencial, presión de retorno, integridad y confirmaciones según los permisos de efecto y el contrato durable. | RF-12–16, RNF-04 |
| `RecoveryService` | Reconciliar al inicio, validar UTC local y evidencia vigente, decidir vigencia lógica y coordinar limpieza atribuible. Validar fuente y prefijo, y tramitar la petición desde el receptor (§8.4 y §9.7). | RF-19, 25–27, RN-15–18 |
| `StorageService` | Ejecutar I/O, staging, comprobación de capacidad, publicación exclusiva y limpieza atribuible mediante los adaptadores de archivos. El coordinador aplica la política de cuotas. | RF-15–16, 20, 27, RNF-03 |
| `HistoryRepository` | Proyectar y consultar historial por lote y archivo, resultado conocido y métricas. El cambio durable de estado, checkpoint o evidencia usa el límite transaccional común. | RF-18–19, RNF-10 |
| `SettingsRepository` / `TrustRepository` | Preferencias e identidades confiables persistentes. TrustRepository aporta pins y generación local vigente; el gate se conserva en memoria del transporte. | RF-01–02, 07, 20 |
| `MetricsService` | Contadores de bytes, tiempos y diagnóstico sin secretos. | RF-13, 21–22 |
| `PeerHttpServer` / `PeerHttpClient` | Adaptar mensajes HTTP/1.1 y conservar el vínculo con la conexión concreta; confirmar T y aplicar filtros de ruta antes de entregar al negocio. | RF-06, 09–12, 26 |

El composition root dirige §6.6 e inyecta el puerto de reloj. El coordinador usa el reloj monotónico local para intervalos. La persistencia conserva evidencia en UTC junto a decisiones y checkpoints cuando corresponde. RecoveryService verifica la vigencia con UTC local. Los ViewModels muestran el vencimiento exacto o estimado, o el motivo del bloqueo y la opción de cancelar.

```mermaid
flowchart LR
    Boot[Composición y arranque] -->|Construye y dirige ciclo| Server[Listener HTTPS y descubrimiento]
    VM[ViewModels] -->|Acción o consulta| App[Casos de uso]
    Server -->|Contacto público acotado| Contact[Conexión y emparejamiento]
    Server -->|Solicitud autenticada| CO[TransferCoordinator]
    App -->|Contacto y diagnóstico| Contact
    App -->|Selección y transferencia| CO
    CO -->|Preparar y ejecutar| E[Selección y TransferEngine]
    CO -->|Validar y reconciliar| R[RecoveryService]
    CO -->|Proyectar| M[Métricas e historial]
    E -->|I/O con generación| P[Puertos de archivos red e integridad]
    R -->|Validar fuentes y pedir continuación| P
    CO -->|Decisión durable y heartbeat por generación| T[Puerto transaccional]
    R -->|Consultar evidencia temporal y de archivos| T
    CO -->|Medir intervalos y registrar actividad UTC| C[Puerto de reloj local]
    R -->|Comparar UTC del sistema y evidencia persistida| C
    I[Adaptadores de infraestructura] -. implementan .-> P
    I -. implementan .-> C
    I -. implementan .-> T
    I -->|Acceso al motor| DB[(SQLite)]
```

El diagrama de componentes combina llamadas y eventos en ejecución (flechas sólidas etiquetadas) con implementación de puertos (flechas discontinuas). La dirección de imports se especifica en §3.3. La preparación de manifiestos, el acceso nativo y las pruebas de integridad se comparten por capacidad, sin exigir una clase o repositorio por cada entidad.

## 5. Patrones de diseño, SOLID y estado de interfaz

| Patrón | Uso específico | Justificación |
| --- | --- | --- |
| MVVM | View y ViewModel por área funcional | UI reactiva y testeable sin reglas de red en widgets. |
| Repository | Historial, confianza, configuración y recuperación | Aísla persistencia y permite dobles de prueba. |
| Adapter | SAF/archivos Windows, QR, sockets, SQLite, almacén seguro | Interoperabilidad sin contaminar dominio con APIs nativas. |
| State (máquina explícita) | Estados de lote y archivo con transiciones validadas | Evita estados imposibles y permisos reutilizados. No requiere una subclase por estado. |
| Strategy | Fuente/destino según plataforma; transporte experimental de referencia aislado | Permite sustituir mecanismos que realmente varían. |
| Observer | Streams de estados y ChangeNotifier de presentación | Propagación de cambios sin acoplar UI al motor. |
| Dependency Injection | Constructores y composition root | Dependencias visibles, sustitución de reloj, transporte y persistencia en TDD. |
| Command (ligero) | Acciones asíncronas como emparejar, encolar, cancelar o pausar | Estado de ejecución y errores sin duplicar operaciones. |

Se aplican responsabilidades acotadas, puertos pequeños sustituibles e inyección por constructor. La instancia primaria de §8.1 posee el único coordinador y su alcance se define en composición. El estado, la cola y la liberación de recursos quedan bajo una autoridad local única, con ejecución de efectos delegada a los adaptadores.

**Gestión de estado ratificada (ADR-03):** modelos inmutables de dominio y snapshots de UI; `ChangeNotifier`/`Listenable` de Flutter para ViewModels, `Stream` para eventos y actualizaciones, inyección por constructor. No se necesita Bloc/Riverpod para el MVP; podrían revisarse si aparece una necesidad demostrada. Los ViewModels no conservan una copia editable independiente de la cola ni del historial. Los controles se habilitan según estado y rol; las métricas se publican con frecuencia acotada (referencia inicial 4–5 Hz, no contrato del protocolo), y cambios terminales se publican sin esperar el siguiente tick.

## 6. Comunicación entre dispositivos

### 6.1. Selección de protocolos

| Alternativa | Decisión y motivo |
| --- | --- |
| UDP para descubrimiento | Elegida: anuncios pequeños sin conexión; pérdida y duplicados se toleran. No transporta archivos ni permisos. |
| TCP/TLS con protocolo binario propio | Alternativa de contingencia: control completo, pero obliga a diseñar framing, parser, errores y contratos completos. |
| HTTP sobre TLS (HTTPS) | Ratificada (ADR-05) para control REST/JSON y carga binaria por bloque; aprovecha semántica HTTP, streams y herramientas de diagnóstico. |
| WebSocket | Útil para eventos bidireccionales, pero agrega un canal persistente y más estados; no necesario inicialmente. |
| UDP para datos | Descartado: obligaría a reconstruir entrega ordenada, fiabilidad y seguridad de transporte. |

`dart:io` ofrece `RawDatagramSocket`, `HttpServer`, `HttpClient`, `SecurityContext` y streams [R03–R06]. HTTP es una interfaz local entre pares, no un backend central. El contrato de `docs/api.md` especificará endpoints, métodos, estados HTTP, esquemas JSON, cuerpos binarios, versionado, límites y errores. No se diseñará el protocolo exclusivamente a partir de las rutas sugeridas en este documento.

### 6.2. Descubrimiento UDP

Diseño ratificado (ADR-04). Cada interfaz LAN elegible emite anuncios IPv4 pequeños hacia un puerto UDP común configurable. Un equipo visible incluye nombre, plataforma, ID público de instalación, versión y puerto HTTPS comprobado. La IP de origen y la interfaz identifican un endpoint candidato. El registro deduplica por instalación y conserva vigencia por endpoint, usando límites de tamaño, frecuencia y entradas. La confianza criptográfica reside aparte y una observación de presencia nunca la modifica.

Candidatos de ensayo: anuncios cada 3 s, detección en hasta 10 s y expiración a 15 s desde el último anuncio. El receptor mide intervalos con un reloj monotónico. Se limita la escucha a redes elegibles y se revalida la interfaz cuando cambia la red; §6.6 controla visibilidad y bind. El bloqueo de broadcast puede dejar disponible HTTPS por IP o QR. El aislamiento entre clientes puede impedir también ese contacto.

Candidatos de puerto: UDP 45454 y HTTPS 45455. Una colisión HTTPS exige un endpoint alternativo validado o un error de servicio. Si solo falla UDP, puede seguir disponible el contacto manual o por QR. El alcance LAN se comprueba mediante dirección unicast, interfaz/ruta local y política de red. Cada anuncio y QR corresponde al endpoint comprobado que esté vigente.

### 6.3. Separación de descubrimiento, confianza y autorización

```mermaid
flowchart LR
    UDP[Anuncio UDP] --> CT[Endpoint candidato LAN]
    IP[IPv4 y puerto] --> CT
    QR[QR con vigencia por verificar] --> CT
    CT --> ID{Identidad ya emparejada}
    ID -->|Primer contacto| O[Verificación bilateral OOB]
    O --> P[Handshake ALPN P y pairing restringido]
    ID -->|Confianza vigente| V[TLS nuevo bilateral con ALPN T y guardas locales]
    P -->|Ambos commits locales| V
    V -->|Fallo| X[Bloquear intercambio sensible]
    V -->|Guardas vigentes| G[GET mínimo y 204 completo en mismo socket]
    G -->|Fallo o pérdida| X
    G -->|Gate confirmado| R[Evaluar ruta, actor y visibilidad]
    R --> A{Consentimiento del lote o continuación}
    A -->|Pendiente o denegado| Y[Bloquear contenido]
    A -->|Autorizado| E[Motor de transferencia]
```

El adaptador verifica TLS, ALPN y gate T antes del manifiesto sensible, y el dominio exige consentimiento antes de la carga. Tras confirmar T, un equipo oculto conserva solo el alcance de rutas permitido en API §10.1.

La identidad de instalación es un identificador lógico persistente, distinto del nombre, IP y credencial criptográfica. El QR contiene versión, dirección, puerto, identificador y huella pública. Se propone un identificador aleatorio de instancia QR para comprobar vigencia en su generador y vincularlo a su identidad; nunca será un permiso para enviar archivos. El generador mantiene el registro en memoria durante 120 s, lo invalida al ocultarse o reiniciar y comprueba su propio reloj. Se admiten generación e importación de imagen en ambas plataformas y cámara Android; la cámara Windows no es obligatoria. No abrir URLs arbitrarias.

### 6.4. TLS y emparejamiento: etapa provisional y requisito definitivo

**Objetivo obligatorio del MVP (no sustituido por la etapa provisional).** Se propone una identidad criptográfica por instalación y un almacén de confianza local por par. Los pares no dependen de una CA pública ni de la IP como identidad estable. El primer contacto está en una zona de cuarentena: únicamente se intercambia material público de emparejamiento, con límites y sin manifiestos, contenido o permisos. Cada usuario compara una huella criptográfica por un canal independiente (pantallas de ambos equipos), y confirma explícitamente; la identidad queda persistida solo si la verificación bilateral concluye correctamente. El QR puede transportar la huella pública pero no reemplaza la confirmación bilateral. No se confía por primera vez sin comprobación humana.

Para transferencias del MVP, se propone TLS con certificados de par y comprobación estricta de identidad en las dos direcciones. El servidor deberá solicitar certificado de cliente y rechazar toda petición sensible sin certificado esperado y confianza vigente. El cliente debe autenticar al servidor **antes** de enviar el manifiesto o cualquier dato sensible. No basta con leer `HttpClientResponse.certificate` después de haber enviado el cuerpo. Los contextos de confianza deben limitarse a pares autorizados; no confiar globalmente en certificados del sistema como sustituto de identidad de LocalDrop. La revocación invalida sesiones y recuperaciones del par conforme a RF-07.

La biblioteca Dart documenta `HttpServer.bindSecure`, `SecurityContext` y certificados de petición/respuesta [R05–R07], pero eso no demuestra que resuelva todas las necesidades de mTLS y emparejamiento. En particular, el certificado debe mantener identidad aunque cambie la IP: se evaluará un nombre estable asociado al certificado con resolución local explícita al destino validado, o una implementación TLS que permita pinning estricto antes de transmitir, sin desactivar validación de nombre/identidad. El proceso de arranque de confianza y la compatibilidad con certificados autofirmados deberán demostrarse. No se autoriza `badCertificateCallback` que acepte cualquier certificado, ni HTTP en claro como alternativa para contenido o metadatos sensibles.

**Etapa provisional autorizada para ensayos aislados.** El banco usa una entrada y un grafo de composición propios fuera de los del producto. Usa HTTPS con TLS estándar y autenticación del servidor mediante certificados o CA de ensayo explícitamente confiados, con validación de identidad. Ejecuta en loopback o LAN aislada con archivos y dobles sintéticos. Los dobles permiten revisar el consentimiento y el motor en el banco. Sus adaptadores, artefactos de confianza, credenciales y permisos quedan fuera del grafo y del artefacto de release. El producto carece de una opción para activar el banco. El contrato de transporte se mantiene sustituible por puerto.

**Bloqueo para la integración del MVP.** La autenticación bilateral definitiva permanece obligatoria. El diseño de seguridad debe especificar bootstrap, prueba de posesión, validación previa a datos sensibles, protección de claves, revocación y vinculación de identidades. Debe demostrarse en Android y Windows con identidades correctas, ausentes, inesperadas y revocadas, y con cambio de IP. `HttpServer.bindSecure` solicita certificados de cliente y `HttpRequest.certificate` admite ausencia. El adaptador tiene que comprobar el certificado esperado y su confianza vigente antes de admitir cuerpos sensibles. La opción `requireClientCertificate` de `SecureServerSocket` exige comprobar la integración HTTP. `SecurityContext` admite material de clave en bytes; el uso de claves nativas no exportables depende del backend. Si Dart no cumple el contrato, se evaluará un adaptador TLS mantenido o nativo [R05–R07, R26–R27, R35].

Las pruebas de TLS básico cubren el motor del banco. La salida de ADR-06 exige diseño y pruebas específicas del adaptador bilateral, junto con inspección del binario y pruebas negativas que busquen rutas de activación del banco, credenciales, permisos sintéticos y degradación a HTTP. Se mantiene validación estricta y se usan primitivas estándar de TLS.

### 6.5. Superficies del protocolo

| Superficie conceptual | Transporte propuesto | Autoridad |
| --- | --- | --- |
| Presencia | UDP, datos públicos limitados | DiscoveryService |
| Contacto y emparejamiento | OOB bilateral previo y canal HTTPS P restringido; T confirmado para rutas que también admitan T | PairingService |
| Solicitud de lote y decisión | HTTPS REST/JSON | Coordinador receptor y acción humana |
| Carga de bloque y respuesta durable | HTTPS, binario + metadatos acotados, respuesta estructurada | TransferEngine y receptor |
| Finalización y confirmación de archivo | HTTPS REST/JSON | Receptor con evidencia persistida |
| Pausa, cancelación, estado y recuperación | HTTPS REST/JSON, incluida la petición del receptor al emisor | Coordinador y caso de uso de recuperación. El emisor decide si solicita continuar. |

Cada bloque usa una petición HTTP binaria y hay un solo bloque lógico en vuelo. Los controles y confirmaciones usan REST/JSON. El transporte LocalDrop abre conexiones directas sin proxies externos ni seguimiento automático de redirecciones. Valida endpoint y alcance LAN en cada apertura o cambio de ruta. Antes de reutilizar una conexión comprueba su vínculo con el par esperado, credencial, confianza y generación aplicables. La revocación retira los canales del par. El control autenticado debe progresar durante una carga abierta sin adquirir un segundo turno de transferencia. El API definirá idempotencia, endpoints, límites, expiraciones y errores. Los lotes en cola carecen de conexión, permiso y plazos de solicitud propios [R04, R36].

### 6.6. Arranque y ciclo de vida del servicio

1. Adquirir la propiedad de la instancia (§8.1).
2. Inicializar el acceso a la identidad y su almacén seguro. Abrir SQLite bajo esa propiedad y cargar o crear el vínculo persistente con el identificador de instalación antes de exponer el servicio.
3. Reconciliar contextos, reservas, marcadores, temporales y journal. `RecoveryService` reconstruye o valida la evidencia de suspensión y comprueba su vigencia local antes de ofrecer continuar. Los datos de una operación sin consentimiento persistido carecen de recuperación autorizada.
4. Iniciar el listener HTTPS en interfaces elegibles y comprobar dirección, puerto y estado efectivos. Habilitar el contacto permitido según la visibilidad.
5. Iniciar anuncios UDP solo para los endpoints comprobados de un equipo disponible. Habilitar la emisión de QR de contacto bajo la misma condición.

Al ocultarse, retirar anuncios, invalidar QR y cerrar contacto público, emparejamientos y admisión nueva. Mantener operaciones activas y cancelaciones autenticadas de operaciones conocidas aun suspendidas. Comprobar roles, lote y digest antes del filtro de visibilidad, acotando a mandos y conciliación mínima. Una barrera anticipada desconocida requiere receptor visible. Al reaparecer o cambiar de red, revalidar interfaz, endpoint y credencial antes de anunciar. Una conexión activa válida puede continuar.

Al cerrar la aplicación, cesan anuncios, QR y nuevas admisiones. El coordinador cierra o drena operaciones en curso, persiste lo que el cierre cooperativo permita, cierra listeners, canales, repositorios y demás recursos, y libera la propiedad al final. Ante cierre abrupto el próximo propietario reconcilia antes de admitir operaciones. El listener operativo en reposo admite primer contacto, emparejamiento, sonda de diagnóstico y solicitud inicial según la superficie y la política de seguridad, independientemente del turno de transferencia.

### Sincronización documental de ADR-06

IdentityService vincula UUID, SAN, pin DER y almacén Keystore/DPAPI. QrService conserva LD1 y el contexto verificable de qr-check. PairingService mantiene su arbitraje y ventana residual original. El puerto de transporte seguro de ConnectionService requiere TLS 1.3 bilateral y ALPN `localdrop-p/1` o `localdrop-t/1` exacto sobre el mismo listener HTTPS. Valida endpoint LAN, credenciales, vigencia, pins y generación de TrustRepository. P solo da acceso a contacto y pairing conforme a API; registrar confianza exige una conexión T nueva para acceder a rutas T.

PeerHttpClient y PeerHttpServer vinculan el estado efímero a la identidad interna del socket, par y credenciales, endpoint efectivo, ALPN, generación local y vigencia. En T pendiente solo admiten el GET mínimo y su 204. El cliente valida la respuesta completa, el servidor completa la salida antes de admitir otra petición y ambos cierran ante fallo. Una sustitución del pool repite todas las guardas. Reutilizar HTTP por el mismo socket no permite reanudar TLS. Gate y contexto no se restauran de SQLite.

TransferCoordinator ordena admisión, permisos S/S*, revocación, expiración y fronteras irreversibles. Invalida efectos nuevos y salidas pendientes de la generación invalidada, drena lo irreversible previamente admitido y conserva confirmados. El control durante un PUT usa otra conexión con gate propio, también en oculto cuando su ruta es admisible. Conservar admisión 8/4 y separar reservas pre-TLS y HTTP; el dimensionamiento queda en ARQ-08 y SPK-SEC-05. [Trazabilidad focal](../evidencias/seguridad/trazabilidad-gate-t.md).

## 7. Motor de transferencias y estructuras de datos

### 7.1. Entidades de dominio

| Entidad / value object | Contenido y función |
| --- | --- |
| `DeviceIdentity` | ID de instalación y referencia a identidad pública; no contiene clave privada. |
| `DiscoveredPeer` | Datos públicos, dirección actual, último anuncio; temporal y no confiable. |
| `TrustedPeer` | Identidad verificada, nombre conocido, confianza y datos de contacto. |
| `TransferBatch` | ID de lote, par, dirección, manifiesto, estado, fechas y elementos ordenados. |
| `FileManifestEntry` | ID lógico, orden, nombre, tamaño, SHA-256 completo y lista ordenada de hashes por bloque. |
| `TransferSession` | Identificador efímero, identidad de ambos extremos, lote/manifiesto y autorización vigente; nunca reutilizable tras suspensión. |
| `Checkpoint` | Lote/archivo, prefijo durable, offset, tamaño de bloque y fecha; asociado al manifiesto original. |
| `RecoveryContext` | Clave interna de lote, identidades y manifiesto, consentimiento, referencias privadas, generación de evidencia, suspensión y vencimiento locales. Puede existir con offset cero. La fiabilidad y el motivo distinguen suspensión registrada, inferida o de vigencia indeterminada (§9.7). |
| `TransferMetrics` | Bytes únicos confirmados, bytes reenviados, tiempos de cola, transmisión y suspensión. |
| `PublicationRecord` | Identificador lógico, intención y evidencia de guardado y confirmación; permite reconciliar sin duplicar. |

El manifiesto vincula identidades lógicas, orden, tamaños, hashes completos y hashes por bloque. La selección revisada se vincula al contenido según §9.5. Al preparar, el emisor calcula ambos tipos de hash en una pasada incremental. El manifiesto se mantiene inmutable una vez autorizado. Su digest canónico vincula sesiones y persistencia. API y seguridad concretarán su representación e intercambio autenticado. URI, rutas locales y claves privadas permanecen fuera del manifiesto remoto.

### 7.2. División y verificación de bloques

**Tamaño de bloque ratificado (ADR-08):** B = 2 MiB = 2 097 152 bytes. Sustituye la referencia candidata de 1 MiB de RNF-14. Es fijo para los bloques completos del protocolo MVP; el último bloque conserva su longitud real. Un archivo vacío no requiere bloques de contenido y debe verificar su SHA-256 completo. No se modifica el máximo de 500 MiB por archivo ni el de 1 GiB por lote.

Para un archivo de N bytes, `cantidad = ceil(N / B)` (0 si N = 0), `offset(i) = i × B` para índices de bloque desde cero y `longitud(i) = min(B, N - offset(i))` para bloques existentes. Los valores se calculan con enteros en bytes. El offset recuperable es un múltiplo de B o el tamaño exacto del archivo si su último bloque corto ya quedó durable. El tamaño de bloque y su correspondencia con el manifiesto original deben persistirse y validarse en la continuación; no se cambia B dentro de un lote autorizado.

| Tamaño del archivo | Bloques con 1 MiB (referencia anterior) | Bloques con 2 MiB (ratificado) |
| --- | ---: | ---: |
| 0 bytes | 0 | 0 |
| 1 MiB | 1 | 1 |
| 2 MiB | 2 | 1 |
| 2 MiB + 1 byte | 3 | 2 |
| 10 MiB | 10 | 5 |
| 100 MiB | 100 | 50 |
| 500 MiB | 500 | 250 |
| Lote de hasta 1 GiB y 10 archivos (cota máxima) | 1 033 | 521 |

Para el lote, la suma de techos se calcula por archivo, no por el total agregado. Con k archivos no vacíos, la cota es `ceil(total / B) + k - 1`; para 1 GiB y k ≤ 10 resulta 512 + 9 = 521. El archivo individual de 500 MiB necesita 250 hashes de bloque, equivalentes a 8 000 bytes binarios (7,8125 KiB), frente a 16 000 bytes con 1 MiB. El lote tiene una cota de 16 672 bytes de hashes de bloque binarios; se añaden hashes completos y metadatos. En representación hexadecimal los hashes ocupan 64 caracteres ASCII cada uno, sin contar JSON. El máximo inicial propuesto de 256 KiB por manifiesto JSON sigue siendo candidato: API debe verificar el peor caso con nombres, campos y límites antes de ratificarlo.

**Consecuencias de la elección:** para un archivo de 500 MiB, el recorrido exitoso sin reintentos requiere 250 solicitudes de carga y confirmaciones durables de bloque frente a 500; no incluye mensajes de control ni confirmaciones de archivo. Disminuyen los hashes de bloque y commits de checkpoint, pero no se garantiza duplicar la velocidad. Aumenta el tamaño máximo del bloque de datos en memoria y la granularidad de avance durable. Con un único bloque en vuelo y prefijo válido, se podría necesitar reenviar hasta 2 MiB de contenido no durable del bloque en curso, sin contar cabeceras ni otras tentativas; un bloque durable con ACK perdido no se reenvía al reconciliar. Una recuperación inválida no queda cubierta por esa cota. Las lecturas de plataforma siguen siendo fragmentadas y la pausa/cancelación no debe depender de terminar todo el bloque. La RAM real, la latencia de confirmación, los tiempos de pausa y el throughput deberán medirse.

El bloque lógico es distinto de cada fragmento de lectura o de transporte. Los adaptadores aplican backpressure al productor y esperan el consumo, la escritura o el ACK pertinente. Mantener un solo bloque lógico de 2 MiB en vuelo, fragmentos acotados (por ejemplo, 64 KiB) y límites en cuerpos HTTP, colas, copias nativas y trabajo entre isolates. Una suscripción broadcast pausada puede acumular eventos [R37]. El tamaño de bloque acota datos de la operación; buffers del runtime y copias requieren medición. Validar índice, offset, continuidad, longitud real y hash. Rechazar escrituras dispersas y posiciones fuera del manifiesto.

La estructura principal de la cola es un deque FIFO (`Queue` de Dart), con acceso a cabeza y encolado al final O(1) amortizado. Cancelar un elemento arbitrario puede costar O(n), aceptable para n ≤10. Los pares descubiertos pueden indexarse con un `Map` por ID y las entradas de manifiesto en una lista ordenada. No se necesita un árbol ni una estructura distribuida para este alcance.

### 7.3. Flujo de emisión y recepción

1. El emisor obtiene turno FIFO, revalida el destino y la fuente revisada, y prepara el manifiesto con lecturas acotadas. Antes de solicitar, guarda una referencia local a la solicitud y reserva su posible recuperación (§9.2 y §9.6).
2. El receptor autentica y obtiene su turno o responde ocupado. Valida manifiesto, destino, espacio y cuotas, y solicita consentimiento para el lote completo.
3. Al aceptar, el receptor registra consentimiento y contexto durable de offset cero antes de comunicar aceptación. El emisor registra la aceptación conocida cuando la recibe. Si se pierde la respuesta, queda un resultado incierto y se exige la reconciliación de §8.4 y §9.2.
4. Por cada archivo en orden, solo con sesión vigente, transmitir bloques secuenciales. Comparar la fuente con el manifiesto cada vez. El receptor verifica, escribe y persiste cada bloque antes de emitir ACK. Una repetición válida obtiene evidencia idempotente sin volver a escribir.
5. Verificar tamaño y SHA-256 del archivo completo, incluido el vacío. Publicar bajo el journal de §9.4. El siguiente archivo empieza solo tras confirmar o reconciliar la evidencia del anterior. Un error terminal conserva los anteriores confirmados y detiene el resto.

```mermaid
sequenceDiagram
    participant E as Coordinador emisor
    participant R as Coordinador receptor
    participant U as Usuario receptor
    participant S as Archivos y SQLite del receptor
    E->>E: Tomar turno FIFO y validar la fuente revisada
    Note over E,R: TLS bilateral, ALPN T y guardas de confianza en el socket efectivo
    E->>R: GET trust/confirm
    R-->>E: 204 completo
    E->>R: Solicitud autenticada con manifiesto tras confirmar T
    R->>R: Tomar turno o responder ocupado y validar capacidad
    R->>U: Mostrar lote completo
    U-->>R: Aceptar
    R->>S: Persistir aceptación, offset cero y evidencia de actividad inicial
    S-->>R: Commit de aceptación
    R-->>E: Comunicar autorización de sesión
    E->>E: Registrar aceptación conocida y evidencia local inicial
    loop Archivos en orden
        loop Bloques del archivo, cero para un archivo vacío
            E->>R: Bloque binario de sesión vigente
            R->>S: Verificar, escribir, sincronizar y registrar checkpoint
            S-->>R: Commit durable
            R-->>E: ACK de bloque
        end
        R->>S: Verificar archivo, publicar y confirmar mediante journal
        S-->>R: Confirmación local durable
        R-->>E: Confirmación de archivo
        Note over E,R: Resolver esa confirmación antes del siguiente archivo
    end
```

La secuencia muestra una aceptación exitosa. Rechazo, expiración, pérdida de aceptación y pérdida de confirmación usan las ramas de estado y recuperación de §§8–9. El cómputo es O(N) por pasada y la memoria de datos O(B) con metadatos O(N/B). La preparación y el envío suelen requerir una pasada cada uno. La verificación final en el receptor relee el temporal por stream.

## 8. Concurrencia, estados y recuperación

### 8.1. Instancia primaria, coordinación y exclusión

**Propiedad de instalación.** El composition root adquiere exclusión por instalación antes de abrir SQLite, reconciliar archivos o abrir listeners. En Windows se exige un mecanismo nativo de exclusión para todos los procesos que usen esa instalación e identidad, por ejemplo un mutex del sistema con ámbito y acceso apropiados [R33]. Una segunda apertura dirige al usuario a la primaria si puede localizarla, o informa que la instalación ya está en uso y sale sin abrir recursos. El dueño libera la propiedad después de cerrar persistencia y red. Ante terminación inesperada, el mecanismo nativo debe permitir que un nuevo dueño adquiera la propiedad y ejecute el arranque y la reconciliación completos antes de admitir solicitudes. Android compone el coordinador en el proceso propietario de la instalación. El mecanismo nativo concreto y los escenarios de exclusión quedan para implementación y verificación.

**Autoridad local.** El único `TransferCoordinator` modifica el turno, cola, permisos y transiciones de dominio. La comprobación y adquisición del turno son indivisibles. Las decisiones y transiciones se serializan en secciones breves; el I/O, la decisión humana y el hashing progresan fuera de ellas. Cada efecto tiene operación, generación de sesión, fase y alcance. Las entradas de UI, red, temporizadores y recuperación se validan contra esos datos. Una continuación toma una generación de sesión nueva.

**Barrera de efectos.** El coordinador admite un efecto para la fase vigente, registra cuál está en curso y vuelve a validar su generación, estado y alcance al resolver la frontera irreversible. La escritura de bytes queda en el temporal de la generación correspondiente. El cambio durable de checkpoint o estado se condiciona dentro de la transacción a la operación, fase, versión anterior y ausencia de un terminal incompatible. La publicación externa usa el protocolo del journal. El ACK requiere evidencia durable de esa misma generación y se admite bajo el orden de salida vigente. Si el efecto irreversible o su envío ya fue admitido, el coordinador resuelve ese efecto antes de fijar un resultado incompatible. Si se pierde la notificación de pausa, quien pausó conserva ese estado y el par detecta la interrupción. El siguiente contacto reconcilia la evidencia sin iniciar envío. Un resultado tardío de otra generación carece de autoridad para escribir, publicar, confirmar o actualizar la UI. Los adaptadores deben respetar esas precondiciones y tener cierre idempotente.

| Carrera | Resolución |
| --- | --- |
| Pausa o interrupción contra bloque abierto | Cerrar admisión de nuevos bloques y detener o drenar el efecto que ya obtuvo permiso. Si el commit durable ganó, ese prefijo se conserva aunque se pierda el ACK. Si pierde el commit, el sufijo se trunca al checkpoint previo. |
| Cancelación contra pausa, verificación o bloque | Si se acepta la cancelación, invalidar autorización y recuperación de forma durable antes de responder o borrar. Una pausa que se resolvió primero permite cancelar el contexto suspendido. Truncar o limpiar solo los temporales propios y conservar los confirmados. |
| Oferta o consentimiento contra cancelación | La barrera anticipada autenticada, acotada y persistida bloquea admisión y diálogo. Si el intento ya se admitió, cancelar la autorización y resolver efectos admitidos. El coordinador serializa los dos commits y reconstruye la barrera antes de abrir admisiones. |
| Cancelación contra publicación o confirmación | Antes de admitir visibilidad, la cancelación durable gana sobre una publicación aún pendiente. Si la publicación ya se admitió y su resultado está abierto, esperar su resolución sin bloquear el árbitro. El journal determina si ese archivo se puede confirmar o si sigue cancelable (§9.4). |
| Revocación contra turno o continuación | Si ya hay operación activa con ese par, rechazar revocación conforme a RF-07. Si gana la revocación, persistir la pérdida de confianza, cerrar admisión y canales del par, cancelar sus lotes locales pendientes/suspendidos e invalidar sus permisos y parciales bajo el mismo orden lógico. |

La liberación del turno ocurre una sola vez, después de resolver los efectos admitidos y cerrar o drenar sockets, archivos, streams, suscripciones y temporizadores. Un cierre repetido carece de efectos adicionales. Si no puede completarse el cierre cooperativo, la siguiente instancia aplica reconciliación tras muerte de proceso. Una respuesta transportada puede perderse. El orden de decisiones durables permanece local y el otro par reconcilia su resultado.

**Arbitraje FIFO.** Las solicitudes entrantes admisibles toman turno antes del consentimiento. Las que llegan mientras se prepara, autoriza, transfiere, verifica o valida otra operación reciben ocupado sin cola remota. La cabeza saliente que recibe ocupado libera turno y conexión, conserva su posición y espera reintento explícito o cancelación. Una solicitud entrante admisible puede usar un turno libre sin adelantar lotes salientes. Cuando ambos pares ya emiten y se solicitan mutuamente, ambos pueden responder ocupado de manera acotada y liberar turno al recibir la respuesta. El reintento sigue siendo manual. Las continuaciones se encolan al final y conservan su vencimiento.

### 8.2. Asincronía e isolates

- Red, disco y SQLite mediante APIs asíncronas; backpressure mediante consumo secuencial y espera de escritura/confirmación. No iniciar todas las tareas con `Future.wait` ni almacenar fragmentos ilimitados en un StreamController.
- Un único escritor lógico de base de datos. El executor nativo de Drift puede aislar el trabajo de base de datos [R11]; se verificará la API, versión y configuración concretas antes de adoptarlas.
- Preparación/verificación SHA-256 de archivos grandes puede usar un worker isolate si las mediciones muestran bloqueo de UI. El worker procesa fuentes o fragmentos acotados, devuelve progreso y hashes, nunca crea una copia completa del archivo entre isolates. El acceso a SAF podrá requerir un adaptador nativo específico; no asumir que cualquier plugin funciona desde un isolate. Isolates son para CPU o aislamiento de I/O, no para permitir múltiples transferencias activas [R12].
- No ejecutar trabajo de transferencia en segundo plano cuando la aplicación se cierra. Una notificación de ciclo de vida no garantiza tiempo para persistir; el checkpoint debe ser durable antes del cierre, y la reapertura reconcilia.

### 8.3. Máquina de estados

La tabla normativa de SDD §9.1 gobierna todas las transiciones, incluidos rechazo, fallo, expiración y cancelación de cada fase. El diagrama resume rutas por rol y reconciliación. Entrada receptora y entrada saliente representan el inicio de un recorrido local. Una consulta de evidencia puede usar el turno del receptor sin reabrir su resultado terminal. Los estados de lote y archivo se registran por separado.

```mermaid
stateDiagram-v2
    [*] --> EnCola: lote saliente
    [*] --> Pendiente: solicitud entrante admitida
    EnCola --> Preparando
    Preparando --> Pendiente: solicitud inicial
    Preparando --> Validando: continuación del emisor
    Pendiente --> Autorizada: aceptación persistida
    Pendiente --> Rechazada
    Pendiente --> Expirada
    Pendiente --> EsperaOcupado: emisor recibe ocupado
    EsperaOcupado --> Preparando: reintento manual
    Autorizada --> Transfiriendo: inicio de archivo incluso vacío
    Autorizada --> Interrumpida: contexto durable desde offset cero
    Transfiriendo --> Verificando
    Transfiriendo --> Pausada
    Transfiriendo --> Interrumpida
    Verificando --> Transfiriendo: confirmado el archivo previo
    Verificando --> Completada: todas las confirmaciones
    Verificando --> Interrumpida: evidencia reconciliable
    Verificando --> NoConfirmada: emisor sin recuperación válida
    Pausada --> EnCola: acción manual del emisor con vigencia comprobable
    Interrumpida --> EnCola: acción manual del emisor con vigencia comprobable
    Pausada --> Validando: receptor admite continuación con vigencia comprobable
    Interrumpida --> Validando: receptor admite continuación con vigencia comprobable
    Validando --> Transfiriendo: contexto y consentimiento válidos
    Validando --> Verificando: reconciliar el último archivo
    Validando --> Completada: emisor verifica todas las confirmaciones sin carga
    Validando --> EsperaOcupado: receptor ocupado
    Validando --> Interrumpida: negociación perdida con contexto vigente
    Validando --> Rechazada
    Validando --> Expirada
    Validando --> NoConfirmada: emisor con resultado terminal indeterminado
    Verificando --> Cancelada: cancelación gana frente a publicación
    Transfiriendo --> Fallida: error no recuperable
    Pausada --> Expirada
    Interrumpida --> Expirada
    Completada --> [*]
    Rechazada --> [*]
    Expirada --> [*]
    Cancelada --> [*]
    Fallida --> [*]
    NoConfirmada --> [*]
    note right of Interrumpida
        Registrar suspensión conocida o inferida en recuperación.
        Si la vigencia es indeterminada, bloquear y conservar el parcial privado bajo cuotas.
    end note
```

`Validando` corresponde a «Validando reanudación» en la SDD. La aceptación persistida es un hecho local del receptor. El emisor pasa a `Autorizada` únicamente cuando posee evidencia suficiente de la decisión. Una aceptación cuya respuesta se perdió se conserva como verificación pendiente sin permiso de transmisión (§9.2). Una confirmación de archivo desconocida puede coexistir con lote suspendido y recuperación válida. `NoConfirmada` como estado de lote es terminal en el emisor cuando carece de una recuperación válida que aclare el resultado. Los resultados terminales permanecen terminales.

### 8.4. Reanudación manual y reconciliación

El caso de uso de recuperación puede enviar desde el receptor una petición autenticada al emisor. Se comunica el resultado disponible del contacto. La petición deja la cola del emisor intacta. Solo una acción del emisor encola la continuación original. Disponibilidad remota, presentación de la petición y errores se concretarán en API.

```mermaid
sequenceDiagram
    participant E as Coordinador emisor
    participant R as Coordinador receptor
    participant U as Usuario receptor
    participant P as Persistencia receptora
    opt El receptor pide continuar el lote
        Note over R,E: Conexión inversa con gate T confirmado
        R->>E: Petición autenticada de reanudación
        E->>E: Mostrar petición sin encolar ni enviar
    end
    E->>E: Acción humana, encolar al final y tomar turno
    E->>E: Comprobar vigencia local al tomar turno
    Note over E,R: Nueva conexión TLS bilateral con ALPN T y guardas locales
    E->>R: GET trust/confirm
    R-->>E: 204 completo
    E->>R: Solicitud de continuación tras confirmar T
    alt Receptor ocupado
        R-->>E: Ocupado, sin admisión ni diálogo
    else Receptor con turno
        R->>P: Consultar consentimiento previo, contexto y marcadores
        R->>R: Comprobar vigencia UTC local
        R->>P: Validar prefijo o evidencia terminal
        R->>U: Solicitar nuevo consentimiento para el mismo manifiesto
        alt Rechazo o expiración
            R-->>E: Resolver sin permiso nuevo
        else Aceptación
            U-->>R: Aceptar continuación
            R->>P: Commit del consentimiento y alcance
            P-->>R: Offset elegible y confirmaciones durables
            R-->>E: Nueva sesión y evidencia autorizada
            E->>E: Verificar recibos y solo fuentes pendientes
            E->>R: Ready con guardas vigentes
            alt Queda contenido
                E->>R: Continuar desde el offset validado
                Note over E,R: Acreditar inicio real de la generación nueva
            else Todos los recibos verificados
                R-->>E: Resultado de conciliación sin carga
                E->>E: Registrar sin renovar plazo
            end
        end
    end
```

Mantener lote, manifiesto e IDs de archivo. La continuación requiere turno, misma identidad, nueva conexión bilateral, sesión nueva, vigencia local y consentimiento durable. Con contenido pendiente, R verifica espacio y prefijo, incluso offset cero. Tras obtener recibos bajo alcance autorizado, E verifica atribución y valida solo fuentes pendientes o parciales. Una reselección debe coincidir en tamaño y SHA-256. Si todo está confirmado, conciliar bajo la ventana de evidencia terminal sin reabrir originales, cargar datos ni cambiar el resultado receptor.

Revalidar en ambos extremos al adquirir el turno y al habilitar el primer efecto de continuación, incluidos el envío de contenido y la reconciliación final sin carga. El plazo anterior sigue corriendo durante la negociación. Al acreditar la reanudación efectiva, comprobar que su inicio fue válido dentro de ese plazo según §9.7. Si no es posible verificar una vigencia local fiable, no se admite la continuación.

## 9. Arquitectura de datos y almacenamiento

### 9.1. Selección de persistencia

SQLite es obligatorio según SDD. Se ratifica Drift sobre SQLite (ADR-09, selección de base de datos), frente a `sqflite` + adaptador FFI para Windows. El executor nativo es la propuesta de integración; su API y versión concreta se validarán contra el SDK, sin cambiar el motor ratificado. Drift ofrece un acceso común, consultas tipadas, migraciones y observación de cambios; su coste es generación de código y aprendizaje. `sqflite` con FFI es alternativa si la integración de Drift no resulta viable. El almacenamiento JSON plano se descarta para estados de recuperación, consultas y transacciones. Drift documenta Android/Windows y `NativeDatabase` [R11]. No se ha instalado ninguna dependencia ni fijado versión concreta.

### 9.2. Modelo lógico, consentimiento y evidencia

La identidad de instalación lógica es persistente. La identidad criptográfica autenticada se vincula a ella y se distingue del endpoint de red. La clave lógica de una operación contiene las identidades autenticadas de emisor y destinatario y el identificador de lote generado por el emisor. El digest del manifiesto queda fijado en el primer registro admisible y un digest distinto para esa misma clave se rechaza. Un identificador interno de operación simplifica las referencias locales. Un elemento tiene ID lógico y ordinal únicos dentro de la operación. El índice de bloque es único dentro del elemento. Para conciliar confirmaciones se verifica la clave completa de operación, elemento, rol, identidades y digest del manifiesto, incluso después de borrar historial. La sesión y su generación son efímeras.

```mermaid
erDiagram
    TRUSTED_PEER {
        string peer_key PK
        string installation_id
        string credential_fingerprint
        string trust_state
    }
    OPERATION {
        string operation_key PK
        string sender_identity
        string recipient_identity
        string batch_id
        string manifest_digest
    }
    TRANSFER_FILE {
        string file_key PK
        string operation_key FK
        string file_id
        int ordinal
        int size_bytes
        string expected_sha256
    }
    BLOCK_HASH {
        string file_key PK, FK
        int block_index PK
        int length_bytes
        string sha256
    }
    RECOVERY_CONTEXT {
        string operation_key PK, FK
        string consent_evidence
        string evidence_generation
        int last_durable_activity_utc
        string evidence_origin
        int evidence_version
        int effective_resume_at
        int expiry_reference_utc
        int suspended_at
        string suspension_kind
        string suspension_reason
        string time_reliability
        int expires_at
    }
    CHECKPOINT {
        string file_key PK, FK
        int durable_offset
        int block_size
        string private_ref
    }
    PUBLICATION_RECORD {
        string file_key PK, FK
        string phase
        string staging_ref
        string object_evidence
        string final_ref
    }
    TERMINAL_MARKER {
        string marker_key PK
        string operation_key FK
        string file_key FK
        string outcome
    }
    HISTORY_ENTRY {
        string operation_key PK, FK
        string known_result
    }
    OPERATION ||--|{ TRANSFER_FILE : contiene
    TRANSFER_FILE ||--o{ BLOCK_HASH : describe
    OPERATION ||--o| RECOVERY_CONTEXT : conserva contexto y evidencia temporal
    TRANSFER_FILE ||--o| CHECKPOINT : tiene
    TRANSFER_FILE ||--o| PUBLICATION_RECORD : publica
    OPERATION ||--o{ TERMINAL_MARKER : protege
    OPERATION ||--o| HISTORY_ENTRY : proyecta
```

Modelo conceptual. La restricción compuesta sobre las identidades y el ID de lote evita sustituir el digest de un lote existente. Los aliases de un dispositivo y rutas se excluyen de esa identidad. El marcador terminal puede referirse al lote o a un archivo. El historial es una proyección local borrable, dependiente de la operación, desde la que se ofrecen las acciones de RF-19. Cancelar un contexto recuperable precede al borrado de su registro recuperable. El borrado de la proyección deja intactos los marcadores, el journal, la evidencia y los contextos que siguen vigentes y nunca elimina el archivo recibido. Se conserva la identidad histórica tras revocación. Preferencias, referencias autorizadas por archivo, contadores, fechas, estados y migraciones se detallarán en el esquema físico. Las transacciones agrupan cambios relativos a una decisión durable y las claves foráneas se comprueban en el ejecutor.

| Momento del consentimiento inicial | Qué debe quedar durable |
| --- | --- |
| Solicitud aún sin autorizar | El emisor conserva referencia de solicitud y manifiesto sin permiso. El receptor puede registrar estado pendiente o terminal. Una decisión ausente o denegada carece de contexto autorizado. |
| Aceptación persistida por receptor | En una transacción, persistir consentimiento, identidades, lote y elementos, manifiesto, destino, reserva y evidencia inicial de actividad de la generación autorizada en offset cero. Confirmar antes de comunicar aceptación. |
| Aceptación recibida por emisor | Persistir la decisión conocida, vínculo con manifiesto, fuentes y su propia evidencia inicial de actividad. La generación durable sirve de identificación causal. El permiso de sesión permanece en memoria. |
| Respuesta de aceptación perdida | El emisor conserva la incertidumbre. Un contacto manual autenticado solo habilita reconciliación del estado de ese mismo lote. Si el receptor prueba aceptación previa y hay contexto válido, se exige nuevo consentimiento y sesión nueva para continuar. Una solicitud que nunca fue aceptada requiere una nueva autorización inicial. |
| Transferencia autorizada en offset cero | Si se suspende, se conserva el contexto y se aplica la misma validación que a un prefijo no vacío. El checkpoint cero no acredita bytes ni archivo completado. |

Separar resultado receptor, resultado conocido por E, evidencia, contexto, historial y autorización. El commit terminal registra éxito, recibo atribuible, UTC local y vencimiento fijo +24 h. S* de lectura dura hasta 30 s monotónicos en el intento original, se pierde con invalidación lógica o reinicio y no ocupa turno. Una continuación autorizada de solo recibos conserva el terminal y usa un turno de conciliación sin habilitar carga. R verifica su ventana y E su propia vigencia de RN-16. Bloquear en caso de indeterminación sin renovar plazo. El historial y la disponibilidad física del archivo son hechos separados.

Los parciales y el staging permanecen en almacenamiento privado o pendiente. SQLite guarda estados, referencias y hashes, mientras el almacén seguro custodia las claves privadas. Cola ordinaria, QR, presencia y autorizaciones activas viven en memoria. El registro de evidencia y marcadores resiste el borrado de historial. La evidencia completa de confirmación se retiene mientras pueda existir reconciliación válida. Mantener el marcador mínimo de identidad y resultado, o una barrera durable equivalente, mientras sea posible reabrir un lote bajo la misma identidad. Una solicitud remota por sí sola no reconstruye un contexto ni habilita un inicio duplicado. La cancelación sin contacto persiste localmente y bloquea continuar. En el primer contacto autenticado admisible se comunica el resultado al otro extremo para que pueda limpiar su parcial. Si no hay contacto, ese extremo limpia su contexto al vencer. API y seguridad concretarán la retención y los datos mínimos que se pueden responder.

### 9.3. Protocolo de checkpoint durable

Para cada bloque, el receptor valida identidad, generación, manifiesto, índice, posición, longitud, hash y capacidad. Escribe en el temporal privado autorizado, sincroniza bytes y la referencia al objeto según el adaptador, y registra offset, estado y evidencia en una transacción SQLite condicionada a la fase vigente. El ACK se emite después del commit durable según §8.1. Solo el prefijo verificado se puede ofrecer como recuperable. El checkpoint de transferencia registra el offset lógico. El checkpoint WAL mueve cambios del WAL a la base principal y se gestiona aparte.

| Fallo | Reconciliación |
| --- | --- |
| Antes o durante la verificación o escritura | Mantener el checkpoint previo. Validar su prefijo y truncar el exceso propio. |
| Después de escribir o sincronizar, antes del commit | Descartar el sufijo sin checkpoint aunque su hash coincida. |
| Durante el commit | Reabrir y resolver según el estado durable de SQLite. Validar el prefijo correspondiente antes de admitir continuación. |
| Después del commit, antes de ACK o con ACK perdido | Conservar el offset durable. El receptor confirma ese prefijo al reconciliar y el emisor reenvía únicamente lo pendiente por la vía permitida. |
| Checkpoint incompatible con longitud o hash original | Invalidar la recuperación, limpiar el parcial propio inválido y conservar los archivos confirmados. |

`IOSink.flush()` entrega datos pendientes a su consumidor y es insuficiente como prueba de sincronización a disco. `RandomAccessFile.flush()` documenta sincronización del archivo. El adaptador debe demostrar que su operación es adecuada para el tipo de archivo, la creación de referencias y los fallos contemplados. En SQLite, WAL con `synchronous=FULL` sincroniza el WAL al confirmar la transacción según su VFS, independiente del temporal. El orden sincronización de bytes → commit SQLite → ACK permite reconciliar la frontera; SQLite abarca sus propias escrituras [R13, R28–R29].

Un cierre cooperativo puede cerrar recursos y registrar la suspensión. Una muerte abrupta deja solo los efectos durables previos. La pérdida de energía puede afectar cachés, dispositivo y entradas de directorio. La comprobación mínima posterior cubre cierre y muerte de proceso en ambos sistemas. Una garantía frente a pérdida de energía exige experimentos adicionales por destino y dispositivo.

Registrar posteriormente `sqlite_version()`, `journal_mode` efectivo, `synchronous` en conexiones escritoras, claves foráneas, conexiones reales y política de checkpoint WAL. SQLite documenta el defecto WAL-reset bajo determinadas escrituras o checkpoints concurrentes desde varias conexiones. La corrección está en SQLite 3.51.3 y posteriores, con backports 3.44.6 y 3.50.7. Se verificará el motor cargado y la presencia del arreglo, además de mantener el único escritor lógico. La versión de un paquete Dart no identifica por sí sola la de ese motor [R30].

La barrera anticipada guarda clave ordenada del lote, digest inmutable, actor, commandId, huella de parámetros y resultado mínimo. La reserva se acota según API. Los mandos de operaciones admitidas conservan reserva propia. TTL y borrado de historial no liberan una barrera reutilizable. Los recibos detallados se reservan antes del consentimiento y se compactan cuando pierden elegibilidad comprobada y no sirven a otro efecto atribuible. La barrera mínima permanece independiente de los recibos.

### 9.4. Publicación de archivo y confirmación idempotente

El journal ratificado registra las fases internas `PREPARED`, `PUBLISHED` y `CONFIRMED`. El adaptador de destino debe demostrar staging privado o pendiente, operación de visibilidad sin reemplazo y evidencia persistente que ligue inequívocamente intención y objeto final. Se comprueba la capacidad **antes de aceptar**. Si falta una garantía, solicitar un destino alternativo autorizado conforme a RF-16/20. La verificación del archivo completo se aplica también a archivos vacíos o copias entre volúmenes.

| Fase | Evidencia y acción |
| --- | --- |
| `PREPARED` | Persistir intención por operación, elemento, identidad, digest, token local de publicación, destino permitido y referencia temporal. Preparar o reservar el objeto privado/pendiente mediante identidad atribuible al token. Antes del cambio de visibilidad debe quedar durable el vínculo con el objeto. Un fallo al crearlo antes de guardar su referencia exige que el adaptador pueda localizarlo como propio después del cierre, o ese mecanismo de destino queda inhabilitado. |
| `PUBLISHED` | Tras verificar tamaño y SHA-256 de la copia que se hará visible y sincronizarla según el adaptador, ejecutar publicación sin reemplazo. Registrar la referencia final y evidencia de propiedad del mismo objeto. Si hay una colisión posterior a validar, elegir un nombre seguro alternativo bajo la misma intención y actualizar la reserva durable antes de intentarlo. |
| `CONFIRMED` | Confirmar en SQLite el resultado local de archivo y su evidencia antes de responder. Conservar evidencia mínima para contestar de manera idempotente y reconciliar una pérdida de respuesta según §9.2. |

Un identificador nativo, URI estable con evidencia de creación propia o resultado de una operación exclusiva ligado a un token son candidatos por plataforma, sujetos a prueba. El nombre, tamaño o hash, juntos o separados, comprueban atributos o integridad, pero por sí solos no prueban propiedad. El usuario puede acceder al archivo confirmado mediante mecanismos del sistema. Solo se abre por acción explícita del usuario.

**Punto decisivo.** Antes de admitir el cambio de visibilidad, un commit de cancelación bloquea publicar. Si la visibilidad ya se admitió, la cancelación queda pendiente para ese archivo mientras se resuelve el efecto. Una publicación exitosa y atribuible se confirma de forma durable antes de resolver la cancelación restante. Si se demuestra que la visibilidad nunca ocurrió, la cancelación puede ganar y limpiar el staging propio. La recepción del ACK por el emisor queda fuera de esa decisión. El árbitro puede procesar otras decisiones acotadas mientras espera este efecto; el turno afectado sigue reservado.

**Reapertura.** Una intención sin publicación comprobada conserva el staging válido solo mientras proceda. Reconciliar un objeto final propio y verificado desde `PREPARED` si el cambio de visibilidad ocurrió antes de registrarlo. En `PUBLISHED` comprobar evidencia y completar `CONFIRMED`. En `CONFIRMED` responder con el resultado durable cuando la reconciliación esté autorizada. Limpiar huérfanos únicamente cuando su pertenencia y falta de recuperación válida se puedan demostrar. Si el resultado de visibilidad es indeterminado, preservar el objeto y la evidencia, impedir duplicación o sobrescritura, y abstenerse de confirmar, republicar o eliminar automáticamente. La cancelación puede invalidar el resto del lote y el contexto de transmisión, manteniendo evidencia hasta resolver el resultado local. El emisor aplica el estado no confirmado si carece de recuperación válida que lo aclare.

En Windows se evaluará staging en el mismo volumen y operación final nativa sin reemplazo. Entre volúmenes se prepara y verifica la copia en staging de destino antes de hacerla visible [R34]. En Android pueden evaluarse almacenamiento privado con acceso mediante URI y `MediaStore.Downloads` con `IS_PENDING`. SAF solo será destino cuando el proveedor demuestre las capacidades de esta sección [R14]. La técnica de identificación del objeto, la durabilidad de su referencia y la limpieza de huérfanos deben comprobarse por destino.

Conservar el nombre original autenticado hasta 1024 B UTF-8 según la API, separado del nombre lógico, el nombre local seguro y la referencia privada. El adaptador preserva el vínculo con el manifiesto, resuelve colisiones sin reemplazo y demuestra las restricciones reales de cada destino Windows/SAF.

### 9.5. Estabilidad de fuentes en Android y Windows

Al obtener turno, `SelectionService` compara la fuente con la selección revisada y prepara un manifiesto que representa esos bytes. Usar, según la capacidad del origen, una referencia con estabilidad demostrable durante preparación y envío, una revisión incremental que compare con evidencia de contenido ya revisado, o un snapshot privado tomado por stream cuando haga falta inmovilizar el contenido. La revisión incremental detecta divergencias frente a un digest y necesita una referencia estable o snapshot si existe una ventana de cambio antes de solicitar. Tamaño, mtime y nombre sirven como señales auxiliares. Ante cambios, evidencia insuficiente o lectura inconsistente, solicitar una nueva revisión o selección antes de enviar el manifiesto. Si solo es posible dar a revisar la fuente estable al adquirir turno, hacerlo en esa fase. El hash por bloque en transmisión y la verificación de tamaño, SHA-256 y estabilidad de fuentes pendientes siguen siendo obligatorios. Los archivos con recibo durable verificado no requieren original.

En Android, `ACTION_OPEN_DOCUMENT` y los permisos URI persistibles permiten retomar acceso cuando el proveedor lo concede. Un `content://` se abre con `ContentResolver`. Un proveedor puede entregar un descriptor no seekable o contenido remoto. Leer secuencialmente y descartar localmente el prefijo verificado si falta seek. Si no se puede leer offline o el permiso se pierde, pedir selección accesible y verificar contenido idéntico para continuar. En Windows se verifica el handle de la ruta autorizada y sus capacidades, incluidos cambios, bloqueo y permisos. Una referencia abierta no prueba estabilidad si otros procesos pueden modificarla.

Los snapshots de origen se crean solo según la capacidad y necesidad del lote activo mediante fragmentos acotados. Su cómputo y copia validan los límites de archivo y lote y la reserva física disponible en §9.6. Se guardan en espacio propio, vinculados al lote y con límite por operación y espacio total reservado del dispositivo. El emisor puede conservar el snapshot necesario para una suspensión válida. Se limpia al finalizar, cancelar, invalidar o vencer y se reconcilia en el próximo inicio según propiedad y contexto. Si la reserva no alcanza, se informa y se solicita una fuente o selección alternativa.

### 9.6. Cuotas y limpieza

| Reserva | Aplicación y recuperación |
| --- | --- |
| Contexto recuperable | Ambos roles reservan un contexto lógico antes de la autorización inicial. El emisor lo prevé antes de solicitar y el receptor antes de aceptar. La suma de contextos suspendidos y reservas de operaciones nuevas debe permitir suspender la activa dentro del máximo de 10. Reanudar actualiza el mismo contexto y reserva. |
| Parcial receptor | Máximo de 1 GiB de parciales conservados por dispositivo. Contabilizar parciales válidos y crecimiento reservado para el archivo en curso, hasta su tamaño autorizado. Una continuación reutiliza su propio prefijo y reserva, cobrando únicamente el crecimiento necesario. Los resultados ya publicados quedan fuera de esta cuota. Si un staging se convierte en el parcial recuperable, se cuenta como tal una sola vez. Las copias de staging se incluyen en el espacio físico. |
| Espacio físico | Receptor: temporal, staging de destino, coexistencia con copia final donde aplique, y margen para persistencia. Emisor: fuentes temporales propias cuando se requieran, y margen de metadatos. Comprobar el espacio de cada volumen o proveedor que intervenga. |
| Persistencia de cierre | Dimensionar y reservar capacidad de escritura para checkpoint, estado de suspensión, cancelación y resultados de SQLite/WAL. Candidato a demostrar: margen preventivo por volumen y reserva física liberable que se mantenga para el cierre. Medir esa capacidad e inyectar disco lleno y errores de commit antes de acreditar durabilidad. |

El coordinador valida capacidad al admitir, reanudar y antes de aceptar más datos. Las reservas durables se reconstruyen desde contexto, journal y temporales propios al reabrir. Una reserva vencida, inválida o sin dueño se libera después de reconciliar. Durante una falta de espacio se detienen nuevas escrituras, se preserva el último checkpoint íntegro y se intenta registrar el resultado con la estrategia de cierre. Un fallo de persistencia impide reconocer un cambio como durable. Se informa el resultado conocido y se reconcilia al abrir. Si el contexto ya no es válido, se invalida y se limpia el parcial propio según la SDD. Las recuperaciones válidas ajenas se conservan. El espacio libre reportado puede cambiar por actividad externa.

La vigencia lógica y la retención física se distinguen en §9.7. El parcial propio retenido y su contexto siguen contando en las cuotas. Expiración comprobable, cancelación, revocación o invalidez demostrada inician la limpieza atribuible.

### 9.7. Política D de evidencia temporal y vencimiento

**Ratificación humana del 07/12/2026.** RN-16, ratificada en SDD v1.1 y conservada en v1.2, incorpora el cálculo estimado y la retención privada con vigencia indeterminada. El diseño usa reloj civil local con comprobaciones básicas y conserva el heartbeat persistente. Se acepta expresamente que el sistema depende de la fiabilidad del reloj del equipo y puede pasar por alto manipulaciones.

| Situación | Evidencia y vencimiento |
| --- | --- |
| Suspensión registrada | Si existe un instante fiable de suspensión efectiva, guardarlo con motivo y persistir vencimiento = instante + 24 h. El heartbeat anterior conserva solo su valor de evidencia histórica. |
| Suspensión inferida por muerte abrupta | Recuperar la última evidencia local de actividad **válida, durable y fiable** de la última generación autorizada inicial o efectivamente reanudada. Guardar su instante como referencia conservadora, origen, motivo y vencimiento estimado = referencia + 24 h. El instante real de suspensión queda desconocido. La interfaz informa que el tiempo disponible puede ser inferior a 24 h desde el cierre real. |
| Referencia o comparación indeterminada | Cuando falte una referencia válida o se detecte una inconsistencia que impida comprobarla, bloquear continuación, explicar el motivo, ofrecer cancelación y conservar cualquier vencimiento ya fijado. |
| Reinicio, cola y negociación fallida | Reconciliar de forma idempotente la misma suspensión y el mismo vencimiento. Usar el reloj de la reapertura para comprobar vigencia, sin tomarla como origen del plazo. |

**Heartbeat y persistencia.** `TransferCoordinator` agenda muestras durante una operación efectivamente activa en primer plano, con **30 s como intervalo candidato de investigación**. Antes de admitirlas comprueba turno, fase, generación y evidencia de trabajo autorizado en progreso. El acto durable de aceptación inicial con offset cero puede aportar la primera evidencia una sola vez. Una aplicación abierta, un socket, una espera sin progreso o una negociación por sí solos carecen de valor como actividad. El heartbeat es persistencia local, separada de descubrimiento, diagnóstico y autorización.

La primera referencia se escribe junto con la autorización inicial conocida por cada extremo (§9.2). Si el emisor perdió la respuesta de aceptación, el contacto manual autenticado puede aclarar la decisión del receptor. Si faltan pruebas temporales locales fiables, el contexto sigue indeterminado y bloquea continuar. Tras una continuación, la generación nueva solo puede producir evidencia de actividad para otro plazo después de acreditarse reanudación efectiva. El coordinador detiene el temporizador y cierra la admisión de muestras al suspender, cancelar, resolver el terminal o cerrar. La persistencia actualiza evidencia con guardas transaccionales de identidad de lote, generación, fase vigente y secuencia o versión creciente. El instante corresponde a la observación del trabajo, incluso si el commit se retrasa. Ante fallo, conserva la última muestra confirmada. Una señal tardía no modifica la suspensión, el vencimiento ni una generación más nueva. Si compite con suspensión, la transacción que registra la suspensión fija su instante y cierra la admisión de evidencia para ese plazo. Se reutiliza el adaptador transaccional de §9.3, con confirmación exitosa de SQLite WAL/FULL como condición de evidencia registrada y con pruebas posteriores de muerte de proceso y disco lleno.

Un checkpoint durable puede aportar la muestra cuando prueba actividad válida del rol y la generación, y el puerto de reloj proporciona un instante fiable. Registrar ambos en el mismo commit y omitir el heartbeat redundante dentro de la ventana de muestreo. Otras transacciones de avance, como el inicio efectivo o una transición verificable del journal, pueden aportar evidencia bajo la misma regla. Si falta progreso o falla el almacenamiento, la distancia temporal entre muestras durables puede superar el intervalo candidato. La evidencia temporal conserva separado el offset durable y jamás autoriza saltar bloques, emitir un ACK prematuro ni publicar contenido.

**Reanudación efectiva.** La continuación mantiene el vencimiento anterior hasta ejecutar trabajo de transferencia real con la sesión nueva y acreditarlo duraderamente. Registrar esa transición por generación junto con el primer avance verificable aplicable, como un nuevo checkpoint, evidencia local de progreso confirmada por el receptor o la verificación final registrada de un archivo vacío. Una negociación, reserva, solicitud o confirmación humana por sí sola carece de ese efecto. La evidencia debe vincular un inicio efectivo al plazo vigente y a la misma generación. Si se pierde el proceso sin evidencia durable suficiente del avance, la recuperación conserva el plazo anterior y el último offset receptor validado. Una continuación que solo concilia confirmaciones y registra su resultado terminal completa sin iniciar otra ventana. Una nueva suspensión posterior a un inicio efectivo acreditado puede fijar un vencimiento nuevo según la tabla. La marca de inicio por generación ordena la evidencia temporal y carece de valor como permiso de sesión.

**Datos conceptuales.** La clave de operación enlaza el lote, la generación causal local y su evidencia de actividad. Guardar el último instante durable en UTC, origen y versión de la muestra, marca de inicio efectivo si existe, tipo y motivo de suspensión, referencia UTC, fiabilidad y vencimiento fijado. Una suspensión inferida conserva su referencia de evidencia y deja desconocido el instante de suspensión. La indeterminación puede coexistir con un vencimiento ya fijado. El modelo conserva la evidencia mínima suficiente bajo las guardas de generación, fase y orden. Las muestras monotónicas son transitorias. Los campos del diagrama son conceptuales.

**Relojes y reinicios.** Durante la ejecución, el puerto ofrece un reloj monotónico para intervalos y programación del heartbeat. El reloj civil del sistema da instantes UTC y se usa para comprobar vigencia en condiciones normales. Al reabrir la aplicación o reiniciar el dispositivo se comparan únicamente instantes persistidos en UTC y la hora del sistema. El diseño omite guardar ticks, reconstruir épocas monotónicas o reconstruir el tiempo perdido. `Stopwatch` es candidato para medir intervalos del proceso y `DateTime.toUtc()` para representar el instante en UTC [R38–R39].

Si el UTC actual es anterior a una evidencia durable que debe precederlo, como la última actividad válida o la suspensión registrada, y ello impide verificar el plazo, marcar la vigencia como indeterminada. Una lectura civil posterior a esa evidencia puede superar la comprobación básica incluso después de una manipulación indetectable. Un cambio de zona horaria solo modifica la presentación. Cada extremo comprueba su vigencia local. Una fecha del otro par carece de autoridad para ampliar el plazo. El funcionamiento es offline, sin NTP, verificación temporal externa ni protocolos criptográficos de tiempo.

**Retención con vigencia indeterminada.** Conservar en privado únicamente el prefijo propio validado y la evidencia mínima. Contabilizar el contexto y sus bytes dentro de los 10 contextos suspendidos y 1 GiB de parciales por dispositivo. Mostrar el motivo del bloqueo y ofrecer cancelación definitiva. La retención física puede superar las 24 h e incluso prolongarse indefinidamente si la vigencia sigue indeterminada y el usuario no cancela. La continuación permanece bloqueada. Cuando vuelve a ser posible comprobar la vigencia, comparar con el mismo vencimiento, sin recalcularlo. Si todavía no se había podido fijar y se dispone de una referencia original válida, aplicar la regla correspondiente de la tabla. Admitir una nueva solicitud manual solo si está vigente y cumple el resto de las autorizaciones. Limpiar el parcial al comprobar expiración o por cancelación, revocación o invalidez demostrada. Conservar archivos confirmados y otros parciales válidos. Si la retención agota la capacidad, rechazar nuevas operaciones que necesiten reserva adicional.

## 10. Tratamiento de errores, tiempos y observabilidad

### 10.1. Clasificación de errores

Errores tipados de dominio/aplicación con código estable, mensaje localizado y metadatos no sensibles. Los adaptadores traducen excepciones de I/O, sockets, HTTP, SQLite y plugins; no exponen stacks, claves o rutas privadas a otros pares. `docs/api.md` fijará códigos y respuestas de protocolo.

| Familia | Comportamiento |
| --- | --- |
| Entrada inválida, tamaño o protocolo no admitido | Rechazo antes de operación sensible. |
| No disponible o conexión fallida antes de aceptar | Informar error; sin permiso de recuperación autorizado. |
| Ocupado | Cabeza espera reintento manual/cancelación, sin adelantar otros lotes. |
| Rechazo/expiración de solicitud | No iniciar contenido con permiso vencido o inexistente. |
| TLS, identidad o manifiesto discrepante | Bloquear intercambio; invalidar recuperación si corresponde, sin bypass. |
| Desconexión, inactividad o cierre tras autorización | Interrumpida recuperable si existe contexto válido; liberar recursos. |
| Cuota/espacio/permisos | Rechazar si no puede autorizar/continuar; si error terminal durante recepción, detener y limpiar parcial inválido. No eliminar parciales ajenos. |
| Corrupción o hash/tamaño incorrecto | No publicar; invalidar parcial y detener lote; conservar confirmados. |
| Confirmación perdida | No afirmar éxito ni iniciar archivo siguiente; reconciliar si contexto válido; si indeterminado terminal, no confirmada. |
| Cancelación | Persistir, invalidar permisos, limpiar local y comunicar al otro extremo cuando sea posible. |

Los errores no determinan por sí solos si un contexto es recuperable: debe evaluarse evidencia persistida y reglas de la SDD. En casos no especificados no se inventa una transición; se revisará el contrato de API.

### 10.2. Parámetros de diseño

| Parámetro | Valor de referencia | Estado |
| --- | --- | --- |
| Tamaño máximo de archivo | 500 MiB | Aprobado en SDD |
| Lote | 10 archivos / 1 GiB | Aprobado en SDD |
| Cola y operación activa | 10 pendientes / 1 activa por dispositivo | Aprobado en SDD |
| Contextos suspendidos y parciales | 10 / 1 GiB por dispositivo | Aprobado en SDD |
| Vigencia QR | 120 s desde generación | Aprobado en SDD |
| Recuperación | 24 h desde suspensión fiable o evidencia durable válida cuando procede estimación | SDD v1.2, RN-16. La retención por vigencia indeterminada tiene un ciclo distinto. |
| Bloque lógico | 2 MiB = 2 097 152 bytes | Ratificado en arquitectura; trasladar al contrato API |
| Anuncio UDP | cada 3 s | Nuevo candidato de arquitectura |
| Objetivo de descubrimiento / expiración | 10 s / 15 s | Referencias RNF-05, no ratificadas |
| Conexión | 5 s | Referencia RNF-06 |
| Decisión inicial/continuación | 60 s | Referencia RNF-06 |
| Inicio de primer/siguiente archivo | 30 s | Referencia RNF-06 |
| Inactividad de transmisión | 30 s | Referencia RNF-06 |
| Heartbeat de actividad local | 30 s | Intervalo candidato sujeto a medición. No es un timeout ni una cota de error. |
| Puerto UDP / HTTPS | 45454 / 45455 | Candidatos configurables |

Se recomienda conservar inicialmente los tiempos de la SDD para ensayos y ratificarlos en API. Los plazos de solicitud no corren mientras un lote espera en cola; cada plazo de fase se controla a partir del evento definido por el contrato dentro de la operación activa, sin consumir el plazo de decisión humana durante preparación de hashes. No hay timeout total de transferencia mientras avanza. Expiración de presencia no equivale por sí sola a fallo de una conexión autenticada activa. El plazo de recuperación sí sigue corriendo durante la cola de continuación.

### 10.3. Métricas

El motor emite snapshots con bytes procesados, bytes únicos confirmados, retransmitidos, estado de archivo y lote, duración activa y tiempos de cola/suspensión. El porcentaje de lote se calcula por bytes; para total 0 se utiliza archivos confirmados/total. En recuperación se reajusta al offset durable. Velocidad promedio = bytes transmitidos / segundos activos, indicando si incluye retransmisiones; la convención exacta de numerador y separación de bytes útiles se fijará en investigación/API. Tiempo restante se estima solo con datos suficientes y no se presenta en pausa o espera como velocidad activa. El BDD usa 1 048 576 bytes en 4 s = 262 144 bytes/s como fixture, no benchmark real. Los logs se conservan localmente, con identificadores de prueba, sin contenido ni secretos.

## 11. Plataformas, interfaz y estructura del código

### 11.1. Plataformas mínimas ratificadas

| Plataforma | Base de diseño | Motivo / límite |
| --- | --- | --- |
| Android | Android 10 (API 29) o superior | Reduce variantes de almacenamiento legado y permite evaluar MediaStore pendiente; es el mínimo de producto ratificado, no el mínimo de Flutter. Android API 28 e inferiores quedan fuera del soporte del MVP. |
| Windows | Windows 11 x64, edición con soporte vigente | Reduce matriz de pruebas y facilita un entorno mantenido; Windows 10 y ARM64 quedan fuera de la matriz de soporte obligatoria del MVP; no se afirma incompatibilidad técnica absoluta ni compatibilidad probada. |

Flutter documenta soporte de Windows 11 y Android API 29 [R15]. Registrar como tarea de implementación fijar y comprobar `minSdk = 29` en Android y el artefacto Windows 11 x64. El `targetSdk` de Android se decide aparte y condiciona permisos y restricciones de red. El scaffolding v0.3/v0.4 hereda los valores de Flutter. Verificar el manifiesto/artefacto resultante, soporte API 29 y x64 de cada plugin y ejecutor y un Android posterior. Mantener el mínimo ratificado y evaluar una alternativa de dependencia si no lo admite. Probar ambos sentidos Android ↔ Windows.

Android: permisos de red y cámara solo cuando correspondan, SAF y almacenamiento privado; comprobar reglas de acceso LAN según targetSdk, incluida la protección de Android 17 cuando resulte aplicable [R16]. No solicitar acceso general a archivos. Windows: limitar escucha y reglas de firewall al ejecutable/puertos y redes privadas locales que el usuario autorice [R17]; nunca desactivar firewall. Probar pérdida de red, cambio de adaptador, bloqueo de puerto y permisos. La aplicación no debe requerir una cuenta externa ni descargar modelos para escanear QR durante el uso (seleccionar variante offline del lector Android).

### 11.2. Interfaz y navegación

Material 3 y UI adaptativa de Flutter; navegación compacta en Android y panel lateral en escritorio según tamaño disponible, sin cambiar el significado de estados. ViewModels para inicio/dispositivos, envío, solicitud entrante, transferencias/cola, historial, diagnóstico y configuración. La solicitud entrante se presenta mediante un mecanismo de navegación central en primer plano, no depende de la pantalla en la que esté el usuario. Accesibilidad: estados y errores mediante texto/icono además de color, controles diferenciados de pausa/cancelación y soporte de teclado en Windows. El diseño visual definitivo queda fuera de esta arquitectura.

### 11.3. Organización propuesta del código

Se conserva la aplicación Flutter existente en `Aplicacion/local_drop/`. No crear un segundo proyecto ni mover carpetas en esta fase. Los nombres son una propuesta de estructura para cuando se implemente, no archivos creados.

```text
Aplicacion/local_drop/
  lib/
    main.dart
    app/
      bootstrap.dart
      navigation.dart
    presentation/
      home/
      devices/
      send/
      incoming/
      transfers/
      history/
      diagnostics/
      settings/
      shared/
    application/
      ports/
      identity/
      discovery/
      pairing/
      transfers/
      recovery/
      diagnostics/
    domain/
      devices/
      transfers/
      recovery/
      policies/
      errors/
    infrastructure/
      network/
      persistence/
      files/
      security/
      qr/
      platform/
  test/
    unit/
    integration/
    widget/
    fixtures/
  integration_test/
  android/
  windows/
docs/
spec/
evidencias/
.github/workflows/
```

Dentro de `presentation` se agrupan Views, ViewModels y estados por funcionalidad. Dentro de `application/transfers` se alojan coordinación y puertos/casos de uso relacionados; `domain/transfers` contiene reglas y entidades sin I/O. No crear carpetas vacías de forma automática. Los adaptadores nativos se ubican en las plataformas correspondientes y se conectan por platform channels cuando haga falta [R18]. El código del servidor MCP será una herramienta de desarrollo separada de la app; la carpeta definitiva se decidirá en `docs/mcp.md`.

## 12. Tecnologías y dependencias candidatas

Fuentes consultadas el 07/12/2026. Verificar antes de seleccionar versiones: soporte Android API 29 y Windows 11 x64, requisitos de SDK y permisos, licencia y avisos de seguridad directos y transitivos, revisiones de los mantenedores, ejecutor y binarios nativos. Las versiones observadas durante la auditoría son referencias documentales. La integración debe demostrar operación offline, incluidos cámara Android con modelo empaquetado, lectura de imagen y acceso a archivos.

| Necesidad | Tecnología propuesta | Alternativa / condición |
| --- | --- | --- |
| UI y estado | Flutter/Dart, ChangeNotifier + Streams (ratificado) | Riverpod/Bloc solo con necesidad demostrada. |
| UDP, HTTPS, archivos | `dart:io` | TLS nativo o biblioteca revisada si no cumple autenticación previa/bilateral. |
| Persistencia | Drift sobre SQLite (ratificado); paquetes de integración y generación por seleccionar, p. ej. `drift_flutter` | `sqflite` + FFI solo como contingencia sujeta a revisión; validar executor, migración, WAL y FULL. |
| SHA-256 | `crypto` | Biblioteca estándar del adaptador nativo si procede; hash incremental comprobado con vectores conocidos. |
| Selección de archivos | `file_picker` como candidato | Adaptador SAF nativo si no conserva URI/permiso o genera copias incontroladas. |
| QR generación | `qr_flutter` | Renderizador equivalente local. |
| QR cámara Android | `mobile_scanner`, variante bundled | No depender de descarga de modelo; verificar mínimo Android. |
| QR desde imagen Android/Windows | `qr_code_dart_decoder` | Decodificador local alternativo si falla compatibilidad o mantenimiento; limitar tamaño y píxeles. |
| Identidad y secretos | `flutter_secure_storage` como candidato para secretos pequeños, o adaptadores nativos | Android Keystore y Windows DPAPI/CNG según estrategia TLS. No asumir que una clave no exportable de Keystore puede cargarse en `SecurityContext`. |
| Pruebas | `flutter_test`, `integration_test`, dobles Dart propios | Herramienta BDD de ejecución solo si aporta valor; parser Gherkin ya usado para documentos no implementa pasos Dart. |

Las referencias [R19–R25] documentan los paquetes candidatos. Verificar licencia, actividad del repositorio, historial de releases, mantenedores, dependencias transitivas, avisos de seguridad, permisos, SDK y soporte de plataformas. Las claves TLS pueden requerir protección en reposo con Keystore/DPAPI y material en memoria mientras se carga el contexto, o TLS nativo con clave no exportable; `docs/seguridad.md` decidirá la alternativa y su riesgo [R26–R27]. No crear certificados ni primitivas criptográficas caseras. Evitar añadir paquetes exclusivamente por conveniencia o aceptar código generado sin revisión.

## 13. Seguridad, pruebas e investigación

### 13.1. Límites de confianza

| Frontera | Control arquitectónico |
| --- | --- |
| LAN no confiable → descubrimiento | Datagramas acotados, validación, sin otorgar confianza ni exponer datos sensibles. |
| Par no verificado → emparejamiento | Zona pública restringida, prueba bilateral y confirmación humana. |
| Par confiable → transferencia | TLS autenticado previo a contenido, autorización efímera de manifiesto específico y verificación en cada operación. |
| Nombre/manifiesto remoto → disco | Validación, identificadores locales, no sobrescritura ni rutas remotas. |
| UI y adaptadores → estado de dominio | Coordinador y reglas de transición; ningún adaptador puede autoautorizar contenido. |
| Agentes/MCP → entorno de desarrollo | Herramienta de diagnóstico separada, datos sintéticos, mínimo privilegio y revisión humana; sin acceso a claves ni archivos privados reales. |

`docs/seguridad.md` desarrollará modelo de amenazas, controles y pruebas negativas. Los parciales son privados y las claves quedan bajo almacén seguro. Los archivos confirmados se guardan en el destino admitido elegido por el usuario. ADR-13 conserva el diagnóstico del producto independiente de agentes y MCP. Las herramientas académicas y el banco TLS se componen fuera de la aplicación y de su release.

### 13.2. Estrategia de verificación de arquitectura

| Nivel | Casos prioritarios | Técnica |
| --- | --- | --- |
| Unidad | Límites, estados, FIFO, transiciones, expiración, cálculo de métricas, offsets, hashes | Dart puro, reloj falso, fixtures sintéticos. |
| Integración de adaptadores | Instancia primaria, offset cero, reserva/cierre por disco lleno, flush/commit/ACK, journal, muerte de proceso, colisiones de destino y pérdida de permisos | Directorios y bases aislados, pruebas nativas e inyección de fallo por etapa. |
| Integración de red | Bind antes de anunciar, UDP, HTTPS y control durante carga, solicitudes cruzadas, autorización, idempotencia y certificado bilateral | Dos pares aislados, control de relojes y certificados sintéticos del adaptador bajo prueba. |
| UI y flujo | Selección, consentimiento, progreso, pausa/cancelación, historial | Pruebas de widgets y al menos un flujo automatizado con servicios adecuados. |
| Dispositivos reales | Android → Windows y Windows → Android, QR, firewall, desconexión, cierre y recuperación | Evidencias físicas; mismo sistema cuando haya equipos. |
| Seguridad | Identidad previa a datos, revocación, ausencia o discrepancia de certificados, replay, límites y release sin banco provisional | Pruebas negativas, inspección de artefactos y revisión de dependencias, claves y permisos. |
| Rendimiento | Streams vs buffer completo, archivos grandes, memoria y coste de checkpoints | Ensayo controlado, mediciones de ambos extremos. |

RNF-11 se comprobará mediante reglas de dependencia, propiedad de estado y revisión de contratos. RNF-12 exige trazabilidad, pruebas unitarias, de integración y al menos un flujo principal automatizado. La [matriz de arquitectura](../evidencias/arquitectura/matriz-trazabilidad-v1.2.md) relaciona los 102 identificadores normativos y líneas BDD con ADR y responsables. Las pruebas funcionales, instrumentación y comprobación de adaptadores quedan para etapas posteriores.

### 13.3. Investigación aplicada

Experimento principal: comparar transferencia con lectura completa frente a procesamiento por streams en condiciones equivalentes de archivo sintético, red, hardware, integridad y protocolo. La variante de buffer completo se aísla en banco de pruebas, no en la aplicación de producción; usar tamaños seguros para la RAM disponible y medir memoria pico de emisor/receptor, duración extremo a extremo y throughput. Separar fases de preparación, transferencia, persistencia y verificación, e incluir el coste real de flush y confirmación por bloque. Probar stream de 500 MiB sin exigir buffer de ese tamaño. Como extensión medir bytes reenviados y duración de recuperación frente a reiniciar desde cero, y coste de checkpoint comparando 1, 2 y 4 MiB en un banco aislado, con 2 MiB como configuración ratificada del MVP. Medir latencia de ACK, commits, memoria y bytes reenviados; los tamaños alternativos son únicamente experimentales. Cambiar el tamaño de producción exigiría revisión explícita de ADR/API y compatibilidad de manifiestos/checkpoints. `docs/investigacion.md` recogerá metodología, repeticiones, resultados, límites, commits y errores reales del agente. No se han ejecutado ensayos ni se reportan cifras inventadas.

### 13.4. Verificaciones derivadas del bloque de 2 MiB

- Cubrir 0 bytes, B−1 (2 097 151 bytes), B, B+1 (2 097 153 bytes), múltiplos de B y 500 MiB, además de los tamaños y límites exigidos por AC-11. Comprobar cantidad de bloques, longitud final, offsets, hashes, ausencia de bloques ficticios y aceptación de archivos de 1 MiB.
- Para AC-17, los 350 MiB del fixture BDD equivalen a 175 bloques completos y el offset sigue siendo 367 001 600 bytes. Restan 75 bloques completos en el archivo de 500 MiB. Para el fixture de progreso de 8 MiB, el prefijo durable de 2 MiB es un bloque completo; el MiB adicional no durable se descarta y el progreso vuelve al 25 %. Los fixtures de métricas de 1 MiB no representan el tamaño de bloque.
- Simular fallo dentro del bloque, después de flush y antes de commit, después del commit y antes del ACK, pérdida de confirmación de archivo, último bloque corto y cancelación concurrente. La autoridad es el prefijo durable validado por el receptor; conservar archivos confirmados y exigir nueva autorización conforme a SDD.
- Probar que tamaños menores o mayores declarados de forma incompatible, offsets no alineados salvo el final exacto, índices fuera de rango y longitud de bloque errónea se rechazan antes de escribir contenido inválido. El contrato de errores corresponde a API.

Estas verificaciones complementan la planificación de pruebas; no sustituyen ni modifican `spec/escenarios.feature`. El BDD corregido conserva sus ejemplos y etiquetas parametrizables, que permiten esta selección de B. No se han ejecutado estas pruebas.

## 14. Registro de decisiones arquitectónicas (ADR)

Los 13 ADR conservan sus decisiones. ADR-06 incorpora el contrato definitivo de seguridad v1.0 y API v1.1. Su cierre técnico depende de los siete spikes y del artefacto de release.

| ADR | Decisión | Estado | Alternativa descartada o contingencia | Consecuencia / validación |
| --- | --- | --- | --- | --- |
| ADR-01 | P2P con servidor HTTPS embebido en cada par | Ratificado | Servidor central / relay | Listener en reposo, arranque reconciliado y pruebas cruzadas. |
| ADR-02 | MVVM + dominio puro + puertos/adaptadores | Ratificado | MVC, MVVM sin dominio, Clean estricta | Aislamiento y testabilidad; revisar dependencias y responsabilidades. |
| ADR-03 | ChangeNotifier y streams con DI por constructor | Ratificado | Framework de estado adicional | Menos dependencias; observar UI bajo carga. |
| ADR-04 | Broadcast UDP periódico, deduplicación y expiración | Ratificado; parámetros API pendientes | mDNS/multicast, escaneo de red | Simple para LAN IPv4; probar redes y permisos. |
| ADR-05 | REST/JSON de control y bloques binarios HTTPS secuenciales | Ratificado; contrato API pendiente | Stream único + ACK separado, TCP propio | Control durante carga y confirmaciones reconciliables. |
| ADR-06 | TLS básico solo en banco aislado; MVP con TLS 1.3 mutuo, perfiles ALPN P/T y confirmación T en socket efectivo | Diseño documental ratificado; abierto técnicamente | TLS nativo o biblioteca mantenida si el adaptador Dart no cumple | Demostrar ambas direcciones, separación P/T, gate efectivo, control, recursos, vigencia y ausencia del banco en release. |
| ADR-07 | Coordinador único, cola FIFO y máquina explícita | Ratificado | Coordinación independiente por proceso/pantalla | Generaciones, barreras de efectos, heartbeat local y validación temporal básica según RN-16. |
| ADR-08 | Streams y bloques lógicos de 2 MiB | Ratificado: 2 MiB | Buffer completo, bloque variable, referencia de 1 MiB | Menos ACK y commits; granularidad de recuperación más gruesa y mayor buffer. Incorporar en API y medir. |
| ADR-09 | SQLite/Drift, WAL FULL, checkpoint después de sincronizar bytes | Ratificado, con verificación técnica pendiente | JSON, `sqflite`+FFI (contingencia) | Offset cero, evidencia temporal en UTC y reutilización de commits aplicables. |
| ADR-10 | Journal de publicación y marcadores idempotentes | Ratificado; publicación nativa por verificar | Rename simple y ACK sin registro | Evidencia del objeto, transición de visibilidad y prueba de fallos. |
| ADR-11 | Fuentes autorizadas por SAF y archivos Windows | Ratificado; permisos y adaptadores por verificar | Permiso global o precarga a RAM | Referencias estables, revalidación y destinos de capacidad demostrable. |
| ADR-12 | Android API 29+ y Windows 11 x64 como mínimos | Ratificado (ambas plataformas) | Matriz más amplia Android/Windows | Reducir variantes; comprobar equipos, SDK y plugins. |
| ADR-13 | Herramientas de agente/MCP fuera del runtime | Ratificado | Agente requerido para transferencia | Flujo offline, separación de privilegios; documentar MCP/Skill. |

## 15. Trazabilidad arquitectónica y riesgos

### 15.1. Matriz de requisitos

| Requisitos | Diseño correspondiente | Aceptación relacionada |
| --- | --- | --- |
| RF-01–02, RF-20 | Identidad, visibilidad, preferencias y SQLite (§4, §9) | AC-01, 08 |
| RF-03–05, RF-23 | UDP, contacto, QR (§6) | AC-02, 15 |
| RF-06–07 | TLS, emparejamiento, repositorio de confianza (§6.4, §13) | AC-03, 15, 20 |
| RF-08–11 | Selección, manifiesto, consentimiento y límites (§7, §9) | AC-04, 05, 07, 11, 14 |
| RF-12–16 | Motor, bloques, progreso, cancelación, hash y publicación (§7–10) | AC-04, 06, 07, 09, 11–14, 17 |
| RF-17 | Errores tipados y recuperación (§8–10) | AC-05–07, 12, 18, 20 |
| RF-18–19 | Historial, estado durable y reconciliación (§9) | AC-08, 12, 16, 19 |
| RF-21–22 | Diagnóstico y métricas (§10) | AC-09 |
| RF-24 | Árbitro y FIFO (§8) | AC-13, 16, 22 |
| RF-25–27 | Suspensión, reanudación, checkpoints, expiración y cuotas (§8–9) | AC-06, 17–22 |
| RNF-01–02 | Plataformas y P2P offline (§3, §11) | AC-04, 10 |
| RNF-03–06 | Límites, streams, parámetros y red (§6–10) | AC-02, 05, 11, 13, 15, 22 |
| RNF-07–08 | Identidad, autorización y validación (§6, §9, §13) | AC-03, 07, 15, 20 |
| RNF-09–10 | UI reactiva, evidencia temporal persistente y resultado exacto, estimado o indeterminado (§5, §9.7, §11) | AC-08, 09, 16, 19, 21 |
| RNF-11–12 | Separación, DI y pruebas (§3–5, §13) | Revisión de arquitectura/código y estrategia de pruebas |
| RNF-13–14 | Privacidad, métricas y recuperación (§9–10, §13) | AC-08, 17–22 |
| RF-25–27, RN-16 y FL-08 | Evidencia durable por generación, comprobación UTC en cada extremo, plazo exacto o estimado, bloqueo y retención indeterminada (§8.4, §9.2, §9.7) | AC-21, AC-22 y escenarios temporales de la SDD v1.1. |

### 15.2. Riesgos y validación posterior al diseño

| Riesgo | Nivel | Mitigación y condición de salida |
| --- | --- | --- |
| TLS bilateral sin CA externa y con IP cambiante | Alto | Contrato de seguridad y spike en ambas plataformas; rechazo de identidades inválidas antes de datos sensibles. El banco TLS básico no reduce este riesgo ni cierra el hallazgo de viabilidad. |
| Publicación sin sobrescritura y crash entre archivo/SQLite | Alto | Journal, identificadores de propiedad, staging seguro y fallos inyectados; validar destinos Android/Windows antes de aceptarlos. |
| Permisos SAF persistibles o fuente no seekable | Alto | Referencia URI válida, lectura secuencial o staging acotado, reselección idéntica; prueba de reinicio offline. |
| Checkpoints y disco lleno durante recepción | Alto | Reserva, flush, commit durable, reconciliación y pruebas de cuotas. |
| Evidencia temporal insuficiente, reloj alterado o demora del heartbeat | Alto | Probar coherencia básica, cambios civiles y de zona horaria, reinicios, fallos de commit y disco lleno. Medir el intervalo efectivo, memoria, rendimiento y energía en Android y Windows. Se acepta detección incompleta de manipulaciones. |
| FIFO, cancelación, confirmación y solicitudes cruzadas | Alto | Coordinador, eventos de sesión y pruebas deterministas de intercalación. |
| Carga de trabajo del MVP académico | Alto | Implementar por incrementos verificables y probar temprano los riesgos P0; no recortar alcance sin aprobación y actualización de SDD/BDD. |
| UDP bloqueado o permisos/firewall | Medio | Alternativas manual/QR, diagnóstico y pruebas LAN; no prometer superar aislamiento. |
| Rendimiento de ACK por bloque y hashes en UI | Medio | Medir coste de flush, latencia, memoria e isolates; ajustar solo tras evidencia. |
| Dependencia incompatible/no mantenida | Medio | Revisar SDK, licencia, mantenimiento, seguridad y prueba de compilación posterior. |

## 16. Decisiones pendientes y criterio de aprobación

| Documento / actividad | Debe concretar |
| --- | --- |
| `docs/api.md` | Contrato v1.1 ratificado documentalmente, incluido gate T y 19 endpoints. Verificar framing, límites, persistencia y control en sus adaptadores durante la fase técnica. |
| `docs/seguridad.md` | Diseño ADR-06 cerrado documentalmente con ALPN, autenticación bilateral, gate T y política de rutas. Restan comprobaciones de backend, plataformas, almacenamiento de claves y release. |
| Validación técnica del diseño | ARQ-01: identificar objeto propio y publicar de forma exclusiva. ARQ-08: dimensionar y probar reservas de almacenamiento. ARQ-14: fijar minSdk 29 y Windows x64. ADR-06: demostrar autenticación bilateral y protección de claves. |
| `docs/investigacion.md` | Instrumentación de memoria, overhead de ACK/checkpoints, tamaños y equipos. Evaluar frecuencia del heartbeat, máximo intervalo observado entre muestras durables, coste de commits, rendimiento y energía, incluyendo fallos de persistencia y la interacción con checkpoints. |
| `spec/plan.md` y `spec/tasks.md` | Secuencia de spikes y tareas implementables con dependencias, TDD, trazabilidad y evidencias; separar banco TLS básico y puerta de integración del adaptador definitivo. |
| `docs/mcp.md` y `AGENTS.md` | Herramientas de diagnóstico y Skill, permisos, instrucciones y límites de agentes. |

La ratificación normativa de ARQ-07 está incorporada a la SDD v1.1 y al BDD. La [revisión de cierre](../evidencias/arquitectura/cierre-v1.0.md) documenta la trazabilidad y las comprobaciones. Para aceptar el MVP quedan ARQ-01, ARQ-08, ARQ-14 y ADR-06, las comprobaciones de heartbeat y reloj, memoria, rendimiento y pruebas físicas Android–Windows. Su verificación corresponde a investigación, planificación e implementación posteriores.

## 17. Referencias técnicas

Consultadas el 07/12/2026. R01–R27 documentan las bases del diseño. R28–R37 respaldan la revisión 0.4. R31–R32 y R38–R40 documentan fuentes temporales consideradas. El diseño ratificado usa la política local simplificada de §9.7.

- [R01] Flutter, [Guide to app architecture](https://docs.flutter.dev/app-architecture/guide).
- [R02] Flutter, [Architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations).
- [R03] Dart, [RawDatagramSocket](https://api.dart.dev/dart-io/RawDatagramSocket-class.html).
- [R04] Dart, [HttpServer](https://api.dart.dev/dart-io/HttpServer-class.html) y [HttpClient](https://api.dart.dev/dart-io/HttpClient-class.html).
- [R05] Dart, [HttpServer.bindSecure](https://api.dart.dev/dart-io/HttpServer/bindSecure.html).
- [R06] Dart, [SecurityContext](https://api.dart.dev/dart-io/SecurityContext-class.html).
- [R07] Dart, [HttpRequest.certificate](https://api.dart.dev/dart-io/HttpRequest/certificate.html), [HttpClientResponse.certificate](https://api.dart.dev/dart-io/HttpClientResponse/certificate.html) y [badCertificateCallback](https://api.dart.dev/dart-io/HttpClient/badCertificateCallback.html).
- [R08] Dart, [File.openRead](https://api.dart.dev/dart-io/File/openRead.html), [RandomAccessFile](https://api.dart.dev/dart-io/RandomAccessFile-class.html) y [flush](https://api.dart.dev/dart-io/RandomAccessFile/flush.html).
- [R09] Dart, [HttpClientRequest](https://api.dart.dev/dart-io/HttpClientRequest-class.html).
- [R10] Pub.dev, [crypto](https://pub.dev/packages/crypto).
- [R11] Drift, [Supported platforms](https://drift.simonbinder.eu/platforms/) y [Native Drift](https://drift.simonbinder.eu/platforms/vm/).
- [R12] Dart, [Concurrency](https://dart.dev/language/concurrency) e [Isolates](https://dart.dev/language/isolates).
- [R13] SQLite, [PRAGMA statements: synchronous y journal_mode](https://sqlite.org/pragma.html).
- [R14] Android Developers, [Access documents and other files from shared storage](https://developer.android.com/training/data-storage/shared/documents-files) y [Access media files from shared storage](https://developer.android.com/training/data-storage/shared/media).
- [R15] Flutter, [Supported deployment platforms](https://docs.flutter.dev/reference/supported-platforms).
- [R16] Android Developers, [Local network permission](https://developer.android.com/privacy-and-security/local-network-permission).
- [R17] Microsoft Learn, [Windows Firewall](https://learn.microsoft.com/windows/security/operating-system-security/network-security/windows-firewall).
- [R18] Flutter, [Platform channels](https://docs.flutter.dev/platform-integration/platform-channels).
- [R19] Pub.dev, [drift_flutter](https://pub.dev/packages/drift_flutter).
- [R20] Pub.dev, [sqflite](https://pub.dev/documentation/sqflite/latest/).
- [R21] Pub.dev, [file_picker](https://pub.dev/packages/file_picker).
- [R22] Pub.dev, [qr_flutter](https://pub.dev/documentation/qr_flutter/latest/).
- [R23] Pub.dev, [mobile_scanner](https://pub.dev/packages/mobile_scanner).
- [R24] Pub.dev, [qr_code_dart_decoder](https://pub.dev/packages/qr_code_dart_decoder).
- [R25] Pub.dev, [flutter_secure_storage](https://pub.dev/documentation/flutter_secure_storage/latest/).
- [R26] Android Developers, [Android Keystore system](https://developer.android.com/privacy-and-security/keystore).
- [R27] Microsoft Learn, [CryptProtectData / DPAPI](https://learn.microsoft.com/en-us/windows/desktop/api/dpapi/nf-dpapi-cryptprotectdata).
- [R28] Dart, [IOSink.flush](https://api.dart.dev/dart-io/IOSink/flush.html) y [RandomAccessFile.flush](https://api.dart.dev/dart-io/RandomAccessFile/flush.html).
- [R29] Microsoft Learn, [FlushFileBuffers](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-flushfilebuffers).
- [R30] SQLite, [Write-Ahead Logging y defecto WAL-reset](https://sqlite.org/wal.html#the_wal_reset_bug).
- [R31] Android Developers, [SystemClock](https://developer.android.com/reference/android/os/SystemClock).
- [R32] Microsoft Learn, [Acquiring high-resolution time stamps](https://learn.microsoft.com/en-us/windows/win32/sysinfo/acquiring-high-resolution-time-stamps).
- [R33] Microsoft Learn, [Using named objects](https://learn.microsoft.com/en-us/windows/win32/sync/using-named-objects) y [CreateMutexW](https://learn.microsoft.com/en-us/windows/win32/api/synchapi/nf-synchapi-createmutexw).
- [R34] Microsoft Learn, [MoveFileExW](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-movefileexw) e [información de archivo por handle](https://learn.microsoft.com/en-us/windows/desktop/api/fileapi/ns-fileapi-by_handle_file_information).
- [R35] Dart, [SecureServerSocket.bind](https://api.dart.dev/dart-io/SecureServerSocket/bind.html). IETF, [RFC 9525, identidad de servicio en TLS](https://www.rfc-editor.org/info/rfc9525/).
- [R36] Dart, [conexiones TLS y proxies en HttpClient](https://api.dart.dev/dart-io/HttpClient-class.html), [connectionFactory](https://api.dart.dev/dart-io/HttpClient/connectionFactory.html) y [followRedirects](https://api.dart.dev/dart-io/HttpClientRequest/followRedirects.html).
- [R37] Dart, [StreamSubscription.pause](https://api.dart.dev/dart-async/StreamSubscription/pause.html).
- [R38] Dart, [Stopwatch](https://api.dart.dev/dart-core/Stopwatch-class.html).
- [R39] Dart, [DateTime.toUtc](https://api.dart.dev/dart-core/DateTime/toUtc.html).
- [R40] Microsoft Learn, [GetSystemTimePreciseAsFileTime](https://learn.microsoft.com/en-us/windows/win32/api/sysinfoapi/nf-sysinfoapi-getsystemtimepreciseasfiletime).
