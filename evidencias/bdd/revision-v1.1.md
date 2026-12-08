# Revisión oficial BDD · SDD v1.1

Se incorporó la ratificación temporal. Las 121 definiciones anteriores se conservaron por título. Tres cambiaron pasos o etiquetas y una amplió su tabla de ejemplos. Se añadieron diez definiciones y se eliminaron cero.

| Indicador | SDD v1.0 | SDD v1.1 |
| --- | ---: | ---: |
| Reglas Gherkin | 15 | 15 |
| Escenarios individuales | 86 | 93 |
| Esquemas | 35 | 38 |
| Filas de ejemplos | 130 | 137 |
| Total de definiciones | 121 | 131 |
| Casos concretos compilados | 216 | 230 |
| Grupos de nombres concretos duplicados | 0 | 0 |
| Identificadores normativos con etiquetas | 100 de 102 | 100 de 102 |

## Definiciones existentes modificadas

| Línea vigente | Definición |
| ---: | --- |
| 862 | Recuperar un checkpoint tras un cierre entre escritura y persistencia |
| 1142 | No renovar el vencimiento de una suspensión por intentos sin éxito — <evento> |
| 1157 | Expirar una recuperación al cumplir 24 horas con la aplicación abierta |
| 1183 | Iniciar un plazo nuevo solo tras una reanudación efectiva y otra suspensión |

## Definiciones nuevas

| Línea vigente | Definición |
| ---: | --- |
| 1191 | Informar un vencimiento estimado tras un cierre entre heartbeats |
| 1199 | Usar la última evidencia confirmada cuando falla un heartbeat |
| 1206 | Continuar desde offset cero después de un cierre tras la aceptación |
| 1215 | Rechazar un heartbeat tardío de una generación anterior |
| 1221 | Bloquear la continuación con un retroceso de reloj tras <tipo> |
| 1233 | Contar parciales y contextos de vigencia indeterminada en la cuota — <limite> |
| 1247 | Cancelar definitivamente una recuperación de vigencia indeterminada |
| 1255 | Evaluar el mismo vencimiento al recuperarse la coherencia temporal — <resultado> |
| 1267 | Aplicar la vigencia local cuando los relojes de los pares difieren |
| 1274 | Mantener la vigencia UTC al cambiar solo la zona horaria |

Se conservaron los casos de reapertura, espera FIFO e intento fallido. La comprobación exacta se integró a la expiración existente. La evidencia del checkpoint se integró a la recuperación tras caída. La estimación y su aviso comparten escenario. Los esquemas nuevos cubren dos reinicios, dos límites de cuota y las ramas vigente/vencida con un mismo plazo.

## Validación oficial

Node.js 24.20.0, Cucumber Gherkin 43.0.0 y Messages 35.0.0 de una instalación aislada anterior. Se comprobaron parser y compilador oficiales, parámetros, tablas, nombres compilados, etiquetas y matriz normativa. Cero errores e incidencias. RNF-11 y RNF-12 se verifican por arquitectura, inspección y pruebas. Se contrastaron los comportamientos afectados con la SDD. La validación fue sintáctica y documental.

- [Resultado oficial v1.1](parser-v1.1.json)
- [Matriz normativa oficial v1.1](matriz-trazabilidad-v1.1.json)
- [Resultado oficial anterior](parser-posterior.json)
- [Instrucciones](reproduccion.md)
