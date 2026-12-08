# LocalDrop — Preparación del PR documental de G0

**Fecha:** 07/12/2026. El usuario aprobó G0 y ratificó plan y backlog. [Acta](aprobacion-g0.md) · [Informe de integración anterior](informe-integracion-g0.md).

## Cierre del backlog

| Tarea | Estado y evidencia principal |
| --- | --- |
| TASK-00-01 | Inventario documentado. Se cotejaron ramas, índice, hashes y remotos. |
| TASK-00-02 | Arquitectura v1.2 cotejada con su evidencia de cierre; pendientes técnicos preservados. |
| TASK-00-03 | Propuesta alineada con la SDD v1.3. |
| TASK-00-04 | Seguridad v1.0 y matriz SEC cotejadas; siete spikes pendientes. |
| TASK-00-05 | API v1.1, 19 endpoints y 38 CT cotejados. |
| TASK-00-06 | G0 aprobada expresamente por el usuario. |

Las fichas detallan evidencia, verificación de Codex, decisión humana y límites. G1 queda pendiente en TASK-01-01. G2–G5 siguen pendientes de su secuencia y evidencias. [Backlog](../../spec/tasks.md) · [Acta de ratificación](aprobacion-g0.md).

## 1. Estado del repositorio

| Referencia | Comprobación |
| --- | --- |
| Rama activa | `planificacion_de_proyecto` |
| HEAD inicial y final | `687411afd95a6419bf50011c4e14a16d3791d9e4` |
| Índice inicial y final | Vacío de cambios preparados. SHA-256 `969f00861b3437c9187080ba591b7e62888b8606552c94c06a4f285ee0beb307` |
| Remoto `origin` | Fetch y push apuntan al [repositorio de GitHub](https://github.com/lushiban/Proyecto_final_PAA). La URL configurada carece de credenciales embebidas. |
| `main` local | `37d8ce12a392ed42ffc4243aee6ffd4145552465`, dos commits detrás de la referencia remota comprobada. |
| `main` de GitHub | `cf9145f68570c2bc3ef77c02da58cd617dd20e19`, confirmado mediante `git ls-remote`. |
| Rama de planificación de GitHub | `687411afd95a6419bf50011c4e14a16d3791d9e4`, igual al HEAD local antes y después. |
| Diferencia comprometida | Contra `main` local, `687411a` reorganizó `.gitignore`, bitácora, nombres de SDD/BDD y los directorios iniciales. Contra `main` remoto, HEAD ya es ancestro por el PR #1 y los árboles comprometidos son iguales. |
| Árbol de trabajo | 12 archivos rastreados modificados al inicio y al final. 95 archivos nuevos no rastreados al inicio y 97 al final, incluido un adjunto excluido. La lista exacta de los 108 archivos publicables está en §5. |

La lista de rastreados modificados se compone de AGENTS, README, API, arquitectura, bitácora, investigación, MCP, propuesta, retrospectiva, seguridad, BDD y SDD. Los archivos normativos ya estaban modificados respecto de Git al iniciar la ratificación y conservaron exactamente el hash de entrada de esta intervención. Las demás diferencias publicables son plan, backlog, diseño Skill, archivo de instrucciones Skill, evidencia histórica y evidencia de G0. El adjunto sin seguimiento vive bajo `.codex-attachments/` y conserva su copia local.

## 2. Validaciones e integridad

| Documento normativo | SHA-256 antes y después |
| --- | --- |
| `spec/spec.md` | `ead4b45c13634a11f9eef44269927310b7d5bfe2adb4132ea29ed99923caa1a9` |
| `spec/escenarios.feature` | `beff9b33283921ab1882a749aab5f496b8a9227f3f8f235ecdd5b67765cf3fca` |
| `docs/arquitectura.md` | `c9d3689e40322f23715530ab64660bc8495d482688830efbf08bd73e7077a938` |
| `docs/api.md` | `85c91e5e803ea7be0218de18a063f2903fc11e62d2050ab04021e37cbc976cb5` |
| `docs/seguridad.md` | `b50c3d1061dd7b0664cd476a20a669c58b3a7aa306d21d789223a7eeae5ebcd1` |

- Se reprodujo la comprobación del grafo sobre el backlog final con el índice oficial anterior conservado y el backlog de entrada. Resultado: 89 IDs, 16 incrementos, 180 aristas intactas, cero ciclos y dependencias inexistentes, 143 títulos literales y fichas recíprocas. G2 sigue siendo independiente del release.
- Se repitió el verificador focal de contratos. Resultado: 102 IDs SDD, 13 ADR, 19 endpoints, 38 CT, 40 ST, 15 TH y siete spikes. El catálogo MCP y el Skill mantienen cinco herramientas.
- Se reutilizó el resultado oficial de Gherkin de 272 casos y 175 filas, ya que BDD y SDD coinciden byte por byte. También se reutilizaron los resultados históricos de JSON/JCS, fixtures de pairing y diagramas de los contratos por integridad de sus fuentes. Los fragmentos Mermaid de plan, MCP y Skill se cotejaron por igualdad textual. [Validación G0 previa](validacion-integracion-g0.json).
- Se comprobaron normativas, exclusiones, lista publicable, `git diff --check`, `git diff --cached --check` y el preflight sin índice de archivos nuevos. La bitácora se amplió por apéndice. Los checks de documentación se registran como tales. No hay resultados nuevos de CI o del MVP.

## 3. Seguridad y exclusiones

Se revisaron los archivos rastreados y las adiciones propuestas por nombres, tamaño y señales textuales de credenciales, tokens, claves privadas, rutas personales, configuración de firma, logs, archivos de datos y copias. Se cotejaron `.gitignore` y `.env.example`. Las únicas coincidencias similares a correos en el esqueleto son nombres de recursos gráficos iOS `@2x` y `@3x`. La búsqueda local no detectó credenciales, claves privadas, bases locales ni archivos grandes en el conjunto propuesto. Esta comprobación focal no certifica todo el historial ni sustituye la revisión del diff preparado.

Se excluyen el adjunto local de API v0.3 bajo `.codex-attachments/`, los temporales y las copias originales bajo `evidencias/local/`. Los originales se preservaron byte por byte y Git los ignora. La versión pública de dos auditorías convierte 18 enlaces absolutos en relativos. En cinco evidencias adicionales se ajustaron únicamente saltos o espacios de Markdown para que los archivos nuevos pasen el chequeo de Git. El resto del contenido y las referencias de los cierres previos se conservaron. Las evidencias históricas siguen consignando los hashes de los originales. Enlaces con numeración histórica conservan ese contexto aunque la fuente vigente tenga otra versión.

| Archivo publicable | SHA-256 original | SHA-256 publicable | Ajuste |
| --- | --- | --- | --- |
| `evidencias/api/auditoria-v0.3.md` | `776984b8e684a03eaba152bc54e1e86f1b78757c86b92344ce414f5d7ecf63b8` | `a8f7dc21b16b9cb36251ee5863369db00912fe67d5942f57b5fa667e099f019e` | 6 enlaces relativos |
| `evidencias/seguridad/auditoria-v0.2.md` | `4c45972361e7a03d5f6489ab64baa44a28b119c298397902855c30a701f6a4a3` | `dc3f1d75c1c1c92dd1464d7f3f98516b00fd60fef26a3ce0d8816cb9e48527ea` | 12 enlaces relativos |
| `evidencias/arquitectura/arq-07-cierre-v0.5.md` | `18d757b67536d2855aa6acede90818baf6082df85e07af92f688ce42b9c1577c` | `31c2e557db784e4a7d3758e5b9ce5f7ffdaf73c2a2bf96d9b4ef3e8dc340a5de` | Formato Markdown |
| `evidencias/arquitectura/auditoria-inicial.md` | `bbe8091104d6b3466efd5e9af71eb2a14f63d9776aca116d2a190b7166f93f68` | `05ad116a617e367119628c4eab92186372f371e9266d296543d33bfe55bcd5ff` | Formato Markdown |
| `evidencias/arquitectura/cierre-v1.0.md` | `759b462b5407e0370f517cfbdbe45bc8f4d16f73f835df93d3498692f448b60b` | `01ddd04aeffd3ad62781331089c727f53b9c35f51ee311c6a14ebad96bb02de3` | Formato Markdown |
| `evidencias/arquitectura/informe-posterior.md` | `e7c4672870298ef181ebf660c929fc4d2768259dfac3ac2f833bee4842b5ad89` | `01ba8c60fbd94d38535d21005aba422309b4119cb1d86975022a8fcd9e1e1224` | Formato Markdown |
| `evidencias/bdd/cambios-sdd-v1.1.md` | `c874bc463fa6214324b06219af4e7c551dc9a2d2cf822731c2701ba53aacac92` | `36a121c7c4d4da4d2c8fbae7735c0b1049a05c5dfed2189fd09bccb6990d46e0` | Formato Markdown |

## 4. Protección, CI y condiciones del PR

La consulta sin iniciar sesión confirmó la visibilidad pública del repositorio. La página pública de ramas indicó que `main` no está cubierta por protección clásica y la lista pública de rulesets no mostró reglas. Actions es accesible. El árbol remoto comprobado de `.github/workflows/` contiene solo `.gitkeep`. Los permisos internos, requisitos y revisores aplicables se deben confirmar en la configuración antes de integrar. La API REST no devolvió esos datos por límite de peticiones sin credenciales. El acceso efectivo del profesor queda sin verificar. [Ramas](https://github.com/lushiban/Proyecto_final_PAA/branches) · [Rulesets](https://github.com/lushiban/Proyecto_final_PAA/rules) · [Actions](https://github.com/lushiban/Proyecto_final_PAA/actions) · [Workflows en main](https://github.com/lushiban/Proyecto_final_PAA/tree/main/.github/workflows).

AGENTS exige PR, revisión humana y CI verde. La ausencia de workflow no constituye un check aprobado. Se puede revisar el borrador y, tras autorización separada, preparar el commit, publicar la rama y abrir el PR. **El merge permanece pendiente de cumplir la política de revisión y CI.** Si hace falta inicializar CI primero, TASK-01-01 puede autorizar G1 de forma acotada a INC-01. Tras aprobar G1 y los permisos específicos, gestionar la CI y protección requeridas mediante el flujo autorizado y exigir checks reales en el PR documental. El cierre previo del PR documental no es dependencia de la decisión G1. Si GitHub impide establecer el primer check por las reglas existentes, presentar la secuencia inicial al usuario antes de actuar. Mantener la política de revisión y las protecciones.

## 5. Commit recomendado y comandos PowerShell

**Un commit `docs: ratify LocalDrop planning baseline and G0`.** La SDD/BDD, arquitectura, API/seguridad, instrucciones y herramientas agentic, investigación, plan/backlog, evidencias y acta se enlazan entre sí. Un solo commit mantiene íntegra la línea base revisable sin reconstruir retrospectivamente el historial. Su dependencia es HEAD `687411a` y la revisión del destino remoto. Cotejar hashes, inventario y exclusiones de §2–3 antes de preparar.

Ejecutar desde la raíz tras autorización para preparar el índice. Los 108 paths son literales. La revisión del contenido preparado precede a cualquier commit.

```powershell
if ((git branch --show-current) -ne 'planificacion_de_proyecto') { throw 'Rama inesperada' }
if ((git rev-parse HEAD) -ne '687411afd95a6419bf50011c4e14a16d3791d9e4') { throw 'HEAD cambió; revisar la base' }
if (git diff --cached --name-only) { throw 'Hay cambios preexistentes en el índice' }
git --no-optional-locks diff --check
if ($LASTEXITCODE -ne 0) { throw 'Revisar el diff de trabajo' }
$archivos = @(
  '.agents/skills/localdrop-protocol-verification/SKILL.md'
  'AGENTS.md'
  'README.md'
  'docs/agent_skill.md'
  'docs/api.md'
  'docs/arquitectura.md'
  'docs/bitacora_ia.md'
  'docs/investigacion.md'
  'docs/mcp.md'
  'docs/propuesta.md'
  'docs/retrospectiva.md'
  'docs/seguridad.md'
  'evidencias/api/auditoria-v0.3.md'
  'evidencias/api/calculos-limites.md'
  'evidencias/api/cambios-sdd-v1.2.md'
  'evidencias/api/cierre-v1.0.md'
  'evidencias/api/decisiones-humanas.md'
  'evidencias/api/decisiones-pendientes.md'
  'evidencias/api/estado-inicial.json'
  'evidencias/api/linea-base-comparacion.json'
  'evidencias/api/matriz-cierre.md'
  'evidencias/api/matriz-endpoints-v1.1.md'
  'evidencias/api/matriz-endpoints.md'
  'evidencias/api/matriz-trazabilidad.md'
  'evidencias/api/reproduccion.md'
  'evidencias/api/resultado-validacion-v0.4.json'
  'evidencias/api/sincronizacion-v1.1-seguridad.md'
  'evidencias/api/trazabilidad-ct.md'
  'evidencias/api/validar-api.cjs'
  'evidencias/api/validar-mermaid.mjs'
  'evidencias/api/verificar-trazabilidad.cjs'
  'evidencias/arquitectura/arq-07-cierre-v0.5.md'
  'evidencias/arquitectura/arq-07-escenarios-propuestos.feature'
  'evidencias/arquitectura/arq-07-propuesta-sdd.md'
  'evidencias/arquitectura/auditoria-inicial.md'
  'evidencias/arquitectura/cierre-v1.0.md'
  'evidencias/arquitectura/cierre-v1.1-api.md'
  'evidencias/arquitectura/decisiones-pendientes.md'
  'evidencias/arquitectura/informe-posterior.md'
  'evidencias/arquitectura/matriz-cierre.md'
  'evidencias/arquitectura/matriz-trazabilidad-v1.0.md'
  'evidencias/arquitectura/matriz-trazabilidad-v1.1.md'
  'evidencias/arquitectura/matriz-trazabilidad-v1.2.md'
  'evidencias/arquitectura/matriz-trazabilidad.md'
  'evidencias/arquitectura/reproduccion.md'
  'evidencias/arquitectura/resultado-validacion-v0.5.json'
  'evidencias/arquitectura/resultado-validacion-v1.0.json'
  'evidencias/arquitectura/resultado-validacion.json'
  'evidencias/arquitectura/sincronizacion-v1.2-seguridad.md'
  'evidencias/arquitectura/validar-arquitectura.mjs'
  'evidencias/bdd/auditoria-inicial.md'
  'evidencias/bdd/auditoria-posterior.md'
  'evidencias/bdd/cambios-sdd-v1.1.md'
  'evidencias/bdd/estadisticas-comparativas.md'
  'evidencias/bdd/inventario-cambios.json'
  'evidencias/bdd/matriz-cierre.md'
  'evidencias/bdd/matriz-trazabilidad-v1.1.json'
  'evidencias/bdd/matriz-trazabilidad-v1.2.json'
  'evidencias/bdd/matriz-trazabilidad-v1.3.json'
  'evidencias/bdd/matriz-trazabilidad.json'
  'evidencias/bdd/parser-inicial.json'
  'evidencias/bdd/parser-posterior.json'
  'evidencias/bdd/parser-v1.1.json'
  'evidencias/bdd/parser-v1.2.json'
  'evidencias/bdd/parser-v1.3.json'
  'evidencias/bdd/reproduccion.md'
  'evidencias/bdd/revision-v1.1.md'
  'evidencias/bdd/revision-v1.2.md'
  'evidencias/bdd/revision-v1.3-seguridad.md'
  'evidencias/bdd/validar-gherkin.cjs'
  'evidencias/planificacion/aprobacion-g0.md'
  'evidencias/planificacion/informe-integracion-g0.md'
  'evidencias/planificacion/integracion-copias.md'
  'evidencias/planificacion/preparacion-integracion-main.md'
  'evidencias/planificacion/validacion-copias.json'
  'evidencias/planificacion/validacion-integracion-g0.json'
  'evidencias/planificacion/verificar-g0.cjs'
  'evidencias/seguridad/auditoria-v0.2.md'
  'evidencias/seguridad/cambios-sdd-v1.3.md'
  'evidencias/seguridad/decisiones-humanas.md'
  'evidencias/seguridad/decisiones-pendientes.md'
  'evidencias/seguridad/estado-inicial.json'
  'evidencias/seguridad/informe-candidata-v0.3.md'
  'evidencias/seguridad/informe-cierre-v1.0.md'
  'evidencias/seguridad/integridad-v1.0.json'
  'evidencias/seguridad/matriz-autorizacion-v1.0.md'
  'evidencias/seguridad/matriz-autorizacion.md'
  'evidencias/seguridad/matriz-cierre-v1.0.md'
  'evidencias/seguridad/matriz-cierre.md'
  'evidencias/seguridad/matriz-pairing.md'
  'evidencias/seguridad/matriz-th-st.md'
  'evidencias/seguridad/matriz-trazabilidad.md'
  'evidencias/seguridad/perfil-x509.md'
  'evidencias/seguridad/ratificacion-alpn.md'
  'evidencias/seguridad/reproduccion.md'
  'evidencias/seguridad/resultado-validacion-v0.3.json'
  'evidencias/seguridad/resultado-validacion-v1.0.json'
  'evidencias/seguridad/seguridad-v0.3.md'
  'evidencias/seguridad/spikes-adr06-v1.0.md'
  'evidencias/seguridad/spikes-adr06.md'
  'evidencias/seguridad/transcript-fixtures.json'
  'evidencias/seguridad/trazabilidad-gate-t.md'
  'evidencias/seguridad/validar-gate-t.cjs'
  'evidencias/seguridad/validar-transcript.cjs'
  'spec/escenarios.feature'
  'spec/plan.md'
  'spec/spec.md'
  'spec/tasks.md'
)
foreach ($archivo in $archivos) {
  if (-not (Test-Path -LiteralPath $archivo -PathType Leaf)) { throw "Falta $archivo" }
}
git --literal-pathspecs add -- $archivos
if ($LASTEXITCODE -ne 0) { throw 'Revisar la preparación del índice' }
$preparados = @(git -c core.quotePath=false diff --cached --name-only)
if (Compare-Object ($archivos | Sort-Object) ($preparados | Sort-Object)) { throw 'El índice difiere de la lista revisada' }
git diff --cached --check
if ($LASTEXITCODE -ne 0) { throw 'Revisar los errores del índice' }
git diff --cached --stat
git diff --cached
```

Tras revisar el índice y obtener la autorización de commit:

```powershell
git commit -m 'docs: ratify LocalDrop planning baseline and G0'
```

Solo con autorización de publicación, comprobar que la rama remota y `main` siguen siendo las revisadas. Si difieren, volver a comprobar el diff y acordar cómo incorporar la nueva base. No forzar el push.

```powershell
$estadoRemoto = @(git ls-remote --heads origin main planificacion_de_proyecto)
if ($LASTEXITCODE -ne 0) { throw 'Consulta remota fallida' }
if ($estadoRemoto -notcontains ('cf9145f68570c2bc3ef77c02da58cd617dd20e19' + [char]9 + 'refs/heads/main')) { throw 'main remoto cambió' }
if ($estadoRemoto -notcontains ('687411afd95a6419bf50011c4e14a16d3791d9e4' + [char]9 + 'refs/heads/planificacion_de_proyecto')) { throw 'La rama de origen remota cambió' }
if ((git branch --show-current) -ne 'planificacion_de_proyecto') { throw 'Rama inesperada' }
git push origin HEAD:refs/heads/planificacion_de_proyecto
```

## 6. Borrador del Pull Request

**Título:** `docs: finalize LocalDrop planning baseline and G0 approval`

**Origen:** `planificacion_de_proyecto` · **Destino:** `main`

**Objetivo.** Integrar la línea base de planificación de LocalDrop y registrar la decisión humana G0 del 07/12/2026. Modalidad individual declarada y visibilidad pública verificada.

**Alcance.** SDD v1.3, BDD, arquitectura v1.2, API v1.1, seguridad v1.0, plan/backlog v0.2, instrucciones del agente, documentos académicos y evidencias verificadas. ADR-06 conserva mTLS, perfiles ALPN y confirmación T por socket. El PR es documental y contiene únicamente documentación y verificadores de evidencia.

**Verificación.** Gherkin compilado previamente con 143 definiciones, 272 casos y 175 filas. Validaciones documentales y fixtures archivados. Grafo de 89 tareas con 180 dependencias y sin ciclos. Se cotejaron 19 endpoints, 38 CT y 40 ST. Se preservaron hashes normativos y se sanitizaron las referencias locales de las auditorías públicas. [Acta G0](aprobacion-g0.md) · [Informe de integración](informe-integracion-g0.md) · [Resultados previos](validacion-integracion-g0.json).

**Riesgos y pendientes.** G1, ARQ-01, ARQ-08, ARQ-14 y ADR-06 siguen pendientes. Los siete spikes, la interoperabilidad física y la inspección del artefacto final permanecen en el plan. Incorporar revisión humana y comprobaciones CI reales antes de integrar según AGENTS. La decisión sobre G1 corresponde a TASK-01-01.
