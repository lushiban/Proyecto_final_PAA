# Reproducción de la validación BDD

## Parser, AST, compilación y trazabilidad

La validación registrada utilizó Node.js 24.20.0, npm 12.2.2, `@cucumber/gherkin` 43.0.0 y `@cucumber/messages` 35.0.0. El script invoca `Parser`, `AstBuilder` y `compile` del paquete oficial. Usa el dialecto que devolvió el AST para comprobar los esquemas y compara cada fila de ejemplos con su caso compilado. [API de Cucumber Gherkin](https://github.com/cucumber/gherkin#usage)

Desde la raíz del repositorio, en PowerShell, instala las dos versiones en un directorio temporal aislado. Si ya están disponibles allí, puedes reutilizar ese directorio.

```powershell
$bddTools = Join-Path ([IO.Path]::GetTempPath()) ('localdrop-bdd-' + [guid]::NewGuid().ToString('N'))
$bddOutput = Join-Path $bddTools 'resultado'
npm install --prefix $bddTools --cache "$bddTools/npm-cache" --ignore-scripts --no-audit --no-fund --no-package-lock @cucumber/gherkin@43.0.0 @cucumber/messages@35.0.0
node evidencias/bdd/validar-gherkin.cjs $bddTools spec/escenarios.feature spec/spec.md $bddOutput
```

El script analiza todo el archivo, genera el AST en memoria, compila los casos y escribe cuatro JSON en el directorio de salida. Usa `resultado-parser.json` para comparar hashes, errores, conteos, grupos de nombres repetidos y cobertura documental. `matriz-trazabilidad.json`, `indice-escenarios.json` y `tablas-ejemplos.json` permiten revisar líneas y correspondencias. Un error sintáctico, fallo de compilación o incidencia de las comprobaciones auxiliares produce código de salida distinto de cero. El número de grupos de nombres repetidos se informa como métrica para poder reproducir también la comparación con la versión inicial.

La evidencia conservada en Git contiene solo resúmenes, el inventario de cambios y la matriz de la versión final. Los resultados utilizan rutas relativas al repositorio. La validación no instala dependencias de Flutter ni ejecuta escenarios funcionales.

## Observación futura de descubrimiento y QR

- Usar una LAN de prueba con comunicación entre clientes. Registrar las condiciones, los equipos, el instante del primer anuncio UDP y el de aparición del equipo. Repetir la observación bajo las mismas condiciones. Medir la expiración a partir del último anuncio recibido.
- Usar el objetivo y plazo parametrizados. Los valores de referencia de RNF-05 son 10 s para detección y 15 s sin anuncios para disponibilidad. Su uso en una prueba controlada no los convierte en un contrato definitivo ni en una garantía para cualquier red.
- Para el QR, controlar por separado el reloj del generador y el del lector. Probar un contacto inmediatamente anterior a los 120 s y otro exactamente en ese límite con un lector que todavía lo considera vigente. Registrar la decisión del generador y el resultado de la verificación de identidad. El contrato de representación y el mecanismo de comprobación corresponden a las decisiones técnicas posteriores.

## Evidencia futura de streams y memoria

Este protocolo complementa RNF-04, AC-11 y la investigación prevista por la SDD. Los valores de ensayo son datos de prueba. Los resultados y la instrumentación quedan pendientes de contar con la implementación.

1. Generar localmente archivos sintéticos de **10, 100 y 500 MiB** con un patrón reproducible o una semilla fija. Registrar el generador o comando, el tamaño exacto y SHA-256. Evitar incluir los archivos en el repositorio.
2. Usar la misma versión de la app, plataforma, equipos y LAN en cada comparación. Medir un intervalo de reposo y repetir cada tamaño al menos tres veces cuando el entorno lo permita. Registrar las condiciones, las herramientas y cualquier ejecución descartada.
3. Observar ambos extremos durante la transmisión. Registrar el orden y tamaño de las lecturas y escrituras que permite observar la instrumentación, el consumo de memoria de proceso en reposo y su máximo durante la operación. Mantener la misma métrica de memoria y método de muestreo dentro de cada comparación.
4. Revisar el código de la ruta de envío y recepción para identificar los límites de sus buffers y descartar una lectura que reserve el archivo completo. Contrastar esa revisión con el rastro de lecturas y escrituras sucesivas y con la memoria observada. Registrar duración, tamaño y SHA-256 del resultado por separado.
5. Para el experimento de referencia por lectura completa, limitarlo a tamaños seguros para la RAM y mantenerlo separado del producto. Registrar qué tamaños pudieron compararse. No es necesario cargar 500 MiB completos en memoria para el contraste académico.

La especificación no fija un límite numérico universal de memoria ni un tamaño definitivo de bloque. El valor candidato de 1 MiB puede parametrizarse en el ensayo. Ninguna medición de memoria se realizó durante esta corrección documental.

## Ratificación con SDD v1.1

Se reutilizaron `@cucumber/gherkin` 43.0.0 y `@cucumber/messages` 35.0.0 de una instalación anterior aislada. Con `$bddTools` apuntando a esa instalación y `$bddOutput` a un directorio temporal, ejecutar:

```powershell
node evidencias/bdd/validar-gherkin.cjs $bddTools spec/escenarios.feature spec/spec.md $bddOutput
```

El `resultado-parser.json` de esa ejecución se conserva como [parser-v1.1.json](parser-v1.1.json) y su matriz como [matriz-trazabilidad-v1.1.json](matriz-trazabilidad-v1.1.json). El informe y resultado históricos mantienen sus entradas de v1.0.
