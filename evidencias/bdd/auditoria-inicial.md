# Auditoría inicial de BDD

La revisión del 7 de diciembre de 2026 se realizó en `planificacion_de_proyecto`, con `HEAD` en `687411a`, sobre la copia de trabajo. La fuente normativa fue la SDD v1.0. Este documento conserva los hallazgos y resultados relevantes de esa auditoría previa a las correcciones.

## Resultado inicial

- El parser y compilador oficiales `@cucumber/gherkin` 43.0.0 aceptaron el archivo sin errores de sintaxis ni discrepancias entre parámetros y columnas.
- El AST contenía 1 funcionalidad, 15 reglas, 68 escenarios individuales y 29 esquemas. Sus 118 filas de ejemplos produjeron 186 casos concretos en total.
- Los 97 escenarios tenían referencias válidas. Se encontraron etiquetas para 100 de 102 identificadores. RNF-11 y RNF-12 se reservaron para revisión técnica.
- El dictamen inicial fue **requiere correcciones**. La validación fue documental. No se ejecutaron pruebas funcionales.

## Hallazgos iniciales

Las líneas corresponden al archivo anterior a las correcciones. El SHA-256 de esa versión está en el [resultado inicial del parser](parser-inicial.json).

| ID | Gravedad | Líneas iniciales | Hallazgo |
| --- | --- | --- | --- |
| BDD-01 | Alta | 403, 527, 840, 849 | Faltaba provocar la pérdida de una confirmación intermedia y observar el bloqueo del siguiente archivo. |
| BDD-02 | Alta | 222–230 | La revocación solo se ejercitaba cuando el dispositivo no intervenía en una operación activa. |
| BDD-03 | Alta | 301–312, 600–608 | La revalidación en FIFO se centraba en la fuente. Faltaban destino, identidad y plazos de espera. |
| BDD-04 | Alta | 476, 889–917 | Faltaban las comprobaciones negativas de espacio y cuotas al reanudar y durante la recepción. |
| BDD-05 | Alta | 989–1013 | La cancelación desconectada cubría una dirección. Faltaban el rechazo desde el primer contacto y la carrera en que la cancelación se confirma primero. |
| BDD-06 | Media | 25–31, 61–82 | Faltaban el cambio de IP local y observaciones reproducibles de descubrimiento y expiración por UDP. |
| BDD-07 | Media | 130–152 | Los campos del QR válido y la prueba alrededor del límite de vigencia no eran explícitos. |
| BDD-08 | Media | 690–702 | La pérdida de la notificación agrupaba los estados de los dos extremos. |
| BDD-09 | Media | 711–735, 766–787 | Faltaban el cierre entre checkpoint durable y confirmación y la recuperación completa con fuente reseleccionada. |
| BDD-10 | Media | 539–587, 741–751 | Las métricas y el retroceso del progreso al checkpoint necesitaban datos esperados. |
| BDD-11 | Media | 301–312, 476–492, 790–810, 1016–1021 | Faltaban cambios de fuente durante preparación y transmisión y la oferta de un nuevo lote. |
| BDD-12 | Media | 549–555 | El caso de lote vacío presuponía parte de las confirmaciones y se concentraba en el progreso. |
| BDD-13 | Media | 43, 91, 419, 557, 571 | Algunas etiquetas aludían a conductas que el escenario no ejercitaba. |
| BDD-14 | Media | 440–445 | La afirmación sobre memoria carecía de un procedimiento reproducible de observación. |
| BDD-15 | Baja | 317, 403, 600, 741, 860 | Algunas secuencias largas agrupaban transiciones que convenía diagnosticar por separado. |
| BDD-16 | Baja | 92, 155, 790 y otros | Los 29 esquemas producían grupos de casos con nombres repetidos. |
| BDD-17 | Baja | Bitácora 1–5 y 1587–1595 | La bitácora aún no documentaba la auditoría de Gherkin. |

La propuesta inicial reservaba lotes múltiples y reanudación para ampliaciones. Ambos son parte de la SDD aprobada, por lo que los escenarios conservaron ese alcance. El tamaño de bloque de 1 MiB siguió siendo candidato. No se confirmó ningún hallazgo crítico.
