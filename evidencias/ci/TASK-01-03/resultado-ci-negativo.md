# TASK-01-03 — Resultado de control negativo aislado de CI (PR #3)

**Estado:** control negativo verificado en GitHub Actions. El workflow detectó la prueba deliberadamente fallida sin debilitar aserciones. La protección de ramas en GitHub (`TASK-01-05`) todavía no está acreditada ni configurada.

## Contexto experimental

- **Rama experimental:** `test/ci-negative-control` (creada en worktree aislado a partir de `77f8e51bd3de69be2dc729bb60cd0f58b16855ea`, sin alterar `chore/ci-infrastructure` ni PR #2).
- **Commit experimental:** `f05ae92c98d5fc128a6d87822a277579af7c99c0` (`test: add intentional CI negative control`).
- **Archivo añadido exclusivamente en el commit:** `Aplicacion/local_drop/test/ci_negative_control_test.dart` (`expect(1, equals(2));`).
- **PR experimental:** [#3](https://github.com/lushiban/Proyecto_final_PAA/pull/3) (draft, `test/ci-negative-control` → `planificacion_de_proyecto`, marcado `DO NOT MERGE`).
- **Ejecución de CI:** [47966864773](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/47966864773) (`LocalDrop CI`, evento `pull_request`, `headSha: f05ae92c98d5fc128a6d87822a277579af7c99c0`, estado `completed`, conclusión `failure`).

## Resultado esperado vs. observado

- **Esperado:** configuración de Flutter, resolución de dependencias, formato y análisis estático exitosos; fallo en `Test with coverage` exclusivamente por la aserción intencional (`Expected: <2>`, `Actual: <1>`) con prueba original aprobada, conclusión `failure` en el job Ubuntu y omisión de los pasos posteriores de Ubuntu.
- **Observado:** coincidencia total con el criterio esperado:
  - **Job `Ubuntu analysis, tests and APK`** (`147142770702` — `completed` / `failure`):
    - Pasos 1–7 (`Set up job`, `Checkout`, `Set up JDK 17`, `Set up pinned Flutter SDK`, `Resolve locked dependencies`, `Check Dart formatting`, `Analyze`): `success`.
    - Paso 8 (`Test with coverage`): `failure` (`exit code 1`).
    - Pasos 9–12 (`Upload coverage`, `Prepare Android toolchain on the runner`, `Build debug APK`, `Upload debug APK`): `skipped`.
  - **Job `Windows x64 build`** (`147142770332` — `completed` / `success`): ejecutó de forma independiente con todos sus pasos en `success` (`Build Windows x64 debug`, `Package the complete Windows build`, `Upload Windows x64 build`), ya que el workflow no ejecuta `flutter test` en Windows.

## Evidencia textual del fallo (`gh run view 47966864773 --log-failed`)

```text
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.3492383Z ##[group]❌ /home/runner/work/Proyecto_final_PAA/Proyecto_final_PAA/Aplicacion/local_drop/test/ci_negative_control_test.dart: intentional CI negative control (failed)
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.3493463Z Expected: <2>
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.3494321Z   Actual: <1>
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.3494562Z
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.3505933Z package:matcher                                     expect
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.3506346Z package:flutter_test/src/widget_tester.dart 473:18  expect
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.3506751Z test/ci_negative_control_test.dart 5:5              main.<fn>
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.3507532Z ##[endgroup]
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.8848247Z ##[group]✅ Passing tests
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:01.8849644Z ✅ /home/runner/work/Proyecto_final_PAA/Proyecto_final_PAA/Aplicacion/local_drop/test/widget_test.dart: Counter increments smoke test
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:02.1940959Z ##[endgroup]
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:02.1941132Z
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:02.1956521Z ##[error]1 test passed, 1 failed.
Ubuntu analysis, tests and APK	Test with coverage	2026-12-08T01:59:02.3433927Z ##[error]Process completed with exit code 1.
```

## Preservación y limitaciones

- El **PR #2** (`chore/ci-infrastructure` → `planificacion_de_proyecto`, commit `77f8e51bd3de69be2dc729bb60cd0f58b16855ea`) permanece abierto e intacto con sus checks verdes (`47960086752`).
- La detección del fallo en GitHub Actions **no equivale** a tener protección de ramas activa ni bloqueo de merge en `main` (pendiente en `TASK-01-05`).
- La rama experimental `test/ci-negative-control` y su worktree temporal se conservan temporalmente para auditoría antes de su limpieza autorizada.
