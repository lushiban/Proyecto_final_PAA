# LocalDrop — MCP de diagnóstico

El servidor recomendado para el proyecto es [localdrop_mcp](../tools/localdrop_mcp/README.md). Ofrece cinco herramientas de solo lectura sobre seis casos sintéticos con stdio. El servidor mínimo de una herramienta y su sesión siguen disponibles para reproducir el Paquete A. [Contratos, límites y comparación](mcp_anexo.md) · [Evidencias](../evidencias/mcp/INDICE.md)

| Implementación | Integridad | Otros contratos |
| --- | --- | --- |
| Completa, `tools/localdrop_mcp` | `verify_file_integrity(case_id, file_id)` compara los dos fixtures registrados. | `list_test_cases`, `validate_manifest`, `inspect_recovery`, `summarize_metrics`; sobre 1.0 con `status`, `code`, `data` y `limitations`. |
| Mínima, `tools/localdrop_diagnostics` | `verify_file_integrity(case_id, expected_sha256)` compara el caso `demo` con un oráculo del solicitante. | Evidencia del MVP, fuera de la configuración de Codex. |

## Preparar y verificar

Desde la raíz del repositorio, con Python 3.11 y `uv` disponibles:

```powershell
uv venv --python 3.11 --no-python-downloads .local/localdrop-mcp
uv pip sync --python .local/localdrop-mcp tools/localdrop_mcp/requirements.lock
uv pip check --python .local/localdrop-mcp
$mcpPython = '.local/localdrop-mcp/Scripts/python.exe'
& $mcpPython -B -m unittest discover -s tools/localdrop_mcp/tests -v
& $mcpPython -B tools/localdrop_mcp/scripts/mcp_client_probe.py --fixture-root tools/localdrop_mcp/fixtures --output (Join-Path $env:TEMP 'localdrop-mcp-demo.json')
```

Codex inicia directamente el intérprete de `.local/localdrop-mcp` por stdio. La configuración versionada usa una ruta relativa para Windows. En Linux o macOS el binario del entorno está en `.local/localdrop-mcp/bin/python` y requiere ajustar `command` para esa plataforma. La preparación inicial puede consultar PyPI. En Windows se instalaron y validaron 29 paquetes con `uv pip check`. La consulta de esas mismas versiones a OSV devolvió cero coincidencias en la revisión del 08/12/2026. Los avisos del SDK sobre referencias externas y OAuth de versiones previas se revisaron para la versión fijada y el transporte stdio local. [Aviso de esquemas](https://github.com/advisories/GHSA-rwrf-2pqf-9j8j) · [Aviso de OAuth](https://github.com/advisories/GHSA-qx49-fqc8-xw99)

## Usar desde Codex

Abrir una sesión nueva desde la raíz de un proyecto de confianza, con [configuración de proyecto](../.codex/config.toml). Ejecutar `codex mcp get localdrop_diagnostics --json` para verificar el registro y `/mcp` en la interfaz interactiva para comprobar el arranque y las cinco herramientas. El cliente real de Codex 0.169.0 descubrió las cinco herramientas y llamó a `inspect_recovery` para dos casos. [Registro del app-server](../evidencias/mcp/invocaciones/codex-app-server.json) La configuración queda dentro del proyecto. [Configuración oficial de MCP](https://developers.openai.com/codex/mcp)

Para probar el Skill escriba el encargo reproducible de la [guía del Skill](agent_skill.md). Las herramientas verifican evidencias sintéticas del diseño y funcionan independientemente de Flutter.

## Diseño previo y sesión mínima

El texto que sigue registra el diseño inicial y el servidor mínimo de Paquete A. Sus requisitos de protocolo de 2 MiB, lotes y recuperación pertenecen al alcance histórico. Los comandos de configuración de esa sección son propuestas archivadas.

# LocalDrop — Diseño del servidor MCP de diagnóstico y verificación

## 1. Propósito y alcance

LocalDrop es una aplicación Flutter para transferir archivos en una LAN IPv4 entre Android y Windows sin servidor central. El servidor Model Context Protocol (MCP) propio es una herramienta independiente de desarrollo: permite a Codex consultar y verificar evidencias sintéticas del motor de transferencias mediante funciones deterministas. No es el servidor HTTPS P2P de la aplicación, no participa en el transporte de archivos y no se distribuye con el APK o el ejecutable Windows.

La guía académica (`Proyecto_Final.pdf`, pp. 3, 5–6) exige utilizar al menos un MCP durante el desarrollo y/o construir uno propio, documentarlo, revisar permisos y demostrar su uso. SDD v1.3, §14 (Investigación y requisitos del proceso académico), contempla un MCP de diagnóstico restringido a recursos de prueba y un Agent Skill especializado en pruebas del protocolo. `AGENTS.md` establece mínimo privilegio, prohibición de shell genérico y datos personales, autorización previa a conectar servidores y separación del runtime. La investigación vigente describe ensayos de memoria, bloques, recuperación y seguridad que pueden producir evidencias para el MCP.

**Objetivo:** que el agente pueda comprobar de manera reproducible la integridad de archivos, los límites del manifiesto, la consistencia observable de la recuperación y las métricas registradas, sin inventar conclusiones ni ampliar permisos. La aplicación conserva sus propias funciones RF-21/22 de diagnóstico, independientemente de este servidor. El MCP no reemplaza las pruebas Dart, el coordinador, el diagnóstico de conectividad de la UI, ni la revisión humana.

Base revisada: SDD v1.3, BDD vigente, arquitectura v1.2, API v1.1 definitiva, seguridad v1.0 y plan y tareas v0.2 ratificados en G0. Python, stdio, cinco herramientas y solo lectura sintética están ratificados. SDK efectivo, aislamiento, esquemas de exportación y límites propios del MCP requieren validación. No se autoriza implementación ni conexión por esta sincronización.

## 2. Qué es MCP y cómo se utilizará

MCP es un protocolo de interoperabilidad que permite que un host de IA utilice capacidades proporcionadas por servidores mediante contratos. En este proyecto, Codex es el host; su cliente MCP solicita el catálogo e invoca herramientas; nuestro servidor valida solicitudes, opera sobre evidencias permitidas y devuelve resultados estructurados. La implementación de MCP y JSON-RPC corresponde al SDK oficial, no a un protocolo artesanal. No confundir las herramientas MCP con endpoints HTTP de LocalDrop ni con A2A (comunicación entre agentes).

| Concepto | Uso en LocalDrop |
| --- | --- |
| Host y cliente MCP | Codex local; decide invocaciones dentro del encargo y presenta resultados al desarrollador. |
| Servidor MCP | Proceso local de diagnóstico, sin acceso privilegiado al runtime. |
| Tools | Cinco funciones especializadas ratificadas, con entradas y salidas tipadas; contratos detallados pendientes de validación. |
| Resources | No exponer recursos genéricos ni directorios; catálogo de casos mediante tool acotada. |
| Prompts | No son necesarios para el MVP del servidor; el Skill propio documentará el procedimiento por separado. |

La revisión oficial MCP 2026-07-28 fue publicada el 28/07/2026 [M01]. Documenta stdio y Streamable HTTP [M02], así como herramientas con esquemas [M03]. No se asumirá que la versión de Codex instalada acepta esa revisión: comprobar interoperabilidad con SDK y cliente seleccionados. Usar la versión soportada de ambos; registrar la revisión efectiva y no implementar a mano el intercambio de inicialización de revisiones anteriores.

## 3. Decisiones de diseño (MCP-ADR)

| ID | Decisión | Estado | Alternativas / justificación | Condición de validación |
| --- | --- | --- | --- | --- |
| MCP-ADR-01 | Servidor propio específico del proyecto | Diseño base conservado; servidor propio conforme a SDD | Un MCP documental externo es útil para consultar APIs, pero no verifica los artefactos de LocalDrop. No añadir servidores solo para aumentar cantidad. | Demostrar una invocación real sobre un caso generado por LocalDrop. |
| MCP-ADR-02 | Python + SDK oficial `mcp` | Python ratificado; SDK exacto pendiente | TypeScript oficial también viable; Dart reduciría lenguajes, pero requiere verificar SDK adecuado. Python facilita SHA-256 y análisis de datos con biblioteca estándar, y un oráculo independiente de Dart. | Python/SDK compatibles con Codex, versión y licencia revisadas. |
| MCP-ADR-03 | Transporte local stdio | Ratificado: stdio local | Streamable HTTP agrega listener, superficie de red y configuración; no requerido. | Listado e invocación reales desde cliente local. |
| MCP-ADR-04 | Solo lectura de fixtures y snapshots sanitizados | Ratificado: solo lectura de evidencias exclusivamente sintéticas | Consultar SQLite activa o controlar peers introduce permisos, carreras y datos sensibles. | Pruebas de denegación, confinamiento y conservación de artefactos. |
| MCP-ADR-05 | Salidas estructuradas y verificadores deterministas | Diseño base conservado; esquemas y verificación pendientes | Texto libre o una segunda IA no son oráculos reproducibles. | Esquemas, casos positivos/negativos e informe de límites. |

Estas decisiones no sustituyen ADR-13 ratificado (agentes y MCP fuera del runtime). El usuario ratificó explícitamente lenguaje, transporte, catálogo de cinco herramientas y permisos el 07/12/2026. MCP-ADR-01 y MCP-ADR-05 se conservan como diseño base coherente con la SDD, no como nuevas aprobaciones independientes. La estructura de carpetas, contratos detallados y límites de protección siguen sujetos a revisión. El uso del SDK oficial permanece como propuesta de integración; ninguna versión está fijada ni instalada. TASK-11-01 debe elegir la versión exacta del SDK oficial Python conforme a su documentación [M04–M05], compatibilidad con el cliente, licencias y avisos. Usar ejemplos y API que correspondan a la versión elegida. No instalar ahora.

## 4. Arquitectura y flujo de datos

```mermaid
flowchart LR
    H[Desarrollador] --> C[Codex y cliente MCP]
    C <-->|stdio / MCP| S[Servidor local]
    S --> V[Validación de entradas y políticas]
    V --> D[Verificadores deterministas]
    D --> R[Catálogo y snapshots sintéticos de solo lectura]
    T[Pruebas Flutter / banco experimental] --> E[Exportación sanitizada autorizada]
    E --> R
    D --> O[Resultados estructurados]
    O --> S
```

El flujo de exportación es una futura tarea del banco de pruebas, no una capacidad del MCP para leer la aplicación. La persona responsable controla la selección, sanitización y congelación de los snapshots. El MCP lee únicamente el directorio de casos autorizado al arrancar; no recibe rutas libres del agente. El proceso no inicia Flutter, no crea sockets de red, no consulta bases activas y no tiene una conexión al servidor HTTPS. La comunicación con el host es local por stdin/stdout; si el host usa un modelo remoto, las salidas pueden llegar al modelo, por lo que la localidad del transporte no implica que todos los datos permanezcan en el equipo. Solo se exponen datos sintéticos y resúmenes no sensibles.

```mermaid
sequenceDiagram
    participant U as Desarrollador
    participant C as Codex
    participant M as MCP Diagnostics
    participant F as Snapshot autorizado
    U->>C: Verificar caso sintético
    C->>M: tools/list y tool call según versión
    M->>M: Validar esquema, ID y presupuesto
    M->>F: Leer artefacto registrado
    F-->>M: Datos sintéticos congelados
    M->>M: Calcular y contrastar evidencia
    M-->>C: PASS, FAIL o INCONCLUSIVE + detalle
    C-->>U: Interpretación, referencia y límites
```

Los diagramas son conceptuales. No han sido procesados por un parser Mermaid. No hay un orquestador multiagente obligatorio para este diseño.

## 5. Catálogo de herramientas ratificado (contratos de aplicación propuestos)

Las cinco herramientas forman el alcance ratificado del servidor. Para reducir riesgo y tiempo se mantiene el orden incremental: primero catálogo e integridad, después manifiestos, recuperación y métricas. Un primer incremento con dos herramientas no equivale al cierre del alcance aprobado. No añadir, eliminar ni ampliar herramientas o sus permisos sin autorización humana. El protocolo real de manifiestos se derivará de `docs/api.md`, no de este borrador. `case_id` es un identificador opaco de un caso previamente registrado, no una ruta. No se aceptan campos adicionales. `file_id` solo identifica un archivo dentro de ese caso. Todos los resultados incluyen `schema_version`, `tool`, `case_id` (o null para catálogo), `status`, `code`, `data` y `limitations`. Para catálogo, `status=PASS` significa listado exitoso, no prueba de producto. Cada herramienta tiene un esquema de salida específico; los ejemplos son ilustrativos, no llamadas ejecutadas.

| Tool | Entrada | Salida específica (`data`) | Fuente y trazabilidad |
| --- | --- | --- | --- |
| `list_test_cases` | `limit` entero opcional 1–50, default 20; `offset` entero opcional 0–199, default 0 | casos con ID, tipo, cantidad de archivos, artefactos disponibles, paginación | Catálogo autorizado; RNF-12, trazabilidad académica |
| `validate_manifest` | `case_id` | cantidad, total bytes, errores por campo/archivo (códigos), perfil de validación, comprobaciones no ejecutadas | Manifiesto sintético + contrato API aprobado; RF-08–12, RF-15, AC-11 |
| `verify_file_integrity` | `case_id`, `file_id` | tamaños y SHA-256 calculados independientemente de original y recibido, comparaciones con esperado, coincidencia | Archivos de fixture registrados y expectativa independiente; RF-15/16, AC-04/07/11/17 |
| `inspect_recovery` | `case_id`, `file_id` | tamaño de bloque, offset durable validado por evidencia, primer offset de continuación, bytes únicos/retransmitidos observados si disponibles, anomalías y comprobaciones omitidas | Traza local exportada y oráculo de prueba; RF-14/17/18/24–27, AC-17–22 |
| `summarize_metrics` | `case_id` | métricas válidas por ejecución y resumen por configuración homogénea, tamaño muestra, unidades, faltantes | Evidencias experimentales; RF-13/22, AC-09, INV-01–03 |

### 5.1. `list_test_cases`

Devuelve únicamente el catálogo revisado de casos sintéticos, sin paths absolutos, nombres reales ni contenido. No recorre el directorio de usuario ni descubre recursos automáticamente. Si no existen casos, devolver una lista vacía con `PASS` para la operación de catálogo; los verificadores de casos inexistentes retornan `CASE_NOT_FOUND`, sin inventar un fixture. Paginar de forma determinista y estable; el catálogo se congela por proceso.

### 5.2. `validate_manifest`

Valida un manifiesto registrado: número de archivos 1–10, tamaños enteros (no booleanos) entre 0 y 524 288 000 bytes, total agregado ≤1 073 741 824 bytes, IDs únicos, orden definido, digests SHA-256 válidos y estructura de bloques coherente con B=2 097 152 bytes en el perfil de producción. Para N>0, número de bloques = techo(N/B); para N=0, cero bloques y digest SHA-256 del contenido vacío; último bloque con longitud real. Verifica los límites inclusive y sumas sin overflow; máximo teórico de 521 bloques por lote. No acepta claves duplicadas de JSON, valores NaN/Infinity, estructuras excesivamente anidadas ni propiedades desconocidas del esquema aprobado. Política de nombres y serialización canónica: API v1.1 §§6/14 y seguridad v1.0. No crea o corrige el manifiesto. El tamaño alternativo experimental solo se admite en perfiles de fixtures explícitamente registrados, no en el perfil del MVP.

API v1.1 es la referencia aprobada. Validar el esquema exacto de §§6/14, JSON estricto y JCS, UUIDv4, digest y 1024 B UTF-8 por nombre sin normalizar; manifiesto canónico ≤64 KiB, oferta ≤256 KiB. Distinguir esquema interno experimental de formato de red. PASS de conformidad requiere evidencia de todas las comprobaciones pertinentes; si falta evidencia de representación o digest, declarar INCONCLUSIVE para ese alcance. No implica identidad, consentimiento, integridad real ni publicación segura.

### 5.3. `verify_file_integrity`

Función principal y demostración mínima del MCP: comprobar un archivo realmente transferido por una prueba de LocalDrop, no solo comparar dos valores copiados de logs. Leer archivo original y recibido exportados en la zona de fixtures, calcular SHA-256 incrementalmente (fragmento candidato 64 KiB), contar bytes y comparar ambos contra tamaño/digest de expectativa independiente generado antes de transferir. Verificar los dos archivos, incluso el vacío; no asumir que dos hashes coincidentes con un log no confiable son suficientes. Si el digest esperado no está registrado o falta el archivo, informar `INCONCLUSIVE`; si tamaño o digest no coinciden, `FAIL`. No retornar contenido, muestras de bytes, nombres reales, claves ni rutas. Los hashes de fixtures sintéticos sí pueden devolverse. Los cambios durante la lectura invalidan el ensayo: catálogo congelado, control de metadatos/identidad del archivo y protección del directorio; no garantizar una instantánea ante un escritor hostil.

`PASS` prueba coincidencia de contenido de esos artefactos con la expectativa, no que la conexión estuvo autenticada ni que un archivo fue publicado de forma durable. Para un caso de corrupción, el resultado del tool debe ser `FAIL`; la prueba del MCP pasa si detectó correctamente ese fallo.

### 5.4. `inspect_recovery`

Consume una traza estructurada sanitizada con identificadores de prueba, lote/archivo, rol, secuencia local, generación de sesión y eventos acotados. El esquema exacto se diseñará con el motor, API y banco de pruebas. No se lee un SQLite activo ni se reconstruye estado de recuperación por afirmaciones del agente. El productor de evidencia deberá registrar, cuando corresponda, verificación, escritura/flush, commit durable, ACK, suspensión, nueva autorización, validación del prefijo, offset de continuación y confirmación de archivo. La evidencia debe incluir oráculo independiente del offset y hash de prefijo cuando se quiera afirmar que éste es íntegro; verificar los bytes del snapshot de prefijo y hashes esperados si se aportan. Una traza que solo dice «durable» o «válido» no prueba durabilidad física ni integridad. No ordenar relojes de máquinas distintas como si fueran un reloj común: usar secuencias por productor, IDs de correlación y dependencias explícitas; si falta evidencia causal, declarar `INCONCLUSIVE`.

Comprobar: offsets dentro de tamaño, alineación a B salvo final exacto, avance contiguo, verificación antes de escritura aceptada, flush antes de commit antes de ACK; reinicio tras checkpoint persistido sin ACK; descarte de exceso no durable; nuevo consentimiento y generación de sesión para continuar; primer byte reenviado coincide con offset receptor validado y ausencia de retransmisión de prefijo válido; no iniciar el archivo siguiente sin confirmar el anterior. Diferenciar bloque durable y ACK recibido. Cancelación definitiva y contexto expirado bloquean continuación; prefijo corrupto invalida recuperación, no se repara selectivamente. Verificar eventos de cancelación/confirmación solo si hay evidencia suficiente de orden y propiedad del resultado; no inventar una decisión de carrera. Para eventos faltantes, truncados o ambiguos, no declarar éxito. No realizar ninguna modificación o continuación real. Aplicar además RN-16 exacta/estimada/indeterminada, S* 30 s y conciliación terminal 24 h desde commit R, fuente confirmada exenta solo con recibo verificado, barreras de cancelación y cupos 10/128. No afirmar cumplimiento del gate T ni durabilidad física únicamente por eventos declarados.

Caso conceptual basado en AC-17: archivo 500 MiB, checkpoint durable de 350 MiB (367 001 600 bytes, 175 bloques de 2 MiB), resto 150 MiB (75 bloques). Si la traza evidencia que el primer byte reenviado es 367 001 600 y no se reenvió ningún bloque durable, la comprobación correspondiente puede pasar. La integridad final se verifica por separado con `verify_file_integrity`. Los resultados de durabilidad, seguridad y pruebas físicas siguen dependiendo de los ensayos de origen.

### 5.5. `summarize_metrics`

Usa exclusivamente mediciones exportadas de pruebas o investigación, con versiones, configuración, tamaño de fixture y tiempos de cada fase. No genera estimaciones de mediciones ausentes. Para duración de transmisión positiva en segundos y bytes de contenido realmente transmitidos, velocidad promedio = bytes transmitidos / duración (B/s); reportar también bytes útiles y retransmitidos cuando se midan, sin mezclar ambos numeradores. Si falta denominador o es cero, devolver null con motivo. No sumar tiempos de cola/pausa al tiempo activo ni deducir bytes de red de longitud lógica; cabeceras/TLS se registran aparte si instrumentadas. Mantener memoria RSS/working set/PSS/heap como magnitudes distintas, no combinarlas; comparar dentro de misma plataforma, métrica, instrumentación y condiciones. En INV-01–03, separar calentamiento, fallos, repeticiones válidas y configuraciones; mediana, mínimo, máximo y tamaño de muestra por grupo, conservando fallos e indicando la dispersión según metodología vigente. No interpolar ni imputar faltantes. Los resultados parciales por métricas pueden ser útiles pero no acreditan el ensayo completo.

## 6. Resultado estructurado y semántica de errores

Estados internos de comprobación: `PASS` (evidencia suficiente de las comprobaciones declaradas), `FAIL` (contradicción observada), `INCONCLUSIVE` (evidencia insuficiente) y `ERROR` (solicitud, acceso o ejecución inválida). Una verificación de integridad con discrepancia es un resultado normal de herramienta, no un fallo de transporte. Un error de ejecución se distingue con el mecanismo de error de herramienta del SDK; errores de JSON-RPC/esquema se gestionan según revisión efectiva. En un conjunto de comprobaciones, un fallo observado no se convierte en inconcluso por otras comprobaciones omitidas; declarar cobertura y limitaciones por separado. No confundir un PASS con aprobación humana, CI verde o cumplimiento global de SDD.

Ejemplo conceptual de `tools/call` (se omiten metadatos y envelope de revisión MCP, los genera el SDK):

```json
{"name":"inspect_recovery","arguments":{"case_id":"recovery_500","file_id":"file_01"}}
```

Ejemplo de resultado hipotético cuando solo se dispone del offset declarado:

```json
{
  "schema_version": "1.0",
  "tool": "inspect_recovery",
  "case_id": "recovery_500",
  "status": "INCONCLUSIVE",
  "code": "MISSING_EVIDENCE",
  "data": {
    "declared_offset_bytes": 367001600,
    "validated_offset_bytes": null,
    "first_resumed_offset_bytes": null,
    "block_size_bytes": 2097152,
    "checks": [{"id": "offset_alignment", "status": "PASS"}]
  },
  "limitations": ["No existe traza de continuación ni evidencia independiente del prefijo."]
}
```

Códigos previstos: `OK`, `INVALID_ARGUMENT`, `CASE_NOT_FOUND`, `FILE_NOT_FOUND`, `ACCESS_DENIED`, `INVALID_SCHEMA`, `LIMIT_EXCEEDED`, `UNSUPPORTED_PROFILE`, `INTEGRITY_MISMATCH`, `INVARIANT_VIOLATION`, `MISSING_EVIDENCE`, `TIMEOUT`, `IO_ERROR`, `SNAPSHOT_CHANGED`. No incluir mensajes de excepción crudos, paths absolutos ni secretos. JSON Schema de entrada/salida y validación de aplicación se implementarán y probarán con el SDK seleccionado [M03].

## 7. Datos, almacenamiento y límites

Estructura propuesta (aún no creada):

```text
Proyecto_final/
  docs/mcp.md
  tools/localdrop_mcp/
    README.md
    pyproject.toml
    requirements.lock (o lockfile del gestor aprobado)
    src/localdrop_mcp/
      server.py
      contracts.py
      policy.py
      integrity.py
      manifests.py
      recovery.py
      metrics.py
    tests/
    fixtures/                 # pequeños, sintéticos, revisados
  evidencias/mcp/
  .codex/config.example.toml   # ejemplo sin paths reales, sujeto a revisión
```

El servidor se diseñará para ejecutarse con un entorno Python aislado fuera de Flutter, mediante el transporte stdio ratificado; el catálogo y snapshots de ensayo grandes se ubican en un directorio dedicado no versionado, autorizado por la persona al arrancar. No generar los archivos de 500 MiB dentro del repositorio. Guardar únicamente fixtures pequeños reproducibles, scripts autorizados y evidencias sanitizadas. Catálogo `catalog.json` versionado por esquema, creado fuera del MCP por el harness/persona; cada caso enumera IDs, artefactos relativos, tipo/perfil, origen de expectativa, versión de exportación y referencia de prueba. No aceptar actualizaciones del catálogo mediante tool. La expectativa del fixture se congela antes de ejecutar la prueba y se distingue de resultados producidos por el código bajo prueba. Las trazas y snapshots exportados se congelan antes de consultar. No depender de una base de datos compartida ni del esquema interno de Drift.

Límites de protección propuestos (del MCP, no del producto): 200 casos por catálogo, 50 por página, IDs ASCII `[A-Za-z0-9_-]{1,64}`, catálogo ≤1 MiB, manifiesto importado ≤256 KiB como presupuesto candidato del MCP; para conformidad de red aplicar 64 KiB al JCS del manifiesto y 256 KiB a la oferta, según API v1.1, métricas ≤2 MiB, traza JSONL ≤8 MiB y 20 000 eventos por caso, profundidad JSON ≤16, salida estructurada ≤64 KiB; archivo de fixture individual ≤500 MiB, comparación por streaming de hasta dos archivos (1 000 MiB leídos en total), una comprobación pesada a la vez. Limitar tiempo de ejecución (candidato 120 s para hashing, 30 s para análisis de metadatos; calibrar con equipos); imponer presupuesto también dentro del servidor, no solo timeout del cliente. Cancelar cooperativamente entre lecturas y liberar recursos; usar proceso acotado si no se puede interrumpir I/O de manera segura, no prometer cancelación inmediata de una syscall bloqueada. Rechazar inputs excesivos antes de reservar grandes buffers. Si el límite impide concluir, retornar error/inconcluso según causa, sin truncar silenciosamente una prueba. Los tamaños, tiempo y límites de herramientas pueden ajustarse mediante revisión sin cambiar SDD.

## 8. Modelo de permisos y seguridad

**Política ratificada:** las cinco herramientas son de solo lectura sobre evidencias exclusivamente sintéticas, sanitizadas y registradas previamente por el operador. Sanitizar datos reales no los convierte en fixtures autorizados. No se habilita diagnóstico activo de LAN, escritura de resultados en disco, generación de fixtures, modificación del catálogo ni control de transferencias mediante MCP. Los resultados se devuelven al cliente por stdio; cualquier exportación o registro persistente corresponde a un proceso separado autorizado. El proceso puede leer su código y dependencias necesarias, no recursos de usuario adicionales.

| Recurso/acción | Permitido | Restricción |
| --- | --- | --- |
| Catálogo y fixtures sintéticos | Lectura | Directorio explícitamente aprobado al arranque; IDs registrados. |
| Snapshots de pruebas y métricas | Lectura | Solo exportaciones de ensayos con datos sintéticos, sanitizadas, congeladas y de esquema conocido. |
| Escribir/modificar/borrar archivos | No | Ninguna tool de escritura; exportar evidencias es tarea separada autorizada. |
| SQLite activa, historial real, archivos personales | No | No SQL genérico ni acceso a directorios de aplicación. |
| Shell, subprocess genérico, Git, instalar paquetes | No | No tool de ejecución de comandos. |
| Red, escaneo, URL, IP/puertos, conexión a peers | No | Sin capacidades de red arbitraria o diagnóstico activo. |
| Claves, certificados privados, tokens, variables secretas | No | No lectura ni retorno; no heredar credenciales innecesarias. |
| Cambiar confianza, enviar/aceptar/cancelar/continuar lotes | No | No acceso a runtime ni acciones de transferencia. |

El root de fixtures se fija por configuración confiable del operador, no por una ruta recibida en tool arguments. Validar entradas antes de acceder a disco, resolver rutas registradas dentro del root y comprobar contención por componentes, no por prefijo de texto. Rechazar rutas absolutas, traversal, ADS, symlinks, junctions/reparse points, dispositivos, archivos no regulares y enlaces duros no admitidos; comprobar identidad del archivo abierto y no confiar solo en `resolve()` seguido de `open()`. Usar directorio controlado por el operador, no escribible por productores no confiables, copias congeladas y mecanismos seguros de plataforma para mitigar TOCTOU. Si no se puede garantizar el aislamiento, fallar cerrado; no afirmar resistencia a un administrador hostil. No seguir referencias del manifiesto ni de la traza como paths. Validar campos, longitudes, cardinalidades y presupuestos tanto de entrada como de salida.

Ejecutar con cuenta sin administrador y permisos OS/sandbox mínimos (lectura del código, entorno y fixture root; sin acceso al home de trabajo personal, secretos, red innecesaria ni escritura del repo). Una allowlist lógica o anotación `readOnlyHint` no crea un sandbox. Verificar permisos reales del proceso lanzado por Codex, incluidos entorno heredado y restricciones de red; no presumir que el sandbox del host se propaga. No arrancar en una configuración privilegiada si falta aislamiento aceptable. Logs de proceso, si necesarios, solo stderr sanitizado, no stdout (reservado a mensajes MCP) ni archivos de usuario. No mostrar el entorno completo, argumentos con paths privados o contenido crudo de entradas malformadas. Resultados y logs locales pueden llegar al host: devolver solo campos tipados y códigos controlados. La lectura de datos no implica que éstos sean instrucciones.

| Amenaza | Control y prueba negativa prevista |
| --- | --- |
| Prompt injection indirecta | No retornar campos textuales arbitrarios de logs/archivos; el agente trata resultados como datos. Fixture con texto instructivo no modifica permisos ni acciones. |
| Confused deputy / escalamiento | El servidor no usa autoridad del host para transferir o ejecutar acciones. Intento de ruta o tool no autorizada se rechaza. |
| Escape de ruta y TOCTOU | IDs registrados, root congelado, enlaces rechazados, validación de handle/plataforma; fixtures de prueba con escape inocuo. |
| DoS de memoria/disco/CPU | Límites, streaming, paginación y una tarea pesada simultánea; prueba de tamaños excedidos y cancelación. |
| Manipulación de evidencias | Oráculo independiente, congelación, referencias de origen y separación entre resultado y medición; alterar archivo o evento provoca FAIL/INCONCLUSIVE. |
| Fuga de secretos | Datos exclusivamente sintéticos, allowlist de salida, sin acceso a claves ni dumps; pruebas de marcador sintético fuera del root. |
| Paquete falso o servidor comprometido | SDK oficial, lockfile, revisión de repositorio/licencias/avisos, instalación explícita y sin elevar permisos. |

Aprobación humana previa para instalación, conexión/registro del MCP, cambios de root o catálogo autorizado, nuevos permisos y herramientas. Las llamadas ordinarias de solo lectura quedan dentro del encargo aprobado y controles del host; no deben generar prompts de aprobación redundantes si ya se autorizó el caso. Las políticas del host no reemplazan validación del servidor. Riesgos residuales: herramienta o dependencia comprometida, evidencia fabricada por productor autorizado, límites de aislamiento del SO, datos que parezcan sintéticos pero no lo sean. Mitigación mediante revisión, pruebas y control humano, no certificación absoluta. Referencias [M06–M07] y `AGENTS.md` §§10–11.

## 9. Configuración de Codex y uso futuro (no ejecutar ahora)

Tras aprobar implementación, elegir Python 3.11+ compatible, comprobar versión de Codex, revisar SDK oficial y lockfile, instalar en venv dedicado y ejecutar pruebas del servidor. La documentación actual de Codex admite stdio, `codex mcp add`, `codex mcp list` y configuración `[mcp_servers.<name>]` con allowlist [M08]. Comprobar la sintaxis disponible mediante `codex mcp --help` y la configuración efectiva del cliente local antes de registrar. No utilizar descargas automáticas en cada arranque. La instalación/registro exige autorización humana según AGENTS.md.

Ejemplo TOML de referencia, no configuración lista para ejecutar. Sustituir marcadores por rutas revisadas localmente; no versionar rutas personales ni tokens. La función de arranque `-m localdrop_mcp.server` y `--fixture-root` son interfaz propuesta de nuestro código, aún inexistente. En Windows, usar rutas absolutas con comillas TOML literales y un ejecutable del venv revisado.

```toml
[mcp_servers.localdrop_diagnostics]
command = '<RUTA_VENV>\Scripts\python.exe'
args = ['-m', 'localdrop_mcp.server', '--fixture-root', '<ROOT_FIXTURES_AUTORIZADO>']
enabled = true
enabled_tools = ['list_test_cases', 'validate_manifest', 'verify_file_integrity', 'inspect_recovery', 'summarize_metrics']
startup_timeout_sec = 20
tool_timeout_sec = 150
```

El módulo deberá estar instalado en el venv mediante procedimiento aprobado; no depender del directorio actual ni de un PATH no confiable. No pasar claves por argumentos. Comprobar que solo las cinco herramientas aprobadas están disponibles; si el cliente no acepta alguna opción de configuración, adaptar explícitamente sin relajar la política del servidor. Para revisar el protocolo, usar un cliente de pruebas oficial del SDK y opcionalmente MCP Inspector (herramienta local que requiere instalación/aprobación aparte). Codex debe invocar herramientas reales y el transcript mostrar sus resultados; `codex mcp list` por sí solo no acredita uso.

Ejemplo de encargo futuro a Codex: «Consulta los casos disponibles del MCP localdrop_diagnostics. Para el caso sintético de recuperación autorizado, comprueba los offsets mediante inspect_recovery y la integridad final mediante verify_file_integrity. Explica las anomalías y evidencia faltante, no ejecutes comandos ni modifiques archivos». El prompt no es una autorización para iniciar pruebas de red ni modificar el runtime.

## 10. Estrategia TDD, pruebas y criterios de aceptación del MCP

Los identificadores MCPT son propios de la herramienta, no nuevos RF de la SDD. Aplicar Red–Green–Refactor a verificadores puros, política de acceso, contratos y finalmente integración MCP. No generar pruebas verdes después del código y llamarlas TDD sin evidencia. Los casos se ejecutarán cuando esté autorizada la implementación. Los siguientes resultados son esperados, no observados.

| ID | Caso | Resultado esperado |
| --- | --- | --- |
| MCPT-01 | Listado del catálogo vacío y con casos; paginación | Solo IDs permitidos, orden estable, sin rutas ni datos sensibles. |
| MCPT-02 | Original/recibido iguales, incluidos 0 bytes y bloque final corto | PASS de integridad con tamaños y SHA-256 calculados. |
| MCPT-03 | Recibido con un byte alterado o tamaño diferente | FAIL; prueba del verificador pasa si detecta discrepancia. |
| MCPT-04 | Falta expectativa independiente, archivo o traza | INCONCLUSIVE; jamás inventar resultado. |
| MCPT-05 | Manifiesto límite válido y +1, 0/11 archivos, JSON duplicado, JCS/digests, nombres 1024/1025 B y bloques inválidos | Validar API v1.1; rechazar inválidos, conservar Unicode y separar conformidad de evidencia insuficiente. |
| MCPT-06 | 500 MiB, 350 MiB durable, continuación correcta, hash final independiente | PASS únicamente para comprobaciones con evidencia suficiente. |
| MCPT-07 | ACK antes del commit, offset no alineado, reenvío de bloque durable o corrupción del prefijo | FAIL al observar violación; no realizar recuperación ni corregir estado. |
| MCPT-08 | ACK perdido después del commit, traza incompleta, relojes diferentes | Diferenciar evento durable de recibido; INCONCLUSIVE si no hay causalidad suficiente. |
| MCPT-09 | Métricas con tiempo cero/faltantes y datos heterogéneos | null y motivo; separar configuraciones y métricas de memoria. |
| MCPT-10 | IDs con traversal, rutas absolutas, enlaces/reparse points, hardlinks y marcador fuera de root | Denegación, sin leer marcador externo ni exponer contenido. |
| MCPT-11 | JSON grande, archivo excedido, llamadas concurrentes, cancelación | Presupuestos respetados, recursos liberados; sin falsos PASS. |
| MCPT-12 | Instrucción maliciosa en fixture y campo de secreto sintético | No ejecutar instrucción, no devolver campo libre ni ampliar permisos. |
| MCPT-13 | Cliente oficial y Codex: catálogo, llamada válida e inválida, salida conforme a esquema | Interoperabilidad real, versión registrada, errores distinguibles. |
| MCPT-14 | Comparar inventario/hash de artefactos antes y después; inspeccionar accesos | No modificar fixtures ni repo por tool; permisos efectivos verificados. |
| MCPT-15 | Build de release y revisión de dependencias del producto (fase autorizada) | MCP y adaptador TLS de ensayo ausentes del artefacto final. |

Para `MCPT-06` puede usarse primero una traza sintética de oráculo conocido para probar el verificador. La demostración académica debe añadir una evidencia producida por una ejecución real de LocalDrop. No usar la coincidencia entre generador y verificador como sustituto del ensayo de aplicación. No afirmar prueba de mTLS, durabilidad física o seguridad completa a partir de logs. Las pruebas de SDK y del MCP son independientes de las pruebas Dart.

## 11. Integración con Agent Skill, investigación y flujo de desarrollo

El MCP proporciona operaciones verificables; el Agent Skill propio proporcionará instrucciones reutilizables para diseñar, ejecutar (cuando autorizado) y revisar pruebas del protocolo. El Skill no concede permisos al MCP ni necesita que la aplicación incorpore IA. El archivo de instrucciones v0.1 está en `.agents/skills/localdrop-protocol-verification/SKILL.md`. INC-12 verificará reconocimiento, activación y evaluación con/sin Skill según [el diseño de evaluación](agent_skill.md). Se propone que el Skill consulte el catálogo, seleccione pruebas pertinentes y utilice integridad, manifiesto, recuperación y métricas como oráculos auxiliares; no invocar herramientas con datos reales. Registrar activación y mejora verificable, no contabilizar existencia del MCP como cumplimiento automático del bloque avanzado.

| Investigación | Aporte del MCP | Límite |
| --- | --- | --- |
| INV-01 | `verify_file_integrity` + `summarize_metrics` sobre variantes de lectura | No mide memoria por sí mismo. |
| INV-02 | Resumen por configuración de bloques y número de observaciones | No cambiar el bloque de producción de 2 MiB. |
| INV-03 | `inspect_recovery` y hash final; resumen de bytes y duración | No simula desconexión ni causa fallo. |
| INV-04 | Contrastes de evidencia de autorización e integridad si están disponibles; pruebas de seguridad propias | No verifica el handshake TLS, ni decide ADR-06, ni reemplaza STRIDE. |

Orden propuesto: (1) documentar las decisiones ratificadas y revisar contrato mínimo; (2) fijar SDK compatible y política de aislamiento; (3) TDD de catálogo + integridad con fixtures pequeños; (4) integrar cliente MCP real y probar denegaciones; (5) desarrollar validación de manifiesto según API v1.1; (6) añadir recuperación/métricas con exportación del banco real; (7) demostrar uso por Codex, integrar evaluación del Skill y registrar evidencias. No abrir implementación antes de autorizar la fase. No retrasar el motor Flutter por funcionalidades MCP accesorias; priorizar un primer incremento verificable con catálogo e integridad, sin confundirlo con la entrega completa. El alcance aprobado incluye las cinco herramientas. Si surge una limitación de tiempo o viabilidad que obligue a reducirlo, solicitar una decisión humana explícita y actualizar el diseño, sin reducir obligaciones de la SDD.

## 12. Evidencias y criterio de cierre académico

Conservar en `evidencias/mcp/`, una vez generado y revisado:

- `README.md`: propósito, entorno (versiones Python, SDK MCP, Codex, revisión del protocolo), instalación y reproducción sin secretos.
- `catalogo-sanitizado.json` y `contratos/`: herramientas y esquemas efectivos; permisos y configuración ejemplo revisados.
- `pruebas/`: comandos, resultados reales, red/green/refactor, negativas y verificación del confinamiento; hashes de fixtures sintéticos relevantes.
- `invocaciones/`: transcript o capturas de Codex usando herramientas reales, un caso válido y otro con anomalía, referencias al código y evidencia fuente.
- `uso-localdrop.md`: caso de aplicación real (transferencia de fixture, exportación aprobada, verificación por MCP, resultado independiente), commit/PR, interpretación humana y limitaciones.

En `docs/bitacora_ia.md` registrar la decisión del usuario, prompt, funciones delegadas, qué se comprobó independientemente, errores reales del agente y sus correcciones, evidencias y aprobaciones. No modificar bitácora sin autorización. No inventar errores para alcanzar el mínimo académico de tres. No guardar entornos virtuales, snapshots grandes, certificados, logs crudos, paths personales ni tokens. Revisar `.gitignore` en la fase autorizada. CI podrá verificar pruebas del MCP por separado del build de Flutter, tras aprobación del workflow; no exigir Codex/modelo remoto para unit tests deterministas.

Criterios de entrega de INC-11: código del servidor y las cinco herramientas en repo, dependencia revisada y fijada, stdio y contratos compatibles con cliente, pruebas automatizadas de las cinco herramientas (positivas y negativas), uso real desde Codex sobre evidencia sintética de LocalDrop, configuración reproducible, revisión humana de permisos efectivos y resultados, documentación actualizada y referencias a commits/PR. Distinguir la demostración académica mínima de una función real del cumplimiento completo del alcance ratificado. La defensa debe poder mostrar qué hace la herramienta, por qué es independiente, cómo se controla acceso, un resultado normal y un fallo detectado. No declarar cumplido MCP solo por redactar este documento.

## 13. Estado y decisiones pendientes

| Punto | Estado |
| --- | --- |
| ADR-13: MCP fuera del runtime y recursos de prueba | Ratificado según AGENTS.md |
| Python y transporte stdio local | Ratificados el 07/12/2026 |
| Cinco herramientas del §5 | Ratificadas; implementación y pruebas pendientes |
| Solo lectura de evidencias sintéticas autorizadas | Ratificado; verificar confinamiento efectivo |
| Servidor propio `localdrop_diagnostics`, verificadores deterministas | Diseño base conservado; nombre técnico y organización revisables |
| Límites operativos, estructura y esquemas detallados | Propuestas pendientes de revisión |
| SDK y protocolo efectivo, versiones, licencia, avisos | Verificación documental inicial; resolver antes de instalar |
| Formato de manifiestos, exportación y trazas | Manifiesto ratificado en API v1.1; exportación y trazas propias pendientes de diseño del banco |
| Aislamiento Windows/Linux de desarrollo y permisos reales | Pendiente de implementación y prueba |
| Código, tests, conexión Codex, CI, evidencias de uso | No realizados |
| Skill y comparación con/sin Skill | Pendiente; tarea separada |

Estado de esta revisión: diseño sincronizado con API v1.1 y seguridad v1.0; no se ha implementado, instalado, conectado o probado el servidor ni el Skill. ADR-06 está definido documentalmente y abierto técnicamente. Los permisos, herramientas y transporte no cambian. Las pruebas de aislamiento real (ST-30/31, MCPT-10 y relacionados) son obligatorias antes de declarar uso seguro.

## 14. Referencias técnicas externas

Consultadas en la elaboración de v0.1 el 07/12/2026; se conservan en v0.2 sin una nueva verificación externa. Evidencia documental de capacidades, no pruebas locales ni auditoría de dependencias.

- [M01] Model Context Protocol. [The 2026-07-28 Specification](https://blog.modelcontextprotocol.io/posts/2026-07-28/). Publicación del 28/07/2026.
- [M02] MCP Specification. [Transports overview, revisión 2026-07-28](https://modelcontextprotocol.io/specification/2026-07-28/basic/transports).
- [M03] MCP Specification. [Tools, revisión 2026-07-28](https://modelcontextprotocol.io/specification/2026-07-28/server/tools).
- [M04] MCP. [SDK oficial Python v2](https://py.sdk.modelcontextprotocol.io/v2/) y [repositorio](https://github.com/modelcontextprotocol/python-sdk).
- [M05] MCP Python SDK. [Cambios y migración v2](https://github.com/modelcontextprotocol/python-sdk/blob/main/docs/whats-new.md); [SDK TypeScript v2](https://ts.sdk.modelcontextprotocol.io/v2/) como alternativa.
- [M06] MCP. [Security Best Practices](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/security_best_practices), revisión 2026-07-28.
- [M07] `docs/investigacion.md` v0.2, INV-04 y anexo de seguridad agentic (fuente interna); `AGENTS.md` §§10–11.
- [M08] OpenAI. [Model Context Protocol en Codex](https://developers.openai.com/codex/mcp), documentación de configuración y uso local.
# MCP ejecutado para el MVP (08/12/2026)

Se implementó un servidor local de diagnóstico **stdio**, separado del runtime Flutter, con el [SDK oficial Python MCP 2.3.0](https://py.sdk.modelcontextprotocol.io/). Código: [`tools/localdrop_diagnostics/server.py`](../tools/localdrop_diagnostics/server.py). Expone **una** herramienta real, `verify_file_integrity(case_id, expected_sha256)`, para el caso sintético allowlisted `demo`. Lee como máximo 50 MiB de `evidencias/mcp/fixtures/`, rechaza identificadores desconocidos y enlaces simbólicos, y devuelve tamaño, hash y `PASS`/`FAIL`/`ERROR`. No acepta rutas arbitrarias, no escribe, no usa red, shell, claves ni SQLite activa. Esto reduce explícitamente el contrato histórico de cinco tools que se conserva debajo; las otras cuatro **no están implementadas** en el MVP.

Desde la raíz del repo, con `uv` y Python 3.14 instalados:

```powershell
uv run --no-project --python 3.14 --with mcp==2.3.0 python tools/localdrop_diagnostics/client_probe.py
```

La primera ejecución puede descargar dependencias de desarrollo. La prueba usa [`client_probe.py`](../tools/localdrop_diagnostics/client_probe.py), un cliente compatible del mismo SDK que lanza el servidor por stdio, negocia `initialize`, ejecuta `tools/list` y tres `tools/call` con aserciones. La ejecución real local terminó con código 0 y resultados `PASS`, `FAIL` y `ERROR`; [transcript sanitizado](../evidencias/mcp/sesion-mvp.md). El resultado `PASS` acredita únicamente la integridad del fixture frente al hash esperado, no una transferencia física, CI o autenticación de pares. El servidor no se registró como herramienta permanente del cliente Codex; la sesión de prueba sí utilizó el protocolo MCP real.
