# Anexo — INV-L01 ejecutada (lectura completa vs. streaming)

> Complemento de `docs/investigacion.md`, cuyo modelo teórico (INV-01, §3.4 y
> §4) se conserva. Este anexo registra una ejecución real y reproducible de la
> comparación a escala reducida, con archivos sintéticos de 1, 10 y 50 MiB.
>
> **Alcance explícito:** es una demostración de principio en Python, no un
> benchmark de Flutter ni de la transferencia real. No se usan tiempos de
> transferencia física como comparación.

## 1. Pregunta

¿Cómo cambia el pico de memoria y el tiempo de calcular SHA-256 si se lee el
archivo completo en memoria (variante A) o se procesa por bloques acotados
(variante B), para archivos de 1, 10 y 50 MiB?

Hipótesis, derivada de `docs/investigacion.md` §3.1 y §3.4:

- La retención de A es O(N); la de B es O(B), con B = 64 KiB de fragmento.
- El coste de tiempo total es O(N) en ambas variantes; B añade un coste
  constante por fragmento pero no cambia la clase de complejidad.
- La diferencia de memoria debe crecer con N; la de tiempo no debe crecer
  proporcionalmente a N.

## 2. Diseño

| Elemento | Detalle |
|---|---|
| Archivos | Sintéticos, generados con `random.Random(20261208 + N)`; contenido reproducible |
| Tamaños | 1 MiB, 10 MiB, 50 MiB (1 048 576; 10 485 760; 52 428 800 bytes) |
| Variante A | `Path.read_bytes()` y `hashlib.sha256(datos)` |
| Variante B | Lectura secuencial de bloques de 65 536 bytes con `sha256.update()` |
| Repeticiones | 5 por combinación (30 mediciones) |
| Orden | Secuencial, por tamaño y variante |
| Aislamiento | Un subproceso nuevo por medición: el pico de Working Set de cada proceso corresponde a su única medición |
| Tiempo | `time.perf_counter()` alrededor de la lectura + hash |
| Memoria Python | `tracemalloc`: pico de bytes asignados por el intérprete |
| Memoria de proceso | `PeakWorkingSetSize` vía PSAPI `GetProcessMemoryInfo` (Windows) |
| Corrección | Se compara el SHA-256 obtenido con el calculado previamente sobre el archivo |

Se distinguen dos métricas que no son equivalentes: el pico de `tracemalloc` es
la memoria *asignada por Python*; el Working Set es memoria *residente del
proceso* e incluye el intérprete, bibliotecas y cachés (~22 MiB de línea base).
La comparación válida es entre variantes dentro de la misma métrica [R11, R12,
R16].

## 3. Resultados

Entorno: CPython 3.11.9 (MSC v.1938, 64 bits), Windows 10.0.26200, Intel64
Family 6 Model 170, 22 núcleos lógicos, 16 866 729 984 bytes de RAM. Entorno
completo en `evidencias/investigacion/claude/entorno.json`.

### 3.1. Memoria (mediana de 5 repeticiones)

| Tamaño | Variante | Pico `tracemalloc` | Pico Working Set del proceso |
|---|---|---|---|
| 1 MiB | A — completa | 1 057 500 B (1,01 MiB) | 24 346 624 B (23,2 MiB) |
| 1 MiB | B — streaming | 131 628 B (0,13 MiB) | 23 363 584 B (22,3 MiB) |
| 10 MiB | A — completa | 10 494 687 B (10,01 MiB) | 33 742 848 B (32,2 MiB) |
| 10 MiB | B — streaming | 131 631 B (0,13 MiB) | 23 265 280 B (22,2 MiB) |
| 50 MiB | A — completa | 52 437 727 B (50,01 MiB) | 75 657 216 B (72,2 MiB) |
| 50 MiB | B — streaming | 131 631 B (0,13 MiB) | 23 212 032 B (22,1 MiB) |

Observaciones:

- El pico de A sigue al tamaño del archivo (1,01 / 10,01 / 50,01 MiB), como
  predice O(N).
- El pico de B es constante (~128,5 KiB) en los tres tamaños: el fragmento de
  64 KiB más el objeto hash y estructuras fijas.
- La diferencia de Working Set entre A y B es de ~1 MiB, ~10 MiB y ~50 MiB,
  coherente con el contenido retenido. La línea base común (~22 MiB) no debe
  atribuirse al archivo.

### 3.2. Tiempo (5 repeticiones)

| Tamaño | Variante | Mediana | Mínimo | Máximo | Mediana en MiB/s |
|---|---|---|---|---|---|
| 1 MiB | A — completa | 1,962 ms | 1,622 ms | 6,007 ms | 509,7 |
| 1 MiB | B — streaming | 1,068 ms | 0,918 ms | 2,702 ms | 936,3 |
| 10 MiB | A — completa | 32,435 ms | 26,520 ms | 45,144 ms | 308,3 |
| 10 MiB | B — streaming | 26,320 ms | 11,422 ms | 37,765 ms | 379,9 |
| 50 MiB | A — completa | 116,020 ms | 86,944 ms | 126,306 ms | 431,0 |
| 50 MiB | B — streaming | 47,434 ms | 45,327 ms | 145,387 ms | 1 054,1 |

Las medianas de B son menores en los tres tamaños, pero la dispersión es alta
(por ejemplo, B a 50 MiB va de 45 a 145 ms). Con 5 repeticiones y una máquina
compartida **no es defendible concluir una ventaja de velocidad sistemática**;
lo que sí es estable es la diferencia de memoria, que es de dos a tres órdenes
de magnitud y se repite en todas las corridas.

### 3.3. Corrección

Los 30 resultados de SHA-256 coinciden con el hash calculado por separado sobre
cada archivo (`sha256_coincidencias = 5/5` en cada grupo). Ambas variantes
producen el mismo digest; lo que cambia es cómo procesan los bytes.

## 4. Complejidad

Para N bytes, fragmento B y k = ceil(N/B):

| Aspecto | A (lectura completa) | B (streaming) |
|---|---|---|
| Tiempo | O(N) | O(N) |
| Memoria de contenido | O(N) | O(B) |
| Llamadas de E/S | Una lectura grande | k lecturas acotadas |
| Hash | Un `update` sobre todo el buffer | k `update` sobre fragmentos |

El tiempo es lineal en ambos casos porque hashear es lineal en los bytes. La
diferencia está en el espacio: A retiene N bytes simultáneamente; B retiene a lo
sumo B bytes de contenido, más el estado constante del hash. Por eso B permite
procesar archivos de tamaño desconocido o mayor que la memoria disponible, a
cambio de más llamadas de E/S y de cierta sobrecarga por fragmento. En
`docs/investigacion.md` §3.4 se modela el tiempo con costes por bloque; esta
ejecución no mide red ni durabilidad, solo lectura local y hash.

## 5. Relación con LocalDrop

El MVP lee y escribe con streams de Dart, verifica el SHA-256 final y admite hasta 50 MiB. El tamaño de bloque lógico de 2 MiB, el hash por bloque y los checkpoints pertenecen a la arquitectura histórica y a las trazas de diagnóstico. El hash incremental del MCP y ambas mediciones de INV-L01 usan fragmentos de 64 KiB. La reducción de memoria observada orienta el diseño de streaming del MVP. Los tiempos medidos corresponden a lectura y hashing local.
## 6. Limitaciones

- Es Python, no Dart/Flutter: demuestra el principio de memoria y complejidad,
  no el rendimiento de la aplicación. Las cifras de tiempo no son comparables
  con un build Flutter `profile`.
- Los archivos pueden estar en la caché del sistema operativo tras la
  generación; el tiempo mide lectura local en caché, no disco frío.
- Cinco repeticiones por grupo: suficiente para el orden de magnitud de la
  memoria, insuficiente para afirmar diferencias finas de tiempo.
- El Working Set incluye la línea base del intérprete y depende de la plataforma
  [R16]; se reporta junto a `tracemalloc` para no confundir asignación con
  residencia.
- El buffer del experimento es de 64 KiB.

## 7. Reproducción

```powershell
$reproduction = Join-Path $env:TEMP ('localdrop-inv-claude-' + [guid]::NewGuid())
& .local/localdrop-mcp/Scripts/python.exe -B evidencias/investigacion/claude/scripts/inv_l01.py --output-dir $reproduction --reps 5
```

Artefactos producidos (reales, no editados a mano):

| Archivo | Contenido |
|---|---|
| `evidencias/investigacion/claude/ejecuciones.csv` | 30 filas, una por medición |
| `evidencias/investigacion/claude/resumen.csv` | Agregados por tamaño y variante |
| `evidencias/investigacion/claude/memoria.csv` | Memoria y duración medianas |
| `evidencias/investigacion/claude/fixtures.csv` | Tamaño y SHA-256 de cada archivo sintético |
| `evidencias/investigacion/claude/entorno.json` | Versión de Python, SO, CPU y método |
| `evidencias/investigacion/claude/grafico_memoria.svg` | Pico `tracemalloc` mediano por tamaño |
| `evidencias/investigacion/claude/grafico_tiempo.svg` | Duración mediana por tamaño |

La integración repitió el script en un directorio temporal separado con Python 3.11.9. Se verificaron 30 filas y 30 coincidencias de SHA-256. Las mediciones copiadas de la entrega de Claude se conservaron byte a byte. La nueva ejecución vuelve a validar la metodología y deja los valores históricos de la tabla como registro de su ejecución original.

## 8. Fuentes

- Python. [`hashlib`](https://docs.python.org/3/library/hashlib.html) y
  [`tracemalloc`](https://docs.python.org/3/library/tracemalloc.html).
- Microsoft Learn. [Process Working Set](https://learn.microsoft.com/en-us/windows/win32/procthread/process-working-set)
  y [`GetProcessMemoryInfo`](https://learn.microsoft.com/en-us/windows/win32/api/psapi/nf-psapi-getprocessmemoryinfo).
- Modelo de DATOS: `docs/investigacion.md` §3.1 (O(N) vs O(B)), §3.2 (bloques y
  SHA-256), §3.4 (modelo de coste) y fuentes [R01]–[R17] allí citadas.
- Código: `evidencias/investigacion/claude/scripts/inv_l01.py`
  (`hash_full`, `hash_streamed`, `_process_memory`, `run`).
