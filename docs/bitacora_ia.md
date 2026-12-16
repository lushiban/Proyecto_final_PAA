Inicio de investigacion para poder contextualizarme con las redes y lo que voy a realizar en el proyecto.
prompt usado:

""
# Investigación científica y técnica para el desarrollo de LocalDrop: Adaptive File Transfer System

## 1. Rol

Actúa como un equipo interdisciplinario de investigadores y especialistas integrado por:

- Un investigador en ciencias de la computación.
- Un arquitecto de software.
- Un ingeniero especializado en redes informáticas y sistemas distribuidos.
- Un desarrollador senior especializado en Flutter, Dart, Android y Windows.
- Un especialista en ciberseguridad y criptografía aplicada.
- Un investigador en algoritmos y optimización computacional.
- Un especialista en Agentic Engineering y desarrollo asistido por inteligencia artificial.
- Un investigador académico especializado en revisión bibliográfica y citación APA 7.

Tu responsabilidad es realizar una investigación exhaustiva, crítica, rigurosa y técnicamente fundamentada que sirva como base para el diseño, desarrollo, verificación y defensa de un proyecto universitario de software.

No te limites a proporcionar definiciones generales. Necesito comprender los fundamentos, las alternativas tecnológicas, los mecanismos internos, las restricciones, las decisiones de ingeniería y las posibilidades reales de implementación.

---

## 2. Contexto académico

1. Identifica los requisitos obligatorios.
2. Identifica las restricciones técnicas y académicas.
3. Analiza los criterios de evaluación.
4. Identifica las oportunidades de investigación.
5. Determina cómo la investigación puede contribuir al cumplimiento de cada requisito.
6. Distingue entre las tecnologías obligatorias, las recomendadas y aquellas que representan decisiones propias del proyecto.

Ten especialmente en cuenta documentar:

- Qué se investigó y por qué es relevante.
- Las fuentes consultadas.
- Cómo se aplicó la investigación al proyecto.
- Los resultados obtenidos y sus limitaciones.
- La verificación de su funcionamiento y los errores del agente que fueron corregidos.

Como todavía no se ha implementado la aplicación, distingue claramente entre los resultados documentados por otras investigaciones, las hipótesis propias, las propuestas de implementación y los experimentos que deberán realizarse posteriormente.

No inventes resultados experimentales, commits, pull requests, pruebas realizadas ni errores del agente que todavía no hayan ocurrido.

---

## 3. Descripción del proyecto

### Nombre provisional

**LocalDrop — Adaptive File Transfer System**

### Idea

Desarrollar una aplicación multiplataforma mediante Flutter que permita transferir archivos directamente entre dispositivos cercanos, utilizando redes locales y mecanismos alternativos de conectividad, sin depender necesariamente de Internet, servicios de almacenamiento en la nube o servidores externos.

### Problema

Actualmente, la transferencia de archivos entre computadoras y dispositivos móviles suele depender de aplicaciones de mensajería, servicios externos, conexiones físicas o soluciones limitadas a determinados ecosistemas tecnológicos.

Además, determinadas redes institucionales, universitarias y públicas pueden restringir la comunicación directa entre dispositivos mediante mecanismos como AP Isolation, Client Isolation, segmentación de redes o filtrado de tráfico.

Esto puede impedir que aplicaciones convencionales de transferencia local funcionen correctamente.

### Solución preliminar

Construir una aplicación capaz de:

- Descubrir dispositivos compatibles.
- Establecer conexiones dentro de una red local.
- Permitir conexiones manuales mediante IP o códigos QR.
- Enviar y recibir archivos.
- Solicitar autorización antes de iniciar transferencias.
- Transferir archivos sin servicios externos.
- Verificar la integridad de la información.
- Proteger las comunicaciones.
- Gestionar errores y conexiones interrumpidas.
- Registrar un historial de transferencias.
- Analizar el rendimiento de la comunicación.
- Identificar problemas de conectividad.
- Proponer mecanismos alternativos cuando la red existente no permita la comunicación.

### Plataformas iniciales

- Android.
- Windows.

### Plataformas que podrían investigarse como ampliación

- Linux.
- macOS.
- iOS.
- Web.

### Tecnologías preliminares

- Flutter.
- Dart.
- SQLite.
- TCP/IP.
- UDP.
- HTTP/HTTPS.
- TLS.
- SHA-256.
- Platform Channels.
- Kotlin, cuando sea necesario acceder a funcionalidades nativas de Android.
- Codex.
- Model Context Protocol (MCP).
- Agent Skills.
- GitHub Actions.

Estas tecnologías son propuestas iniciales, no decisiones definitivas. Evalúa críticamente su conveniencia y plantea alternativas cuando existan mejores soluciones.

---

## 4. Objetivo general de la investigación

Realizar una revisión bibliográfica y técnica exhaustiva que permita determinar cómo diseñar, implementar, proteger, optimizar y verificar un sistema multiplataforma de transferencia de archivos entre dispositivos cercanos, capaz de adaptarse a diferentes condiciones de conectividad.

La investigación debe permitir responder:

- ¿Qué tecnologías necesitamos realmente?
- ¿Cómo funcionan internamente?
- ¿Qué alternativas existen?
- ¿Cuáles son sus ventajas y desventajas?
- ¿Qué restricciones presentan?
- ¿Cuáles son compatibles con Flutter?
- ¿Qué podemos implementar con Dart?
- ¿Qué requiere desarrollo nativo?
- ¿Qué funcionalidades son viables para un MVP universitario?
- ¿Qué funcionalidades representan oportunidades de investigación?
- ¿Cómo podemos comprobar experimentalmente que nuestras decisiones son correctas?
- ¿Qué elementos podrían diferenciar LocalDrop de las aplicaciones existentes?

---

# 5. Metodología de investigación

Realiza una investigación profunda mediante búsqueda activa en Internet, revisión bibliográfica y consulta de fuentes técnicas y académicas.

No respondas únicamente a partir de conocimiento previo.

Busca, abre, revisa y contrasta directamente las fuentes originales.

## 5.1. Fuentes prioritarias

Prioriza, en este orden y según el tipo de información:

### A. Documentación técnica oficial y estándares

- Internet Engineering Task Force (IETF).
- RFC Editor.
- IEEE.
- ACM.
- National Institute of Standards and Technology (NIST).
- World Wide Web Consortium (W3C).
- Wi-Fi Alliance.
- Bluetooth SIG.
- Android Developers.
- Microsoft Learn.
- Apple Developer Documentation.
- Flutter Documentation.
- Dart Documentation.
- SQLite Documentation.
- OWASP.
- GitHub Documentation.
- OpenAI y documentación oficial de Codex.
- Documentación oficial de Model Context Protocol.
- Documentación oficial de las bibliotecas utilizadas.

### B. Artículos científicos

Consulta publicaciones disponibles en:

- IEEE Xplore.
- ACM Digital Library.
- SpringerLink.
- ScienceDirect.
- USENIX.
- Scopus, cuando sea accesible.
- Google Scholar, como herramienta de descubrimiento.
- Revistas científicas especializadas en redes, seguridad, sistemas distribuidos e ingeniería de software.

Prioriza artículos revisados por pares, publicaciones científicas con DOI y trabajos de congresos reconocidos.

### C. Libros académicos y especializados

Investiga libros reconocidos sobre:

- Redes de computadoras.
- Sistemas distribuidos.
- Sistemas operativos.
- Criptografía.
- Seguridad informática.
- Arquitectura de software.
- Algoritmos.
- Ingeniería de software.

Identifica autores, edición, editorial, año, ISBN o DOI cuando corresponda.

### D. Repositorios de código abierto

Analiza repositorios relevantes como:

- LocalSend.
- Syncthing.
- PairDrop.
- Magic Wormhole.
- croc.
- Implementaciones de WebRTC.
- Bibliotecas oficiales o mantenidas de Flutter y Dart.
- Implementaciones relacionadas con descubrimiento de dispositivos, transferencia de archivos y conectividad P2P.

Cuando analices un repositorio, verifica:

- Autor u organización responsable.
- Licencia.
- Estado de mantenimiento.
- Documentación.
- Arquitectura.
- Protocolos empleados.
- Dependencias.
- Compatibilidad.
- Limitaciones.
- Versiones, etiquetas o commits relevantes.

No confundas la popularidad de un repositorio con la calidad científica de sus afirmaciones.

## 5.2. Criterios de selección de fuentes

Cada fuente debe evaluarse considerando:

- Autoridad del autor o institución.
- Calidad técnica.
- Existencia de revisión por pares, cuando corresponda.
- Actualidad.
- Relevancia directa para el proyecto.
- Verificabilidad de la información.
- Existencia de DOI, ISBN, RFC u otro identificador, cuando corresponda.
- Disponibilidad de documentación original.
- Consistencia con otras fuentes independientes.

No descartes fuentes clásicas por su antigüedad si constituyen referencias fundamentales.

Prioriza documentación reciente cuando se trate de APIs, bibliotecas, versiones de sistemas operativos, permisos, compatibilidad o tecnologías que evolucionan rápidamente.

## 5.3. Cantidad y profundidad

Aspira a consultar entre 50 y 90 fuentes relevantes y únicas, incluyendo documentación oficial, estándares, artículos científicos, libros y repositorios.

Esta cantidad es una meta orientativa, no una cuota que justifique incorporar referencias irrelevantes.

Prioriza la calidad sobre la cantidad.

Para los temas centrales, contrasta varias fuentes independientes cuando sea posible.

No incorpores fuentes que no hayas podido revisar. Si únicamente tienes acceso al resumen de un artículo, indícalo expresamente y no atribuyas al artículo conclusiones que no puedan verificarse mediante ese resumen.

Distingue claramente entre:

- Fuentes revisadas y utilizadas.
- Fuentes identificadas pero no accesibles.
- Lecturas adicionales recomendadas.

---

# 6. Ejes obligatorios de investigación

Desarrolla profundamente cada uno de los siguientes temas.

## Eje 1. Fundamentos de redes informáticas

Investiga:

- Modelo OSI.
- Modelo TCP/IP.
- Redes LAN, WLAN y WAN.
- Direcciones IPv4 e IPv6.
- Direcciones privadas y públicas.
- Subredes.
- Máscaras de red.
- Puertas de enlace.
- Puertos.
- DHCP.
- ARP.
- NAT.
- Sockets.
- Interfaces de red.
- Enrutamiento.
- Comunicación unicast, broadcast y multicast.

Explica cómo estos conceptos intervienen en una transferencia real entre una computadora Windows y un dispositivo Android.

Describe el recorrido de los datos desde la aplicación emisora hasta la aplicación receptora.

No te limites a presentar los modelos teóricos: relaciónalos con operaciones concretas que necesitará ejecutar LocalDrop.

---

## Eje 2. Protocolos de comunicación

Investiga y compara:

- TCP.
- UDP.
- HTTP/1.1.
- HTTP/2.
- HTTP/3.
- HTTPS.
- WebSockets.
- QUIC.
- Sockets TCP directos.
- WebRTC Data Channels.

Para cada protocolo explica:

- Funcionamiento interno.
- Propósito.
- Confiabilidad.
- Orden de entrega.
- Control de flujo.
- Control de congestión.
- Latencia.
- Sobrecarga.
- Seguridad.
- Compatibilidad con Flutter y Dart.
- Complejidad de implementación.
- Ventajas y desventajas para LocalDrop.

Determina qué protocolo resulta más conveniente para el MVP y cuáles podrían investigarse como alternativas avanzadas.

Aclara la diferencia entre protocolos de transporte, protocolos de aplicación y mecanismos de cifrado.

---

## Eje 3. Arquitecturas de comunicación y sistemas distribuidos

Investiga:

- Arquitectura cliente-servidor.
- Arquitectura peer-to-peer.
- Arquitecturas descentralizadas.
- Arquitecturas híbridas.
- Nodos y descubrimiento de pares.
- Comunicación directa e indirecta.
- Servidores locales embebidos.
- Señalización.
- Coordinación entre dispositivos.
- Gestión de conexiones.
- Tolerancia a fallos.
- Concurrencia.
- Idempotencia.

Analiza cómo una misma aplicación Flutter podría actuar simultáneamente como cliente y servidor.

Determina si LocalDrop debería considerarse una arquitectura P2P, cliente-servidor distribuida o híbrida, justificando técnicamente la clasificación.

---

## Eje 4. Descubrimiento automático de dispositivos

Investiga:

- UDP Broadcast.
- UDP Multicast.
- Multicast DNS (mDNS).
- DNS Service Discovery (DNS-SD).
- Bonjour.
- Zeroconf.
- Android Network Service Discovery.
- Descubrimiento mediante Bluetooth.
- Descubrimiento mediante códigos QR.
- Conexión manual mediante IP.
- Anuncios periódicos.
- Heartbeats.
- Expiración de dispositivos.
- Descubrimiento mediante servicios de señalización.

Compara los métodos considerando:

- Tiempo de descubrimiento.
- Confiabilidad.
- Consumo de recursos.
- Tráfico generado.
- Seguridad.
- Compatibilidad Android-Windows.
- Funcionamiento en redes restrictivas.
- Necesidad de permisos nativos.
- Facilidad de implementación.

Propón un mecanismo principal y uno alternativo.

Investiga específicamente cómo implementar cada alternativa en Flutter y Dart.

---

## Eje 5. Redes universitarias, públicas y restrictivas

Este eje es prioritario.

Investiga exhaustivamente:

- AP Isolation.
- Client Isolation.
- Wireless Client Isolation.
- VLAN.
- Segmentación de redes.
- Redes de invitados.
- Redes empresariales.
- WPA2/WPA3 Enterprise.
- IEEE 802.1X.
- eduroam.
- Filtrado de tráfico TCP y UDP.
- Bloqueo de multicast y broadcast.
- Firewalls.
- Restricciones entre subredes.
- Captive portals.

Explica por qué dos dispositivos conectados a la misma red Wi-Fi pueden no tener conectividad directa.

Diferencia entre:

1. Fallo del descubrimiento automático.
2. Bloqueo de conexiones TCP.
3. Restricciones del firewall del dispositivo.
4. Segmentación de red.
5. Aislamiento completo de clientes.
6. Permisos insuficientes de la aplicación.
7. Servicio receptor no disponible.

Investiga, utilizando exclusivamente documentación pública y oficial, las características conocidas de las redes inalámbricas de la Universidad San Francisco de Quito.

No afirmes que la universidad utiliza una configuración específica si no existe evidencia verificable.

Diseña pruebas legítimas y no intrusivas utilizando exclusivamente dispositivos propios o autorizados para determinar las condiciones de conectividad.

No propongas eludir controles de seguridad institucionales. Las alternativas deben respetar las políticas de red y utilizar conexiones independientes o mecanismos expresamente permitidos.

---

## Eje 6. Alternativas de conectividad independiente

Investiga tecnologías que permitan transferir archivos sin depender de una red universitaria o de un router externo.

### A. Hotspot convencional

- Hotspot Android.
- Hotspot de Windows.
- Redes privadas temporales.
- Funcionamiento sin acceso a Internet.
- Comunicación entre el dispositivo anfitrión y los clientes.
- Restricciones del sistema operativo.

### B. Android Local-Only Hotspot

Investiga específicamente:

- `WifiManager.startLocalOnlyHotspot()`.
- Funcionamiento.
- Versiones de Android compatibles.
- Permisos requeridos.
- Restricciones del hardware.
- Creación de redes sin Internet.
- Obtención del SSID y credenciales.
- Ciclo de vida de la red.
- Compatibilidad con dispositivos Windows.
- Integración con Flutter mediante Platform Channels.
- Limitaciones de mantener simultáneamente otras conexiones Wi-Fi.

Determina qué puede realizar automáticamente LocalDrop y qué acciones deben ser realizadas o autorizadas por el usuario.

### C. Wi-Fi Direct

Investiga:

- Arquitectura Wi-Fi P2P.
- Descubrimiento de dispositivos.
- Formación de grupos.
- Group Owner.
- Negociación de conexiones.
- Android Wi-Fi P2P API.
- APIs de Windows.
- Compatibilidad real entre Android y Windows.
- Restricciones de adaptadores y controladores.
- Seguridad.
- Rendimiento.
- Integración con Flutter.

### D. Otras tecnologías

Investiga:

- Bluetooth Classic.
- Bluetooth Low Energy.
- Wi-Fi Aware.
- Nearby Connections API.
- USB tethering.
- Redes ad hoc.
- Routers portátiles.
- WebRTC con ICE, STUN y TURN.
- Mecanismos de retransmisión mediante servidores.

Aclara cuáles son realmente compatibles entre Android y Windows, cuáles necesitan infraestructura externa y cuáles pueden funcionar completamente sin Internet.

No asumas interoperabilidad únicamente porque dos plataformas tengan APIs con nombres similares.

Elabora una matriz comparativa de todas las tecnologías.

---

## Eje 7. Diseño de protocolos de transferencia de archivos

Investiga protocolos, aplicaciones y mecanismos existentes relacionados con:

- HTTP File Transfer.
- FTP.
- SFTP.
- TFTP.
- WebDAV.
- rsync.
- BitTorrent.
- Syncthing.
- LocalSend Protocol.
- Magic Wormhole.
- Transferencias mediante WebRTC.

Analiza:

- Negociación inicial.
- Intercambio de metadatos.
- Versionado del protocolo.
- Identificadores de sesión.
- Autorización.
- Tokens temporales.
- Transferencia de datos binarios.
- Fragmentación a nivel de aplicación.
- Confirmaciones.
- Estados de transferencia.
- Cancelación.
- Reintentos.
- Timeouts.
- Recuperación de errores.
- Compatibilidad entre versiones.
- Verificación de integridad.

A partir de la investigación, propón un diseño inicial para un protocolo de aplicación denominado provisionalmente **LocalDrop Transfer Protocol (LDTP)**.

No inventes mecanismos criptográficos ni reemplaces innecesariamente protocolos estandarizados.

Incluye:

- Diagrama de secuencia.
- Máquina de estados.
- Posibles endpoints.
- Formato de mensajes.
- Estructura de metadatos.
- Gestión de errores.
- Validación de solicitudes.
- Criterios de aceptación.
- Decisiones pendientes.

---

## Eje 8. Transferencia eficiente de archivos y gestión de memoria

Investiga:

- Streams.
- Buffers.
- Chunking.
- Backpressure.
- Lectura y escritura progresiva.
- Procesamiento asíncrono.
- I/O no bloqueante.
- Concurrencia.
- Paralelismo.
- Dart Isolates.
- Event Loop de Dart.
- Gestión de memoria.
- Transferencias de archivos grandes.
- Sistemas de archivos en Android y Windows.

Analiza las diferencias entre cargar archivos completos en RAM y procesarlos progresivamente.

Investiga cómo implementar estas estrategias mediante:

- `dart:io`.
- `File.openRead()`.
- `Stream`.
- `IOSink`.
- `HttpClient`.
- `HttpServer`.
- Otras alternativas mantenidas y compatibles.

Diseña experimentos para medir:

- Consumo máximo de memoria.
- Utilización del procesador.
- Velocidad de transferencia.
- Tiempo total.
- Estabilidad.
- Comportamiento con diferentes tamaños de archivo.
- Efectos del almacenamiento y de la calidad de la conexión.

Diferencia los resultados encontrados en la literatura de los resultados que nosotros debemos medir.

---

## Eje 9. Compresión y optimización adaptativa

Investiga:

- Run-Length Encoding.
- Huffman Coding.
- LZ77.
- LZ78.
- DEFLATE.
- gzip.
- Brotli.
- Zstandard.
- Entropía de Shannon.
- Compresión sin pérdida.
- Compresibilidad de archivos.
- Estimación de compresión mediante muestreo.

Analiza cuándo resulta conveniente comprimir un archivo antes de transferirlo.

Considera:

- Tamaño original.
- Tamaño comprimido.
- Velocidad de la red.
- Tiempo de compresión.
- Tiempo de descompresión.
- Consumo de memoria.
- Consumo de CPU.
- Tipo de archivo.
- Archivos previamente comprimidos.

Desarrolla un modelo matemático que permita estimar cuándo una transferencia comprimida es más eficiente que una transferencia directa.

Investiga si sería viable implementar un algoritmo que seleccione automáticamente entre:

- Envío directo.
- Compresión rápida.
- Compresión de mayor eficiencia.

Evalúa qué bibliotecas pueden utilizarse en Flutter y cuáles requieren desarrollo nativo.

Determina si la compresión adaptativa constituye una oportunidad de investigación suficientemente interesante y viable para el proyecto universitario.

---

## Eje 10. Transferencias resilientes y recuperación ante fallos

Investiga:

- Resumable uploads.
- Transferencias parciales.
- Offsets de bytes.
- HTTP Range Requests y sus limitaciones para la reanudación de cargas.
- Protocolos de carga reanudable, como tus.
- Fragmentación a nivel de aplicación.
- Checkpoints.
- Archivos temporales.
- Hashes por bloque.
- Árboles de Merkle.
- Reintentos.
- Exponential Backoff.
- Timeouts.
- Detección de desconexiones.
- Persistencia de sesiones.
- Recuperación después de reiniciar la aplicación.

Analiza cómo evitar repetir una transferencia completa cuando una conexión falla.

Propón una arquitectura para transferencias reanudables y determina si es razonable incorporarla en el MVP o en una ampliación.

---

## Eje 11. Ciberseguridad y criptografía aplicada

Investiga:

- Confidencialidad.
- Integridad.
- Disponibilidad.
- Autenticación.
- Autorización.
- SHA-256.
- SHA-3.
- BLAKE3.
- HMAC.
- AES-GCM.
- ChaCha20-Poly1305.
- TLS 1.2 y TLS 1.3.
- Certificados digitales.
- Certificados autofirmados.
- Public Key Infrastructure.
- Certificate Pinning.
- Intercambio de claves.
- Emparejamiento mediante códigos QR.
- Verificación de huellas digitales.
- Almacenamiento seguro de credenciales.

Diferencia claramente:

- Hashing.
- Cifrado.
- Firmas digitales.
- Autenticación.
- Verificación de integridad.

Determina cómo establecer comunicaciones cifradas y autenticadas entre dispositivos que no utilizan un servidor central.

Investiga mecanismos seguros de confianza inicial y emparejamiento.

Analiza las amenazas relevantes:

- Man-in-the-Middle.
- Suplantación de dispositivos.
- Replay attacks.
- Envíos no autorizados.
- Denegación de servicio.
- Agotamiento de almacenamiento.
- Archivos maliciosos.
- Path Traversal.
- Sobrescritura de archivos.
- Manipulación de metadatos.
- Tokens comprometidos.
- Dependencias vulnerables.
- Exposición de datos mediante registros.

Propón un modelo de amenazas mediante STRIDE u otra metodología reconocida.

Incluye controles preventivos, mecanismos de detección, pruebas de seguridad y riesgos residuales.

No desarrolles algoritmos criptográficos propios destinados a proteger información real. Prioriza estándares, protocolos y bibliotecas mantenidas.

---

## Eje 12. Flutter y compatibilidad multiplataforma

Investiga detalladamente las capacidades de Flutter y Dart para implementar LocalDrop.

### Flutter y Dart

- `dart:io`.
- `Socket`.
- `ServerSocket`.
- `RawDatagramSocket`.
- `HttpServer`.
- `HttpClient`.
- `SecurityContext`.
- Streams.
- Isolates.
- Platform Channels.
- Method Channels.
- Event Channels.
- Flutter FFI.
- Plugins multiplataforma.

### Android

- Permisos de Internet y red local.
- Restricciones de versiones recientes.
- Scoped Storage.
- Storage Access Framework.
- Acceso a archivos seleccionados por el usuario.
- Permisos de dispositivos cercanos.
- Permisos Wi-Fi.
- Multicast.
- Servicios en segundo plano.
- Foreground Services.
- Ciclo de vida de aplicaciones.
- Restricciones de batería.
- Android Wi-Fi APIs.

### Windows

- Acceso a archivos.
- Firewall.
- Redes públicas y privadas.
- Conexiones entrantes.
- Sockets.
- Interfaces de red.
- Wi-Fi Direct.
- Hotspot móvil.
- APIs nativas.
- Compilación y distribución de aplicaciones Flutter.

### Bibliotecas

Evalúa bibliotecas potenciales para:

- Selección de archivos.
- Gestión de directorios.
- Almacenamiento SQLite.
- Hashing.
- Criptografía.
- Códigos QR.
- Descubrimiento de servicios.
- Conectividad.
- Gestión de permisos.
- Estado de la aplicación.
- Pruebas.
- Logging.

Verifica para cada biblioteca:

- Existencia real.
- Versión vigente.
- Plataformas soportadas.
- Licencia.
- Mantenimiento.
- Documentación.
- Dependencias.
- Vulnerabilidades conocidas.
- Limitaciones.
- Compatibilidad con las demás tecnologías.

Elabora una propuesta de stack tecnológico fundamentada.

---

## Eje 13. Arquitectura de software y persistencia

Investiga:

- MVVM.
- Clean Architecture.
- Arquitectura hexagonal.
- Principios SOLID.
- Repository Pattern.
- Strategy Pattern.
- State Pattern.
- Observer Pattern.
- Dependency Injection.
- Separación de responsabilidades.
- Máquinas de estados.
- Gestión reactiva de estado.
- SQLite.

Determina qué patrones aportarían valor real a LocalDrop y cuáles introducirían complejidad innecesaria.

Propón una arquitectura que permita separar:

- Presentación.
- Gestión de estado.
- Lógica de dominio.
- Descubrimiento.
- Conectividad.
- Transferencia.
- Seguridad.
- Integridad.
- Persistencia.
- Diagnóstico.
- Integraciones nativas.

Investiga cómo almacenar de manera segura:

- Historial de transferencias.
- Dispositivos conocidos.
- Identidades verificadas.
- Preferencias.
- Estados de transferencias.
- Métricas.
- Configuración.

Incluye diagramas de componentes, flujo de datos y un modelo preliminar de base de datos.

---

## Eje 14. Diagnóstico de redes y observabilidad

Investiga:

- Logging estructurado.
- Métricas.
- Telemetría local.
- Latencia.
- Throughput.
- Goodput.
- Jitter.
- Pérdida de paquetes.
- Tiempo de establecimiento de conexiones.
- Disponibilidad.
- Detección de anomalías.
- Diagnóstico de fallos.
- Health checks.

Analiza cómo desarrollar un centro de diagnóstico que permita identificar:

- Fallos de descubrimiento.
- Problemas de conectividad.
- Errores de autorización.
- Fallos de certificados.
- Puertos inaccesibles.
- Problemas de almacenamiento.
- Transferencias interrumpidas.
- Errores de integridad.

No afirmes que una causa concreta ha sido detectada si los indicadores disponibles solamente permiten plantearla como hipótesis.

Propón mecanismos de diagnóstico que puedan funcionar localmente sin recopilar información personal.

---

## Eje 15. Análisis de aplicaciones existentes y estado del arte

Realiza un análisis comparativo de soluciones existentes.

Incluye, cuando resulte pertinente:

- LocalSend.
- AirDrop.
- Quick Share.
- PairDrop.
- Syncthing.
- Magic Wormhole.
- croc.
- KDE Connect.
- LANDrop.
- Otras aplicaciones relevantes identificadas durante la investigación.

Para cada solución analiza:

1. Problema que resuelve.
2. Arquitectura.
3. Protocolos utilizados.
4. Método de descubrimiento.
5. Mecanismos de conexión.
6. Seguridad.
7. Compatibilidad.
8. Dependencia de Internet.
9. Funcionamiento en redes restrictivas.
10. Gestión de errores.
11. Rendimiento documentado.
12. Licencia, cuando corresponda.
13. Limitaciones.
14. Características que LocalDrop podría incorporar.
15. Características que podrían diferenciar nuestra propuesta.

No atribuyas características sin documentación verificable.

Cuando una aplicación sea propietaria y sus mecanismos internos no estén documentados públicamente, reconoce ese límite.

Determina si nuestra propuesta representa:

- Una implementación educativa de tecnologías conocidas.
- Una integración novedosa de tecnologías existentes.
- Una mejora funcional.
- Una propuesta experimental de optimización.
- Una innovación técnica potencial.

No afirmes que LocalDrop es una innovación inédita sin investigar adecuadamente el estado del arte.

---


## Eje 16. Pruebas, experimentación y verificación

Investiga metodologías para verificar sistemas de comunicación y transferencia de archivos.

Incluye:

- Pruebas unitarias.
- Pruebas de integración.
- Pruebas end-to-end.
- Pruebas de interoperabilidad.
- Contract Testing.
- Property-Based Testing.
- Fuzz Testing.
- Fault Injection.
- Chaos Engineering.
- Pruebas de rendimiento.
- Benchmarking.
- Pruebas de seguridad.
- Pruebas de regresión.

Diseña una matriz experimental que permita evaluar LocalDrop en:

- Redes domésticas.
- Redes institucionales autorizadas.
- Hotspots convencionales.
- Hotspots locales sin Internet.
- Conexiones manuales.
- Diferentes condiciones de señal.
- Diferentes tamaños de archivo.
- Diferentes tipos de archivo.
- Conexiones interrumpidas.
- Dispositivos Android y Windows.

Investiga herramientas gratuitas para realizar mediciones, como Wireshark, iperf3 y herramientas de análisis de Flutter.

Su utilización debe limitarse a redes y dispositivos propios o expresamente autorizados.

Propón procedimientos experimentales reproducibles, variables controladas y criterios de éxito.

---

# 7. Formato obligatorio para desarrollar cada eje

Para cada tema investigado utiliza la siguiente estructura:

## 7.X. Nombre del tema

### 1. Qué se investigó

Define el problema, concepto, tecnología o mecanismo estudiado.

### 2. Por qué es relevante

Explica su relación directa con LocalDrop y con los requisitos académicos.

### 3. Fundamentos teóricos

Desarrolla detalladamente sus principios, mecanismos internos y conceptos relacionados.

### 4. Estado del arte

Explica qué soluciones existen, qué se ha investigado y cuáles son las conclusiones documentadas en la literatura.

### 5. Alternativas tecnológicas

Presenta y compara las diferentes estrategias disponibles.

### 6. Aplicación en LocalDrop

Explica concretamente:

- Qué componente utilizaría la tecnología.
- Cómo se integraría.
- Qué bibliotecas podrían utilizarse.
- Qué dependencias existirían.
- Qué requeriría desarrollo nativo.
- Qué cambios introduciría en la arquitectura.

### 7. Ventajas y desventajas

Presenta un análisis crítico y comparativo.

### 8. Restricciones y limitaciones

Identifica:

- Restricciones técnicas.
- Restricciones de hardware.
- Restricciones del sistema operativo.
- Restricciones de red.
- Restricciones de seguridad.
- Costos.
- Complejidad.
- Dependencias.
- Incertidumbres.

### 9. Evidencia y resultados documentados

Presenta únicamente resultados respaldados por fuentes verificadas.

Distingue los resultados de terceros de nuestras propias hipótesis.

### 10. Propuesta experimental

Explica cómo podríamos comprobar la tecnología mediante prototipos o experimentos.

Incluye:

- Pregunta de investigación.
- Hipótesis.
- Variables independientes.
- Variables dependientes.
- Variables controladas.
- Materiales y herramientas.
- Procedimiento.
- Métricas.
- Criterios de éxito.
- Posibles amenazas a la validez.

### 11. Decisión preliminar

Determina si la tecnología debería:

- Incorporarse al MVP.
- Implementarse mediante un prototipo previo.
- Utilizarse como línea de investigación.
- Reservarse para una ampliación.
- Descartarse justificadamente.

### 12. Fuentes utilizadas

Identifica las fuentes principales mediante citas APA 7 y asegúrate de incorporarlas en la bibliografía final.

---

# 8. Identificación de oportunidades de innovación

Una vez realizada la investigación, identifica al menos diez oportunidades potenciales para diferenciar LocalDrop de otras aplicaciones.

Considera especialmente:

- Conectividad adaptativa.
- Selección automática de mecanismos de conexión.
- Creación de redes privadas temporales.
- Diagnóstico inteligente de conectividad.
- Compresión adaptativa.
- Selección dinámica del tamaño de los buffers.
- Transferencias reanudables.
- Verificación incremental de integridad.
- Optimización de transferencias simultáneas.
- Emparejamiento descentralizado.
- Priorización de transferencias.
- Análisis de calidad de la conexión.
- Optimización del consumo energético.
- Observabilidad local.
- Herramientas de diagnóstico asistidas por agentes.

Para cada oportunidad presenta:

- Idea.
- Problema que resuelve.
- Estado del arte.
- Fundamento científico.
- Diferencia respecto a soluciones existentes.
- Viabilidad técnica.
- Dificultad.
- Tecnologías necesarias.
- Posibles algoritmos.
- Restricciones.
- Riesgos.
- Propuesta de implementación.
- Método de verificación.
- Potencial académico.
- Valor práctico.

Evalúa si cada propuesta constituye una innovación real, una integración de técnicas existentes o una adaptación educativa.

---

# 9. Propuestas de investigación académica

Genera al menos diez posibles líneas de investigación para el proyecto.

Cada propuesta debe incluir:

1. Título académico.
2. Problema de investigación.
3. Pregunta de investigación.
4. Justificación.
5. Hipótesis.
6. Fundamentos teóricos.
7. Fuentes científicas principales.
8. Aplicación concreta en LocalDrop.
9. Metodología experimental.
10. Variables.
11. Métricas.
12. Resultados esperados como hipótesis, no como hechos.
13. Limitaciones.
14. Viabilidad.
15. Riesgo técnico.
16. Aporte académico.
17. Complejidad estimada.

Compara las propuestas mediante una matriz multicriterio.

Considera:

- Profundidad computacional.
- Originalidad.
- Viabilidad.
- Utilidad.
- Facilidad de verificación.
- Disponibilidad de fuentes.
- Tiempo y esfuerzo de implementación.
- Riesgo de desarrollo.
- Compatibilidad con los requisitos de la asignatura.

Selecciona las tres líneas más interesantes y desarrolla una recomendación fundamentada.

No es necesario incorporar todas las líneas de investigación al producto.

---

# 10. Análisis de viabilidad previo al desarrollo

Identifica todos los riesgos técnicos que deberían comprobarse antes de comprometerse con la arquitectura definitiva.

Diseña prototipos de prueba de concepto (Proof of Concept) para verificar:

- Comunicación TCP entre Android y Windows.
- Ejecución de un servidor HTTP dentro de Flutter.
- Transferencia real de archivos.
- Descubrimiento mediante UDP.
- Descubrimiento mediante mDNS.
- Comunicación mediante un hotspot.
- Creación de un Local-Only Hotspot en Android.
- Compatibilidad del hotspot con Windows.
- Comportamiento en redes restrictivas.
- Transferencias sin acceso a Internet.
- Lectura progresiva de archivos.
- Verificación mediante SHA-256.
- Comunicación TLS con identidad verificada.
- Persistencia multiplataforma.
- Recuperación ante desconexiones.

Para cada prueba indica:

- Qué incertidumbre resuelve.
- Conocimientos necesarios.
- Implementación mínima.
- Dependencias.
- Pseudocódigo o fragmentos ilustrativos, si aportan claridad.
- Procedimiento.
- Resultado esperado.
- Criterio de aceptación.
- Posibles causas de fallo.
- Decisión que podríamos tomar según el resultado.

Establece puntos de decisión que permitan abandonar tecnologías inviables antes de invertir demasiado esfuerzo en ellas.

Prioriza los experimentos según su capacidad de reducir incertidumbre.

---

# 11. Propuesta arquitectónica y definición del MVP

A partir de los resultados de la investigación, propón al menos tres arquitecturas alternativas:

### Arquitectura A: MVP conservador

Transferencia local mediante HTTP/HTTPS, descubrimiento y conexión manual, utilizando redes existentes o hotspots configurados por el usuario.

### Arquitectura B: sistema adaptativo

Transferencia local con mecanismos de diagnóstico y creación de redes privadas temporales, cuando las plataformas lo permitan.

### Arquitectura C: sistema avanzado

Integración de tecnologías adicionales como Wi-Fi Direct, optimización adaptativa, transferencias reanudables u otros mecanismos cuya viabilidad haya sido fundamentada.

Puedes modificar estas arquitecturas si la investigación identifica opciones mejores.

Para cada alternativa incluye:

- Diagrama de arquitectura.
- Componentes.
- Tecnologías.
- Dependencias.
- Ventajas.
- Desventajas.
- Riesgos.
- Compatibilidad.
- Seguridad.
- Complejidad.
- Costo.
- Capacidad de ampliación.
- Estrategia de pruebas.

Finalmente, recomienda una arquitectura inicial y define:

- Alcance del MVP.
- Requisitos funcionales.
- Requisitos no funcionales.
- Funcionalidades obligatorias.
- Funcionalidades recomendadas.
- Funcionalidades opcionales.
- Funcionalidades excluidas.
- Dependencias críticas.
- Criterios de aceptación.
- Limitaciones conocidas.

Mantén el alcance realista para un proyecto universitario desarrollado en pareja.

---

# 12. Plan de aprendizaje

No quiero únicamente saber qué implementar. También quiero comprender suficientemente las tecnologías para poder defender el proyecto y modificar el código generado por los agentes.

Construye una ruta de aprendizaje que incluya:

- Conocimientos previos.
- Conceptos fundamentales.
- Conceptos intermedios.
- Conceptos avanzados.
- Documentación que debo leer.
- Capítulos de libros recomendados.
- RFC relevantes.
- Artículos científicos esenciales.
- Repositorios que debo estudiar.
- Ejercicios prácticos.
- Pequeños proyectos experimentales.

Organiza el aprendizaje en tres niveles:

1. Conocimientos indispensables antes de comenzar.
2. Conocimientos que puedo adquirir durante el desarrollo.
3. Conocimientos avanzados para las ampliaciones.

Explica qué debería ser capaz de hacer y comprender después de estudiar cada tema.

Prioriza recursos accesibles y gratuitos cuando existan.

---

# 13. Citación académica obligatoria: APA 7

Todo el informe debe utilizar las normas APA, séptima edición.

## 13.1. Citas dentro del texto

Cada afirmación técnica o científica que dependa de una fuente externa debe acompañarse de su correspondiente cita dentro del texto.

Utiliza citas narrativas y parentéticas.

Ejemplos de formato:

- Autor (año) explica que…
- De acuerdo con Organización (año)…
- Esta tecnología presenta determinadas restricciones (Autor, año).
- Diversas investigaciones han analizado este problema (Autor, año; Autor, año).

Estos ejemplos ilustran únicamente el formato. No corresponden a fuentes reales.

No utilices solamente enlaces, notas al pie o números de referencia en sustitución de las citas APA.

Relaciona las afirmaciones con sus fuentes específicas, no coloques una única cita al final de una sección extensa cuando existan numerosas afirmaciones de distinto origen.

## 13.2. Citas textuales

Cuando una definición, explicación o afirmación requiera citar directamente una fuente:

- Reproduce exactamente el fragmento original.
- Utiliza comillas cuando corresponda.
- Incluye autor, año y página.
- Si no existen páginas, identifica el párrafo o apartado cuando sea posible.
- Verifica que el fragmento realmente aparezca en la fuente.
- Respeta los límites aplicables a la reproducción de textos protegidos por derechos de autor.
- Prioriza citas textuales breves y significativas.

Si presentas una traducción al español, identifícala como traducción propia y distingue la traducción del texto original.

No inventes citas textuales, páginas ni números de párrafo.

No conviertas una paráfrasis en una supuesta cita textual.

## 13.3. Artículos científicos

Incluye:

- Autores.
- Año.
- Título.
- Revista o congreso.
- Volumen.
- Número.
- Páginas o número de artículo.
- DOI, cuando exista.

Presenta el DOI mediante el formato:

`https://doi.org/...`

Verifica que el DOI corresponda exactamente a la publicación citada.

Si un artículo no tiene DOI, no inventes uno. Utiliza el identificador o URL estable apropiado.

## 13.4. Libros

Incluye:

- Autor.
- Año.
- Título.
- Edición, cuando corresponda.
- Editorial.
- DOI o URL, cuando corresponda.

Registra el ISBN en la matriz bibliográfica cuando esté disponible, aunque no sea un elemento habitual de la referencia APA 7.

## 13.5. Documentación oficial

Incluye:

- Autor personal o institucional.
- Fecha de publicación o actualización verificable.
- Título específico de la página.
- Nombre del sitio, cuando corresponda.
- URL directa.

Utiliza «s. f.» cuando no exista una fecha comprobable.

Incluye fecha de recuperación únicamente cuando corresponda según APA 7, especialmente en contenidos diseñados para cambiar continuamente.

No cites únicamente la página principal de una organización cuando la información provenga de una sección específica de su documentación.

## 13.6. RFC y estándares técnicos

Identifica:

- Autores u organización.
- Año.
- Título.
- Número del estándar o RFC.
- DOI o URL oficial.
- Estado del estándar.
- Documentos que lo actualicen o sustituyan, cuando corresponda.

Verifica si un RFC está vigente, actualizado u obsoleto.

## 13.7. Repositorios de software

Incluye:

- Autor u organización.
- Año o fecha de la versión consultada, cuando pueda verificarse.
- Nombre del software.
- Versión o referencia relevante.
- Identificación como software o código fuente.
- Plataforma de alojamiento, cuando corresponda.
- URL del repositorio o versión.

Cuando una afirmación se base en código específico, identifica el archivo, versión o commit correspondiente para facilitar su verificación.

## 13.8. Verificación bibliográfica

Antes de finalizar:

- Comprueba que todas las referencias existan.
- Comprueba que todos los DOI sean correctos.
- Comprueba que las URLs correspondan a las fuentes citadas.
- Verifica la correspondencia entre citas y referencias.
- Elimina referencias duplicadas.
- Corrige discrepancias en autores y fechas.
- No incluyas referencias utilizadas únicamente para aumentar la cantidad bibliográfica.

---

# 14. Matriz de revisión bibliográfica

Incluye una matriz que permita organizar las fuentes investigadas.

Utiliza las siguientes columnas:

| ID | Autor y año | Título | Tipo de fuente | Revista, editorial u organización | DOI, RFC, ISBN o URL | Tema investigado | Aporte principal | Aplicación en LocalDrop | Limitaciones | Nivel de evidencia |
|---|---|---|---|---|---|---|---|---|---|---|

Clasifica las fuentes considerando su naturaleza:

- Estándar técnico.
- Artículo revisado por pares.
- Libro académico.
- Documentación oficial.
- Repositorio de referencia.
- Informe técnico.
- Fuente complementaria.

Indica qué fuentes fueron revisadas completamente, cuáles parcialmente y cuáles solamente mediante su resumen.

Identifica las quince fuentes fundamentales que debería leer personalmente antes de comenzar el proyecto.

---

# 15. Estructura del informe final

Entrega un documento académico y técnico organizado de la siguiente manera:

1. Portada.
2. Resumen ejecutivo.
3. Introducción.
4. Planteamiento del problema.
5. Objetivos de investigación.
6. Análisis de Proyecto_Final.pdf.
7. Metodología de revisión bibliográfica.
8. Marco teórico.
9. Estado del arte.
10. Investigación de los ejes tecnológicos.
11. Comparación de tecnologías.
12. Análisis de aplicaciones existentes.
13. Análisis de redes restrictivas.
14. Alternativas de conectividad.
15. Seguridad y modelo de amenazas.
16. Arquitecturas propuestas.
17. Viabilidad técnica.
18. Oportunidades de innovación.
19. Propuestas de investigación académica.
20. Metodología experimental.
21. Stack tecnológico recomendado.
22. Definición preliminar del MVP.
23. Prototipos de prueba de concepto.
24. Plan de aprendizaje.
25. Hoja de ruta del desarrollo.
26. Riesgos y limitaciones.
27. Conclusiones.
28. Recomendaciones.
29. Matriz de revisión bibliográfica.
30. Referencias completas en formato APA 7.
31. Anexos técnicos.

Utiliza tablas, diagramas, pseudocódigo, modelos matemáticos y comparaciones cuando permitan comprender mejor las tecnologías.

Evita contenido repetitivo o superficial.

---

# 16. Documentación específica para el repositorio

Además del informe principal, proporciona propuestas preliminares de los siguientes documentos:

- `docs/propuesta.md`
- `docs/investigacion.md`
- `docs/arquitectura.md`
- `docs/seguridad.md`
- `docs/api.md`
- `docs/mcp.md`

Especialmente, `docs/investigacion.md` debe ajustarse a los requisitos del profesor.

En los apartados que todavía requieren implementación, pruebas, resultados o enlaces a commits, utiliza marcadores explícitos de información pendiente.

No presentes estos documentos como evidencia de trabajo ya realizado.

Incluye una matriz de trazabilidad que relacione:

- Requisito académico.
- Decisión técnica.
- Fuente que fundamenta la decisión.
- Componente de software.
- Prueba propuesta.
- Evidencia que deberá generarse.

---

# 17. Principios fundamentales

Durante toda la investigación:

- No inventes información.
- No inventes artículos científicos.
- No inventes DOI.
- No inventes bibliotecas.
- No inventes funciones ni APIs.
- No inventes resultados experimentales.
- No inventes características de aplicaciones existentes.
- No afirmes que una tecnología es compatible sin comprobarlo.
- No confundas una posibilidad teórica con una implementación demostrada.
- No confundas una red Wi-Fi con una conexión a Internet.
- No confundas un fallo de descubrimiento con aislamiento completo de dispositivos.
- No asumas que una arquitectura es segura únicamente porque utiliza cifrado.
- No recomiendes tecnologías simplemente porque son recientes o populares.
- No propongas mecanismos para eludir políticas de seguridad institucionales.
- Explica las incertidumbres.
- Contrasta las fuentes contradictorias.
- Justifica cada decisión importante.
- Distingue evidencia, interpretación, hipótesis y recomendación.

El objetivo es construir una base de conocimiento confiable que permita desarrollar software funcional, seguro y defendible.

---

# 18. Resultado esperado

Al finalizar la investigación, necesito poder responder con fundamento técnico y académico:

1. ¿Cómo funcionará LocalDrop internamente?
2. ¿Cómo se comunicarán Android y Windows?
3. ¿Qué protocolos utilizaremos y por qué?
4. ¿Cómo descubriremos los dispositivos?
5. ¿Cómo funcionará en redes restrictivas?
6. ¿Qué alternativas tendremos cuando falle la red?
7. ¿Podremos crear redes privadas temporales?
8. ¿Qué funcionalidades nativas necesitaremos?
9. ¿Cómo protegeremos las comunicaciones?
10. ¿Cómo verificaremos la integridad de los archivos?
11. ¿Cómo procesaremos archivos grandes?
12. ¿Cómo gestionaremos errores e interrupciones?
13. ¿Cómo mediremos el rendimiento?
14. ¿Qué algoritmos podrían mejorar las transferencias?
15. ¿Qué hará diferente a LocalDrop?
16. ¿Qué investigaremos como aporte académico?
17. ¿Qué debemos comprobar antes de comenzar el desarrollo?
18. ¿Cuál será el alcance realista del MVP?
19. ¿Cómo demostraremos que el proyecto funciona?

Quiero una investigación extensa, rigurosa, fundamentada, crítica, técnicamente aplicable y completamente referenciada en APA 7.

No reduzcas la profundidad para entregar una respuesta rápida. Si el alcance supera la capacidad de una sola respuesta, organiza el informe en partes coherentes, desarrolla tanto contenido verificable como sea posible e identifica claramente los apartados pendientes.

Entrega contenido sustantivo, no únicamente un índice, un plan de investigación o una lista de fuentes.

Comienza analizando Proyecto_Final.pdf y desarrollando la investigación.

""

## Registro de auditoría y corrección BDD — 2026-12-07

- **Fase y prompt de auditoría**. En planificación de LocalDrop, el usuario pidió una revisión independiente de los escenarios generados con ChatGPT. Indicó usar la SDD v1.0 como fuente normativa, contrastar propuesta y bitácora, analizar sintaxis y compilar con el parser oficial de Cucumber, verificar trazabilidad, coherencia, seguridad y casos límite, y solicitar aprobación antes de editar.
- **Herramientas**. Codex, PowerShell, Git, Node.js 24.20.0, npm 12.2.2, `@cucumber/gherkin` 43.0.0 y `@cucumber/messages` 35.0.0. Las dependencias del validador se instalaron en un directorio aislado tras verificar su disponibilidad. Se reutilizó esa instalación para comprobar ambas versiones.
- **Resultados iniciales**. El parser aceptó 1 funcionalidad, 15 reglas, 68 escenarios individuales y 29 esquemas. Se compilaron 186 casos y se identificaron 100 de 102 requisitos y referencias etiquetados. RNF-11 y RNF-12 se reservaron para revisión de arquitectura, código y estrategia de pruebas.
- **Problemas detectados en los escenarios previos**. Se documentaron 17 hallazgos, cinco de gravedad alta. Estos cinco afectaban la confirmación perdida entre archivos, la revocación con una operación activa, la revalidación al tomar turno, las cuotas durante la recuperación y la cancelación desconectada y sus carreras. También se identificaron etiquetas que no correspondían a las aserciones y casos ambiguos de pausa, QR, métricas y memoria.
- **Defecto real del chequeo auxiliar**. La primera comprobación clasificaba esquemas por las palabras clave del dialecto español. Informó falsos avisos de parámetros en escenarios individuales y cantidades inesperadas de compilación. El AST oficial mostraba el dialecto `en` y 29 nodos `Scenario Outline`. Se corrigió el chequeo para reconocer el dialecto del AST y se repitió la validación. Los avisos desaparecieron y los recuentos oficiales permanecieron iguales.
- **Decisión humana**. El usuario aprobó los resultados de la auditoría y autorizó corregir `spec/escenarios.feature`, generar evidencias y añadir este registro, conservando la especificación y la rama. La revisión humana de los cambios posteriores y la aprobación de la fase BDD siguen pendientes.
- **Modificaciones de Codex**. Se añadieron 24 definiciones y se conservaron las 97 originales. Se ajustaron pasos o ejemplos en 15, títulos en 34 y etiquetas en 61 de las originales. Se corrigieron los escenarios de los cinco hallazgos altos y se instrumentó en el diseño cómo observar UDP, QR, checkpoints, métricas funcionales y memoria. En un borrador, el parser detectó una coma unida a `And`. Se corrigió la palabra clave y se validó de nuevo el archivo completo. En la revisión de cuotas se retiró una variante de borrador que podía interpretarse como un cupo adicional para un contexto existente.
- **Verificación del agente**. Se ejecutó el [script de validación](../evidencias/bdd/validar-gherkin.cjs) sobre ambas entradas. El resultado posterior fue 86 escenarios individuales, 35 esquemas, 130 filas de ejemplos y 216 casos compilados, con cero errores de parser, desajustes de parámetros, referencias inválidas, definiciones sin trazabilidad o grupos de nombres compilados repetidos. Se mantuvieron 100 de 102 identificadores etiquetados. El SHA-256 de la SDD coincidió antes y después.
- **Evidencia y límites**. Quedaron el [informe inicial](../evidencias/bdd/auditoria-inicial.md), el [informe posterior](../evidencias/bdd/auditoria-posterior.md), la [matriz de cierre](../evidencias/bdd/matriz-cierre.md), los resultados del parser y las [instrucciones de reproducción](../evidencias/bdd/reproduccion.md). Las comprobaciones fueron documentales. Las transferencias, los dispositivos, las definiciones de pasos y las mediciones de memoria quedan pendientes.
- **Aprendizaje**. Validar sintaxis, compilar ejemplos y revisar el comportamiento son comprobaciones separadas. Una etiqueta identifica el criterio que debe buscarse. Son las condiciones, acciones y resultados observables los que permiten comprobarlo.

## Registro de auditoría y corrección de arquitectura v0.4 — 2026-12-07

- **Auditoría inicial.** Se contrastó la v0.3 con la SDD v1.0 y el BDD corregido en `planificacion_de_proyecto`. La auditoría comunicó 15 hallazgos (9 altos, 5 medios y 1 bajo) y dictamen «Requiere correcciones». El [resumen de auditoría](../evidencias/arquitectura/auditoria-inicial.md) conserva el hash y las referencias de la v0.3.
- **Decisión humana.** El usuario autorizó corregir la documentación y actualizarla a v0.4 bajo el alcance normativo existente. Se conservaron los doce ADR ratificados y ADR-06 parcial, con autenticación bilateral obligatoria para el MVP. La autorización para editar es previa a la aprobación de la v0.4, todavía pendiente.
- **Deficiencias detectadas.** El diseño inicial dejaba abiertos el punto decisivo de publicación y cancelación, la recuperación antes del primer bloque, la prueba de confirmación después del fin local, la barrera contra efectos tardíos, la exclusión entre procesos y el listener antes del contacto. También faltaban una política para tiempo incierto y reservas de cierre comprobables.
- **Correcciones realizadas por Codex.** Se especificaron instancia primaria, arranque reconciliado, turnos y efectos por generación, aceptación durable desde offset cero, retención de evidencia, journal con propiedad y staging protegido, reservas por rol, fuentes estables, HTTP directo y aislamiento del banco TLS. Se actualizaron los diagramas y se documentó la tarea de plataforma. [Matriz de cierre](../evidencias/arquitectura/matriz-cierre.md)
- **Herramientas y comprobaciones.** Git, PowerShell 7.7.0, Node.js 24.20.0, Mermaid oficial 11.16.0 y jsdom 26.1.0. Se analizaron los ocho diagramas y se rechazó el control negativo. Se corroboraron 102 identificadores, 121 definiciones y 216 casos concretos a partir de entradas BDD con los mismos hashes del parser oficial archivado. Se comprobaron los trece ADR, 250 bloques por archivo de 500 MiB y hasta 521 por lote con 2 MiB. Los SHA-256 de SDD y BDD permanecieron iguales. [Resultado de la validación](../evidencias/arquitectura/resultado-validacion.json)
- **Pendientes y limitaciones.** Quedan por aprobar los efectos observables de una política temporal conservadora, demostrar los destinos de publicación y dimensionar una reserva de cierre. La implementación de mTLS, la configuración mínima de plataformas, los contratos API/seguridad y las pruebas reales se difieren. La validación fue documental y sintáctica. [Decisiones pendientes](../evidencias/arquitectura/decisiones-pendientes.md)
- **Aprendizaje.** Ignorar un evento tardío protege la proyección del estado. La integridad también necesita gobernar el efecto externo y sus commits. La evidencia durable de consentimiento y confirmación tiene un ciclo de vida distinto del historial. Una propuesta conservadora de reloj puede acortar el plazo y necesita revisión humana.

## Registro de decisión y cierre documental de ARQ-07 — 2026-12-07

- **Aprobación humana.** El usuario aprobó la política D para ARQ-07: heartbeat persistente y vencimiento conservador ante suspensión de hora desconocida. Conservar la suspensión registrada permite respetar su instante exacto. Usar la última evidencia durable como límite evita que la reapertura amplíe la vigencia. Fechar por reapertura se descartó y la evidencia fiable de plataforma queda como complemento.
- **Compatibilidad y excepciones.** Se mantienen SDD v1.0 y BDD vigentes. Persisten las 24 h desde suspensión conocida, la FIFO y el consentimiento nuevo. El plazo estimado puede ser menor desde el cierre real y la retención con vigencia indeterminada puede prolongar la conservación física sin conceder permiso. Ambas excepciones quedan sometidas a aprobación normativa separada. [Texto anterior y propuesto](../evidencias/arquitectura/arq-07-propuesta-sdd.md)
- **Cambios de Codex.** Se documentó la candidata v0.5 con evidencia temporal por generación, registro inicial desde offset cero, comprobación de reanudación efectiva, continuidad de reloj, presentación y tratamiento de parciales indeterminados. Se actualizaron los diagramas, matrices y ADR-07/09 sin sustituir las decisiones previas. Los 14 casos adicionales quedaron en un archivo de propuesta.
- **Comprobaciones del agente.** Node.js 24.20.0 y Mermaid oficial 11.16.0 con jsdom 26.1.0. Ocho diagramas aceptados y control negativo rechazado. Se cotejaron 33 transiciones dibujadas con la SDD, 102 identificadores, 121 definiciones vigentes y 216 casos concretos. También se verificaron los 13 ADR, los 15 hallazgos, las cotas 250/521 y la estructura de los 14 casos propuestos. El primer cotejo auxiliar de estados separó una coma dentro de la anotación de `NoConfirmada` y marcó un falso desajuste. Se corrigió el chequeo y el cotejo quedó sin diferencias. [Salida v0.5](../evidencias/arquitectura/resultado-validacion-v0.5.json)
- **Pendientes.** El intervalo de 30 s es candidato. Quedan por verificar cadencia durable, escrituras, energía, diferencias de reloj, presión de espacio, publicación por destino, SDK/arquitectura de plataforma y TLS bilateral. La v0.5 y las excepciones normativas esperan revisión. Los SHA-256 de SDD y BDD se conservaron. [Revisión focalizada](../evidencias/arquitectura/arq-07-cierre-v0.5.md)

## Ratificación normativa de ARQ-07 y cierre de arquitectura v1.0 — 2026-12-07

- **Aprobación humana.** El usuario aprobó el vencimiento estimado tras un cierre abrupto sin instante fiable de suspensión, incluido el posible plazo inferior a 24 h y su aviso. También aprobó UTC local, comprobaciones temporales básicas y bloqueo ante vigencia indeterminada, con conservación privada bajo cuotas y cancelación definitiva. La retención puede superar las 24 h sin habilitar una continuación.
- **Justificación y límites.** Se simplificó el diseño al reloj del sistema para vigencia y reloj monotónico transitorio para intervalos. Se descartaron reconstrucción avanzada de tiempo, épocas monotónicas persistidas, NTP, verificación externa y mecanismos criptográficos temporales. Se acepta que no se detectarán todas las manipulaciones del reloj. El heartbeat sigue siendo local, en primer plano y con 30 s como candidato de investigación.
- **Cambios.** SDD v1.1 incorpora las dos excepciones manteniendo los 102 identificadores. El BDD amplió tres definiciones en su contenido y una en sus ejemplos y añadió diez. Se conservaron todas las definiciones anteriores. Se promovió la arquitectura a v1.0 tras la validación documental. [Cambio normativo](../evidencias/bdd/cambios-sdd-v1.1.md) · [Informe BDD](../evidencias/bdd/revision-v1.1.md)
- **Comprobaciones del agente.** PowerShell 7.7.0 y Node.js 24.20.0. Cucumber Gherkin 43.0.0 y Messages 35.0.0: parser y compilador válidos, 131 definiciones y 230 casos, cero duplicados e incidencias. Mermaid 11.16.0 con jsdom 26.1.0: ocho diagramas válidos y control negativo rechazado. Treinta y tres transiciones contrastadas, 102 identificadores sin diferencias de matriz, 13 ADR y 15 hallazgos revisados. Se reutilizaron las herramientas locales. [Resultado BDD](../evidencias/bdd/parser-v1.1.json) · [Resultado arquitectura](../evidencias/arquitectura/resultado-validacion-v1.0.json)
- **Estado.** ARQ-07 cerrado documental y normativamente. ARQ-01, ARQ-08, ARQ-14 y ADR-06 conservan su validación técnica pendiente, junto con heartbeat, reloj, memoria, rendimiento e interoperabilidad física. Se mantuvieron las decisiones ratificadas y se preservaron los resultados anteriores. [Informe de cierre](../evidencias/arquitectura/cierre-v1.0.md)

## Corrección de auditoría API y cierre documental v1.0 — 2026-12-07

- **Encargo y fuentes.** Codex en fase de planificación comparó el informe independiente de API v0.3 con la SDD v1.1, BDD, arquitectura v1.0 y sus evidencias. La [auditoría original](../evidencias/api/auditoria-v0.3.md) conserva 191 líneas, 18 endpoints, 14 hallazgos y el dictamen «Requiere correcciones». La [matriz de cierre](../evidencias/api/matriz-cierre.md) registra cada hallazgo, gravedad, corrección, prueba posterior y estado.
- **Decisiones humanas.** El responsable ratificó 1024 B UTF-8 para nombres, exención de fuentes con recibo durable verificado, ventanas de 30 s y 24 h desde commit terminal receptor, cancelación autenticada de operación conocida aun si se oculta y barrera durable anticipada acotada. Se documentaron alternativas y la concreción de capacidad de 10/128 para anticipados. [Registro de decisiones](../evidencias/api/decisiones-humanas.md).
- **Errores de diseño detectados.** La v0.3 descartaba nombres de fuente válidos al superar 255 B UTF-8. El fixture de 130 letras á más .txt produce 264 B. También omitía fuentes de archivos confirmados para reconciliar, aunque RF-26 y FL-08 v1.1 aún exigían la fuente original. La SDD v1.2 incorpora la excepción bajo recibo durable comprobado y mantiene validación para archivos pendientes. Se corrigieron asimismo la falta de plazo propio del receptor terminal y la carrera del primer control contra una oferta en tránsito.
- **Cambios.** SDD v1.2 conserva 102 IDs y modifica 15 entradas identificadas. BDD añade cinco esquemas y 22 casos concretos. Arquitectura v1.1 preserva sus 13 ADR y política D e incorpora la evidencia de terminal, fuente pendiente, visibilidad y concurrencia. API se corrigió en v0.4 y se promovió tras la validación documental. [Cambios SDD](../evidencias/api/cambios-sdd-v1.2.md) · [Cierre](../evidencias/api/cierre-v1.0.md).
- **Validación del agente.** Node 24.20.0, Gherkin 43.0.0 y Messages 35.0.0 compilaron 136 definiciones y 252 casos, incluidas las 131 y los 230 casos anteriores. Mermaid 11.16.0 con jsdom 30.1.2 aceptó 3 diagramas API y 8 de arquitectura, y rechazó el control negativo. Se comprobaron 17 JSON y un QR, restricciones cruzadas, JCS/SHA-256, 521 bloques por lote y cotas de 61 531/61 679 B. La oferta sobreescapada superó 256 KiB y el contrato fija emisión JCS compacta. [Resultados y comandos](../evidencias/api/resultado-validacion-v0.4.json) · [Reproducción](../evidencias/api/reproduccion.md).
- **Incidencia de edición.** El primer intento de parche arquitectónico usó un ancla de sección inexistente y abortó sin escribir. Se contrastó el encabezado real y se aplicó el cambio al límite correcto, preservando los ADR. El comparador verificó que solo se modificó una secuencia arquitectónica.
- **Dictamen de planificación.** API v1.0 cerrada documentalmente. ADR-06 sigue parcial y obligatorio. Pendiente verificar físicamente mTLS, framing, memoria, multiinterfaz, timing, durabilidad de SQLite y publicación, cuotas, QR e interoperabilidad. Los resultados corresponden a comprobaciones documentales. [Pendientes y criterios](../evidencias/api/decisiones-pendientes.md).


## Corrección documental de seguridad v0.3 — 2026-12-07

- **Alcance y evidencia.** Auditoría focalizada de 238 líneas, 16 hallazgos (9 altos, 6 medios, 1 bajo) y seguridad v0.2 verificada por SHA-256. Se mantuvieron planificación, 18 endpoints, 13 ADR, SEC-D01–09 y 102 IDs. Se añadieron las ocho autorizaciones humanas registradas en [decisiones](../evidencias/seguridad/decisiones-humanas.md).
- **Errores de diseño corregidos.** La adquisición bilateral de credencial para P no tenía contrato comprobable. El diagnóstico T general se exigía también en oculto, donde esa ruta está bloqueada. Faltaba cortar autorización al vencer durante operación. Una URI HTTPS no aseguraba que el socket personalizado entregado por Dart estuviera protegido. Se documentaron los contratos y guardas. Contextos, señal TLS autenticada y confirmación mínima son alternativas de gate. Seleccionar una señal P/T concreta sigue pendiente de autorización.
- **Cambios.** Perfil X.509 y bootstrap, pairing con commits independientes, vínculo QR, revocación, expiración/corte de salida, protección de claves, recursos y oráculos ST se sincronizaron con SDD v1.3, arquitectura v1.2 y API v1.1 candidata. Hubo un fallo en la primera generación de matrices al serializar propiedades adjuntas a una lista. Se conservaron las dos salidas correctas ya escritas y se regeneraron las restantes mediante entradas tipadas y recuentos comprobables. No se atribuyó al runtime ese fallo.
- **Verificación del agente.** Gherkin 43.0.0 y Messages 35.0.0 compilaron 140 definiciones, 269 casos y 175 filas, sin incidencias. Se conservó el prefijo exacto del BDD anterior. Mermaid aceptó 2 diagramas de seguridad, 3 de API y 8 de arquitectura y rechazó el control sintáctico negativo. JSON/JCS reprodujo el vector histórico de 550 B y nuevos contactos manual/QR, cambios de digest y límites. Ver [validación](../evidencias/seguridad/resultado-validacion-v0.3.json).
- **Dictamen.** Seguridad v0.3 candidata. La [señal P/T](../evidencias/seguridad/decisiones-pendientes.md) es la decisión humana indispensable. Los siete [spikes ADR-06](../evidencias/seguridad/spikes-adr06.md), permisos efectivos de MCP, protección de claves, durabilidad física y release permanecen pendientes. No se ejecutó Flutter, red, dispositivos ni pruebas de ataque. [Informe](../evidencias/seguridad/informe-candidata-v0.3.md).


## 07/12/2026 — SEC-06 y cierre documental de Seguridad v1.0 / API v1.1

- **Decisión humana.** Ratificación de `localdrop-p/1` y `localdrop-t/1` en el mismo endpoint HTTPS, fallo cerrado sin fallback y autorización para una confirmación mínima en el socket antes de datos sensibles. Concreta SEC-D01, SEC-D05 y SEC-D06. [Ratificación](../evidencias/seguridad/ratificacion-alpn.md).
- **Diseño.** Se evaluaron contextos TLS solos, ALPN solo, reutilizar contacto/pairing o diagnóstico y agregar una confirmación mínima. ALPN separa el perfil, y la verificación de confianza sigue siendo de cada extremo. Se escogió `GET /v1/trust/confirm` sin cuerpo y 204 en la conexión efectiva. P conserva su alcance; T pendiente no recibe metadatos de negocio. La ruta mínima permite control conocido con el equipo oculto y deja vigentes los demás filtros. Inventario: 18 → 19.
- **Cambios.** Seguridad v1.0, API v1.1 y arquitectura v1.2 actualizadas. SDD v1.3 conserva su hash. BDD incorpora tres escenarios sin modificar los anteriores. Las matrices, los CT/ST y los siete spikes se actualizaron. La candidata v0.3 y la auditoría histórica se conservaron.
- **Comprobaciones de Codex.** Gherkin oficial 143 definiciones, 272 casos y 175 filas; 13 diagramas Mermaid válidos y control negativo rechazado; 17 ejemplos JSON y dos ejemplos HTTP verificados documentalmente; transcripts de 550/578/847 B con SHA-256 archivados. El primer conteo del validador focal omitió los ocho IDs FL en encabezados; se corrigió y se verificaron los 102 IDs. [Resultados](../evidencias/seguridad/resultado-validacion-v1.0.json).
- **Estado y límites.** SEC-06 resuelto documentalmente. ADR-06 abierto técnicamente: pinning previo a HTTP, vínculo con socket/pool, control bajo presión, expiración y revocación, compatibilidad Android–Windows y exclusión del banco provisional requieren sus ensayos. [Informe de cierre](../evidencias/seguridad/informe-cierre-v1.0.md) · [Spikes](../evidencias/seguridad/spikes-adr06-v1.0.md).

## 07/12/2026 — Integración candidata de planificación (copias)

- Herramienta: ChatGPT; revisión de 13 documentos aportados y generación de copias candidatas. No se accedió a Git ni se ejecutaron Codex, Flutter, CI o pruebas de red.
- Se preservan byte a byte SDD v1.3, BDD, arquitectura v1.2, API v1.1 y seguridad v1.0; la bitácora anterior permanece como prefijo exacto.
- Se actualizaron propuesta, AGENTS, plan, tareas, investigación, MCP y Skill. Plan/tareas v0.2 candidatas; se mantienen 89 IDs TASK y dependencias, 121 referencias BDD previas por título, más 22 nuevas. Recuento léxico: 97 escenarios individuales, 46 esquemas y 175 filas de datos (272 casos); no es compilación oficial.
- Se detectaron referencias obsoletas, alcance antiguo de propuesta y un riesgo de bloqueo circular al exigir todo ADR-06 en G2 cuando SPK-SEC-07 requiere candidato/release. Se propuso separar la admisión técnica de G2 de la validación final de ADR-06. No se registran defectos explotados ni mediciones inexistentes.
- Se comprobó programáticamente el grafo (89 tareas, sin ciclos ni referencias a dependencias inexistentes) y la reciprocidad del índice BDD por tarea. La correspondencia de CT/ST y spikes es candidata; requiere revisión local.
- Pendiente: cotejar hashes y diffs en repositorio, archivos no aportados (README, SKILL.md, configuración, evidencias), parsers oficiales, revisión humana G0, autorización G1 y comprobaciones técnicas posteriores. No se declara aprobada ni integrada ninguna tarea.


## 07/12/2026 — Integración de planificación en el repositorio y revisión G0

- **Encargo y fuentes.** Integrar la candidata de trece documentos, cotejar Git y evidencia previa, y contrastar la planificación con Proyecto_Final.pdf. Se verificó rama, HEAD e índice. Los 13 SHA-256 locales y los 13 candidatos coincidieron con el registro de copias. [Paquete](../evidencias/planificacion/validacion-copias.json).
- **Cambios.** Siete derivados integrados, entrada candidata anexada una vez y referencias de README y retrospectiva sincronizadas. SDD, arquitectura, API y seguridad conservan sus hashes. Se corrigió solo el comentario de procedencia BDD. G2 autoriza integrar después de acreditar garantías críticas; SPK-SEC-07 permanece para producto, candidato y artefacto final.
- **Verificación de Codex.** Gherkin oficial: 143 definiciones, 272 casos y 175 filas. Grafo de 89 tareas y 180 aristas sin ciclos, 143 títulos literales y fichas recíprocas. Mermaid: 22 diagramas válidos; se ajustó la selección tras incluir por error un archivo sin diagramas. Se validaron ejemplos API/JCS, fixtures de pairing y hashes históricos. CT/ST tienen responsables y oráculos pendientes de ejecución.
- **Resultado y revisión humana.** Planificación preparada para G0. Se revisó la rúbrica original y se asignaron evidencias futuras. Aprobaciones G0/G1 y confirmación de equipo, acceso del profesor y responsables pendientes. ADR-06 sigue abierto técnicamente. [Informe](../evidencias/planificacion/informe-integracion-g0.md).


## 07/12/2026 — Ratificación humana G0 y preparación del PR documental

- **Decisión humana.** El usuario ratificó la línea base documental, el plan y el backlog. Declaró modalidad individual autorizada por el profesor y repositorio público como modalidad de acceso. Codex comprobó la visibilidad pública sin sesión y el remoto configurado. La autorización del profesor para la modalidad individual se conserva como declaración del usuario. [Acta G0](../evidencias/planificacion/aprobacion-g0.md).
- **Cierre documental.** Se conservaron SDD v1.3, BDD vigente, arquitectura v1.2, API v1.1 y seguridad v1.0. AGENTS, plan, backlog, README, propuesta, MCP, Skill y retrospectiva reflejan G0 y G1 pendiente. Se verificaron individualmente TASK-00-01–06 con las evidencias anteriores. El usuario es responsable y desarrollador individual, Codex revisa y asiste, y el profesor evalúa.
- **Verificación.** Se reutilizaron los resultados oficiales de 143 definiciones BDD, 272 casos y 175 filas, y se repitieron el grafo de 89 tareas/180 dependencias sin ciclos y el recuento de 19 endpoints, 38 CT, 40 ST y siete spikes. Se conservaron los hashes normativos. La preparación para repositorio público convirtió 18 enlaces absolutos de dos auditorías a rutas relativas y preservó los originales en un directorio local ignorado. Se normalizaron espacios Markdown puntuales preservando las fuentes históricas. [Informe Git y controles](../evidencias/planificacion/preparacion-integracion-main.md).
- **Próxima decisión.** TASK-01-01 prepara la autorización humana G1. ARQ-01, ARQ-08, ARQ-14 y ADR-06 siguen pendientes técnicamente. El borrador de PR queda sujeto a autorizaciones Git, revisión y CI real; el merge y el inicio de implementación siguen pendientes.


## 07/12/2026 (Ecuador) — Publicación G0 y ratificación de G1 para INC-01

- **Publicación G0.** Codex cotejó el inventario y los blobs de 108 archivos, las copias de trabajo y las referencias remotas. El push de `7a3684a0dc7d22ecaea260b0f6454b8c537aaf60` a `planificacion_de_proyecto` terminó con código 0 y la referencia remota se verificó con ese mismo hash. El adjunto local quedó fuera. `main` remoto mantuvo `cf9145f68570c2bc3ef77c02da58cd617dd20e19`.
- **Decisión del usuario.** G1 se limita a infraestructura inicial y CI/CD de INC-01. Ubuntu para análisis, pruebas y APK; Windows para compilación Windows. Agente revisor independiente y aprobación humana. Las acciones sensibles conservan permisos específicos.
- **Registro y estado.** Se creó la rama local `chore/ci-infrastructure` desde G0 y se cerró documentalmente TASK-01-01. Se realizó la inspección preliminar de TASK-01-02 sin ejecutar builds ni resolver dependencias. G0 y sus cinco documentos normativos permanecen íntegros. ADR-06 sigue abierto técnicamente. [Acta G1](../evidencias/ci/TASK-01-01/acta-g1.md) · [Preparación de entorno](../evidencias/ci/TASK-01-02/preparacion-entorno.md).


## 07/12/2026 (Ecuador) — TASK-01-02 y propuesta de CI

- **Autorización.** El usuario permitió tres comandos Flutter de diagnóstico y verificación del esqueleto, más sus temporales ordinarios. Los cinco contratos normativos, código, pruebas, lockfile y Gradle permanecieron con sus hashes de entrada.
- **Verificación local.** Desde `Aplicacion/local_drop/`, doctor, analyze y test devolvieron 0. Flutter detectó OpenJDK 25.0.2 de Android Studio, licencias Android ya aceptadas y Visual Studio Build Tools 2026 para Windows x64. El análisis reportó cero incidencias y pasó el único smoke test del esqueleto. Flutter prescindió de `wmic` para un dato auxiliar de Windows. [Comandos y resultados](../evidencias/ci/TASK-01-02/resultado-verificacion.md).
- **Correcciones registradas.** El capturador inicial leyó la variable equivocada y conservó solo los códigos de salida. Se corrigió y se repitieron los mismos comandos para obtener su salida. En la propuesta de CI, el revisor detectó una opción `--target-platform` que Flutter 3.47.1 no admite para Windows. Se retiró esa opción y se añadió la comprobación del runner x64.
- **Preparación de CI.** Se redactó un workflow de PR con análisis, pruebas, cobertura y APK en Ubuntu y build Windows x64 en Windows. La verificación local de sintaxis y la revisión independiente quedan registradas en la [propuesta CI](../evidencias/ci/TASK-01-03/propuesta-ci.md). Las ejecuciones de GitHub Actions, las dos compilaciones y la comprobación de artefactos siguen pendientes. El trabajo permanece local en `chore/ci-infrastructure` con el índice vacío.
- **Revisión previa a publicación.** Se añadió `planificacion_de_proyecto` al trigger de PR junto con `main`, se cotejaron AGP 9.1.0, Gradle 9.3.1 y JDK 17 con documentación oficial, y se documentaron por separado los dos [errores reales del agente](../evidencias/ci/TASK-01-03/errores-agente.md). La corrección del argumento Windows continúa pendiente de compilación real. La preparación del commit, push y PR se rige por la autorización posterior del usuario.
- **Revisión final del workflow.** Se fijó el JDK 17 también en la configuración efímera de Flutter, porque el SDK puede seleccionar antes el JDK de Android Studio. El revisor independiente comprobó el trigger final y esta selección. Un primer script local de validación de PowerShell falló por una referencia sin inicializar; se detectó en su salida, se corrigió y la repetición comprobó los once bloques. El error y el resultado están en la [evidencia de CI](../evidencias/ci/TASK-01-03/errores-agente.md).


## 07/12/2026 (Ecuador) — Relevo de Codex por Gemini 4 Hydrogen (Antigravity) y validación positiva de CI (TASK-01-03/04)

- **Relevo de agente:** Codex alcanzó su límite de uso tras publicar el PR #2 (`77f8e51bd3de69be2dc729bb60cd0f58b16855ea` en `chore/ci-infrastructure`). El usuario delegó la continuación en **Gemini 4 Hydrogen** mediante **Antigravity**, manteniendo autoría diferenciada respecto a las intervenciones previas de Codex y sin reiniciar el proyecto ni alterar la base normativa.
- **Inspección de solo lectura (PR #2 y ejecución `47960086752`):** Se verificó rama `chore/ci-infrastructure`, `HEAD` `77f8e51bd3de69be2dc729bb60cd0f58b16855ea` e índice vacío, y se consultó el PR #2 (`OPEN`, `chore/ci-infrastructure` → `planificacion_de_proyecto`) y la ejecución `47960086752` de `LocalDrop CI` (`completed` / `success` en `Ubuntu analysis, tests and APK` y `Windows x64 build`).
- **Validación de logs y artefactos (autorizada):** Se descargaron con `gh run download` los tres artefactos de la ejecución `47960086752` a un directorio temporal fuera del repositorio y se inspeccionaron sus logs y contenidos sin ejecutar binarios ni Flutter:
  - **Cobertura (`localdrop-coverage-lcov`):** `lcov.info` (`254` B) con único archivo `SF:lib/main.dart`, `LF:26`, `LH:24`, **92.31 %** de cobertura de líneas del esqueleto inicial (`1` prueba aprobada: `Counter increments smoke test`, análisis con `0` incidencias).
  - **Android (`localdrop-android-debug-apk`):** `app-debug.apk` de `150,418,640` bytes (`SHA-256: A389EB29EEF2E2095246E02D22EC8740698865B2344E32A2AD8FC0A5E452BE40`), ZIP/APK válido con `147` entradas (`AndroidManifest.xml`, `resources.arsc`, `classes.dex`–`classes5.dex`, `lib/*`, `assets/flutter_assets/*`).
  - **Windows (`localdrop-windows-x64-debug`):** `localdrop-windows-x64-debug.zip` de `33,014,439` bytes (`SHA-256: A4AF0F19CE6EC0A349E27D74CBE8D66E637F11553A7DF07406A5FAF7820703AA`), ZIP válido con `21` entradas (`local_drop.exe`, `flutter_windows.dll`, `local_drop.pdb`, `data/`).
- **Archivos actualizados y limitaciones:** Se registraron [resultado-ci-positivo.md](../evidencias/ci/TASK-01-03/resultado-ci-positivo.md), [resultado-artefactos.md](../evidencias/ci/TASK-01-04/resultado-artefactos.md) y las fichas `TASK-01-03` y `TASK-01-04` en [tasks.md](../spec/tasks.md). La cobertura refleja únicamente el esqueleto inicial, los binarios no fueron ejecutados ni instalados y queda pendiente el control negativo controlado de `TASK-01-03`.

## 07/12/2026 (Ecuador) — Control negativo aislado de CI y cierre de PR #3 (TASK-01-03)

- **Ejecución experimental:** Gemini 4 Hydrogen (Antigravity) creó un worktree aislado fuera del repositorio principal sobre la rama `test/ci-negative-control` desde `77f8e51bd3de69be2dc729bb60cd0f58b16855ea`, añadió exclusivamente `Aplicacion/local_drop/test/ci_negative_control_test.dart` (`expect(1, equals(2))`), creó el commit `f05ae92c98d5fc128a6d87822a277579af7c99c0` y publicó el PR #3 en draft hacia `planificacion_de_proyecto`.
- **Resultado acreditado (`47966864773`):**
  - `Ubuntu analysis, tests and APK` (`147142770702`): `completed` / `failure`. Pasos 1–7 (incluidos `Set up pinned Flutter SDK`, `Resolve locked dependencies`, `Check Dart formatting` y `Analyze`) en `success`; `Test with coverage` en `failure` (`exit code 1`) con `Expected: <2>` / `Actual: <1>` en `intentional CI negative control`, prueba original `Counter increments smoke test` aprobada (`1 test passed, 1 failed.`), y pasos 9–12 (`Upload coverage`, `Prepare Android toolchain on the runner`, `Build debug APK`, `Upload debug APK`) en `skipped`.
  - `Windows x64 build` (`147142770332`): `completed` / `success` independiente.
- **Cierre y preservación:** Se registró [resultado-ci-negativo.md](../evidencias/ci/TASK-01-03/resultado-ci-negativo.md), se actualizaron `TASK-01-03` y `TASK-01-04` en [tasks.md](../spec/tasks.md) (pendientes de aprobación humana definitiva) y se cerró el PR #3 sin merge ni borrado de rama. PR #2, `chore/ci-infrastructure`, `HEAD` `77f8e51bd3de69be2dc729bb60cd0f58b16855ea`, `main` y `planificacion_de_proyecto` permanecen intactos. La protección de ramas (`TASK-01-05`) no está acreditada todavía.

## 07/12/2026 (Ecuador) — Aprobación humana y consolidación documental de TASK-01-03 y TASK-01-04

- **Aprobación humana:** El responsable del proyecto ratificó los resultados positivos (run `47960086752`) y negativos (run `47966864773`) de CI, las compilaciones Android y Windows, la inspección estática de artefactos y las limitaciones documentadas, aprobando el cierre de `TASK-01-03` y `TASK-01-04`. Esta aprobación corresponde a la decisión humana del responsable del proyecto; no equivale a una aprobación formal en GitHub (`Approve`) ni a una revisión externa de terceros.
- **Inspección previa de TASK-01-05:** En consulta de solo lectura sobre GitHub se comprobó ausencia de protección clásica (`404`) y de rulesets (`[]`) en `main` y `planificacion_de_proyecto`, permisos `ADMIN` del titular (`lushiban`) sin segundo colaborador humano y nombres exactos de checks (`Ubuntu analysis, tests and APK` y `Windows x64 build`, app `GitHub Actions` / `15368`). `TASK-01-05` e `INC-01` permanecen pendientes.
- **Consolidación:** Se actualizaron las fichas `TASK-01-03` y `TASK-01-04` en [tasks.md](../spec/tasks.md) y se preparó el commit documental con las cinco evidencias de CI para su publicación en el PR #2 (`chore/ci-infrastructure`).

## 07/12/2026 (Ecuador) — Configuración del ruleset de protección de `main` (TASK-01-05 en curso)

- **Precondición verificada:** La ejecución CI `47970394024` del PR #2 sobre `41a7bf5c4bcfa7f078d3ea2463932e3ac7d3c6b7` finalizó con `success` en `Ubuntu analysis, tests and APK` (`147154705149`, `app_id: 15368`) y `Windows x64 build` (`147154705481`, `app_id: 15368`), y `rulesets` / `rules/branches/main` seguían vacíos (`[]`).
- **Decisión humana y aplicación:** El responsable ratificó la Opción A para modalidad individual (PR obligatorio con `required_approving_review_count: 0`, checks estrictos de GitHub Actions, prohibición de `non_fast_forward` y `deletion`, `bypass_actors: []`; sin implicar exención académica del profesor). Conforme al esquema oficial de `POST /repos/lushiban/Proyecto_final_PAA/rulesets`, se creó el ruleset `LocalDrop main protection` (ID `28986466`, `https://github.com/lushiban/Proyecto_final_PAA/rules/28986466`).
- **Verificación posterior:** `GET /rulesets/28986466` y `GET /rules/branches/main` confirmaron las cuatro reglas activas en `refs/heads/main`, `current_user_can_bypass: "never"` y los dos checks asociados a `integration_id: 15368`; `GET /rules/branches/planificacion_de_proyecto` devolvió `[]`.
- **Pendiente:** Se registró [configuracion-proteccion-main.md](../evidencias/ci/TASK-01-05/configuracion-proteccion-main.md) y se actualizó `TASK-01-05` en [tasks.md](../spec/tasks.md) como «En progreso». La demostración experimental de bloqueo de merge, las integraciones a `planificacion_de_proyecto` y `main`, y el cierre de `TASK-01-05` e `INC-01` quedan pendientes de autorización.

## 07/12/2026 (Ecuador) — Relevo a Codex y consolidación técnica de INC-01

- **Autorías.** Tras el trabajo de Gemini 4 Hydrogen mediante Antigravity registrado arriba, Codex GPT-6 Sol retomó el proyecto sin reiniciar tareas ni atribuirse las validaciones de Gemini. El responsable ratificó los resultados técnicos de TASK-01-05 y autorizó preparar su cierre documental.
- **Integraciones.** PR #2 se integró a `planificacion_de_proyecto` con CI `47971759949` exitosa. Codex sincronizó el historial de `main` en `4b65391ead731869bb6cbf4779311d8984bb1805`; el árbol `9662ba45ce8169d2775a11d73c025e3e50019014` conservó exactamente el contenido aprobado. PR #4 se integró en `main` como `919c0de0048987898583d85ecb71473172ff8888`, con ambos checks de CI `47976806982` exitosos. No hubo cambios de contenido en la sincronización.
- **Protección.** El ruleset activo `28986466` exigió PR y dos checks estrictos, sin bypass. Codex creó el control experimental #5 desde `main`, solo con la prueba negativa del blob previo, sin reutilizar la rama de Gemini. La CI `47978353543` mostró formato y análisis exitosos, prueba original aprobada, fallo esperado `Expected: <2>` / `Actual: <1>`, Ubuntu fallido y Windows exitoso. `gh pr checks 5 --required` identificó Ubuntu como check obligatorio fallido. El PR estaba técnicamente `MERGEABLE` pero `BLOCKED`, actualizado respecto a `main`, sin conflictos ni otra regla efectiva de revisión. No se intentó merge; luego el PR #5 se cerró con `mergedAt: null`.
- **Evidencia y límites.** [Resultado de protección](../evidencias/ci/TASK-01-05/resultado-proteccion-main.md) e [informe de consolidación](../evidencias/ci/TASK-01-05/informe-cierre-inc-01.md). La cobertura 92.31 % corresponde solo al esqueleto; la inspección de APK/ZIP fue estática; no se demostró interoperabilidad ni se cerró ADR-06. La aprobación formal externa académica sigue por confirmar. INC-01 permanece pendiente de revisión, aprobación e integración del PR documental.

## 08/12/2026 (Ecuador) — Registro de pruebas fisicas P0 y P1 del Paquete A (observadas por el usuario)

- **Autorias.** El usuario ejecuto las pruebas fisicas en dispositivos reales (Windows anfitrion y Android cliente); el agente solo registro lo comunicado y no repitio compilaciones, instalaciones ni transferencias. Rama `codex/mvp-paquete-a`, `HEAD` `913d97e`, arbol limpio antes y despues de este registro.
- **Preparacion.** `adb install -r` del APK `Success` (firma debug, no apta para distribucion). Ambas apps coexistiendo en la misma LAN; conexion HTTPS con certificado publico verificado y token temporal. Demuestra verificacion del servidor TLS, no autenticacion TLS bilateral; ADR-06 sigue abierto.
- **P0 Android -> Windows.** `localtest-5mib.bin`, 5 242 880 B, `completed` en ambos historiales hacia 07:59:51; duraciones mostradas 20 362 ms (Android) y 9 022 ms (Windows). SHA-256 `943295f134e8c676470d3ebd9a50d0e29f09f7797eccbe965c1168302e1bcd7d` igual en ambos historiales y en `Get-FileHash` del archivo recibido. Las duraciones no son benchmarks comparables: no se conoce el intervalo de medicion.
- **P1 Windows -> Android.** `localtest-1mib.bin` (1 048 576 B de ceros), `completed` en ambos historiales hacia 08:04:45; 998 ms (Windows) y 1 070 ms (Android). SHA-256 `30e14955ebf1352266dc2ff8067e68104607e750abb9d3b36582b8af909fcb58` igual en original (`Get-FileHash`), ambos historiales y copia exportada (`adb shell sha256sum`). La primera consulta `sha256sum` fallo porque el archivo aun no estaba exportado; tras Exportar copia coincidio. Se registra como orden de pasos del usuario, no como defecto.
- **Evidencia y limites.** Registrado en [paquete-a.md](../evidencias/mvp/paquete-a.md) como resultados observados por el usuario, sin capturas ni logs conservados. A3 y A4 quedan demostrados por observacion en hardware fisico; H1 tiene sus resultados tecnicos cumplidos pero no se cierra: requiere ratificacion humana. Siguen pendientes los negativos fisicos (certificado/token incorrectos, consentimiento rechazado, no sobrescritura, 50 MiB, caida de red), CI, revision independiente, PR y aprobacion del profesor.

## 08/12/2026 (Ecuador) — Cierre técnico candidato, MCP e investigación

- **Alcance y fuentes.** Petición de finalización integral del responsable, `docs/mvp_entrega.md`, AGENTS.md, tests y código del worktree `codex/mvp-paquete-a`. Codex preservó los cambios sin commit de Claude y respaldó los builds previos fuera de Git. No repitió la prueba física; sus resultados siguen atribuidos al usuario.
- **Pruebas y TDD.** Baseline `flutter test --no-pub`: exit 0, 18 pruebas. Tres RED observados: constructor `LiteHost` sin reloj, getter de tasa media ausente y método de limpieza ausente; cada cambio mínimo tuvo GREEN focal. `flutter analyze --no-pub`: exit 0 sin problemas; `flutter test --coverage --no-pub`: exit 0, 21 aprobadas, 0 fallidas/omitidas reportadas; LCOV 562/1082 líneas (51,94 %). Builds Android Release y Windows x64 Release: exit 0, secuenciales por memoria del equipo. [Detalle y hashes](../evidencias/mvp/cierre-tecnico.md).
- **MCP.** Se instaló el SDK oficial Python MCP 2.3.0 en un entorno aislado de `uv`, sin alterar dependencias Flutter. El primer intento de importar `FastMCP` falló (exit 1) porque SDK 2.x lo renombró; la documentación oficial permitió corregirlo a `MCPServer`. Cliente y servidor stdio reales: `initialize`, `tools/list`, `tools/call` positivo, discrepancia e ID inválido, exit 0. [Transcripción](../evidencias/mcp/sesion-mvp.md). No se registró el servidor permanentemente en Codex.
- **Investigación.** Banco Python aislado de 1, 10 y 50 MiB, tres repeticiones por variante, 18 hashes coincidentes; se midieron tiempo y pico rastreado de asignaciones Python, no RSS ni red. [CSV y análisis](investigacion.md).
- **Límites/decisiones.** Se mantuvo el generador RSA/ASN.1 de Claude solo en tests tras verificar handshake real, sin agregarlo a producción. `test/support/_probe.dart` no existía al inspeccionar. La revisión automática rechazó modificar AGENTS.md para ampliar permisos persistentes; no se aplicó el cambio. H1, CI del candidato, prueba física repetida, integración, release y licencia siguen pendientes. No se fabricó aprobación humana ni revisión externa.

- **Actualización posterior de Git/CI.** Codex creó `19018fd`, `e6bdfcb` y el commit documental saneado `8be4fc7` en `codex/mvp-paquete-a`, publicó la rama y abrió [PR borrador #7](https://github.com/lushiban/Proyecto_final_PAA/pull/7). El primer push fue rechazado por revisión automática porque el guion contenía rutas personales; se retiraron del commit local no publicado y el push seguro terminó con código 0. [Run 48127726658](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48127726658): Ubuntu y Windows concluyeron con éxito (código 0 de `gh run watch --exit-status`); el ajuste documental posterior requiere un nuevo run. No hubo merge ni release.

- **Checkpoint humano posterior.** El ajuste documental `cd2b532` obtuvo [run 48129500253](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48129500253) verde en ambos jobs. El usuario declaró que aún no probó los artefactos candidatos, aprobó H1 y autorizó merge de #7, pero no release. [Acta exacta](../evidencias/mvp/aprobacion-h1.md). La edición acotada de AGENTS.md se aplicó tras responder «dale» a su autorización explícita; la licencia permanece sin elección. Se comprobará CI del último commit antes de integrar.

## 08/12/2026 (Ecuador) — Integración de la entrega paralela

- La rama de integración partió de `7b605e8`, HEAD de `main` verificado contra GitHub. [CI de #7](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48131988112)
- Se recuperaron la implementación MCP, los fixtures y las pruebas de Claude. La prueba por stdio reprodujo la coerción de cuatro valores y comprobó después su rechazo. Se agregó control de enlaces y presupuesto de lectura. [Evidencias](../evidencias/mcp/INDICE.md)
- Se archivaron los resultados originales de la réplica y se validó una reproducción en un temporal. [Investigación](investigacion.md)
- La documentación de defensa conserva la atribución, la prueba física del Paquete A y la validación pendiente del candidato. El material de traza se redujo a extractos pertinentes. Las notas personales de exposición no forman parte del repositorio. [Evaluación agéntica](agentic_evaluacion.md)


## 16/12/2026 (Ecuador) — Auditoría independiente, correcciones integrales de conexión y validación local

- **Alcance y rama:** Rama `codex/localdrop-v2-connection-fixes` apilada sobre `codex/localdrop-v2-connection-liveness` (`7de8ab6`), implementando las correcciones autorizadas de las Alternativas A + D tras la auditoría independiente (`auditoria_independiente_conexion_localdrop_neon.md` y `plan_correccion_conexion_para_codex.md`).
- **Hallazgos adicionales detectados durante la implementación:**
  1. **Envenenamiento del pool HTTP en upgrade WSS fallido (`V2Client._connectEvents`):** al enviar manualmente `Connection: Upgrade` sin fijar `req.persistentConnection = false`, si el anfitrión respondía un estado no-101 (como `503`/`401`) y cerraba la conexión TCP, `HttpClient` devolvía ese socket cerrado a `_idle` y la siguiente petición fallaba con `HttpException` (`http_failed`). Corregido fijando `req.persistentConnection = false` antes de las cabeceras de upgrade.
  2. **Carrera de concurrencia en `EventClient.start()`:** dos llamadas simultáneas (`poke()` + timer de backoff) podían abrir dos WebSockets en paralelo; se añadió guarda single-flight `_starting` y limpieza de `_retry`.
  3. **Fuga potencial de socket en cancelación de `LiteClient.connectionFactory`:** añadida guarda `cancelled` en el callback de `ConnectionTask.fromSocket`.
- **Cortes funcionales aplicados (RED → GREEN → refactor):**
  - `9e6076c`: diagnóstico estructurado sin secretos (`ConnectionDiagnostics`), mapeo accionable de `ProtocolError`/`TlsException`/`WebSocketException`/`HttpException` en `AppFailure.from`, visibilidad de fallo inicial en `EventClient`/`V2Client`, `poke()`, guarda single-flight y `req.persistentConnection = false`.
  - `1fdd6d0`: `NsdBridge.kt` migrado a `registerServiceInfoCallback` en API 34+ (tolerando `AAAA`-primero de Windows dual-stack), limpieza garantizada de `queued` al descartar resoluciones inválidas en API 29–33/34+, eliminación del rebote inicial de `NetworkCallback` y corrección de `ConnectionController.selectDiscovered()` tras `sessionExpired`.
  - `eca9ce0`: desvinculación segura sin detener servidor (`SessionService.rotatePairing`, `V2Host.resetForNewPairing`, `LiteHost.resetPairing`, `ConnectionController.resetPairing`, botón *Desvincular y generar nuevo QR* en Windows con confirmación si hay transferencia activa), `hostFingerprint` pasado antes de `server.listen`, botón *Reintentar conexión ahora* en Android y guarda de cancelación en `LiteClient.connectionFactory`.
  - `c5f3f87`: `WidgetsBindingObserver` (`AppLifecycleState.resumed` → `onAppResumed()`), priorización de adaptadores LAN físicos sobre virtuales/VPN, IPv4/interfaz visible en tarjeta principal Windows, supervisión `ConnectedProfiles` restringida al adaptador específico en `windows_pairing.cpp` y ciclo de vida `unique_ptr<MethodChannel>` en `FlutterWindow`.
  - `394f10f`: corrección de inanición del pool en modo compatible `/lite/v1` (`LiteClient` `maxConnectionsPerHost = 2`, reproducida primero en RED con transferencia lenta), cierre determinista `ConnectionController.close()`/`AppRuntime.close()` y eliminación de carrera en `f7_integral_validation_test.dart`, alineación de lista blanca TXT mDNS (`windows_discovery.cpp` + `discovery_service.dart`) y sincronización de `docs/api-v2.md`, `docs/descubrimiento-v2.md`, `docs/arquitectura.md` y `spec/evolucion-v2.md`.
- **Verificación local ejecutada:** `dart format --output=none --set-exit-if-changed lib test` (0 cambios), `flutter analyze --no-pub` (0 incidencias), **3 corridas consecutivas de `flutter test --no-pub` con 98/98 aprobadas** (incluidos los 2 goldens visuales Windows y 8 pruebas nuevas de regresión), compilación C++ `MSBuild /t:ClCompile` (`windows_pairing.cpp`, `windows_discovery.cpp`, `flutter_window.cpp`) exit 0, pruebas nativas `storage_crypto_test.exe` + `windows_shell_validation_test.exe` PASS y compilación Android `flutter build apk --debug --no-pub` (`√ Built build\app\outputs\flutter-apk\app-debug.apk`, 65,6 s, exit 0).
- **Pendiente físico y humano:** durante la sesión `adb devices` no mostró ningún teléfono Android conectado y Windows mantenía en ejecución `PID 4188` (`Debug\local_drop.exe` anterior), por lo que el enlace final de `local_drop.exe`, la instalación del nuevo `app-debug.apk` y los escenarios físicos `V01`–`V22` (incluida la prueba autónoma sin USB/ADB) permanecen pendientes de autorización e interacción física del usuario.

## 16/12/2026 (Ecuador, cierre) — Verificación de 6 dígitos (SAS), dispositivos confiables y validación física real

- **Autorización y commits:** tras probar descubrimiento físico en Android 16 (`6ae27ebd`), el usuario autorizó añadir verificación interactiva de 6 dígitos al tocar el equipo descubierto y persistencia de confianza (`4e1658b`), corrección de timeouts TLS y cancelación inmediata (`28addb8`) y copia mutable en `SecureRecoveryStore.read` (`bbd2fa4`, evitando `UnsupportedError` con `Uint8List` inmutable del `MethodChannel` en Android).
- **Evidencia física observada (Windows 11 x64 `192.168.100.34:45455` ↔ Xiaomi Android 16 `192.168.100.6`, sin `adb forward`/`reverse`):**
  - Descubrimiento NSD API 36 (`ServiceInfoListener`) resolviendo IPv4 en **6–55 ms** (5 búsquedas consecutivas y sesiones posteriores).
  - Verificación inicial con código SAS de 6 dígitos confirmada en Windows y persistida en ambos equipos (`user_version=3`).
  - Transferencias bidireccionales reales completadas por Wi-Fi (`IMG_20261215_184342.jpg` A→W y `Deber_15.tex` W→A, más transferencia adicional tras reconexión).
  - Reconexión directa en 1 toque tras cerrar/reabrir Android en **150–310 ms** (`create_session` 80–169 ms + `EventClient connect` 72–154 ms) sin volver a pedir código ni QR.
- **Pruebas automatizadas:** `dart format --output=none --set-exit-if-changed lib test` (0 cambios), `flutter analyze --no-pub` (0 incidencias), **104/104 pruebas aprobadas** (incluidas `trusted_pairing_test.dart` con `asUnmodifiableView()` y los goldens visuales Windows).
- **Integración autorizada:** el usuario autorizó expresamente `git push` e integración a `main` vía PR tras comprobación de CI verde (`Ubuntu analysis, tests and APK` y `Windows x64 build`). Quedan documentados como no ejecutados en hardware físico los escenarios negativos `V11`/`V12`, `V19` y `V20`/`V21` (cubiertos por pruebas automatizadas loopback).
- **Cierre de PRs obsoletos y artefactos Release (16/12/2026):** tras integrarse PR #19 (`c7e0b9e`, CI `49910865986` PASS en ambos jobs), se cerraron los 7 PRs borrador previos (`#12`–`#18`), se actualizaron `README.md`, `docs/guia-uso-v2.md` y `docs/matriz_cumplimiento_v2.md`, y se compilaron los binarios **Release** desde `c7e0b9e`: Windows x64 (`local_drop.exe`, `222 720 B`, SHA-256 `31cbfd7b...54370c5`, 49,9 s) y Android APK (`app-release.apk`, `76 626 075 B`, SHA-256 `a6da376d...6213463b`, 168,0 s, aún con firma `debug` pendiente de `T7.3.6`). Registrado en `evidencias/v2/f7/artefactos.md`. No se publicó GitHub Release ni se eligió licencia.
- **Prueba física F5 (70 MB con doble corte de Wi-Fi) y correcciones de recuperación (16/12/2026):** en rama `codex/v2-recovery-reconnect-fix` se corrigieron tres hallazgos descubiertos en hardware real: (1) `f84bfde`: timeout de inactividad de 30 s en `V2Host._sweep()` para transferencias por bloques en `transferring`, reconexión inmediata del mismo dispositivo confiable durante transferencia cortada (pasándola a `interrupted` sin perder bloques mientras un segundo dispositivo sigue recibiendo `409 busy`), reconexión automática al volver la red y reanudación sin pedir nuevo emparejamiento; (2) `bb0e222`: recarga en vivo de `Operaciones y espacio temporal` en Windows (`TransferController._changed`), limpieza de `work-v2` previa al evento `completed` en `V2Host._persistCompletion`, exclusión de la transferencia activa para evitar duplicados en UI y ocultamiento en Windows del botón *Confirmar reanudación* exclusivo del cliente. **Evidencia física observada:** video `VID_20261215_144024.mp4` (`70 795 672 B`) transferido Android → Windows sobre Wi-Fi con **2 cortes de Wi-Fi y reanudaciones reales** hasta `completed` con SHA-256 verificado. Suite automatizada **105/105 PASS** (`flutter analyze` 0 incidencias) y binarios Release recompilados (`evidencias/v2/f7/artefactos.md`).
