# TASK-01-05 — Resultado de protección efectiva de main

**Estado:** comprobación técnica ratificada por el responsable; cierre documental pendiente de revisión e integración del PR de consolidación. **Fecha de registro:** 07/12/2026 (Ecuador). **Trazabilidad:** RNF-12.

## Línea base e integraciones

- [PR #2](https://github.com/lushiban/Proyecto_final_PAA/pull/2) integrado en `planificacion_de_proyecto` (commit `d293a3b9835178e290480e67cc4fad1d1754ea12`); CI [47971759949](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/47971759949) exitosa y revisión técnica independiente aprobada según el registro de la intervención.
- La divergencia de historial con `main` se resolvió en `4b65391ead731869bb6cbf4779311d8984bb1805`, con padres `d293a3b9835178e290480e67cc4fad1d1754ea12` y `cf9145f68570c2bc3ef77c02da58cd617dd20e19`. Su árbol `9662ba45ce8169d2775a11d73c025e3e50019014` coincide exactamente con planificación: **sin cambios de contenido**.
- [PR #4](https://github.com/lushiban/Proyecto_final_PAA/pull/4) integrado en `main` mediante merge commit `919c0de0048987898583d85ecb71473172ff8888` (padres `cf9145f68570c2bc3ef77c02da58cd617dd20e19` y `4b65391ead731869bb6cbf4779311d8984bb1805`). El árbol de `main` permaneció `9662ba45ce8169d2775a11d73c025e3e50019014`. La CI [47976806982](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/47976806982) aprobó los dos jobs.
- [PR #3](https://github.com/lushiban/Proyecto_final_PAA/pull/3) experimental quedó cerrado sin merge.

## Protección efectiva

El [ruleset 28986466](https://github.com/lushiban/Proyecto_final_PAA/rules/28986466) seguía `active` para `refs/heads/main` al comprobar el PR experimental. Exige PR, checks estrictos `Ubuntu analysis, tests and APK` y `Windows x64 build` de GitHub Actions (integration_id `15368`), prohíbe force push y eliminación y tiene `bypass_actors: []`. La modalidad individual usa `required_approving_review_count: 0`; esto no sustituye la revisión técnica independiente ni la aprobación humana.

El [PR #5](https://github.com/lushiban/Proyecto_final_PAA/pull/5), `test/main-protection-negative` → `main`, añadió exclusivamente `Aplicacion/local_drop/test/ci_negative_control_test.dart` desde el HEAD `919c0de0048987898583d85ecb71473172ff8888`. El archivo tenía exactamente el blob `08766706463915c402b34eab54c64a96bebfd7b8` del control anterior, sin incorporar su historial. Commit `dfcb46b00233bd33d40c0f3d0bf64451e7600f31`.

En la [CI 47978353543](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/47978353543), ambos jobs pertenecían a ese commit. En Ubuntu, `Check Dart formatting` y `Analyze` pasaron; `Test with coverage` falló exclusivamente por `intentional CI negative control` con **`Expected: <2>` / `Actual: <1>`**. La prueba original `widget_test.dart: Counter increments smoke test` pasó. La compilación APK quedó omitida por ese fallo. `Ubuntu analysis, tests and APK` terminó `failure`; `Windows x64 build` terminó `success`.

`gh pr checks 5 --required` mostró Ubuntu **fail** y Windows **pass**. GitHub mostró el PR `OPEN`, no draft, `mergeable: MERGEABLE` y `mergeStateStatus: BLOCKED`. `main` era ancestro del commit experimental y seguía siendo la base actual, sin conflictos ni divergencia. La consulta de reglas efectivas de `main` devolvió solo las cuatro reglas del ruleset 28986466, con cero revisiones aprobatorias requeridas; así se descartaron conflictos técnicos, desactualización y otra regla de revisión como causa observada del bloqueo. No se intentó integrar. Por autorización posterior, el PR #5 quedó **CLOSED**, `mergedAt: null`, sin borrar su rama.

## Alcance y límites

La evidencia demuestra que el check requerido fallido bloqueó la integración del PR experimental bajo la configuración observada. No demuestra pruebas de producto, interoperabilidad Android–Windows ni ejecución de los artefactos en dispositivos. La revisión académica externa que pudiera exigir el profesor sigue pendiente de confirmación.
