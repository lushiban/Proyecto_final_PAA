# TASK-01-01 — Autorización de G1

**Decisión humana.** Usuario, 07/12/2026 en Ecuador. **Estado:** autorización registrada y tarea documental cerrada. G1 habilita exclusivamente la infraestructura inicial y CI/CD de INC-01.

## Decisiones ratificadas

- Consolidar y publicar la planificación G0. Preparar CI en la rama local `chore/ci-infrastructure`, derivada de ese commit.
- Usar Ubuntu para análisis, pruebas y APK. Usar Windows para la compilación de Windows.
- Encargar la revisión técnica a un agente distinto del autor del cambio. El usuario conserva la aprobación humana y los permisos de GitHub.
- Aplicar los checkpoints de las tareas de INC-01. Se mantienen las autorizaciones específicas para instalaciones o actualizaciones, cambios de dependencias, nuevos commits, publicación de la rama CI, apertura de PR y cambios de reglas o permisos en GitHub.

## Ejecución Git verificada

| Elemento | Resultado |
| --- | --- |
| Inventario G0 | 108 archivos cotejados contra los blobs revisados. Índice vacío y copias de trabajo coincidentes antes del push. |
| Commit G0 | `7a3684a0dc7d22ecaea260b0f6454b8c537aaf60`. |
| Push G0 | Código de salida 0. `git ls-remote` confirmó el hash exacto en `refs/heads/planificacion_de_proyecto`. |
| Exclusiones | `.codex-attachments/` y `evidencias/local/` quedan fuera del árbol publicado. |
| Main | La referencia remota mantuvo `cf9145f68570c2bc3ef77c02da58cd617dd20e19` durante la publicación. |
| Rama CI | Nombre libre en el repositorio local y remoto antes de crearla. `git switch` salió con código 0. HEAD local igual al commit G0. Publicación de esta rama pendiente de autorización. |

## Límites y siguiente tarea

Los cinco documentos normativos y el commit G0 conservan su contenido. ADR-06 permanece abierto técnicamente. Las pruebas de viabilidad, las funcionalidades del producto, INC-02 e INC-03 quedan fuera de la autorización vigente. Los cambios de G1 quedan en la rama CI para revisión.

TASK-01-02 comienza con una [inspección preliminar del entorno](../TASK-01-02/preparacion-entorno.md). TASK-01-03 a TASK-01-05 siguen sus dependencias y evidencias de aceptación. [Acta G0](../../planificacion/aprobacion-g0.md) · [Backlog](../../../spec/tasks.md).
