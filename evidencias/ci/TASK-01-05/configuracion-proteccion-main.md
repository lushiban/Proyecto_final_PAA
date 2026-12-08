# TASK-01-05 — Configuración de protección de `main` (Ruleset `28986466`)

**Estado:** ruleset de protección creado y verificado vía API REST en `main`; **`TASK-01-05` permanece abierta** hasta completar la comprobación experimental de bloqueo de merge, la integración de ramas y el cierre de `INC-01`.

## Contexto y precondiciones verificadas

- **Commit evaluado en PR #2:** `41a7bf5c4bcfa7f078d3ea2463932e3ac7d3c6b7` (`chore/ci-infrastructure` → `planificacion_de_proyecto`).
- **Ejecución CI previa:** [47970394024](https://github.com/lushiban/Proyecto_final_PAA/actions/runs/47970394024) (`completed` / `success`):
  - `Ubuntu analysis, tests and APK` (`147154705149`, `app_id: 15368` / `github-actions`): `completed` / `success`.
  - `Windows x64 build` (`147154705481`, `app_id: 15368` / `github-actions`): `completed` / `success`.
- **Estado previo de reglas:** `rulesets` = `[]` y `rules/branches/main` = `[]` (sin duplicidades).

## Decisión humana aplicada (Opción A)

El responsable del proyecto ratificó el 07/12/2026 (Ecuador) la **Opción A** para la modalidad individual actual (sin segundo colaborador en GitHub):

- Pull Request obligatorio hacia `main`.
- Checks obligatorios estrictos (`Ubuntu analysis, tests and APK` y `Windows x64 build`, app `GitHub Actions` / `integration_id: 15368`).
- Prohibición de force push (`non_fast_forward`) y eliminación (`deletion`) de `main`.
- Sin actores de bypass (`bypass_actors: []`, `current_user_can_bypass: "never"`).
- `required_approving_review_count: 0` mientras no exista un segundo revisor habilitado en GitHub; revisión técnica independiente de agentes y aprobación humana documentada obligatorias.
- Esta decisión operativa no constituye una exención académica otorgada por el profesor respecto a posibles requisitos de revisión externa.

## Ruleset creado

- **ID:** `28986466` (`node_id: RRS_lACqUmVwb3NpdG9yec5YmmuzzgG6TGI`)
- **Nombre:** `LocalDrop main protection`
- **URL:** https://github.com/lushiban/Proyecto_final_PAA/rules/28986466
- **Endpoint de creación:** `POST /repos/lushiban/Proyecto_final_PAA/rulesets`

### Payload aplicado

```json
{
  "name": "LocalDrop main protection",
  "target": "branch",
  "enforcement": "active",
  "conditions": {
    "ref_name": {
      "include": [
        "refs/heads/main"
      ],
      "exclude": []
    }
  },
  "bypass_actors": [],
  "rules": [
    {
      "type": "pull_request",
      "parameters": {
        "required_approving_review_count": 0,
        "dismiss_stale_reviews_on_push": false,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_review_thread_resolution": false
      }
    },
    {
      "type": "required_status_checks",
      "parameters": {
        "strict_required_status_checks_policy": true,
        "do_not_enforce_on_create": false,
        "required_status_checks": [
          {
            "context": "Ubuntu analysis, tests and APK",
            "integration_id": 15368
          },
          {
            "context": "Windows x64 build",
            "integration_id": 15368
          }
        ]
      }
    },
    {
      "type": "non_fast_forward"
    },
    {
      "type": "deletion"
    }
  ]
}
```

## Verificación posterior vía API

- `GET /repos/lushiban/Proyecto_final_PAA/rulesets/28986466`: confirmó `enforcement: "active"`, `conditions.ref_name.include: ["refs/heads/main"]`, `bypass_actors: []`, `current_user_can_bypass: "never"` y las cuatro reglas solicitadas (GitHub añadió sus valores por defecto `require_extra_approval_for_unattributed_changes: true` y `allowed_merge_methods: ["merge","squash","rebase"]` dentro de `pull_request`).
- `GET /repos/lushiban/Proyecto_final_PAA/rules/branches/main`: devolvió exactamente las 4 reglas activas asociadas al ruleset `28986466`.
- `GET /repos/lushiban/Proyecto_final_PAA/rules/branches/planificacion_de_proyecto`: devolvió `[]`, acreditando que el ruleset no afecta a otras ramas.
- `git ls-remote --heads origin`: `main` (`cf9145f68570c2bc3ef77c02da58cd617dd20e19`), `planificacion_de_proyecto` (`7a3684a0dc7d22ecaea260b0f6454b8c537aaf60`), `chore/ci-infrastructure` (`41a7bf5c4bcfa7f078d3ea2463932e3ac7d3c6b7`) y `test/ci-negative-control` (`f05ae92c98d5fc128a6d87822a277579af7c99c0`) sin alteraciones.

## Limitaciones y pendientes

- La configuración exitosa del ruleset en la API **no equivale** a la comprobación experimental de bloqueo efectivo de merge de un PR fallido ni a la integración final hacia `main`.
- Quedan pendientes: demostración segura de PR fallido bloqueado en `main`, integración de PR #2 hacia `planificacion_de_proyecto`, PR definitivo hacia `main`, limpieza autorizada de `test/ci-negative-control`/worktree y cierre de `TASK-01-05` e `INC-01`.
