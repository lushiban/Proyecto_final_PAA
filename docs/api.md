# LocalDrop — Contratos API (`/lite/v1` heredado y `/localdrop/v2` activo)

> [!NOTE]
> El protocolo principal de **LocalDrop v2** (`/localdrop/v2`, sesiones de un cliente, WSS `/events`, bloques de 2 MiB hasta 10 GiB y recuperación) está especificado en **[docs/api-v2.md](api-v2.md)**. El contrato **`/lite/v1`** descrito abajo se conserva intacto en paralelo únicamente para compatibilidad explícita de archivos de 0–50 MiB.

Fuente ratificada heredada: [MVP §6](mvp_entrega.md#6-api-rest-propuesta-contrato-pequeño). Namespace `/lite/v1`; HTTPS HTTP/1.1. Toda ruta exige `Authorization: Bearer <token temporal>` válido antes de leer cuerpo o revelar metadatos; `GET /session` responde solo versión y vigencia no sensible. Sin token válido: 401. Sin caché. JSON UTF-8 ≤8 KiB, tipado estrictamente; sin token en URL/JSON/log.

El emparejamiento por QR no añade ni modifica endpoints: el QR transporta fuera del canal la IPv4, el puerto, el token temporal y el certificado público del anfitrión (formato en [arquitectura](arquitectura.md#emparejamiento)); Android lo usa para construir la base URL fija y fijar el certificado antes de la primera petición `/lite/v1`. Los endpoints siguientes son idénticos con conexión manual o por QR.

| Método/ruta | Operación |
| --- | --- |
| GET `/lite/v1/session` | Comprueba sesión autenticada. |
| POST `/lite/v1/transfers` | Android propone carga: `name`, `size`, `sha256`; respuesta 202 con ID anfitrión y estado pendiente, o 409 ocupado. |
| GET `/lite/v1/transfers/current` | Estado de operación de la sesión; 204 sin operación. Android consulta oferta de descarga P1. |
| POST `/lite/v1/transfers/{id}/decision` | Android acepta/rechaza descarga P1; Windows decide carga en UI local. |
| PUT `/lite/v1/transfers/{id}/content` | Carga binaria tras aceptación, `Content-Length` exacto, stream y límite real. |
| GET `/lite/v1/transfers/{id}/content` | Descarga P1 tras aceptación; solo fuente seleccionada. |
| POST `/lite/v1/transfers/{id}/receipt` | Resultado de guardado/verificación P1; solo recibo válido permite éxito remoto. |
| POST `/lite/v1/transfers/{id}/cancel` | Cancela operación conocida no terminal; conserva finales confirmados. |

Oferta: `{"name":"prueba.bin","size":0,"sha256":"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"}`. Nombre UTF-8 ≤255 B, sin separadores/rutas/controles; tamaño entero 0–52428800; digest hexadecimal minúsculo de 64 caracteres. ID aleatorio generado por Windows, nunca por el peer. Respuestas: 400 entrada, 401 sesión, 403 operación, 404 no accesible, 409 ocupado/estado, 413 tamaño, 422 integridad, 500/507 guardado/espacio. Errores no filtran rutas ni secretos. La aceptación fija dirección, nombre, tamaño y digest; no se reutiliza una operación terminal. Timeout y expiración de [SDD activa](../spec/spec.md) aplican. Se documentarán los JSON exactos junto al código antes de considerar implementación completa.
