# Defensa rápida — LocalDrop (1 página para estudiar)

**Qué es:** transferir **1 archivo de 0–50 MiB** Android ↔ Windows en la **misma LAN**, vía **HTTPS con certificado de servidor verificado fuera de banda**, sin nube, sin UDP, sin mDNS.

**Flujo en 6 pasos:**
1. Host Windows arranca servidor en `45455`, genera **token** (32 B, `Random.secure()`, 10 min, solo memoria) y muestra huella **SHA-256** del certificado.
2. Android importa el PEM del certificado, **compara la huella por canal independiente**, marca el checkbox y conecta con `GET /lite/v1/session` + `Bearer token`.
3. Un lado crea la **oferta** (nombre, tamaño, SHA-256) → estado `pending`.
4. El **otro lado decide** (consentimiento explícito) → `accepted`.
5. Subida/bajada en streaming → a **temporal** → se comprueba **tamaño y SHA-256** → `rename` a `received/item-*` **sin sobrescribir** → recibo → `completed`.
6. Historial SQLite registra dirección, estado, bytes, sha, duración y tasa media.

**Estados:** `pending → accepted → transferring → verifying → completed`; terminales: `rejected, expired, cancelled, failed, interrupted, unconfirmed`.

**Seguridad, en 5 frases:**
- El usuario coteja la huella del certificado público antes de enviar el token.
- Token Bearer por sesión, comparación en tiempo constante, 20 fallos = bloqueo.
- Valida nombre (sin `/ \ : * ? " < > |`, sin `..`, sin nombres reservados Windows, ≤255 B UTF-8).
- `Cache-Control: no-store`, sin redirect, sin proxy, sin compresión.
- SHA-256 = integridad/anti-corrupción, **no** antivirus ni durabilidad de disco.

**Código, dónde mirar:**

| Tema | Archivo |
|---|---|
| Máquina de estados y validación de datos | `lib/domain/transfer.dart` |
| Temp → verificar → publicar | `lib/infrastructure/file_store.dart` |
| SQLite (en `Isolate.run`) | `lib/infrastructure/history_store.dart` |
| Servidor TLS, token, rutas | `lib/infrastructure/lite_host.dart` |
| Cliente, pinning por PEM, polling | `lib/infrastructure/lite_client.dart` |
| Orquestación de UI | `lib/presentation/app_controller.dart` |
| Pantallas | `lib/main.dart` |

**Cifras que debo saber:**
- Tests: **21 pasan**; `analyze` 0; cobertura **51,94 %** (562/1082). Huecos: `app_controller` 11/205, `main.dart` 88/227.
- MCP recomendado: **5 herramientas**, 19 unitarias y 22 comprobaciones por stdio.
- INV-L01 de Codex (50 MiB): pico 50,126 MiB vs **0,251 MiB**; 45,350 vs 38,913 ms.
- Réplica de Claude (50 MiB, 5 reps): 116,02 vs **47,434 ms**; traza 52.437.727 B vs **131.631 B**.
- Merge: PR **#7** → `7b605e8` en `main`.

**Verificado vs. pendiente:**
- ✅ Verificado: CI verde, 21 tests, MCP, INV-L01, prueba física Paquete A (5 MiB, 07:59:51).
- ⏳ Pendiente: prueba física del **build candidato**, licencia, revisión externa, autorización de release.

[Comandos de demostración](comandos_demostracion.md) · [Guion completo](guion_defensa.md) · [Último CI del PR #7](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48131988112)
