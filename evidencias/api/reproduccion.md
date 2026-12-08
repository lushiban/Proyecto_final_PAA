# Reproducción de la validación documental

Ejecutar desde la raíz. Se usaron PowerShell 7 y Node.js 24.20.0, Cucumber Gherkin 43.0.0 y Messages 35.0.0, Mermaid 11.16.0 y jsdom 30.1.2. Se reutilizaron paquetes locales y el bundle ESM de una extensión VS Code. No se agregaron dependencias a Flutter.

Indicar las rutas locales al directorio que contiene los dos paquetes Cucumber, al bundle Mermaid con sus assets hermanos y a jsdom. Usar un directorio temporal para el parser. El control negativo se ejecuta como parte del analizador Mermaid. El cargador de estilos de ese analizador solo admite CSS local del bundle.

```powershell
$salidaBdd = Join-Path ([IO.Path]::GetTempPath()) ('localdrop-bdd-v12-' + [guid]::NewGuid().ToString('N'))
node evidencias/bdd/validar-gherkin.cjs $paquetesBdd spec/escenarios.feature spec/spec.md $salidaBdd
node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON evidencias/api/validar-mermaid.mjs $bundleMermaid $jsdomDir docs/api.md docs/arquitectura.md
node evidencias/api/validar-api.cjs
node evidencias/api/verificar-trazabilidad.cjs $paquetesBdd evidencias/api/linea-base-comparacion.json $salidaBdd
git --no-optional-locks status --porcelain=v2 --branch --untracked-files=all
git --no-optional-locks diff --check
git --no-optional-locks diff --cached --check
```

La línea base contiene hashes de las entradas v0.3/v1.1/v1.0, firmas de 131 definiciones y 230 casos Cucumber, textos normativos, huellas de diagramas y el inventario ADR. Se generó desde copias de entrada tomadas antes de editar. El comparador permite pasar esas copias como directorio en lugar de la línea base registrada. `--emitir` genera matrices en un checkout de reproducción donde esos nombres aún no existan. Sin `--emitir` la verificación es de solo lectura.

El verificador JSON comprueba ejemplos exactos y restricciones cruzadas, negativos de duplicados/Unicode/UTF-8/enteros y vectores JCS/SHA-256. Los límites se calculan por cotas y fixture. No representa una certificación de esquema completo ni una prueba de red. Mermaid y Gherkin se limitan a parser, compilación, correspondencia semántica revisada y trazabilidad. [Resultados](resultado-validacion-v0.4.json) · [Cálculos](calculos-limites.md).
