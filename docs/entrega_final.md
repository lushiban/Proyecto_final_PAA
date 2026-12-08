# LocalDrop — matriz de entrega académica candidata

**Fecha:** 08/12/2026 (Ecuador). **Rama:** `codex/mvp-paquete-a`, [PR borrador #7](https://github.com/lushiban/Proyecto_final_PAA/pull/7). **Alcance:** [MVP ratificado](mvp_entrega.md), conservando la arquitectura original en `scope/pre-mvp-v1.3`. «Demostrado» se usa solo para la evidencia citada; la versión candidata aún no tiene validación física repetida.

| Criterio | Estado | Evidencia y límite |
| --- | --- | --- |
| Flujo Android → Windows | Parcial para candidato | El usuario observó archivo de 5 MiB, resultado e integridad en hardware sobre Paquete A anterior; [registro](../evidencias/mvp/paquete-a.md). Repetir tras cambios de cierre. |
| Flujo Windows → Android y exportación | Parcial para candidato | El usuario observó archivo de 1 MiB y hash de copia exportada en hardware anterior; [registro](../evidencias/mvp/paquete-a.md). Repetir. |
| HTTPS, token y consentimiento | Demostrado localmente; parcial físico | [Pruebas TLS y consentimiento](../Aplicacion/local_drop/test/https_security_test.dart), [seguridad](seguridad.md); no equivale a mTLS ni cubre todos los negativos físicos. |
| Streams, 50 MiB, integridad, no sobrescritura | Demostrado localmente | [Almacén](../Aplicacion/local_drop/lib/infrastructure/file_store.dart), [pruebas](../Aplicacion/local_drop/test/filesystem_safety_test.dart); el límite de 50 MiB se prueba en dominio, falta transferencia física al límite. |
| SQLite e historial, tasa media | Demostrado localmente; parcial físico | [Prueba de persistencia](../Aplicacion/local_drop/test/history_store_test.dart), [cierre técnico](../evidencias/mvp/cierre-tecnico.md). La tasa mide operación completa, no red. |
| Análisis, pruebas, cobertura y builds | Demostrado localmente | [Cierre técnico](../evidencias/mvp/cierre-tecnico.md): análisis 0 problemas, 21/21 pruebas, 51,94 % líneas, APK y Windows exit 0. |
| CI/CD y protección de main | Demostrado para PR #7; integración pendiente | [Workflow](../.github/workflows/ci.yml), [control negativo histórico](../evidencias/ci/TASK-01-05/resultado-proteccion-main.md). [Run 48127726658](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48127726658): Ubuntu y Windows concluyeron correctamente; tras este ajuste documental se requiere revisar el nuevo run. |
| MCP real | Demostrado localmente | [Servidor y sesión stdio](mcp.md), [transcript](../evidencias/mcp/sesion-mvp.md); una herramienta de cinco previstas históricamente. |
| Bloque avanzado | Demostrado con checkpoint humano | [Rúbrica y checkpoints](bloque_avanzado.md). H1 y merge autorizados; release aún sin autorización. |
| Investigación aplicada | Demostrado en banco local | [INV-L01](investigacion.md), [CSV](../evidencias/investigacion/inv-l01-results.csv); hashing Python, no benchmark de red Flutter. |
| SDD/BDD/TDD | Parcial | [SDD activa](../spec/spec.md), [BDD](../spec/escenarios.feature), [RED/GREEN observados](../evidencias/mvp/cierre-tecnico.md). BDD documental no equivale a ejecución de todos los escenarios. |
| Errores reales de agentes | Demostrado documentalmente | `--target-platform` Windows y script PowerShell en [CI](../evidencias/ci/TASK-01-03/errores-agente.md); cambio de API `FastMCP` en [MCP](../evidencias/mcp/sesion-mvp.md). Las atribuciones se limitan a los registros. |
| README, arquitectura, API, seguridad y retrospectiva | Parcial | [README](../README.md), [arquitectura](arquitectura.md), [API](api.md), [seguridad](seguridad.md), [retrospectiva](retrospectiva.md). Revisar coherencia final tras PR/CI. |
| Licencia, release y video de respaldo | Pendiente | No elegir licencia por el titular ni declarar publicación/grabación inexistentes. Artefactos candidatos locales disponibles; [guion](guion_defensa.md). |

**Checkpoint humano:** el responsable [aprobó H1 y autorizó merge del PR #7](../evidencias/mvp/aprobacion-h1.md), declaró que aún no probó el build candidato y no autorizó release. La aprobación del profesor y la licencia siguen pendientes.

## Acciones para cerrar

1. Ejecutar ambos sentidos y negativos principales con el APK y Windows ZIP **candidatos**; comparar SHA-256 de origen y destino, verificar historial tras reiniciar y conservar capturas sanitizadas.
2. Comprobar el run del último commit del [PR #7](https://github.com/lushiban/Proyecto_final_PAA/pull/7); corregir fallos concretos sin rebajar gates.
3. Integrar el PR tras CI verde del último commit, según la [aprobación H1/merge](../evidencias/mvp/aprobacion-h1.md); decidir licencia y obtener autorización separada para release `v1.0` tras repetir la prueba física.
4. Confirmar con el profesor la aceptación del recorte y modalidad individual si aún falta evidencia externa, y grabar un video de respaldo manualmente.
