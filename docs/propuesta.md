
# LocalDrop — Transferencia de archivos mediante redes locales

## 1. Descripción y problema

LocalDrop es una propuesta de aplicación multiplataforma desarrollada en Flutter que permitirá transferir archivos directamente entre computadoras y dispositivos móviles conectados a una misma red local (LAN), sin necesidad de Internet, cuentas de usuario ni servicios de almacenamiento en la nube.

La transferencia de archivos entre dispositivos de diferentes sistemas operativos suele depender de aplicaciones de mensajería, servicios externos o conexiones físicas. Estas alternativas pueden introducir restricciones de compatibilidad, privacidad y tamaño de los archivos. LocalDrop busca simplificar este proceso mediante una comunicación directa entre dispositivos.

## 2. Usuarios y objetivo

La aplicación estará dirigida a estudiantes, desarrolladores y usuarios que necesiten intercambiar documentos, imágenes u otros archivos entre sus dispositivos de manera sencilla y segura. El objetivo es desarrollar una herramienta funcional que aplique conceptos de redes informáticas, sistemas distribuidos y seguridad de la información.

## 3. Alcance del producto mínimo viable (MVP)

La primera versión estará orientada a Android y Windows e incluirá:

- Descubrimiento de dispositivos compatibles en la red local y conexión manual mediante dirección IP.
- Selección y transferencia de archivos entre dispositivos.
- Solicitudes de recepción con aceptación o rechazo explícito.
- Visualización del progreso, velocidad y estado de la transferencia.
- Verificación de integridad mediante SHA-256, gestión de errores y cancelación.
- Historial de transferencias y configuración persistente mediante SQLite.
- Emparejamiento de dispositivos y comunicación cifrada mediante TLS con identidad verificada.

El flujo principal consistirá en seleccionar un archivo y un dispositivo receptor, solicitar autorización, transmitir el contenido, verificar su integridad y registrar el resultado.

## 4. Propuesta técnica y factor diferenciador

Se utilizarán Flutter y Dart con una arquitectura MVVM y separación en capas. Cada dispositivo podrá actuar como cliente y servidor, utilizando UDP para el descubrimiento y HTTP sobre TLS para la transferencia de archivos mediante streams, evitando cargar todo su contenido en memoria.

El factor diferenciador será combinar la transferencia de archivos con información técnica sobre la conexión y su rendimiento. Se investigará experimentalmente el impacto del procesamiento mediante streams sobre el consumo de memoria y los tiempos de transferencia. La compresión adaptativa y la reanudación de transferencias serán posibles ampliaciones, fuera del alcance obligatorio.

## 5. Desarrollo asistido y seguridad

Se utilizará Codex para el desarrollo asistido, aplicando SDD, escenarios BDD, TDD, revisión de código y CI/CD mediante GitHub Actions. Se propone construir un servidor MCP de diagnóstico y un Agent Skill especializado en pruebas del protocolo. Se incorporarán validación de entradas, mínimo privilegio y un modelo de amenazas. Las pruebas utilizarán archivos sintéticos y herramientas locales.

## 6. Repositorio

- **GitHub:** https://github.com/lushiban/Proyecto_final_PAA