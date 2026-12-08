# LocalDrop — Arquitectura activa v2.0

Ratificada por el responsable el 08/12/2026 según [MVP §§4–5](mvp_entrega.md). La arquitectura v1.2 se conserva en `scope/pre-mvp-v1.3`; ADR-06 sigue técnicamente abierto y queda pospuesto. G2–G5 no condicionan este MVP.

```mermaid
flowchart LR
  AA[Flutter Android cliente] <-->|HTTPS LAN IPv4| WH[Flutter Windows anfitrión]
  AA --> AS[(SQLite Android)]
  WH --> WS[(SQLite Windows)]
  AA --> AF[Archivos privados Android]
  WH --> WF[Archivos privados Windows]
```

MVVM con ChangeNotifier/Streams y dominio Dart; aplicación coordina una operación, consentimiento, cancelación y estados. Infraestructura concreta para `dart:io` HTTPS, selección/archivos, SHA-256 incremental y SQLite; inyección por constructor cuando haya más de una implementación real. No crear sockets/SQL/hash en widgets ni clases vacías para funciones pospuestas. Windows es el único servidor. Para ambos sentidos Android inicia la conexión. Un stream de bytes con backpressure reemplaza bloques y checkpoints. Se escribe en temporal privado y se publica sin sobrescribir tras tamaño/hash correctos; no se presume atomicidad entre archivo y DB. Guardas de estado serializan turno y rechazan eventos tardíos; `await` solo no asegura exclusión. No se introducen UDP, QR, FIFO, mTLS, FFI ni servidor Android.

El certificado de servidor se aprovisiona localmente fuera de Git y el cliente importa una referencia pública por canal independiente. La verificación de la hoja, IP/SAN y vigencia ocurre antes de HTTP sensible. El token es temporal y no persistente. [Seguridad activa](seguridad.md) y [API activa](api.md) especifican las guardas. Tools/MCP/Skill son de desarrollo, ajenos al runtime.
