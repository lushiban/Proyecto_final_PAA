# LocalDrop

Flutter para transferir un archivo por operación en LAN IPv4 sin Internet. El MVP ratificado el 08/12/2026 prioriza Android → Windows; Windows → Android sigue como P1 obligatorio salvo nueva decisión humana. Windows es anfitrión HTTPS y Android inicia conexiones manuales por IP/puerto. Certificado público confiable fuera de banda, token temporal, consentimiento, stream, tamaño/SHA-256, archivo privado sin sobrescritura e historial SQLite son requisitos, no funcionalidades verificadas aún.

**Estado:** Paquete A en desarrollo. No hay aún demo física, build final ni aprobación del profesor acreditados. No usar datos personales o secretos para probar. El alcance original y sus 89 tareas se conservan en `scope/pre-mvp-v1.3`; [decisión de recorte](docs/cambio_alcance.md), [MVP y plan](docs/mvp_entrega.md), [SDD activa](spec/spec.md), [BDD](spec/escenarios.feature), [API](docs/api.md), [arquitectura](docs/arquitectura.md), [seguridad](docs/seguridad.md), [backlog activo](spec/tasks.md).

El código Flutter existente está en [Aplicacion/local_drop](Aplicacion/local_drop/). La configuración de certificados, ejecución y pruebas se documentará con la implementación real; ningún certificado privado o token debe entrar en Git o en un release. CI y protección de `main` existentes se conservan.
