# Reproducción de la validación

La corrida conservada usó Node.js 24.20.0, Mermaid 11.16.0 y jsdom 26.1.0. Se reutilizó el paquete Mermaid de una extensión local de VS Code y un jsdom instalado. La corrección no instaló herramientas ni dependencias Flutter. El script recibe rutas al bundle ESM y al directorio de jsdom, que cada entorno establece localmente.

Desde la raíz del repositorio, con `$mermaidEsm` y `$jsdomDir` apuntando a esas dos herramientas, ejecutar:

```powershell
node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON evidencias/arquitectura/validar-arquitectura.mjs $mermaidEsm $jsdomDir
```

En el entorno de la comprobación, la entrada del bundle fue `mermaid.core-d26e65728d6f.js` en `webview/assets` de la extensión OpenAI para VS Code `26.1123.101703-win32-x64`. Mantener sus assets hermanos. El DOM carga únicamente estilos locales del directorio de Mermaid. Se llama al parser oficial para cada bloque y el diagrama `info` registra la versión. Una secuencia inválida de control debe obtener un error de sintaxis. Los resultados de esta corrida constan en [resultado-validacion.json](resultado-validacion.json). [API oficial de Mermaid](https://mermaid.js.org/config/usage)

El script también calcula SHA-256, contrasta las líneas e identificadores de la SDD y el BDD con las matrices y verifica segmentación y límites. Para conocer el resultado de la compilación oficial BDD de las mismas entradas, se usa el [registro archivado](../bdd/parser-posterior.json). El recuento de este script reproduce el dialecto y formato actuales, con cero ejecuciones de escenarios. Los aspectos que requieren revisión del significado están en el [informe posterior](informe-posterior.md).

Para comprobar el estado del proyecto antes y después:

```powershell
git --no-optional-locks status --porcelain=v2 --branch --untracked-files=all
Get-FileHash -Algorithm SHA256 -LiteralPath 'spec/spec.md','spec/escenarios.feature'
```

## Actualización v0.5

Ejecutar el mismo comando con la arquitectura v0.5 guardada. La [salida de v0.5](resultado-validacion-v0.5.json) registra hashes, sintaxis de Mermaid, trazabilidad vigente, cálculos y una comprobación estructural de los 14 escenarios de la propuesta. La evidencia [v0.4](resultado-validacion.json) conserva su hash y resultados previos. El archivo suplementario queda fuera de los 216 casos del BDD vigente. La comprobación estructural del suplemento verifica definiciones, nombres, etiquetas y orden de pasos.

## Ratificación v1.0

El mismo comando valida los ocho diagramas y el control negativo de v1.0. El script selecciona la matriz y la evidencia oficial de Gherkin correspondientes a SDD v1.1. El [resultado versionado](resultado-validacion-v1.0.json) conserva la salida de la corrida de cierre. Las salidas anteriores permanecen como evidencia de sus propias entradas.
