# LocalDrop — Backlog activo v2.0

Ratificación humana 08/12/2026. Los **89 tasks anteriores** se conservan íntegros en el commit `fdf21f235bb96fcc402775c9a75813617f130828` y tag `scope/pre-mvp-v1.3`; este archivo los sustituye solo como backlog activo. [Alcance retirado](../docs/cambio_alcance.md) y [entrega](../docs/mvp_entrega.md) trazan disposiciones. Ningún estado de código/CI se infiere de esta lista.

| Grupo | Resultado | Estado inicial |
| --- | --- | --- |
| A1 | Contratos/BDD reducidos, rama separada, historia y spike preservados | en ejecución |
| A2 | HTTPS unilateral focal, dominio/estado, SQLite, archivos y pruebas | pendiente |
| A3 | Android → Windows con UI, consentimiento, stream, integridad e historial | pendiente |
| A4 | Windows → Android por descarga Android, recibo y pruebas | pendiente P1 obligatorio |
| B1 | Negativos, UX, regresión y cobertura | fuera de autorización actual |
| B2 | MCP mínimo utilizado y documentado | fuera de autorización actual |
| B3 | Skill activado y comparación con/sin | fuera de autorización actual |
| B4 | Investigación, mTLS histórico y bitácora | fuera de autorización actual |
| C1 | Prueba física/offline y fallos bloqueantes | fuera de autorización actual |
| C2 | CI, revisión y aprobación humana | fuera de autorización actual |
| C3 | Build, README, release y créditos | fuera de autorización actual |
| C4 | Defensa y respaldo | fuera de autorización actual |

Secuencia de A: A1 → A2 → A3 → A4. A2 puede adelantar trabajo independiente de SQLite/dominio si el HTTPS requiere una decisión. No iniciar B o C por esta tabla. Trazar L-RF y L-AC de la [SDD](spec.md) a pruebas reales antes de declarar un grupo completo.
