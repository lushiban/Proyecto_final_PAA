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
