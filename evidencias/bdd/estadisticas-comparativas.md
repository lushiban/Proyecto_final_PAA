# Estadísticas comparativas

Resultados obtenidos con el mismo parser y compilador oficiales sobre la entrada inicial conservada y el archivo corregido. Los hashes de ambas entradas están en sus respectivos resultados JSON.

| Métrica | Inicial | Posterior |
| --- | ---: | ---: |
| Funcionalidades | 1 | 1 |
| Reglas | 15 | 15 |
| Escenarios individuales | 68 | 86 |
| Esquemas parametrizados | 29 | 35 |
| Definiciones totales | 97 | 121 |
| Pasos del AST | 541 | 672 |
| Tablas de ejemplos | 29 | 35 |
| Filas de ejemplos | 118 | 130 |
| Casos concretos compilados | 186 | 216 |
| Definiciones de ocho o más pasos | 14 | 13 |
| Grupos de nombres compilados repetidos | 29 | 0 |
| Errores de sintaxis | 0 | 0 |
| Incidencias de tablas, parámetros o referencias | 0 | 0 |
| Definiciones sin RF, RNF o RN asociado | 0 | 0 |
| Identificadores con etiqueta | 100 de 102 | 100 de 102 |

| Identificadores | Definidos | Etiquetados en ambas versiones |
| --- | ---: | ---: |
| HU | 13 | 13 |
| RF | 27 | 27 |
| RNF | 14 | 12 |
| RN | 18 | 18 |
| FL | 8 | 8 |
| AC | 22 | 22 |

RNF-11 y RNF-12 conservan la vía de verificación por revisión. El recuento de casos compilados corresponde a escenarios estructurados. Las pruebas funcionales no se ejecutaron.

[Parser inicial](parser-inicial.json) · [Parser posterior](parser-posterior.json)
