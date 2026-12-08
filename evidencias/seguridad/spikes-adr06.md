# ADR-06 — Pruebas futuras

| Spike | Dependencia | Evidencia y criterio eliminatorio |
| --- | --- | --- |
| SPK-SEC-01 · Bootstrap | Perfil y backend | Android/Windows ambos roles sin DER previo, pins exactos, TLS 1.3 completo sin tickets/0-RTT y cero HTTP ante fallo. |
| SPK-SEC-02 · Gate T | Autorización del mecanismo y SPK-SEC-01 | Socket efectivo, P/T con confianza durable, HTTP/1.1, sin proxy ni sustitución de pool, mando en oculto. |
| SPK-SEC-03 · Pairing | SPK-SEC-01 | Fallo de commit por lado, asimetría, reinicio, QR invalidado, residual y cruces sin doble efecto. |
| SPK-SEC-04 · Claves | Perfil y adaptadores | Keystore/AES-GCM y DPAPI, restauración y perfiles móviles, sin claves en logs y fallo cerrado. |
| SPK-SEC-05 · Recursos | SPK-SEC-02 y ARQ-08 | Handshakes incompletos dentro de 8/4, control durante PUT, QR y reservas independientes aun con 10/128 saturados. |
| SPK-SEC-06 · Ciclo | SPK-SEC-01/02 | Cortes de vigencia y revocación, generación, sin salida tardía ni migración y preservando confirmados. |
| SPK-SEC-07 · Release | Todos los anteriores | Android y Windows físicos, ambos sentidos, dependencias revisadas y artefactos sin banco unilateral, CA o bypass. |

Una guarda obligatoria fallida descarta el adaptador o el release. No se ejecutaron spikes.
