# LocalDrop — Seguridad activa v2

Modelo de seguridad activo de **LocalDrop v2**, manteniendo el modelo heredado del MVP v2.1 ([mvp_entrega.md](mvp_entrega.md), histórico en `docs/history/mvp-2026-12-14/`). TLS unilateral autentica al anfitrión Windows mediante pinning fuera de banda; el cliente Android demuestra posesión mediante token temporal/de sesión (no hay mTLS ni identidad criptográfica del cliente Android).

## Garantías de transporte y emparejamiento

- **Pinning fuera de banda sin raíces públicas**: ni QR v1/v2 ni importación manual aceptan CAs públicas ni `badCertificateCallback` permisivo. `LiteClient` y `V2Client` verifican en `connectionFactory` esquema `https`, IPv4 y puerto exactos, ausencia de proxy y redirecciones, vigencia y coincidencia byte a byte del certificado DER fijado antes de transmitir cabeceras o tokens. Ningún error TLS degrada a HTTP ni a `/lite/v1`.
- **Descubrimiento no autorizante**: DNS-SD/NSD anuncia únicamente identificador efímero, nombre, IPv4, puerto, versión y capacidades (`content50,events,receipts,chunks2,recovery,queue100`); ningún anuncio crea sesión ni confianza automática (`trusted == false` hasta verificar QR o huella DER manual).
- **QR y sesiones**: Windows genera identidad efímera o persistida (CNG P-256 cifrada con DPAPI en `HKCU\Software\LocalDrop\Pairing`) con SAN IPv4 LAN y vigencia de 30 días. Los QR contienen token CSPRNG temporal (10 min); al cambiar IPv4 o perfil de red Windows invalida el QR y bloquea nuevas sesiones. Las sesiones `/localdrop/v2` canjean el token de emparejamiento de forma atómica (un cliente activo), caducan a 30 min de inactividad o 8 h absolutas (`401`), rechazan versiones incompatibles (`426`) y no persisten `sessionToken` en disco.

## Integridad, recuperación y credenciales

- **Bloques y manifiesto canónico**: toda transferencia > 0 B bajo v2 calcula el digest SHA-256 por bloque (2 MiB por defecto) y global, más el digest del manifiesto JSON canónico (UTF-8 sin BOM, claves ordenadas alfabéticamente). Cada bloque recibido se valida en longitud y SHA-256 antes de registrarse como durable; errores repetidos o corrupción responden `422 integrity_mismatch` / `409 invalid_state`.
- **Almacenamiento privado y nombres**: validación estricta de nombres de archivo (sin separadores, traversal, caracteres de control ni nombres reservados), publicación exclusiva tras verificación global completa, directorios `received/item-<id>` únicos sin sobrescritura y conservación intacta de archivos confirmados ante cancelación o fallo `507`.
- **Credenciales de recuperación**: tokens de recuperación de 256 bits almacenados solo como hash en SQLite del anfitrión y sellados en local por el cliente:
  - Android: `SecureRecoveryBridge.kt` usa Android Keystore AES-256-GCM con `android:allowBackup="false"`.
  - Windows: `windows_storage.cpp` (`ProtectRecovery` / `UnprotectRecovery`) cifra con DPAPI (`CRYPTPROTECT_UI_FORBIDDEN`) ligado al ID de operación como entropía adicional (verificado nativamente en `storage_crypto_test.exe`).

## Integración del sistema operativo sin elevación

- **Android Compartir**: solo consume `content://` vía `ContentResolver` mientras el permiso temporal del Intent es válido, sin convertir URIs en supuestas rutas de disco ni solicitar permisos globales de almacenamiento.
- **Windows Shell y Enviar a**: los argumentos de línea de comandos y `WM_DROPFILES` se tratan exclusivamente como rutas locales (nunca ejecutando comandos ni shell scripts sobre los nombres). El canal entre instancias usa mutex e instancia named pipe con DACL explícita solo para el SID del usuario actual y `PIPE_REJECT_REMOTE_CLIENTS`, rechazando mensajes > 64 KiB, > 100 elementos, caracteres de control, directorios, enlaces/reparse points y archivos virtuales (`windows_shell_validation_test.exe`). Los scripts `register_sendto.ps1` / `unregister_sendto.ps1` operan solo en la carpeta `SendTo` del usuario sin borrar datos recibidos.

## Límites explícitos de seguridad

- Quien capture visualmente un QR vigente durante su ventana de validez puede usar ese token temporal hasta su caducidad o reinicio del anfitrión.
- SHA-256 detecta corrupción o alteración de bytes, no malware en archivos aceptados por el usuario; LocalDrop nunca abre archivos recibidos automáticamente.
- Las pruebas locales/CI demuestran rechazos protocolarios, criptografía DPAPI en Windows y reglas de canal/validación mediante loopback y mocks; la ejecución física de Keystore en teléfono Android real y escenarios físicos frente a suspensión/SO hostil permanecen como límites explícitos pendientes de prueba presencial.
