# LocalDrop — Transferencia de archivos por red local

## Problema y objetivo

Estudiantes, desarrolladores y otros usuarios necesitan mover archivos entre computadoras y teléfonos sin depender de servicios de mensajería, almacenamiento en la nube, cables ni acceso a Internet. LocalDrop propone una aplicación Flutter para intercambiar archivos directamente por una LAN IPv4. Cada equipo puede enviar y recibir y mantiene el control sobre sus conexiones y archivos.

## Alcance del MVP

- Android 10/API 29+ y Windows 11 x64. Descubrimiento, contacto manual por IPv4 y puerto, y QR válido durante 120 s.
- Lotes de 1 a 10 archivos regulares, entre 0 y 500 MiB por archivo y hasta 1 GiB por lote. Un turno por equipo y cola saliente FIFO.
- Emparejamiento bilateral, verificación de huellas y TLS 1.3 con autenticación mutua. Los perfiles ALPN P y T separan el emparejamiento de la comunicación confiable. El receptor acepta o rechaza cada lote explícitamente.
- Progreso, velocidad, tiempo restante, diagnóstico básico, historial y preferencias. Pausa, cancelación y recuperación manual de operaciones autorizadas desde su progreso durable.
- Integridad SHA-256 por bloque y archivo, y publicación sin sobrescritura.

La compresión adaptativa, carpetas completas, transferencias paralelas, reanudación automática, Wi-Fi Direct, Bluetooth y ejecución en segundo plano quedan fuera del MVP.

## Diseño y verificación

Flutter y Dart con MVVM, dominio puro y puertos/adaptadores. Cada instalación opera como cliente y servidor HTTPS. Se usa UDP para descubrimiento, HTTP/1.1 para control y bloques binarios de 2 MiB por streams. Drift/SQLite mantiene datos y checkpoints. Un journal registra la publicación y los archivos quedan fuera de la base de datos.

El desarrollo usa Codex, SDD, BDD, TDD y revisión de PR con GitHub Actions. Se prevén un MCP local de diagnóstico y un Skill propio de verificación. Con datos sintéticos se compararán memoria, duración y velocidad de streams frente a lectura completa en un banco separado. La validación comprobará transferencia, integridad, recuperación y seguridad en Android y Windows.

El alcance vigente se define en [SDD v1.3](../spec/spec.md). Los contratos se detallan en [arquitectura v1.2](arquitectura.md), [API v1.1](api.md) y [seguridad v1.0](seguridad.md). ADR-06 permanece abierto técnicamente.

Repositorio académico en [GitHub](https://github.com/lushiban/Proyecto_final_PAA). Modalidad individual con autorización del profesor declarada por el usuario. GitHub muestra el repositorio como público.
