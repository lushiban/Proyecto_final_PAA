# LocalDrop — Propuesta activa resumida

El objetivo académico es demostrar una aplicación Flutter funcional y un proceso verificable de ingeniería asistida. El usuario ratificó el 08/12/2026 un MVP Android ↔ Windows sin Internet, con Windows como anfitrión HTTPS y Android como cliente para ambos sentidos. La transferencia Android → Windows es P0; Windows → Android permanece P1. Cada operación transfiere un archivo de hasta 50 MiB con certificado servidor verificado por referencia independiente, token temporal, consentimiento, integridad SHA-256, guardado privado e historial SQLite.

El alcance anterior de P2P simétrico, mTLS, descubrimiento, lotes y recuperación se conserva como historia en `scope/pre-mvp-v1.3` y [inventario de cambio](cambio_alcance.md). [SDD activa](../spec/spec.md), [MVP y plan](mvp_entrega.md). La simplificación no acredita aprobación del profesor ni elimina los entregables académicos de calidad, MCP/Skill, investigación, release y defensa.
