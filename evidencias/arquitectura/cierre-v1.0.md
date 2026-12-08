# Cierre de arquitectura v1.0 · LocalDrop

**Fecha** 07-12-2026\
**Rama** `planificacion_de_proyecto`\
**Resultado** diseño arquitectónico ratificado y documentalmente aprobado. Implementación y validación técnica pendientes.

## Decisión humana y alcance

El responsable aprobó el vencimiento estimado desde la última actividad durable válida si un cierre abrupto deja desconocido el instante de suspensión. Aceptó que el plazo observable pueda ser menor a 24 h desde el cierre y que se informe como estimado. También aprobó la política temporal simplificada, el bloqueo con vigencia indeterminada y la retención privada bajo las cuotas, con opción de cancelación definitiva. La retención física puede superar las 24 h e incluso prolongarse indefinidamente. La continuación sigue bloqueada hasta comprobar la vigencia.

El reloj civil local en UTC determina la vigencia en condiciones normales. El reloj monotónico mide intervalos durante la ejecución. Se eligió una comprobación básica, como detectar una hora actual anterior a una evidencia durable que deba precederla. Un cambio de zona horaria solo modifica la presentación. Se descartaron reconstrucción de tiempo o épocas monotónicas tras reinicio, NTP, verificación externa y mecanismos criptográficos de tiempo. Se acepta que la fiabilidad depende del reloj del dispositivo y que algunas manipulaciones pueden eludir las comprobaciones.

El heartbeat se registra solamente durante actividad local elegible con generación vigente. Los 30 s son un intervalo candidato. Los checkpoints con evidencia temporal válida pueden evitar escrituras redundantes. Una muestra fallida o tardía carece de poder para crear o extender un plazo. Se preserva el vencimiento al reiniciar, esperar en FIFO, negociar y fallar. Solo reanudar efectivamente y volver a suspender habilita otro plazo. Cuando se recupera la coherencia, se comprueba el vencimiento ya fijado. La limpieza atribuible por expiración comprobada, cancelación, revocación o invalidez conserva los archivos confirmados y los otros parciales válidos.

## Comprobaciones documentales

| Validación | Resultado |
| --- | --- |
| Cucumber Gherkin 43.0.0 y Messages 35.0.0 | Parser y compilador oficiales válidos. 121 → 131 definiciones, 216 → 230 casos concretos, 15 reglas. Cero errores de análisis, incidencias de parámetros/tablas/etiquetas o grupos de nombres duplicados. |
| Trazabilidad | 102 identificadores y cero diferencias entre el chequeo independiente, la matriz oficial y la matriz arquitectónica. Los 100 con respaldo de etiquetas BDD se conservan. RNF-11 y RNF-12 requieren arquitectura, código y pruebas. |
| Mermaid 11.16.0 | Ocho diagramas aceptados, control negativo rechazado, salida definitiva reproducible. |
| Coherencia de estados | 33 transiciones entre estados nombrados coinciden con los pares permitidos por SDD §9.1. La revisión también cubrió sus condiciones, las entradas/salidas, vigencia indeterminada como cualificador y la conservación de estados terminales. |
| ADR y hallazgos | 13 ADR contrastados. Doce ratificados y ADR-06 parcial. 15 hallazgos revisados, con ARQ-07 cerrado documentalmente. |
| Fórmulas y límites | Bloque 2 097 152 B, 250 bloques por archivo de 500 MiB, cota alcanzable de 521 por lote. Vencimientos de prueba obtenidos sumando 86 400 s al instante fiable o a la referencia durable válida. Sin mediciones experimentales. |

La revisión semántica cubrió listener y roles P2P, dependencias, fuente de reloj inyectada, separación entre confianza y consentimiento, aceptación durable con offset cero, verificación local antes de continuar, preservación de evidencias y modelo de datos sin campos de época o ticks persistidos. El inventario compara definiciones por título, conserva las 121 anteriores y distingue diez añadidas de cuatro modificadas. Las comprobaciones verifican documentación y compilación de especificaciones.

- [Texto normativo anterior y vigente](../bdd/cambios-sdd-v1.1.md)
- [Revisión oficial BDD v1.1](../bdd/revision-v1.1.md)
- [Matriz SDD–BDD–ADR–componentes](matriz-trazabilidad-v1.0.md)
- [Resultado oficial de Gherkin](../bdd/parser-v1.1.json) y [resultado de arquitectura y Mermaid](resultado-validacion-v1.0.json)
- [Matriz de cierre](matriz-cierre.md)

## Riesgos y condiciones del MVP

| Pendiente | Prueba y evidencia de aceptación | Fase responsable |
| --- | --- | --- |
| ARQ-01 · Publicación | Fallos entre staging, visibilidad, commit y ACK en cada destino admitido. Demostrar identidad durable, publicación exclusiva y reconciliación sin sobrescritura ni duplicación. | Adaptadores e integración. |
| ARQ-08 · Espacio | Agotar el almacenamiento en recepción y persistencia. Demostrar reservas, checkpoint, cancelación y resultado coherentes tras reabrir, sin tocar parciales válidos ajenos. | Investigación de persistencia e integración. |
| ARQ-14 · Plataforma | Configurar minSdk 29 y producir y verificar Windows x64. Revisar compatibilidad de plugins, permisos y artefactos. | Planificación e implementación de plataformas. |
| ADR-06 · Seguridad | Demostrar identidad bilateral antes de datos sensibles, protección de claves, rechazo de credenciales inválidas o revocadas y exclusión del banco del release. | Investigación de seguridad y validación del MVP. |
| Política temporal y heartbeat | Inyectar fallos, muestras tardías y retrocesos. Probar exactitud, retención, cancelación y vuelta a una referencia coherente. Medir intervalos observados y coste de commits. | Investigación y pruebas de persistencia. |
| Memoria, rendimiento e interoperabilidad | Medir buffers, memoria, tiempo y latencia de ACK. Demostrar flujos offline Android–Windows de ida y vuelta con equipos disponibles y fixtures sintéticos. | Investigación aplicada y validación física. |

La política temporal aprobada no requiere ampliar la arquitectura. Los riesgos técnicos siguen abiertos para sus fases correspondientes.
