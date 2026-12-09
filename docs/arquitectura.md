# LocalDrop — Arquitectura activa v2.1

Ratificada por el responsable el 08/12/2026 según [MVP §§4–5](mvp_entrega.md); v2.1 añade el emparejamiento por QR y la identidad Windows automática ya implementados en `codex/emparejamiento-qr`. La arquitectura v1.2 se conserva en `scope/pre-mvp-v1.3`; ADR-06 sigue técnicamente abierto y queda pospuesto. G2–G5 no condicionan este MVP.

```mermaid
flowchart LR
  subgraph Android[Android — cliente]
    direction TB
    AUI[UI Flutter · 3 vistas] --> ACTRL[LocalDropController]
    ACTRL --> ACL[LiteClient · HTTPS]
    ASCAN[Lector QR · mobile_scanner] --> ACTRL
    ACTRL --> AFS[FileStore · temporal privado]
    ACTRL --> AHS[(SQLite historial)]
    ACL -. pin TLS del certificado del QR .-> ACL
  end

  subgraph Windows[Windows 11 x64 — anfitrión]
    direction TB
    WUI[UI Flutter · 3 vistas] --> WCTRL[LocalDropController]
    WCTRL --> WHS[LiteHost · HTTPS]
    WCTRL --> WQR[PairingCode · QR]
    WCTRL --> WPAIR[windows_pairing · MethodChannel]
    WPAIR --> CNG[CNG P-256 + certificado autofirmado + DPAPI]
    WHS --> WFS[FileStore · temporal privado]
    WCTRL --> WHIST[(SQLite historial)]
  end

  ACL <-->|TLS 1.2+ · stream HTTP · token temporal| WHS
  WQR -. IPv4 · puerto · token · certificado DER en QR .-> ASCAN
```

MVVM con ChangeNotifier/Streams y dominio Dart; la aplicación coordina una operación, consentimiento, cancelación y estados. Infraestructura concreta para `dart:io` HTTPS, selección/archivos, SHA-256 incremental y SQLite; inyección por constructor cuando haya más de una implementación real. No crear sockets/SQL/hash en widgets ni clases vacías para funciones pospuestas. Windows es el único servidor. Para ambos sentidos Android inicia la conexión. Un stream de bytes con backpressure reemplaza bloques y checkpoints. Se escribe en temporal privado y se publica sin sobrescribir tras tamaño/hash correctos; no se presume atomicidad entre archivo y DB. Guardas de estado serializan turno y rechazan eventos tardíos; `await` solo no asegura exclusión.

## Emparejamiento

Hay dos rutas que producen la misma información de sesión: IPv4, puerto, token temporal y certificado público.

- **QR:** Windows genera un JSON `{"v":1,"ip","p","t","exp","c"}` de como máximo 2000 caracteres. `c` es el certificado DER en Base64 URL sin relleno; `t` es el token de 64 caracteres hex y `exp` su caducidad. Android lo lee con el lector de QR, valida estructura, IP (no loopback, link-local ni multicast), puerto, token y caducidad, y comprueba que el DER decodificado es un certificado PEM válido. La confirmación de pantalla es obligatoria antes de conectar y la coincidencia exacta con el certificado del servidor se comprueba durante el handshake TLS.
- **Manual:** Windows escribe el certificado público PEM en un archivo (guardado con selector de archivos) y expone el token por la interfaz; Android importa el PEM, compara la huella SHA-256 DER por un canal independiente, marca la casilla y escribe IP, puerto y token.

`LiteClient` fija el certificado en un `connectionFactory`: una conexión TLS solo se acepta si el esquema, host, puerto y proxy coinciden con los previstos y el certificado del extremo es exactamente el fijado y está vigente. La comprobación ocurre antes de enviar cabeceras HTTP.

## Identidad del anfitrión Windows

`windows_pairing.cpp` (MethodChannel `localdrop/windows_pairing`) gestiona la identidad del servidor con API nativas:

- Llave P-256 creada con CNG (Cryptographic Next Generation) y persistida; certificado autofirmado `CN=LocalDrop` con SAN de la IPv4 LAN, EKU `serverAuth`, `keyUsage` crítico `digitalSignature` y vigencia de 30 días.
- Certificado y clave PKCS#8 cifrados con DPAPI (`CryptProtectData`) y guardados en el registro privado del usuario (`HKCU\Software\LocalDrop\Pairing`, valor `IdentityV1`, ≤ 8192 bytes). Los buffers de clave se zeroizan al terminar.
- Métodos: `hostIdentity` (crea o reutiliza la identidad para una IP), `certificateExpiry` y `connectedProfiles` (identificadores de los perfiles de red activos, para detectar un cambio de red).
- Los errores devuelven un mensaje genérico; el canal no expone claves privadas.

Si el usuario lo prefiere, la interfaz permite usar un certificado y clave provistos manualmente (PEM); en ese caso el archivo de clave queda fuera del repositorio y bajo `SecureServerSocket`.

## Exclusiones

No se introducen UDP, FIFO, mTLS, FFI, servidor Android, ni segundo plano. QR aquí es el emparejamiento descrito, no un servicio ni un protocolo adicional. El certificado de servidor es el único material criptográfico persistente y nunca se sirve por el canal HTTP de la aplicación.

El certificado de servidor y el token se exponen al cliente por QR o por canal manual; la verificación de hoja, IP/SAN y vigencia ocurre antes de HTTP sensible. El token es temporal y no persistente. [Seguridad activa](seguridad.md) y [API activa](api.md) especifican las guardas. Tools/MCP/Skill son de desarrollo, ajenos al runtime.
