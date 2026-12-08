# Auditoría posterior a las correcciones BDD

## Resultado

El 7 de diciembre de 2026 se volvió a validar la copia de trabajo de `planificacion_de_proyecto` con el parser y compilador oficiales. El archivo conserva 1 funcionalidad y 15 reglas. Las 121 definiciones producen 216 casos concretos, con cero errores de sintaxis y cero nombres compilados repetidos. La SDD v1.0 conserva el SHA-256 `17c59b2a3cd81f067cfc27f2d6e77e7997e1e9033c41ca17b262aaa2b6b9446d`.

## Cambios y conservación

Se conservaron las 97 definiciones originales con correspondencia individual y se añadieron 24. Dentro de las 97, se ajustaron pasos o filas en 15, títulos en 34 y etiquetas en 61. Los cambios pueden coincidir sobre una misma definición. El [inventario](inventario-cambios.json) registra el título y línea anteriores y posteriores de cada definición y enumera las nuevas.

| Bloque | Justificación |
| --- | --- |
| Confirmación y confianza | Se separó la pérdida de una confirmación intermedia de la final y se añadió un caso para comprobar el bloqueo de revocación con un equipo durante la operación. |
| Admisión, FIFO y recuperación | Se hicieron observables la revalidación del destino, los plazos al tomar turno y los rechazos al faltar espacio o capacidad. Se mantuvieron los casos de límite y rechazo previo. |
| Suspensión y cancelación | Se separó perder la notificación de pausa de perder conectividad. Se comprobaron ambos roles en cancelación desconectada y los dos órdenes de la carrera. |
| Identidad, descubrimiento y QR | Se añadieron el cambio de IP local, señales UDP observables, campos de QR válido y el límite de 120 s consultado al generador. |
| Integridad, métricas y memoria | Se añadió el lote de dos archivos vacíos, fuentes alteradas en preparación o transmisión, métricas con datos conocidos y un ensayo complementario de streams. |
| Calidad | Se separó el rechazo de una continuación de la espera de consentimiento y la liberación del turno del reencolado. El recorrido bidireccional de transferencia se conservó integrado. |

## Tres niveles de cobertura

| Nivel | Resultado |
| --- | --- |
| Documental | 100 de 102 identificadores etiquetados. Todos los RF, RN, FL, HU y AC tienen referencias. Cada definición está asociada a un RF, RN o RNF. |
| Semántico | El agente contrastó las condiciones, acciones y resultados de cada corrección con la SDD. La [matriz de cierre](matriz-cierre.md) vincula los 17 hallazgos con sus comprobaciones. |
| Pruebas ejecutadas | Se ejecutaron el parser, el compilador y comprobaciones documentales. La aplicación, los dispositivos, la instrumentación y las definiciones de pasos quedan pendientes de ejecución. |

El alcance se mantuvo en Android y Windows y en las conductas aprobadas. Los escenarios preservan los valores fijos de QR, cuotas y vencimiento. Los tiempos provisionales y el tamaño candidato de bloque siguen parametrizados en el diseño de la verificación. RNF-11 y RNF-12 se comprobarán por revisión técnica. RNF-04 requiere mediciones y revisión del código cuando se implemente.

**Dictamen documental del agente:** listo para revisión humana. La aprobación de la fase BDD queda pendiente.

[Resultado posterior](parser-posterior.json) · [Estadísticas](estadisticas-comparativas.md) · [Trazabilidad](matriz-trazabilidad.json) · [Reproducción](reproduccion.md)
