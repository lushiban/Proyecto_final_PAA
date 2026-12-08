# ADR-06 — siete spikes pendientes

| Spike | Dependencia | Evidencia futura y criterio eliminatorio |
| --- | --- | --- |
| SPK-SEC-01 · Bootstrap | Perfil y backend | Android/Windows en ambos roles con OOB y pins exactos, caso sin DER previo, posesión y mTLS 1.3 completo sin tickets/PSK/0-RTT. ALPN P y T exactos, observable en ambos extremos; ausencia, incompatibilidad o fallback cierran sin HTTP. |
| SPK-SEC-02 · Gate T | SPK-SEC-01 | HTTP/1.1 en canal efectivo sin proxy. Confirmación íntegra antes de HTTP sensible, pérdidas y truncamientos, no pipeline, rotación de pool y gate nuevo en socket nuevo. T pendiente no admite negocio; en oculto permiten cancelar lo conocido y bloquean oferta/continuación/diagnóstico nuevos. |
| SPK-SEC-03 · Pairing | SPK-SEC-01 | Fallo de commit por lado, asimetría, reinicio, QR invalidado, residual y cruces sin doble efecto. P conserva alcance, sin elevación por commit. |
| SPK-SEC-04 · Claves | Perfil y adaptadores | Keystore/AES-GCM y DPAPI, restauración y perfiles móviles, sin claves en logs y fallo cerrado. |
| SPK-SEC-05 · Recursos | SPK-SEC-02 y ARQ-08 | Handshakes incompletos, gate sin completar en 5 s, liberación de cupos y capacidad independiente de control durante PUT dentro de 8/4. Medir reservas, QR y cancelación conocida con 10/128 saturados. |
| SPK-SEC-06 · Ciclo | SPK-SEC-01/02 | Invalidación del gate por expiración, revocación admitida o cambio de generación, aun con HTTP abierto; sin ACK/recibo vencido ni migración y preservando confirmados. |
| SPK-SEC-07 · Release | Todos los anteriores | Android y Windows físicos en ambos sentidos, interoperabilidad de ALPN sobre HTTP/1.1, guardas exigibles sin fallback y artefactos sin banco unilateral, CA, credenciales de prueba ni bypass. |

Cada guarda es eliminatoria para aceptar el backend. Si Dart no acredita el perfil íntegro, evaluar la alternativa mantenida o nativa de SEC-D06. ADR-06 sigue abierto técnicamente. [Plan histórico](spikes-adr06.md).
