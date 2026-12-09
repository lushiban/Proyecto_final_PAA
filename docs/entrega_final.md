# LocalDrop — matriz de entrega académica candidata

**Fecha:** 08/12/2026 (Ecuador). **Base de producto:** `7b605e8`, [PR #7 integrado](https://github.com/lushiban/Proyecto_final_PAA/pull/7). **Alcance:** [MVP ratificado](mvp_entrega.md), conservando la arquitectura original en `scope/pre-mvp-v1.3`. «Demostrado» se usa solo para la evidencia citada; la versión candidata aún no tiene validación física repetida.

| Criterio | Estado | Evidencia y límite |
| --- | --- | --- |
| Flujo Android → Windows | Parcial para candidato | El usuario observó archivo de 5 MiB, resultado e integridad en hardware sobre Paquete A anterior; [registro](../evidencias/mvp/paquete-a.md). Repetir tras cambios de cierre. |
| Flujo Windows → Android y exportación | Parcial para candidato | El usuario observó archivo de 1 MiB y hash de copia exportada en hardware anterior; [registro](../evidencias/mvp/paquete-a.md). Repetir. |
| HTTPS, token y consentimiento | Demostrado localmente; parcial físico | [Pruebas TLS y consentimiento](../Aplicacion/local_drop/test/https_security_test.dart), [seguridad](seguridad.md); no equivale a mTLS ni cubre todos los negativos físicos. |
| Streams, 50 MiB, integridad, no sobrescritura | Demostrado localmente | [Almacén](../Aplicacion/local_drop/lib/infrastructure/file_store.dart), [pruebas](../Aplicacion/local_drop/test/filesystem_safety_test.dart); el límite de 50 MiB se prueba en dominio, falta transferencia física al límite. |
| SQLite e historial, tasa media | Demostrado localmente; parcial físico | [Prueba de persistencia](../Aplicacion/local_drop/test/history_store_test.dart), [cierre técnico](../evidencias/mvp/cierre-tecnico.md). La tasa mide operación completa, no red. |
| Análisis, pruebas, cobertura y builds | Demostrado localmente | [Cierre técnico](../evidencias/mvp/cierre-tecnico.md): análisis 0 problemas, 21/21 pruebas, 51,94 % líneas, APK y Windows exit 0 sobre Paquete A. Con QR: análisis 0 problemas, 27/27 pruebas, 47,17 % líneas (más código de emparejamiento), APK y Windows release exit 0 el 09/12/2026. |
| CI/CD y protección de main | PR #7 integrado con CI verde | [Run 48131988112](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/48131988112) sobre `db893bc`, con ambos jobs correctos. [Protección de main](../evidencias/ci/TASK-01-05/resultado-proteccion-main.md). |
| MCP real | Demostrado por stdio | 19 unitarias y 22 comprobaciones de protocolo, cinco herramientas recomendadas. [Evidencias](../evidencias/mcp/INDICE.md), [Codex y Skill](agent_skill.md). |
| Bloque avanzado | Demostrado con checkpoint humano | [Rúbrica y checkpoints](bloque_avanzado.md). H1 y merge autorizados; release aún sin autorización. |
| Investigación aplicada | Demostrada en dos bancos locales | [INV-L01](investigacion.md): 18 mediciones de Codex y 30 de Claude, con metodologías y métricas identificadas por separado. |
| SDD/BDD/TDD | Parcial | [SDD activa](../spec/spec.md), [BDD](../spec/escenarios.feature), [RED/GREEN observados](../evidencias/mvp/cierre-tecnico.md). BDD documental no equivale a ejecución de todos los escenarios. |
| Errores reales de agentes | Demostrado documentalmente | [Registro CI](../evidencias/ci/TASK-01-03/errores-agente.md) y [evaluación de Claude](agentic_evaluacion.md), con el cambio de SDK contado una vez por categoría. |
| README, arquitectura, API, seguridad y retrospectiva | Parcial | [README](../README.md), [arquitectura](arquitectura.md), [API](api.md), [seguridad](seguridad.md), [retrospectiva](retrospectiva.md). Revisar coherencia final tras PR/CI. |
| Emparejamiento por QR y certificado automático | Demostrado localmente; físico pendiente | [Pruebas de código QR](../Aplicacion/local_drop/test/pairing_code_test.dart), [pinning TLS y emparejamiento](../Aplicacion/local_drop/test/https_security_test.dart), [MethodChannel simulado](../Aplicacion/local_drop/test/windows_pairing_test.dart); la validación física de este candidato QR no consta. |
| Licencia, release y video de respaldo | Pendiente | No elegir licencia por el titular ni declarar publicación/grabación inexistentes. Artefactos release preparados localmente; release v1.0 sin autorización. |

**Checkpoint humano:** el responsable [aprobó H1 y autorizó merge del PR #7](../evidencias/mvp/aprobacion-h1.md), declaró que aún no probó el build candidato y no autorizó release. La aprobación del profesor y la licencia siguen pendientes.

## Acciones para cerrar

1. Ejecutar ambos sentidos y negativos principales con el APK y Windows ZIP **candidatos**; comparar SHA-256 de origen y destino, verificar historial tras reiniciar y conservar capturas sanitizadas. Repetir con el emparejamiento por QR.
2. Revisar la rama de integración académica y autorizar su merge tras comprobar su propia CI.
3. Elegir la licencia y decidir sobre el release tras la prueba física del candidato.
4. Grabar un video de respaldo manualmente y confirmar con el profesor la aceptación del recorte si aún falta evidencia externa.
