# Reproducción documental

Desde la raíz, con Node 24.20.0 y paquetes locales ya disponibles. `$paquetesBdd` contiene Gherkin 43.0.0 y Messages 35.0.0. Para Mermaid se reutilizó el bundle 11.16.0, sus assets y jsdom 30.1.2.

```powershell
$salida = Join-Path ([IO.Path]::GetTempPath()) ('localdrop-sec03-' + [guid]::NewGuid().ToString('N'))
node evidencias/bdd/validar-gherkin.cjs $paquetesBdd spec/escenarios.feature spec/spec.md $salida
node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON evidencias/api/validar-mermaid.mjs $bundleMermaid $jsdomDir docs/seguridad.md docs/api.md docs/arquitectura.md
node evidencias/api/validar-api.cjs
node evidencias/seguridad/validar-transcript.cjs
git --no-optional-locks diff --check
git --no-optional-locks diff --cached --check
```

La conservación del BDD se comprobó byte a byte contra el prefijo de la copia inicial, cuyo hash se registra en estado-inicial.json. Los tamaños máximos de ejemplos compactos se calculan en el validador. El cuerpo crudo sigue limitado antes del parser. Esta comprobación abarca fixtures tipados y un control de equivalencia, no una certificación general de JCS, ni TLS. Los negativos Mermaid y JSON son documentales.
